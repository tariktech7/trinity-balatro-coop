# TRINITY — laufender Prüfauftrag, Spezifikation v3

Aktueller Zusatz vom 17. November: docs/VISUAL_FEEDBACK.md. Alte parallele
Spotlight-Show ersetzt: native Auswertung Spieler 1, dann Spieler 2/3/4, danach
Abschlussuebersicht mit Koop-Boni. Zuschauer bestaetigen vollstaendige Anzeige;
25 % langsameres natives Tempo. Dies ersetzt die alte Vorgabe ohne zusaetzliche
Freigabesperre. Native Scores einmal, keine fremde Hand erneut auswerten.

Die neueste Nutzeranweisung gilt: Inhalte und lokale Integration fertigstellen;
Online-Abnahme kommt ZULETZT. Nicht auf einen zweiten Steam-Client warten, um
unabhängige Implementierung zu leisten. Online trotzdem ausdrücklich UNVERIFIED.

`docs/MOD_ONLY_SPEC_V3.md` ersetzt alle älteren Trinity-Designs. Nur `Trinity/` ist
Shipping-Quelle. Eine installierbare Mod IM originalen Steam-Balatro entwickeln.
Originale Karten, Joker-Pipeline, Chips × Mult, Shops, Grafik, Ton, Blinds und
Fortschritt nutzen. Niemals Standalone-Engine, Ersatzwertung, RPG, HP oder Leben.

Bei Fortsetzung zuerst AGENTS.md, Spezifikation, docs/STATUS.md, KNOWN_ISSUES.md,
TEST_REPORT.md und docs/RELEASE_TEST_MATRIX.md lesen und mit Code abgleichen.
Kein Plan als Ersatz für Umsetzung; offene lokale Probleme selbst beheben.

Stand 0.3.0-dev: 24 Joker, 16 Chains, sechs Blinds, fünf Modi, Transfers,
Wiederherstellung und Solo-Test implementiert. Native Testnachweise siehe Bericht.
Nächste Aufgaben aus aktuellem Code/Evidenz ableiten, nie alte Fehlstände behaupten.

Prüffragen bei jeder Änderung:
- Läuft die Funktion in originalem Steam-Balatro, ohne Ersatzrenderer/-wertung?
- Sind eigene native Hände/Discards/Shops erhalten und Team-Chips korrekt getrennt?
- Genau ein Commit pro Aktion, sichere Schwellenbarriere, keine mehrfachen Rewards?
- Braucht der Effekt einen wirklich vorhandenen, aktiven Joker? Stimmen Tooltip,
  Zeitpunkt, Empfänger, Reset, Deckslot und Kopiergrenzen mit der Implementierung?
- Bleiben Solo-Save und Profil erhalten, auch beim asynchronen Moduswechsel?
- Snapshot vollständig/atomar, Version/Hash/Originalidentität geprüft, Fehler sichtbar?
- Enthält das ZIP nur Mod-Quellcode, Dokumentation und Lizenz, keine Spielassets?
- Welche Prüfung wurde ausgeführt, welche ist nur Unit-Fixture, welche ungeprüft?

Abnahme:
- [ ] Gate 1: native Integration inklusive umfassender Solo-/Profilregression.
- [ ] Gates 2–4: getrennte echte Steam-Clients, 2/3/4 Spieler, Shops/Bosse/Langläufe,
  Disconnect/Rejoin/Hostausfall/Wiederherstellung. LETZTER Testabschnitt.
- [ ] Gate 5: alle Inhalte in echten gemeinsamen Runs geprüft (lokale Fixtures da).
- [ ] Gate 6: installierbares Paket besteht reale Gesamt-Abnahme.

Keine dieser offenen Gesamt-Abnahmen durch Unit-Tests oder einen lokalen Host
ersetzen. Erst COMPLETE nennen, wenn wirklich alles nachgewiesen ist. Bis dahin
nutzbaren installierten Code/Paket und präzise verbleibende Grenzen liefern.

## 17 November 2026: authorized shared-Joker amendment

The latest user request adds one shared native Joker slot and one unanimous
purchase per run, mandatory equal personal shares, expensive rerolls, permanent
mutually confirmed card swaps and borrowing native scoring Jokers. Handshake
explicitly adds one highest shared native poker hand with played-card bonuses
but WITHOUT another ordinary Joker chain. Use native game classification and
card methods; no independent poker evaluator. Current rules and balance are in
[COOP_JOKERS.md](docs/COOP_JOKERS.md). Original player score ledgers remain native observations.
The user authorizes autonomous balancing, repeated in-game QC and direct main
push after review. Real separate-client acceptance remains a distinct final gate.
