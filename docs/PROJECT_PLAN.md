# Gemeinsamer Projektplan

Stand: 2026-11-16, 0.3.0-dev. Installierbare native Mod; keine Stable-Freigabe.
Online-Abnahme kommt zuletzt. Details/Evidenz: STATUS.md und ../TEST_REPORT.md.

| Paket | Implementierung | Abnahme | Naechste Aufgabe |
|---|---|---|---|
| Native Integration / Solo | vorhanden | lokale Fixtures bestanden | umfassende Solo-/Profilregression |
| 24 Joker / 16 Chains / 6 Blinds | vorhanden | native + Unit-Fixtures | gemeinsame Runs und Randfaelle |
| Transfers / Shops / Boss-Auswahl | vorhanden | Ledger-/UI-Fixtures | Client-Rennen und echte Inventare |
| Checkpoints / Recovery | vorhanden | lokale Speicherung/Backup geprueft | koordinierter Restore, Hostverlust |
| Modi / UI / Balance | vorhanden | lokale UI geprueft | volle Runs, Controller, kleine Aufloesung |
| Steam 2/3/4 Clients | Code vorhanden | UNVERIFIED | abschliessende echte Online-Abnahme |

Fuer jede Zeile ein GitHub Issue nutzen. Nicht diese Tabelle als zweite unabhaengige
Zuweisungsliste pflegen: Assignee, Claim, PR und Diskussion stehen im jeweiligen Issue.
Reihenfolge: lokale Regression/Inhaltsfehler → Balance/UI → echte Online-/Recovery-
Abnahme → Release. Bei neuen Fehlern konkrete Reproduktion und Abnahmekriterium
hinzufuegen. Keine Aufgabe als fertig markieren, nur weil Code vorhanden ist.

Pflicht fuer jeden Code-PR: Statusdatum/Version, geaenderte Funktion, echte Testart,
Ergebnis und verbleibende Grenzen aktualisieren. CONTRIBUTING.md beschreibt Claims.
