# Steam-Einladungsfix — 17. November 2026

Issue #6: Zwei Nutzer erhalten die Einladung, aber Annahme fuehrt nicht zum Beitritt.
Codebefund: session_update registrierte Steam-Callbacks, pumpte sie aber nicht.
Steamworks verlangt regelmaessige Callback-Verarbeitung; Dallowins native
Referenzmod ruft G.STEAM.runCallbacks ebenfalls im Menue auf.

Fix: Erst registrieren, dann Callback-Pump auf dem Spielthread, auch im Menue.
Gueltige Einladungen oeffnen das Lobby-Overlay. Fehler ohne geheime Einladungsdaten
protokollieren; kein Abschalten von Token-/Fingerprint-/Mitgliedschaftspruefungen.

Ausgefuehrt: 77 lokale LuaJIT-Tests, inklusive Registrierung vor Dispatch, Invite-
Handler mit sichtbarem Lobby-Wechsel, Folgeframes und fehlendem/fehlerhaftem Pump.
Das ist kein Ersatz fuer einen echten Steam-Einladungs-Nachtest. Beide Spieler
muessen denselben Fix installieren und Balatro ueber Steam neu starten.

Quellen: https://partner.steamgames.com/doc/api/steam_api und GPL-Referenz
Dallowin/balatro-coop, net/steam_lobby.lua, Commit 167476b1.
