local T=TRINITY
local function de()return G.SETTINGS.language=='de'end
local function words(a,b)return de()and a or b end
local function text(s,scale,colour)return {n=G.UIT.T,config={text=tostring(s),scale=scale or .3,colour=colour or G.C.WHITE,shadow=true}}end
local function row(nodes)return {n=G.UIT.R,config={align='cm',padding=.07},nodes=nodes}end
local function button(fn,label,colour)return UIBox_button{button=fn,label={label},minw=5,minh=.5,scale=.3,colour=colour or G.C.BLUE}end
local function state()local view=T.coop_view();return view and view.coop end
local function send(kind,values)
  if T.coop_solo_state()then
    values=values or {};values.round=G.GAME.round;T.status=''
    local ok,err=T.coop_solo_request(kind,values);if not ok then T.error(err)end;return
  end
  if not T.active()or not T.connected()then return end
  T.status=''
  values=values or {};values.run=T.run_id;values.round=G.GAME.round;values.metadata=T.metadata()
  T.request(kind,values)
end
local function title(key)return T.coop_names[key]and T.coop_names[key][de()and 1 or 2]or '?'end
function T.coop_menu()
  local co=state();if not co then return end
  local view,me,ids=T.coop_view(),T.coop_me(),T.coop_ids()
  T.coop_menu_open=true
  local nodes={row({text(words('Gemeinsamer CO-OP Joker','Shared CO-OP Joker'),.5,G.C.GREEN)})}
  local card=co.owned or co.offer
  if card then
    nodes[#nodes+1]=row({text(title(card.key),.5)})
    local key='j_trinity_coop_'..card.key
    local localization=G.localization.descriptions.Joker[key]
    for _,line in ipairs(localization and localization.text or {})do nodes[#nodes+1]=row({text(line:gsub('{[^}]*}',''),.28)})end
  end
  if co.pending then nodes[#nodes+1]=row({text(words('Transaktion wird sicher auf allen PCs abgeschlossen ...','Completing transaction on all clients ...'),.28,G.C.ORANGE)})
  elseif G.STATE==G.STATES.SHOP then
    if co.owned then
      nodes[#nodes+1]=button('trinity_coop_sell',words('Gemeinsam verkaufen: $','Sell together: $')..math.floor(co.owned.share/2)..words(' je Spieler',' per player'),G.C.ORANGE)
      nodes[#nodes+1]=row({text(words('Nach Verkauf bleibt das Kaufrecht verbraucht.','Selling does not restore this run\'s purchase.'),.25,G.C.ORANGE)})
    elseif not co.spent then
      nodes[#nodes+1]=button('trinity_coop_buy',words('Kaufen: $','Buy: $')..co.offer.share..words(' je Spieler',' per player'),G.C.GREEN)
      nodes[#nodes+1]=button('trinity_coop_reroll',words('Team-Reroll: $','Team reroll: $')..co.reroll..words(' je Spieler',' per player'),G.C.RED)
    else nodes[#nodes+1]=row({text(words('Einmaliger Teamkauf dieses Runs bereits verbraucht.','This run\'s one team purchase has been spent.'),.3,G.C.ORANGE)})end
  elseif view.solo_test then
    nodes[#nodes+1]=row({text(words('Partnereffekte brauchen echte Mitspieler.','Partner effects require real teammates.'),.25,G.C.ORANGE)})
  elseif co.owned and co.owned.key=='trader'and view.phase=='BLIND_ACTIVE'then
    if not co.revealed then nodes[#nodes+1]=button('trinity_coop_activate',words('Tauscher aktivieren: Partnerhaende aufdecken','Activate Trader: reveal teammate hands'),G.C.GREEN)
    else
      nodes[#nodes+1]=row({text(words('Noch ','Remaining: ')..(T.coop.max_swaps-co.swaps)..words(' Tausche in dieser Blind',' exchanges this Blind'),.3,G.C.GREEN)})
      local others={};for _,id in ipairs(T.ids())do if id~=T.me then others[#others+1]=id end end
      if not T.coop_partner or not T.members[T.coop_partner]or T.coop_partner==T.me then T.coop_partner=others[1]end
      local who=T.members[T.coop_partner];nodes[#nodes+1]=button('trinity_coop_partner',words('Partner: ','Partner: ')..(who and who.name or '?'))
      nodes[#nodes+1]=row({text(words('Eine eigene Handkarte markieren, dann anbieten.','Select one card in your hand, then offer it.'),.28)})
      nodes[#nodes+1]=button('trinity_coop_pick',words('Markierte Karte zum Tausch anbieten','Offer selected card for exchange'),G.C.GREEN)
      nodes[#nodes+1]=row({text(words('Tausch erfolgt, sobald beide eine Karte anbieten.','Exchange completes when both offer one card.'),.25)})
    end
  end
  if co.action then nodes[#nodes+1]=row({text(words('Gemeinsame Entscheidung: ','Team decision: ')..co.action,.3,G.C.MONEY)})end
  for _,id in ipairs(ids)do
    local p=view.players[id];local member=T.coop_member(id)
    local status=co.votes[id]and words('zugestimmt','approved')or co.picks[id]and words('Karte angeboten','card offered')or words('wartet','waiting')
    nodes[#nodes+1]=row({text((member and member.name or '?')..': $'..number_format(p and p.money or 0)..' / '..status,.25)})
  end
  if co.votes[me]or next(co.picks)then nodes[#nodes+1]=button('trinity_coop_cancel',words('Zusage / Tausch abbrechen','Withdraw consent / cancel exchange'),G.C.ORANGE)end
  if view.solo_test then nodes[#nodes+1]=row({text(words('Solo-Contenttest: ein echter Spieler, keine simulierten Partner.','Solo content test: one real player, no simulated teammates.'),.22,G.C.ORANGE)})end
  if T.status and T.status~=''then
    local msg=T.status
    while #msg>65 do nodes[#nodes+1]=row({text(msg:sub(1,65),.22,G.C.ORANGE)});msg=msg:sub(66)end
    nodes[#nodes+1]=row({text(msg,.22,G.C.ORANGE)})
  end
  nodes[#nodes+1]=row({text(words('Ein gemeinsamer Zusatzslot. Kein normaler Jokerplatz.','One shared extra slot. Personal Joker slots stay separate.'),.25,G.C.UI.TEXT_LIGHT)})
  T.menu_overlay{definition=create_UIBox_generic_options{back_func='exit_overlay_menu',contents=nodes}}
  T.coop_menu_box=G.OVERLAY_MENU;T.coop_menu_signature=nil
end
G.FUNCS.trinity_coop_menu=function()T.status='';T.coop_menu()end
for name,kind in pairs({buy='buy',reroll='reroll',sell='sell'})do
  local action=kind
  G.FUNCS['trinity_coop_'..name]=function()
    local co=state();if co then send('coop_vote',{revision=co.revision,action=action});T.coop_menu()end
  end
end
G.FUNCS.trinity_coop_activate=function()send('coop_activate');T.coop_menu()end
G.FUNCS.trinity_coop_partner=function()
  local others={};for _,id in ipairs(T.ids())do if id~=T.me then others[#others+1]=id end end
  for i,id in ipairs(others)do if id==T.coop_partner then T.coop_partner=others[i%#others+1];break end end;T.coop_menu()
end
G.FUNCS.trinity_coop_pick=function()
  if #G.hand.highlighted~=1 then T.error(words('Genau eine eigene Handkarte markieren.','Select exactly one card from your hand.'));T.coop_menu();return end
  local co=state();local preview=T.previews and T.previews[T.coop_partner];local chosen={}
  if preview and preview.frame.round==G.GAME.round and G.TIMERS.REAL-preview.at<T.preview.stale_after then for _,c in ipairs(preview.frame.hand)do if c.selected and c.uid then chosen[#chosen+1]=c end end end
  if #chosen~=1 then T.error(words('Beide markieren genau eine Karte; kurz auf die Livevorschau warten.','Both select exactly one card; wait briefly for the live preview.'));T.coop_menu();return end
  local item=T.coop_snapshot(G.hand.highlighted[1]);send('coop_pick',{to=T.coop_partner,uid=item.uid,card=item,expected=chosen[1].uid,revision=co.revision});G.FUNCS.exit_overlay_menu()
end
G.FUNCS.trinity_coop_cancel=function()
  local co=state();if not co then return end
  if next(co.picks)then send('coop_pick',{cancel=true,revision=co.revision})else send('coop_vote',{revision=co.revision,action='cancel'})end
  T.coop_menu()
end
local team_menu=T.team_menu
function T.team_menu(new_transfer)
  team_menu(new_transfer)
  -- The always-visible fixed slot opens the same team controls without expanding the old menu.
end
local update=T.ui_update
function T.ui_update()
  update();T.coop_runtime_update()
  local co=state()
  if T.coop_menu_open and G.OVERLAY_MENU~=T.coop_menu_box then T.coop_menu_open=false end
  if T.coop_menu_open and co and G.TIMERS.REAL-(T.coop_menu_at or -10)>.3 then
    T.coop_menu_at=G.TIMERS.REAL
    local parts={tostring(co.revision),tostring(co.action),tostring(co.pending),tostring(co.revealed),tostring(co.swaps),T.status or ''}
    local view=T.coop_view()
    for _,id in ipairs(T.coop_ids())do parts[#parts+1]=tostring(co.votes[id])..tostring(co.picks[id]and co.picks[id].uid)..tostring(view.players[id].money)end
    local signature=table.concat(parts,'|')
    if T.coop_menu_signature and signature~=T.coop_menu_signature then T.coop_menu()end;T.coop_menu_signature=signature
  end
end
