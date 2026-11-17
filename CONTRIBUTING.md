# Gemeinsam entwickeln

Bei Ausspiel-Show/Abstimmungsanzeigen auch docs/VISUAL_FEEDBACK.md pruefen:
native Scoreidentitaet erhalten; sequentielle Freigabe gemaess neuestem Auftrag. Bounds bei 1280x720
und 1024x768 belegen, echte Clients gesondert protokollieren.

Projektplan: [docs/PROJECT_PLAN.md](docs/PROJECT_PLAN.md). Aktueller technischer Stand:
[docs/STATUS.md](docs/STATUS.md). Arbeit wird ueber GitHub Issues koordiniert.

1. Vor Arbeitsbeginn `main` aktualisieren und offene Issues/PRs durchsuchen.
2. Aufgaben und Ueberschneidungen anhand der bestehenden Issues koordinieren.
   Pro Aufgabe eine verantwortliche Person; keine fremden Aenderungen ueberschreiben.
3. Nach ausdruecklicher Nutzeranweisung vom 16. November 2026 duerfen gepruefte
   Aenderungen direkt auf `main` committed und gepusht werden. Ein PR und eine
   zusaetzliche Freigabe des Repository-Besitzers sind fuer diesen Ablauf nicht Pflicht.
   Vor jedem Push den aktuellen Remote-Stand pruefen; niemals Force-Push verwenden.
4. Kleine, nachvollziehbare Commits verwenden. Branches und PRs bleiben fuer
   groessere oder parallel bearbeitete Aenderungen moeglich. Falls Branchschutz
   direkte Pushes verhindert, den Schutz respektieren und einen PR verwenden.
5. Mit jeder Aenderung STATUS, KNOWN_ISSUES und TEST_REPORT pruefen und die betroffenen
   Angaben aktualisieren. Tests exakt als Unit, natives Spiel oder echte Clients
   kennzeichnen. Fuer Bugfixes Reproduktion, beobachtetes Ergebnis und Nachtest angeben.
6. Vor dem Push die Aenderungen und Testergebnisse pruefen. Issues erst nach
   erfuellter Abnahme schliessen; Teilstaende und offene Grenzen dokumentieren.

Bei Mod-Codeaenderungen ist ein mitgeaendertes STATUS.md Pflicht; Push- und PR-CI
kontrollieren das automatisch und pruefen die Repository-Hygiene.
Die CI kann inhaltliche Richtigkeit nicht feststellen. Kein automatischer Prozess
erfindet Fortschritt; der jeweilige Autor aktualisiert den Stand mit seinem Code.

Lokal: `powershell -File tools/Test-Native.ps1` mit eigener Balatro-Installation.
Paket: `powershell -File tools/Package-Native.ps1`. Upload-Pruefung:
`powershell -File tools/Check-Repository.ps1` (Git muss im PATH sein).
CI benoetigt keine Balatro-Dateien und fuehrt keine echte Spiel-/Online-Abnahme aus.

Nie Spiel-EXE/DLLs, entpackten Balatro-Code, Assets, Saves, Logs, Tokens, persoenliche
Pfade oder ungepruefte Archive committen. local/ und dist/ bleiben lokal.
Nur Mod-Code mit geklaerter Lizenz beitragen; GPL-3.0 und Attribution erhalten.
Freunde werden vom Besitzer unter Repository Settings → Collaborators eingeladen.
