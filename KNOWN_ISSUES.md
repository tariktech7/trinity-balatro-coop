# Bekannte Grenzen — 0.3.0-dev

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
  Lokaler echter Shop-Ausgang und verzögerte Callback-Regression bestanden;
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
  Prüfsumme, Unicode-Pfad und Backup-Fallback nativ geprüft. Nach Prozessverlust
  braucht jeder Teilnehmer einen passenden lokalen Checkpoint und das ursprüngliche
  Host-Konto. Kein nahtloser Hostwechsel, kein verteiltes Commit-Journal und keine
  Garantie, jeden unterschiedlichen Autosave-Stand zusammenführen zu können.
- **Vertrauen:** Fremde native Wertungen werden nicht auf dem Host neu berechnet.
  Identität, Runde, Aktion, Handbudget und Wiederholungen werden geprüft; kein
  Anti-Cheat, kein vertrauenswürdiges Ranglistenformat.
- **Kompatibilität:** Baseline ist nur originales Balatro plus die gepinnten
  Lovely/Steamodded-Versionen und Trinity auf Windows x64. Andere Multiplayer-,
  Talisman-, Cryptid- und Big-Number-Mods werden nicht unterstützt. NaN/Unendlich
  werden abgelehnt; native endliche Doubles sind das Zahlenformat.
- **Testumfang:** Die 28 Vanilla-Boss-Tests prüfen je einen nativen Wertungsfall,
  keine vollständigen Boss-Runs. Joker-Fixtures und zehn Randfälle decken nicht
  sämtliche Kopier-, Pack-, Tag-, Voucher-, Geld- oder Multiplayer-Kombinationen ab.
- **Solo-Contenttest:** Keine künstlichen Teammitglieder. Teamabhängige Joker und
  Chains benötigen echte Mitspieler. Der gewählte Joker und Boss sind nativ testbar,
  nicht automatisch ihre gesamte Koop-Wirkung. Testläufe sind ungewertet/isoliert.
- **Balance:** 2,1/3,3/4,6 und Hardcore zusätzlich 1,25 sind Ausgangswerte. Noch keine
  echte Drei-Spieler-Kampagne oder menschliche Balance-Stichprobe. Quick Run nutzt
  legales Red-/gewähltes Deck, normalen Start und Sieg nach Ante 4, kein eigenes Spiel.
- **Einsatz-Aufstieg:** Separate Koop-Leiter pro Konto/Profil, Solo-Unlocks als
  verfuegbare Grundlage, acht Farben und native Deckbedingungen implementiert.
  Zufallsruns zaehlen trotz intern gemeinsamem Seed; eigene Seeds/Quick/Tests nicht.
  Lokale Sieg-/Replay-/Shop-Race-Fixtures bestanden. Noch kein echtes Team durch
  Ante 8 mit gemeinsamem Sieg und anschliessendem Neustart gespielt.
- **Anime-Skins:** Zwoelf generierte Hofkarten, normale/kontrastreiche 1x/2x-Atlanten.
  Native Zuordnung fuer alle 52 Karten in beiden Paletten geprueft. Keine neuen
  Logos auf Zahlenkarten/Assen. Nicht auf anderen Grafikmods oder Konsolen getestet.
- **Sprache/UI:** Hauptmenüs, Karten, Blinds und öffentliche Meldungen Deutsch/Englisch; rohe
  Fehlerdetails und Steam-/Dateisystemdiagnosen können Englisch bleiben. Noch keine vollständige
  Controller-, kleine-Auflösung- oder Sonderzeichen-Abnahme. Avatare nicht ergänzt.
- **Optionale Extras:** Flexible Shared Hands, neue Team-Tags/Voucher und eigene
  Grafiken sind nicht enthalten. Persönliche Hände mit angenommenen Transfers sind
  implementiert. Die Zusatzkarten referenzieren vorhandene native Atlanten.
- **Framework:** Gepinntes Steamodded ist eine Entwicklungsversion; dessen unveränderte
  back.lua-Patchwarnung blieb bestehen. Die protokollierten nativen Tests liefen.

Keine Stable-/Complete-Aussage. Online wird gemäß Nutzeranweisung zuletzt getestet.

## Anime enhancement fix, 17 November

- **Anime-Verstaerkungen:** Deckendes Papier der eigenen Frontgrafik zur Laufzeit
  transparent gemacht. 89 lokale Checks und 180 echte native Menue-Karten mit
  Witcher-Vergleich bestanden (normal + acht Enhancements, 1x/2x, lc/hc).
  White-Art-Details bleiben eingeschlossen erhalten. Keine neue Scoring-Pipeline;
  Edition-/Siegel-Kombinationen und ein gemeinsamer Run nach dem Fix sind nicht
  gesondert abgenommen. Opt-in Grafiktest wird nicht automatisch ausgeliefert.
