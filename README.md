<p align="center">
  <img src="docs/branding/trinity.svg" alt="TRINITY jester logo on a red and blue swirl" width="104" height="104">
</p>

<h1 align="center">TRINITY</h1>

<p align="center">A Balatro mod for Steam with co-op runs for two to four players and a Memory Poker duel for two.</p>

<p align="center">
  <a href="https://github.com/tariktech7/trinity-balatro-coop/releases/latest"><strong>Download TRINITY</strong></a>
  · <a href="#installation">Windows and macOS setup</a>
</p>

<p align="center">
  <a href="https://cdn.jsdelivr.net/gh/tariktech7/trinity-balatro-coop@main/docs/media/trinity-trailer.mp4"><img src="docs/media/trinity-preview.webp" alt="Animated preview of a TRINITY co-op run. Open the full gameplay trailer." width="960" height="540"></a>
  <br>
  <a href="https://cdn.jsdelivr.net/gh/tariktech7/trinity-balatro-coop@main/docs/media/trinity-trailer.mp4">Watch the full trailer</a>
</p>

## Start in three steps

1. Download Setup, install TRINITY and launch Balatro from Steam.
2. Open **Co-op → Host → Create lobby**. Choose a deck and game mode.
3. Invite a friend through Steam or share the six-character lobby code. Your friend can enter it under **Co-op → Join**.

<p align="center">
  <img src="docs/screenshots/lobby.png" alt="TRINITY lobby with player seats, game settings and an Invite players button" width="760">
</p>

## What you can do

### Play a run together

Play your own hands and combine your scores to beat each round, called a Blind. The live preview normally hides unplayed cards. While a teammate scores, hover over a face-up Joker to see its current values.

### Vote on Blinds

Vote to play or skip a Blind. A circle in each player's color appears on their chosen button, and the side panel lists the votes. The team moves on once everyone agrees.

<table>
  <tr>
    <td><img src="docs/screenshots/coop-table.png" alt="Co-op table with your hand, the shared score target and live teammate previews" width="480"></td>
    <td><img src="docs/screenshots/blind-vote.png" alt="Colored player circles on the Play and Skip buttons during a Blind vote" width="480"></td>
  </tr>
</table>

### Continue with every group

**Co-op → Continue** keeps the latest run for each group you play with. Your run with Alex stays there while you play another one with Alex and Sam. Pick a run from the scrollable list and reopen it together.

### Send money and offers

Offer a teammate money, a consumable card or a hand they can play. Choose how much money to send with a slider. Your teammate can accept or decline from the side of the table.

### Buy a Team Joker

Your team shares one Team Joker slot. Everyone must agree to the purchase and pay their share.

<table>
  <tr>
    <td><img src="docs/screenshots/offer.png" alt="Incoming offer panel with Accept and Decline buttons" width="480"></td>
    <td><img src="docs/screenshots/team-joker.png" alt="The Team Joker window showing All Hands In and its effect" width="480"></td>
  </tr>
</table>

| Team Joker | Base price | Effect |
| --- | --- | --- |
| **The Handshake** | $50 per player | Scores the best hand from the cards everyone played, including card bonuses and each player's first and last eligible Joker. |
| **The Trader** | $50 per player | Reveals teammates' hands on activation and lets the team agree to up to three card swaps per Blind. |
| **Jokermania** | $50 per player | Gives each player a chance to borrow teammates' scoring Jokers for one hand per Blind. |
| **All Hands In** | $50 per player | Uses the sum of everyone's levels for each poker hand; your level-ups raise only your own level (and the sum). |

<table>
  <tr>
    <td><img src="docs/screenshots/team-jokers.png" alt="The four Team Joker cards side by side: The Handshake, The Trader, Jokermania and All Hands In" width="480"></td>
    <td><img src="docs/screenshots/handshake.png" alt="The Handshake score breakdown shows the shared hand and each Joker's contribution" width="480"></td>
  </tr>
</table>

### Find Trinity Jokers and build Chains

All five co-op modes add 20 Trinity Jokers to the regular Joker pool. In Trinity mode, 16 Team Chains reward specific sequences of hands played by different teammates.

### Play Memory Poker

In this separate two-player duel, both players memorize the same 4×4 grid. Once the cards turn face down, each player picks two and combines them with three shared cards. The stronger poker hand wins the round.

<p align="center">
  <img src="docs/screenshots/memory-poker.png" alt="Memory Poker table with a face-down grid, player selections and three shared cards" width="760">
</p>

## Game modes

The host chooses a co-op mode in the lobby. An Ante is a stage of the run that ends with a Boss Blind.

| Mode | Rules |
| --- | --- |
| **Classic** | Use the base game's Blind rules through Ante 8. |
| **Trinity** | Play through Ante 8 with Team Chains and six extra Boss Blinds, including one that raises shop prices. |
| **Hardcore** | Play through Ante 8 with a 25% higher team target and no hand transfers. |
| **Endless** | Keep playing past Ante 8 for as long as the team can clear Blinds. |
| **Quick Run** | Finish at the Ante 4 Boss. Wins do not unlock higher stakes. |

<details>
<summary>Team targets and stake unlocks</summary>

The team target is 2.1 times the solo target for two players, 3.3 times for three and 4.6 times for four. Hardcore multiplies that target by another 1.25. Eligible co-op wins unlock the next difficulty for that deck. See [co-op runs, balance and optional card skins](docs/RUNS_AND_SKINS.md).

</details>

## Installation

Download Setup or the manual mod ZIP from the [latest release](https://github.com/tariktech7/trinity-balatro-coop/releases/latest). Setup installs Lovely, Steamodded and TRINITY. The manual guides cover the same dependencies.

| Platform | Setup file | Requirements and guide |
| --- | --- | --- |
| Windows | `TRINITY-Setup.exe` | Windows 10 or 11 (64-bit). [Windows guide](INSTALL_WINDOWS_STEAM.md) |
| macOS | `TRINITY-Setup-macOS.zip` | macOS 13 or later, Apple Silicon or Intel. [macOS guide](INSTALL_MACOS_STEAM.md) |

On desktop, each player needs their own Steam account and copy of Balatro (app 2379780, version 1.0.1o or later). Everyone needs TRINITY 0.5.12-dev and the same Steamodded version. Steam handles the connection, so you can play without a dedicated server.

<details>
<summary>Manual install and checksum verification</summary>

Download `TRINITY-<version>.zip` and follow the guide for your system. The release includes `SHA256SUMS.txt` for the download files. Compare the SHA-256 hash with the matching entry before installing.

- Windows PowerShell for the Setup file
  `Get-FileHash -Algorithm SHA256 .\TRINITY-Setup.exe`
- macOS Terminal to check the downloaded files
  `shasum -a 256 -c SHA256SUMS.txt`

See the [installer notes](installer/README.md) and [compatibility details](docs/COMPATIBILITY.md).

</details>

## FAQ

**Is TRINITY free?** Yes. Downloads and updates are available without a GitHub account. Balatro is sold separately.

**Does every player need Balatro?** Yes. Each desktop player needs a copy on their own Steam account.

**Can I play on a phone?** There is an experimental Android and iOS build path for local play on the same Wi-Fi. You build the app from your own Steam copy. Phone play and in-place phone updates have never been confirmed on a device. Internet play and host handover are desktop features. See the [mobile guide](docs/MOBILE.md).

**Why does Windows show a warning?** The Windows installer is unsigned and may trigger SmartScreen. If Windows warns you, use the manual mod ZIP and verify its checksum. See the [SmartScreen notes](INSTALL_WINDOWS_STEAM.md#windows-reports-an-unknown-publisher-or-a-threat).

**What happens to my saves?** Setup leaves solo saves alone. Co-op checkpoints are stored separately and can be restored when everyone has the matching save. See the [save guide](docs/SAVE_FORMAT.md).

**How do I update?** If you used Setup, use **Co-op → Check for updates** or run Setup again with Balatro closed. For a manual install, follow the platform guide with the new ZIP. Update every player before opening a new lobby.

## Development status

**0.5.12-dev** fixes clicks on the Continue screen and passed **331 local checks**. The clicks were also checked in the game. The previous build was tested with two and four game windows over LAN on one Windows PC. Acceptance with separate Steam clients is still open. The screenshots come from local test runs of earlier builds.

[Changelog](CHANGELOG.md) · [Test report](TEST_REPORT.md) · [Known issues](KNOWN_ISSUES.md) · [Project status](docs/STATUS.md)

<details>
<summary>More documentation</summary>

- [Team Jokers](docs/COOP_JOKERS.md)
- [Development workflow](CONTRIBUTING.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Project plan](docs/PROJECT_PLAN.md)
- [Security reports](SECURITY.md)

</details>

## Contributors

- [JoyBoyra](https://github.com/JoyBoyra) started the project and built the first native mod, Steam invites and code joining, anime deck skins and the hand sequence.
- [tariktech7](https://github.com/tariktech7) built the co-op modes, Team Jokers, menus, installer and releases.

Early commits labeled “TRINITY contributors” come from this team.

## License

TRINITY's source is licensed under [GNU GPL version 3](Trinity/LICENSE.txt). The Steam transport is derived from Dallowin's GPL-3.0 code. See [transport credits](Trinity/CREDITS.md) and [licenses and artwork notes](LICENSES.md).

TRINITY is a fan project with no official affiliation with LocalThunk or Playstack. Balatro and its original content belong to their respective rights holders.
