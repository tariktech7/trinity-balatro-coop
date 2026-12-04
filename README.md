<p align="center">
  <img src="docs/branding/trinity.svg" alt="TRINITY" width="110" height="110">
</p>

<h1 align="center">TRINITY</h1>

<p align="center">
  <b>Koop-Runs für bis zu vier Spieler und Memory Poker für zwei — als Mod für die Steam-Version von Balatro.</b>
</p>

<p align="center">
  <a href="https://github.com/JoyBoyra/trinity-balatro-coop/releases/latest"><img alt="Download" src="https://img.shields.io/badge/Download-Release-2ea44f?style=flat-square"></a>
  <a href="CHANGELOG.md"><img alt="Version" src="https://img.shields.io/badge/Version-0.4.14--dev-3b82f6?style=flat-square"></a>
  <img alt="Balatro 1.0.1o" src="https://img.shields.io/badge/Balatro-1.0.1o-ef4444?style=flat-square">
  <a href="INSTALL_WINDOWS_STEAM.md"><img alt="Windows und macOS" src="https://img.shields.io/badge/Windows%20%7C%20macOS-Steam-8b5cf6?style=flat-square"></a>
  <a href="LICENSES.md"><img alt="Lizenz GPL-3.0" src="https://img.shields.io/badge/Lizenz-GPL--3.0-6b7280?style=flat-square"></a>
</p>

<p align="center">
  <a href="https://github.com/JoyBoyra/trinity-balatro-coop/releases/latest"><b>Herunterladen</b></a> ·
  <a href="INSTALL_WINDOWS_STEAM.md">Windows</a> ·
  <a href="INSTALL_MACOS_STEAM.md">macOS</a> ·
  <a href="CHANGELOG.md">Änderungen</a> ·
  <a href="KNOWN_ISSUES.md">Bekannte Grenzen</a>
</p>

<a href="docs/screenshots/coop-table.png">
  <img src="docs/screenshots/coop-table.png" alt="Koop-Tisch in Balatro mit eigenem Blatt, gemeinsamem Blind-Ziel und drei Mitspieler-Vorschauen" width="100%">
</a>

Jeder spielt im Koop die eigenen Hände, Joker und den eigenen Shop. Das Team
arbeitet auf ein gemeinsames Blind-Ziel hin — gewertet wird weiterhin mit dem
originalen Balatro auf dem PC, der die Hand gespielt hat.

## Auf einen Blick

| Koop für 2–4 | Memory Poker für 2 | Technik |
| --- | --- | --- |
| Eigene Hände, Abwürfe, Geld und Shops. Gemeinsames Blind-Ziel, Teamjoker, Transfers und einstimmige Entscheidungen. | Beide prägen sich dasselbe 4×4-Raster ein und kombinieren zwei verdeckte Karten mit drei Bankkarten. Best-of-Runden und Allzeitbilanz. | Native Wertung auf jedem Client, Host nur als Abrechnung. Steam-Transport ohne eigenen Server, Checkpoints und Live-Vorschau der Mitspieler. |

## Spielmodi

Der Host wählt den Modus in der Lobby. Deck und Einsatz kommen aus dem
Original; die Koop-Leiter wird pro Deck und Konto geführt. Die 24 Trinity-Joker
liegen in jedem Koop-Modus im Pool — der Modus **Trinity** ergänzt 16 Chains,
sechs Team-Boss-Blinds und die Shop-Steuer.

| Modus | Charakter |
| --- | --- |
| **Classic** | Koop auf den Originalinhalten: persönliche Hände, Shops und Geld, ein gemeinsames Ziel. |
| **Trinity** | Zusätzlich Chains, Team-Boss-Blinds und Shop-Steuer für erfahrene Gruppen. |
| **Hardcore** | Härtere Skalierung: Teamziel ×1,25 und kein Kartenverschenken. |
| **Endless** | Kein Abschluss nach Ante 8 — das Team spielt weiter, solange es besteht. |
| **Quick Run** | Sieg nach Ante 4 für eine kurze gemeinsame Runde. |

Das Teamziel skaliert mit der Sitzzahl: **2,1×** bei zwei, **3,3×** bei drei und
**4,6×** bei vier Spielern. Balatros Boss-, Deck- und Einsatzregeln bleiben
unverändert. Details: [Koop-Runs und Balance](docs/RUNS_AND_SKINS.md).

## Memory Poker

Ein eigenständiges Duell in derselben Lobby: Beide sehen dasselbe Raster, wählen
gleichzeitig und decken erst nach der Bestätigung des anderen auf. Die stärkere
Pokerhand gewinnt die Runde; Gleichstände werden neu ausgeteilt.

<a href="docs/screenshots/memory-poker.png">
  <img src="docs/screenshots/memory-poker.png" alt="Memory Poker mit verdecktem 4×4-Raster, Bankkarten und Markierungen beider Spieler" width="100%">
</a>

## Installation

| Download | Verwendung |
| --- | --- |
| `TRINITY-Setup.exe` | Automatische Installation und Updates unter Windows. |
| `TRINITY-Setup-macOS.zip` | Nativer Installer für Apple Silicon und Intel ab macOS 13. |
| `TRINITY-<Version>.zip` | Manuelle Installation ohne Setup. |
| `SHA256SUMS.txt` | Prüfsummen für alle Downloads. |

Alle Downloads liegen im [aktuellen Release](https://github.com/JoyBoyra/trinity-balatro-coop/releases/latest).
Das Repository ist privat — zum Herunterladen ist eine GitHub-Anmeldung mit
Repository-Zugriff nötig.

**In drei Schritten**

1. Setup oder Mod-ZIP installieren und Balatro starten.
2. Im Hauptmenü **Co-op → Host → Lobby erstellen**, Deck und Modus wählen.
3. Freunde einladen — über die Steam-Freundesliste oder mit dem sechsstelligen Code.

Ein eigener Server ist nicht nötig: Die Verbindung läuft über Steam.

**Voraussetzungen**

- Balatro über Steam (App 2379780), auf jedem Rechner eine eigene Kopie.
- Windows 10/11 x64 oder macOS 13+ auf Apple Silicon oder Intel.
- Bei allen Mitspielern derselbe TRINITY-Build.
- Das Setup ist unsigniert. Meldet Windows einen unbekannten Herausgeber, nimm
  das Mod-ZIP — [Hinweise zu SmartScreen](INSTALL_WINDOWS_STEAM.md#windows-meldet-einen-unbekannten-herausgeber-oder-eine-bedrohung).

## Stand

TRINITY ist ein Entwicklungsstand (`0.4.14-dev`, keine Stable-Freigabe). 164
lokale Prüfungen bestehen; die vollständige Abnahme mit getrennten Steam-Clients
steht aus. Was geprüft ist und was nicht, steht im [Testbericht](TEST_REPORT.md)
und in den [bekannten Grenzen](KNOWN_ISSUES.md).

Die Screenshots stammen aus der lokalen Ingame-QA.

## Mitwirken und Dokumentation

[Entwicklungsablauf](CONTRIBUTING.md) · [Architektur](docs/ARCHITECTURE.md) ·
[Projektplan](docs/PROJECT_PLAN.md) · [Aktueller Stand](docs/STATUS.md) ·
[Kompatibilität](docs/COMPATIBILITY.md) · [Checkpoints](docs/SAVE_FORMAT.md) ·
[Sicherheitsmeldungen](SECURITY.md)

## Lizenz

GNU GPL v3. Der Steam-Transport leitet von Dallowin ab (GPL-3.0, siehe
[Trinity/CREDITS.md](Trinity/CREDITS.md)). Balatro und alle Originalinhalte
gehören ihren Rechteinhabern; TRINITY ist kein offizielles Produkt von
LocalThunk oder Playstack.
