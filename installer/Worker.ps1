param([ValidateSet('Check','Install','Login','Steam')][string]$Mode,[string]$GamePath,[string]$JobPath,[switch]$PrivateGitHub)
. (Join-Path $PSScriptRoot 'Core.ps1')
$script:JobPath=$JobPath
New-Item -ItemType Directory -Force -Path $JobPath|Out-Null
$result=@{ok=$false}
$mutex=New-Object Threading.Mutex($false,'Local\TrinityInstallerTransaction')
$locked=$false
try{
  if($Mode -eq 'Login'){
    Write-InstallLog 'GitHub-Weblogin wird geoeffnet. Passwort ausschliesslich bei github.com eingeben.'
    $exe=Find-GitHubCli
    if(Test-Path -LiteralPath (Join-Path $JobPath 'cancel.request')){throw 'Anmeldung abgebrochen.'}
    $info=New-Object Diagnostics.ProcessStartInfo
    $info.FileName=$exe;$info.Arguments='auth login --hostname github.com --git-protocol https --web'
    $info.UseShellExecute=$false;$info.CreateNoWindow=$true
    $info.RedirectStandardInput=$true;$info.RedirectStandardOutput=$true;$info.RedirectStandardError=$true
    $process=[Diagnostics.Process]::Start($info)
    $stdout=$process.StandardOutput.ReadLineAsync();$stderr=$process.StandardError.ReadLineAsync()
    $stdoutDone=$false;$stderrDone=$false
    $process.StandardInput.WriteLine();$process.StandardInput.Flush()
    while(-not ($stdoutDone -and $stderrDone)){
      if(Test-Path -LiteralPath (Join-Path $JobPath 'cancel.request')){
        if(-not $process.HasExited){$process.Kill();$process.WaitForExit()}
        throw 'Anmeldung abgebrochen.'
      }
      if(-not $stdoutDone -and $stdout.IsCompleted){$line=$stdout.Result;if($null -eq $line){$stdoutDone=$true}else{Write-InstallLog $line;$stdout=$process.StandardOutput.ReadLineAsync()}}
      if(-not $stderrDone -and $stderr.IsCompleted){$line=$stderr.Result;if($null -eq $line){$stderrDone=$true}else{Write-InstallLog $line;$stderr=$process.StandardError.ReadLineAsync()}}
      Start-Sleep -Milliseconds 100
    }
    $process.WaitForExit()
    if($process.ExitCode -ne 0){throw 'GitHub-Login wurde nicht abgeschlossen. Erneut versuchen.'}
    $null=Invoke-GitHubCli @('auth','status','--hostname','github.com')
    $result=@{ok=$true;authenticated=$true;message='GitHub-Anmeldung abgeschlossen.'}
  }elseif($Mode -eq 'Steam'){
    $steam=Get-Command steam.exe -ErrorAction SilentlyContinue
    $registry=Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue
    if($steam -or $registry){Start-Process 'steam://install/2379780' -WindowStyle Normal;Write-InstallLog 'Balatro in Steam installieren. Ein gueltiger Spielkauf und Steam-Login sind erforderlich.'}
    else{
      $folder=Join-Path $script:HomePath 'cache';New-Item -ItemType Directory -Force -Path $folder|Out-Null
      $setup=Join-Path $folder 'SteamSetup.exe';$client=New-Object Net.WebClient
      try{$client.DownloadFile('https://cdn.fastly.steamstatic.com/client/installer/SteamSetup.exe',$setup)}finally{$client.Dispose()}
      $signature=Get-AuthenticodeSignature -LiteralPath $setup
      if($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch '(?i)O=Valve (Corp\.?|Corporation)(,|$)'){throw 'Steam-Installer hat keine gueltige Valve-Signatur.'}
      Write-InstallLog 'Offizieller Steam-Installer wird geoeffnet. Einrichtung und Anmeldung in Steam abschliessen.'
      $null=Start-Process -FilePath $setup -PassThru -Wait -WindowStyle Normal
      if(-not (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue)){throw 'Steam-Einrichtung noch nicht abgeschlossen. Danach erneut versuchen.'}
      Start-Process 'steam://install/2379780' -WindowStyle Normal
    }
    $result=@{ok=$true;message='Steam-Installation im Browser / Steam fortsetzen.'}
  }else{
    Write-InstallLog 'Pruefe neuestes veroeffentlichtes Release ...'
    $release=Get-LatestTrinityRelease ([bool]$PrivateGitHub)
    $label=$release.tag_name;if($release.prerelease){$label+=' (Entwicklerversion)'}
    if($Mode -eq 'Check'){
      $stateFile=Join-Path $script:HomePath 'installed.json';$installed=''
      if(Test-Path -LiteralPath $stateFile){try{$installed=(Get-Content -LiteralPath $stateFile -Raw|ConvertFrom-Json).tag}catch{}}
      $result=@{ok=$true;tag=$release.tag_name;message="Verfuegbar: $label. Installiert: $installed";gamePath=(Find-Balatro);url=$release.html_url}
    }else{
      if(-not [Environment]::Is64BitOperatingSystem){throw 'Dieser Installer unterstuetzt Windows x64.'}
      $locked=$mutex.WaitOne(0);if(-not $locked){throw 'Eine andere Installation laeuft bereits.'}
      if(Get-Process Balatro -ErrorAction SilentlyContinue){throw 'Balatro zuerst schliessen. Deine laufende Runde wird nicht beendet.'}
      if(-not $GamePath){$GamePath=Find-Balatro}
      if(-not $GamePath -or -not (Test-Path -LiteralPath (Join-Path $GamePath 'Balatro.exe'))){throw 'Balatro fehlt. Erst ueber Steam installieren oder den richtigen Spielordner auswaehlen.'}
      $work=Join-Path $script:HomePath ('cache\install-'+[guid]::NewGuid().ToString('N'))
      New-Item -ItemType Directory -Force -Path $work|Out-Null
      $manifestAsset=@($release.assets|Where-Object {$_.name -ceq 'TRINITY-release.json'})[0]
      $manifestFile=Join-Path $work 'release.json'
      Get-ReleaseAsset $manifestAsset $manifestFile ([bool]$PrivateGitHub) ''
      $manifest=Get-Content -LiteralPath $manifestFile -Raw|ConvertFrom-Json
      if($manifest.schema -ne 1 -or $manifest.packageAsset -notmatch '^TRINITY-[a-zA-Z0-9._-]+\.zip$'){throw 'Unbekanntes Release-Manifest.'}
      $asset=@($release.assets|Where-Object {$_.name -ceq $manifest.packageAsset})
      if($asset.Count -ne 1){throw 'Modpaket fehlt im Release.'}
      $package=Join-Path $work 'trinity.zip';Get-ReleaseAsset $asset[0] $package ([bool]$PrivateGitHub) $manifest.sha256
      Expand-SafeZip $package (Join-Path $work 'mod')
      $trinity=Join-Path $work 'mod\Trinity'
      if(-not (Test-Path -LiteralPath (Join-Path $trinity 'Trinity.json'))){throw 'Kein gueltiges Trinity-Modpaket.'}
      if((Get-Content -LiteralPath (Join-Path $trinity 'Trinity.json') -Raw|ConvertFrom-Json).version -ne $manifest.modVersion){throw 'Modversion passt nicht zum Manifest.'}
      if(Test-Path -LiteralPath (Join-Path $trinity 'qa.request')){throw 'Test-Request in Release abgewiesen.'}
      foreach($file in $manifest.files){
        if($file.path -notmatch '^Trinity/'){throw 'Ungueltiger Moddateipfad im Manifest.'}
        $path=Assert-ChildPath (Join-Path (Join-Path $work 'mod') $file.path) (Join-Path $work 'mod')
        Assert-Hash $path $file.sha256
      }
      foreach($file in Get-ChildItem -LiteralPath $trinity -Recurse -File){
        if($file.Extension -match '^\.(exe|dll|jkr|zip|request)$'){throw 'Unzulaessige Datei im Modpaket.'}
      }
      foreach($name in @('lovely','steamodded')){
        $dependency=$manifest.dependencies.$name
        # Installation policy is shipped with the installer, not arbitrary remote URLs.
        if($dependency.sha256 -ine $script:Dependencies.$name.sha256 -or $dependency.url -cne $script:Dependencies.$name.url){throw 'Neue Framework-Version benoetigt einen aktualisierten Installer.'}
        $zip=Join-Path $work ($name+'.zip');Get-PublicFile $dependency.url $zip $dependency.sha256
        Expand-SafeZip $zip (Join-Path $work $name)
      }
      $lovely=@(Get-ChildItem -LiteralPath (Join-Path $work 'lovely') -Recurse -File -Filter winmm.dll)
      $smods=@(Get-ChildItem -LiteralPath (Join-Path $work 'steamodded') -Directory)
      if($lovely.Count -ne 1 -or $smods.Count -ne 1 -or -not (Test-Path -LiteralPath (Join-Path $smods[0].FullName 'src\game_object.lua'))){throw 'Framework-Archivlayout ungueltig.'}
      $mods=Join-Path $env:APPDATA 'Balatro\Mods'
      $backup=Join-Path $script:HomePath ('backups\'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,8))
      Write-InstallLog 'Alle Downloads geprueft. Sichere bestehende Installation und aktualisiere ...'
      Install-Transaction $GamePath $mods $trinity $smods[0].FullName $lovely[0].FullName $backup
      $state=@{schema=1;tag=$release.tag_name;version=$manifest.modVersion;game=$GamePath;backup=$backup;updatedUtc=[DateTime]::UtcNow.ToString('o')}
      $temp=Join-Path $script:HomePath 'installed.json.tmp';[IO.File]::WriteAllText($temp,($state|ConvertTo-Json))
      Move-Item -LiteralPath $temp -Destination (Join-Path $script:HomePath 'installed.json') -Force
      $result=@{ok=$true;tag=$release.tag_name;gamePath=$GamePath;message="Installiert: $label. Balatro jetzt ueber Steam starten. Backup: $backup"}
    }
  }
}catch{
  $result=@{ok=$false;message=$_.Exception.Message}
  Write-InstallLog ('Fehler: '+$_.Exception.Message)
}finally{
  if($locked){$mutex.ReleaseMutex()};$mutex.Dispose()
  if($work -and (Test-Path -LiteralPath $work)){
    try{$checked=Assert-ChildPath $work (Join-Path $script:HomePath 'cache');Remove-Item -LiteralPath $checked -Recurse -Force}catch{Write-InstallLog 'Download-Cache konnte nicht bereinigt werden.'}
  }
  [IO.File]::WriteAllText((Join-Path $JobPath 'result.json'),($result|ConvertTo-Json -Depth 8))
}
