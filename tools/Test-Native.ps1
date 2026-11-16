param([string]$SteamDir='C:\Program Files (x86)\Steam\steamapps\common\Balatro')
$ErrorActionPreference='Stop'
$project=Split-Path $PSScriptRoot -Parent
Set-Location -LiteralPath $project
& (Join-Path $project 'tools\Test.ps1') -SteamDir $SteamDir -TestFile 'tests/native/run.lua'
