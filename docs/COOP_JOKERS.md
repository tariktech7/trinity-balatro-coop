# Gemeinsame Koop-Joker - 0.4.1-dev

18. November: Das garantierte zusaetzliche Angebot gilt auch fuer den echten
Solo-Contenttest aus dem Trinity-Co-op-Menue. Dort zahlt der eine echte Tester
seinen Anteil; es gibt keine erfundenen Partner oder fremden Haende. Die rein
partnerbezogenen Effekte koennen allein nicht ausgeloest werden. Normales Solo
bleibt ausgeschlossen. Die 20 regulaeren Trinity-Joker liegen daneben in allen
Koop-Modi in den normalen nativen Pools; sie sind Zufallsangebote mit normaler
Seltenheit. Das garantiert sichtbare Teamangebot ist eine separate Regel fuer
Handschlag/Tauscher/Jokermania und ersetzt kein normales Shopangebot.

Die drei gemeinsamen Joker haben einen eigenen festen Platz. Beim Handschlag
zaehlen Kartenboni und bis zu zwei Joker pro Spieler.
Die Preise und Chancen unten sind die implementierten Startwerte; echte gemeinsame
Kampagnen sind weiterhin fuer die endgueltige Balance-Abnahme erforderlich.

## Ein Team, ein Kaufrecht

In jedem gemeinsamen Run mit zwei bis vier Spielern existiert genau ein Teamplatz.
Jeder sieht dieselbe Karte, es sind keine unabhaengigen persoenlichen Exemplare.
Der Zusatzplatz verringert weder normale Jokerplaetze noch Verbrauchskartenplaetze.
Die Karte liegt **nicht** in der Joker-Reihe, sondern verkleinert am Deck: darueber,
wenn die Team-Seitenleiste Platz laesst, sonst direkt links daneben. Dort verdeckt sie
weder Hand noch Shop oder Blinds. Co-op steht ueber der Karte, der Anteil darunter.
Der logische Teamplatz bleibt getrennt, damit gewoehnliche Zufalls-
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
Editionen und rote Siegel wirken.

**Welche Joker zaehlen?** Beim Bestaetigen der Hand nimmt der Host pro Teilnehmer
den ersten und den letzten geeigneten Joker. Entkraeftete, verdeckte und alle
Trinity-Joker (`j_trinity_*`) ueberspringt er von den Raendern zur Mitte hin.
Ist nur einer geeignet, zaehlt er genau einmal. Durch Umsortieren vor dem
Bestaetigen bestimmt jeder seine Auswahl. Die Regel steht in `C.handshake_jokers`.

Erst nach der Kartensuche wertet der Host die gewaehlten Joker in Sitzreihenfolge,
jeweils links vor rechts. Balatro berechnet die Effekte und Editionen auf Kopien.
Eine gemeinsame Reihe bestimmt die Nachbarn fuer Blueprint und Brainstorm.
Abstract Joker zaehlt diese Reihe mit hoechstens acht Jokern. Bull und Bootstraps
verwenden den Geldstand des jeweiligen Spielers beim Bestaetigen, Blue Joker
die Anzahl seiner Karten im Nachziehstapel. Fuer Erosion zaehlen die anfaengliche
und aktuelle Deckgroesse. Supernova und Card Sharp sehen die bisher gespielten
Haende des Besitzers einschliesslich einer virtuellen gemeinsamen Hand.

Resthandkarten bleiben privat. Baron und Mime erhalten deshalb keine Handkarten,
Blackboard keinen Bonus fuer eine vermeintlich leere Hand. Joker-Editionen wirken
trotzdem. Four Fingers aendert die vorherige Kartenauswahl nicht. Der Host
uebernimmt nur Punkte. Wachstum an Kopien, Geld, Zerstoerung, Erzeugung und
Zufall veraendern keinen persoenlichen Run. Bei einem Jokerfehler verwirft der
Host den Versuch und wertet dieselben Karten ohne diesen Joker erneut.

Die Uebersicht zeigt fuer jeden Sitz die Jokernamen und ihre Beitraege zu Chips,
Mult und X-Mult vor der Summe. Auch bei acht Jokern dauert dieser Schritt
weniger als drei Sekunden. Die bestehenden Team-Chains bleiben separat. Die
Zusatzhand verbraucht keine Hand und zaehlt vor Sieg oder Niederlage genau einmal.

### Rechenbeispiele

Jeder Sitz spielt ein Paar aus Herz und Karo, in Sitzreihenfolge Siebenen,
Achten, Neunen und Zehnen. Mit zwei Spielern treten nur die ersten beiden an.
Die gemeinsame Hand sind jeweils die hoechsten zwei Paare. Alle Handarten sind
frueh auf Stufe 1, spaet auf Stufe 5. Alle Spieler haben frueh Banner mit drei
verbleibenden Abwuerfen und Joker, spaet Stuntman und The Duo. Weitere Boni,
Editionen und Chains sind hier ausgeschlossen.

| Phase | Spieler | Summe der Einzelhaende | Zusatzhand | Zusatzhand / Einzelhaende |
|---|---:|---:|---:|---:|
| Frueh | 2 | 1.380 | 2.300 | 1,67 |
| Frueh | 4 | 2.808 | 7.524 | 2,68 |
| Spaet | 2 | 8.040 | 15.120 | 1,88 |
| Spaet | 4 | 16.176 | 109.248 | 6,75 |

Im spaeten Viererspiel ergeben 100 Grundchips, 38 Kartenchips und viermal 250
Chips zusammen 1.138 Chips. Die vier Verdopplungen von The Duo machen aus 6 Mult
96 Mult. Die Zusatzhand bringt also 1.138 mal 96 Punkte. Das ist ein Beispiel
fuer gestapeltes X-Mult. Die Balance in ganzen Runs bleibt offen.

Die Klassifizierung verwendet Balatro/Steamoddeds native Poker-Hand-Funktionen,
keinen eigenen Poker-Interpreter. Kartenboni kommen aus nativen Kartenmethoden.
Die Suche arbeitet mit einem festen kleinen Zeitbudget pro Frame statt tausende
native Kartenobjekte pro Frame anzulegen. Bei 20 Karten sind hoechstens 15.504
Fuenfer-Teilmengen zu pruefen; die Proxys werden einmal angelegt und aufgeraeumt.
Native Rang-/Farbgruppen reduzieren unmoegliche Kandidaten. Eine unabhaengig
aktivierte vollstaendige Referenzsuche prueft dieselben Daten zur Kontrolle.
Die Vorbereitung beginnt bei gemeinsamer Spielbereitschaft; gebucht wird erst
nach den tatsaechlichen Ergebnissen aller Teilnehmer. Abbruch verwirft die Auswahl.
Der Lucky-Wurf fuer die Kartensuche hat einen eigenen Zufallszustand. Ein
ausgewaehlter Oops! All 6s wirkt erst auf die anschliessenden Jokerwuerfe.
Persoenliche Voucher bleiben ausserhalb dieser Zusatzwertung.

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

## All Hands In

Der vierte gemeinsame Team-Joker (`all_hands`, Center `j_trinity_coop_all_hands`)
liegt als vierte Spalte im Team-Atlas (`284x95` bei 1x, `568x190` bei 2x) und nutzt
denselben einzelnen Teamplatz, denselben Preis ($50 je Spieler), dieselben
Editionen, Rerolls und Abstimmungen wie Handschlag, Tauscher und Jokermania.

### Regeln

1. **Summe aller eigenen Level:** Solange das Team *All Hands In* besitzt, spielt
   jeder Spieler jede Pokerhand auf der **Summe der eigenen Level aller Sitze**.
   Chips und Mult folgen exakt der nativen Balatro-Formel fuer dieses wirksame
   Level `L`: `chips = max(s_chips + l_chips * (L - 1), 0)` und
   `mult = max(s_mult + l_mult * (L - 1), 1)`. Vorschau, Run-Info, Planeten-Text
   und Handanzeige lesen `G.GAME.hands` direkt und zeigen dadurch dasselbe
   wirksame Level.
2. **Nur eigenes Level steigt (Balance 0.5.11-dev):** Erhoeht ein Spieler das
   eigene Level einer Hand (Planet, Black Hole, Space Joker, Orbital-Tag oder
   Mod-Effekte ueber `SMODS.upgrade_poker_hands`), steigt **nur** sein eigenes
   Level. Die gemeinsame Summe steigt dadurch um denselben Betrag fuer alle; es
   gibt keine `coop_level`-Mail und kein Mitleveln der anderen Sitze mehr. Bei
   einem Anstieg durch Mitspieler zeigt der Team-Joker kurz die neue Summe
   (z. B. `Flush Lv.13`).
3. **Senkungen (The Arm):** Eine Verringerung trifft ausschliesslich das eigene
   Level des betroffenen Spielers. Die Team-Summe sinkt entsprechend. Hinweis:
   Balatros *The Arm* prueft nativ `level > 1` auf dem wirksamen Level; faellt
   der eigene Wert dadurch auf 0, wird mit `max(0, ...)` geklemmt.
4. **Kauf und Verkauf:** Der Kauf veraendert keine eigenen Level. Der Verkauf
   beendet die Summe sofort; jeder Spieler behaelt nur seine selbst gemachten
   Aufwertungen.
5. **Nur 2 bis 4 Spieler:** Wie bei den anderen drei Team-Jokern laeuft der Effekt
   nur in echten Koop-Runs mit 2 bis 4 Sitzen.

### Rechenbeispiel (Flush: `s_chips=35, l_chips=15, s_mult=4, l_mult=2`)

**2 Spieler:** Start eigene Level `Sitz 1 = 3`, `Sitz 2 = 7`.

| Ereignis | Eigene Level | Wirksames Level | Chips | Mult | Grundpunkte (`Chips x Mult`) |
|---|---:|---:|---:|---:|---:|
| Vor Kauf (Sitz 1 / Sitz 2) | 3 / 7 | 3 / 7 | 65 / 125 | 8 / 16 | 520 / 2.000 |
| Nach Kauf *All Hands In* | 3 / 7 | **10** | **170** | **22** | **3.740** |
| Sitz 1 nutzt *Jupiter* (+1 Flush) | 4 / 7 | **11** (+1) | **185** | **24** | **4.440** |
| Sitz 2 trifft *The Arm* (-1 Flush) | 4 / 6 | **10** (-1) | **170** | **22** | **3.740** |
| Nach Verkauf (Sitz 1 / Sitz 2) | 4 / 6 | 4 / 6 | 80 / 110 | 10 / 14 | 800 / 1.540 |

**4 Spieler:** Start eigene Level `1 / 2 / 3 / 4` (Summe `10`).

| Ereignis | Eigene Level | Wirksames Level | Chips | Mult | Grundpunkte (`Chips x Mult`) |
|---|---:|---:|---:|---:|---:|
| Nach Kauf *All Hands In* | 1 / 2 / 3 / 4 | **10** | **170** | **22** | **3.740** |
| Ein Planet (+1 Flush) auf Sitz 1 | 2 / 2 / 3 / 4 | **11** (+1) | **185** | **24** | **4.440** |
| Ein zweiter Planet (+1) auf Sitz 3 | 2 / 2 / 4 / 4 | **12** (+1) | **200** | **26** | **5.200** |
| *The Arm* (-1) trifft Sitz 2 | 2 / 1 / 4 / 4 | **11** (-1) | **185** | **24** | **4.440** |
| Nach Verkauf | 2 / 1 / 4 / 4 | 2 / 1 / 4 / 4 | 50 / 35 / 80 / 80 | 6 / 4 / 10 / 10 | 300 / 140 / 800 / 800 |

### Trennung von eigenem Level und Team-Summe

- Das eigene Level liegt getrennt in `G.GAME.trinity_own_levels` und wird niemals
  mit der Team-Summe vermischt. `T.metadata()` meldet als `coop_own_levels`
  ausschliesslich diese eigenen Werte (sobald `all_hands` aktiv ist oder
  `trinity_all_hands_applied` gesetzt ist).
- Vor `save_run()` stellt `T.all_hands_restore_own()` voruebergehend die eigenen
  Level in `G.GAME.hands` her und schaltet nach dem Schreiben wieder auf die
  Team-Summe zurueck. Checkpoints speichern dadurch niemals die Summe als eigenes
  Level.
- Der Host sendet neben `all_hands_levels` (Gesamtsumme) auch
  `all_hands_others` (Summe aller anderen Sitze). Jeder Client berechnet
  `Summe = all_hands_others + eigenes Level`, sodass keine Rueckkopplung
  entstehen kann. Aenderungen an den eigenen Leveln melden `T.all_hands_dirty`
  sofort per `status`-Paket (auch in Shop, Pack oder Blind-Auswahl).
- Waehrend einer laufenden Wertung (`T.local_scoring`) friert `T.all_hands_sync()`
  `G.GAME.hands` ein. Alte `coop_level`-Mails aus 0.5.10-Spielstaenden werden
  still ignoriert und als erledigt markiert.
- Der Host prueft Level-Namen (max. 64 Zeichen, keine Steuerzeichen), Anzahlen
  (max. 64) und Grenzen (`0..10000`).

## Seltene Editionen und Grafik

Standard **98,15 %**, Folie **1 %**, Holografisch **0,7 %**, Polychrom **0,15 %**.
Keine Negativ-Teamkarte: der feste Zusatzplatz und das einmalige Kaufrecht bleiben
eindeutig. Native Editionen wirken einmal auf die normale eigene Wertung:
Folie +50 **Chips**, Holografisch +10 Mult, Polychrom x1,5 Mult. +50 Dollar waere
ein eigener Geldbonus und gehoert nicht zur normalen Folien-Edition; er wuerde
die bewusst schwierige gemeinsame Finanzierung unterlaufen.

Vier eigene Motive auf dem nativen 71x95-Raster, als 1x/2x-Atlas (`284x95` / `568x190`):
Handschlag diagonal oben links nach unten rechts mit zwei sichtbaren Jokern;
Tauscher in der Trade-Offer-Pose mit "i receive:" / "you receive:";
Jokermania mit Dollaraugen und gruener Dollarzunge;
All Hands In mit vier Jokern im Kreis und aufeinandergelegten Haenden.
`T.prepare_coop_atlas` leitet Skalierung und Spaltenzahl dynamisch aus den
Atlas-Abmessungen ab (`height/95` und `width/(71*scale)`), statt fest von drei
Karten (`213`) auszugehen. Normale Card-/Atlas-/Hover-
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
