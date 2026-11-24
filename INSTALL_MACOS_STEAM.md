# Installation auf macOS mit Steam

**Voraussetzungen** sind macOS 13 oder neuer, Steam und eine über Steam
installierte Kopie von Balatro. Das Setup läuft auf Apple Silicon und Intel.
Benötigt die Steam-Version auf einem Apple-Silicon-Mac Rosetta, folge beim
Start der Aufforderung von macOS.

1. Lade **TRINITY-Setup-macOS.zip** aus dem
   [aktuellen Release](https://github.com/JoyBoyra/trinity-balatro-coop/releases/latest).
   Entpacke das Archiv und öffne **TRINITY Setup**.
2. Bei privaten Releases wähle **Mit GitHub anmelden**. Bestätige den
   angezeigten Einmalcode im Browser mit einem Konto mit Repository-Zugriff.
3. Schließe Balatro. Prüfe den erkannten Spielordner oder wähle über
   **Auswählen** den Steam-Ordner mit **Balatro.app**. Steam zeigt ihn unter
   **Verwalten → Lokale Dateien durchsuchen**.
4. Wähle das Anime-Kartenpaket bei Bedarf ab und klicke **Installieren /
   Aktualisieren**. Setup prüft die Downloads und installiert TRINITY,
   Steamodded und die passende Lovely-Bibliothek. Vorhandene Versionen werden
   unter **Backups** gesichert.
5. Klicke **Steam-Startoption kopieren** und füge den Text einmal in Steam
   unter **Balatro → Eigenschaften → Allgemein → Startoptionen** ein. Wenn
   dort eigene Startoptionen stehen, sichere sie zuvor. Starte Balatro mit
   **Spielen** in Steam. Im Hauptmenü öffnest du **Koop**.

Für Updates schließt du Balatro und öffnest dasselbe Setup. Laufende Koop-Runs
brauchen weiterhin denselben Mod-Build und dieselbe Steamodded-Version bei
allen Mitspielern. Ein gemeinsamer Testlauf mit separaten Steam-Clients unter
macOS und Windows steht noch aus.

## Wenn Koop keine Steam-Verbindung bekommt

Beende Balatro, installiere mit dem aktuellen Setup und starte das Spiel über
die Steam-Bibliothek. Falls das Koop-Menü weiterhin eine Meldung zeigt, gib
den angezeigten Code und die TRINITY-Version an. Die Codes unterscheiden den
Spielkontext (STEAM-APP), die Bibliothek (STEAM-LIB), das Nutzerkonto (STEAM-USER)
und die Netzwerkfunktionen (STEAM-NET).

## Wenn macOS das Setup meldet

Die App trägt eine lokale Codesignatur und ist nicht von Apple notarisiert.
macOS kann deshalb beim ersten Start eine Warnung zeigen. Vergleiche die
SHA-256-Prüfsumme des ZIP mit **SHA256SUMS.txt** im selben Release.
Apple beschreibt die Freigabe einer geprüften App in
[Datenschutz & Sicherheit](https://support.apple.com/de-de/102445).

## Backups und Rückbau

Setup öffnet seine Sicherungen über **Backups**. Die TRINITY-Mod liegt in
`~/Library/Application Support/Balatro/Mods/Trinity`. Die Lovely-Bibliothek
`liblovely.dylib` und die beiden Dateien `trinity-launch.sh` und
`trinity-architecture.txt` liegen neben **Balatro.app**. Das Spiel-Bundle,
Solo-Saves und fremde Mod-Ordner bleiben erhalten.

Für den Rückbau zuerst Balatro schließen und die TRINITY-Startoption aus Steam
entfernen. Entferne den TRINITY-Modordner und die beiden TRINITY-Startdateien.
Wenn Lovely oder Steamodded schon vorher für andere Mods genutzt wurden,
stelle die ursprünglichen Dateien aus dem Backup wieder her. Spiele danach
wieder über Steam.
