# Installing on Windows with Steam

For a download without the TRINITY Setup, take the mod ZIP from the
[current release](https://github.com/JoyBoyra/trinity-balatro-coop/releases/latest)
and follow the [manual installation](#manual-installation). If Lovely and
Steamodded are already in place, replacing the `Trinity` folder is enough.

## Setup / updater

Double-click [TRINITY-Setup.exe from the current release](https://github.com/JoyBoyra/trinity-balatro-coop/releases/latest):
a regular Windows app, no PowerShell scripts and no PowerShell runtime. Check the
game folder and choose Install / Update. If Steam or Balatro is missing, the
installer leads to the official Steam setup; signing in and buying the game happen
at Steam. Lovely, Steamodded and Trinity are then installed and verified.
Public releases need no GitHub login. For the current private repository, click
**Sign in with GitHub**. The app opens the browser and copies the displayed
one-time code. Confirm it on GitHub; the app detects completion and returns to
the installation. The login is remembered for updates. Only accounts with
repository access can download private releases.

Balatro must be closed for updates. Solo saves and other mods stay untouched;
old mod folders and loaders go to the local installer backup. Co-op checkpoints
are bound to the source build: finish running runs before updating and continue
old intermediate states with the backed-up old build if needed. The installer
and the mod ZIP ship in the same release with a SHA-256 list.

## Windows reports an unknown publisher or a threat

**"This file isn't commonly downloaded"** is a SmartScreen reputation warning.
The rating considers download history, the file and the publisher. The release
page states the signature status. When you see this message, use the
[mod ZIP](#manual-installation). Even a valid signature can trigger a reputation
warning for a new file.
[Microsoft on SmartScreen and signatures](https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/smartscreen-reputation).

A virus detection shows a detection name and the affected file in Windows
protection history. A report about `winmm.dll` concerns the separately obtained
Lovely loader. For a concrete detection, note the filename, the version number
and the detection name for the review. The publisher can have possible false
positives checked at [Microsoft Security Intelligence](https://www.microsoft.com/en-us/wdsi/filesubmission).
The checksums in the release show whether the download matches the published file.

## Manual installation

The versioned mod ZIP from the [current release](https://github.com/JoyBoyra/trinity-balatro-coop/releases/latest)
contains the `Trinity/` folder.

This guide assumes your own Steam installation of Balatro. Lovely, Steamodded and
Trinity must be set up separately on every PC. A downloaded copy of the source
does not install the mod by itself. The full online acceptance run is still open.
Back up `%APPDATA%/Balatro` before testing; every participant needs their own
legitimate Balatro copy and their own Steam account. Balatro is app 2379780 in the
Steam store.

1. Download Lovely **v0.10.0** from the official release:
   https://github.com/ethangreen-dev/lovely-injector/releases/tag/v0.10.0
   Place the Windows x64 `winmm.dll` next to the real Steam `Balatro.exe`.
   Default: `C:/Program Files (x86)/Steam/steamapps/common/Balatro/`.
   Do not replace Balatro.exe and do not disable security software.
2. Pinned Steamodded source archive:
   https://github.com/Steamodded/smods/archive/6916f1e5cebcd39c2bf7689c765026ae88753594.zip
   Extract it to `%APPDATA%/Balatro/Mods/Steamodded/`. `lovely/` and `version.lua`
   must sit directly inside it. Reported runtime: `26.1104.0~dev-c`.
3. From this package, copy only the **Trinity/** folder to
   `%APPDATA%/Balatro/Mods/Trinity/`. `Trinity.json`, `main.lua` and
   `lovely.toml` sit directly inside it, without a second nested folder.
4. Tested baseline: only the pinned Steamodded plus Trinity. Back up and disable
   other multiplayer and big-number mods first; see COMPATIBILITY.md.
   There is no additional network server and no separately installed Steam
   library: the transport uses the Steam DLL of the game you bought.
5. Keep Steam signed in, **launch Balatro from Steam → Co-op → Host or Join**.
   To check the mod alone, enable expert mode under Host → More options and use
   Try content → Start solo content test. No teammates are simulated.
   Normal solo play stays available from the original Play menu.
6. Under Host → Create lobby, open a lobby. Game Mode picks the mode, Game rules
   opens the matching settings. Invite players shows the lobby code and Steam
   invites. The six-character code can also be clicked directly in the lobby
   header. Guests enter the code under Join. Joining by code needs no Steam
   friendship, but does need your own Steam Balatro. An identical source/mod
   fingerprint is mandatory. Guests choose Ready; the host starts with 2–4
   connected players. Invite/join across separate clients is UNVERIFIED.
7. Play normal Balatro hands and contribute real scores to the team chip target.
   Select/Skip unanimously; Shop Next Round toggles Ready/Not ready. The team menu
   holds accepted transfers; Rules/Chains shows effects and limits.

The local Balatro.exe in the working folder and earlier standalone prototypes are
not part of this installation. There is no Trinity launcher or EXE. The ZIP
contains source code, guides and the GPL license, no original game assets.

Recovery: Co-op → Host or Join → Restore save. The original host and the guests
must load matching local saves under the original Steam accounts. Details and
limits in docs/SAVE_FORMAT.md; a shared recovery test is still open. Solo is not
overwritten by a co-op checkpoint.

Uninstalling with Balatro closed: remove only the Trinity mod folder. Keep
`Balatro/Trinity` checkpoints and backups if needed. Lovely and Steamodded can
stay for other mods. When removing Lovely, delete only the added proxy DLL, never
game or Steam DLLs. Solo saves are not part of the mod package.
