param([Parameter(Mandatory=$true)][string]$WorkDirectory)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Core.ps1')
$work=Join-Path ([IO.Path]::GetFullPath($WorkDirectory)) ('installer-test-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work|Out-Null
$count=0
function Check([bool]$Condition,[string]$Name){if(-not $Condition){throw $Name};$script:count++;Write-Output "PASS $Name"}
function File([string]$Path,[string]$Value){New-Item -ItemType Directory -Force -Path (Split-Path $Path)|Out-Null;[IO.File]::WriteAllText($Path,$Value)}
try{Assert-ChildPath (Join-Path $work '..\escape') $work;throw 'not rejected'}catch{Check ($_.Exception.Message -match 'Unsicherer') 'paths outside target rejected'}
$zip=Join-Path $work 'bad.zip';$archive=[IO.Compression.ZipFile]::Open($zip,[IO.Compression.ZipArchiveMode]::Create)
try{$entry=$archive.CreateEntry('../escape.txt');$writer=New-Object IO.StreamWriter($entry.Open());$writer.Write('bad');$writer.Dispose()}finally{$archive.Dispose()}
try{Expand-SafeZip $zip (Join-Path $work 'expanded');throw 'not rejected'}catch{Check ($_.Exception.Message -match 'Unsicherer') 'zip traversal rejected'}
$game=Join-Path $work 'Game';$mods=Join-Path $work 'Mods';$new=Join-Path $work 'new'
File (Join-Path $game 'Balatro.exe') 'fake fixture game; never executed'
File (Join-Path $game 'winmm.dll') 'old-loader'
File (Join-Path $mods 'Trinity\marker') 'old-mod'
File (Join-Path $mods 'Steamodded\marker') 'old-framework'
File (Join-Path $mods 'Unrelated\keep') 'other-mod'
File (Join-Path $work 'userdata\1\save.jkr') 'solo-save'
File (Join-Path $new 'Trinity\marker') 'new-mod'
File (Join-Path $new 'Steamodded\marker') 'new-framework'
File (Join-Path $new 'winmm.dll') 'new-loader'
$before=(Get-FileHash (Join-Path $game 'Balatro.exe')).Hash
try{Install-Transaction $game $mods (Join-Path $new 'Trinity') (Join-Path $new 'Steamodded') (Join-Path $new 'winmm.dll') (Join-Path $work 'failed-backup') -InjectFailure;throw 'not rejected'}catch{Check ($_.Exception.Message -eq 'Injected transactional failure') 'failure injected after first replacement'}
Check ((Get-Content -Raw (Join-Path $mods 'Trinity\marker')) -eq 'old-mod') 'first mod rolled back'
Check ((Get-Content -Raw (Join-Path $mods 'Steamodded\marker')) -eq 'old-framework') 'second mod preserved'
try{Install-Transaction $game $mods (Join-Path $new 'Trinity') (Join-Path $new 'Steamodded') (Join-Path $new 'missing.dll') (Join-Path $work 'loader-failure');throw 'not rejected'}catch{Check ($_.Exception.Message -ne 'not rejected') 'loader failure reported'}
Check ((Get-Content -Raw (Join-Path $mods 'Trinity\marker')) -eq 'old-mod' -and (Get-Content -Raw (Join-Path $mods 'Steamodded\marker')) -eq 'old-framework') 'both mods rolled back after loader failure'
Check ((Get-Content -Raw (Join-Path $game 'winmm.dll')) -eq 'old-loader') 'old loader restored'
$backup=Join-Path $work 'success-backup'
Install-Transaction $game $mods (Join-Path $new 'Trinity') (Join-Path $new 'Steamodded') (Join-Path $new 'winmm.dll') $backup
Check ((Get-Content -Raw (Join-Path $mods 'Trinity\marker')) -eq 'new-mod') 'clean update installed'
Check ((Get-Content -Raw (Join-Path $backup 'Trinity\marker')) -eq 'old-mod') 'old mod backed up'
Check ((Get-Content -Raw (Join-Path $backup 'winmm.dll')) -eq 'old-loader') 'old loader backed up'
Check ((Get-FileHash (Join-Path $game 'Balatro.exe')).Hash -eq $before) 'game executable unchanged'
Check ((Get-Content -Raw (Join-Path $mods 'Unrelated\keep')) -eq 'other-mod') 'unrelated mods preserved'
Check ((Get-Content -Raw (Join-Path $work 'userdata\1\save.jkr')) -eq 'solo-save') 'solo save preserved'
try{Assert-Hash (Join-Path $game 'Balatro.exe') ('0'*64);throw 'not rejected'}catch{Check ($_.Exception.Message -match 'SHA-256') 'incorrect download hash rejected'}
$fresh=Join-Path $work 'FreshMods'
Install-Transaction $game $fresh (Join-Path $new 'Trinity') (Join-Path $new 'Steamodded') (Join-Path $new 'winmm.dll') (Join-Path $work 'fresh-backup')
Check (Test-Path -LiteralPath (Join-Path $fresh 'Trinity\marker')) 'fresh installation without prior mods'
$originalCli=(Get-Item Function:Find-GitHubCli).ScriptBlock
function Find-GitHubCli {return (Join-Path $PSHOME 'powershell.exe')}
try{Invoke-GitHubCli @('-NoProfile','-Command','Start-Sleep -Seconds 30') '' 1000;throw 'not rejected'}catch{Check ($_.Exception.Message -match 'Zeitlimit') 'stalled CLI worker is terminated at its deadline'}
Set-Item Function:Find-GitHubCli $originalCli
Write-Output "ALL OK: $count installer core checks; fixtures only, no game/Steam/account changes."
