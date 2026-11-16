# Gemeinsam entwickeln

Projektplan: [docs/PROJECT_PLAN.md](docs/PROJECT_PLAN.md). Aktueller technischer Stand:
[docs/STATUS.md](docs/STATUS.md). Arbeit wird ueber GitHub Issues koordiniert.

1. Vor Arbeitsbeginn main aktualisieren und offene Issues/PRs durchsuchen.
2. Ein vorhandenes Issue uebernehmen (Assignee und Kommentar mit Umfang), bevor
   Code geaendert wird. Ohne Zuweisungsrecht einen Claim-Kommentar schreiben und
   die Bestaetigung eines Maintainers abwarten. Pro Aufgabe eine verantwortliche Person.
3. Branch `fix/<issue>-kurzname` oder `feature/<issue>-kurzname` erstellen.
4. Frueh einen Draft-PR mit `Closes #<issue>` oeffnen. Beruehrte Module und
   Abhaengigkeiten nennen. Bei Ueberschneidungen zuerst im Issue abstimmen.
5. Mit jedem PR STATUS, KNOWN_ISSUES und TEST_REPORT pruefen und die betroffenen
   Angaben aktualisieren. Tests exakt als Unit, natives Spiel oder echte Clients
   kennzeichnen. Fuer Bugfixes Reproduktion, beobachtetes Ergebnis und Nachtest angeben.
6. Anderes Teammitglied reviewed; danach zusammenfuehren und Issue schliessen.
   Bei Abbruch Claim freigeben und Teilstand dokumentieren.

Die CI verlangt bei Mod-Codeaenderungen ein mitgeaendertes STATUS.md. Sie kann
inhaltliche Richtigkeit nicht feststellen. Kein automatischer Prozess erfindet
Fortschritt; der jeweilige PR-Autor aktualisiert den Stand mit seinem Code.

Lokal: `powershell -File tools/Test-Native.ps1` mit eigener Balatro-Installation.
Paket: `powershell -File tools/Package-Native.ps1`. Upload-Pruefung:
`powershell -File tools/Check-Repository.ps1` (Git muss im PATH sein).
CI benoetigt keine Balatro-Dateien und fuehrt keine echte Spiel-/Online-Abnahme aus.

Nie Spiel-EXE/DLLs, entpackten Balatro-Code, Assets, Saves, Logs, Tokens, persoenliche
Pfade oder ungepruefte Archive committen. local/ und dist/ bleiben lokal.
Nur Mod-Code mit geklaerter Lizenz beitragen; GPL-3.0 und Attribution erhalten.
Freunde werden vom Besitzer unter Repository Settings → Collaborators eingeladen.
