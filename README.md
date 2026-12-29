<p align="center">
  <img src="docs/branding/trinity.svg" alt="TRINITY" width="110" height="110">
</p>

<h1 align="center">TRINITY</h1>

<p align="center">
  <b>Co-op runs for up to four players and Memory Poker for two — a mod for the Steam version of Balatro.</b>
</p>

<p align="center">
  <a href="https://github.com/tariktech7/trinity-balatro-coop/releases/latest"><img alt="Download" src="https://img.shields.io/badge/Download-Release-2ea44f?style=flat-square"></a>
  <a href="CHANGELOG.md"><img alt="Version" src="https://img.shields.io/badge/Version-0.5.9--dev-3b82f6?style=flat-square"></a>
  <img alt="Balatro 1.0.1o" src="https://img.shields.io/badge/Balatro-1.0.1o-ef4444?style=flat-square">
  <a href="INSTALL_WINDOWS_STEAM.md"><img alt="Windows and macOS" src="https://img.shields.io/badge/Windows%20%7C%20macOS-Steam-8b5cf6?style=flat-square"></a>
  <a href="LICENSES.md"><img alt="GPL-3.0 license" src="https://img.shields.io/badge/License-GPL--3.0-6b7280?style=flat-square"></a>
</p>

<p align="center">
  <a href="https://github.com/tariktech7/trinity-balatro-coop/releases/latest"><b>Download</b></a> ·
  <a href="INSTALL_WINDOWS_STEAM.md">Windows</a> ·
  <a href="INSTALL_MACOS_STEAM.md">macOS</a> ·
  <a href="CHANGELOG.md">Changes</a> ·
  <a href="KNOWN_ISSUES.md">Known limits</a>
</p>

<a href="docs/screenshots/coop-table.png">
  <img src="docs/screenshots/coop-table.png" alt="Co-op table in Balatro with your own hand, a shared Blind target and three teammate previews" width="100%">
</a>

In co-op everyone plays their own hands, Jokers and shop. The team works toward a
single Blind target, while scoring stays with vanilla Balatro on the PC that
played the hand.

## At a glance

| Co-op for 2–4 | Memory Poker for 2 | Under the hood |
| --- | --- | --- |
| Own hands, discards, money and shops. One shared Blind target, team Jokers, transfers and unanimous decisions. | Both players memorize the same 4×4 grid and combine two hidden cards with three bank cards. Best-of rounds and an all-time record. | Native scoring on every client, the host only keeps the books. Steam transport without a dedicated server, checkpoints and live teammate previews. |

## Game modes

The host picks the mode in the lobby. Decks and Stakes come from the base game;
the co-op ladder is tracked per Deck and account. All 20 Trinity Jokers sit in
every co-op mode's pool — **Trinity** adds 16 Chains, six team Boss Blinds and
the shop tax.

| Mode | What it is |
| --- | --- |
| **Classic** | Base rules with personal hands, shops and money; no Chains, team Boss Blinds or shop tax. |
| **Trinity** | Adds Chains, team Boss Blinds and the shop tax for experienced groups. |
| **Hardcore** | Tighter scaling: team target ×1.25 and no gifting hands. |
| **Endless** | No finish after Ante 8 — the team keeps going while it lasts. |
| **Quick Run** | Win after Ante 4 for a short session. |

The team target scales with the number of seats: **2.1×** at two, **3.3×** at
three and **4.6×** at four players. Balatro's Boss, Deck and Stake rules stay
untouched. Details: [Co-op runs and balance](docs/RUNS_AND_SKINS.md).

## Memory Poker

A stand-alone duel inside the same lobby: both players see the same grid, pick at
the same time and only reveal once the other side confirms. The stronger poker
hand takes the round; ties are redealt.

<a href="docs/screenshots/memory-poker.png">
  <img src="docs/screenshots/memory-poker.png" alt="Memory Poker with a hidden 4×4 grid, bank cards and both players' marks" width="100%">
</a>

## Installation

| Download | Use |
| --- | --- |
| `TRINITY-Setup.exe` | Automatic install and updates on Windows. |
| `TRINITY-Setup-macOS.zip` | Native installer for Apple Silicon and Intel on macOS 13+. |
| `TRINITY-<version>.zip` | Manual install without the Setup. |
| `SHA256SUMS.txt` | Checksums for every download. |

All downloads live in the [latest release](https://github.com/tariktech7/trinity-balatro-coop/releases/latest).
No GitHub account is needed, neither for the download nor for updates.
Verify the files from the folder that contains them with
`sha256sum -c SHA256SUMS.txt` (on Windows use `Get-FileHash`).

**Three steps**

1. Install the Setup or the mod ZIP and launch Balatro.
2. In the main menu open **Co-op → Host → Create lobby**, then pick a Deck and mode.
3. Invite friends — through the Steam friends list or with the six-character code.

No dedicated server is needed: the connection runs through Steam.

**Phones:** LAN is the transport there, and it needs no config. **Join** lists
the open lobbies in the same Wi-Fi (three at a time), so a match usually needs
one tap; the
six-character code and a direct host address stay available for networks that
isolate clients. The transport is tested over loopback, but no phone build has
been run yet; [docs/MOBILE.md](docs/MOBILE.md) covers the build steps and the
limits, and internet play plus host handover stay desktop-only. A newer IPA
is built to install over the existing app (same bundle ID, higher iOS version)
and keep saves and mods; the first launch after an update recopies the bundled
mods, so deleting the app is not part of an update. The in-place update itself
still needs a device report.

After the first install, **Co-op → Check for updates** installs new versions
without opening the Setup. Balatro closes for the update and reopens through
Steam. No account or login is needed.

**Requirements**

- Balatro on Steam (app 2379780), one copy per PC.
- Windows 10/11 x64 or macOS 13+ on Apple Silicon or Intel.
- The same TRINITY build on every PC.
- The Setup is unsigned. If Windows reports an unknown publisher, use the mod
  ZIP — [notes on SmartScreen](INSTALL_WINDOWS_STEAM.md#windows-reports-an-unknown-publisher-or-a-threat).

## Status

TRINITY is in development (`0.5.9-dev`, no stable release). 299 local checks
pass; the full acceptance run with separate Steam clients is still open. What is
covered and what is not: [test report](TEST_REPORT.md) and
[known limits](KNOWN_ISSUES.md).

The screenshots come from local in-game QA.

## Contributing and documentation

[Development workflow](CONTRIBUTING.md) · [Architecture](docs/ARCHITECTURE.md) ·
[Project plan](docs/PROJECT_PLAN.md) · [Current status](docs/STATUS.md) ·
[Compatibility](docs/COMPATIBILITY.md) · [Checkpoints](docs/SAVE_FORMAT.md) ·
[Security reports](SECURITY.md)

## Made by

- [JoyBoyra](https://github.com/JoyBoyra): started the project; first native mod,
  Steam invitations and code join, anime deck skins, native hand sequence.
- [tariktech7](https://github.com/tariktech7): co-op modes, team Jokers, menus,
  installer and releases.

Early commits by "TRINITY contributors" come from this team.

## License

GNU GPL v3. The Steam transport derives from Dallowin's GPL-3.0 code (see
[Trinity/CREDITS.md](Trinity/CREDITS.md)). Balatro and all original content
belong to their rights holders; TRINITY is not an official LocalThunk or
Playstack product.
