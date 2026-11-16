# Implementierungsstand — 0.3.0-dev, 16. November 2026

Letzte Nutzeranweisung: alle unabhängigen Inhalte/Systeme jetzt implementieren,
echte Online-Abnahme zuletzt. Kein zweiter PC mit eigenem Steam-Konto verfügbar.
Online bleibt UNVERIFIED; die geänderte Reihenfolge ist keine bestandene Abnahme.

Quelle ist ausschließlich `Trinity/`, installiert auch im echten Mods-Verzeichnis.
Balatro 1.0.1o-FULL (Steam 17459173), Lovely 0.10.0, Steamodded 26.1104.0~dev-c,
Quellcommit 6916f1e5. Das ursprüngliche Balatro.exe wurde nicht verändert.

Implementiert:
- native Hauptmenü-Ergänzung, private Steam-Sitzung, Fingerprint, 2–4 Sitze,
  Einladung/Join, Bereitschaft, Deck/Einsatz/Seed, fünf Regelmodi, RTT-Anzeige;
- unabhängige native Spielerzustände, persönliches Handbudget, gemeinsames Chipziel,
  idempotente Host-Commits und Barriere für bereits angenommene Wertungen;
- native Blind-/Skip-Abstimmung, eigene Shops, Ready-Barriere, native Boss-Regeln,
  Synchronisierung von Zielsenkungen/Deaktivierungen und Mr.-Bones-Ausnahme;
- alle 16 Chains, alle 24 zusätzlichen SMODS-Joker, sechs SMODS-Boss-Blinds;
- angenommene Hände-, Geld- und Verbrauchskarten-Transfers, Sponsor/Lucky Delivery;
- vollständige native lokale Snapshots, Schema 2, SHA-256, UTF-8-Windows-Pfade,
  atomare Ersetzung/Backup, Wiederherstellungs-Lobby mit Originalidentitäten;
- nativer Solo-Contenttest, Regeln-/Chain-Menü, getrennte Test-Saves, Solo-Schutz.
- Mitspieler-Seitenleiste fuer bis zu drei andere Spieler: verbundene Lobbyplaetze,
  verdeckte Handkarten mit Auswahl/Bewegung und aufgedeckte ausgespielte Karten.
  Ephemere, begrenzte 10-Hz-Updates ueber den Host; keine Handwerte im Hand-Payload.
  Native UIBox/Sprite-Objekte, ohne zusaetzliche Gameplay-Karten. Im Team-Menue
  ausblendbar; veraltete Vorschauen nach drei Sekunden verborgen.

Ausgeführt: 51 Syntax/Ledger/Inhalt-/Vorschautests; tatsächliche native Wertungsfälle für
24 Joker, sechs neue und 28 originale Boss Blinds, zehn zusätzliche Joker-Fälle;
originaler Solo-Speicherdispatcher in isoliertem Profil; Prüfsummen-/Backup-Test mit
Unicode-Dateiname und Schutztest gegen Solo-Save-Löschung beim Moduswechsel.
Siehe TEST_REPORT.md für Umfang und Grenzen. Team-Historien in einzelnen
Inhaltsfixtures sind Teststimuli, keine verbundenen Clients oder Multiplayer-Beweise.
Die Liveansicht wurde mit abgetrennten nativen Layout-Fixtures fuer 2/3/4 Plaetze
geprueft, auch bei 1280x720; dabei wurden keine Session-Mitglieder oder verbundenen Peers angelegt.
Die Uebertragung zwischen echten Rechnern bleibt UNVERIFIED.

Noch zwingend: echte Einladungsrunde mit zwei Clients; drei Spieler über acht Antes;
vier Spieler über mehrere Blinds; Gleichzeitigkeit, Transfers, Shop/Skip/Payout,
Gast-/Host-Ausfall, koordinierte Wiederherstellung und Langzeitruns. Außerdem
menschliche Balance-, Controller- und umfassende Solo-/Modkompatibilitäts-Abnahme.
Die Mod ist installierbarer Entwicklungsstand; COMPLETE/Stable ist nicht erreicht.

Altes Standalone/RPG-Material und alte ZIPs bleiben archiviert in `local/legacy-v2/`.
Backups in `local/mod-reset-backup/` und `local/content-v03-backup/` erhalten.
Beim Architekturreset war kein Git vorhanden; keine alte Historie wurde geloescht.
Seit 2026-11-16: privates GitHub-Repository JoyBoyra/trinity-balatro-coop,
gemeinsamer Projektplan in PROJECT_PLAN.md und Arbeitsablauf in CONTRIBUTING.md.
Aktuelle Nutzeranweisung erlaubt gepruefte direkte Commits auf main. Jede
Mod-Codeaenderung aktualisiert diesen Stand; Push-CI prueft Repository-Hygiene,
PR-CI zusaetzlich die Statuspflicht. Aufgaben ueber Issues koordinieren.
