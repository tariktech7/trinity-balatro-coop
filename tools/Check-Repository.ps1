$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
Set-Location -LiteralPath $root
$files=@(& git ls-files)
if($LASTEXITCODE -ne 0 -or $files.Count -eq 0){throw 'No tracked source files'}
$roots='^(Trinity/|docs/|tests/native/|\.github/|tools/(Test(-Native)?|Package-Native|Check-Repository)\.ps1$|\.gitignore$|\.gitattributes$|AGENTS\.md$|README\.md$|CONTRIBUTING\.md$|CHANGELOG\.md$|INSTALL_WINDOWS_STEAM\.md$|KNOWN_ISSUES\.md$|LICENSES\.md$|TEST_REPORT\.md$|prompt\.md$)'
$sensitive=@('gh[pousr]_[A-Za-z0-9]{30,}','github_pat_[A-Za-z0-9_]{30,}','-----BEGIN [A-Z ]*PRIVATE KEY-----','7656119[0-9]{10}','C:[/\\]Users[/\\][A-Za-z0-9_-]+')
foreach($file in $files){
  if($file -notmatch $roots -or $file -match '(?i)(^|/)(local|dist|runtime|resources|assets|node_modules)/|qa[.-]request|\.(exe|dll|jkr|zip|png|jpg|ogg|wav|ttf|log|bak|tmp)$' -or $file -notmatch '\.(lua|md|json|toml|lock|txt|ps1|yml)$|^\.(gitignore|gitattributes)$'){throw "Unapproved tracked file: $file"}
  $bytes=[IO.File]::ReadAllBytes((Join-Path $root $file))
  if($bytes -contains 0){throw "Binary file: $file"}
  $content=[Text.Encoding]::UTF8.GetString($bytes)
  foreach($pattern in $sensitive){if($content -match $pattern){throw "Sensitive content requires review: $file"}}
}
Write-Output "PASS: $($files.Count) tracked files checked; source/docs only. This is a guard, not a legal guarantee or complete secret detector."
