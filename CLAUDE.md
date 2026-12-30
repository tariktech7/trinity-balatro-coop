# TRINITY: Arbeitsregeln und Aufgaben

Gilt für Claude und jede andere KI in diesem Repository. Claude ist im Auftrag
von `tariktech7` Hauptentwickler; über Veröffentlichungen und Produktfragen
entscheidet `tariktech7`. Mit ihm Deutsch, kurz und klar.

Kurzregeln stehen in [AGENTS.md](AGENTS.md), der vollständige Ablauf in
[CONTRIBUTING.md](CONTRIBUTING.md). Was dort steht, wird hier nur verlinkt.

## Projekt

TRINITY ist eine Koop-Mod für das originale Balatro (Steamodded + Lovely, Lua)
für 2 bis 4 Spieler. Das Repository ist öffentlich unter
`tariktech7/trinity-balatro-coop`. Desktop spielt über Steam,
Telefone im selben WLAN.
Die Version steht in `Trinity/Trinity.json` und `Trinity/main.lua` und muss in
beiden gleich sein.

| Bereich | Dateien |
|---|---|
| Einstieg, Ladereihenfolge | `Trinity/main.lua` |
| Lobby, Sitze, Nachrichten | `session.lua`, `new_run.lua`, `handover.lua`, `lobby_code.lua` |
| Transport | `net/steam.lua`, `net/lan.lua` (WLAN, iOS/Android) |
| Host-Autorität, Handabgabe, Punktekonto | `authority.lua`, `transactions.lua` |
| Ablauf, Blinds, Spiel-Hooks | `flow.lua`, `gameplay.lua`, `blinds.lua`, `scaling.lua` |
| Joker, Chains, Team-Joker | `content.lua`, `synergy.lua`, `coop.lua`, `handshake.lua`, `coop_runtime.lua`, `coop_ui.lua` |
| Menüs | `ui_kit.lua` (Bausteine), `ui.lua`, `run_setup.lua` (Deckauswahl), `new_run.lua`, `coop_ui.lua` |
| Anzeige | `preview.lua`, `preview_ui.lua`, `motion.lua`, `presentation.lua`, `sequence.lua`, `tally.lua`, `visual.lua` |
| Speichern, Fortschritt | `storage.lua`, `progression.lua`, `run_progress.lua` |
| Memory Poker | `memory*.lua` |
| Updater, Texte | `updater.lua`, `messages.lua`, `localization/` (15 Sprachen) |
| QA im Spiel | `qa.lua`, `*_qa.lua` |
| Installer, iOS-Build | `installer/`, `tools/*Ios*`, `tools/Make-AltStoreSite.py` |
| Tests | `tests/native/`, Start über `run.lua` |

Die Zuständigkeiten im Detail beschreibt [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Code finden: zuerst der Codegraph

Der Graph (Graphify) liegt lokal in `graphify-out/` und gehört nicht in Git.
Damit nur die nötigen Stellen lesen statt ganzer Dateien.

```
graphify extract . --code-only     # einmal anlegen, ohne KI-Aufrufe
graphify update .                  # nach Codeänderungen auffrischen
graphify def NAME                  # wo ist die Funktion definiert
graphify callers NAME              # wer ruft sie auf
graphify outline Trinity/DATEI.lua # Aufbau einer Datei
graphify query "Frage"             # Suche quer durch den Code
```

Grenzen, gemessen am 23. Dezember 2026:

- Funktionen in der Form `X = function` fehlen im Graphen. Das betrifft fast
  alle `G.FUNCS`-Hooks, vor allem in `ui.lua`. Dafür:
  `rg -n "NAME\s*=\s*function" Trinity`.
- Von 662 Funktionen der Form `function NAME` fehlen 34, meist verschachtelte.
- Dass etwas nicht benutzt wird, immer mit `rg` belegen, nie nur mit dem Graphen.

## Ablauf je Aufgabe

1. `git fetch`, `git status` und offene Issues ansehen. Hier arbeiten zwei
   Personen: nichts Fremdes überschreiben, kein Force-Push.
2. Aufgabe unten oder als Issue eintragen, wenn sie noch fehlt.
3. Bei Fehlern erst die Ursache belegen, dann mit der kleinsten vollständigen
   Änderung beheben. Zu jedem Bugfix gehört ein Test, der vorher fehlschlägt.
4. Prüfen:

   ```
   powershell -NoProfile -ExecutionPolicy Bypass -File tools/Test-Native.ps1
   powershell -NoProfile -ExecutionPolicy Bypass -File tools/Check-Repository.ps1
   ```

   Der Test braucht ein installiertes Balatro (`-SteamDir` bei anderem Pfad).
5. Bei Änderungen unter `Trinity/` ist `docs/STATUS.md` Pflicht, die CI prüft
   das. `KNOWN_ISSUES.md`, `TEST_REPORT.md` und `CHANGELOG.md` anpassen, wo
   sie betroffen sind.
6. Kleine Commits. Geprüfte Änderungen dürfen direkt auf `main`; danach die CI
   ansehen.
7. Aufgabe hier abhaken, `graphify update .` laufen lassen und berichten, was
   geprüft ist und was nicht.

## Feste Regeln

- Der Host allein führt das Punktekonto. Karten, Zufall und Wertung rechnet
  das Originalspiel. Keine zweite Poker-Wertung bauen.
- Verdeckte Informationen bleiben verdeckt: Die Vorschau sendet nie Wert oder
  Farbe von Handkarten.
- Nie Code aus dem Netz ausführen. Pakete auf Größe, Rate und Inhalt prüfen.
- Den Team-Joker-Slot nur über `T.coop_slot_area()` und `T.coop_slot_card()`
  lesen. Direkte `coop_slot.cards`-Zugriffe außerhalb von `coop_runtime.lua`
  lehnt die Repo-Prüfung ab.
- Balatros Spielgeschwindigkeit (`G.SETTINGS.GAMESPEED`) nicht für Effekte
  verstellen. `T.repair_gamespeed()` repariert nur ungültige Werte.
- Native Blind-Karten nicht durch eigene ersetzen, sie nehmen sonst keine Taps an.
- Netzwerkaufrufe dürfen die Spielschleife nie blockieren.
- Neue Texte in alle Dateien unter `Trinity/localization/` eintragen.
- Spielstände, fremde Mods und die Spiel-EXE nicht anfassen. Vor dem Ersetzen
  einer installierten Mod sichern und Balatro geschlossen halten.
- Nicht in Git: Spieldateien, Saves, Logs, Schlüssel, persönliche Pfade,
  Mailadressen und die Adresse der privaten AltStore-Quelle.
- Neue Dateien im Hauptordner oder in `tools/` brauchen einen Eintrag in
  `.gitignore` und in `tools/Check-Repository.ps1`.
- Nicht aus alten Klonen von vor der Adressbereinigung (Mitte November 2026)
  pushen.
- „Getestet“ immer genau benennen: Unit-Test, echtes Spiel, echte Clients oder
  echtes Gerät. Grüne Unit-Tests belegen kein Verhalten auf dem Telefon.

## Dauerhaft erlaubt (Tarik, 24. Dezember 2026)

- Der Hauptentwickler darf ohne Rückfrage pushen, geprüfte Versionen
  veröffentlichen und die Mod bei Tarik mit Sicherung installieren. Ein Tag
  `v<VERSION>` startet den Release-Workflow.

## Nur nach ausdrücklichem Ja von `tariktech7`

- Hochladen in die private AltStore-Quelle.
- Issues schließen, Branches oder Daten löschen, Nachrichten an Dritte.
- Kosten, Verträge, Zugangsdaten.

## Aufgaben

Stand 30. Dezember 2026, Version 0.5.12-dev, 331 lokale Checks grün. Details zu
Fehlern stehen in [KNOWN_ISSUES.md](KNOWN_ISSUES.md), die Diskussion in den Issues.

Als Nächstes:

- [ ] Ziehen der Speicherliste (Balken, Wischen) in 0.5.12-dev im Spiel prüfen.

- [ ] `campaign_suite` mit 0.5.12-dev bis zum Sieg über Ante 8 und mit
      Wiedereinstieg laufen lassen. Bisher bis Ante 8 (2 Plätze) und Runde 12 (4 Plätze).
- [ ] Fortsetzen-Liste auf dem Telefon und mit Controller bedienen.
- [ ] „Installieren und neu starten“ im Koop-Menü beim nächsten Release im
      laufenden Spiel prüfen. Die Suche nach Updates ist geprüft.
- [ ] Memory-Poker-Duell auf Optik und Übergänge durchsehen; Menüs und Lobby
      sind seit 0.5.5 im Balatro-Stil.
- [ ] Neue Kartenbewegungen über Steam, auf mehreren PCs und auf Telefonen
      ansehen.
- [ ] Balance der 20 neuen Team-Joker, der Chain-Mults, von The Handshake und
      All Hands In (seit 0.5.11-dev nur Summe, kein Mitleveln) in ganzen Runs prüfen.
- [ ] Angebots-Pop-up mit Controller und auf dem Telefon ansehen.

Test auf echten Telefonen, alle mit 0.5.12-dev:

- [ ] iOS-Update über die bestehende App, Spielstand bleibt erhalten.
- [ ] Lobby erstellen, in der Liste finden und beitreten, ohne Hänger.
- [ ] Blind-Auswahl: Karten reagieren, die Namenszeilen passen auf den Schirm.
- [ ] Run löschen und Hand werten, ohne die Abstürze `cards` und `GAMESPEED`.

Test mit echten Steam-Clients:

- [ ] Fixes nachprüfen: Einladungen, erster Blind, Vorschau der Mitspieler,
      Shop-Ausgang, Handreihenfolge.
- [ ] Steam-Fehler auf dem Mac (Fix in 0.4.13) bestätigen.
- [ ] Memory-Poker-Duell zwischen zwei Spielern.
- [ ] Komplette Runs mit 2, 3 und 4 Spielern (#4), Ausfall und
      Wiederherstellung (#5).

Lokal:

- [ ] Solo-Spielstände, Profile und Moduswechsel (#1).
- [ ] Joker, Chains und Blinds auf Randfälle (#2).
- [ ] Oberfläche, Controller und Balance der fünf Modi (#3).

Offen seit der öffentlichen Freigabe:

- [ ] Rechte an der Anime-Kartengrafik klären. Tarik hat am 29. Dezember 2026
      entschieden, sie trotzdem mit zu veröffentlichen.
- [ ] Installer signieren, sonst warnt Edge beim Download.

Erledigt:

- [x] 30. Dezember 2026. Continue-Eingabe mit Raumversatz korrigiert und Tabs sowie Fortsetzen im Spiel geprüft (0.5.12-dev).
- [x] 30. Dezember 2026. Beide Entwicklungsstände für 0.5.11-dev zusammengeführt.
      Aufrufe, Tonfilter und den Wiedereinstieg der Kampagne abgeglichen. Mit zwei
      und vier Spielfenstern geprüft, Absturz beim Schließen der Lobby behoben.
      Das alte Repo trägt oben den Hinweis, dass es stillgelegt ist.
- [x] 30. Dezember 2026. Gemeinsamen Joker-Hover, Beträge und Seitenleiste lokal
      geprüft. Die Berichte trennen die alten Spielläufe von den aktuellen Tests.
- [x] 30. Dezember 2026 im alten Repo (dort 0.5.10-dev genannt). Joker-Hover,
      Wiedergabe im Originaltakt und größere Seitenleiste.
- [x] 30. Dezember 2026 im alten Repo (dort 0.5.9-dev genannt). Ganze Koop-Runs
      mit zwei bis vier Prozessen nachgerechnet und Ausfälle bei der Wertung
      behoben. Die neue Prüfung heißt `campaign_suite`.

- [x] 30. Dezember 2026: v0.5.10-dev als Release veröffentlicht, Prüfsummen und
      Inhalt des ZIP gegen das Repo geprüft, auf einem Windows-PC installiert. Die
      Update-Suche des Setups aus 0.5.9 findet die neue Version.
- [x] 29. Dezember 2026: 0.5.10-dev. Letzter Koop-Run je Spielergruppe mit eigener
      Sicherung, scrollbare Fortsetzen-Liste, neuer Text auf The Trader, neue
      GitHub-Seite mit Trailer. Geprüft mit zwei und vier Spielfenstern und mit
      30 Gruppen im Spiel.
- [x] 29. Dezember 2026: v0.5.9-dev als Release veröffentlicht, Prüfsummen und
      Inhalt des ZIP gegen das Repo geprüft, auf einem Windows-PC installiert. Die
      Update-Suche des Setups aus 0.5.8 findet die neue Version.
- [x] 29. Dezember 2026: 0.5.9-dev. Vierter Team-Joker „All Hands In“ (Summe der
      Handlevel, gemeinsames Aufsteigen), The Handshake mit erstem und letztem
      Joker je Spieler, Angebots-Pop-up, Geldsenden bis zum Kontostand, sichtbare
      Beträge der Team-Joker, Hover mit Besitzer-Werten, Hinweis auf offene Menüs.
      Geprüft mit zwei und vier Spielfenstern auf einem PC.
- [x] 29. Dezember 2026: Repository öffentlich, v0.5.8-dev veröffentlicht und mit
      dem öffentlichen Setup ohne Konto installiert.
- [x] 29. Dezember 2026: 0.5.8-dev. Setup und Update ohne GitHub-Konto.
- [x] 24. Dezember 2026: 0.5.7-dev. Zehn Team-Chains geben echten Mult in der
      nächsten Hand statt später angehängter Chips, für alle sichtbar.
- [x] 24. Dezember 2026: v0.5.7-dev als Release veröffentlicht, Prüfsummen und
      Inhalt des ZIP gegen das Repo geprüft.
- [x] 24. Dezember 2026: v0.5.6-dev als Release veröffentlicht, Prüfsummen und
      Inhalt des ZIP gegen das Repo geprüft.
- [x] 24. Dezember 2026: 0.5.6-dev. Wertung der Mitspieler läuft Effekt für
      Effekt wie beim Besitzer, Packs aus Skip-Tags öffnen nach dem Shop wieder,
      beides in `duo_suite` geprüft.
- [x] 24. Dezember 2026: v0.5.5-dev als Release veröffentlicht, Prüfsummen und
      Inhalt des ZIP gegen das Repo geprüft.
- [x] 24. Dezember 2026: 0.5.5-dev. Deck und Einsatz auf Balatros eigener
      Auswahl, alle Koop-Menüs aus nativen Bausteinen, Siege und Freischaltungen
      kommen lesbar im Einzelspieler-Profil an.
- [x] 24. Dezember 2026: v0.5.4-dev als Release veröffentlicht, Prüfsummen und
      Inhalt des ZIP gegen das Repo geprüft.
- [x] 24. Dezember 2026: 0.5.4-dev. Wiederhergestellte Runs sind wieder per Code,
      Einladung und Fortsetzen erreichbar, Runs überstehen Mod-Updates, neue
      `recovery.lua`, Prüfung in `duo_suite`.
- [x] 24. Dezember 2026: v0.5.3-dev als Release veröffentlicht, Prüfsummen und
      Inhalt des ZIP gegen das Repo geprüft.
- [x] 24. Dezember 2026: 0.5.3-dev. FPS-Leck der Seitenleiste behoben (Objekte
      vor der Signaturprüfung erzeugt), Leck-Prüfung in `duo_suite`.
- [x] 23. Dezember 2026: v0.5.2-dev als Release veröffentlicht, Prüfsummen und
      Inhalt des ZIP gegen das Repo geprüft.
- [x] 23. Dezember 2026: 0.5.2-dev. Team-Wertung im Balatro-Feld, Hänger an der
      Blind-Auswahl behoben, Seitenleiste vereinfacht, toter Code entfernt.
- [x] 23. Dezember 2026: v0.5.1-dev als Release veröffentlicht, Prüfsummen und
      Inhalt des ZIP gegen das Repo geprüft.
- [x] 23. Dezember 2026: 0.5.1-dev. „New Run“ startet im Koop gemeinsam neu,
      Teamkauf hängt nicht mehr, 0.5.0 und Kartenbewegungen zusammen geprüft.
- [x] 23. Dezember 2026: 0.5.0-dev (20 neue Team-Joker) mit den Kartenbewegungen
      zusammengeführt, verlorene Blind-Stimme bei langsamem Host behoben.
- [x] 23. Dezember 2026: Logik für 2, 3 und 4 Spieler geprüft; feste `/4`-Anzeige
      und Stimmenzeile behoben, Ziele, Joker und Abstimmungen waren in Ordnung.
- [x] 23. Dezember 2026: Kartenbewegungen in Run, Tausch, Team-Joker und
      Seitenleiste.
- [x] 23. Dezember 2026: Codegraph eingerichtet, diese Datei angelegt.
