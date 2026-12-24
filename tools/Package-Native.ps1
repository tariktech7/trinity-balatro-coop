$ErrorActionPreference='Stop'
$project=Split-Path $PSScriptRoot -Parent
Set-Location -LiteralPath $project
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
New-Item -ItemType Directory -Force dist | Out-Null
$files=@('README.md','SECURITY.md','CONTRIBUTING.md','INSTALL_WINDOWS_STEAM.md','INSTALL_MACOS_STEAM.md','CHANGELOG.md','LICENSES.md','TEST_REPORT.md','KNOWN_ISSUES.md','docs/PROJECT_PLAN.md')
$files+=@('tools/Package-Native.ps1','tools/Test-Native.ps1','tools/Test.ps1','tests/native/run.lua','tests/native/content.lua','tests/native/flow.lua','tests/native/preview.lua','tests/native/volley.lua','tests/native/lobby.lua','tests/native/ios_bootstrap.lua','tests/native/directory.lua','tests/native/progression.lua','tests/native/handover.lua','tests/native/recovery.lua')
$files+=@('AGENTS.md','docs/STATUS.md','docs/ARCHITECTURE.md','docs/NETWORK_DECISION.md',
  'docs/MOD_ONLY_SPEC_V3.md','docs/COMPATIBILITY.md','docs/SAVE_FORMAT.md','docs/RELEASE_TEST_MATRIX.md',
  'docs/CONTENT_GUIDE.md','docs/VANILLA_BOSSES.md','docs/RUNS_AND_SKINS.md','docs/STEAM_INVITE_FIX.md','docs/COOP_JOIN_FIX.md','docs/LOCALIZATION.md','docs/UPDATER.md','docs/MOBILE.md','docs/ONLINE.md')
$files+='tests/native/skins.lua'
$files+='tests/native/coop.lua'
$files+='tests/native/coop_solo.lua'
$files+='tests/native/memory.lua'
$files+='tests/native/updater.lua'
$files+='tests/native/lan.lua'
$files+='docs/COOP_JOKERS.md'
$files+=@('tools/Build-Installer.ps1','tools/Build-IosIpa.ps1','tools/Patch-IosLandscape.py','tools/Patch-IosSteamodded.py','tools/Embed-IosMods.py','tools/Pack-IosMods.py','tools/Make-AltStoreSite.py','installer/dependencies.json','installer/app.manifest','installer/trinity.ico','docs/branding/trinity.svg','installer/README.md')
$files+=Get-ChildItem -LiteralPath (Join-Path $project 'installer') -Filter '*.cs' | ForEach-Object {$_.FullName.Substring($project.Length+1).Replace('\','/')}
$files+=@(  'installer/macos/Installer.swift','installer/macos/Setup.swift','installer/macos/SelfTest.swift','installer/macos/Headless.swift','installer/macos/build.sh',
  'installer/macos/launch.sh','installer/macos/Info.plist','installer/macos/dependencies.json')
$files+=Get-ChildItem -LiteralPath (Join-Path $project 'Trinity') -Recurse -File | ForEach-Object {$_.FullName.Substring($project.Length+1).Replace('\','/')}
$files=$files | Sort-Object
$files+=@('tests/native/visual.lua','docs/VISUAL_FEEDBACK.md')
$version=(Get-Content -LiteralPath (Join-Path $project 'Trinity/Trinity.json') -Raw | ConvertFrom-Json).version
$archive=Join-Path $project "dist/TRINITY-$version.zip"
$stream=[IO.File]::Open($archive,[IO.FileMode]::Create)
$zip=New-Object IO.Compression.ZipArchive($stream,[IO.Compression.ZipArchiveMode]::Create)
try {
  foreach($name in $files) {
    $art=$name -cmatch '^Trinity/assets/[12]x/(anime_faces(_hc)?|coop_jokers|regular_jokers|trinity_icon)\.png$'
    if(!$art -and $name -match '(?i)qa[.-]request|\.(exe|dll|jkr|png|ogg|wav)$|^local/|^mod/') {throw "Forbidden distribution file $name"}
    $entry=$zip.CreateEntry($name,[IO.Compression.CompressionLevel]::Optimal)
    $entry.LastWriteTime=[DateTimeOffset]::new(2026,11,15,0,0,0,[TimeSpan]::Zero)
    $output=$entry.Open()
    try {$bytes=[IO.File]::ReadAllBytes((Join-Path $project $name));$output.Write($bytes,0,$bytes.Length)} finally {$output.Dispose()}
  }
} finally {$zip.Dispose();$stream.Dispose()}
$hash=(Get-FileHash -LiteralPath $archive).Hash
[IO.File]::WriteAllText("$archive.sha256","$hash  TRINITY-$version.zip`n")
[IO.File]::WriteAllLines((Join-Path $project 'dist/MANIFEST.txt'),[string[]]$files)
Write-Output "Native mod ZIP: $($files.Count) source/documentation files. SHA256 $hash"
