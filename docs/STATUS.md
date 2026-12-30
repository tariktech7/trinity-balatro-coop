# Continue-Tabs (0.5.12-dev) - 30. Dezember 2026

Die Maus- und Touch-Koordinaten werden jetzt in den lokalen Spielraum der
Speicherliste umgerechnet. Ein Tab-Klick oberhalb der Liste erreicht die
native Eingabe. Ein Tap auf die zweite sichtbare Fortsetzen-Schaltfläche
öffnet genau deren Spielstand. Der neue Test reproduziert den Fehler ohne
Korrektur. Alle 331 lokalen Checks sind grün. Tabs und Fortsetzen sind im Spiel mit simulierten Klicks geprüft.

# Gemeinsame Version 0.5.11-dev - 30. Dezember 2026

## All Hands In Balance (ohne Mitleveln) - 30. Dezember 2026

- Auf Tariks Rückmeldung („zu stark“): `coop_level`-Mail, `level_seq`,
  `level_ack`, `coop_level_events` und `trinity_level_outbox` wurden entfernt.
  Eine Erhöhung (Planet, Black Hole, Space Joker, Orbital-Tag, Mods) hebt nur
  noch das eigene Level des Auslösers; die Summe gilt weiter für alle.
- Host sendet `all_hands_others` (Summe der anderen Sitze). Der Client rechnet
  `all_hands_others + eigenes Level`; `T.metadata()` meldet `trinity_own_levels`
  immer, solange `all_hands` aktiv ist oder angewandt wurde (verhindert jede
  Rückkopplung, auch wenn `trinity_all_hands_applied` nach Fehler/Save kurz
  `false` war). Eigene Level-Änderungen setzen `T.all_hands_dirty` und senden
  sofort `status` (auch in Shop, Pack, Blind-Auswahl). Laufende Wertung bleibt
  eingefroren. Alte `coop_level`-Mails aus 0.5.10-Spielständen werden still
  ignoriert.
- Alle 15 Sprachdateien (`j_trinity_coop_all_hands` und `trinity_coop_level_up`
  als `%s Lv.%d`), `README.md`, `CHANGELOG.md`, `KNOWN_ISSUES.md`,
  `docs/COOP_JOKERS.md`, `CLAUDE.md` und `TEST_REPORT.md` angepasst.
- Absturz behoben: `preview_ui_update` setzte ohne laufenden Run einen leeren
  Wert in die Signatur, wenn das Lobby-Menü vor dem ersten Run zuging.

Beide Entwicklungsstände sind zusammengeführt. Alle Mitspieler brauchen
0.5.11-dev. Beim Vorrechnen erscheint der Betrag jedes Team-Jokers im
Originaltakt. Für die Beschreibung fremder Joker gelten die geprüften Werte
des Besitzers. Beim Verdecken schließt sich der Hinweis. Der frühere Ansatz
mit Kopien der Fähigkeiten und des Spielkontexts entfällt.

Die Seitenleiste nennt die Stimmen, die farbigen Kreise bleiben auf den
Blind-Knöpfen. Menühinweis, Angebote, Geldregler, die vier Team-Joker und
die Fortsetzen-Liste je Gruppe bleiben erhalten. Setup und Updates verwenden
das öffentliche Repository von tariktech7.

Der Kampagnentest speichert wie der Duo-Test in der isolierten Gruppenliste.
Beim Wiedereinstieg wählt er den Lauf des Hosts anhand der Run-ID. Seine
Gegenrechnung wendet den Joker-Multiplikator vor dem festen Chain-Bonus an.

330 lokale Prüfungen mit tools/Test-Native.ps1 bestanden. Im Spiel wurde
dieser gemeinsame Stand noch nicht geprüft. Die nachfolgenden Berichte
beziehen sich auf die jeweiligen Vorgängerversionen.

# Aus dem alten Repo, dort 0.5.9-dev und 0.5.10-dev genannt

## Haende der Mitspieler wie die eigenen 0.5.10-dev - 30. Dezember 2026

- Joker-Hover: `P.facts` liest beim Besitzer die Werte, die sein eigener Joker-Text
  gerade nennt, und schickt Zahlen und Wortschluessel (`@poker_hands:Pair`), nie
  freien Text. `P.clean` prueft beides. `readable`/`owner_text` in `presentation.lua`
  setzen sie in Balatros eigenes Popup ein. Klicken und Ziehen bleiben gesperrt.
  Misprint schickt nichts: Sein Text zeigt die naechste Karte des Decks.
- Wiedergabe: Effekte liefen beim Eintreffen der Pakete, also alle 0,1 s gebuendelt.
  Jetzt laeuft jede fremde Hand `HEAD_START` (0,2 s) spaeter und im Originalabstand;
  kommt etwas zu spaet, waechst der Abstand bis `MAX_WAIT`. Zeitlupe entfernt.
- Das Punktefeld bewegt `update_hand_text` selbst. Neu im Band: Ton und Pulse des
  Feldes (`config`), `land` (Karte erreicht den Tisch) und das Herunterzaehlen.
- Seitenleiste: Rahmen, Kaesten und Schriftgroessen wie in `create_UIBox_HUD`, eine
  Zeile je Spieler, Abstimmungen in einer Liste. Lange Woerter schrumpfen nur in
  ihrer Spalte. In breiten Fenstern rueckt sie in den freien Rand.
- Preisschild des Team-Jokers: `T.coop_price` wurde nie gesetzt, das Schild blieb nach
  dem Kauf haengen. Jetzt gesetzt, mit Test in `tests/native/coop.lua`.
- `duo_suite` zeigt mit eigenem Zeiger auf fremde Joker und vergleicht den Text mit
  dem des Besitzers; `hands_only` endet nach den Haenden. `preview_suite` kennt
  `language` und prueft die Kartengroesse.
- Geprueft: siehe `TEST_REPORT.md`. Offen: Steam, mehrere PCs, Telefone.

## Fehler aus ganzen Koop-Runs 0.5.9-dev - 30. Dezember 2026

- `campaign_qa.lua` (neu): `campaign_suite` spielt mit 2 bis 4 echten Prozessen
  einen ganzen Run. Er rechnet einfache Haende unabhaengig nach und vergleicht
  Teamkonto, Ziel, Geld, Haende, Ante und FPS auf jedem Platz.
- Ausfall waehrend der Wertung: `begin` wird jede Sekunde wiederholt. Der Host lehnte
  das bei fehlendem Mitspieler auch fuer angenommene Haende ab, das Spiel vergass sie
  und das Konto wartete ewig. Angenommene Haende werden jetzt nicht mehr abgelehnt.
- Packs: `end_consumeable` ruft nur Balatro selbst auf, einmal nach der genommenen
  Karte. Die Sperre bei fehlendem Mitspieler liegt jetzt allein auf `skip_booster`.
- Cerulean Bell: `T.select_reserved` waehlt die gesperrten Karten neu aus, ohne die
  Zwangskarte doppelt zu zaehlen (Rechtsklick nach Bereit).
- Hieroglyph/Petroglyph: `Card:apply_to_run` merkt den Kauf in `G.GAME.trinity_ante`,
  `S.team_ante` schickt den anderen je Voucher einmal die Post `ante`. Vorher blieb
  der Kaeufer allein einen Ante zurueck, und `update_blind_plan` glich nicht mehr ab.
- Boss-Tags: Ein Tipp waehrend eines Boss-Neuwurfs bleibt als `blind_intent`
  erhalten. Zieht ein Neuwurf die Stimmen zurueck, verschwindet auch der Hinweis.
- Offener Teamkauf steht in der Seitenleiste, `shop_ready` meldet den Grund.
- Ziele sind ganze Zahlen (`scaling.amount`), Start erst wenn alle bereit sind,
  Seitenleiste zeigt Shop statt Cash out, volle Chain-Grenze verbraucht nichts.
- Geprueft: siehe `TEST_REPORT.md`. Offen: Steam, mehrere PCs, Telefone.

# Fortsetzen je Spielergruppe (0.5.10-dev) - 29. Dezember 2026

- Pro Konto und Spielergruppe bleibt der letzte Koop-Run samt Sicherung erhalten.
  Die Reihenfolge und der Host des nächsten Runs sind für den Schlüssel egal.
  Die alten Dateien bleiben erhalten. Details stehen in [SAVE_FORMAT.md](SAVE_FORMAT.md).
- Fortsetzen zeigt vier Zeilen und scrollt mit Mausrad, Ziehen, Balken und
  Pfeilen (`trinity_save_up`/`_down` in `Trinity/ui.lua`, `K.replace_list` in
  `ui_kit.lua`). Der Host fragt beim Beitritt gezielt nach einem Run. Der Gast
  meldet höchstens zwei Positionen mit Prüfsummen.
- The Trader hat im Bild den Text „i receive:“ und „you receive:“.
- `duo_suite` blendet den echten Mauszeiger aus. Lag er auf einem Joker, zählte
  dessen Wackeln als Effekt und der Vergleich der Sitze schlug fehl.
- Geprüft: 315 lokale Checks; `duo_suite` mit zwei und vier Spielfenstern samt
  Fortsetzen neben einer fremden Gruppe; 30 Gruppen im Spiel bei 1280x720.
- Offen: Telefon, Controller und echte Steam-Clients.

# Stimmen am Blind-Knopf (0.5.9-dev) - 29. Dezember 2026

- `T.vote_badges_update` in `Trinity/preview_ui.lua` setzt je Stimme einen Kreis in
  der Spielerfarbe oben rechts auf den gewaehlten Knopf (Blind oder Skip). Neu gebaut
  wird nur bei geaenderten Stimmen oder neuer Blind-Auswahl; Taps gehen hindurch.
- `duo_suite` prueft den Kreis nach Stimme, Wechsel zu Skip und zurueck.

# All Hands In (feat/all-hands-in) - 29. Dezember 2026

- Vierter Team-Joker `all_hands` (`j_trinity_coop_all_hands`) in `Trinity/coop.lua`,
  `Trinity/coop_runtime.lua`, `Trinity/coop_ui.lua`, `Trinity/session.lua`,
  `Trinity/gameplay.lua`, `Trinity/ui.lua` und `Trinity/coop_qa.lua` ergaenzt.
  Preis `$50` je Spieler, Editionen, Reroll, Abstimmung und Teamplatz identisch
  zu Handschlag, Tauscher und Jokermania.
- Regeln: Jede Pokerhand nutzt waehrend des Besitzes die Summe der eigenen Level
  aller Sitze (native Formel fuer `chips`/`mult`); positive Erhoehungen (Planet,
  Black Hole, Space Joker, Orbital-Tag, Mods ueber `SMODS.upgrade_poker_hands`)
  steigen per einmaliger `coop_level`-Mail auf allen anderen Sitzen mit (ohne
  Rueckkopplung), mit Balatro-Meldung am Team-Joker (`Flush +1`). Senkungen
  (`The Arm`) treffen nur den betroffenen Sitz. Verkauf beendet die Summe sofort
  und behaelt alle mitgelevelten Stufen.
- Trennung & Sicherheit: Eigene Level liegen getrennt in `G.GAME.trinity_own_levels`;
  `save_run()` stellt sie vor dem Serialisieren wieder her (Checkpoints speichern
  nie die Summe). Waehrend laufender Wertung (`T.local_scoring`) bleibt
  `G.GAME.hands` eingefroren. Host prueft Handnamen, Mengen, Grenzen und monotone
  Sequenznummern (`level_seq`); veraltete `coop_own_levels`-Pakete ueberschreiben
  die Host-Summe nicht.
- Atlas-Fix: `T.prepare_coop_atlas` und `Trinity/coop_qa.lua` leiten die Spaltenzahl
  dynamisch aus der Atlas-Groesse ab (4 Spalten: `284x95` / `568x190`). Zudem zwei
  im echten 2-Spieler-Lauf gefundene Fehler behoben: `coop_level`-Mails werden in
  `T.apply_mail()` jetzt *vor* dem inneren `content.lua`-`apply_mail()` verarbeitet
  (sonst wurden sie schon markiert), `T.coop_price` entfernt das `$50`-Preisschild
  nach dem Kauf sauber, und `ensure_own_levels()` laeuft vor `native_upgrade`
  (kein Doppelzaehlen eines Boosts vor Kauf).
- Alle 15 Sprachdateien um `j_trinity_coop_all_hands` (englisch `All Hands In`,
  andere Sprachen uebersetzt, mit aktuellem Flush-Beispielwert) und
  `trinity_coop_level_up` ergaenzt. `docs/COOP_JOKERS.md` und `CHANGELOG.md`
  aktualisiert (inkl. Rechenbeispielen fuer 2 und 4 Spieler).
- Geprueft: 260/260 Unit-Tests (`flush_run.lua` / `Test.ps1`) inkl. Mail-Reihenfolge,
  Pre-Buy-Boost und 4-Spalten-Atlas; `tools/Check-Repository.ps1` (169 Dateien OK).
  Isolierter 2-Spieler-Balatro-Test (`all_hands_qa.sh`, `T=h`, Port `48700`):
  `duo_suite` vorab 981 Checks OK; `all_hands_qa` beide Sitze `ok: true`
  (`atlas 568x190 cols=4 scale=2 white_and_corners_ok=true`, Start `3/7` -> Kauf
  Summe `10` `170x22` bei eigenen `3/7` -> `level_up_hand +1` auf Sitz 1 -> beide
  Summe `12` `200x26` Grundpunkte `5200` bei eigenen `4/8` -> `restore_own` OK ->
  Verkauf `$175`, eigene `4/8` `80x10` / `140x18`, `applied=false`).
  Screenshots `ah-offer.png`, `ah-owned.png`, `ah-propagated.png`, `ah-after-sell.png`
  geprueft.
- Offen: Echter 3-/4-Spieler-Netzwerklauf mit *All Hands In*, separater
  In-Game-Test mit *The Arm* und *Black Hole* sowie `Trinity/assets/*` (von Claude
  parallel bearbeitet).

# Koop-Hinweis bei offenen Einstellungen (Entwicklungsbranch)

- Ein Mitspieler, der den Blind noch nicht betreten hat, hält die gemeinsame
  Wertung zurück, sobald die eigene Hand gesperrt ist. Der native
  `can_play`-Callback und der Trinity-Hook lassen bei gültiger Auswahl den
  Knopf trotz fehlendem `enter` des Mitspielers aktiv.
- Der Wartehinweis nennt in dieser Phase den blockierenden Mitspieler. Bereits
  eingereihte Mitspieler und Mitspieler ohne Resthände halten die Freigabe
  nicht auf, sobald sie den Blind betreten haben.
- `duo_suite` prüft jetzt die freie Auswahl bei geöffneten Einstellungen, den
  Hinweis nach dem Sperren, sein Verschwinden nach dem Schließen und die
  anschließende gemeinsame Wertung. Bei einem Timeout protokolliert der Test
  unter anderem den Knopfzustand und die bestätigten Blind-Eintritte.
- 272 Lua-Checks einschließlich LAN-Loopback bestanden. Die genaue Ursache
  des früheren Fehlers in Schritt 17.1 bleibt offen. Die isolierten
  Mehrfenster-Skripte konnten in der Sandbox keine Testordner anlegen.
# Angebots-Pop-up rechts am Rand (feat/offer-popup) - 29. Dezember 2026

- `Trinity/ui.lua`: Bietet ein Mitspieler Geld, eine ungenutzte Hand oder eine
  Verbrauchskarte an, erscheint beim Empfaenger ohne Overlay-Menue ein kleines
  Pop-up aus `ui_kit`-Bausteinen links neben dem rechten Seitenpanel (mit
  Einblendung von rechts und einmaligem `generic1`-Ton).
- `T.offer_popup_pick` waehlt das aelteste offene Angebot derselben Runde.
  `T.offer_popup_can` spiegelt die Host-Regeln aus `transactions.lua`: bei
  gesperrter Hand oder laufender Wertung sind beide Knoepfe ausgegraut; bei
  vollem Verbrauchskartenplatz (nicht Negative) ist nur Annehmen ausgegraut.
  Doppelklick sendet genau eine `resolve_offer`-Anfrage; danach, bei Abbruch,
  Rundenwechsel, Verbindungsverlust oder offenem Overlay verschwindet das Pop-up.
  Bau erfolgt nur bei Signaturwechsel (0 UI-Objekte pro unveraendertem Bild).
  Der bisherige Weg ueber Team-Aktionen und `transfer_feedback` bleiben erhalten.
- Neue Texte (`trinity_offer_money`, `trinity_offer_hand`, `trinity_offer_card`,
  `trinity_offer_accept`, `trinity_offer_decline`) in allen 15 Sprachdateien.
- Geprueft: 246/246 Unit-Tests (`flush_run.lua` / `Test-Native.ps1`-Runner).
  Echtes isoliertes Spiel (`giftq_p.sh`, `T=p`, Port 47800, 2 Spieler): Platz 1
  sendet `$2` -> Platz 2 nimmt per Pop-up an (`$9 -> $11`); Platz 1 sendet `$1`
  -> Platz 2 lehnt per Pop-up ab (`$11`, `feedback.state = "declined"`).
  Screenshots `offer-popup-open.png` und `offer-popup-second.png` visuell
  geprueft: sauber platziert, keine Ueberdeckung.
- Offen: 3/4-Spieler-Layout, Shop-Ansicht, Handy-Layout und Controller-Fokus im
  laufenden Spiel (in den 2-Spieler-Screenshots noch nicht separat abgefahren).

# Koop-Joker-Anzeige und Besitzer-Hover-Kontext (feat/joker-hover) - 29. Dezember 2026

- `Trinity/synergy.lua`: `S.team_mods` exportiert in `sources` je Joker `key`,
  `chips`, `mult` und `xmult` (Summen/Produkte und Reihenfolge unveraendert).
  `S.clean_mods` prueft und begrenzt `grant.mods` (`sources`, `chain`) auf der
  Empfangsseite und verwirft fehlerhafte Eintraege. `S.team_enter` und
  `S.team_clear` setzen `joker` auf Ressourcen-/Clear-Mails; Wachstum
  (`snowball`, `golden_thread` beim Boss) schickt eine einmalige `growth`-Mail
  nur an den Besitzer.
- `Trinity/session.lua`: `grant` wird vor dem Setzen von `T.granted` mit
  `T.sy.clean_mods` bereinigt.
- `Trinity/content.lua`: `T.mod.calculate` loest jeden Koop-Joker als eigenen
  nativen Schritt aus (Chips/Mult in `main_scoring`, X-Mult vor Chains in
  `final_scoring_step`): eigener Joker wackelt mit nativem Betrag und Sound an
  seiner Karte; fremde Joker zeigen Name + Betrag an der gespielten Hand.
  Restbetraege (z. B. `late_mods`/Alt-Buffs) bleiben als Fallback exakt erhalten.
  `T.apply_mail` zeigt Wachstum am Besitzer-Joker (`Upgraded!`/`Verbessert!`)
  sowie Geld/Reroll/Hand/Abwurf einmalig am Besitzer-Joker bzw. als Banner mit
  Joker-Name bei Mitspielern.
- `Trinity/sequence.lua` & `Trinity/presentation.lua`: Sichere Sound-Namen und
  Lautstaerke auf `extra` freigegeben; `visible_status` uebersetzt
  `trinity_joker:...` in die eigene Sprache. Neue Keys (`trinity_fx_mult`,
  `trinity_fx_upgrade`, `trinity_fx_reroll`, `trinity_fx_hand`,
  `trinity_fx_discard`) in allen 15 Sprachdateien.
- Teil 2 (historisch, durch P.facts in 0.5.11-dev ersetzt): `Trinity/preview.lua` erfasst `frame.jctx` nur fuer
  vorhandene aufgedeckte Kontext-Joker (`Fortune Teller`, `Blue Joker`,
  `Abstract Joker`, `Erosion`, `Mail-In Rebate`, `Bull`, `Ancient Joker`,
  `Castle`, `The Idol`, `Satellite`, `Bootstraps`, Wahrscheinlichkeits-Joker) —
  ohne Handkarten zu verraten, streng validiert in `P.clean`.
  `Trinity/presentation.lua` legt `jctx` in `Card:generate_UIBox_ability_table`
  nur temporaer ueber Proxy-Tabellen an und stellt `G.GAME`, `G.jokers`,
  `G.deck`, `G.playing_cards` und `SMODS.get_probability_vars` per `pcall` auch
  im Fehlerfall garantiert wieder her.
- Geprueft: 243/243 Unit-Tests (`flush_run.lua` / `Test-Native.ps1`-Runner).
  Teil 1 zusaetzlich im echten isolierten Spiel (`duoq.sh`, `T=h`): 2 Spieler
  (Port 47600, 507/409 Checks) und 4 Spieler (Port 47700, 567/518/528/536
  Checks) — Effektvergleich ueber alle Spieler inkl. `The Maestro +5 Mult`,
  `Team Radio +35`, `The Inner Circle X2 Mult` exakt identisch; Abbruch danach
  in vorbestehendem `duo_qa.lua` Schritt 17.1 (`bl_trinity_taxman`).
  Teil 2 (`jctx`) per Unit-Tests geprueft, noch nicht in einem separaten
  In-Game-Hover-Lauf.

# Joker-Hover bei Mitspielern (Worktree feat/joker-hover) - 29. Dezember 2026

Dieser frühere Ansatz wurde in 0.5.11-dev durch P.facts und owner_text ersetzt.

- `Trinity/preview.lua`: `P.capture` und `P.clean` senden bzw. pruefen pro
  aufgedecktem Joker ein eng begrenztes `ability`-Snapshot (nur Zahlen, kurze
  Texte bis 64 Zeichen ohne Steuerzeichen, Booleans; Tiefe <= 2, max. 24 Keys je
  Tabelle und 32 Eintraege gesamt; reservierte und `perma_*`-Felder ausgelassen).
  Verdeckte Joker ohne `key` senden und behalten kein `ability`.
- `Trinity/presentation.lua`: Nur aufgedeckte Joker der Zuschauerbuehne erhalten
  `hover`/`collide` (`no_ui=false`, `bypass_lock=true`); `click`, `drag`, `focus`
  bleiben aus (auch nach `CardArea:set_ranks`, das sonst `drag`/`collide` wieder
  aktiviert). `Card:update` laeuft fuer `trinity_display_only` nicht in die
  Spiellogik, damit Besitzer-Werte nicht ueberschrieben werden. `decorate` nutzt
  `set_edition(..., true, true)` fuer native Editions-Tooltips. Offene Popups
  aktualisieren bei Wertänderung live und werden beim Entfernen/Beenden sauber
  abgeraeumt (inkl. `G.CONTROLLER.hovering`/`cursor_hover`).
- `Trinity/content.lua`: `team_state` liest fuer `j_trinity_snowball` und
  `j_trinity_golden_thread` `card.trinity_owner` und `card.native_id`.
- Offen/Grenzen: Joker, deren Beschreibung direkt `G.GAME`, `G.jokers`, `G.deck`,
  `G.playing_cards` oder `G.GAME.probabilities` des Betrachters liest
  (u. a. Fortune Teller, Blue Joker, Abstract Joker, Erosion, Mail-In Rebate,
  Bull, Ancient Joker, Castle, The Idol, Satellite, Bootstraps, Luchador,
  Blueprint/Brainstorm-Badge, Wahrscheinlichkeits-Joker), sowie ein Test mit zwei
  echten verbundenen Clients (`duoq.sh` / Steam).
- Geprueft: 238/238 Unit-Tests (`tools/Test-Native.ps1`), isolierter
  Einzelspieler-Fixture-Lauf im echten Balatro (`hover-qa.json`: 23/23 Checks ok,
  inkl. Screenshots fuer Green Joker, Throwback, Snowball und Debuff+Foil,
  0 Objekt-Leaks in `G.I.CARD`/`G.I.POPUP`/`G.I.MOVEABLE`, `sort_id` und
  `GAMESPEED` unveraendert).

# Ohne GitHub-Konto 0.5.8-dev - 29. Dezember 2026

- Setup (Windows 2.3.0, macOS 1.1.0) und `updater.lua` kennen keinen GitHub-Login
  mehr. GitHub CLI, Geraetecode und `--login-update` sind entfernt.
- Downloads laufen anonym ueber HTTPS, Pruefsummen und Sicherungen wie bisher.
- Neues oeffentliches Repository `tariktech7/trinity-balatro-coop` mit dem Verlauf
  von `main`. Alte PRs, Branches und Releases bleiben im privaten Archiv.
- Setup und In-Game-Update aelterer Versionen suchen noch im Archiv. Ein neues
  Setup einmal herunterladen und installieren stellt sie um.

# Chain-Mult 0.5.7-dev - 24. Dezember 2026

- `synergy.lua`: Chains haben `xmult`/`mult` statt `pct`/`fixed`. `S.consume_native`
  legt sie als `mods.chain` auf die naechste Hand eines anderen Spielers, zusammen
  hoechstens `S.chain_cap` (X2). Abgebrochene Haende geben sie zurueck.
- `A.late_mods`: Eine Chain, die in derselben Gruppe fertig wird, erreicht noch die
  Hand, die auf ihren Auftritt wartet.
- `content.lua` wertet sie in `final_scoring_step` und zeigt alle Team-Boni auf der
  gespielten Hand. `trinity_chain:<Name>:<Wert>` wird je Sprache uebersetzt.
- Alte Checkpoints: Ein noch offener Prozentbonus verfaellt einmalig.
- Geprueft: siehe `TEST_REPORT.md`. Offen: Balance, Steam, mehrere PCs, Telefone.

# Wertung der Mitspieler und Skip-Packs 0.5.6-dev - 24. Dezember 2026

- Ursache Wertung: `card_eval_status_text` wurde beim Einreihen aufgezeichnet,
  das Wackeln beim Abspielen, und das Abspielen des Textes wackelte selbst noch
  einmal. `presentation.lua` zeichnet den Text jetzt auf, wenn er erscheint, ohne
  sein eigenes Wackeln, und zeigt ihn beim Mitspieler sofort (`show_status`).
- `P.begin_frame` sortiert nach Lage statt Klickreihenfolge, `Q.merge_frame`
  uebernimmt die Reihenfolge des Besitzers. Geaenderte Karten warten auf ihre
  Zeit auf dem Band (`stream.due`).
- Boni von Handkarten gehen ohne Karten-Id und Platz ueber die Leitung, damit
  keine verdeckte Karte erkennbar wird.
- Ursache Packs: `ready` aus dem Shop bleibt bis zum naechsten Blind gesetzt und
  sperrte `use_card`. `shop_closed` in `gameplay.lua` gilt nur noch im Shop.
- `duo_suite` vergleicht jeden Text und jedes Wackeln zwischen Besitzer und
  Zuschauern und oeffnet nach dem Shop ein Pack aus einem Tag.
- Geprueft: siehe `TEST_REPORT.md`. Offen: Steam, mehrere PCs, Telefone.

# Native Menues und Deckauswahl 0.5.5-dev - 24. Dezember 2026

- `ui_kit.lua` (neu): `T.kit` mit Knopf, PLAY-Knopf, schwarzem Feld, weisser
  Textbox, Reitern, Deckstapel und Einsatzfeld. Neue Menues nur daraus bauen.
- `run_setup.lua` (neu): zeigt fuer die Lobby Steamoddeds Auswahl
  (`run_select_galdur`) oder die klassische (`run_setup_option`). Deck-Pool,
  Seiten, `last_choices` und `MEMORY` werden danach zurueckgesetzt. Abgefangen
  sind `RunSelect.Functions.start_run` und `start_setup_run`. Nur Originaldecks
  und die acht originalen Einsaetze stehen zur Wahl.
- `T.menu`: Seiten `host`, `join`, `recovery` sind Reiter; `root` und `more`
  entfallen. Mit Spielstand oeffnet Koop auf "Fortsetzen".
- Fortschritt: `P.transfer` legte neue Eintraege ohne `wins_by_key` an, den
  Index von Steamodded. `convert_save_data` ergaenzt ihn. `p.unlocks` merkt sich
  Freischaltungen aus gewerteten Runs, weil Balatro sie bei Seeds verwirft.
- `copy_table` auf `G.P_CENTERS.b_plasma` endet nie (Selbstbezug in Steamodded).
- Geprueft: siehe `TEST_REPORT.md`. Offen: Steam, mehrere PCs, Telefone, Controller.

# Run gemeinsam fortsetzen 0.5.4-dev - 24. Dezember 2026

- Ursachen: `T.restore_checkpoint` erzeugte keinen Lobby-Code, `T.publish`
  schloss die Lobby, sobald `run_id` gesetzt war, und der Host verlangte vom
  Gast einen exakt gleichen Checkpoint. `storage.lua` lehnte jeden Checkpoint
  einer anderen Mod-Version ab.
- `recovery.lua` (neu, ohne Spielobjekte): Position eines Spielstands, Auswahl
  der passenden Kopie und Nachholen der Blind-Entscheidung.
- Der Gast schickt beim Beitritt eine kurze Liste seiner Kopien
  (`P.copies`), der Host waehlt (`R.pick`) und sein Konto gilt. Beitritt geht per
  Code, Einladung, Freundesanfrage und Wiederherstellen, auch in einen laufenden
  Run (`T.release_seat`). Offene Spiele laden neu, wenn der Host neu startet.
- Checkpoints haengen nur noch an `P.format`, nicht an der Version. Neue Felder
  im Konto muessen fehlen duerfen.
- Balatro setzt seine Uhr im Hauptmenue zurueck. Zeitmarken (`last_beat`,
  Paketgrenze usw.) lagen dann in der Zukunft und die Sitzung schwieg minutenlang.
  `follow_clock` in `session.lua` setzt sie zurueck. Neue Zeitmarken dort eintragen.
- LAN: Der Host raeumt geschlossene Verbindungen sofort weg, der Gast sucht den
  Host mit dem gespeicherten Code erneut.
- Geprueft: siehe `TEST_REPORT.md`. Offen: Steam, mehrere PCs, Telefone.

# FPS-Leck behoben 0.5.3-dev - 24. Dezember 2026

- `preview_ui.lua`: `T.preview_ui_update` baute alle 0,1 s je Spieler einen
  Sitzpunkt (`vote_dot`), auch wenn das Feld danach unveraendert blieb. Die
  Punkte blieben in `G.I.MOVEABLE` und bremsten jedes Bild. Jetzt beschreibt die
  Funktion sie nur (`config.dot`) und erzeugt sie erst nach der Signaturpruefung.
- Regel: Vor dieser Pruefung nie Moveable, Sprite, DynaText oder UIBox erzeugen.
- `duo_suite` Schritt 18 zaehlt alle Objekte in `G.I` und schlaegt bei Lecks an.
- Geprueft: siehe `TEST_REPORT.md`. Offen: Steam, mehrere PCs, Telefone.

# Native Team-Wertung 0.5.2-dev - 23. Dezember 2026

- `tally.lua` (neu): Koop-Hand, Bonus und Team-Gesamt laufen in Balatros eigenem
  Punktefeld. `T.shown_total` haelt den Rundenstand zurueck, bis das Gesamt
  hineinlaeuft. `Q.tally` in `sequence.lua` liefert Host und Anzeige dieselbe
  Dauer; gerechnet wird weiter nur im Konto des Hosts.
- Blind-Auswahl: Der Host loeschte die gemeinsame Entscheidung, sobald er selbst
  im Blind war. Ein Mitspieler mit kurzem Haenger blieb dauerhaft in der Auswahl.
  `F.next_choice` in `flow.lua` behaelt sie, bis der Sitz gefolgt ist.
- Seitenleiste: eine Zeile je Spieler mit Sitzfarbe, gruen bei Bereit, bei zwei
  Spielern dazu Haende und Geld des Mitspielers.
- Entfernt: alte "Hand Show" in `preview_ui.lua`, `V.clean_show`, 19 ungenutzte
  Texte je Sprache.
- Geprueft: siehe `TEST_REPORT.md`. Offen: Steam, mehrere PCs, Telefone.

# Gemeinsamer neuer Run 0.5.1-dev - 23. Dezember 2026

- `new_run.lua` (neu): "New Run" im Koop fragt alle Spieler. Stimmen alle zu,
  startet der Host in derselben Lobby neu (`T.restart_run`, `T.next_run` in
  `session.lua`). Eine Ablehnung laesst den Run weiterlaufen. Vorher rief
  `Game:delete_run` `T.leave()` auf und loeste die Lobby auf.
- `T.end_run` raeumt nur den Run auf, `T.leave` zusaetzlich die Lobby.
- Teamkauf: wartet auf Menue oder Animation eines Mitspielers und schliesst dann
  ab (`settle_decision` in `coop.lua`), statt nach "Angenommen" zu haengen.
- Team-Bonus: Titel und Summe ueberlagern sich nicht mehr.
- Geprueft: 257 Checks; `duo_suite` mit 2, 3 und 4 verbundenen Prozessen samt
  Ablehnung, Zustimmung und neuem Run vom Niederlage-Bildschirm.
- Offen: Steam, mehrere PCs, Telefone; neuer Run nach einem echten Sieg.

# Kartenbewegung und Spielerzahl - 23. Dezember 2026

- Zuschaueransicht: Karten werden nicht mehr bei jeder Aenderung neu gebaut,
  sondern anhand ihrer ID abgeglichen. Die eigene Hand gleitet hinaus, die des
  Mitspielers herein, gespielte Karten fliegen einzeln auf den Tisch und drehen
  sich dort um. Beim Wechsel gehen sie zur Ablage. Die Kartenruecken zeigen
  jetzt das Deck des Mitspielers statt immer Rot; sein Name steht in der freien
  Verbrauchskarten-Reihe statt unter den Jokern.
- `motion.lua` (neu): getauschte Handkarten, verschenkte Verbrauchskarten und
  geliehene Joker fliegen vom und zum Feld des Mitspielers. Nur eine
  Anzeigekopie bewegt sich; Deck, Bereiche und Konto aendern sich sofort.
- Team-Joker: gekaufte Karte bleibt liegen, Verkauf und Reroll loesen auf,
  neue Angebote materialisieren. Preis und Koop-Schild sind lesbar, das Menue
  nutzt Balatros Beschreibungsfeld.
- Seitenleiste: Karten wandern von der Hand auf den Tisch, ein Neuaufbau der
  Leiste erhaelt sie, neue Stimmen huepfen kurz.
- Spielerzahl: ein laufender Run zeigt `2/2` oder `3/3` statt `/4`; bei 3 und 4
  Spielern stehen hoechstens zwei Stimmen in einer Zeile.
- Blind-Wahl: Ist ein Gast vor dem Host im naechsten Blind, wartet sein Tipp auf
  den neuen Plan. Vorher lehnte der Host ihn ab und der Tipp war verloren.
- Punkte-Einblendungen stehen beim Zuschauen ueber den gespielten Karten.
- Test nach dem Zusammenfuehren mit der Feedback-Runde: 255 Checks; `duo_suite`
  mit 2, 3 und 4 verbundenen Prozessen, `visual_suite`, `coop_suite`,
  `preview_suite`. Nicht geprueft: Steam, mehrere PCs, Telefone, Controller.

# Feedback-Runde 0.5.0-dev - 23. Dezember 2026

- Zurueckziehen/Bereit und Blind-Umwahl: abgefangene One-Press-Buttons werden
  wieder scharf gestellt (`T.rearm_button`); Play wird zu Zurueckziehen.
- 20 neue Team-Joker (`S.jokers`, `S.team_mods` in `synergy.lua`) ersetzen die
  24 alten. Der Host rechnet, jeder Sitz bekommt dieselben Boni; 2, 3, 4 Spieler.
- Der gemeinsame Ultra-Rare-Joker liegt am Deck statt in der Jokerreihe
  (`place_slot` in `coop_runtime.lua`).
- Koop-Siege landen einmalig im normalen Profil (`P.transfer`,
  `T.transfer_coop_progress`).
- Tempo: keine Zeitlupe ab drei Spielern, kuerzere Nachlaufzeit. Gemessen mit
  vier Prozessen bei 4x: eine Gruppenhand 24,8 s vorher, 20,0 s nachher.
- Geprueft: lokale Suite, native Wertung aller 20 Joker, Layout mit 2-4 Sitzen,
  `duo_suite` mit 2, 3 und 4 echten Prozessen ueber LAN-Loopback.
- Offen: Runs ueber Steam mit mehreren PCs, iOS, Balance der neuen Joker.

# Absturz beim Run-Loeschen - 5. Dezember 2026

- `coop_runtime.lua:140: attempt to get length of field 'cards' (a nil value)`:
  `Game:delete_run` raeumt alle CardAreas ab, waehrend der native Poker-Evaluator
  noch Joker-Bereiche abfragt. Trinitys `SMODS.get_card_areas` bot den
  abgehaengten Team-Joker-Slot weiter an, dessen `cards` schon nil war.
- Der Override prueft jetzt `cards`, Anzahl und `REMOVED` vor `live()`;
  `Game:delete_run` entfernt Team-Slot, geliehene Joker und Worker-Karten vor
  dem nativen Loeschen. Alle direkten `T.coop_slot.cards[...]`-Zugriffe sind
  nil-sicher.
- Test: `coop_runtime`-Fixture mit geleertem/entferntem Slot, lebendem Slot,
  eigener Auswertung und ohne Koop-Ansicht; Loesch-Wrapper-Reihenfolge;
  245 Checks. Nicht auf Geraet geprueft.

# GAMESPEED-Absturz - 5. Dezember 2026

- Absturz `game.lua:2734: attempt to perform arithmetic on field 'GAMESPEED'
  (a nil value)` auf iOS: Die Presentation schrieb `GAMESPEED * 0,75` in die
  Balatro-Einstellung, um die Hand zu verlangsamen. Der Geschwindigkeitsregler
  kennt aber nur 0,5/1/2/4 und rechnet mit `GAMESPEED + 1`; bei 0,75 wurde ein
  Tipp zu `options[2,75] = nil` und damit `G.SETTINGS.GAMESPEED = nil`, worauf
  der naechste Frame in `Game:update` abstuerzte.
- `presentation.lua` schreibt die Einstellung nicht mehr. Der Beobachter spielt
  die Aufzeichnung mit eigener 0,75-Wiedergaberate ab; wer rechnet, spielt in
  seiner echten Geschwindigkeit.
- `T.repair_gamespeed()` am Anfang des `Game:update`-Wrappers setzt einen
  fehlenden Wert immer und die alten Bruchwerte (0,375/0,75/1,5/3) im ersten
  Frame auf 1 zurueck; spaetere Mod-Geschwindigkeiten bleiben stehen.
- Test: Presentation aendert `G.SETTINGS.GAMESPEED` nicht mehr, Reparatur
  deckt nil und die Altwerte ab, der echte `Game:update`-Wrapper repariert vor
  dem Spiel-Update und die Beobachter bestaetigen erst nach der gedehnten
  0,75-Aufnahme (schlechte Raten werden auf 1 begrenzt); 241 Checks. Beide
  Telefone muessen 0.4.27-dev installieren (aeltere Builds stuerzen beim
  Loeschen eines Runs weiterhin ab).
- Die QA-Galerien (`coop_qa.lua`, `shop_supply_qa.lua`) lesen den Team-Slot
  jetzt nur noch ueber `coop_slot_area()`/`coop_slot_card()`; ein Repo-Guard
  verbietet direkte `coop_slot.cards`-Zugriffe ausserhalb von
  `coop_runtime.lua`.
- iOS-Updates installieren ueber die bestehende App: gleiche Bundle-ID,
  Version `1.4.27` (Build `1004027`) aus `0.4.27-dev`, Saves und Mods bleiben.
  Ein privater AltStore-Kanal liefert dieselbe IPA nur unter einem zufaelligen
  Pfad; URL geheim halten. Nicht auf Geraet geprueft.

# Blanke Blind-Karten und Blind-Auswahl - 5. Dezember 2026

- `update_blind_plan` baut die drei nativen Blind-Karten nicht mehr neu. Die
  Ersatz-Boxen rendern leer und nehmen keine Taps an (Bildschirm blieb bei
  "0/2"); jetzt werden nur `blind_choices` und `blind_tags` aus dem Plan
  uebernommen, die nativen Karten bleiben die Schaltflaechen.
- Auf dem Blind-Screen werden die Hand-Presentation und die Vorschau-Karten des
  Mitspielers ausgeblendet; sie lagen ueber den Blind-Karten. Die Presentation
  bestaetigt dabei weiter (`presentation_ack`), sonst wartet die Lobby ewig.
- Test: `T.update_blind_plan` mit einem `UIBox`, das bei Aufruf wirft, ein
  Leave-Test (Boss-Reroll und Blind-Intent werden geleert) und der
  Namenszeilen-Test; 237 Checks.

# Gemeinsame Blind-Entscheidung - 5. Dezember 2026

Der Run, das Joinen und das Hauptmenue liefen auf den Telefonen, aber der
Blind-Bildschirm wirkte tot: Ein Tipp registriert nur eine Stimme, und ein Tipp,
der vor dem Host-Plan ankam (der bisher nur im Sekunden-Heartbeat entstand),
wurde ohne Meldung verworfen. Oben rechts stand ausserdem nicht, was der andere
gewaehlt hat.

- Der Host veroeffentlicht den Plan jetzt in dem Frame, in dem der
  Blind-Bildschirm aufgeht (`T.publish_plan_now`). Ein Tipp ohne Plan wird
  gemerkt und jede Sekunde wiederholt, bis er angekommen ist; nach vier Sekunden
  kommt eine Meldung statt Stille. Abgelehnte Stimmen nennen ihren Grund
  ("Blind selection changed", "A player is recovering").
- Die Blind-Zeilen der Team-Sidebar (rechte Seite) tragen jetzt eine
  "Blind"-Ueberschrift, nennen pro Sitz den gewaehlten Blind ("Anna: Klein",
  "Ben: -"), markieren Uneinigkeit und sagen, worauf sie warten, solange der
  Host-Plan fehlt. Kein zweites Overlay, damit die Verbraucher-Slots frei
  bleiben; die Sidebar ist die im Preview-Fixture gepruefte Anzeige.
- Ein neu gebauter Plan (Boss-Reroll) uebernimmt den gemerkten Tipp; die
  Wiederholung stoppt, sobald der eigene Ballot sichtbar ist, spaetestens nach
  drei Versuchen mit einer Meldung. Ein neuer Test laedt `gameplay.lua` und
  faehrt Tipp, Wiederholung, Stopp und Abbruch durch.

Suite: 237 Checks. Nicht ausgefuehrt: iPhone/iPad, echtes WLAN und das neue
Panel im Spiel; es ist nur ueber die UI-Fixtures und die reinen Module geprueft.

# Lokale Matches ohne Code - 5. Dezember 2026

Der Join-Bildschirm listet jetzt die offenen Lobbys im selben WLAN (bis zu drei)
und tritt mit einem Tipp bei. Der Host beantwortet dafuer eine neue, codelose Discovery-Anfrage
(`trinity-lan-discover`) auf demselben UDP-Socket, den er schon fuer Codes nutzt;
die Antwort ist dieselbe Advert-Nachricht mit Code, Token, Fingerabdruck und
Spielername. Solange die Seite offen ist, laeuft die Suche live: ein Socket, alle
0,6 s ein Broadcast und alle 1,2 s ein Unicast-Sweep des eigenen /24 (der einzige
Weg zwischen zwei gesideloadeten Telefonen). Ein Eintrag verschwindet nach vier
Sekunden ohne Antwort, damit ein beendeter Host nicht als tote Lobby stehen
bleibt. Ein Tipp verbindet direkt aus dem Advert - Adresse, Token und
Fingerabdruck sind bereits bekannt, ein zweiter UDP-Suchlauf mit eigenem
Zeitfenster entfaellt; ist der Eintrag veraltet, laeuft die normale Suche.

Ausserdem:

- LAN ist auf iOS und Android jetzt Standard, auch ohne `lan.json` (Name und
  Ports haben Defaults). Vorher blieb ein manuell installiertes Telefon auf dem
  Steam-Transport haengen, den es dort nicht gibt. Desktop bleibt opt-in.
- Ein komplett abgelehnter Sweep (`lan:sweep:blocked:errno`) zeigt den iOS-Hinweis
  auf die Berechtigung "Lokales Netzwerk" statt "keine Lobby".
- Eine Lobby einer anderen Version wird gezaehlt und benannt ("installiere auf
  beiden Geraeten dieselbe Version"), statt still zu fehlen.
- Der Testrunner druckt jetzt `FAIL <Name>` vor dem Abbruch.

Suite: 237 Checks. Nicht ausgefuehrt: iPhone/iPad, echtes WLAN, die
iOS-Berechtigungsabfrage. Der Browser, der Cache-Beitritt und die codelose
Anfrage laufen ueber echte Loopback-Sockets.

Beim Audit gefunden und behoben: `directory_close` liess den Transport in der
Host-Rolle, sodass ein Geraet nach einer eigenen Lobby nie wieder beitreten
konnte (der Join lief ueber den Host-Zweig und endete nach 35 s im Timeout). Der
Teardown setzt die Rolle jetzt zurueck; ein Loopback-Test hostet, verlaesst und
tritt einer zweiten Lobby bei. Eine zwischengespeicherte, inzwischen tote Lobby
faellt ausserdem auf die normale Codesuche zurueck, statt die `lan.json`-Meldung
zu zeigen, und der LAN-Block erscheint nur noch auf dem LAN-Transport, nicht auf
einer Steam-Seite.

# "LAN discovery unavailable" beim Beitreten und Ziffern im Lobby-Code - 5. Dezember 2026

Zwei getrennte Ursachen, beide im Code belegt:

1. `Transport:start_udp` gab auf iOS immer `nil` zurueck (`if is_ios then return nil end`).
   Der Gast oeffnete damit gar keinen Discovery-Socket und ein iPhone-Host
   antwortete auf nichts; die Meldung **LAN discovery unavailable** war also
   garantiert, bevor irgendetwas versucht wurde. 0.4.21 oeffnet den UDP-Socket
   auch auf iOS und laesst nur weg, was Apples Multicast-Entitlement braucht
   (`SO_BROADCAST` und jedes Senden an eine Broadcast-Adresse). Ein iPhone-Host
   antwortet jetzt auf Unicast-Anfragen.
2. Der Gast haengt nicht mehr am Broadcast: er schickt den Code zusaetzlich an
   jede Host-Adresse seines eigenen /24 (hoechstens 254, drei Runden pro Suche,
   ohne Netz- und Broadcast-Adresse, nie in einen oeffentlichen Bereich).
   `getifaddrs` liefert Adresse und Netzmaske; fehlt die Deklaration, liefert ein
   verbundener UDP-Socket die vom Kernel gewaehlte Quelladresse ueber
   `getsockname`. Ein breiteres Netz wird auf das /24 des Geraets begrenzt.
   ICMP "port unreachable" von einer toten Sweep-Adresse wird im Leseloop
   ignoriert; ohne Socket nennt die Meldung die errno.
3. Ziffern im Lobby-Code: Das Eingabefeld wurde mit `extended_corpus` und
   `all_caps` gebaut. Balatros `text_input_key` bildet dann `1234567890` auf
   `!@#$%^&*()` ab, und `#@%^*` fehlen in seinem Corpus - diese Tasten taten
   also nichts. Das Feld nutzt jetzt den Basis-Corpus: `1-9` tippen normal, `0`
   kommt als `O` an und `lobby_code.normalize` macht daraus wieder `0`.

Die Adresse wird vor jeder Suche verworfen (eine vom Aufrufer gesetzte bleibt),
weil Wi-Fi waehrend des Spiels an- und abgeschaltet werden kann; zellulare
Schnittstellen (`pdp_ip*`, `rmnet*`, `utun*`) werden nie gesweept. Das
Eingabefeld zeigt nach dem Beitrittsversuch den normalisierten Code, also `0`
statt des getippten `O`. Auf iOS dauert die Suche acht statt drei Sekunden und
wird einmal um ein weiteres Fenster verlaengert, wenn nichts antwortet, damit die
lokale Netzwerkabfrage beantwortet werden kann; die Trace-Datei nennt
den Grund einer fehlenden Adresse (`lan:sweep:no-ifaddrs|no-private-ip|no-route`)
und die Zahl der Ziele (`lan:sweep:targets:N`), aber nie die Adresse selbst.

Suite: 217 Checks (neu: Sweep-Liste, Loopback-Discovery nur per Sweep,
Sweep-Fehler als "no LAN lobby", Wiederholung der Telefon-Suche nach dem ersten
Zeitfenster, Adresse wird pro Suche neu ermittelt, Quell-Guard gegen den alten
iOS-Fruehausstieg, Menue-Guard gegen `extended_corpus` inklusive `OK3M9P` ->
`0K3M9P`). Nicht ausgefuehrt: iPhone/iPad, echtes WLAN,
`getifaddrs`/`getsockname` auf iOS. Beide Geraete brauchen 0.4.21.

# "LAN socket setup failed" auf iOS - 5. Dezember 2026

0.4.18/0.4.19 haben den Freeze zwar aus dem Klick herausgenommen, aber auf dem
Geraet kam statt der Lobby die Meldung **LAN socket setup failed**. Ursache ist
die FFI-Deklaration, nicht die Lobby: `ioctl(FIONBIO)` war mit drei festen
Parametern deklariert. Eine variadische C-Funktion liest ihre unbenannten
Argumente auf arm64-Darwin (iOS) vom Stack; der Zeiger auf das Flag landete in
einem Register, das der Kernel nicht liest. FIONBIO schlug also still fehl, der
Socket blieb blockierend, und der Fail-Closed-Pfad hat den Socket geschlossen.

0.4.20 deklariert `ioctl` und `fcntl` variadisch und uebergibt die Flags als
cdata. Schlaegt beides fehl, bleiben Listener und angenommene Peers nutzbar:
Lesen wartet auf den Poll-Guard (ein nicht beantwortbarer Poll meldet auf so
einem Socket "nicht bereit"), `send` setzt `MSG_DONTWAIT`, und `accept` laeuft nie
auf einem leeren Listener. Nur `connect` wird auf einem solchen Socket
abgelehnt; unter Windows wartet `send` auf `WSAPoll`-Schreibbereitschaft, weil
es dort kein `MSG_DONTWAIT` gibt. Gaste, die sich verbinden und nie melden,
sind auf 16 begrenzt (der aelteste wird geschlossen), ein Socket ohne
Begruessung wird beim Disconnect sofort freigegeben, und die Lobby schliesst
alle beim Verlassen - sonst leaken wiederholte Beitritte fds bis `socket()` mit
EMFILE scheitert. Die Meldung nennt die errno des gescheiterten `socket()`; die
Trace-Datei schreibt den ersten erfolgreichen Weg
(`lan:nonblock:ioctl|fcntl|ioctlsocket`), `lan:nonblock:off`,
`lan:connect:blocking` und `lan:pending:evicted`. Ein Test verbindet zwanzig
Gaste nacheinander: die Liste bleibt bei 16 stehen, statt fds zu leaken.
Suite: 210 Checks.

# Freeze-Diagnose und Poll-Guard - 5. Dezember 2026

Der Freeze auf dem Geraet ist hier weiterhin nicht reproduzierbar. Deshalb zwei
Massnahmen: (1) Vor jedem `accept`, `recv` und `recvfrom` fragt der Transport mit
`poll`/`WSAPoll` (Timeout 0), ob ueberhaupt Daten warten - damit kann ein Frame
auch dann nicht haengen, wenn eine Plattform das Non-Blocking-Flag ignoriert.
Winsock braucht `POLLRDNORM` (0x0100); ein rohes 1 ist dort `POLLERR` und laesst
`WSAPoll` scheitern. (2) Create Lobby, Kurzcode und LAN-Listener schreiben
`Trinity/lan-trace.txt` mit Version, OS und dem letzten abgeschlossenen Schritt;
die Koop-Menuezeile zeigt die laufende Version. Bleibt es haengen, nennt die
Datei den Schritt. Trace-Schreibfehler werden geschluckt und schalten die
Diagnose ab. Suite damals: 207 Checks.

# Create-Lobby-Freeze - 5. Dezember 2026

Der Freeze bei **Host → Create lobby** ist gefunden: Der LAN-Transport hat seine
Sockets mit einem variadischen C-Aufruf auf non-blocking gestellt. LuaJIT
uebergibt eine Lua-Zahl in einem Vararg-Slot als `double`, also kam beim
Flags-Argument Müll an, `O_NONBLOCK` blieb aus und das erste `accept()` im
naechsten Frame blockierte fuer immer - das Spiel stand. Windows war nicht
betroffen, weil es `ioctlsocket` benutzt. Jetzt setzt jeder Socket
`ioctl(FIONBIO)` mit einem `int[1]`-Zeiger; schlaegt das fehl, wird der Socket
geschlossen und die Lobby meldet "LAN socket setup failed", statt mit einem
blockierenden Socket weiterzulaufen. Derselbe Fehler steckte im Join: Der
Direkt-Verbindung per Host-IP blockierte in `connect()`, wenn die Adresse
falsch oder aus war. Sie startet jetzt non-blocking, wiederholt den Handshake
pro Frame und meldet nach etwa sechs Sekunden den bekannten Fehler; der
Discovery-Join nutzt denselben Pfad. Vier neue Checks (Loopback-Listener,
Quelltext-Waechter, Plattform-Konstanten, unerreichbare Adresse) und zwei
weitere (abgebrochene Suche, Connect-Retry) bringen die Suite auf 202. Ein
weiterer Check deckt den Sendepuffer ab: Ein 200-KB-Frame, der nicht in einem
Rutsch rausgeht, wird gepuffert und im naechsten Frame nachgeschoben, statt den
Gast zu trennen (203 Checks). Ein echtes iPhone/iPad, macOS und ein
WLAN-Roundtrip bleiben ungetestet.

# Host-Create-Absturz - 5. Dezember 2026

Der Absturz bei **Host → Create lobby** ist auf dem Geraet nicht reproduziert
worden, weil hier kein iPhone/iPad und kein Crash-Log vorliegen. Die bekannten
Fehlerpfade sind jetzt defensiv: Der Fingerprint liest keine 52 Mod-Dateien
mehr, sondern nutzt auf allen Plattformen die installierten Versionen und die
Mod-Liste; `T.create` laeuft in `xpcall`, der Create-Button ebenfalls, und die
Kurzcode-/Socket-Erstellung in `pcall`; auch der spaetere Code-Callback und der
Frame-Loop (LAN-Pump, Paketempfang, Host-Publish) sind abgesichert. Ein
Lua-Fehler setzt Lobby, Host, Mitglieder und Authority zurueck und zeigt den
Fehler auf der Host-Seite, statt die App zu beenden. iOS-Hosts starten nur den TCP-Listener; UDP-Broadcast wird
wegen des fehlenden Multicast-Entitlements uebersprungen. Ohne `lan.json` zeigt
ein Telefon eine klare LAN-Meldung, statt den nicht verfuegbaren Steam-Transport
zu versuchen. Der Selbstinstaller erkennt die neue Version 0.4.17, ersetzt alte
Mods, behaelt eine vorhandene `lan.json` und legt bei einer Neuinstallation eine
generische an. Ein echter Geraetetest, die Local-Network-Berechtigung, Signierung
und ein WLAN-Roundtrip bleiben offen. Details: `TEST_REPORT.md`, `KNOWN_ISSUES.md`.

# iOS-Testbuild fuer Balatro - 4. Dezember 2026

Fuer den Geraetetest wurde mit dem externen Builder
`balatro-portrait-mobile` eine unsigned iOS-IPA aus der eigenen Steam-Kopie
erzeugt (rund 59 MB). Der Builder laeuft ohne Mac und Xcode: Er setzt die
vorgefertigte LOVE-Huelle mit `lovely-injector` und das lokal gebaute
`game.love` zusammen. Der Build wurde mit `--ios --keep-crt --no-readabletro
--skip-apk` ausgefuehrt, damit keine interaktiven Fragen und kein Android-Teil
noetig sind. Anschliessend wurde `NSLocalNetworkUsageDescription` in die
`Info.plist` eingesetzt; ohne diesen Schluessel blockiert iOS die LAN-Sockets.
Die Datei-Freigabe (`UIFileSharingEnabled`, `LSSupportsOpeningDocumentsInPlace`)
war in der Huelle bereits aktiv, sodass Mods ueber die Dateien-App nach
`Documents/game/Mods` kopiert werden koennen. Fuer den Test liegt daneben ein
ZIP mit `smods` (Steamodded 26.1002.0) und `Trinity`; die Mod-Ordner muessen direkt in `Mods` liegen. Auf iOS 16+
braucht UDP-Broadcast Apples multicast-Entitlement; der Gast kann deshalb die
Host-IP als `host` in `lan.json` eintragen und unicast beitreten.

Im `game.love` des Testbuilds sind ausserdem der iOS-Landscape-Absturz und der
Steamodded-Startabsturz gepatcht: `main.lua` initialisiert `CANV_SCALE` vor
jedem Resize und benutzt im Querformat das normale Fensterlayout,
`game.lua` initialisiert `real_window_w/h`, `update_canvas_juice` faellt auf die
aktuellen Grafikmasse zurueck, und `smods/src/ui.lua` faellt ebenfalls auf
`CANV_SCALE or 1` und die echten Fenstermasse zurueck. `Info.plist` erlaubt
Portrait und beide Landscape-Richtungen (iPad zusaetzlich umgekehrt). Vorher
brach der Start mit `attempt to perform arithmetic on field 'CANV_SCALE'` ab.
Die game-Dateien sind nicht Teil dieses Repositories; ein neuer Build mit dem
externen Builder muss die Stellen mit `tools/Patch-IosLandscape.py` und
`tools/Patch-IosSteamodded.py` erneut patchen. Geprueft sind nur
LuaJIT-Parsing und Runtime-Harnesses fuer beide Resize-Richtungen, kein echtes
iPad/iPhone.

Fuer den Mod-Test gibt es zusaetzlich `dist/TRINITY-iOS-selfinstall.ipa`:
Sie enthaelt Steamodded und Trinity unter `bootstrap/Mods` und kopiert beide
beim ersten Start nach `Documents/game/Mods`. Danach zeigt sie einen
Neustart-Hinweis und beendet sich selbst; erst der zweite Start laedt die Mods. Damit entfaellt der
haeufige Fehler, das ZIP samt Wrapper-Ordner eine Ebene zu tief abzulegen.
Der Kopierpfad ist mit einem LuaJIT-Stub getestet, nicht auf echter Hardware.

Die IPA wurde hier weder signiert noch auf einem iPhone installiert oder
gestartet. Signierung, der erste Start, die iOS-Netzwerkfreigabe, die
Landscape-Pruefung und der echte WLAN-Roundtrip sind offen; ein kostenloser
Apple-Account muss die App alle sieben Tage neu signieren. Spieledateien und IPA
werden nicht ins Repository gelegt.

Fuer Online-Koop bleibt LAN der einzige freigeschaltete Weg. Die Empfehlung ist
ein selbst gehosteter Relay: Host und Gast verbinden sich ausgehend zum Relay,
der sie ueber den Lobby-Code paart und die vorhandenen Frames weiterleitet.
Damit funktionieren auch Mobilfunk und CGNAT, und der Host bleibt autoritativ.
Architektur, Protokoll, Sicherheit und die offenen Schritte stehen in
`docs/ONLINE.md`; implementiert ist der Relay noch nicht.

# LAN-Koop fuer Handys - 4. Dezember 2026

Handys haben keinen Steam-Client, deshalb gibt es jetzt einen zweiten Transport:
`net/lan.lua` spielt im selben Netzwerk ueber TCP. Der Host oeffnet eine Lobby,
Gäste finden sie per UDP-Broadcast des sechsstelligen Codes, und der Host leitet
Nachrichten zwischen Gaesten weiter. Aktiviert wird er nur durch eine
`lan.json` im Mod-Ordner; ohne sie bleibt Steam der Standard und der
Desktop-Koop unveraendert. Zehn LAN-Tests decken Broadcast-Erkennung, den unicast-Beitritt per Host-IP,
beide Richtungen, Gast-Relay, Zeitueberschreitung, geschlossene Lobby, doppelte
Spieler-IDs, weiterlaufende Nachrichten nach dem Schliessen der Lobby und die
Modul-Fassade ab; neun davon laufen ueber echte Loopback-Sockets, der zehnte
prueft das Darwin-`sockaddr`-Layout. Der unicast-Weg ist wichtig fuer iOS 16+:
UDP-Broadcast verlangt Apples multicast-Entitlement, das ein freier
Sideload nicht bekommt; der Gast traegt stattdessen die Host-IP als `host` in
`lan.json` ein und verbindet sich direkt per TCP. Das Layout war auf iOS/macOS falsch
(16-Bit-Familie statt `sin_len`/`sin_family`), wodurch `bind`, `connect` und
`sendto` dort scheitern konnten; der Fix ist lokal geprueft, aber noch nicht
auf einem Apple-Geraet ausgefuehrt. Die Spieler-ID liegt jetzt dauerhaft in
`Trinity/lan-id`, damit Fortschritt und Checkpoints einen Neustart ueberleben. Auf einem Telefon wurde der Transport noch nicht ausgefuehrt;
iOS-Build, Local-Network-Berechtigung und echtes WLAN sind offen. Details:
docs/MOBILE.md. Der Transport wurde anschliessend entschlackt: ungenutzte
Poll-Deklarationen, die Peer-Klasse, doppelte Plattformzweige und die
Weiterleitungsschleife sind entfernt, ohne das Verhalten zu aendern; die
Socket-Tests bleiben gruen.

# In-Game-Updater - 4. Dezember 2026

Im Koop-Menue gibt es **Nach Updates suchen**. Die Mod startet den installierten
TRINITY-Setup unsichtbar mit einem neuen Headless-Modus, zeigt die verfuegbare
Version und installiert sie auf Wunsch. Fuer die derzeit privaten Releases wird
die GitHub-Anmeldung im Browser nur dann verlangt, wenn der anonyme Zugriff
scheitert; wird das Repository oeffentlich, entfaellt der Login ohne Aenderung an
der Mod. Der Helfer prueft alle SHA-256-Werte, behaelt Backup und atomare
Ersetzung, wartet auf das Ende von Balatro, installiert und startet das Spiel
ueber Steam neu. Windows und macOS sind implementiert; der Windows-Check lief
live gegen v0.4.14-dev, die Buttons im laufenden Spiel und die macOS-Modi sind
noch nicht ausgefuehrt. Details: docs/UPDATER.md.

# Hostwechsel in der Lobby - 4. Dezember 2026

Der Host kann die Lobby im Menue an einen verbundenen Spieler uebergeben. Der
Nachfolger uebernimmt Sitze und Einstellungen und veroeffentlicht einen neuen
sechsstelligen Code; die bestehenden Steamsitzungen laufen weiter. Verlaesst der
Host die Lobby ueber Verlassen, wird sie automatisch uebergeben statt fuer alle
geschlossen, solange kein Run laeuft. Bleibt der Host stumm, uebernimmt nach zwoelf Sekunden Erkennung und
vier Sekunden Bestaetigung der verbundene Spieler mit der niedrigsten Steam-ID;
die uebrigen Gaeste folgen ausschliesslich diesem gewaehlten Nachfolger. Ohne
Uebernahme verlaesst ein wartender Gast die Lobby nach weiteren sechzehn Sekunden
mit einer Meldung.

Die Uebergabe gilt nur fuer Lobbys ohne laufenden Run. Die massgebliche
Wertungsabrechnung liegt beim Host; ein laufender Run laesst sich nicht uebergeben
und braucht weiterhin passende lokale Checkpoints. Es gibt keinen Schutz gegen ein
geteiltes Lobby-Bild, wenn ein als stumm erklaerter Host zurueckkehrt; dann hilft
nur ein neuer Beitritt. Lokal bestehen 164 Pruefungen, darunter elf neue Wahl-,
Uebergabe- und Timeout-Faelle. In-Game und mit echten Steam-Clients ist der
Hostwechsel noch nicht abgenommen.

# macOS-Installer

Das native Setup sucht Balatro in Steam-Bibliotheken, installiert Lovely passend
zur Architektur des Spiels und richtet Steamodded und TRINITY mit Backups ein.
Der Release-Workflow baut eine Universal-App und prüft das tatsächliche Mod-ZIP
auf macOS mit demselben Code wie das Setup. Den Steam-Start richtet man einmal
über eine kopierbare Startoption ein. Ein Koop-Duell zwischen einem Windows-PC
und einem Steam-Mac steht zur Abnahme aus.

Der Mac-Launcher übernimmt von Steam gesetzte Startvariablen. Der Steam-Transport
sucht die Steam-Bibliothek zuerst im Verzeichnis von Balatros nativer Lua-Bibliothek
und wiederholt fehlgeschlagene Verbindungsprüfungen. Das Koop-Menü zeigt einen
Fehlercode für die Ursache. Eine echte Steam-Sitzung auf einem Mac steht noch aus.

# TRINITY-Logo und Windows-Setup

Eine Maske mit dreizackiger Narrenkappe und rot-blauem Wirbel bildet das
TRINITY-Zeichen. Steamodded zeigt es in der Mod-Liste, Windows verwendet es
für die Setup-Datei und das Fenster.
Setup 2.2 rendert Text und Bedienelemente entsprechend der DPI-Einstellung
des Monitors und hält Installieren und Update-Prüfung im unteren Bereich.

# Optionales Anime-Kartenpaket

Der Installer übernimmt die Auswahl aus der vorhandenen Installation und kann
die vier Anime-Texturen beim Installieren oder Aktualisieren auslassen. Ihre
Anwesenheit hat keinen Einfluss auf die Koop-Kompatibilität.

# Memory Poker · Allzeitbilanz

Die Allzeitbilanz zählt abgeschlossene Duelle pro Steam-Gegner und wird lokal
gespeichert. Die eigene Siegzahl steht links. Die Bilanz steht unter dem
Rundenstand und erscheint am Matchende nochmals.

# Release-Verteilung

Das aktuelle Release bündelt Windows-Installer, manuelles Mod-ZIP, SHA-256-Liste
und Updater-Manifest. Ein Git-Tag auf dem geprüften Stand von main löst Build,
Installer-Tests und Veröffentlichung aus. Die Signaturprüfung für Azure Artifact
Signing ist vorbereitet. Ohne verifiziertes Herausgeberprofil erscheint in den
Release-Notizen der Status des unsignierten Installers.

# Sprachen und reguläre Joker – 20. November 2026

TRINITY folgt Balatros Sprachauswahl. Die installierte Spielversion enthält
15 Sprachen einschließlich Indonesisch und Russisch als Beta. Menüs, Modi,
Erklärungen, Rückmeldungen und Tooltips sind in diesen Sprachen vorhanden.
Die Protokollwerte bleiben gleich, damit sich Mitspieler mit verschiedenen
Spielsprachen verbinden können.

Für die 24 regulären Joker enthält der Mod einen eigenen Atlas. Die Grafiken
werden von Balatros Kartenrenderer mit den normalen Editionseffekten gezeichnet.
Die drei Teamjoker behalten ihre Motive. Prompts und Prüfsummen stehen im
Artworks-Manifest. Details stehen in [Sprachen und Joker-Grafiken](LOCALIZATION.md).

# Menüstruktur – 20. November 2026

Host und Join zeigen Wiederherstellung nur mit lokalem Checkpoint. Der Lobby-Code
ist direkt kopierbar. Spieler einladen bündelt Code, Steam und Beitrittsanfragen.
Deck und Einsatz nutzen die nativen Pfeile. Die Spielanleitung ist aus den
Spielregeln erreichbar. Expertenmodus unter Host → Weitere
Optionen blendet Inhaltstests, Backup-Auswahl, Seed und Shop-Ziehfolge ein.
Die Teamansicht trennt Transfers und Liveansicht. Verbindungswerte und
Einzelstatistiken stehen im Expertenmodus unter Liveansicht.

# Memory Poker – 20. November 2026

Memory Poker ist ein eigenständiger 1v1-Modus der bestehenden Steam-Lobby.
Der Host wählt den Modus unter Game Mode. Spielregeln zeigen die Beschreibung
des aktiven Modus. Für Memory Poker ändern Pfeile die Rundenzahl und den Timer.
Der Host teilt aus, hält die gegnerische Auswahl bis zur Bestätigung beider
Spieler zurück und wertet die Hände mit Balatros Poker-Erkennung aus.
Die native Spielfläche zeigt Timer, Auswahlkreise, Karten, beide gewerteten
Hände und den aktualisierten Spielstand. Die absolute Mehrheit gewinnt.
Exakte Gleichstände wiederholen dieselbe Runde mit neuen Karten.
Lokale Ablauf-, Protokoll- und native Layouttests sind ausgeführt.
Das Duell zwischen zwei echten Steam-Clients steht noch aus.

# Implementierungsstand - 0.4.3-dev, 18. November 2026

Die Blindwahl-Meldung endet mit dem Uebergang zur Hand. Native Chips/Mult und
Handname bleiben an die originale HUD-Tabelle gebunden. Run-Summen kommen aus
dem Host-Ledger. Der Partnerzug zeichnet getrennte native Kartenbereiche mit
verdeckter Resthand. Koop-Boni stehen zwei Sekunden lang im HUD, ohne Dialog.
Nachziehen wartet bis zum Ende der gemeinsamen Wertung; beim Blind-Sieg
entfaellt das Nachziehen ganz. 143 lokale Pruefungen bestehen. Zwei native
Spiel-Fixtures pruefen Wertung und Darstellung; ein echter Mehrspielerlauf
ist weiterhin offen.

Der Host kann eigene Angebote oder eine gemeinsame Shop-Ziehfolge waehlen.
Eigene Angebote sind der Standard. Gemeinsame Ziehfolge vereinheitlicht
die Zufallsstroeme. Persoenliche Joker, Voucher, Tags, Kaeufe und die Anzahl
der Rerolls koennen das sichtbare Sortiment weiterhin unterscheiden.

# Implementierungsstand - 0.4.2-dev, 18. November 2026

Koop-Beitritt behandelt doppelte Einladungen und abgelehnte Verbindungen sauber.
Lobby-Schliessnachrichten koennen vor dem Steam-Timeout zugestellt werden.
Bei Hostverlust gibt das Menue den Beitritt zu einer neuen Lobby wieder frei.
Der Code-Eingang nimmt Strg+V an. Unter Join > Steam-Freunde kann ein Spieler
beim Host eine Beitrittsanfrage stellen. Der Host bestaetigt sie in seiner
Lobby. Die bestehende Versions-, Token- und Kapazitaetspruefung gilt weiterhin.
141 lokale Tests bestehen. Steam-veroeffentlichte Lobby und Codesuche, Strg+V
und das Freundesmenue wurden nativ geprueft. Ein kompletter Lauf mit zwei echten
Steam-Clients steht aus.

# Implementierungsstand - 0.4.1-dev, 18. November 2026

## Shop-Verfuegbarkeit (aktuell)

Die24 regulaeren Trinity-Joker sind jetzt in allen fuenf Koop-Modi im nativen
Pool, nicht nur im Modus Trinity. Ihre besitzgebundenen Host-Belohnungen und
zugehoerigen Chains sind ebenfalls freigeschaltet; normales Classic ohne solche
Joker behaelt sein bisheriges Verhalten. Die besonderen Boss-Pools bleiben
unveraendert modusgebunden.

Der echte Solo-Contenttest ueber das Co-op-Menue hat ein persistentes Teamangebot
mit einem echten lokalen Geldbeutel. Keine Steam-Lobby/Partner werden dafuer
simuliert. Dieselben Preise, teuren Team-Rerolls, Kauf-/Verkaufsbelege und das
einmalige Kaufrecht gelten. Partner-Wertungseffekte benoetigen weiterhin echte
Partner. Normale Shopangebote und die fuenf normalen Jokerplaetze bleiben erhalten.
Normales Solo bekommt weder Teamangebote noch Trinity-Joker aus diesem Pfad.

32 native Shop-/Runwechsel-Pruefungen und139 isolierte Ledger-/Content-Checks
bestanden. Menu-/Neustart-Speicherung braucht jetzt einen echten Run mit Blind;
bereits nativ zerstoerte Team-CardAreas werden nicht doppelt aufgeraeumt.

Der unten beschriebene Stand0.4.0 dokumentiert die vorherige Implementierung.

## Gemeinsame Teamjoker (aktuell)

Handschlag, Tauscher und Jokermania sind als native Steamodded-Karten mit eigenem
gemeinsamen Platz implementiert. Ein Kaufrecht je Run, verpflichtende gleiche
Anteile, einstimmige Entscheidungen und teurere Team-Rerolls. Drei neue generierte
Motive in nativen 1x-/2x-Atlanten. Vollstaendige Regeln: [COOP_JOKERS.md](COOP_JOKERS.md).
Setup 2.0 bleibt die normale C#-EXE; die aktuelle Modversion ist 0.4.1-dev.

Die lokale Pruefung benutzt das echte installierte Balatro und seine nativen
Wertungsfunktionen. Ledger-Fixtures sind ausdruecklich keine Steam-Mitspieler.
Neueste UI-Korrektur: volle native Kartengroesse in der normalen Joker-Anordnung,
kein schmaler Nebenbereich, kein eigener Zaehler. COOP ist an die Karte gebunden.
Native Layoutproben mit 1/5/8/12 normalen Jokern und Zuschauerreihe sind bestanden.
Alle 150 Originaljoker wurden lokal optisch verglichen; die drei neuen Motive
sind anschliessend mit weissem Papier und nativer Form-/Farbsprache neu gestaltet.
Normaler Standard- und gleichartiger Polychrom-Seitenvergleich sowie Papier-/
Eckpruefungen in beiden Texturskalen sind bestanden. 134 isolierte Logikpruefungen
laufen in Balatro; Jokermania behaelt die fuer Blueprint wichtige Partnerreihenfolge.
15 gemeinsame Handfaelle stimmen mit der vollstaendigen Referenzsuche ueberein;
500 isolierte Lucky-Wuerfe ergeben 101 Treffer bei erwarteten 20 Prozent.
Die 2/3/4-Spieler-Abschlussanzeige mit zusaetzlichem Handschlag passt ins Fenster.
Finaler nativer Gesamtcheck: je129 Pruefungen bei1280x720/2x und1024x768/1x
bestanden. Stabile78 Objekte ueber600 Frames im letzten Editionsvergleich.
Zusaetzlich80 Referenz-/RNG-Pruefungen und134 isolierte Logik-/Inhaltspruefungen.
Abschlussanzeige auch mit tatsaechlich vorhandenem Teamkartenobjekt bestanden;
COOP-Label/Hauptreihe ueberdecken sie nicht. Kein zweiter Steam-Client simuliert.
Echte Zwei-PC-Kampagnen, Netzunterbrechung und Kampagnenbalance bleiben die letzte
Online-Abnahme. Die nachfolgenden Versionsstaende dokumentieren die Historie.

## Setup 2.0: echte C#-Windows-App (aktuell)

Die neue Nutzerkorrektur ersetzt den PowerShell-Host vollstaendig. Setup besteht
aus kompiliertem C# mit Windows Forms und eingebautem .NET Framework. Keine
PowerShell-Assembly, eingebetteten Skripte oder Shellprozesse im normalen Betrieb.
Sichtbarer GitHub-Loginbutton statt Dreifachklick: Browser oeffnet die offizielle
Device-Seite, Einmalcode wird kopiert, die App erkennt den Loginabschluss und
kehrt zur Installation zurueck. Keine eigene OAuth-Registrierung erforderlich;
offizielle GitHub CLI uebernimmt Anmeldung und Zugangsspeicherung. Browseroeffnung
und sauberer Abbruch wurden beobachtet; neue OAuth-Freigabe bleibt Nutzeraktion.
Gepruefter Paketcache spart erneute Framework-Downloads, Hashpruefung bleibt aktiv.
Installertransaktionen und ZIP-Schutz sind in C# neu implementiert. Alte Angaben
zu PowerShell/WPF und Dreifachklick in den folgenden Abschnitten sind Historie.
41 C#-Checks bestanden, echte private Release-Installation ueber die C#-EXE
erfolgreich. Mod-Lua bleibt unveraendert bei 0.3.1-dev.

## Installer 1.0.1 / Release-Nachtest

Das veroeffentlichte private Release wurde ueber den Updater erfolgreich auf der
echten Installation eingespielt; Balatro.exe blieb hashgleich. Ein sehr langsamer
CDN-Download zeigte fehlende Wartezeitgrenzen. Setup 1.0.1 begrenzt Verbindungs-/
Lesezeit, wiederholt temporaere Fehler und beachtet HTTPS-Proxy-Konfiguration;
gepruefter Lovely-Download im Nachtest bestanden. GitHub-CLI-Transfers sind ebenfalls zeitlich begrenzt; der Deadline-Test beendet
einen absichtlich blockierten Prozess. Keine neuen Mod-Lua-Aenderungen.

## Windows-Installer / Updater und Release

Kleine eigenstaendige Windows-x64-EXE (PowerShell/WPF im .NET-Host) mit Installation,
Update/Reparatur, automatischer Steam-Bibliothekserkennung und Ordnerwahl. Fehlt
Steam/Balatro, fuehrt sie in die signaturgepruefte offizielle Steam-Einrichtung.
Lovely 0.10.0 und der getestete Steamodded-Commit bleiben gepinnt; Paket/Dateien
werden per SHA-256 geprueft. Bestehende Loader/Modordner werden gesichert, Fehler
nehmen Dateioperationen zurueck; Originalspiel, Solo-Saves und fremde Mods bleiben.

Die folgenden Login-Schritte beschreiben den alten Installer vor 0.5.8-dev.
Damals öffneten drei Settings-Klicks in 1,8 Sekunden einen GitHub-Device-Login im Browser,
ueber die offizielle, bei Bedarf geprueft geladene GitHub CLI. Keine eingebauten
Tokens/Passwoerter; Zugang bleibt von echten Repository-Rechten abhaengig. UI-
Dreifachklick/Geraetecode und WPF-Start beobachtet. Loginabschluss selbst ist eine
Nutzeraktion bei GitHub. 17 Installer-Regressionen bestanden, inklusive Neuaufbau,
Fehler-Rollback, ZIP-Traversal, Hashfehler und unveraenderten Saves/Spielbinaries.
Windows-CI baut und prueft den Installer. Das Release bleibt ein Entwicklungsstand.

## 17. November: Native Reihenfolge und FPS-Reparatur (0.3.1-dev)

Die bisherige Spotlight-Ueberlagerung ist ersetzt. Host reserviert genau einmal,
gibt aber nur den aktuellen Sitz frei. Eigene Karten/Joker laufen nativ in der
Mitte, wartende Spieler behalten die Hand. Zuschauer erhalten native Anzeige-
ereignisse statt einer zweiten Wertung. Danach gemeinsame Popup-Uebersicht mit
akzeptierten Rohbeitraegen/Koop-Boni und exaktem Teamziel; 75 % natives Tempo,
5,333 Sekunden Abschlusszeit. Stimmenlogik und Score-Arithmetik bleiben erhalten.

FPS-Ursache: Vote-Dots/Sprites wurden vor dem Signaturvergleich in jedem Frame
neu erzeugt und nie entfernt. Allokationsfreie Vorpruefung und 10-Hz-Strukturupdate;
keine lokale Vorschauerfassung pro Renderframe. 110 Checks im echten Spiel-Lua-
Zustand bestanden; native Joker-Hand 75/75, Glass/shatter 90/90. Je 600 Frames mit
begrenzten Objektzahlen bei 1280x720/1024x768, ca. 3,95-3,97 ms mittleres Intervall;
2/3/4-Sitz-Abschlussgrids in Bounds. Keine echten Peers, Online-Nachtest offen.
Der externe .NET/ctypes-LuaJIT-Testhost faultete beim Aufraeumen; native Suite
lief sauber. Keine fehlerhaften externen Prozesse als bestandene Tests gewertet.

## 17. November: Integration der beiden Bugfix-Branches

Menuefix und Anime-Verstaerkungen konfliktfrei mit main inklusive Visual-PR #15
zusammengefuehrt. 104 lokale Checks, Repository-Hygiene und native Paketierung
bestanden. Menue-Nachtest im laufenden Spiel weiter offen; keine Spielunterbrechung
und kein automatischer QA-Start. Beide Quellfixes werden gemeinsam uebernommen.

## 17. November: Menue-Fehler und erneute Einblendanimation

Branch `fix/menu-feedback`, Basis main 0bbb6e2 nach Visual-PR #15. Navigation und
neue Versuche loeschen alte Rueckmeldungen; passive Aktualisierung behaelt aktuelle
Fehler. Verlassen eines Untermenues verwirft ausstehende Code-Suche. Trinity-
Overlay-Updates starten am Zielort ohne neues Einfliegen/Room-Jiggle; erstmaliges
Oeffnen und fremde Menues behalten natives Verhalten. Auch Settings-/Regelblaettern
nutzt denselben Overlay-Helfer. Keine Aenderung an Recovery-/Join-Validierung.
103 lokale Checks bestanden, inklusive drei Menue-Regressionen. Der opt-in native
`menu_feedback_suite` ist vorbereitet; NICHT ausgefuehrt, da der Nutzer inzwischen
im laufenden Spiel war. Kein Run beendet, kein Save geladen/zurueckgesetzt, kein
QA-Request fuer naechsten Spielstart hinterlassen. Installierte Moddateien nach
Testvorbereitung auf den vorherigen Stand zurueckgesetzt; Menuefix vorerst Quelle.

## 17. November: Ausspiel-Show und Abstimmungen (#14)

Feature A/B implementiert, in getrennten Commits. 100 lokale Checks bestanden;
je 31 native UI-Faelle bei 1280x720 und 1024x768, Scoreidentitaet exakt 16/16/16.
Feste Sitzfarben, sichtbare Blind-/Hand-/Shop-Stimmen und Transferantworten;
Uneinigkeit zeigt keinen Haken, F.vote bleibt unveraendert. Neue visuelle Daten
verwenden Sitznummern. Native Layout- und Scoreidentitaetsnachweise sowie das
Zwei-Client-Protokoll stehen in VISUAL_FEEDBACK.md / TEST_REPORT.md. Echte gemeinsame
Show-/Reconnect-Abnahme steht aus; keine Aenderung von Score oder Freigabe.

## Historie: Feature A-Zwischencommit

Separate visuelle Ledger-Momentaufnahme pro Handgruppe: feste sortierte Sitze,
akzeptierte Rohbeitraege, optionale native Chips/Mult und exaktes Authority-Endziel.
Voll/Kurz/Aus und Skip; keine Rueckschreibung oder Verzoegerung der Freigabe.
Die Show startet mit vorhandenen ausgespielten Karten und endet mit der Host-
Barriere; vorgegebene Sekunden werden bei kurzem Wertungsfenster abgeschnitten.
Joker-Frames sind begrenzt/validiert; native Sprites, lokale Sprite-Wiederverwendung,
neutrale Rueckseite bei unbekanntem Joker. Keine erfundenen Joker-Effektwerte.
94 lokale Checks bestanden; native Layout-/Online-Nachtests dieser Features offen.
Feature B folgt im naechsten separaten Commit dieser Branch-Historie.

## Historie: Shop-Absturz und Symbolfarben (#11/#12)

Native Shop-Ausgangsfunktion wurde pro Frame erneut eingeplant, obwohl ihre
Entfernung erst nach 0,5 Sekunden erfolgt. Uebergang bleibt jetzt bis zum nativen
Abschluss gesperrt; erneute Ready-/Button-Eingaben starten keine zweite Entfernung.
88 lokale Checks bestanden, inklusive 100 Frames/Buttonversuchen und neuer Runde.
Im echten Steam-Balatro: 72 Update-Frames, genau ein ending_shop und erfolgreicher
Wechsel zur originalen Blind-Auswahl ohne Shop-Crash. Das ist ein lokaler nativer
Uebergangstest ohne verbundene Peers; echter gemeinsamer Nachtest bleibt offen.

Anime-Eckzeichen fuer Rang/Suit erhalten jetzt exakt den aus den originalen
Zahlenkarten ausgelesenen Ink-Farbwert, fuer alle vier Suits, beide Paletten und
1x/2x. Nur Laufzeit-Texturen der eigenen Grafik werden angepasst; keine originalen
Spielpixel werden verteilt. 21730 native Eckpixel-Pruefungen bestanden;
787670 Pixel ausserhalb der Maske unveraendert. Die Maske spart auch die
Illustrationsrahmen aus. PNG-Quellen/Hashes bleiben gleich.

## Historie: Sichtbare Team-Anzeige (#9)

Code-Join mit zwei echten Clients ist jetzt durch den Nutzer bestaetigt. Beide
haben bis Auszahlung/Shop gespielt; umfassende Wertungs-/Run-Abnahme bleibt offen.
Nutzer meldet fehlende Karten auch waehrend einer Blind. Der obere Team-HUD war
ausserhalb des Spielfelds verankert. Team-Chips, Handbarriere und Team-Aktionen
sind jetzt in der sichtbaren Seitenleiste integriert, statt die Originalslots zu
ueberdecken. Sie zeigt eigene und fremde Namen samt hand-/shopbezogenem Bereit/Nicht-bereit.
Leere Shop-Flaechen werden als Shop/Wartezustand beschriftet. Karten-Canvases
passen ihre Groesse an den Platz oberhalb des originalen Decks an.
87 lokale LuaJIT-Checks bestanden. Native Layout-Fixtures bei 1280x720 und
1024x768 zeigen Karten; Bounds-Pruefungen halten sie im Panel/oberhalb des Decks.
Das Ausblenden betrifft nur Karten; Namen, Status und Aktionen bleiben sichtbar.
Native Layout-Fixtures sind keine echten Peers;
die Kartenuebertragung/-anzeige muss mit beiden Rechnern nachgetestet werden.

## Historie: Code-Beitritt und Start-Crash (#6/#8, PR #7)

Zwei echte Clients sind laut Nutzerrueckmeldung und Host-Crashlog per Einladung
beigetreten. Der Run-Start scheiterte an blind_on_deck=nil in T.publish.
Native Auswahlbereitschaft wird jetzt zentral geprueft, ohne einen Blind zu erfinden.
Code-Suche wartet auf Steam-Beitritt vor GetLobbyOwner, laedt Metadaten nach und
beendet temporaere Mitgliedschaften sauber. Host-Verlust meldet einmal und oeffnet
das native Lobby-Menue zum Verlassen. 86 lokale LuaJIT-Checks bestanden;
API-Fixtures sind kein Online-Nachweis. Nativer Steam-Menue-QA bestanden:
Host/Join, echte Lobbyveroeffentlichung und Suche des eigenen Codes, ein Konto,
kein Gast. Details/Nachtest: COOP_JOIN_FIX.md.
Zwei PCs sind inzwischen verfuegbar. Echter Code-Join und gemeinsames Spielen nach
diesem Fix bleiben UNVERIFIED, ebenso Langlaeufe mit 3/4 Clients.

## Historie: Einladungsfix (Issue #6)

Zwei Nutzer melden Einladungen ohne Beitritt bei Annahme. Fehlenden Steam-Callback-
Pump im Menue ergaenzt und Join-Overlay nach gueltigem Callback geoeffnet. 77 lokale
Tests bestanden, einschliesslich Registrierung-vor-Dispatch, Invite-Handler und
fehlendem/fehlerhaftem Dispatcher. Siehe STEAM_INVITE_FIX.md. Beide Spieler muessen
dieselbe Fix-Version neu starten. Echtclient-Erfolg wird erst nach Rueckmeldung
bestaetigt; die bisherige Online-Abnahme bleibt offen.


Letzte Nutzeranweisung: alle unabhÃ¤ngigen Inhalte/Systeme jetzt implementieren,
echte Online-Abnahme zuletzt. Zunaechst fehlte ein zweiter PC; inzwischen testen
zwei Nutzer mit getrennten Steam-Konten (siehe aktueller Abschnitt oben).
Online bleibt UNVERIFIED; die geÃ¤nderte Reihenfolge ist keine bestandene Abnahme.

Quelle ist ausschlieÃŸlich `Trinity/`, installiert auch im echten Mods-Verzeichnis.
Balatro 1.0.1o-FULL (Steam 17459173), Lovely 0.10.0, Steamodded 26.1104.0~dev-c,
Quellcommit 6916f1e5. Das ursprÃ¼ngliche Balatro.exe wurde nicht verÃ¤ndert.

Implementiert:
- neue nachvollziehbare Skalierung: 2/3/4 Sitze x2,1/x3,3/x4,6; native
  Einsatz-/Ante-Kurven und Boss-/Deckfaktoren bleiben wirksam, Auswahlziel und
  tatsaechliches Blind-Ziel verwenden dieselbe einmal skalierte Basis;
- alle 15 Originaldecks/acht Einsatzfarben nativ; deckbezogener Koop-Aufstieg,
  Solo-Unlocks als verfuegbare Grundlage, getrennte atomare Fortschrittsdatei pro
  Konto/Profil, Sieg-/Entdeckungsbedingungen und Seed-/Quick-Ausschluss;
  dauerhafte Abschlussquittung verhindert Verlust des Abschlusses bei Shop-Races;
- vier native waehlbare Anime-Skins (Herz Dragon Ball, Pik One Piece, Karo Naruto,
  Kreuz Blue Lock), zwoelf neue generierte Hofkarten, 1x/2x und Kontrastpaletten.
  Zahlenkarten/Asse bleiben original, keine automatisch ersetzte Skin-Auswahl;
- native HauptmenÃ¼-ErgÃ¤nzung, private Steam-Sitzung, Fingerprint, 2â€“4 Sitze,
  Einladung/Join, Bereitschaft, Deck/Einsatz/Seed, fÃ¼nf Regelmodi, RTT-Anzeige;
- aufgeraeumter Host-/Join-Einstieg mit zugeordneten Untermenues, kopierbarer
  sechsstelliger Lobby-Code direkt neben der Belegung, Steam-Verzeichnisaufloesung
  und Code-Beitritt auch ohne Freundschaft; provisorische
  Steam-Transportannahme mit Grenzen, lokale/native Callback-Registrierung geprueft;
- alle 24 Joker-Texte Deutsch/Englisch neu: Ausloeser, Empfaenger/Wirkung und Limit
  in expliziten Tooltip-Zeilen, plus Erklaerung im Contenttest-Menue;
- unabhÃ¤ngige native SpielerzustÃ¤nde, persÃ¶nliches Handbudget, gemeinsames Chipziel,
  idempotente Host-Commits und Barriere fÃ¼r bereits angenommene Wertungen;
- gemeinsame Abgabe: Play Hand setzt private Bereitschaft; atomare Host-Reservierung
  aller bereiten Spieler mit verbleibender Hand, kostenlose Ruecknahme vor Freigabe,
  gesperrte Auswahl/Transfers, Bereitschaftszaehler und Reset bei Disconnect;
- native Blind-/Skip-Abstimmung, eigene Shops, Ready-Barriere, native Boss-Regeln,
  Synchronisierung von Zielsenkungen/Deaktivierungen und Mr.-Bones-Ausnahme;
- alle 16 Chains, alle 24 zusÃ¤tzlichen SMODS-Joker, sechs SMODS-Boss-Blinds;
- angenommene HÃ¤nde-, Geld- und Verbrauchskarten-Transfers, Sponsor/Lucky Delivery;
- vollstÃ¤ndige native lokale Snapshots, Schema 2, SHA-256, UTF-8-Windows-Pfade,
  atomare Ersetzung/Backup, Wiederherstellungs-Lobby mit OriginalidentitÃ¤ten;
- nativer Solo-Contenttest, Regeln-/Chain-MenÃ¼, getrennte Test-Saves, Solo-Schutz.
- Mitspieler-Seitenleiste fuer bis zu drei andere Spieler: verbundene Lobbyplaetze,
  verdeckte Handkarten mit Auswahl/Bewegung und aufgedeckte ausgespielte Karten.
  Ephemere, begrenzte 10-Hz-Updates ueber den Host; keine Handwerte im Hand-Payload.
  Native UIBox/Sprite-Objekte, ohne zusaetzliche Gameplay-Karten. Im Team-Menue
  ausblendbar; veraltete Vorschauen nach drei Sekunden verborgen.
  Dynamische Groessen fuer 2/3/4 Plaetze, deutlich angehobene Auswahl, grosse
  ausgespielte Karten mit verkleinerter Resthand, kurze Umdreh-/Abspielanimation,
  vier Sekunden Ergebnisanzeige und fokussierte Einzelansicht. Native Handflaeche
  wird fuer den Platz angepasst und beim Schliessen wiederhergestellt.

AusgefÃ¼hrt: 76 Syntax/Ledger/Inhalt-/Vorschau-/Gruppenabgabe-/Lobby-/Fortschrittstests; tatsÃ¤chliche native WertungsfÃ¤lle fÃ¼r
24 Joker, sechs neue und 28 originale Boss Blinds, zehn zusÃ¤tzliche Joker-FÃ¤lle;
originaler Solo-Speicherdispatcher in isoliertem Profil; PrÃ¼fsummen-/Backup-Test mit
Unicode-Dateiname und Schutztest gegen Solo-Save-LÃ¶schung beim Moduswechsel.
Siehe TEST_REPORT.md fÃ¼r Umfang und Grenzen. Team-Historien in einzelnen
Inhaltsfixtures sind Teststimuli, keine verbundenen Clients oder Multiplayer-Beweise.
Die Liveansicht wurde mit abgetrennten nativen Layout-Fixtures fuer 2/3/4 Plaetze
geprueft, auch bei 1280x720; dabei wurden keine Session-Mitglieder oder verbundenen Peers angelegt.
Die Uebertragung zwischen echten Rechnern bleibt UNVERIFIED.
Nach den Aenderungen erneut native deutsche Menues, Solo-Contenthand (32 Chips),
isoliertes Save, Speicherwaechter und Backup-Fallback geprueft. Die synchrone
Abgabe ist durch Ledger-/Routing-Fixtures, nicht durch echte Clients belegt.
Zusaetzlich Host-Selbstablehnung bei Verbindungsverlust repariert und Statuspflicht
auch fuer direkte main-Pushes in CI aktiviert.
Neue Menues, echte Steam-Verzeichniserstellung und Suche des sechsstelligen Codes,
eigene-Code-Abweisung und
Registrierung von Steam-Callback 1251 nativ geprueft. Kein echter Nichtfreund oder
zweiter Steam-Client beigetreten; Code-Join bleibt fuer Online-Abnahme offen.
Folgeboni verwenden jetzt drei freigegebene Handgruppen als Ablaufzeit; zwei
Regressionstests verhindern vorzeitigen Relay-Station-Verfall bei vier Spielern.
Versions-/Fingerprint-Anzeige aus der Lobby entfernt; interne Pruefung bleibt aktiv.
Neue native Setup-Fixtures: 22 Starts (acht Einsatzfarben auf Rot plus 14 weitere
Originaldecks), kumulative Modifier, persoenliche Budgets, Plasma und Abandoned;
104 native Kartenatlas-Pruefungen (52 x zwei Paletten), Fortschrittsdatei mit
Backup und Kontobindung. Deutsche native Menues/Skins bei 1280x720 geprueft.
Das sind lokale Setup-/Grafikfixtures, keine gespielten Kampagnen oder Online-Siege.

Noch zwingend: echte Einladungsrunde mit zwei Clients; drei Spieler Ã¼ber acht Antes;
vier Spieler Ã¼ber mehrere Blinds; Gleichzeitigkeit, Transfers, Shop/Skip/Payout,
Gast-/Host-Ausfall, koordinierte Wiederherstellung und Langzeitruns. AuÃŸerdem
menschliche Balance-, Controller- und umfassende Solo-/ModkompatibilitÃ¤ts-Abnahme.
Die Mod ist installierbarer Entwicklungsstand; COMPLETE/Stable ist nicht erreicht.

Altes Standalone/RPG-Material und alte ZIPs bleiben archiviert in `local/legacy-v2/`.
Backups in `local/mod-reset-backup/` und `local/content-v03-backup/` erhalten.
Beim Architekturreset war kein Git vorhanden; keine alte Historie wurde geloescht.
Das öffentliche GitHub-Repository ist tariktech7/trinity-balatro-coop,
gemeinsamer Projektplan in PROJECT_PLAN.md und Arbeitsablauf in CONTRIBUTING.md.
Aktuelle Nutzeranweisung erlaubt gepruefte direkte Commits auf main. Jede
Mod-Codeaenderung aktualisiert diesen Stand; Push-/PR-CI pruefen Repository-Hygiene
und Statuspflicht. Aufgaben ueber Issues koordinieren.

## 17. November: Native Verstaerkungen auf Anime-Karten

Branch `fix/anime-native-enhancements`, Basis main ea49170. Offene Arbeit in
`feat/native-visual-feedback` / #14 (6a1a628) geprueft; keine Aenderung an Handanimation,
Konsens, Netzwerk, Wertung oder Team-Vorschau. Aeltere Fix-Branches #6/#9/#11
sind bereits in main enthalten. Gemeinsame Status-/Testdateien beim Merge erhalten.

Ursache: Der generierte Frontatlas enthielt deckendes helles Papier und verdeckte
so den originalen Enhancement-Center. Randverbundenes Papier wird jetzt je Kachel
auf der eigenen Laufzeitkopie transparent. Eingeschlossene weisse Art-Details und
farbige Zeichen bleiben erhalten; Original-PNGs/Hashes und fremde Skins unveraendert.
89 lokale LuaJIT-Checks bestanden. Im echten Steam-Balatro 180 native Menue-Karten
(4 Anime-Koenige + Witcher-Vergleich, normal + 8 Verstaerkungen, beide Paletten,
1x/2x) geprueft und Screenshots gesichtet: Glas/Stahl/Gold sichtbar, Stein ohne Front.
Kein Run gestartet, kein Scoring-/Multiplayernachweis. QA-Request entfernt;
17 bestehende Nutzerdaten-Dateien wieder auf Backup-Hash, normaler Neustart erfolgt.
Der erste QA-Versuch scheiterte an einem falsch gewaehlten Pruefpixel in der Art;
korrigiert und erneut bestanden. Details in TEST_REPORT.md.

0.4.1 final native regression:129 assertions PASS at1280x720/2x;78 native
objects before and after600 frames. No per-frame object growth. Zero real peers.
