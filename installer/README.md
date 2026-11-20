# TRINITY Setup 2.2.1 / Windows x64

Download **TRINITY-Setup.exe** from the [latest release](https://github.com/JoyBoyra/trinity-balatro-coop/releases/latest) and double-click it. This is a compiled
C# Windows application. It does not host PowerShell, extract scripts, run a shell
or require Git, Python, an SDK or a separate runtime installation on Windows 10/11.
The Windows .NET Framework is used directly. No command line is needed.

1. Check the detected Balatro folder or choose the folder containing Balatro.exe.
2. For the current private repository, click **Mit GitHub anmelden**. The app opens
   GitHub in your default browser and copies the displayed one-time device code.
   Confirm that code and authorize the official GitHub CLI on GitHub yourself.
   The app waits, detects completion and returns to the installer automatically.
   Then click **Installieren / Updaten**. Later launches remember the login choice.
   Public releases work without signing in.
3. Use the **Anime-Kartenpaket installieren** checkbox to include or omit the
   cosmetic textures. To change your choice later, set the checkbox and update.
4. Close Balatro and click **Installieren / Updaten**. Lovely, Steamodded and
   TRINITY are downloaded, verified and installed. Use the same button for updates.

The GitHub password is entered only on github.com. The official GitHub CLI handles
OAuth and its own credential storage; the app never asks for or extracts tokens.
If the CLI is missing, a pinned SHA-256-verified official binary is installed
automatically, without a console window. Existing repository access is required.
Cancelling login stops the pending request and returns to the usable app.
This uses GitHub's device flow, not a custom registered TRINITY OAuth application.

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
See the [Windows warning guide](../INSTALL_WINDOWS_STEAM.md#windows-meldet-einen-unbekannten-herausgeber-oder-eine-bedrohung).

Both players need identical mod files and a new lobby after an update. Older
co-op checkpoints remain bound to their original build. Releases are development
builds until the real multi-client acceptance gates are complete.

## Building and checking source (developers only)

`tools/Build-Installer.ps1` uses Windows' C# compiler to build the EXE and release
manifest. This build helper is not embedded in or launched by the application.
The EXE contains only compiled C# and dependency-pin JSON. `installer/*.cs` is the
complete corresponding installer source, licensed GPL-3.0. Upstream Lovely,
Steamodded, GitHub CLI and Steam keep their own licences.

Developer diagnostic arguments: `--self-test <result.txt>` checks safe archives,
hashes, transactions, rollback and process deadlines in isolated temporary folders;
`--smoke-test <result.txt>` renders the actual Windows form and closes it.
CI builds and runs both checks. `--network-test <result.txt>` checks the private
release API using existing GitHub CLI login; `--install-test <game> <result.txt>`
performs a real private-release install against the explicitly supplied game folder.
