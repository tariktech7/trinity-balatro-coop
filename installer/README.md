# TRINITY Setup 2.3.0 / Windows x64

Download **TRINITY-Setup.exe** from the [latest release](https://github.com/tariktech7/trinity-balatro-coop/releases/latest) and double-click it. This is a compiled
C# Windows application. It does not host PowerShell, extract scripts, run a shell
or require Git, Python, an SDK or a separate runtime installation on Windows 10/11.
The Windows .NET Framework is used directly. No command line is needed.

1. Check the detected Balatro folder or choose the folder containing Balatro.exe.
2. Use the **Anime-Kartenpaket installieren** checkbox to include or omit the
   cosmetic textures. To change your choice later, set the checkbox and update.
3. Close Balatro and click **Installieren / Updaten**. Lovely, Steamodded and
   TRINITY are downloaded, verified and installed. Use the same button for updates.

No GitHub account, login or token is involved: the app downloads the public release
files over HTTPS. GitHub allows 60 anonymous requests per hour and network; one
installation needs two of them.

If Steam/Balatro is missing, **Steam / Balatro installieren** opens the existing
Steam client, or downloads and opens Valve's official Steam setup after Windows
signature and publisher verification. Complete Steam setup/login, purchase/install
your own legitimate game, then return and select its folder. No game is bundled.

All release/download hashes are checked. ZIP traversal, links, executable mod files,
unlisted runtime files and changed framework pins are rejected. The installer backs
up existing Trinity/Steamodded folders and Lovely winmm.dll before replacing them;
failed transactions roll back. It does not patch Balatro.exe, edit saves, replace
other mods or terminate your game. **Backups öffnen** opens retained backups.
Cancellation is checked during downloads and deferred during the file transaction.
Windows permissions, security software, proxy/network outages or incompatible
third-party mods can still prevent an installation; the error appears in the app.
The release page states whether Setup has a trusted Authenticode signature.
SHA256SUMS.txt and corresponding source are published with the release.
See the [Windows warning guide](../INSTALL_WINDOWS_STEAM.md#windows-reports-an-unknown-publisher-or-a-threat).

Both players need identical mod files and a new lobby after an update. Saved
co-op runs can be resumed after the update. Releases are development
builds until the real multi-client acceptance gates are complete.

## Building and checking source (developers only)

`tools/Build-Installer.ps1` uses Windows' C# compiler to build the EXE and release
manifest. This build helper is not embedded in or launched by the application.
The EXE contains only compiled C# and dependency-pin JSON. `installer/*.cs` is the
complete corresponding installer source, licensed GPL-3.0. Upstream Lovely,
Steamodded and Steam keep their own licences.

Developer diagnostic arguments: `--self-test <result.txt>` checks safe archives,
hashes, transactions and rollback in isolated temporary folders;
`--smoke-test <result.txt>` renders the actual Windows form and closes it.
CI builds and runs both checks. `--network-test <result.txt>` checks the
public release API; `--install-test <game> <result.txt>`
performs a real release install against the explicitly supplied game folder.
