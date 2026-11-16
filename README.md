# TRINITY 0.3.0-dev — Mod für Steam-Balatro

Installierbare Steamodded/Lovely-Mod im originalen Balatro. Mod nach
`%APPDATA%/Balatro/Mods/Trinity` installieren und Balatro über Steam starten.
Die echte Online-Abnahme mit getrennten Steam-Konten steht als letzter Schritt aus;
dies ist deshalb noch keine als vollständig verifizierte Veröffentlichung.

Im ursprünglichen Hauptmenü öffnet **Co-op** die Mod. **Spielen** bleibt normales Solo.
Zum Ausprobieren allein: **Co-op → Test-Joker / Test-Boss wählen → Solo-Contenttest**.
Das startet eine echte gesetzte Balatro-Runde mit dem gewählten Joker. Der gewählte
Boss erscheint am normalen Boss-Platz des ersten Antes. Team-Effekte brauchen echte
Mitspieler; der Test erfindet keine Teamkollegen. **Regeln / Team-Chains** erklärt
alle 16 Chains. Der Test speichert getrennt und schreibt keinen Solo-Fortschritt.

Enthalten sind 24 zusätzliche native Joker, 16 Chains, sechs native Boss Blinds,
Classic, Trinity, Hardcore, Endless und Quick Run, einstellbares Deck/Einsatz/Seed,
Steam-Lobbycode für 2–4 Spieler, gemeinsame Chips, persönliche Hände/Shops,
angenommene Hand-/Geld-/Verbrauchskartentransfers sowie Checkpoint-Wiederherstellung.
Die Zusatzinhalte kommen in Trinity vor; die anderen Koop-Modi verwenden Grundinhalte.
Alle Karten, Wertungen, Grafik, Ton, Shops und Blinds laufen in Balatro selbst.

Die neue rechte Liveansicht zeigt die Lobby-Belegung und bis zu drei Mitspieler:
verdeckte Handkarten mit Auswahl/Bewegung, ausgespielte Karten darunter aufgedeckt.
Im Team-Menue ausblendbar. Lokal mit Protokolltests und nativen Layout-Fixtures
geprueft; echte Liveuebertragung zwischen Steam-Clients noch UNVERIFIED.

Online-Ablauf: Private Lobby erstellen, Run-Einstellungen wählen, Steam-Freunde
einladen, alle bereit, dann starten. Select/Skip braucht einstimmige Zustimmung;
Next Round im eigenen echten Shop schaltet Bereit/Nicht bereit um. Die Ziele sind
anfänglich 2,8/4,8/7,0-mal das bereits von Balatro berechnete Ziel für 2/3/4 Spieler.
Diese Werte sind noch nicht durch gemeinsame Langzeitruns balanciert.

[Installation](INSTALL_WINDOWS_STEAM.md), [Spielregeln und Inhalte](docs/CONTENT_GUIDE.md),
[Testbericht](TEST_REPORT.md), [offene Grenzen](KNOWN_ISSUES.md),
[Wiederherstellung](docs/SAVE_FORMAT.md). ZIP: `dist/TRINITY-0.3.0-dev.zip`.
Quellcode: `Trinity/`, GPL-3.0; Dallowins Steam-Transport ist entsprechend genannt.
Keine Balatro-Dateien oder zusätzliche Laufzeit werden im Paket weitergegeben.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/Test-Native.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools/Package-Native.ps1
```

Die Tests nutzen LuaJIT aus der lokalen Balatro-Installation. Sie prüfen den
Host-Ledger und Inhalte, ersetzen aber weder native Wertungstests noch Online-Tests.
`Trinity/qa.lua` ist eine Opt-in-Prüfhilfe für das echte Steam-Spiel; ohne eine lokale
`qa.request` führt sie keine automatischen Aktionen aus. Diese Datei ist nicht im ZIP.

Gemeinsam entwickeln: [Projektplan](docs/PROJECT_PLAN.md),
[aktueller Stand](docs/STATUS.md) und [Arbeitsregeln](CONTRIBUTING.md).
Gepruefte Aenderungen duerfen direkt auf `main` gepusht werden; Branches/PRs sind
optional. Aufgaben ueber Issues abstimmen. Jede Mod-Codeaenderung aktualisiert den
Stand; Push-CI prueft Dateien, PR-CI zusaetzlich die Statuspflicht.
