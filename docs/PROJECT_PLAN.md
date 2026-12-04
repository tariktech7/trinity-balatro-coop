# Gemeinsamer Projektplan

Stand: 2026-11-16, 0.3.0-dev. Installierbare native Mod; keine Stable-Freigabe.
Online-Abnahme kommt zuletzt. Details/Evidenz: STATUS.md und ../TEST_REPORT.md.

| Paket | Implementierung | Abnahme | Naechste Aufgabe |
|---|---|---|---|
| Ausspiel-Show / Abstimmungskreise (#14) | implementiert, nur Anzeige | Unit/native Layout + Scoreidentitaet; Online offen | Zwei-Client-Protokoll in VISUAL_FEEDBACK.md |
| Native Integration / Solo | vorhanden | lokale Fixtures bestanden | umfassende Solo-/Profilregression |
| 24 Joker / 16 Chains / 6 Blinds | vorhanden | native + Unit-Fixtures | gemeinsame Runs und Randfaelle |
| Transfers / Shops / Boss-Auswahl | vorhanden | Ledger-/UI-Fixtures | Client-Rennen und echte Inventare |
| Checkpoints / Recovery | vorhanden | lokale Speicherung/Backup geprueft | koordinierter Restore, Hostverlust |
| Modi / UI / Balance | vorhanden | lokale UI geprueft | volle Runs, Controller, kleine Aufloesung |
| Vanilla-Decks / Einsaetze / Aufstieg | 15 Decks, acht Farben, separate Koop-Leiter, x2,1/x3,3/x4,6 | 22 native Setup-Fixtures, Fortschritt/Hooks lokal geprueft | echte Ante-8-Siege und menschliche Balance |
| Anime-Skins | 12 generierte Hofkarten fuer vier Farben, 1x/2x und Kontrast | 104 native Kartenatlas-Pruefungen; native Skin-Menues | Spielbarkeit mit anderen Grafikmods pruefen |
| Steam 2/3/4 Clients | Code vorhanden | UNVERIFIED | abschliessende echte Online-Abnahme |
| Mitspieler-Liveansicht | neu: Lobby-Belegung, verdeckte Hand/Auswahl/Bewegung, ausgespielte Karten | lokale Protokolltests; native Layout-Fixtures | echte 2/3/4-Client-Abnahme |
| Gemeinsame Handabgabe / Lesbarkeit | Bereitschaft, gemeinsame Reservierung, Ruecknahme, dynamische Karten/Fokus | 68 lokale Tests insgesamt; native 720p-Ansichten und Solo-Nachtest | gemeinsame echte Abgabe und Controller-Abnahme |
| Einstieg / Code-Join / Joker-Texte | Host-/Join-Menues, 6-Zeichen-Code im Header, Steam-Suche, 24 erklaerte Joker | Eingabe-/Zulassungs-/Texttests; echte Steam-Verzeichniserstellung und eigene Code-Suche | echten Nichtfreund per Code verbinden |

## Abgleich mit Code und Spezifikation, 16. November 2026

Neu nach Nutzerfeedback: persoenliche Play-Hand-Bestaetigung vor gemeinsamer
Abgabe; keine Reservierung vor vollstaendiger Bereitschaft. Null-Hand-Spieler
blockieren nicht. UI verbessert: groessere Karten, klare Auswahl, Ergebnis-Haltezeit,
native Einzelansicht und temporaere Platzreserve ohne Eingriff ins Kartenbudget.
Recovery-Verbesserung: wartende Bereitschaft bei Disconnect zuruecksetzen und
Host-Ablehnung lokal behandeln statt ueber einen Steam-Selbstversand.
Arbeitsablauf verbessert: CI prueft die Statuspflicht jetzt auch bei main-Pushes.

Die sechs bisherigen Kernpakete sind als Code vorhanden, aber nicht insgesamt
abgenommen. Aktuell blockiert vor allem fehlende echte Client-Evidenz, nicht eine
noch fehlende zweite Spiel-Engine. `content.lua`, `synergy.lua` und `blinds.lua`
enthalten die 24 Joker, 16 Chains und sechs Bosse; `transactions.lua` die Transfers,
`storage.lua` Checkpoints und `gameplay.lua`/`scaling.lua` die Modusregeln.

Noch nicht implementiert: der optionale Modus Flexible Shared Hands, eigene
Team-Tags/Voucher und Steam-Avatare. Eigene generierte Anime-Kartenillustrationen sind
jetzt als optionale native Deck-Skins vorhanden. Die bisherigen
persoenlichen Haende mit angenommenen Transfers ersetzen den flexiblen Modus nicht.
Neue Team-Tags/Voucher sind in der grossen Spezifikation erwaehnt, haben aber noch
keinen konkreten Effektkatalog und keine eigene Umsetzung. Ein Hostwechsel ist jetzt
in der Lobby ohne laufenden Run moeglich; kein Hostwechsel mitten im Run und kein
verteiltes Commit-Journal vorhanden. Diese Grenzen bleiben dokumentiert.

Noch zu pruefen: umfassende Solo-/Profilregression, Controller/kleine Aufloesungen,
Quick-/Endless-Langlaeufe und Balance. Danach echte Einladungen, gleichzeitige
Wertungen, Transfers, Disconnect/Rejoin und gemeinsame Wiederherstellung; drei
Spieler ueber acht Antes, vier ueber mehrere Blinds. Die neue Liveansicht braucht
ebenfalls diese echte Online-Abnahme. Keine offene Gesamt-Abnahme wird allein durch
vorhandenen Code oder Layout-Fixtures geschlossen.

Fuer jede Zeile ein GitHub Issue nutzen. Nicht diese Tabelle als zweite unabhaengige
Zuweisungsliste pflegen: Verantwortung und Diskussion stehen im jeweiligen Issue.
Reihenfolge: lokale Regression/Inhaltsfehler → Balance/UI → echte Online-/Recovery-
Abnahme → Release. Bei neuen Fehlern konkrete Reproduktion und Abnahmekriterium
hinzufuegen. Keine Aufgabe als fertig markieren, nur weil Code vorhanden ist.

Pflicht fuer jede Codeaenderung: Statusdatum/Version, geaenderte Funktion, echte
Testart, Ergebnis und verbleibende Grenzen aktualisieren. Gepruefte Commits duerfen
laut aktueller Nutzeranweisung direkt auf main; Details in CONTRIBUTING.md.
