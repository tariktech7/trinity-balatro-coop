param([string]$OutputDirectory='dist')
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
Set-Location -LiteralPath $root
$output=[IO.Path]::GetFullPath((Join-Path $root $OutputDirectory))
New-Item -ItemType Directory -Force -Path $output|Out-Null
& (Join-Path $PSScriptRoot 'Package-Native.ps1')
$version=(Get-Content 'Trinity/Trinity.json' -Raw|ConvertFrom-Json).version
$package=Join-Path $root "dist/TRINITY-$version.zip"
if((Split-Path $package) -ne $output){Copy-Item -LiteralPath $package -Destination $output -Force}
Add-Type -AssemblyName System.IO.Compression.FileSystem
$embedded=Join-Path $output 'installer-resources.zip'
$stream=[IO.File]::Open($embedded,[IO.FileMode]::Create)
$zip=New-Object IO.Compression.ZipArchive($stream,[IO.Compression.ZipArchiveMode]::Create)
try{
  foreach($name in @('App.ps1','Core.ps1','Worker.ps1','dependencies.json')){
    $entry=$zip.CreateEntry($name,[IO.Compression.CompressionLevel]::Optimal)
    $entry.LastWriteTime=[DateTimeOffset]::new(2026,11,17,0,0,0,[TimeSpan]::Zero)
    $destination=$entry.Open()
    try{$bytes=[IO.File]::ReadAllBytes((Join-Path $root "installer/$name"));$destination.Write($bytes,0,$bytes.Length)}finally{$destination.Dispose()}
  }
}finally{$zip.Dispose();$stream.Dispose()}
$compiler=Join-Path ([Runtime.InteropServices.RuntimeEnvironment]::GetRuntimeDirectory()) 'csc.exe'
if(-not (Test-Path -LiteralPath $compiler)){throw 'Windows .NET Framework C# compiler not found.'}
$automation=[Management.Automation.PSObject].Assembly.Location
$exe=Join-Path $output 'TRINITY-Setup.exe'
& $compiler /nologo /target:winexe /platform:anycpu /optimize+ /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll /r:System.Windows.Forms.dll "/r:$automation" "/resource:$embedded,installer.zip" "/out:$exe" (Join-Path $root 'installer/Launcher.cs')
if($LASTEXITCODE -ne 0){throw 'Installer compilation failed'}
$dependencies=Get-Content 'installer/dependencies.json' -Raw|ConvertFrom-Json
$files=@();$archive=[IO.Compression.ZipFile]::OpenRead($package)
try{
  foreach($entry in $archive.Entries){if($entry.FullName.StartsWith('Trinity/') -and $entry.Length -gt 0){
    $source=$entry.Open();$sha=[Security.Cryptography.SHA256]::Create()
    try{$hash=[BitConverter]::ToString($sha.ComputeHash($source)).Replace('-','').ToLowerInvariant();$files+=@{path=$entry.FullName;sha256=$hash}}
    finally{$source.Dispose();$sha.Dispose()}
  }}
}finally{$archive.Dispose()}
$manifest=@{schema=1;modVersion=$version;installerVersion='1.0.0';packageAsset=(Split-Path $package -Leaf);sha256=(Get-FileHash -LiteralPath $package).Hash.ToLowerInvariant();files=$files;dependencies=@{lovely=$dependencies.lovely;steamodded=$dependencies.steamodded}}
[IO.File]::WriteAllText((Join-Path $output 'TRINITY-release.json'),($manifest|ConvertTo-Json -Depth 8))
$sums=@();foreach($name in @('TRINITY-Setup.exe',"TRINITY-$version.zip",'TRINITY-release.json')){$sums+=((Get-FileHash -LiteralPath (Join-Path $output $name)).Hash.ToLowerInvariant()+'  '+$name)}
[IO.File]::WriteAllLines((Join-Path $output 'SHA256SUMS.txt'),$sums)
Write-Output "Installer built: $exe"
