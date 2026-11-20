# Technischer Rahmen von TRINITY

## Integration

TRINITY läuft als Steamodded-Mod in der Steam-Version von Balatro. Lovely lädt
die Integrationspatches. Das Spiel selbst liefert den Kartenstapel, die
Darstellung, Joker-Auswertung, Chips × Mult, Blinds und Shops. Die Mod
verteilt die Ergebnisse über Steam und rechnet sie dem gemeinsamen Ziel zu.

## Koop-Runs

- Zwei bis vier Spieler wählen Deck und Einsatz über die Host-Lobby. Jeder
  behält seine eigenen Karten, Joker, Hände, Abwürfe, Geldmittel und Shops.
- Der Host verwaltet Spielphasen, Gruppenausspiel, Teamziel und Transfers.
  Für einen Übergang müssen die teilnehmenden Plätze ihren Status bestätigen.
  Jede Hand und jeder Transfer werden höchstens einmal verbucht.
- Spieler sehen die freigegebenen Kartendaten und den Bereitschaftsstatus.
  Die Wertung einer Hand findet auf dem PC statt, auf dem sie gespielt wird.
- Solo-Fortschritt und Koop-Checkpoints liegen getrennt. Die Wiederherstellung
  setzt passende Checkpoints, kompatible Builds und die ursprünglichen
  Steam-Identitäten voraus.

## Memory Poker

Zwei Spieler erhalten dasselbe verdeckbare Raster und drei gemeinsame
Bankkarten. Der Host synchronisiert Einprägezeit, verbindliche Auswahl,
Enthüllung und Rundenfortschritt. Erst nach der Bestätigung beider Spieler
werden die Auswahlmarkierungen und anschließend die gespielten Karten
sichtbar. Bei Gleichstand wird dieselbe Runde neu ausgeteilt.

## Vertiefung

- [Architektur und Datenfluss](ARCHITECTURE.md)
- [Teamjoker und Transaktionen](COOP_JOKERS.md)
- [Darstellung gemeinsamer Hände](VISUAL_FEEDBACK.md)
- [Checkpoints](SAVE_FORMAT.md)
- [Tests und offene Abnahme](RELEASE_TEST_MATRIX.md)
