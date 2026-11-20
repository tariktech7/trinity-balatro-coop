# TRINITY 0.4.6-dev - Mod fuer Steam-Balatro

Shop-Fix0.4.1: garantiertes Teamangebot auch im Solo-Contenttest aus dem Co-op-Menue;
alle24 regulaeren Trinity-Joker in allen Koop-Modi, einschliesslich Classic.
Normale Shopangebote und normale Jokerplaetze bleiben erhalten.

Neu: **gemeinsame Koop-Joker** mit eigenem Zusatzplatz: Handschlag, Tauscher und
Jokermania. Ein Kauf pro Run, gleiche Pflichtanteile aller Spieler und teure
Team-Rerolls. [Regeln, Preise und Chancen](docs/COOP_JOKERS.md).
Nur im Koop; normale Solo-Pools bleiben unveraendert. Lokale native QC bestanden,
echte gemeinsame Kampagnen und finale Balance-Abnahme noch offen.

Windows: [Installer / Updater in Releases](https://github.com/JoyBoyra/trinity-balatro-coop/releases).
TRINITY-Setup.exe installiert/aktualisiert Lovely, Steamodded und Trinity mit
Pruefsummen, Backup und Ruecknahme. Normale C#-Windows-App ohne PowerShell-Laufzeit.
Privat: **Mit GitHub anmelden** anklicken, im Browser bestaetigen, zur App zurueck.
Oeffentliche Releases brauchen kein Konto.
[Details und Quellcode](installer/README.md). Steam/Balatro bleiben erforderlich.
Koop-Runs vor Versionswechsel beenden; identischen Build auf beiden PCs verwenden.

0.3.1-dev ersetzt die alte Spotlight-Show: native Hand Spieler 1, dann Spieler 2/3/4,
danach gemeinsame Karten-/Koop-Boni-Uebersicht. Native Auswertung mit 75 % Tempo;
Objekt-Leak der Abstimmungsanzeige repariert. Echter gemeinsamer Nachtest bleibt offen.

Installierbare Steamodded/Lovely-Mod im originalen Balatro. Mod nach
`%APPDATA%/Balatro/Mods/Trinity` installieren und Balatro über Steam starten.
Die echte Online-Abnahme mit getrennten Steam-Konten steht als letzter Schritt aus;
dies ist deshalb noch keine als vollständig verifizierte Veröffentlichung.

Im ursprünglichen Hauptmenü öffnet **Co-op** die Mod. **Spielen** bleibt normales Solo.

Der Lobby-Code lässt sich direkt in der Lobby anklicken und kopieren. **Spieler
einladen** bündelt Code, Steam-Einladung und eingehende Beitrittsanfragen.
Unter **Host → Weitere Optionen → Expertenmodus** kannst du Inhaltstests,
manuelle Backup-Wiederherstellung und erweiterte Run-Einstellungen einblenden.
Für einen normalen Koop-Run stehen Deck und Einsatz unter **Spielregeln**.
Dort führt **Spielanleitung** zur Erklärung des aktiven Modus.

**Memory Poker** ist ein Duell für zwei Spieler. Erstelle eine Lobby, wähle unter
**Game Mode** Memory Poker und stelle unter **Spielregeln** die Matchlänge
(Best of 1 bis 15, ungerade) und Einprägzeit (5 bis 90 Sekunden) ein. Standard
sind Best of 5 und 25 Sekunden. Merke dir das 4×4-Raster und kombiniere anschließend
zwei verdeckte Rasterkarten mit den drei gemeinsamen Karten. Beide bestätigen
getrennt. Die stärkere Pokerhand gewinnt, exakte Gleichstände werden neu ausgeteilt.
Das Duell endet, sobald jemand die absolute Mehrheit der Rundensiege erreicht.
Aktiviere für den Solotest den Expertenmodus und öffne **Inhalte ausprobieren → Solo-Contenttest**.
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

Die rechte Liveansicht passt sich an die Gruppengroesse an: grosse verdeckte Karten,
deutlich angehobene Auswahl und beim Ausspielen grosse offene Karten statt der
Resthand. Im Team-Menue sind Einzelansicht und Ausblenden moeglich. **Play Hand**
bestaetigt zuerst die eigene Auswahl; erst wenn alle Spieler mit verbleibenden
Haenden bereit sind, gibt der Host die Haende gemeinsam frei. Bereitschaft kann
vorher zurueckgenommen werden. Normales Solo spielt weiterhin sofort aus.
Lokal mit Protokolltests und nativen Layout-Fixtures geprueft; echte gemeinsame
Abgabe und Liveuebertragung zwischen Steam-Clients noch UNVERIFIED.

**Co-op** beginnt mit **Host** und **Join**. Host erstellt eine Lobby; dort liegen
Run-Einstellungen, Steam-Einladungen und **Lobby-Code teilen**. Mitspieler koennen
unter **Join → Code einfuegen → Beitreten** auch ohne Steam-Freundschaft beitreten.
Der sechsstellige Code steht direkt neben der Lobby-Belegung. Versionsnummer und
Fingerprint bleiben in der Oberflaeche verborgen; Kompatibilitaet wird intern
weiterhin geprueft. Die Aufloesung nutzt das Steam-Lobbyverzeichnis. Der Code gilt
nur fuer die offene Lobby; Steam bleibt erforderlich.
Echter Code-Beitritt zwischen getrennten Clients ist noch nicht abgenommen.
Alle 24 regulären Joker haben eigene Pixelmotive und nutzen Balatros native Editionseffekte.
Die Mod übernimmt die im Spiel gewählte Sprache. [Sprachen und Joker-Grafiken](docs/LOCALIZATION.md).

Online-Ablauf: Private Lobby erstellen, Run-Einstellungen wählen, Steam-Freunde
einladen, alle bereit, dann starten. Select/Skip braucht einstimmige Zustimmung;
Next Round im eigenen echten Shop schaltet Bereit/Nicht bereit um. Die Ziele sind
2,1/3,3/4,6-mal das von Balatro berechnete Ziel für 2/3/4 Spieler.
Diese Werte sind noch nicht durch gemeinsame Langzeitruns balanciert.

Alle 15 Originaldecks und acht Einsatzfarben verwenden ihre normalen Regeln.
Vorhandene Solo-Freischaltungen sind verfuegbar; neue Koop-Siege schalten pro Deck
die naechste Einsatzfarbe in einer separaten Koop-Datei frei. Eigene Seeds und Quick
zaehlen nicht fuer den Aufstieg. Die Host-Auswahl gilt fuer alle Mitspieler.
Vier neue Anime-Skins stehen im originalen **Optionen → Deck anpassen** bereit:
Herz/Dragon Ball, Pik/One Piece, Karo/Naruto, Kreuz/Blue Lock. Nur Hofkarten wechseln
die Grafik; Zahlenkarten und Asse bleiben original. Bestehende Auswahl bleibt erhalten.
Details: [Runs, Balance und Skins](docs/RUNS_AND_SKINS.md).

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
Stand; Push- und PR-CI pruefen Dateien und Statuspflicht.
