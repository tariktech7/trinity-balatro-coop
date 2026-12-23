# Entwicklungsleitfaden

- Vollständige Arbeitsregeln, Codegraph und Aufgabenliste stehen im Repository
  in `CLAUDE.md`. Das gilt für alle KIs.
- `Trinity/` ist der Quellcode der Mod, `installer/` der Windows-Installer.
- Prüfe vor Änderungen den [Entwicklungsablauf](CONTRIBUTING.md), den
  [Projektstand](docs/STATUS.md) und die [bekannten Grenzen](KNOWN_ISSUES.md).
- Spielmechanik, Karten und Wertung laufen im Originalspiel. Änderungen am
  Koop-Transport müssen die Host-Autorität und verdeckte Spielinformationen
  erhalten. Die [Architektur](docs/ARCHITECTURE.md) beschreibt die Zuständigkeiten.
- Bewahre lokale Spielstände, fremde Mods und die Spiel-EXE. Führe native
  Prüfläufe mit einer isolierten Testkonfiguration aus und kennzeichne lokale
  Fixtures getrennt von Tests mit echten Steam-Clients.
- Verwende `tools/Test-Native.ps1` für Lua-Regressionen und
  `tools/Check-Repository.ps1` vor dem Upload. Liefere Änderungen an der Mod
  zusammen mit dem geprüften Sachstand in `docs/STATUS.md`.
- Logs, Entwicklerzugänge, lokale Archive und extrahierte Spielressourcen
  gehören nicht in Git oder in Releases. Behalte die Quellenangaben und
  Lizenzen des Steam-Transports bei.
