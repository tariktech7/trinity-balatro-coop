# Installation unter Windows mit Steam

Für einen Download ohne TRINITY-Setup wähle das Mod-ZIP im [aktuellen Release](https://github.com/JoyBoyra/trinity-balatro-coop/releases/latest) und folge der [manuellen Installation](#manuelle-installation). Wenn Lovely und Steamodded bereits eingerichtet sind, genügt der Austausch des Ordners `Trinity`.

## Installer / Updater

[TRINITY-Setup.exe aus dem aktuellen Release](https://github.com/JoyBoyra/trinity-balatro-coop/releases/latest) per Doppelklick starten: normale
Windows-App, keine PowerShell-Skripte oder PowerShell-Laufzeit. Spielordner pruefen und
Installieren / Aktualisieren waehlen. Fehlt Steam/Balatro, fuehrt der Installer
zur offiziellen Steam-Einrichtung; Anmeldung und ein gueltiger Spielkauf erfolgen
bei Steam. Lovely, Steamodded und Trinity werden danach geprueft installiert.
Oeffentliche Releases brauchen keinen GitHub-Login. Fuer das derzeit private Repo:
**Mit GitHub anmelden** anklicken. Die App oeffnet den Browser und kopiert den
angezeigten Einmalcode. Auf GitHub bestaetigen; die App erkennt den Abschluss und
kehrt zur Installation zurueck. Anmeldung bleibt fuer Updates gespeichert.
Nur Konten mit Repository-Zugriff koennen private Releases laden.

Balatro muss fuer Updates geschlossen sein. Solo-Saves und fremde Mods bleiben
unveraendert; alte Modordner/Loader liegen im lokalen Installer-Backup. Koop-
Checkpoints sind quellstandgebunden: laufende Runs vor Updates beenden, alte
Zwischenstaende ggf. mit dem gesicherten alten Build fortsetzen. Der Installer
und das Mod-ZIP liegen im selben Release mit einer SHA-256-Liste.

## Windows meldet einen unbekannten Herausgeber oder eine Bedrohung

**„Wird häufig nicht heruntergeladen“** ist eine SmartScreen-Rufwarnung.
Die Bewertung berücksichtigt den Downloadverlauf, die Datei und den Herausgeber.
Die Release-Seite nennt den Signaturstatus. Verwende bei dieser Meldung das
[Mod-ZIP](#manuelle-installation). Auch bei einer gültigen Signatur kann eine
neue Datei zunächst eine Rufwarnung auslösen.
[Microsoft zu SmartScreen und Signaturen](https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/smartscreen-reputation).

Eine Viruserkennung zeigt einen Erkennungsnamen und die betroffene Datei im
Windows-Schutzverlauf an. Eine Meldung zu `winmm.dll` betrifft den separat
bezogenen Lovely-Loader. Bei einer konkreten Erkennung den Dateinamen, die
Versionsnummer und den Erkennungsnamen für die Prüfung festhalten. Mögliche
Fehlalarme kann der Herausgeber bei [Microsoft Security Intelligence](https://www.microsoft.com/en-us/wdsi/filesubmission)
prüfen lassen. Die Prüfsummen im Release zeigen, ob der Download zur
veröffentlichten Datei passt.

## Manuelle Installation

Das versionierte Mod-ZIP aus dem [aktuellen Release](https://github.com/JoyBoyra/trinity-balatro-coop/releases/latest)
enthält den Ordner `Trinity/`.

Diese Anleitung setzt eine eigene Steam-Installation von Balatro voraus.
Lovely, Steamodded und Trinity muessen auf jedem Rechner separat eingerichtet
werden. Eine heruntergeladene Quellcodekopie installiert die Mod nicht automatisch.
Die Online-Gesamtabnahme steht aus.
Vor Tests `%APPDATA%/Balatro` sichern; alle Teilnehmer brauchen ihre eigene legitime
Balatro-Kopie und ihr eigenes Steam-Konto. Balatro gibt es im Steam-Shop als App 2379780.

1. Lovely **v0.10.0** von der offiziellen Veröffentlichung laden:
   https://github.com/ethangreen-dev/lovely-injector/releases/tag/v0.10.0
   Die Windows-x64-`winmm.dll` neben das echte Steam-`Balatro.exe` legen.
   Standard: `C:/Program Files (x86)/Steam/steamapps/common/Balatro/`.
   Balatro.exe nicht ersetzen; keine Sicherheitssoftware deaktivieren.
2. Gepinntes Steamodded-Quellarchiv:
   https://github.com/Steamodded/smods/archive/6916f1e5cebcd39c2bf7689c765026ae88753594.zip
   Nach `%APPDATA%/Balatro/Mods/Steamodded/` entpacken. `lovely/` und `version.lua`
   müssen direkt darin liegen. Gemeldete Laufzeit: `26.1104.0~dev-c`.
3. Aus diesem Paket nur den Ordner **Trinity/** nach
   `%APPDATA%/Balatro/Mods/Trinity/` kopieren. `Trinity.json`, `main.lua` und
   `lovely.toml` direkt darin, keine doppelte Ordner-Schachtelung.
4. Getestete Baseline: nur gepinntes Steamodded + Trinity. Andere Multiplayer-
   und Big-Number-Mods vorher gesichert deaktivieren; siehe COMPATIBILITY.md.
   Es gibt keinen zusätzlichen Netzwerkserver oder separat zu installierende
   Steam-Bibliothek: der Transport nutzt die Steam-DLL des gekauften Spiels.
5. Steam angemeldet lassen, **Balatro in Steam starten → Co-op → Host oder Join**.
   Allein den Expertenmodus unter Host → Weitere Optionen aktivieren und unter
   Inhalte ausprobieren → Solo-Contenttest starten.
   Keine Mitspieler werden simuliert.
   Im Originalmenü Spielen läuft weiterhin normales Solo.
6. Unter Host → Lobby erstellen eine Lobby öffnen. Game Mode wählt den Modus,
   Spielregeln öffnet die passenden Einstellungen. Unter Spieler einladen sind
   der Lobby-Code und Steam-Einladungen. Der sechsstellige Code lässt sich auch
   direkt in der Lobby-Kopfzeile anklicken. Gäste fügen den Code unter Join ein.
   Code-Beitritt setzt keine Steam-Freundschaft voraus, aber eigenes Steam-Balatro.
   Identischer Source-/Mod-Fingerprint ist Pflicht. Gäste Bereit; Host startet
   mit 2–4 verbundenen Spielern. Einladung/Join über getrennte Clients UNVERIFIED.
7. Normale Balatro-Hände spielen, echte Wertungen zum Team-Chipziel beitragen.
   Select/Skip einstimmig; Shop Next Round toggelt Bereit/Nicht bereit. Team-Menü
   für angenommene Transfers, Regeln/Chains für Effekte und Grenzen.

Die lokale Datei Balatro.exe im Arbeitsordner und frühere Standalone-Prototypen
gehören nicht zu dieser Installation. Es gibt keinen Trinity-Launcher/EXE.
ZIP enthält Quellcode, Anleitungen und GPL-Lizenz, keine Original-Spielassets.

Wiederherstellung: Co-op → Host oder Join → Spielstand wiederherstellen.
Originalhost und Gäste müssen passende lokale Saves unter den ursprünglichen
Steam-Konten laden. Details/Limitierungen in docs/SAVE_FORMAT.md; gemeinsamer
Recovery-Test noch offen. Solo wird nicht mit einem Koop-Checkpoint überschrieben.

Deinstallation bei geschlossenem Balatro: nur den Trinity-Modordner entfernen.
`Balatro/Trinity`-Checkpoints/Backups bei Bedarf aufbewahren. Lovely/Steamodded können
für andere Mods bleiben. Bei Lovely-Deinstallation nur die hinzugefügte Proxy-DLL
entfernen, keine Spiel- oder Steam-DLLs. Solo-Saves gehören nicht zum Modpaket.
