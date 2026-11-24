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


## Ein Release veröffentlichen

1. Die Version in `Trinity/Trinity.json` und `Trinity/main.lua` abgleichen und
   den passenden Abschnitt im Changelog ergänzen.
2. Die geprüften Änderungen auf `main` bringen. Einen unverbrauchten Tag
   `v<VERSION>` für diesen Commit erstellen und pushen.
3. Der Workflow **Publish TRINITY release** prüft den Tag, baut Installer und
   Mod-ZIP sowie den Universal-Installer für macOS, prüft die Pakete, berechnet
   die finalen Prüfsummen und veröffentlicht alle Download-Dateien zusammen. Tags veröffentlichter
   Releases bleiben fest. Einen fehlgeschlagenen Upload in **Actions** auf
   `main` mit dem vorhandenen Tag neu starten. Für Änderungen an der Mod
   einen neuen Versions-Tag verwenden.

Bei unveränderten Build-Eingaben übernimmt der Release-Workflow die geprüfte
unsignierte Setup-Datei aus dem letzten Release. So behält sie ihre Prüfsumme
für reine Mod-Updates. Bei Änderungen am Setup entsteht ein neuer Build.

Für automatische Authenticode-Signaturen braucht das Projekt ein verifiziertes
öffentlich vertrauenswürdiges Azure Artifact Signing-Profil. Der GitHub-Workflow
nutzt OIDC. Die föderierte Identität braucht die Rolle **Artifact Signing
Certificate Profile Signer** für das Profil und muss die Release-Tags dieses
Repositories abdecken. In GitHub Actions die Variablen `AZURE_CLIENT_ID`,
`AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID`, `TRINITY_SIGNING_ENDPOINT`,
`TRINITY_SIGNING_ACCOUNT` und `TRINITY_SIGNING_PROFILE` setzen. Danach
`TRINITY_SIGNING_ENABLED` auf `true` setzen. Der Release-Workflow prüft dann
Herausgebersignatur und Zeitstempel vor der Veröffentlichung.
[Einrichtung von Azure Artifact Signing und OIDC](https://github.com/Azure/artifact-signing-action#usage).

## Screenshots und sensible Daten

Projektbilder liegen unter `docs/screenshots/`. Verwende Aufnahmen aus der
Ingame-QA mit Testnamen. Prüfe sichtbare Profilnamen, Lobbycodes, IDs und
Bildmetadaten. Hinterlege die SHA-256-Prüfsumme im Manifest.

Die CI prüft erlaubte Dateien und scannt den Git-Verlauf mit Gitleaks. Prüfe
vor einer Sichtbarkeitsänderung auch Commit-Metadaten, Releases, offene und
geschlossene Diskussionen sowie gespeicherte CI-Artefakte. Zugangsdaten dürfen
ausschließlich über die dafür vorgesehenen lokalen oder CI-Secrets laufen.
