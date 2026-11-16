-- Public diagnostic text; English source messages remain stable protocol values.
local de={
 ['Steam networking unavailable. Launch Balatro through logged-in Steam.']='Steam-Verbindung fehlt. Balatro ueber angemeldetes Steam starten.',
 ['Private Steam lobby; invite friends.']='Private Steam-Lobby; Freunde einladen.',
 ['Joining Steam host...']='Verbindung zum Steam-Host wird hergestellt ...',
 ['Leave the current run before joining another lobby.']='Vor dem Lobbywechsel den aktuellen Run verlassen.',
 ['Invalid or expired Steam invite']='Steam-Einladung ungueltig oder abgelaufen.',
 ['Need 2–4 connected players']='Es werden 2 bis 4 verbundene Spieler benoetigt.',
 ['All players must be ready and connected']='Alle Spieler muessen verbunden und bereit sein.',
 ['A player is recovering']='Ein Spieler stellt die Verbindung wieder her.',
 ['Version/mod fingerprint mismatch']='Versionen oder Mods stimmen nicht ueberein.',
 ['Run already started; no late join']='Run bereits gestartet; nachtraeglicher Beitritt gesperrt.',
 ['Lobby full']='Lobby voll.',
 ['Matching original checkpoint required for recovery']='Passender urspruenglicher Checkpoint fuer Wiederherstellung erforderlich.',
 ['Checkpoint action/hand state mismatch; recover matching backup']='Checkpoint-Aktionen/Haende unterscheiden sich; passendes Backup laden.',
 ['Steam session error']='Fehler in der Steam-Sitzung.',
 ['Host disconnected. Run paused; keep game open for recovery.']='Host getrennt. Run pausiert; Spiel fuer Wiederverbindung offen lassen.',
 ['Host connection lost; transitions and input paused']='Host-Verbindung verloren; Eingaben und gemeinsame Wechsel pausiert.',
 ['Hand rejected']='Hand abgelehnt.', ['Transfer rejected']='Transfer abgelehnt.',
 ['Invalid duplicate or unowned card selection']='Doppelte oder nicht eigene Karte ausgewaehlt.',
 ['Missing accepted native hand; paused']='Angenommene native Hand fehlt; pausiert.',
 ['Nonfinite/unsupported native score; paused']='Nicht unterstuetzter oder unendlicher Wert; pausiert.',
 ['Blind choice registered; waiting for unanimous confirmation']='Blind-Auswahl gespeichert; wartet auf einstimmige Bestaetigung.',
 ['Finish or leave the Solo run before starting Co-op']='Solo-Run vor dem Koop-Start beenden oder verlassen.',
 ['Matching local checkpoint missing']='Passender lokaler Checkpoint fehlt.',
 ['Native Boss differs from shared selection']='Nativer Boss weicht von gemeinsamer Auswahl ab.',
 ['Transfer recovery: source card is missing']='Transfer-Wiederherstellung: Ursprungskarte fehlt.',
 ['Transfer waiting: recipient needs an eligible consumable slot']='Transfer wartet: Empfaenger braucht einen legalen Verbrauchskartenplatz.',
 ['No free consumable slot']='Kein freier Verbrauchskartenplatz.',
 ['Checkpoint is mid-resolution. Use the previous stable backup.']='Checkpoint liegt mitten in der Wertung. Vorheriges stabiles Backup nutzen.',
 ['Resume requires the original Steam identity']='Wiederherstellung benoetigt das urspruengliche Steam-Konto.',
 ['Recovered previous checkpoint']='Vorheriger Checkpoint wiederhergestellt.',
 ['Recovery lobby: all original players must load matching checkpoints and Ready.']='Wiederherstellungs-Lobby: Alle urspruenglichen Spieler laden passende Checkpoints und melden sich bereit.',
 ['invalid native target change']='Ungueltige native Zielaenderung.', ['wrong Blind/member']='Falsche Blind oder falscher Spieler.',
 ['incompatible native Blind']='Native Blind stimmt nicht ueberein.', ['stale/invalid hand']='Veraltete oder ungueltige Hand.',
 ['already committed']='Bereits gewertet.', ['Blind closed']='Blind bereits abgeschlossen.',
 ['no available personal hand']='Keine eigene Hand verfuegbar.', ['resolve or cancel your transfer first']='Zuerst eigenen Transfer abschliessen oder abbrechen.',
 ['stale hand score']='Veraltete Handwertung.', ['no accepted native hand']='Keine angenommene native Hand.',
 ['invalid native result']='Ungueltiges natives Ergebnis.', ['native score overflow']='Nativer Wert ueberschreitet das Zahlenformat.',
 ['missing native hand category']='Native Handart fehlt.', ['no reservation']='Keine Reservierung.', ['cannot exhaust']='Handvorrat kann jetzt nicht beendet werden.',
 ['score replay mismatch']='Wiederholte Wertung stimmt nicht ueberein.',
 ['Blind selection changed; confirm the current choice']='Blind-Auswahl geaendert; aktuelle Auswahl bestaetigen.',
 ['invalid native Blind slot']='Ungueltiger nativer Blind-Platz.', ['Boss Blinds cannot be skipped']='Boss Blinds koennen nicht uebersprungen werden.',
 ['Wait for the current shared Blind decision']='Aktuelle gemeinsame Blind-Entscheidung abwarten.', ['Invalid shared Boss reroll']='Ungueltiger gemeinsamer Boss-Reroll.',
 ['invalid transfer']='Ungueltiger Transfer.', ['transfer id collision']='Transfer-Kennung bereits anders verwendet.',
 ['unsafe transfer boundary']='Transfer waehrend dieser Aktion gesperrt.', ['hand gifting unavailable']='Handgabe derzeit nicht verfuegbar.',
 ['insufficient actual money']='Nicht genug eigenes Geld.', ['Sponsor unavailable']='Sponsor derzeit nicht verfuegbar.',
 ['missing card or full recipient slots']='Karte fehlt oder Empfaenger hat keinen Platz.', ['Lucky Delivery unavailable']='Glueckslieferung derzeit nicht verfuegbar.',
 ['unknown transfer kind']='Unbekannte Transferart.', ['missing offer']='Angebot fehlt.', ['not a transfer participant']='Kein Teilnehmer dieses Transfers.',
 ['player is scoring']='Ein beteiligter Spieler wertet gerade.', ['stale transfer']='Veralteter Transfer.',
 ['no transferable hand']='Keine uebertragbare eigene Hand.', ['funds no longer available']='Geld nicht mehr verfuegbar.',
 ['Sponsor expired']='Sponsor-Berechtigung abgelaufen.', ['card or slot changed']='Karte oder freier Platz hat sich geaendert.', ['Delivery expired']='Lieferberechtigung abgelaufen.'
}
local prefixes={
 ['Rejected session packet: ']='Sitzungspaket abgelehnt: ',
 ['Co-op checkpoint failed: ']='Koop-Speicherung fehlgeschlagen: ',
 ['Checkpoint could not be loaded: ']='Checkpoint konnte nicht geladen werden: '
}
return function(msg,language)
  msg=tostring(msg)
  if language~='de' then return msg end
  if de[msg] then return de[msg] end
  for prefix,replacement in pairs(prefixes) do if msg:sub(1,#prefix)==prefix then return replacement..msg:sub(#prefix+1) end end
  return msg
end
