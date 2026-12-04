# TRINITY-Inhalte und Regeln, 0.3

## Allein ausprobieren

Unter Co-op → Host → Weitere Optionen den Expertenmodus einschalten.
Unter Inhalte ausprobieren einen Test-Joker oder Test-Boss wählen und den
Solo-Contenttest starten. Joker-Effekt erklären zeigt den gewählten Effekt.
Eine echte gesetzte Red-Deck-/White-Stake-Runde startet mit dem gewählten Joker.
Der gewählte Zusatzboss ersetzt den ersten regulären Boss-Platz, nicht Small Blind.
Keine Teammitglieder werden simuliert. Karten lassen sich anschauen, spielen,
verkaufen und mit Originalkarten kombinieren; Mitspielerbedingungen und Chains
brauchen echte Mitspieler. Dieser Modus speichert isoliert und zählt keinen
normalen Profilfortschritt. Normales Solo läuft weiter über Spielen.

## Gemeinsame Regeln

**Menues und Beitritt:** Co-op zeigt zuerst nur Host und Join. Unter Host finden
sich Lobby-Erstellung, Wiederherstellung und Contenttests. Die aktive Lobby hat
eigene Untermenues fuer Einstellungen, Steam-Einladungen und Code-Teilen. Unter
Join kann man den ganzen Lobby-Code einfuegen oder eine Steam-Einladung annehmen.
Der sechsstellige Code steht direkt neben Lobby 1/4 und laesst sich kopieren/einfuegen.
Gross-/Kleinschreibung, Leerzeichen und Bindestriche werden normalisiert. Die Suche
nutzt das Steam-Lobbyverzeichnis; es braucht keinen separat betriebenen Server.
Der Eintrag ist ueber Steam suchbar und kein Freunde-/Passwortschutz. Nur mit
gewuenschten Mitspielern teilen. Code-Beitritt braucht
keine Freundschaft, aber weiterhin Steam und identische Trinity-/Framework-Versionen und Modliste. Ein neuer Host
bzw. eine neu erstellte Lobby bekommt einen neuen Code. Nach 25 Sekunden ohne
Antwort wird ein Beitrittsversuch beendet und kann erneut gestartet werden.
Bei voller oder gestarteter Lobby wird der Such-Eintrag geschlossen. Schliessen
der Lobby entfernt den Eintrag; derselbe Code ist dann nicht mehr gueltig. Seltene
Code-Kollisionen werden als mehrdeutig abgewiesen statt einen beliebigen Host zu
waehlen. Version/Fingerprint werden nur intern geprueft, nicht im Lobby-Header angezeigt.

Die Lobby zeigt die Anzahl verbundener Spieler (bis vier). Rechts erscheint eine
dynamische Liveansicht: zu zweit automatisch gross, zu dritt mittel, zu viert drei
kompakte Felder. Die verdeckte Hand ist gross; ausgewaehlte Karten steigen deutlich
nach oben. Beim Ausspielen werden die offenen Karten gross und die verbleibenden
Rueckseiten klein. Die Anzeige Name + Auswahl/Hand zeigt etwa 2/8 oder OK bei
Bereitschaft. Ausgespielte Karten bleiben bis zu vier Sekunden sichtbar; eine neue
Auswahl hat Vorrang. Handwerte werden vor dem Ausspielen nicht gesendet.
Bei Verbindungsverlust oder veralteten Daten verschwindet die Kartenansicht.
Unter Team-Aktionen kann die Seitenleiste aus-/eingeblendet und eine vergroesserte
Einzelansicht gewaehlt werden, auch mit nativer Controller-Menuebedienung. Im normalen
Solo und Solo-Contenttest erscheinen keine erfundenen Mitspieler.

**Gemeinsame Abgabe:** Play Hand bestaetigt die eigene Auswahl und sperrt sie.
Dabei wird noch keine Hand verbraucht. Der HUD zeigt Bereit/erforderlich; ueber
Bereitschaft zuruecknehmen kann man vor der Freigabe wieder aendern. Erst wenn alle
Spieler im Blind mit verbleibender Hand bestaetigt haben, reserviert der Host alle
beteiligten persoenlichen Haende gemeinsam und gibt sie zur nativen Wertung frei.
Spieler ohne Haende brauchen nicht zu bestaetigen. Eine laufende Gruppe muss erst
fertig gewertet sein. Bei Disconnect wird wartende Bereitschaft aufgehoben;
bereits freigegebene Haende bleiben einmalige, angenommene Aktionen. Normales
Solo und der Solo-Contenttest brauchen keine Gruppenbestaetigung.

Jeder hat sein echtes eigenes Deck, Joker, Geld, Discards und Shop. Jeder besitzt
zunächst seine normalen nativen Hände; eine angenommene Handgabe verschiebt genau
eine ungenutzte Ladung. Schnellere Spieler können keine fremden Hände verbrauchen.
Vollständig aufgelöste native Wertungen plus getrennte Coop-Chips ergeben das
Teamziel. Bereits angenommene parallele Hände werden vor dem Ergebnis aufgelöst.
Ohne Hände und unter Ziel verliert das Team; der echte Mr. Bones kann unter seiner
25%-Bedingung retten, wenn ein aktiver Spieler ihn tatsächlich besitzt.

Blind wählen/überspringen ist einstimmig. Boss-/Tag-Auswahl kommt vom Host. Ein nativer Boss-Reroll mit Voucher oder Boss-Tag reserviert die Auswahl vor dem ursprünglichen Effekt; andere Abstimmungen warten und müssen die neue Auswahl bestätigen. Beim Skip erhält jeder sein eigenes
natives Tag über den ursprünglichen Callback einmal. Shops, Interesse und Blindreward
bleiben nativ/persönlich. Next Round ist Bereit/Nicht bereit; während Bereit sind
Käufe/Verbrauch/Verkäufe gesperrt. Gemeinsamer Wechsel erst nach allen Zusagen.

Alle Modi haben einmal/Blind +10% Coop-Chips auf die nächste Wertung, nachdem alle
bereits beigetragen haben; höchstens 10% des zuvor verbleibenden Ziels. Prozentboni
zusammen höchstens +35% Rohwert. Rohwerte selbst werden nicht künstlich gekappt.

| Modus | Regeln |
|---|---|
| Classic | Originalinhalte, Sieg nach Ante 8, eigene Hände/Shops, gemeinsame Chips |
| Trinity | Classic plus 24 Joker, 16 Chains und sechs zusätzliche Boss Blinds |
| Hardcore | Grundinhalte, Ziel zusätzlich ×1,25, keine Handgabe, reguläre Stakes |
| Endless | Grundinhalte, normale Ante-Fortsetzung ohne Abbruch bei Ante 8 |
| Quick Run | Gewähltes natives Deck/Einsatz, normale Startressourcen, Sieg nach Ante 4 |

Host wählt freigeschaltetes Originaldeck, Einsatz 1–8 und optional Seed. Alle starten
mit demselben Decktyp, aber eigenem Karten-/Shuffle-Zustand. Skalierung auf dem
nativen Ziel: 2 Spieler ×2,1, 3 ×3,3, 4 ×4,6. Tuning in scaling.lua; gleiche
Datei ist Teil des Join-Fingerprints. Zahlen noch nicht in realen Langläufen balanciert.

## 16 Team-Chains (nur Trinity)

Es zählen die letzten drei angenommenen, vollständig gewerteten Handarten.
Zwei-Hand-Kombinationen brauchen zwei verschiedene Spieler; ihre Reihenfolge ist
vertauschbar. Trinity hat Vorrang. Eine Wertung gehört höchstens einer Chain.
Jede Chain einmal/Blind, Full Tide einmal/Ante. Folgeboni verfallen nach drei
weiteren gemeinsam freigegebenen Handgruppen. Native Chips-/Mult-Boni werden bei
der naechsten Freigabe reserviert; Team-Chips koennen bei spaeteren Wertungen der
aktuellen Gruppe hinzukommen. Als „nächster anderer Spieler“ gilt ein anderer als der
letzte Auslöser. Chain-Chips maximal 20% des verbleibenden Ziels, Prozentboni
zusammen maximal +35% des empfangenden Rohwerts. Geld/Rerolls erst nach Blinderfolg.

| Kombination | Chain | Effekt |
|---|---|---|
| Pair + Pair | Twin Pair | nächster anderer Spieler +10% Coop-Chips |
| Pair + Three of a Kind | Build Up | Beteiligte je $1 bei Erfolg |
| Pair + Four of a Kind | Big Brother | nächster anderer Spieler +15% |
| Two Pair + Two Pair | Double Up | zweiter Beteiligter +1 persönlicher Abwurf |
| Two Pair + Full House | House Edge | nächster anderer Spieler +40 getrennte Coop-Chips |
| Three of a Kind + Three of a Kind | Threefold | nächster anderer Spieler +12% |
| Three of a Kind + Four of a Kind | Heavy Hit | nächster anderer Spieler +20% |
| Straight + Straight | Sequence | zweiter Beteiligter +1 Abwurf |
| Straight + Full House | Cross Pattern | Beteiligte je $1 bei Erfolg |
| Straight + Flush | Cross Suit | nächster anderer Spieler +15% |
| Flush + Flush | Double Flush | nächster anderer Spieler +15% |
| Flush + Full House | Full Tide | Beteiligte je ein kostenloser Shop-Reroll bei Erfolg, einmal/Ante |
| Full House + Full House | House Party | zweiter Beteiligter +1 Abwurf |
| Four of a Kind + Four of a Kind | Fourfold | nächster anderer Spieler +25% |
| Straight Flush + Flush | Royal Link | nächster anderer Spieler +25% |
| drei unterschiedliche Arten in drei Teamwertungen | Trinity | drei verschiedene Spieler; nächster anderer +20%. Zu zweit müssen beide beitragen, Bonus +12% |

House Edge verwendet die in der Spezifikation erlaubte getrennte +40-Chips-Variante.
Kein rückwirkendes Neuberechnen einer bereits gewerteten Hand. Native +Chips/+Mult
von Jokern werden dagegen vor Wertungsabschluss über die originale Pipeline wirksam.

## 24 zusätzliche native Joker

Seltenheit/Kaufpreis stehen auf den echten Karten; normale Inventargrenzen,
Debuffs/Verkauf und native Editionen bleiben wirksam. Der Joker muss wirklich im
Jokerbereich liegen und aktiv sein. Angebots-/Reward-Effekte werden vom Host geprüft.

| Joker | Effekt und Grenze |
|---|---|
| The Conductor (Common, $4) | Nach dir wertet ein Mitspieler: nächster anderer +20 Chips, maximal 3/Blind |
| Relay Station (Common, $4) | Erste eigene Hand/Blind: nächster Mitspieler +15 Mult |
| Shared Spark (Uncommon, $6) | Erste Team-Chain/Blind: nächster anderer +10% Coop-Chips |
| Echo Pair (Uncommon, $6) | Gleiche Art wie letzte Mitspielerhand: eigene nächste Hand +30 Chips, einmal/Blind |
| High Card Courier (Common, $4) | Eigene High Card: nächster Mitspieler +25 Chips, einmal/Blind |
| Low Roller (Uncommon, $6) | Erster Beitrag unter 10% Ziel: eigene nächste Hand +25 Mult, einmal/Blind |
| Brotherhood (Rare, $8) | Alle haben beigetragen: nächste eigene Hand ×1,5 Mult, einmal/Blind |
| Chain Weaver (Uncommon, $6) | Erste eigene Chain-Beteiligung/Ante: $2 bei Blinderfolg |
| The Sponsor (Uncommon, $6) | Nach Erfolg $2 anbieten; bei Annahme $1 Erstattung, einmal/Blind |
| The Accountant (Common, $4) | Alle tragen zu bestandener Blind bei: $2, einmal/Blind |
| Mutual Funds (Rare, $8) | +1 Chips je Dollar der Mitspieler, höchstens +100 Chips |
| Double Shift (Rare, $8) | Nach Mitspieler-Paar: nächstes eigenes Paar +40 Mult, einmal/Blind |
| Full House Party (Uncommon, $6) | Nach Mitspieler-Full-House: nächste eigene Hand +30 Chips, einmal/Blind |
| The Mechanic (Uncommon, $6) | Eigene Straße: nächster anderer Beiträger +1 Abwurf, einmal/Ante |
| Flush Signal (Uncommon, $6) | Erster eigener Flush/Blind: nächster Mitspieler +10% Coop-Chips |
| Four-Leaf Pact (Rare, $8) | Zwei Spieler werten Vierling im Ante: je $3 bei Blinderfolg, einmal/Ante |
| Mirror Friends (Rare, $8) | Letzten erlaubten numerischen Mitspieler-Joker-Effekt kopieren, einmal/Blind; keine Kopierer/Mutationen |
| Lucky Delivery (Uncommon, $6) | Erste geeignete ungewählte Tarot/Planet/Spectral-Pack-Karte anbieten, einmal/Ante |
| Cleanup Crew (Common, $4) | Mitspieler nutzt letzten Abwurf: nächste eigene Hand +30 Chips, einmal/Blind |
| Red Thread (Rare, $8) | Zwei verschiedene erste Beiträge: nächste Teamhand +10%, einmal/Blind |
| Sidekick (Common, $4) | Letzten Mitspieler-Rohwert übertreffen: dessen nächste Hand +30 Chips, einmal/Blind |
| The Anchor (Rare, $8) | Erster eigener Joker durch Boss entkräftet: nächste geeignete Hand +50 Chips, einmal/Blind |
| Encore (Rare, $8) | Drei verschiedene Team-Handarten: nächste eigene Hand ×1,5 Mult, einmal/Blind |
| The Syndicate (Legendary, $12) | Alle haben beigetragen: nächste eigene Hand ×1,5 Mult und Mitspieler je +10% nächste Hand, einmal/Ante |

Mirror Friends kopiert nur Chips/Mult/×Mult aus der Allowlist im Code. Blueprint und
Brainstorm dürfen kompatible numerische Effekte über native Jokerpositionen kopieren;
Team-Ressourcen erzeugende Joker sind nicht kopierkompatibel. Alle Folgeboni haben
eine begrenzte Lebensdauer; normales Jokerklonen erzeugt keine endlose Chain.

## Sechs Trinity-Boss-Blinds

| Boss | Native Regel |
|---|---|
| The Chorus | Zwei verschiedene Spieler mit gleicher letzter Handart: nächste passende Hand −20% Basis-Mult |
| The Divider | Erste gewertete Hand jedes Spielers −20% Basis-Mult |
| The Relay | Nach einem anderen Beiträger +10% Basis-Mult |
| The Taxman | Erster Shopkauf nach Erfolg +$2; Preis vor Kauf sichtbar; danach beendet |
| The Silence | Keine Chain-Auslösung; native Wertung bleibt erhalten |
| The Croupier | Entkräftete Farbe: Pik, Herz, Kreuz, Karo; Wechsel alle zwei Teamwertungen, Anzeige im Blindtext |

Originalbosse bleiben im Pool; Zusatzbosse nur Trinity/Solo-Contenttest. Kein Boss
hat HP, Angriff oder eine fremde Spiellogik. [Vanilla-Boss-Scope](VANILLA_BOSSES.md).

## Team-Aktionen

Team-Aktionen → Neuer Transfer → Empfänger wählen. Eine Hand, $1–$5 oder eine
bereits eigene geeignete Verbrauchskarte anbieten. Empfänger nimmt an oder lehnt ab,
Absender kann abbrechen. Erst Annahme verschiebt reale Ressourcen. Während des
Angebots sind Quellaktionen gesperrt. Empfänger braucht einen legalen Slot; Negative
Verbrauchskarten behalten ihre zusätzliche Slotwirkung. Geld hat keine zweite Bank.
Sponsor und Lucky Delivery erscheinen nur bei echter Karte im eigenen Jokerbereich.
Offene Angebote findet man im Team-Menü; mehrere sind durchblätterbar.

Implementiert und lokal geprüft ist nicht gleich online abgenommen. Gemeinsame
Langläufe, tatsächliche Transfers/Shop-Barrieren über mehrere PCs und Recovery sind
als letzter Abschnitt in der Abnahmematrix offen.
