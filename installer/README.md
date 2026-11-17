# TRINITY Installer / Updater for Windows x64

Download **TRINITY-Setup.exe** from this repository's Releases and open it.
Choose the Steam Balatro folder if detection does not find it. Close Balatro and
press **Installieren / Aktualisieren**. The same executable installs or repairs
Lovely, Steamodded and Trinity and fetches the newest published supported release.
Development releases are explicitly labelled. There is no bundled game or purchase.

Under Settings, **Steam / Balatro installieren** starts an existing Steam client
or downloads the official, Authenticode-verified Valve Steam installer. Complete
Steam's setup/login and install your legitimately owned Balatro, then return to
the mod installer. Steam account credentials and purchases remain with Steam.

Public repositories/releases work without an account. While the repository is
private, click **Einstellungen three times within 1.8 seconds**. The GitHub login
window shows a device code and opens GitHub's official browser login via GitHub
CLI. Confirm it yourself in the browser. The installer never asks for a password
or token, embeds no credentials, and delegates credential storage to GitHub CLI.
Repository access is still required; logging in does not grant collaborator access.
The CLI is bootstrapped only when needed, from a pinned official SHA-256 archive.
Closing the login popup alone does not approve access or complete login.

Downloads and release files are checked before modifying the installation.
Dependencies are pinned to the locally verified framework versions in
dependencies.json. A changed dependency pin requires a new installer build.
ZIP traversal, links, unexpected executable mod payloads and hash mismatches fail
closed. Updates stop while Balatro is running. The installer replaces only Trinity,
Steamodded and the Lovely winmm.dll; it never patches Balatro.exe, touches Solo
saves or removes unrelated mods. Modified Trinity/Steamodded folders are backed up.
Failed transactions roll back; backups are retained under the installer's local
data folder and can be opened from Settings. Read the error log and retry after
resolving permissions, network access or a running game. No security exclusions
or anti-malware settings are changed. Network access/proxy policy can still fail.

The executable is not Authenticode-signed. Its SHA-256 is published alongside the
release. Only obtain it from this repository. Source and build instructions are
included here; GitHub release source archives contain the corresponding source.
The installer is GPL-3.0, as is the surrounding derived mod project; dependency
licences remain upstream (Lovely, Steamodded, GitHub CLI, Steam).

Build from Windows PowerShell 5.1:

```powershell
./installer/Test-Core.ps1 -WorkDirectory ./work
./tools/Build-Installer.ps1
```

This uses Windows' .NET Framework compiler and PowerShell/WPF runtime, not an SDK
installed by the user. `dist/TRINITY-Setup.exe` embeds the installer sources. Its
workers run with the current user's permissions, without a console window.
No automatic elevation or forced game termination is performed. Steam setup may
ask for its own normal Windows permissions. Both clients need the same mod build;
checkpoints from older source fingerprints cannot be resumed as matching builds.

Setup 1.0.1 bounds download connection/read waits and retries transient failures
three times. Configured HTTPS proxies are supported without logging credentials.
