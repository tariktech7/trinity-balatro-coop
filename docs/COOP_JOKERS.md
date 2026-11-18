# Gemeinsame Koop-Joker - 0.4.1-dev

18. November: Das garantierte zusaetzliche Angebot gilt auch fuer den echten
Solo-Contenttest aus dem Trinity-Co-op-Menue. Dort zahlt der eine echte Tester
seinen Anteil; es gibt keine erfundenen Partner oder fremden Haende. Die rein
partnerbezogenen Effekte koennen allein nicht ausgeloest werden. Normales Solo
bleibt ausgeschlossen. Die24 regulaeren Trinity-Joker liegen daneben in allen
Koop-Modi in den normalen nativen Pools; sie sind Zufallsangebote mit normaler
Seltenheit. Das garantiert sichtbare Teamangebot ist eine separate Regel fuer
Handschlag/Tauscher/Jokermania und ersetzt kein normales Shopangebot.

Neueste Nutzerentscheidung: drei starke, ausschliesslich gemeinsame Joker mit
eigenem festen Platz. Handschlag-Zusatzwertung mit Kartenboni, ausdruecklich ohne
eine zweite Joker-Kette. Entscheidungen und lokale QA duerfen autonom erfolgen.
Die Preise und Chancen unten sind die implementierten Startwerte; echte gemeinsame
Kampagnen sind weiterhin fuer die endgueltige Balance-Abnahme erforderlich.

## Ein Team, ein Kaufrecht

In jedem gemeinsamen Run mit zwei bis vier Spielern existiert genau ein Teamplatz.
Jeder sieht dieselbe Karte, es sind keine unabhaengigen persoenlichen Exemplare.
Der Zusatzplatz verringert weder normale Jokerplaetze noch Verbrauchskartenplaetze.
Die Karte steht in voller nativer Groesse in derselben Joker-Reihe, mit normalem
Zusammenruecken auch oberhalb von fuenf Jokern. COOP steht direkt ueber der Karte.
Es gibt keine schmalere Nebenflaeche, zweite Zaehleranzeige oder reduzierte normale
Jokerbreite. Der logische Teamplatz bleibt getrennt, damit gewoehnliche Zufalls-
Kopien/Zerstoerungskarten nicht das gemeinsame Kaufrecht umgehen koennen.
Im normalen Solo erscheinen Angebot, Slot und Effekte nicht. Das Angebot erscheint
im Shop und bleibt unveraendert, bis das Team bezahlt rerollt oder es kauft. Ein
neuer Shop, ein kostenloser normaler Reroll oder ein Reconnect ersetzen es nicht.

| Angebot | Anteil je Spieler | Gesamt 2 / 3 / 4 Spieler |
|---|---:|---:|
| Standard | $50 | $100 / $150 / $200 |
| Folie | $55 | $110 / $165 / $220 |
| Holografisch | $60 | $120 / $180 / $240 |
| Polychrom | $75 | $150 / $225 / $300 |
| Erster Team-Reroll | $100 | $200 / $300 / $400 |

Jeder weitere bezahlte Team-Reroll wird um $50 **je Spieler** teurer. Keine Rabatte
oder kostenlosen normalen Shop-Rerolls gelten hier. Der aktuelle Typ wiederholt
sich beim direkten Reroll nicht. Weder Karte noch Edition werden beim Kaufen neu
ausgewuerfelt. Der native Spiel-RNG fuer Decks und Auswertungen wird dafuer nicht
weitergeschaltet. Der Team-Wurf ist aus Run, Angebotsnummer und Zweck reproduzierbar.

Jeder muss seinen vollen eigenen Anteil besitzen und selbst zustimmen. Ein reicher
Spieler kann fehlende Anteile nicht durch blosses Anklicken uebernehmen. Nach einer
Zusage sperrt sich sein persoenlicher Ressourceneinsatz bis zu Ruecknahme/Abschluss.
Abbuchung und Besitzwechsel passieren erst nach Zustimmung aller. Beim Verkauf
bekommt jeder die Haelfte seines urspruenglichen Anteils, abgerundet. Auch Verkauf
braucht alle Zustimmungen. **Das Kaufrecht bleibt anschliessend verbraucht.**

Die Karte ist kein normaler Shop-/Booster-/Erzeugungspool-Eintrag. Sie kann nicht
ueber normale Kopier-/Negativ-/Verbrauchskarteneffekte zum zweiten Teamjoker werden.
Die Spielerzahl wird aus den urspruenglichen Runsitzen bestimmt; ein Disconnect
verbilligt nichts. Getrennte Transaktionsbelege und bestaetigte lokale Mail-Effekte
verhindern doppelte Abbuchungen bei erneuter Nachrichtenzustellung. Unbestaetigte
Zustimmungen werden beim Disconnect geloescht; bereits beschlossene Lieferungen
bleiben zur korrekten Fortsetzung erhalten. Mid-transaction-Checkpoints sind gesperrt.

## Der Handschlag

Nach einer gemeinsam freigegebenen Handgruppe entsteht aus den tatsaechlich
ausgespielten Karten aller Teilnehmer ein Pool mit maximal 20 Karten. Mindestens
zwei Spieler muessen beigetragen haben. Es gilt genau eine weitere hoechste native
Handkategorie aus bis zu fuenf Karten. Bei gleicher Kategorie zaehlt die staerkste
Kartenkombination. Mehrere gleiche Karten aus verschiedenen Decks sind verschiedene
Objekte: auch Five of a Kind / Flush House / Flush Five sind daher moeglich.

Die fuenf besten duerfen auch vom selben Teilnehmer stammen, wenn sie wirklich die
beste Kombination bilden. Niedrigere gleichzeitig erkennbare Kategorien werden
nicht zusaetzlich addiert. Bei weniger als fuenf ausgespielten Karten gelten die
regulaer erkennbaren kleineren Haende. Alte Gruppen oder Resthandkarten kommen
niemals hinzu. Der beste verfuegbare native Grundwert der Teilnehmer fuer diese
Handart liefert Chips/Mult. Kartenwerte, permanente Kartenboni, Verbesserungen,
Editionen und rote Siegel wirken; normale Joker werden nicht erneut ausgewertet.
Die Karte erzeugt keine zweite Geldzahlung, Zerstoerung, Kartenkopie oder Chain.
Steel/Gold-Effekte aus der nicht ausgespielten Resthand gehoeren nicht dazu.

Die bestehende Flush+Flush-Chain und aehnliche Team-Chains bleiben separat erhalten.
Der gemeinsame Bonus wird genau einmal vor Sieg/Niederlage in den Teamwert gebucht.
Er kann eine ansonsten verlorene letzte Handgruppe retten. Die Abschlussuebersicht
zeigt die ausgewaehlten Karten, Kategorie und Bonus. Es wird kein zweiter normaler
Handverbrauch und kein zweiter Durchlauf durch die persoenlichen Joker erzeugt.

Die Klassifizierung verwendet Balatro/Steamoddeds native Poker-Hand-Funktionen,
keinen eigenen Poker-Interpreter. Kartenboni kommen aus nativen Kartenmethoden.
Die Suche arbeitet mit einem festen kleinen Zeitbudget pro Frame statt tausende
native Kartenobjekte pro Frame anzulegen. Bei 20 Karten sind hoechstens 15.504
Fuenfer-Teilmengen zu pruefen; die Proxys werden einmal angelegt und aufgeraeumt.
Native Rang-/Farbgruppen reduzieren unmoegliche Kandidaten. Eine unabhaengig
aktivierte vollstaendige Referenzsuche prueft dieselben Daten zur Kontrolle.
Die Vorbereitung beginnt bei gemeinsamer Spielbereitschaft; gebucht wird erst
nach den tatsaechlichen Ergebnissen aller Teilnehmer. Abbruch verwirft die Auswahl.
Persoenliche Wahrscheinlichkeitsjoker/Voucher werden nicht fuer die Zusatzhand
uebernommen. Ihr isolierter Lucky-Wurf schaltet den normalen Spiel-RNG nicht weiter.

## Der Tauscher

Aktivieren deckt in dieser Blind die Handvorschau der Partner auf. Durch den Boss
tatsaechlich verdeckte Karten werden dabei nicht vom Vorschauprotokoll enttarnt.
Jeder sieht die aktuell vorhandenen Handkarten, keine Deckreihenfolge. Der Host
erlaubt offene Handdaten ausschliesslich bei gekauftem und aktiviertem Tauscher.
Ohne diese Erlaubnis werden Identitaeten aus Vorschaupaketen entfernt.

**Drei gegenseitige Tausche je Blind fuer das gesamte Team.** Ein Tausch bedeutet
eine Karte von Spieler A gegen eine von B; beide waehlen eine eigene vorhandene
Handkarte und bieten sie ausdruecklich dem anderen an. Bei drei/vier Spielern kann
das Team Partner frei waehlen, hat aber weiterhin dasselbe gemeinsame Dreierbudget.
Der Tausch ist dauerhaft: Die Karte wechselt samt Verbesserung, Edition, Siegel
und permanenten Kartenboni das Deck. Beide Deckgroessen und Handgroessen bleiben
beim 1:1-Tausch erhalten; lokale Karten-IDs werden kollisionsfrei vergeben.

Beide bestaetigen dasselbe konkrete Kartenpaar; eine Aenderung oder Ruecknahme
verwirft alte Zusagen. Nur die gewaehlten Karten tragen private native Snapshots
im Tauschauftrag; die normale Handstatusmeldung enthaelt lediglich stabile IDs.
Der Empfaenger wendet native Kartenempfangseffekte wie Hologram genau einmal an.

Waehrend Bereitschaft/Wertung/Animation gibt es keinen Tausch. Erst nach sicherem
Abschluss werden beide wieder freigegeben. Jede Seite wendet Austausch und Beleg
einmal an; ein erneutes Paket erzeugt keine Kopie. Nach einem Blindwechsel wird das
Budget auf drei zurueckgesetzt und eine neue Aktivierung ist erforderlich.

## Jokermania

Jeder Spieler kann hoechstens eine persoenliche Hand je Blind mit geliehenen
Wertungsjokern spielen. Das Ziel wird beim Blind-Eintritt verdeckt bestimmt und
durch Bereitschaft, Rerolls oder Reconnect nicht neu gezogen. **25 %** der Blinds
haben fuer diesen Spieler gar keine Ausloesehand. Die restlichen 75 % verteilen
sich proportional zur Handnummer auf die zu Beginn vorhandenen eigenen Haende.
Ein frueher Sieg kann einen spaeter vorgesehenen Ausloeser zusaetzlich verhindern.
Spaeter geschenkte Haende erzeugen keinen neuen Wurf.

| Bei vier Haenden | 1. Hand | 2. Hand | 3. Hand | 4. Hand | Nie vorgesehen |
|---|---:|---:|---:|---:|---:|
| Wahrscheinlichkeit | 7,5 % | 15 % | 22,5 % | 30 % | 25 % |

| Teamgroesse | Geliehene Joker fuer die Ausloesehand |
|---|---|
| 2 | alle aktiven normalen Joker des Partners |
| 3 | bis zu drei zufaellige aktive Joker von jedem Partner |
| 4 | bis zu zwei zufaellige aktive Joker von jedem Partner |

Die Auswahl ist pro Hand stabil; es werden keine weiteren Teamjoker ausgeliehen.
Die relative Reihenfolge der ausgewaehlten Partnerjoker bleibt erhalten; bei zwei
Spielern wird die ganze Partnerreihe in Originalreihenfolge uebernommen. Das ist
fuer Blueprint und Brainstorm wichtig. Die Leihreihe folgt den eigenen Jokern;
native Kopierregeln beziehen sich dann auf diese eigene Wertungsreihe.
Quellwerte werden bei der eigenen Bestaetigung aktualisiert. Geliehene Joker sind
native temporaere Kartenausgaben mit kopierten Zustandsdaten. Sie laufen in der
echten persoenlichen Wertung, mit nativen Before/Individual/Repeat/Main/After-
Kontexten und Editionen. Normale Bedingungen gelten: ein Bonus auf Herz-Karten
braucht weiterhin Herz-Karten; ein Debuff wird nicht umgangen.

Es gibt keinen dauerhaften Erwerb und keine add_to_deck-Aufrufe fuer Leihjoker.
Shop-/Blindbeginn-/Dauerinventar-Effekte werden damit nicht nachtraeglich verliehen.
Nach der Hand werden die temporaeren Karten entfernt, ohne remove_from_deck-
Inventaraenderungen am Empfaenger. Originale und deren skalierte Werte bleiben
unberuehrt. Durch die native Hand legal erzeugte Karten/Ressourcen sind dagegen
echte Ergebnisse dieser einen Hand. Die Quellsnapshots sind primitive, begrenzte
Daten; fremde Lua-Funktionen oder gespeicherter Quellcode werden niemals geladen.

## Seltene Editionen und Grafik

Standard **98,15 %**, Folie **1 %**, Holografisch **0,7 %**, Polychrom **0,15 %**.
Keine Negativ-Teamkarte: der feste Zusatzplatz und das einmalige Kaufrecht bleiben
eindeutig. Native Editionen wirken einmal auf die normale eigene Wertung:
Folie +50 **Chips**, Holografisch +10 Mult, Polychrom x1,5 Mult. +50 Dollar waere
ein eigener Geldbonus und gehoert nicht zur normalen Folien-Edition; er wuerde
die bewusst schwierige gemeinsame Finanzierung unterlaufen.

Drei eigene, generierte Motive auf dem nativen 71x95-Raster, als 1x/2x-Atlas:
Handschlag diagonal oben links nach unten rechts mit zwei sichtbaren Jokern;
Tauscher in der Trade-Offer-Pose mit "i receive:" / "you receive:";
Jokermania mit Dollaraugen und gruener Dollarzunge. Normale Card-/Atlas-/Hover-
und Edition-Shader; keine pro Frame generierten Grafiken oder Sonderrenderer.
Nach Vergleich aller 150 Originaljoker wurden die drei Motive erneut generiert:
weisse Papierflaeche, duenne graublaue Konturen, native Korall-/Blau-/Goldfarben
und vergleichbare Figurengroesse. Der schmale Rahmen und die Eckabdeckung kommen
einmalig beim Atlas-Upload aus der installierten nativen Vorlage; fastweisses
Papier wird reinweiss. Kein Rahmen-/Bild-Neuaufbau pro Frame. Die Originalatlanten
bleiben lokal und werden nicht ausgeliefert. Standard und Editionen werden im
Seitenvergleich mit jeweils gleich editierten Originalen kontrolliert.

## Qualitaetskontrolle

Getrennte Nachweise fuer Host-Ledger, native Einzelprozesse und echte Netzwerkruns.
Die lokale Suite prueft Gleichverteilung der Kosten, Einmalkauf/Verkauf, Wiederhol-
Nachrichten, Disconnect, Teilzustimmung, Tauschbudget, Snapshotgrenzen, verdeckte
Informationen, Gewichtung der Zufallsverteilung und Zusatzwertung vor Niederlage.
Im echten Spiel werden Editionen und ausgeliehene Joker mit exakten erwarteten
Chipdifferenzen, Hand-/Jokerplaetzen, Originalzustand, Tauschidentitaet und Objekt-
wachstum verglichen. Verschiedene Aufloesungen, Texturskalen und Seeds werden geprueft.
Native Fixtures ersetzen keinen echten Zwei-/Drei-/Vier-PC-Test oder eine menschliche
Bewertung der Balance ueber vollstaendige Runs. Ergebnisse stehen in TEST_REPORT.md.
