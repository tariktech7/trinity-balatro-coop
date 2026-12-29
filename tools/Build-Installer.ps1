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
$compiler=Join-Path ([Runtime.InteropServices.RuntimeEnvironment]::GetRuntimeDirectory()) 'csc.exe'
if(-not (Test-Path -LiteralPath $compiler)){throw 'Windows .NET Framework C# compiler not found.'}
$exe=Join-Path $output 'TRINITY-Setup.exe'
$sources=@(Get-ChildItem -LiteralPath (Join-Path $root 'installer') -Filter '*.cs' | ForEach-Object {$_.FullName})
& $compiler /nologo /target:winexe /win32icon:installer/trinity.ico /win32manifest:installer/app.manifest /platform:anycpu /optimize+ /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll /r:System.Windows.Forms.dll /r:System.Drawing.dll /r:System.Web.Extensions.dll "/resource:installer/dependencies.json,dependencies.json" "/out:$exe" $sources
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
$manifest=@{schema=1;modVersion=$version;installerVersion='2.3.0';packageAsset=(Split-Path $package -Leaf);sha256=(Get-FileHash -LiteralPath $package).Hash.ToLowerInvariant();files=$files;dependencies=@{lovely=$dependencies.lovely;steamodded=$dependencies.steamodded}}
[IO.File]::WriteAllText((Join-Path $output 'TRINITY-release.json'),($manifest|ConvertTo-Json -Depth 8))
$sums=@();foreach($name in @('TRINITY-Setup.exe',"TRINITY-$version.zip",'TRINITY-release.json')){$sums+=((Get-FileHash -LiteralPath (Join-Path $output $name)).Hash.ToLowerInvariant()+'  '+$name)}
[IO.File]::WriteAllText((Join-Path $output 'SHA256SUMS.txt'),(($sums -join "`n")+"`n"))
Write-Output "Installer built: $exe"
