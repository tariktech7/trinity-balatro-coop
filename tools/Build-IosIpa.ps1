[CmdletBinding()]
param(
  [string]$SteamBalatro = "",
  [string]$BuilderDirectory = "$env:USERPROFILE\balatro-portrait-mobile",
  [string]$OutputDirectory = "",
  [string]$ModsZip = "",
  [string]$BuilderIpa = "",
  [switch]$SkipBuilder
)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Set-Location -LiteralPath $root

function Resolve-Python {
  $command = Get-Command python -ErrorAction SilentlyContinue
  if (-not $command) { throw 'Python 3 is required but "python" was not found in PATH.' }
  return $command.Source
}

function Invoke-Python {
  param([string]$Python, [string[]]$Arguments)
  & $Python @Arguments
  if ($LASTEXITCODE -ne 0) { throw "Command failed with exit code $LASTEXITCODE`: $Python $($Arguments -join ' ')" }
}

if (-not $OutputDirectory) { $OutputDirectory = Join-Path $root 'dist' }
New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null

if (-not $ModsZip) { $ModsZip = Join-Path $root 'dist/TRINITY-iOS-mods.zip' }
if (-not (Test-Path -LiteralPath $ModsZip -PathType Leaf)) {
  throw "Mods ZIP not found: $ModsZip. Run the release build or pass -ModsZip."
}

$python = Resolve-Python
$temp = Join-Path ([IO.Path]::GetTempPath()) ("trinity-ios-build-" + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $temp | Out-Null
$patchedIpa = Join-Path $temp 'TRINITY-iOS-builder-patched.ipa'
$tempMods = Join-Path $temp 'TRINITY-iOS-mods.zip'
$selfinstall = Join-Path $OutputDirectory 'TRINITY-iOS-selfinstall.ipa'

try {
  Copy-Item -LiteralPath $ModsZip -Destination $tempMods
  Invoke-Python $python @('tools/Patch-IosSteamodded.py', $tempMods)

  if ($SkipBuilder) {
    if (-not $BuilderIpa) { throw '-SkipBuilder requires -BuilderIpa pointing at an unsigned builder output.' }
    if (-not (Test-Path -LiteralPath $BuilderIpa -PathType Leaf)) { throw "Builder IPA not found: $BuilderIpa" }
    Copy-Item -LiteralPath $BuilderIpa -Destination $patchedIpa
  } else {
    if (-not $SteamBalatro) { throw 'Pass -SteamBalatro "<Steam>/steamapps/common/Balatro/Balatro.exe" or use -SkipBuilder -BuilderIpa.' }
    if (-not (Test-Path -LiteralPath $SteamBalatro -PathType Leaf)) { throw "Balatro executable not found: $SteamBalatro" }
    $buildScript = Join-Path $BuilderDirectory 'build.py'
    if (-not (Test-Path -LiteralPath $buildScript -PathType Leaf)) {
      throw "balatro-portrait-mobile build.py not found: $buildScript. Clone https://github.com/LoreanXavier/balatro-portrait-mobile or pass -BuilderDirectory."
    }
    Push-Location -LiteralPath $BuilderDirectory
    try {
      Invoke-Python $python @('build.py', '--keep-crt', '--no-readabletro', '--ios', '--skip-apk', '--balatro', $SteamBalatro)
    } finally { Pop-Location }
    $builderOutput = Join-Path $BuilderDirectory 'balatro-portrait.ipa'
    if (-not (Test-Path -LiteralPath $builderOutput -PathType Leaf)) {
      throw "The builder did not produce $builderOutput"
    }
    Copy-Item -LiteralPath $builderOutput -Destination $patchedIpa
  }

  Invoke-Python $python @('tools/Patch-IosLandscape.py', $patchedIpa)
  Invoke-Python $python @('tools/Embed-IosMods.py', $patchedIpa, $tempMods, $selfinstall)

  if (-not (Test-Path -LiteralPath $selfinstall -PathType Leaf)) { throw 'Self-installing IPA was not created.' }
  $hash = (Get-FileHash -LiteralPath $selfinstall -Algorithm SHA256).Hash.ToLowerInvariant()
  Write-Output "Built: $selfinstall"
  Write-Output "SHA256: $hash"
  Write-Output 'Sign this unsigned IPA with AltStore, Sideloadly or Xcode and your own Apple ID.'
  Write-Output 'Install it over the existing app: the bundle ID stays the same and the version increases, so iOS updates in place and keeps saves and mods.'
  Write-Output 'On the first launch after an update the new mods are copied and the app exits; open it once more.'
} finally {
  if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
}
