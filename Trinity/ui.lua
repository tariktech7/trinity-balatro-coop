local T=TRINITY
function T.loc(key) return localize('trinity_'..key) end
local function text(s,scale,c) return {n=G.UIT.T,config={text=tostring(s),scale=scale or 0.4,colour=c or G.C.WHITE,shadow=true}} end
local function row(nodes) return {n=G.UIT.R,config={align='cm',padding=0.08},nodes=nodes} end
local function btn(fn,label,c) return UIBox_button({button=fn,label={label},minw=4.6,minh=0.55,scale=0.35,colour=c or G.C.BLUE}) end
local function stake_name(n) return localize{type='name_text',set='Stake',key=G.P_CENTER_POOLS.Stake[n].key} end
local function item_name(item) return item and localize{type='name_text',set=item.set,key=item.key} or '-' end
local function lines(s,width)
  local utf8=require('utf8');local out,current={},''
  for word in tostring(s):gmatch('%S+') do
    while utf8.len(word)>width do
      if current~='' then out[#out+1]=current;current='' end
      local offset=utf8.offset(word,width+1);out[#out+1]=word:sub(1,offset-1);word=word:sub(offset)
    end
    if utf8.len(current)+utf8.len(word)+1>width and current~='' then out[#out+1]=current;current='' end
    current=current=='' and word or current..' '..word
  end
  if current~='' then out[#out+1]=current end;return out
end
local function menu_signature()
  local parts={T.lobby or '',T.status or ''}
  for _,k in ipairs({'mode','deck','stake','seed'}) do parts[#parts+1]=tostring(T.settings and T.settings[k]) end
  for _,id in ipairs(T.ids()) do local m=T.members[id];parts[#parts+1]=id..tostring(m.ready)..tostring(m.connected) end
  for id in pairs(T.invites) do parts[#parts+1]='invite:'..id end
  table.sort(parts);return table.concat(parts,'|')
end
function T.menu()
  local mode=T.settings and T.settings.mode or 'classic'
  local nodes={row({text('TRINITY — '..T.loc('mode_'..mode),0.6)}),row({text(T.loc('development'),0.3,G.C.ORANGE)})}
  local steam=T.STEAMNET.available()
  if not steam then
    nodes[#nodes+1]=row({text(T.loc('steam_required'),0.35)})
  elseif not T.lobby then
    nodes[#nodes+1]=btn('trinity_create',T.loc('create'))
    local checkpoint=T.fs.getInfo(T.storage.path())
    if checkpoint then nodes[#nodes+1]=btn('trinity_resume',T.loc('resume')) end
    if T.fs.getInfo(T.storage.path()..'.bak') then nodes[#nodes+1]=btn('trinity_resume_previous',T.loc('resume_previous')) end
    local german=G.SETTINGS.language=='de'
    nodes[#nodes+1]=btn('trinity_test_joker',T.loc('test_joker')..': '..T.catalog[T.test_joker or 1][german and 3 or 2])
    nodes[#nodes+1]=btn('trinity_test_blind',T.loc('test_blind')..': '..(T.test_blind and T.blind_catalog[T.test_blind][german and 'de' or 'name'] or '-'))
    nodes[#nodes+1]=btn('trinity_solo_content',T.loc('solo_content'),G.C.ORANGE)
    local invite_ids={};for id in pairs(T.invites) do invite_ids[#invite_ids+1]=id end;table.sort(invite_ids)
    for _,id in ipairs(invite_ids) do
      local invitation=T.invites[id];local fn='trinity_accept_'..id
      G.FUNCS[fn]=function() T.join(id,invitation.token);T.menu() end
      nodes[#nodes+1]=btn(fn,T.loc('accept')..' '..invitation.name,G.C.GREEN)
    end
  else
    local connected=T.preview.count(T.members)
    nodes[#nodes+1]=row({text(T.loc('lobby')..' '..connected..'/4 / v'..T.version..' / '..T.fingerprint():sub(1,12),.28,G.C.UI.TEXT_LIGHT)})
    for _,id in ipairs(T.ids()) do
      local m=T.members[id]
      nodes[#nodes+1]=row({text(m.name..(id==T.host and ' [Host]' or '')..' — '..(m.connected and (m.ready and T.loc('ready') or T.loc('not_ready')) or T.loc('recovering')),0.35)})
    end
    local settings=T.settings or {mode='classic',deck='b_red',stake=1}
    nodes[#nodes+1]=row({text(T.loc('mode_'..settings.mode)..' / '..localize{type='name_text',set='Back',key=settings.deck}..' / '..stake_name(settings.stake),0.3,G.C.UI.TEXT_LIGHT)})
    if not T.in_run then
      if T.is_host() then
        nodes[#nodes+1]=btn('trinity_settings',T.loc('run_settings'))
        nodes[#nodes+1]=btn('trinity_invite',T.loc('invite'),G.C.PURPLE)
        local shown=0
        for _,f in ipairs(T.STEAMNET.friends_in_game()) do
          if not T.members[f.id] then
            shown=shown+1
            local fn='trinity_invite_'..f.id
            G.FUNCS[fn]=function() T.send(f.id,'invite',{token=T.lobby});T.status=T.loc('invite_sent');T.menu() end
            nodes[#nodes+1]=btn(fn,T.loc('invite')..': '..f.name)
            if shown>=3 then break end
          end
        end
        if #T.ids()>=2 then nodes[#nodes+1]=btn('trinity_start',T.loc('start'),G.C.GREEN) end
      else nodes[#nodes+1]=btn('trinity_ready',T.loc('toggle_ready'),G.C.GREEN) end
    end
    nodes[#nodes+1]=btn('trinity_leave',T.loc('leave'),G.C.RED)
  end
  nodes[#nodes+1]=btn('trinity_rules',T.loc('rules_title'))
  if T.status~='' then
    -- Native text nodes do not wrap automatically. Keep lines bounded.
    for _,s in ipairs(lines(T.status,68)) do nodes[#nodes+1]=row({text(s,0.28,G.C.ORANGE)}) end
  end
  G.FUNCS.overlay_menu({definition=create_UIBox_generic_options({back_func='exit_overlay_menu',contents=nodes})})
  T.menu_open=true;T.menu_refresh=G.TIMERS.REAL
  T.menu_box=G.OVERLAY_MENU;T.menu_signature=menu_signature()
end
G.FUNCS.trinity_menu=function() T.menu() end
G.FUNCS.trinity_create=function() T.create();T.menu() end
G.FUNCS.trinity_resume=function() T.restore_checkpoint();T.menu() end
G.FUNCS.trinity_resume_previous=function() T.restore_checkpoint(true);T.menu() end
G.FUNCS.trinity_test_joker=function() T.test_joker=(T.test_joker or 1)%#T.catalog+1;T.menu() end
G.FUNCS.trinity_test_blind=function() T.test_blind=(T.test_blind or 0)+1;if T.test_blind>#T.blind_catalog then T.test_blind=nil end;T.menu() end
G.FUNCS.trinity_solo_content=function()
  T.profile_before=copy_table(G.PROFILES);T.discovery_before={}
  for key,c in pairs(G.P_CENTERS) do T.discovery_before[key]={discovered=c.discovered,unlocked=c.unlocked,alerted=c.alerted} end
  G.FUNCS.exit_overlay_menu();T.solo_start=true
  G.GAME.viewed_back=Back(G.P_CENTERS.b_red)
  G.FUNCS.start_run(nil,{stake=1,seed='TRINITYT'})
end
function T.settings_menu()
  local s=T.settings
  local nodes={row({text(T.loc('run_settings'),.5)}),
    btn('trinity_mode',T.loc('mode')..': '..T.loc('mode_'..s.mode)),
    btn('trinity_deck',T.loc('deck')..': '..localize{type='name_text',set='Back',key=s.deck}),btn('trinity_stake',T.loc('stake')..': '..stake_name(s.stake)),
    row({create_text_input({w=4,max_length=8,prompt_text='Seed',ref_table=s,ref_value='seed'})})}
  G.FUNCS.overlay_menu({definition=create_UIBox_generic_options({back_func='trinity_menu',contents=nodes})})
end
G.FUNCS.trinity_settings=function() T.settings_menu() end
G.FUNCS.trinity_mode=function()
  local modes={'classic','trinity','hardcore','endless','quick'};local i=1
  for k,v in ipairs(modes) do if v==T.settings.mode then i=k%#modes+1;break end end
  T.settings.mode=modes[i];T.publish();T.settings_menu()
end
G.FUNCS.trinity_stake=function() T.settings.stake=T.settings.stake%8+1;T.publish();T.settings_menu() end
G.FUNCS.trinity_deck=function()
  local decks={};for _,b in ipairs(G.P_CENTER_POOLS.Back) do if not b.mod and b.unlocked then decks[#decks+1]=b.key end end
  table.sort(decks);local i=1;for k,v in ipairs(decks) do if v==T.settings.deck then i=k%#decks+1;break end end
  T.settings.deck=decks[i] or 'b_red';T.publish();T.settings_menu()
end
function T.offer(kind)
  if not T.active() or not T.connected() or G.CONTROLLER.locked or T.pending_action or T.resource_pending() or not T.recipient then return end
  T.offer_serial=math.max(T.offer_serial or 0,G.GAME.trinity_offer_serial or 0)+1;T.waiting_offer=true
  G.GAME.trinity_offer_serial=T.offer_serial
  local data={run=T.run_id,id=tostring(G.GAME.round)..'-'..T.offer_serial,to=T.recipient,kind=kind,amount=T.gift_amount or 1,metadata=T.metadata()}
  local items=kind=='delivery' and data.metadata.pack_items or data.metadata.items
  if kind=='consumable' or kind=='delivery' then local i=kind=='delivery' and 1 or T.gift_item or 1;data.uid=items[i] and items[i].uid end
  T.request('offer',data)
end
function T.team_menu(new_transfer)
  local ids=T.ids();local others={};for _,id in ipairs(ids) do if id~=T.me then others[#others+1]=id end end
  if not T.recipient or not T.members[T.recipient] or T.recipient==T.me then T.recipient=others[1] end
  local nodes={row({text(T.loc('team_actions'),.5)})}
  nodes[#nodes+1]=btn('trinity_preview_toggle',T.loc(T.preview_hidden and 'preview_show' or 'preview_hide'))
  if new_transfer then
  nodes[#nodes+1]=btn('trinity_target',T.loc('recipient')..': '..tostring(T.recipient and T.members[T.recipient].name or '-'))
  nodes[#nodes+1]=btn('trinity_amount','$'..tostring(T.gift_amount or 1))
  nodes[#nodes+1]=btn('trinity_gift_money',T.loc('gift_money'))
  nodes[#nodes+1]=btn('trinity_gift_hand',T.loc('give_hand'))
  local items=T.metadata().items
  if (T.gift_item or 1)>#items then T.gift_item=1 end
  nodes[#nodes+1]=btn('trinity_item',T.loc('consumable')..': '..item_name(items[T.gift_item or 1]))
  if #items>0 then nodes[#nodes+1]=btn('trinity_gift_card',T.loc('send_card')) end
  if #SMODS.find_card('j_trinity_sponsor')>0 then nodes[#nodes+1]=btn('trinity_sponsor',T.loc('sponsor')) end
  if G.pack_cards and #T.metadata().pack_items>0 and #SMODS.find_card('j_trinity_lucky_delivery')>0 then nodes[#nodes+1]=btn('trinity_delivery',T.loc('delivery')) end
  else
  nodes[#nodes+1]=btn('trinity_new_transfer',T.loc('new_transfer'))
  nodes[#nodes+1]=btn('trinity_rules',T.loc('rules_title'))
  local offers={};for id in pairs(T.view and T.view.offers or {}) do offers[#offers+1]=id end;table.sort(offers)
  local relevant={};for _,id in ipairs(offers) do local o=T.view.offers[id];if o.to==T.me or o.from==T.me then relevant[#relevant+1]=id end end
  if #relevant>1 then nodes[#nodes+1]=btn('trinity_next_offer',T.loc('next_offer')..' ('..#relevant..')') end
  local selected=relevant[(T.offer_page or 0)%math.max(1,#relevant)+1]
  for _,id in ipairs(offers) do local o=T.view.offers[id]
    if id==selected then
      nodes[#nodes+1]=row({text(T.loc('transfer_'..o.kind)..' '..(o.amount or item_name(o.item))..' / '..T.members[o.from].name,0.3)})
      local cancel='trinity_cancel_'..#nodes;G.FUNCS[cancel]=function() T.waiting_transfer=id;T.request('resolve_offer',{run=T.run_id,id=id,accept=false});G.FUNCS.exit_overlay_menu() end
      nodes[#nodes+1]=btn(cancel,T.loc('cancel'),G.C.RED)
      if o.to==T.me then
        local accept='trinity_accept_trade_'..#nodes;G.FUNCS[accept]=function()
          if o.item and #G.consumeables.cards>=G.consumeables.config.card_limit and not (o.item.edition and o.item.edition.negative) then T.error('No free consumable slot');return end
          T.waiting_transfer=id;T.request('resolve_offer',{run=T.run_id,id=id,accept=true});G.FUNCS.exit_overlay_menu()
        end
        nodes[#nodes+1]=btn(accept,T.loc('accept_trade'),G.C.GREEN)
      end
    end
  end
  end
  if T.status~='' then nodes[#nodes+1]=row({text(lines(T.status,65)[1] or '',.28,G.C.ORANGE)}) end
  G.FUNCS.overlay_menu({definition=create_UIBox_generic_options({back_func=new_transfer and 'trinity_team' or 'exit_overlay_menu',contents=nodes})})
end
G.FUNCS.trinity_team=function() T.team_menu() end
G.FUNCS.trinity_preview_toggle=function() T.preview_hidden=not T.preview_hidden;T.team_menu() end
G.FUNCS.trinity_new_transfer=function() T.team_menu(true) end
G.FUNCS.trinity_next_offer=function() T.offer_page=(T.offer_page or 0)+1;T.team_menu() end
G.FUNCS.trinity_target=function()
  local ids={};for _,id in ipairs(T.ids()) do if id~=T.me then ids[#ids+1]=id end end
  local i=1;for k,id in ipairs(ids) do if id==T.recipient then i=k%#ids+1 end end;T.recipient=ids[i];T.team_menu(true)
end
G.FUNCS.trinity_amount=function() T.gift_amount=(T.gift_amount or 1)%5+1;T.team_menu(true) end
G.FUNCS.trinity_item=function() local n=#T.metadata().items;if n>0 then T.gift_item=(T.gift_item or 1)%n+1 end;T.team_menu(true) end
function T.rules_menu()
  local index=(T.rule_page or 0)%#T.sy.chains+1;local ch=T.sy.chains[index]
  local nodes={row({text(T.loc('rules_title'),.5)})}
  for _,line in ipairs(lines(T.loc('chain_rules'),66)) do nodes[#nodes+1]=row({text(line,.3)}) end
  nodes[#nodes+1]=row({text(index..'/16: '..ch.name,.45,G.C.UI.TEXT_LIGHT)})
  local category=ch.a and (localize(ch.a,'poker_hands')..' + '..localize(ch.b,'poker_hands')) or T.loc('trinity_combo')
  for _,line in ipairs(lines(category,55)) do nodes[#nodes+1]=row({text(line,.35)}) end
  local reward=ch.money and T.loc('chain_money') or ch.discard and T.loc('chain_discard') or ch.reroll and T.loc('chain_reroll') or ch.fixed and T.loc('chain_fixed') or '+'..math.floor(ch.pct*100)..'% '..T.loc('chain_pct')
  for _,line in ipairs(lines(reward,60)) do nodes[#nodes+1]=row({text(line,.35,G.C.MONEY)}) end
  nodes[#nodes+1]=btn('trinity_rule_next',T.loc('next_chain'))
  G.FUNCS.overlay_menu({definition=create_UIBox_generic_options({back_func=T.active() and 'trinity_team' or 'trinity_menu',contents=nodes})})
end
G.FUNCS.trinity_rules=function() T.rules_menu() end
G.FUNCS.trinity_rule_next=function() T.rule_page=(T.rule_page or 0)+1;T.rules_menu() end
for _,name in ipairs({'create_UIBox_win','create_UIBox_game_over'}) do
  local original=_G[name]
  _G[name]=function(...)
    local box=original(...)
    if T.active() and T.view then
      local s=T.view
      local column=box.nodes and box.nodes[1] and box.nodes[1].nodes and box.nodes[1].nodes[2]
      if column and column.nodes then column.nodes[#column.nodes+1]=row({text('TRINITY: '..tostring(s.clears or 0)..' '..T.loc('clears')..' / '..T.loc('best_team')..' '..number_format(s.best_team_total or s.total),.25,G.C.CHIPS)}) end
    end
    return box
  end
end
for fn,kind in pairs({trinity_gift_money='money',trinity_gift_hand='hand',trinity_gift_card='consumable',trinity_sponsor='sponsor',trinity_delivery='delivery'}) do
  G.FUNCS[fn]=function() T.offer(kind);G.FUNCS.exit_overlay_menu() end
end
G.FUNCS.trinity_ready=function()
  local m=T.members[T.me];T.request('ready',{value=not (m and m.ready)});T.menu()
end
G.FUNCS.trinity_start=function() T.start();if not T.pending_run then T.menu() end end
G.FUNCS.trinity_invite=function()
  if not T.STEAMNET.invite_dialog('+trinity_join '..T.me..' '..T.lobby) then T.error(T.loc('overlay_error')) end
end
G.FUNCS.trinity_leave=function()
  if T.active() then save_run();G.FUNCS.go_to_menu();return end
  T.leave();T.menu()
end
local main_menu=create_UIBox_main_menu_buttons
function create_UIBox_main_menu_buttons(...)
  local box=main_menu(...)
  table.insert(box.nodes[1].nodes,{n=G.UIT.R,config={align='cm',padding=0.12},nodes={
    UIBox_button({button='trinity_menu',label={'Co-op'},minw=3.6,minh=0.6,scale=0.45,colour=G.C.GREEN})}})
  return box
end
local function hud_remove()
  if T.hud then T.hud:remove();T.hud=nil end
end
function T.ui_update()
  if T.menu_open and G.OVERLAY_MENU==T.menu_box and G.TIMERS.REAL-(T.menu_refresh or 0)>0.25
    and T.menu_signature~=menu_signature() then T.menu() end
  if not T.active() then hud_remove();return end
  if G.STATE==G.STATES.SHOP and G.shop then
    local b=G.shop:get_UIE_by_ID('next_round_button')
    if b then b.config.one_press=false;b.config.button='toggle_shop' end
    if G.GAME.trinity_shop_tax then
      for _,area in ipairs({G.shop_jokers,G.shop_booster,G.shop_vouchers}) do for _,c in ipairs(area and area.cards or {}) do if not c.trinity_tax then c:set_cost() end end end
    end
  end
  if G.TIMERS.REAL-(T.hud_at or -10)<0.5 then return end
  T.hud_at=G.TIMERS.REAL;hud_remove()
  local connected=T.preview.count(T.members)
  local rows={row({text('TRINITY '..connected..'/4 / '..T.loc('team_chips')..': '..number_format(T.view and T.view.total or 0)..' / '..number_format(T.view and T.view.target or 0),0.28,G.C.CHIPS)})}
  for _,id in ipairs(T.ids()) do
    local m=T.members[id];local p=T.view and T.view.players[id]
    local status=not m.connected and T.loc('recovering') or p and ((p.hands or 0)..' '..T.loc('hands')..' / '..(p.discards or 0)..' D / '..number_format(p.total or 0)..' + '..number_format(p.bonus or 0)..(p.category and ' / '..localize(p.category,'poker_hands') or '')) or '...'
    if m.ping then status=status..' / '..m.ping..'ms' end
    rows[#rows+1]=row({text(m.name..': '..status,0.25)})
  end
  if T.status~='' then rows[#rows+1]=row({text(lines(T.status,75)[1] or '',0.22,G.C.ORANGE)}) end
  if T.view and T.view.sy and T.view.sy.last_chain then rows[#rows+1]=row({text('Chain: '..T.view.sy.last_chain,.25,G.C.PURPLE)}) end
  rows[#rows+1]=row({UIBox_button({button='trinity_team',label={T.loc('team_actions')},minw=2,minh=.4,scale=.3,colour=G.C.BLUE})})
  T.hud=UIBox({definition={n=G.UIT.ROOT,config={align='cm',colour=G.C.BLACK,r=0.1,padding=0.05},nodes=rows},
    config={align='tr',offset={x=-0.1,y=0.1},major=G.ROOM_ATTACH,bond='Weak'}})
end
local update=Game.update
function Game:update(dt)
  update(self,dt)
  T.session_update();T.gameplay_update();T.ui_update();T.preview_ui_update(T.qa and T.qa.fixture);T.qa_update(dt)
end
