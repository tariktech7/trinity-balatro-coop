$ErrorActionPreference='Stop'
[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem
$script:Repository='JoyBoyra/trinity-balatro-coop'
$script:HomePath=Join-Path $env:LOCALAPPDATA 'TrinityInstaller'
$script:Dependencies=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'dependencies.json') -Raw | ConvertFrom-Json
function Assert-ChildPath([string]$Path,[string]$Root) {
  $full=[IO.Path]::GetFullPath($Path);$parent=[IO.Path]::GetFullPath($Root).TrimEnd('\')+'\'
  if(-not $full.StartsWith($parent,[StringComparison]::OrdinalIgnoreCase)){throw 'Unsicherer Dateipfad abgewiesen.'}
  return $full
}
function Write-InstallLog([string]$Message) {
  if($script:JobPath){Add-Content -LiteralPath (Join-Path $script:JobPath 'progress.txt') -Value $Message -Encoding UTF8}
}
function Assert-Hash([string]$Path,[string]$Expected) {
  if($Expected -notmatch '^[a-fA-F0-9]{64}$' -or (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ine $Expected){throw 'SHA-256-Pruefung fehlgeschlagen. Keine Installation vorgenommen.'}
}
function Save-HttpsFile([string]$Url,[string]$Path) {
  if(([uri]$Url).Scheme -ne 'https'){throw 'Nur HTTPS-Downloads sind erlaubt.'}
  if(-not ('TrinityTimedWebClient' -as [type])){Add-Type -TypeDefinition @'
using System;
using System.Net;
public sealed class TrinityTimedWebClient : WebClient {
  protected override WebRequest GetWebRequest(Uri address) {
    var request=base.GetWebRequest(address); request.Timeout=45000;
    var http=request as HttpWebRequest;
    if(http!=null) http.ReadWriteTimeout=45000;
    return request;
  }
}
'@}
  for($attempt=1;$attempt -le 3;$attempt++){
    $client=New-Object TrinityTimedWebClient
    try{
      $client.Headers['User-Agent']='TrinityInstaller/1.0.1'
      if($env:HTTPS_PROXY){
        $address=[uri]$env:HTTPS_PROXY;$proxy=New-Object Net.WebProxy($address)
        if($address.UserInfo){$parts=$address.UserInfo.Split(@(':'),2);$password=if($parts.Count -gt 1){[uri]::UnescapeDataString($parts[1])}else{''};$proxy.Credentials=New-Object Net.NetworkCredential([uri]::UnescapeDataString($parts[0]),$password)}
        $client.Proxy=$proxy
      }
      Write-InstallLog "Lade Paket (Versuch $attempt/3) ..."
      $client.DownloadFile($Url,$Path);return
    }catch{
      $status=0;if($_.Exception.InnerException.Response){$status=[int]$_.Exception.InnerException.Response.StatusCode}
      if($attempt -eq 3 -or $status -in @(400,401,403,404)){throw}
      Write-InstallLog 'Netzwerkfehler / Zeitlimit. Download wird wiederholt.'
      Start-Sleep -Seconds $attempt
    }finally{$client.Dispose()}
  }
}
function Get-PublicFile([string]$Url,[string]$Path,[string]$Hash) {
  Save-HttpsFile $Url $Path
  Assert-Hash $Path $Hash
}
function Expand-SafeZip([string]$Zip,[string]$Destination) {
  New-Item -ItemType Directory -Force -Path $Destination|Out-Null
  $archive=[IO.Compression.ZipFile]::OpenRead($Zip);$total=0L
  try {
    if($archive.Entries.Count -gt 15000){throw 'Archiv enthaelt zu viele Dateien.'}
    foreach($entry in $archive.Entries){
      $name=$entry.FullName.Replace('/','\')
      if($name -match '(^[\\/]|:|(^|[\\/])\.\.([\\/]|$))' -or (($entry.ExternalAttributes -shr 16) -band 0xF000) -eq 0xA000){throw 'Unsicherer Archiv-Eintrag.'}
      $target=Assert-ChildPath (Join-Path $Destination $name) $Destination
      $total+=$entry.Length;if($total -gt 400MB -or $entry.Length -gt 128MB){throw 'Archivgroessenlimit ueberschritten.'}
      if($name.EndsWith('\')){New-Item -ItemType Directory -Force -Path $target|Out-Null;continue}
      New-Item -ItemType Directory -Force -Path (Split-Path $target)|Out-Null
      [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$target,$false)
    }
  }finally{$archive.Dispose()}
}
function Find-GitHubCli {
  $cmd=Get-Command gh.exe -ErrorAction SilentlyContinue
  if($cmd){return $cmd.Source}
  $path=Join-Path $script:HomePath 'tools\gh\bin\gh.exe'
  if(Test-Path -LiteralPath $path){return $path}
  $work=Join-Path $script:HomePath ('cache\gh-'+[guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Force -Path $work|Out-Null
  $zip=Join-Path $work 'gh.zip';Get-PublicFile $script:Dependencies.githubCli.url $zip $script:Dependencies.githubCli.sha256
  Expand-SafeZip $zip (Join-Path $work 'expanded')
  $exe=Get-ChildItem -LiteralPath (Join-Path $work 'expanded') -Recurse -File -Filter gh.exe|Select-Object -First 1
  if(-not $exe){throw 'GitHub CLI fehlt im geprueften Paket.'}
  New-Item -ItemType Directory -Force -Path (Split-Path $path)|Out-Null
  Copy-Item -LiteralPath $exe.FullName -Destination $path
  return $path
}
function Invoke-GitHubCli([string[]]$Arguments,[string]$OutputFile,[int]$OperationTimeoutMs=120000) {
  $exe=Find-GitHubCli
  # Arguments are controlled API paths/flags, never shell expressions.
  $info=New-Object Diagnostics.ProcessStartInfo
  $info.FileName=$exe;$info.Arguments=($Arguments|ForEach-Object {'"'+$_.Replace('"','\"')+'"'}) -join ' '
  $info.UseShellExecute=$false;$info.CreateNoWindow=$true;$info.RedirectStandardOutput=$true;$info.RedirectStandardError=$true
  $process=[Diagnostics.Process]::Start($info);$errors=$process.StandardError.ReadToEndAsync()
  $stream=$null
  try{
    if($OutputFile){$stream=[IO.File]::Create($OutputFile);$reading=$process.StandardOutput.BaseStream.CopyToAsync($stream)}
    else{$reading=$process.StandardOutput.ReadToEndAsync()}
    if(-not $process.WaitForExit($OperationTimeoutMs)){
      $process.Kill();$process.WaitForExit();$reading.Wait()
      throw 'GitHub-Anfrage hat das Zeitlimit ueberschritten. Verbindung pruefen und erneut versuchen.'
    }
    $reading.Wait();$errorText=$errors.Result
    if($process.ExitCode -ne 0){throw ('GitHub-Anfrage fehlgeschlagen. Anmeldung oder Repository-Zugriff pruefen. '+$errorText)}
    if(-not $OutputFile){return $reading.Result}
  }finally{
    if(-not $process.HasExited){$process.Kill();$process.WaitForExit()}
    if($stream){$stream.Dispose()};$process.Dispose()
  }
}
function Get-RepositoryJson([string]$Path,[bool]$Private) {
  try{return Invoke-RestMethod -Uri ('https://api.github.com/'+$Path) -Headers @{'User-Agent'='TrinityInstaller/1.0';'Accept'='application/vnd.github+json'} -TimeoutSec 45}
  catch{
    if(-not $Private){throw 'Releases nicht erreichbar. Internetverbindung und veroeffentlichte Releases pruefen.'}
    return (Invoke-GitHubCli @('api','--hostname','github.com',$Path) | ConvertFrom-Json)
  }
}
function Get-LatestTrinityRelease([bool]$Private) {
  $releases=@(Get-RepositoryJson "repos/$script:Repository/releases?per_page=30" $Private)
  $release=$releases|Where-Object {-not $_.draft -and @($_.assets|Where-Object {$_.name -ceq 'TRINITY-release.json'}).Count -eq 1}|Select-Object -First 1
  if(-not $release){throw 'Noch kein installierbares Trinity-Release vorhanden.'}
  return $release
}
function Get-ReleaseAsset($Asset,[string]$Destination,[bool]$Private,[string]$Expected) {
  $digest=[string]$Asset.digest
  if($digest -match '^sha256:([a-fA-F0-9]{64})$'){$hash=$Matches[1]}
  elseif($Expected -match '^[a-fA-F0-9]{64}$'){$hash=$Expected}
  else{throw 'Release-Asset ohne SHA-256-Nachweis abgewiesen.'}
  if($Expected -and $hash -ine $Expected){throw 'Release-Manifest und Asset-Hash stimmen nicht ueberein.'}
  try{Get-PublicFile $Asset.browser_download_url $Destination $hash}
  catch{
    if(-not $Private){throw}
    $null=Invoke-GitHubCli @('api','--hostname','github.com',"repos/$script:Repository/releases/assets/$($Asset.id)",'-H','Accept: application/octet-stream') $Destination
    Assert-Hash $Destination $hash
  }
}
function Find-Balatro {
  $roots=New-Object 'Collections.Generic.List[string]'
  foreach($registry in @('HKCU:\Software\Valve\Steam','HKLM:\SOFTWARE\WOW6432Node\Valve\Steam')){
    $v=Get-ItemProperty -LiteralPath $registry -ErrorAction SilentlyContinue
    foreach($name in @('SteamPath','InstallPath')){if($v -and $v.$name){$roots.Add([string]$v.$name)}}
  }
  if(${env:ProgramFiles(x86)}){$roots.Add((Join-Path ${env:ProgramFiles(x86)} 'Steam'))}
  foreach($root in @($roots.ToArray())){
    $vdf=Join-Path $root 'steamapps\libraryfolders.vdf'
    if(Test-Path -LiteralPath $vdf){foreach($match in [regex]::Matches([IO.File]::ReadAllText($vdf),'"path"\s+"([^"]+)"')){$roots.Add($match.Groups[1].Value.Replace('\\','\'))}}
  }
  foreach($root in $roots|Select-Object -Unique){
    $manifest=Join-Path $root 'steamapps\appmanifest_2379780.acf';$folder='Balatro'
    if(Test-Path -LiteralPath $manifest){$m=[regex]::Match([IO.File]::ReadAllText($manifest),'"installdir"\s+"([^"]+)"');if($m.Success){$folder=$m.Groups[1].Value}}
    $path=Join-Path $root "steamapps\common\$folder"
    if(Test-Path -LiteralPath (Join-Path $path 'Balatro.exe')){return [IO.Path]::GetFullPath($path)}
  }
  return ''
}
function Install-Transaction([string]$Game,[string]$Mods,[string]$Trinity,[string]$Steamodded,[string]$Lovely,[string]$Backup,[switch]$InjectFailure) {
  if(Get-Process Balatro -ErrorAction SilentlyContinue){throw 'Bitte Balatro vollstaendig schliessen und erneut versuchen.'}
  if(-not (Test-Path -LiteralPath (Join-Path $Game 'Balatro.exe'))){throw 'Balatro.exe fehlt im ausgewaehlten Ordner.'}
  $exeHash=(Get-FileHash -LiteralPath (Join-Path $Game 'Balatro.exe')).Hash
  $id=[guid]::NewGuid().ToString('N');$actions=New-Object Collections.ArrayList
  New-Item -ItemType Directory -Force -Path $Mods,$Backup|Out-Null
  $success=$false
  $dll=Join-Path $Game 'winmm.dll';$dllBackup=Join-Path $Backup 'winmm.dll';$hadDll=Test-Path -LiteralPath $dll;$dllWritten=$false
  if($hadDll){Copy-Item -LiteralPath $dll -Destination $dllBackup}
  try{
    foreach($pair in @(@('Trinity',$Trinity),@('Steamodded',$Steamodded))){
      $target=Assert-ChildPath (Join-Path $Mods $pair[0]) $Mods
      if((Test-Path -LiteralPath $target) -and ((Get-Item -LiteralPath $target).Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Verknuepfter Modordner wird nicht automatisch ersetzt.'}
      $stage=Assert-ChildPath (Join-Path $Mods ('.'+$pair[0]+'-stage-'+$id)) $Mods
      $old=Assert-ChildPath (Join-Path $Mods ('.'+$pair[0]+'-previous-'+$id)) $Mods
      $action=@{target=$target;stage=$stage;old=$old;name=$pair[0];moved=$false;applied=$false};$null=$actions.Add($action)
      New-Item -ItemType Directory -Path $stage|Out-Null
      foreach($item in Get-ChildItem -LiteralPath $pair[1] -Force){Copy-Item -LiteralPath $item.FullName -Destination $stage -Recurse -Force}
      if(Test-Path -LiteralPath $target){Move-Item -LiteralPath $target -Destination $old;$action.moved=$true}
      Move-Item -LiteralPath $stage -Destination $target;$action.applied=$true
      if($InjectFailure){throw 'Injected transactional failure'}
    }
    # Replace only the Lovely loader. The paid game executable is never patched.
    $dllStage=Assert-ChildPath (Join-Path $Game ('.trinity-loader-'+$id+'.tmp')) $Game
    Copy-Item -LiteralPath $Lovely -Destination $dllStage
    Assert-Hash $dllStage (Get-FileHash -LiteralPath $Lovely).Hash
    if($hadDll){[IO.File]::Replace($dllStage,$dll,[NullString]::Value)}else{[IO.File]::Move($dllStage,$dll)}
    $dllWritten=$true
    if((Get-FileHash -LiteralPath (Join-Path $Game 'Balatro.exe')).Hash -ne $exeHash){throw 'Originalspiel-Pruefsumme hat sich veraendert.'}
    foreach($action in $actions){
      if($action.moved){
        $destination=Assert-ChildPath (Join-Path $Backup $action.name) $Backup
        Copy-Item -LiteralPath $action.old -Destination $destination -Recurse
      }
    }
    $success=$true
  }catch{
    $failure=$_
    $rollbackErrors=@()
    if($dllWritten){try{if($hadDll){Copy-Item -LiteralPath $dllBackup -Destination $dll -Force}else{Remove-Item -LiteralPath $dll -ErrorAction SilentlyContinue}}catch{$rollbackErrors+=$_.Exception.Message}}
    for($i=$actions.Count-1;$i -ge 0;$i--){
      $a=$actions[$i]
      try{
        if($a.applied){$checked=Assert-ChildPath $a.target $Mods;Remove-Item -LiteralPath $checked -Recurse -Force}
        if($a.moved){$checked=Assert-ChildPath $a.old $Mods;Move-Item -LiteralPath $checked -Destination $a.target}
      }catch{$rollbackErrors+=$_.Exception.Message}
    }
    if($rollbackErrors.Count){throw ($failure.Exception.Message+' Ruecknahme nicht vollstaendig; vorherige Ordner bleiben zur Wiederherstellung erhalten. '+($rollbackErrors -join '; '))}
    throw $failure
  }finally{
    if($dllStage -and (Test-Path -LiteralPath $dllStage)){Remove-Item -LiteralPath (Assert-ChildPath $dllStage $Game) -Force}
    foreach($a in $actions){$cleanup=@($a.stage);if($success){$cleanup+=$a.old};foreach($path in $cleanup){
      if(Test-Path -LiteralPath $path){$checked=Assert-ChildPath $path $Mods;Remove-Item -LiteralPath $checked -Recurse -Force}
    }}
  }
}
