# Bekannte Grenzen - 0.4.14-dev

**Memory Poker:** Ein echtes Duell über zwei Steam-Clients steht aus. Verliert
ein Teilnehmer die Verbindung, wird das Duell beendet. Es gibt für diesen
Matchtyp keinen gespeicherten Neustart mitten im Duell.

Der Solo-Contenttest bietet den Teamjoker zum regulaeren eigenen Anteil an, kann
aber keine Partnerhaende oder Partnerjoker erfinden. Seine Vorschau erklaert
diese Grenze. Die 24 regulären Trinity-Joker haben eigene Motive. Sie erscheinen als
Zufallsangebote im Shop.
Das separate Drei-Karten-Teamangebot ist dagegen bis zum Einmalkauf garantiert.

## Hostwechsel - 4. Dezember 2026

- **Nur Lobby:** Der Host kann die Lobby an einen verbundenen Spieler uebergeben;
  Verlassen uebergibt automatisch, solange kein Run laeuft. Ein stummer Host wird nach kurzer Frist durch
  den verbundenen Spieler mit der niedrigsten Steam-ID ersetzt. Ein laufender Run
  ist nicht uebertragbar, weil die Wertungsabrechnung beim Host liegt; dort gelten
  weiterhin die passenden lokalen Checkpoints.
- **Geteiltes Lobby-Bild:** Kehrt ein bereits ersetzter Host zurueck, koennen zwei
  Lobbys nebeneinander bestehen. Gaeste muessen dann neu beitreten; der Mod kann
  das ohne verteiltes Journal nicht aufloesen.
- **Abnahme:** Elf lokale Wahl-/Uebergabe-/Timeout-Pruefungen bestehen. Der
  Wechsel zwischen zwei echten Steam-Clients und die Menuefuehrung im Spiel sind
  noch nicht abgenommen.

## Gemeinsame Joker

Lokale native Wertungen und Protokoll-Fixtures sind geprueft; echte 2/3/4-PC-Runs,
Reconnect waehrend einer Teamtransaktion und vollstaendige Balance-Kampagnen stehen
noch aus. Keine Behauptung einer hundertprozentigen Crashfreiheit. Versionswechsel
braucht neue Koop-Runs und identische Builds auf allen PCs.

Handschlag wertet ausgespielte Kartenboni, keine weiteren Jokerketten, Geld- oder
Zerstoerungseffekte und keine Resthand. Normale Joker wie Four Fingers/Oops wirken
nicht auf diese Zusatzwertung. Jokermania leiht Wertungsverhalten; permanente
Inventar-/Shop-/Blindstart-Effekte werden nicht nachtraeglich ausgeliehen. Originale
Partnerjoker behalten ihre Werte. Finale Balance braucht echte gemeinsame Runs.
Bei unerwarteten nativen Fehlern pausiert die Teamwertung mit einer Fehlermeldung;
es wird kein Ersatzscore erfunden. Neuartige Handtypen anderer Mods fallen auf die
vollstaendige native Suche zurueck (bis 15.504 Kandidaten, verteilt ueber Frames).

## Installer

Setup 2.0: Windows 10/11 x64 mit eingebautem .NET Framework; keine PowerShell-
Laufzeit/Skripte. Die Setup-EXE ist unsigniert;
Pruefsummen und Quellcode liegen im Release. Netz-/Proxy-/Schreibrechte koennen
Installationen verhindern; Fehler werden angezeigt und Backups behalten. GitHub-
und Steam-Anmeldung erfordern den Nutzer im offiziellen Browser/Client. Private
Releases bleiben nur fuer berechtigte Konten zugaenglich; GitHub-Device-Login
mit Einmalcode im Browser, keine eigene TRINITY-OAuth-App. Oeffentliche brauchen
keinen Login. Alte Koop-Checkpoints bleiben quellstandgebunden. Neue Framework-
Pins erfordern ein aktualisiertes Setup. Kein Nachweis auf einem zweiten frischen
Windows-System oder fuer alle Drittanbieter-Modkombinationen.

## 0.3.1-dev: aktueller Visual-Fix

Die alte parallele Spotlight-Anzeige und ihre per-Frame-Objektanhaeufung sind
ersetzt. Native Einzelhaende mit Zuschauerbestaetigung, danach Koop-Uebersicht.
Lokale native Messungen sind stabil; Zwei-PC-FPS, exaktes Remote-Timing und
Langlaeufe muessen beide Spieler nachtesten. Standard-Displayereignisse sind auf
512 pro Hand und 32 Joker begrenzt; fremde Mod-Callbacks werden nie fern ausgefuehrt.
Alte Full/Short/Off-Show und deren historische Screenshots gelten nicht mehr als
aktuelle Funktionsbeschreibung. Neue Version erfordert identische Dateien und
neue Lobby; alte Koop-Checkpoints bleiben an ihren alten Quellstand gebunden.

## Menu feedback fix, 17 November

Old submenu errors and repeated overlay entrance are fixed in source. Navigation
or a new attempt dismisses stale feedback; passive refresh retains current errors.
103 local LuaJIT checks passed; actual menu/controller retest is still open because
the user was playing during preparation. No automatic QA request remains installed.

- **Show/Abstimmungen #14:** Beide implementiert; lokale/nativ abgetrennte
  Fixtures vorhanden. Echte gemeinsame Animationen, Stimmen nach Reconnect und
  Signalverzoegerungen noch nachtesten. Details: docs/VISUAL_FEEDBACK.md.
- **Ausspiel-Show #14:** Feste Sitzreihenfolge ersetzt das widerspruechliche
  "Partner zuerst auf jedem Client". Team-Endwert stammt aus Authority, nicht
  aus dem persoenlichen native_score. Wird das native Sperrfenster kuerzer, endet
  auch die Show, ohne neue Sperre. Einzelne Joker-Effektbeitraege werden nicht
  geraten; die native Auswertung bleibt auf dem verantwortlichen Client.

- **Shop-Crash #11:** Mehrfach eingeplantes natives Shop-Schliessen korrigiert.
  Lokaler echter Shop-Ausgang und verzÃ¶gerte Callback-Regression bestanden;
  naechste gemeinsame Shop-Runde mit identischem Fix auf beiden PCs nachtesten.
- **Symbolfarben #12:** Anime-Eckzeichen werden zur Laufzeit an Original-Inkfarben
  angepasst, nativ fuer normale/hohe Kontraste und 1x/2x geprueft. Keine Aenderung
  der Charakterillustrationen oder mitgelieferten PNGs; andere Grafikmods ungeprueft.

- **Team-Anzeige #9:** Code-Beitritt mit zwei Konten jetzt bestaetigt;
  Karten fehlten laut Nutzer auch waehrend der Blind. Aussenanker des Team-HUD
  durch Integration in die sichtbare Seitenleiste ersetzt; beide Namen/Bereitschaft,
  Team-Chips/Aktionen und begrenzte Karten-Layouts ergaenzt.
  Nachtest auf beiden Rechnern bleibt offen; lokale UI-Fixtures ersetzen ihn nicht.

- **Historischer Nachtest #6/#8:** Zwei echte Clients haben per Steam-Einladung
  verbunden. Nil-Blind-Startcrash, Owner-Abfrage vor Steam-Mitgliedschaft und
  wiederholte Hostverlustmeldung sind im Code korrigiert (86 lokale Checks).
  Code-Join, gemeinsames Spielen und Hostverlust-Ausstieg nach dem Fix weiterhin
  UNVERIFIED. Beide brauchen identischen Quellstand; docs/COOP_JOIN_FIX.md.

- **Online-Gesamtabnahme UNVERIFIED:** Zwei Konten haben per Einladung verbunden;
  der anschliessende Start crashte vor dem aktuellen Fix. Simultane Haende,
  2/3/4-Client-Runs und Netzwerkrandfaelle sind noch nicht abgenommen. Lokale
  Pruefungen und ein Lobbybeitritt ersetzen keine erfolgreiche gemeinsame Runde.
- **Code-Join:** Sechs Zeichen, echte Steam-Verzeichnisveroeffentlichung/-suche,
  Zulassung und Callback-Registrierung geprueft; noch kein echter Nichtfreund
  beigetreten. Steam-Suchverzeichnis ist kein Freunde-/Passwortschutz. Offline/LAN
  ohne Steam nicht enthalten. Kollisionen werden abgewiesen; Host muss dann neu
  erstellen. Gleiche Moddateien erforderlich; kein externer eigener Server noetig.
- **Gemeinsame Abgabe:** Logische Host-Barriere implementiert und lokal geprueft.
  Kein Nachweis fuer framegenau gleiche Animationen ueber verschiedene Netzwerke.
  Vor Freigabe kann Bereitschaft zurueckgenommen werden; danach sind die Haende
  angenommen und werden fertig gewertet. Gruppen- und Reconnect-Abnahme mit
  echten Clients steht aus; Solo bleibt sofortiges Ausspielen.
- **Liveansicht:** Lokale Protokoll- und native Layout-Fixtures fuer 2/3/4 Plaetze
  vorhanden; keine echte Rechner-zu-Rechner-Abnahme. Maximal zehn Updates/Sekunde,
  keine Video-/Pixeluebertragung. Handkarten bleiben verdeckt; Miniaturen zeigen
  nach dem Ausspielen native Werte/Farben und Grund-Enhancements, derzeit keine
  Editions-/Siegelshader oder vollstaendige Wertungsanimationen. Kurze Vorschau-
  Umdrehanimation, Ergebnis-Haltezeit und Einzelansicht sind vorhanden. Boss-verdeckte
  Karten bleiben verdeckt. Obergrenze 128 Handkarten/5 ausgespielte Karten;
  beliebig grosse modifizierte Haende werden nicht vollstaendig dargestellt.
- **Wiederherstellung:** Implementiert, aber nur lokale atomare Speicherung,
  PrÃ¼fsumme, Unicode-Pfad und Backup-Fallback nativ geprÃ¼ft. Nach Prozessverlust
  braucht jeder Teilnehmer einen passenden lokalen Checkpoint und das ursprÃ¼ngliche
  Host-Konto. Ein Hostwechsel ist nur in der Lobby ohne laufenden Run moeglich;
  kein Hostwechsel mitten im Run, kein verteiltes Commit-Journal und keine
  Garantie, jeden unterschiedlichen Autosave-Stand zusammenfÃ¼hren zu kÃ¶nnen.
- **Vertrauen:** Fremde native Wertungen werden nicht auf dem Host neu berechnet.
  IdentitÃ¤t, Runde, Aktion, Handbudget und Wiederholungen werden geprÃ¼ft; kein
  Anti-Cheat, kein vertrauenswÃ¼rdiges Ranglistenformat.
- **KompatibilitÃ¤t:** Baseline ist nur originales Balatro plus die gepinnten
  Lovely/Steamodded-Versionen und Trinity auf Windows x64. Andere Multiplayer-,
  Talisman-, Cryptid- und Big-Number-Mods werden nicht unterstÃ¼tzt. NaN/Unendlich
  werden abgelehnt; native endliche Doubles sind das Zahlenformat.
- **Testumfang:** Die 28 Vanilla-Boss-Tests prÃ¼fen je einen nativen Wertungsfall,
  keine vollstÃ¤ndigen Boss-Runs. Joker-Fixtures und zehn RandfÃ¤lle decken nicht
  sÃ¤mtliche Kopier-, Pack-, Tag-, Voucher-, Geld- oder Multiplayer-Kombinationen ab.
- **Solo-Contenttest:** Keine kÃ¼nstlichen Teammitglieder. TeamabhÃ¤ngige Joker und
  Chains benÃ¶tigen echte Mitspieler. Der gewÃ¤hlte Joker und Boss sind nativ testbar,
  nicht automatisch ihre gesamte Koop-Wirkung. TestlÃ¤ufe sind ungewertet/isoliert.
- **Balance:** 2,1/3,3/4,6 und Hardcore zusÃ¤tzlich 1,25 sind Ausgangswerte. Noch keine
  echte Drei-Spieler-Kampagne oder menschliche Balance-Stichprobe. Quick Run nutzt
  legales Red-/gewÃ¤hltes Deck, normalen Start und Sieg nach Ante 4, kein eigenes Spiel.
- **Einsatz-Aufstieg:** Separate Koop-Leiter pro Konto/Profil, Solo-Unlocks als
  verfuegbare Grundlage, acht Farben und native Deckbedingungen implementiert.
  Zufallsruns zaehlen trotz intern gemeinsamem Seed; eigene Seeds/Quick/Tests nicht.
  Lokale Sieg-/Replay-/Shop-Race-Fixtures bestanden. Noch kein echtes Team durch
  Ante 8 mit gemeinsamem Sieg und anschliessendem Neustart gespielt.
- **Anime-Skins:** Zwoelf generierte Hofkarten, normale/kontrastreiche 1x/2x-Atlanten.
  Native Zuordnung fuer alle 52 Karten in beiden Paletten geprueft. Keine neuen
  Logos auf Zahlenkarten/Assen. Nicht auf anderen Grafikmods oder Konsolen getestet.
- **Sprache/UI:** HauptmenÃ¼s, Karten, Blinds und Ã¶ffentliche Meldungen Deutsch/Englisch; rohe
  Fehlerdetails und Steam-/Dateisystemdiagnosen kÃ¶nnen Englisch bleiben. Noch keine vollstÃ¤ndige
  Controller-, kleine-AuflÃ¶sung- oder Sonderzeichen-Abnahme. Avatare nicht ergÃ¤nzt.
- **Optionale Extras:** Flexible Shared Hands, neue Team-Tags/Voucher und eigene
  Grafiken sind nicht enthalten. PersÃ¶nliche HÃ¤nde mit angenommenen Transfers sind
  implementiert. Die Zusatzkarten referenzieren vorhandene native Atlanten.
- **Framework:** Gepinntes Steamodded ist eine Entwicklungsversion; dessen unverÃ¤nderte
  back.lua-Patchwarnung blieb bestehen. Die protokollierten nativen Tests liefen.

Keine Stable-/Complete-Aussage. Online wird gemÃ¤ÃŸ Nutzeranweisung zuletzt getestet.

## Anime enhancement fix, 17 November

- **Anime-Verstaerkungen:** Deckendes Papier der eigenen Frontgrafik zur Laufzeit
  transparent gemacht. 89 lokale Checks und 180 echte native Menue-Karten mit
  Witcher-Vergleich bestanden (normal + acht Enhancements, 1x/2x, lc/hc).
  White-Art-Details bleiben eingeschlossen erhalten. Keine neue Scoring-Pipeline;
  Edition-/Siegel-Kombinationen und ein gemeinsamer Run nach dem Fix sind nicht
  gesondert abgenommen. Opt-in Grafiktest wird nicht automatisch ausgeliefert.
