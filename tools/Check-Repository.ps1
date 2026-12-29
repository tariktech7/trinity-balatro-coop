$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
Set-Location -LiteralPath $root
$files=@(& git ls-files)
if($LASTEXITCODE -ne 0 -or $files.Count -eq 0){throw 'No tracked source files'}
$roots='^(Trinity/|installer/|docs/|tests/native/|\.github/|tools/(Test(-Native)?|Package-Native|Build-Installer|Build-IosIpa|Check-Repository)\.ps1$|tools/Patch-IosLandscape\.py$|tools/Patch-IosSteamodded\.py$|tools/Embed-IosMods\.py$|tools/Pack-IosMods\.py$|tools/Make-AltStoreSite\.py$|\.gitignore$|\.gitattributes$|AGENTS\.md$|CLAUDE\.md$|README\.md$|SECURITY\.md$|CONTRIBUTING\.md$|CHANGELOG\.md$|INSTALL_(WINDOWS|MACOS)_STEAM\.md$|KNOWN_ISSUES\.md$|LICENSES\.md$|TEST_REPORT\.md$)'
$sensitive=@('sk-(proj-|svcacct-|admin-)[A-Za-z0-9_-]{20,}','gh[pousr]_[A-Za-z0-9]{30,}','github_pat_[A-Za-z0-9_]{30,}','-----BEGIN [A-Z ]*PRIVATE KEY-----','7656119[0-9]{10}','C:[/\\]Users[/\\][A-Za-z0-9_-]+')
foreach($file in $files){
  if($file -cmatch '^(installer/trinity\.ico|Trinity/assets/[12]x/trinity_icon\.png)$') {
    $manifest=Get-Content -LiteralPath 'docs/branding/manifest.json' -Raw | ConvertFrom-Json
    $record=@($manifest.files | Where-Object {$_.path -ceq $file})
    if($record.Count -ne 1 -or $record[0].sha256 -ne (Get-FileHash -LiteralPath $file).Hash){
      throw "Unreviewed TRINITY icon hash: $file"
    }
    continue
  }
  if($file -cmatch '^docs/screenshots/(coop-table|blind-vote|team-joker|team-jokers|offer|handshake|lobby|memory-poker)\.png$') {
    $image=Get-Item -LiteralPath $file
    if($image.Length -lt 8 -or $image.Length -gt 4194304){throw "Unexpected screenshot size: $file"}
    $manifest=Get-Content -LiteralPath 'docs/screenshots/manifest.json' -Raw | ConvertFrom-Json
    $record=@($manifest.files | Where-Object {$_.path -ceq $image.Name})
    if($record.Count -ne 1 -or $record[0].sha256 -ne (Get-FileHash -LiteralPath $file).Hash){
      throw "Review the screenshot for account details and update its hash: $file"
    }
    continue
  }
  if($file -cmatch '^docs/media/(trinity-trailer\.mp4|trinity-preview\.webp)$') {
    $media=Get-Item -LiteralPath $file
    $limit=if($media.Extension -ceq '.mp4'){9437184}else{5242880}
    if($media.Length -lt 8 -or $media.Length -gt $limit){throw "Unexpected media size: $file"}
    $manifest=Get-Content -LiteralPath 'docs/media/manifest.json' -Raw | ConvertFrom-Json
    $record=@($manifest.files | Where-Object {$_.path -ceq $media.Name})
    if($record.Count -ne 1 -or $record[0].sha256 -ne (Get-FileHash -LiteralPath $file).Hash){
      throw "Review the media file for account details and update its hash: $file"
    }
    continue
  }
  if($file -cmatch '^Trinity/assets/[12]x/(anime_faces(_hc)?|coop_jokers|regular_jokers)\.png$') {
    $art=[IO.File]::ReadAllBytes((Join-Path $root $file))
    if($art.Length -gt 524288 -or [BitConverter]::ToString($art[0..7]) -ne '89-50-4E-47-0D-0A-1A-0A'){throw "Invalid generated PNG: $file"}
    $manifestPath=if($file -match '/coop_jokers\.png$'){'Trinity/assets/COOP_ARTWORK.json'}elseif($file -match '/regular_jokers\.png$'){'Trinity/assets/JOKER_ARTWORK.json'}else{'Trinity/assets/ARTWORK.json'}
    $manifest=Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
    $relative=$file.Substring('Trinity/'.Length)
    if(($manifest.files | Where-Object {$_.path -ceq $relative}).sha256 -ne (Get-FileHash -LiteralPath $file).Hash){throw "Unreviewed artwork hash: $file"}
    continue
  }
  if($file -notmatch $roots -or ($file -cnotmatch '^Trinity/assets/(ARTWORK|COOP_ARTWORK|JOKER_ARTWORK)\.json$' -and $file -match '(?i)(^|/)(local|dist|runtime|resources|assets|node_modules)/|qa[.-]request|\.(exe|dll|jkr|zip|png|jpg|ogg|wav|ttf|log|bak|tmp)$') -or $file -notmatch '\.(lua|cs|md|json|toml|lock|txt|ps1|py|yml|manifest)$|^docs/branding/trinity\.svg$|^installer/macos/[^/]+\.(swift|sh|plist)$|^\.(gitignore|gitattributes)$'){throw "Unapproved tracked file: $file"}
  $bytes=[IO.File]::ReadAllBytes((Join-Path $root $file))
  if($bytes -contains 0){throw "Binary file: $file"}
  $content=[Text.Encoding]::UTF8.GetString($bytes)
  foreach($pattern in $sensitive){if($content -match $pattern){throw "Sensitive content requires review: $file"}}
}
$slotReads=@(Get-ChildItem -LiteralPath 'Trinity' -Recurse -Filter '*.lua' |
  Where-Object {$_.Name -ne 'coop_runtime.lua'} |
  Select-String -Pattern 'coop_slot\.cards')
if($slotReads.Count -ne 0){
  $first=$slotReads[0]
  throw "Direct team-slot card read outside coop_runtime.lua: $($first.Path):$($first.LineNumber)"
}
Write-Output "PASS: $($files.Count) tracked files checked; source/docs and reviewed generated artwork. This is a guard, not a legal guarantee or complete secret detector."
