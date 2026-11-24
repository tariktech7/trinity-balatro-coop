<img src="docs/branding/trinity.svg" alt="TRINITY" width="84" height="84">

# TRINITY für Balatro

TRINITY ergänzt die Steam-Version von Balatro um **Koop-Runs für bis zu vier Spieler**
und **Memory Poker als Duell für zwei**. Jeder spielt im Koop die eigenen Hände und
nutzt den eigenen Shop. Das Team arbeitet auf ein gemeinsames Blind-Ziel hin.

[**Aktueller Release**](https://github.com/JoyBoyra/trinity-balatro-coop/releases/latest) ·
[Windows](INSTALL_WINDOWS_STEAM.md) · [macOS](INSTALL_MACOS_STEAM.md) ·
[Änderungen](CHANGELOG.md)

![Balatro-Koop mit gemeinsamem Blind-Ziel, eigener Hand und drei Partnervorschauen](docs/screenshots/coop-table.png)

## Installation

| Download | Verwendung |
| --- | --- |
| `TRINITY-<Version>.zip` | Empfohlener Download. [Manuelle Installation](INSTALL_WINDOWS_STEAM.md#manuelle-installation) ohne TRINITY-Setup. |
| `TRINITY-Setup.exe` | Automatische Installation und Updates unter Windows. Bei einer Edge-Rufwarnung das Mod-ZIP verwenden. |
| `TRINITY-Setup-macOS.zip` | [Nativer Installer für macOS](INSTALL_MACOS_STEAM.md), Apple Silicon und Intel ab macOS 13. |
| `SHA256SUMS.txt` | Prüfsummen für die Downloads. |

Alle Mitspieler benötigen denselben Mod-Build und Steam-Balatro. Ältere
Koop-Checkpoints lassen sich mit ihrem ursprünglichen Build fortsetzen. Der
aktuelle Installer ist unsigniert. [Hinweise zu Windows-Meldungen](INSTALL_WINDOWS_STEAM.md#windows-meldet-einen-unbekannten-herausgeber-oder-eine-bedrohung).

## Spielmodi

Öffne **Koop** im Hauptmenü. Der Host erstellt eine Lobby und teilt den
sechsstelligen Lobby-Code oder lädt über Steam ein. Gäste treten über
**Join** bei. Der Host wählt Modus und Spielregeln.

- **Koop-Runs** bieten Classic, Trinity, Hardcore, Endless und Quick Run. Je nach
  Modus kommen Team-Chains, Karten- und Geldtransfers sowie gemeinsame Joker hinzu.
- **Memory Poker** lässt beide Spieler dasselbe 4×4-Raster einprägen. Danach
  kombinieren sie zwei verdeckte Rasterkarten mit den drei Bankkarten. Die
  stärkere Pokerhand gewinnt die Runde.

![Memory Poker mit verdecktem 4×4-Raster und farbigen Markierungen für beide Spieler](docs/screenshots/memory-poker.png)

Die Screenshots stammen aus der lokalen Ingame-QA. Die vollständige
Online-Abnahme mit getrennten Steam-Konten steht aus.

## Mitwirken

[Entwicklungsablauf](CONTRIBUTING.md) · [Architektur](docs/ARCHITECTURE.md) ·
[Projektplan](docs/PROJECT_PLAN.md) · [Testbericht](TEST_REPORT.md) ·
[Bekannte Grenzen](KNOWN_ISSUES.md) · [Sicherheitsmeldungen](SECURITY.md)

[GNU GPL v3 und Quellenangaben](LICENSES.md).
