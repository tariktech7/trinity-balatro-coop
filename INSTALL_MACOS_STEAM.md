# Installing on macOS with Steam

**Requirements** are macOS 13 or newer, Steam and a copy of Balatro installed
through Steam. The Setup runs on Apple Silicon and Intel. If the Steam version
needs Rosetta on an Apple Silicon Mac, follow the macOS prompt on launch.

1. Download **TRINITY-Setup-macOS.zip** from the
   [current release](https://github.com/JoyBoyra/trinity-balatro-coop/releases/latest).
   Unpack the archive and open **TRINITY Setup**.
2. For private releases, choose **Sign in with GitHub**. Confirm the displayed
   one-time code in the browser with an account that has repository access.
3. Close Balatro. Check the detected game folder or use **Choose** to select the
   Steam folder containing **Balatro.app**. Steam shows it under
   **Manage → Browse local files**.
4. Uncheck the anime card pack if you do not want it and click **Install /
   Update**. Setup verifies the downloads and installs TRINITY, Steamodded and
   the matching Lovely library. Existing versions are backed up under
   **Backups**.
5. Click **Copy Steam launch option** and paste the text once into Steam under
   **Balatro → Properties → General → Launch Options**. Back up your own launch
   options first if you have any. Start Balatro with **Play** in Steam. Open
   **Co-op** in the main menu.

For updates, close Balatro and open the same Setup. Running co-op sessions still
need the same mod build and the same Steamodded version on every player's PC. A
joint test run with separate Steam clients on macOS and Windows is still open.

## When co-op gets no Steam connection

Close Balatro, install with the current Setup and start the game from the Steam
library. If the co-op menu still shows a message, report the displayed code and
the TRINITY version. The codes distinguish the game context (STEAM-APP), the
library (STEAM-LIB), the user account (STEAM-USER) and the network functions
(STEAM-NET).

## When macOS flags the Setup

The app carries a local code signature and is not notarized by Apple. macOS may
therefore show a warning on first launch. Compare the SHA-256 checksum of the ZIP
with **SHA256SUMS.txt** in the same release. Apple describes how to allow a
verified app in
[Privacy & Security](https://support.apple.com/102445).

## Backups and removal

Setup opens its backups through **Backups**. The TRINITY mod lives in
`~/Library/Application Support/Balatro/Mods/Trinity`. The Lovely library
`liblovely.dylib` and the two files `trinity-launch.sh` and
`trinity-architecture.txt` sit next to **Balatro.app**. The game bundle, solo
saves and other mod folders stay untouched.

To remove everything, close Balatro first and delete the TRINITY launch option
from Steam. Remove the TRINITY mod folder and the two TRINITY launch files. If
Lovely or Steamodded were already used for other mods, restore the original files
from the backup. Then play through Steam again.
