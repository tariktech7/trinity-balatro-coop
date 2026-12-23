# Sprachen und Joker-Grafiken

TRINITY übernimmt die Sprache aus Balatro. Unterstützt werden Englisch, Deutsch,
Spanisch (Spanien), Spanisch (Lateinamerika), Französisch, Indonesisch,
Italienisch, Japanisch, Koreanisch, Niederländisch, Polnisch, Portugiesisch
(Brasilien), Russisch, vereinfachtes Chinesisch und traditionelles Chinesisch.
Indonesisch und Russisch sind in Balatro 1.0.1o als Beta markiert.

Unter `Trinity/localization/` stehen Wörterbuch und Kartenbeschreibungen für
jede Sprache. `en-us.lua` dient Steamodded als Fallback. Joker, Boss-Blinds und
die Mod-Beschreibung verwenden Steamoddeds Lokalisierungsstruktur. Eigennamen
der Serien bleiben in den gebräuchlichen örtlichen Schreibweisen erhalten.
Meldungen aus dem Netzwerk werden erst auf dem jeweiligen Client übersetzt.
Spielstand- und Protokollkennungen sind sprachunabhängig.

Der Atlas `regular_jokers.png` enthält die 24 Motive der regulären Joker (20 davon genutzt) in der Reihenfolge
des Katalogs in `Trinity/content.lua`. Die Zellen messen 71 × 95 Pixel bei 1×.
Der 2×-Atlas übernimmt dieselben Motive mit doppelter Pixelgröße. Balatro zeichnet
die Karten inklusive Folie, Holografisch, Polychrom und Negativ über seine
vorhandene Joker-Pipeline. Das
[Artwork-Manifest](../Trinity/assets/JOKER_ARTWORK.json) enthält die einzelnen
ImageGen-Prompts und die Prüfsummen beider PNGs.

`tools/Test-Native.ps1` kontrolliert Abdeckung, Platzhalter und eindeutige
Atlaspositionen. Die lokale QA-Anfrage `localization_art` wechselt im
installierten Spiel alle Sprachen und lädt die Karten bei beiden
Texturauflösungen. Der Test benötigt keine weiteren Steam-Konten.
