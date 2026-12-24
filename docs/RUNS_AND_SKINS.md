# Koop-Runs, Einsatz-Aufstieg und Anime-Skins

## Normale Runs

Co-op → Host → Lobby erstellen → Deck und Einsatz. Classic verwendet die
originalen Balatro-Inhalte mit persoenlichen Haenden, Abwuerfen, Geld und Shops.
Alle 15 originalen Decks und acht Einsatzfarben werden vom nativen Spiel gestartet;
ihre Deckeffekte und kumulativen Einsatzregeln werden nicht nachgebaut.
Die Auswahl ist Balatros eigener New-Run-Bildschirm mit Beschreibungen, Chips,
Siegstickern und Sperren. Den Teamfaktor erklaeren die Spielregeln der Lobby.

Die Host-Freischaltungen bestimmen die gemeinsame Auswahl. Bereits im Solo
freigeschaltete Decks/Einsaetze bleiben verfuegbar. Eigene Koop-Siege schalten pro
Deck den naechsten Einsatz frei; Siege auf hoeheren Einsaetzen markieren wie das
Original auch die darunterliegenden Stufen. Jeder Teilnehmer speichert seine eigene
Freischaltung. Ein Gast darf die Auswahl eines weiter fortgeschrittenen Hosts spielen.
Gold bleibt die letzte Stufe. Decks mit Sieg-/Entdeckungsbedingungen werden auch
durch passende Koop-Siege bzw. entdeckte Grundspielkarten verfuegbar.

Ein zufaelliger gemeinsamer Run verwendet intern einen synchronisierten Seed,
zaehlt aber fuer die Koop-Leiter. Ein **selbst eingegebener Seed**, Quick Run und
Solo-Contenttests zaehlen nicht. Classic, Trinity, Hardcore und Endless teilen
die Koop-Leiter; ab bestandenem Boss von Ante 8 gibt es genau einen Siegeintrag
pro Run, auch beim Weiterspielen oder Wiederherstellen. Eine Host-bestaetigte
Rundenquittung bleibt beim Wechsel in den Shop erhalten, damit langsamere Clients
ihren nativen Abschluss und Fortschritt noch verarbeiten koennen.

Koop-Daten liegen pro Steam-Konto und ausgewaehltem Balatro-Profil separat unter
`Balatro/Trinity/progress-<owner-hash>.jkr`. Gewertete
Siege, Sticker, Entdeckungen und Freischaltungen werden im Hauptmenue einmalig in
das normale Profil uebertragen; der Solo-Spielstand bleibt unberuehrt. Pruefsumme, atomare Ersetzung und Backup
schuetzen die Datei; das stabile Fortschrittsformat ist unabhaengig vom Mod-Quellhash.
Checkpoints laufender Runs ueberstehen Mod-Updates seit 0.5.4 ebenfalls, siehe
[SAVE_FORMAT.md](SAVE_FORMAT.md).

## Balance

Jeder Spieler besitzt sein normales persoenliches Ressourcenbudget. Daher waechst
das Teamziel grundsaetzlich proportional, mit 5 % Aufschlag pro weiterem Sitz fuer
Build-Abdeckung, Uebertragungen und gemeinsame Reserven:

`Teamfaktor = Spielerzahl × (1 + 0,05 × (Spielerzahl − 1))`

| Spieler | Faktor | Ziel pro Kopf relativ zu Solo | Erstes Small-Blind-Ziel bei normalem Deck |
|---|---:|---:|---:|
| 2 | 2,1 | 105 % | 630 |
| 3 | 3,3 | 110 % | 990 |
| 4 | 4,6 | 115 % | 1380 |

Der Faktor wird einmal an Balatros `get_blind_amount` angelegt, bevor der native
Boss-/Deck-Multiplikator greift. Auswahlvorschau und tatsaechliches Ziel verwenden
dieselbe Berechnung. Gruen/Lila behalten die originalen steileren Ante-Kurven,
Plasma seinen doppelten Blindbedarf, Wall/Vessel ihre nativen Multiplikatoren.
Hardcore multipliziert zusaetzlich mit 1,25. Es gibt keinen weiteren versteckten
Ante-Aufschlag, keine erhoehten Shoppreise und keine zusaetzlichen Kartenstrafen.
Disconnects senken das Ziel nicht: die urspruenglichen Sitze bleiben im Run.

Diese nachvollziehbare Startkalibrierung ersetzt 2,8/4,8/7,0. Spass und Schwierigkeit
ueber acht Antes sind erst nach echten gemeinsamen Runs menschlich abgenommen.
Chips/Verbrauch, Bossbesonderheiten, Stake und Erfolg pro Ante sollten dann beobachtet
werden; lokale Rechentests beweisen keine gute Langzeitbalance.

## Anime-Skins

Im originalen Optionen-Menue **Deck anpassen** je Farbe auswaehlen:

| Farbe | Skin | Bube | Dame | Koenig |
|---|---|---|---|---|
| Herz | Dragon Ball | Vegeta | Bulma | Son Goku |
| Pik | One Piece | Zoro | Nami | Ruffy / Luffy |
| Karo | Naruto | Sasuke | Sakura | Naruto |
| Kreuz | Blue Lock | Bachira | Chigiri | Isagi |

Neue generierte Pixel-Fanart in 71×95-Kacheln, 1x/2x, spiegelverkehrte Hofkarten
und normale/kontrastreiche Paletten. Nur Bube/Dame/Koenig wechseln die Grafik.
2–10 und Asse fallen wie bei normalen Kollaborationen auf die Originalatlanten
zurueck: keine zusaetzlichen Logos, unveraenderte Symbole und Kartenwerte.
Skins sind lokal kosmetisch, auch im Solo nutzbar und unabhaengig von Koop-Jokern.
Bestehende Skin-Auswahlen werden beim Installieren nicht automatisch ersetzt.
Der Quellatlas enthaelt keine kopierten Balatro-Pixel; siehe assets/ARTWORK.json.

Die Anime-Front enthaelt zur Laufzeit nur Illustration und Zeichen auf transparentem
Grund. Der native Karten-Center darunter liefert die normale Kartenflaeche sowie
Bonus-, Mult-, Wild-, Glas-, Stahl-, Stein-, Gold- und Gluecks-Verstaerkungen.
Randverbundenes helles Papier der generierten PNGs wird auf einer Laufzeitkopie
transparent; eingeschlossene weisse Illustrationsdetails bleiben erhalten.
Die Quell-PNGs bleiben unveraendert. Kartenwerte, Editionen, Siegel, Debuffs und
das Ausblenden der Front bei Stein verwenden weiterhin die native Card-Pipeline.
