-- Several real game processes on one PC, connected through the LAN transport.
-- Every process owns one seat and clicks the native buttons itself; nothing here
-- invents members, votes or scores. This is a loopback test, not internet proof.
local T=TRINITY
local json=require('json')
local function R()return T.qa.request end
local function write(name,value)T.fs.write(R().output..'/'..name,json.encode(value))end
local function shot(name)
  love.graphics.captureScreenshot(function(data)T.fs.write(R().output..'/'..name..'.png',data:encode('png'):getString())end)
end
local function check(ok,message)assert(ok,message);T.qa.checks=(T.qa.checks or 0)+1 end
local function read(name)
  local f=io.open(R().shared..'/'..name,'rb');if not f then return end
  local s=f:read('*a');f:close();return s~='' and s or nil
end
local function flag(name)
  local f=assert(io.open(R().shared..'/'..name..'-'..R().seat,'wb'));f:write('1');f:close()
end
local function others(name)
  for seat=1,R().seats do if seat~=R().seat and not read(name..'-'..seat)then return false end end
  return true
end
local function go(step)T.qa.step=step;T.qa.clock=0;write('progress.json',{step=step,checks=T.qa.checks,round=G.GAME and G.GAME.round})end
local function mine()return T.view and T.view.players and T.view.players[T.me]end
-- UIElement:click honours disable_button, so a dead button fails the test here.
local function press(e,name)
  check(e and e.config,'Button is missing: '..name)
  check(e.config.button~=nil,'Button has no action: '..name)
  check(not e.disable_button,'Button is dead: '..name)
  -- Vanilla ignores a second click within a tenth of a second.
  check(not e.last_clicked or e.last_clicked+.1<G.TIMERS.REAL,'Test clicked too fast: '..name)
  e:click()
end
local function blind_button(id)
  return G.blind_select_opts[G.GAME.blind_on_deck:lower()]:get_UIE_by_ID(id)
end
local function find_button(e,action)
  if e.config and e.config.button==action then return e end
  for _,c in pairs(e.children or {})do local found=find_button(c,action);if found then return found end end
end
local function skip_button()return find_button(G.blind_select_opts[G.GAME.blind_on_deck:lower()].UIRoot,'skip_blind')end
local function own_vote()
  if not T.view or T.view.phase~='BLIND_SELECT' then return end
  for seat,id in ipairs(T.visual.seats(T.view.players))do if id==T.me then
    for _,vote in ipairs(type(T.view.ballots)=='table' and T.view.ballots or {})do if vote.seat==seat then return vote.action end end
  end end
end
local function playable()
  return G.STATE==G.STATES.SELECTING_HAND and not G.CONTROLLER.locked and G.buttons and #G.hand.cards>=5
    and T.view and T.view.phase=='BLIND_ACTIVE' and not T.view.presentation and not T.pending_action
    and not(T.view.hand_barrier and T.view.hand_barrier.active) and not T.resource_pending()
end
-- What a player really sees while a hand is counted: every text and every wobble
-- on a card, in order. The owner's own screen is the reference for the others.
local seen={}
local function witness(what,card,text)
  local p=T.view and T.view.presentation
  if not p or p.phase~='player'or type(card)~='table'then return end
  local own=T.native_tape and T.local_scoring
  local d=T.native_display;if not own and not(d and d.remote)then return end
  for _,which in ipairs({'play','jokers','hand'})do
    local area=own and G[which]or d[which]
    -- Held cards are hidden: teammates see the bonus over the whole hand.
    if which=='hand'and what=='juice'then return end
    for i,c in ipairs(which=='hand'and not own and {area}or area.cards or {})do if c==card then
      local key=p.volley..'-'..p.seat..(own and '-own'or '-watch'..R().seat)
      seen[key]=seen[key]or {};local list=seen[key]
      -- The owner's cards wobble once more while they are being discarded.
      if own and which=='play'and what=='juice'then
        list.table=math.max(list.table or 0,#area.cards);if #area.cards<list.table then return end
      end
      if which=='hand'and not own and not T.qa.held then T.qa.held=true;shot('watching')end
      -- Saving a picture stalls the game, so only the slower two-player replay does it.
      if R().seats==2 and tostring(text):find('X1.5',1,true)and which=='play'and not T.qa['chain'..key]then T.qa['chain'..key]=true;local name=own and 'chain-own'or 'chain-watched'
        G.E_MANAGER:add_event(Event{trigger='after',timer='REAL',delay=.12,blocking=false,blockable=false,func=function()shot(name);return true end})
      end
      list[#list+1]={what=what..' '..which..(which=='hand'and ''or i)..' '..(text or ''),at=G.TIMERS.REAL}
      return
    end end
  end
end
local function watch_effects()
  local text,juice=attention_text,Moveable.juice_up
  attention_text=function(args)witness('text',args and args.major,type(args.text)=='string'and args.text);return text(args)end
  Moveable.juice_up=function(self,...)witness('juice',self);return juice(self,...)end
end
local function save_effects()
  for key,list in pairs(seen)do
    local f=assert(io.open(R().shared..'/effects-'..key,'wb'));list.table=nil;f:write(json.encode(list));f:close()
  end
  flag('effects')
end
-- One slow frame may show two effects at once, so only a clear drift fails.
local function compare_effects()
  local own,rate=0,T.replay_speed(R().seats)
  for volley=1,8 do for seat=1,R().seats do if seat~=R().seat then
    local raw=read('effects-'..volley..'-'..seat..'-own')
    if raw then
      local mine=seen[volley..'-'..seat..'-watch'..R().seat]or {};local theirs=json.decode(raw);own=own+#theirs
      for i=1,math.max(#theirs,#mine)do
        local a,b=theirs[i],mine[i]
        check(a and b and a.what==b.what,'Effect '..i..' of hand '..volley..'/'..seat..' differs: '..tostring(a and a.what)..' / '..tostring(b and b.what))
        check(math.abs((b.at-mine[1].at)*rate-(a.at-theirs[1].at))<.35,'Effect '..i..' of hand '..volley..'/'..seat..' is out of time')
      end
    end
  end end end
  check(own>10,'No teammate effect was compared');T.qa.effects=own
  -- The Chain pays the next player who did not finish it: seat 3 in the same
  -- group, or seat 1 with the next hand when only two play.
  local lucky=R().seats==2 and 1 or 3;local chain,shown=T.qa.chain,false
  check((R().seat==lucky)==(chain~=nil),'The Chain bonus reached the wrong seat')
  check(not chain or chain.name=='Double Flush'and chain.xmult==1.5,'The Chain bonus has the wrong size')
  for key,list in pairs(seen)do for _,e in ipairs(list)do
    if e.what:find('^text play')and e.what:find(T.chain_name('Double Flush')..' X1.5',1,true)then shown=key:match('%-(%d)%-')==tostring(lucky)end
  end end
  check(shown,'The Chain mult was not visible on the hand')
end
local function play_button()return G.buttons and G.buttons:get_UIE_by_ID('play_button')end
local function cash_button()
  for _,box in ipairs(G.I.UIBOX)do local b=box:get_UIE_by_ID('cash_out_button');if b and b.config.button=='cash_out'then return b end end
end
-- Two players need a second hand to see their Chain pay out.
local blind_amount=get_blind_amount
function get_blind_amount(...)
  local amount=blind_amount(...)
  return T.qa and R().test=='duo_suite'and R().seats==2 and amount*60 or amount
end
function T.duo_qa_update(dt)
  local q=T.qa;if q.step==99 then return end
  q.clock=q.clock+dt;local host=R().seat==1
  if q.clock>(q.step==13 and 45 or 25)then
    error('Timeout in step '..q.step..' status='..tostring(T.status)..' state='..tostring(G.STATE)..' phase='..tostring(T.view and T.view.phase)
      ..' pending='..tostring(T.pending_action and T.pending_action.stage)..' members='..#T.ids()
      ..' overlay='..tostring(G.OVERLAY_MENU~=nil)..' votes='..tostring(T.new_run_votes~=nil)..' recovering='..tostring(T.recovering)..' connected='..tostring(T.connected()))
  end
  if q.step==0 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and G.TIMERS.REAL>3 then
    check(T.STEAMNET.kind=='lan','LAN transport is not active')
    if host then T.create();T.settings.mode='trinity';T.settings.seed='TRINITYQA';T.menu('lobby');go(1)
    else go(2)end
  elseif q.step==1 then
    if T.short_code and not q.published then
      q.published=true;local f=assert(io.open(R().shared..'/code','wb'));f:write(T.short_code);f:close()
    end
    local ready=#T.ids()==R().seats
    for _,m in pairs(T.members)do ready=ready and m.ready and m.connected end
    if ready then T.start();go(4)end
  elseif q.step==2 and q.clock>.5 then
    local code=read('code');if code then T.join_code(code);go(3)end
  elseif q.step==3 then
    if not T.joining and T.members[T.me]and not q.ready_sent then q.ready_sent=true;T.request('ready',{value=true});go(4)end
  elseif q.step==4 and T.in_run and G.STATE==G.STATES.BLIND_SELECT and G.blind_select and not G.CONTROLLER.locked and T.view and T.view.plan and q.clock>1 then
    G.FUNCS.exit_overlay_menu()
    -- Each seat brings one team Joker, so every seat must receive all of them.
    if not q.jokers then
      q.jokers=true
      local key=({'inner_circle','maestro','team_radio','anchor_chain'})[R().seat]
      local c=create_card('Joker',G.jokers,nil,nil,nil,nil,'j_trinity_'..key,'duoqa');c:add_to_deck();G.jokers:emplace(c)
    end
    if host then go(8)else go(5)end
  elseif q.step==5 and q.clock>.5 then press(blind_button('select_blind_button'),'select');go(6)
  elseif q.step==6 and q.clock>.4 and own_vote()=='select'then
    if q.changed then flag('voted');go(9)else press(skip_button(),'skip');go(7)end
  elseif q.step==7 and q.clock>.4 and own_vote()=='skip'then
    q.changed=true;shot('blind-changed');press(blind_button('select_blind_button'),'select again');go(6)
  elseif q.step==8 and others('voted')then
    check(G.STATE==G.STATES.BLIND_SELECT,'Blind started before everyone agreed')
    press(blind_button('select_blind_button'),'select');go(9)
  elseif q.step==9 and playable()and q.clock>1 then
    q.withdrawn=q.withdrawn or 0
    if not q.dressed then
      -- Scoring cards, held cards and Jokers that all have something to show.
      q.dressed=true;watch_effects()
      for i,c in ipairs(G.hand.cards)do
        c:set_base(G.P_CARDS['H_'..c.config.card_key:sub(3)]) -- two Flushes make a Chain
        if i%4==0 then c:set_edition({foil=true},true,true)
        else c:set_ability(G.P_CENTERS[({'m_mult','m_bonus','m_steel'})[i%4]])end
      end
      for _,key in ipairs({'j_joker','j_even_steven','j_odd_todd'})do
        local joker=create_card('Joker',G.jokers,nil,nil,nil,nil,key,'duo');joker:add_to_deck();G.jokers:emplace(joker)
      end
    end
    G.hand:unhighlight_all();for i=1,5 do G.hand:add_to_highlighted(G.hand.cards[i])end
    go(10)
  elseif q.step==10 and q.clock>.4 then
    if host and not q.played and not others('withdrew')then q.clock=.4;q.waits=(q.waits or 0)+dt;check(q.waits<60,'Guests never finished withdrawing');return end
    press(play_button(),'play');check(T.pending_action and T.pending_action.stage=='begin','Play did not lock the hand');go(11)
  elseif q.step==11 then
    local wanted=not host and not q.played and q.withdrawn<3
    if wanted then
      local p=mine()
      if q.clock>.5 and p and p.hand_ready and T.can_withdraw()then
        check(T.play_label.text==T.loc('hand_unready'),'Play is not labelled Withdraw')
        if q.withdrawn==0 then shot('withdraw')end
        press(play_button(),'withdraw');go(12)
      end
    elseif T.view.presentation or T.local_scoring or T.granted then q.played=true;q.hands=(q.hands or 0)+1;go(13)
    elseif not host and not q.told then q.told=true;flag('withdrew')end
  elseif q.step==12 and not T.pending_action then
    local p=mine()
    if p and not p.hand_ready and q.clock>.4 then
      check(#G.hand.highlighted==5,'Withdraw lost the selection')
      G.hand:unhighlight_all();check(#G.hand.highlighted==0,'Hand stayed locked after withdrawing')
      for i=1,5 do G.hand:add_to_highlighted(G.hand.cards[#G.hand.cards+1-i])end
      q.withdrawn=q.withdrawn+1;go(10)
    end
  elseif q.step==13 then
    if T.native_mods and T.native_mods.chain then q.chain=T.native_mods.chain[1]end
    if T.native_mods then q.mods={chips=T.native_mods.chips,mult=T.native_mods.mult,xmult=T.native_mods.xmult}end
    if q.clock>1 and T.view.presentation and not q.watched then q.watched=true;shot('group')end
    if cash_button()then
      check(q.mods and q.mods.xmult==2,'Inner Circle did not reach this seat')
      check(q.mods.mult==5,'Maestro did not reach this seat')
      if R().seats>=3 then check(q.mods.chips==35,'Team Radio did not reach this seat')end
      check(T.view.total>=T.view.target,'Blind ended below its target')
      q.total=T.view.total;q.group_seconds=q.clock;save_effects();go(13.5)
    elseif playable()and q.clock>1 then
      check(T.view.total>0,'Group did not score');go(9)
    end
  elseif q.step==13.5 and others('effects')then compare_effects();go(14)
  elseif q.step==14 and q.clock>1 and cash_button()then G.FUNCS.cash_out(cash_button());go(15)
  elseif q.step==15 and G.STATE==G.STATES.SHOP and G.shop and not G.CONTROLLER.locked and q.clock>2 then
    shot('shop');G.FUNCS.toggle_shop();go(16)
  elseif q.step==16 and G.STATE==G.STATES.BLIND_SELECT and G.blind_select and T.view.plan and T.view.phase=='BLIND_SELECT' and not G.CONTROLLER.locked and q.clock>1 then
    -- Skip for a free Mega Pack. It must open and be usable after a visit to the shop.
    G.blind_select_opts.big:get_UIE_by_ID('tag_container').config.ref_table=Tag('tag_charm',false,'Big')
    check(mine().ready,'This check needs a player who was Ready in the shop')
    press(skip_button(),'skip for a pack');go(16.1)
  elseif q.step==16.1 then
    local button=G.booster_pack and G.pack_cards and G.pack_cards.cards and #G.pack_cards.cards==5 and find_button(G.booster_pack.UIRoot,'skip_booster')
    check(button or q.clock<25,'The Mega Pack from the tag did not open')
    if button and q.clock>1 and not G.CONTROLLER.locked then q.pack_at=q.pack_at or q.clock end
    if q.pack_at and q.clock>q.pack_at+1.5 then
      if not q.pack_shot then q.pack_shot=true;shot('tag-pack');return end
      press(button,'leave the pack');go(16.2)
    end
  elseif q.step==16.2 and G.STATE==G.STATES.BLIND_SELECT and not G.booster_pack and G.blind_select and T.view.plan and T.view.plan.key==T.flow.native_key(G.GAME)and not G.CONTROLLER.locked and q.clock>1 then
    press(blind_button('select_blind_button'),'second Blind');go(17)
  elseif q.step==17 and playable()then
    shot('second-blind');q.old_run=T.run_id
    -- Seat 2 opens the settings while the others have locked a hand.
    if R().seat==2 then G.FUNCS.options();go(17.2)
    else G.hand:unhighlight_all();for i=1,5 do G.hand:add_to_highlighted(G.hand.cards[#G.hand.cards+1-i])end;go(17.1)end
  elseif q.step==17.1 and q.clock>.4 then
    if not q.locked then check(#G.hand.highlighted==5,'Selection failed: '..#G.hand.highlighted..' '..tostring(G.GAME.blind.name));q.locked=true;press(play_button(),'lock before the menu ('..tostring(G.GAME.blind.name)..')');return end
    local name;for id,m in pairs(T.members)do if T.previews[id]and T.previews[id].frame.menu then name=m.name end end
    if q.clock>2 and T.menu_note and name then
      check(T.menu_note.note==T.loc('in_settings',name),'The wrong player is named: '..T.menu_note.note)
      if not q.note_at then q.note_at=q.clock;return end
      if q.clock<q.note_at+.6 then return end
      shot('in-settings');flag('saw-menu');go(17.3)
    end
  elseif q.step==17.2 and q.clock>1 and others('saw-menu')then
    G.FUNCS.exit_overlay_menu();go(17.4)
  elseif q.step==17.3 and q.clock>1 and not T.menu_note then
    check(mine().hand_ready,'The locked hand was lost');press(play_button(),'withdraw after the menu');go(17.4)
  elseif q.step==17.4 and q.clock>1 and playable()and not mine().hand_ready then
    G.hand:unhighlight_all();go(18)
  elseif q.step==18 and q.clock>1 then
    -- An unchanged side panel must not create anything: leftovers slow the game
    -- down more and more the longer a run lasts.
    local function objects()local n=0;for _,list in pairs(G.I)do n=n+#list end;return n end
    T.preview_layout_at=nil;T.preview_ui_update();local before=objects()
    for i=1,200 do T.preview_layout_at=nil;T.preview_ui_update()end
    check(objects()==before,'The idle side panel leaks objects: '..before..' -> '..objects())
    flag('second-ready');go(18.5)
  elseif q.step==18.5 and others('second-ready')and q.clock>.5 then
    -- The guests' question opens by itself; seat 2 refuses the first one.
    if R().seat==1 then G.FUNCS.setup_run({config={id='restart_button'}});G.FUNCS.trinity_new_run_yes();flag('asked');go(19)
    elseif T.new_run_votes and next(T.new_run_votes)and G.OVERLAY_MENU then shot('new-run');flag('asked');go(18.7)end
  elseif q.step==18.7 and others('asked')and q.clock>.5 then
    if R().seat==2 then G.FUNCS.trinity_new_run_no()end;go(19)
  elseif q.step==19 and not T.new_run_votes and q.clock>1.5 then
    check(T.run_id==q.old_run and not T.restarting and T.in_run,'A refusal ended the run')
    check(not G.OVERLAY_MENU,'The refused question stayed open');flag('refused');go(20)
  elseif q.step==20 and others('refused')and q.clock>1 then
    G.FUNCS.setup_run({config={id='restart_button'}});G.FUNCS.trinity_new_run_yes();go(21)
  elseif q.step==21 and T.run_id~=q.old_run and T.in_run and not T.restarting and G.STATE==G.STATES.BLIND_SELECT and G.blind_select
    and T.view and T.view.plan and not G.CONTROLLER.locked and q.clock>2 then
    check(#T.ids()==R().seats and T.connected(),'A player lost the lobby on New Run')
    check(G.GAME.round==0 and #G.jokers.cards==0 and T.view.total==0,'The new run kept old progress')
    shot('new-run-blind');press(blind_button('select_blind_button'),'new run Blind');go(22)
  elseif q.step==22 and playable()then
    check(T.view.round==1,'The new run did not reach its first Blind');shot('new-run-hand')
    q.saved={run=T.run_id,round=G.GAME.round,hands=G.GAME.current_round.hands_left,money=G.GAME.dollars}
    flag('resume');go(22.1)
  elseif q.step==22.1 and others('resume')and q.clock>1 then
    -- Everyone leaves. Then the host resumes and nobody has to do more than join.
    G.FUNCS.go_to_menu();go(22.2)
  elseif q.step==22.2 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and not T.lobby and not G.CONTROLLER.locked and q.clock>2 then
    -- A saved run opens the co-op menu on its Continue tab.
    G.FUNCS.trinity_open_coop();check(T.menu_page=='recovery','The co-op menu hides the saved run');go(22.25)
  elseif q.step==22.25 and q.clock>3 then
    if not q.continue_shot then q.continue_shot=true;shot('continue');return end
    if q.clock<4 then return end
    if host then
      G.FUNCS.trinity_resume();check(T.resuming and T.run_id==q.saved.run,'The host could not resume: '..tostring(T.status));go(22.3)
    elseif R().seat~=2 then G.FUNCS.trinity_resume();check(T.joining,'Resume did not wait for the host: '..tostring(T.status));go(22.5)
    else go(22.4)end
  elseif q.step==22.3 then
    if T.short_code and not q.republished then
      q.republished=true;local f=assert(io.open(R().shared..'/code-resumed','wb'));f:write(T.short_code);f:close()
    end
    local ready=T.short_code~=nil
    for _,m in pairs(T.members)do ready=ready and m.ready and m.connected end
    if ready then shot('resumed-lobby');T.start();go(22.5)end
  elseif q.step==22.4 then
    local code=read('code-resumed');if code then T.join_code(code);go(22.5)end
  elseif q.step==22.5 and T.in_run and not T.loading_resume and playable()and q.clock>1 then
    check(T.run_id==q.saved.run and G.GAME.round==q.saved.round and G.GAME.dollars==q.saved.money,'Resume changed the run')
    check(G.GAME.current_round.hands_left==q.saved.hands and mine().hands==q.saved.hands,'Resume changed the hands')
    check(#T.ids()==R().seats and T.connected(),'A player is missing after Resume')
    shot('resumed');flag('defeat');go(23)
  elseif q.step==23 and others('defeat')and q.clock>1 then
    -- The native defeat screen, then its own New Run button on every seat.
    q.old_run=T.run_id;G.STATE=G.STATES.GAME_OVER;G.STATE_COMPLETE=false;go(24)
  elseif q.step==24 and G.OVERLAY_MENU and q.clock>4 then
    if R().seat==1 then shot('defeat');G.FUNCS.notify_then_setup_run({config={id='from_game_over'}});G.FUNCS.trinity_new_run_yes();go(25)
    elseif T.new_run_votes and next(T.new_run_votes)then shot('defeat-vote');G.FUNCS.trinity_new_run_yes();go(25)end
  elseif q.step==25 and T.run_id~=q.old_run and T.in_run and not T.restarting and G.STATE==G.STATES.BLIND_SELECT and G.blind_select
    and T.view and T.view.plan and not G.CONTROLLER.locked and q.clock>2 then
    check(#T.ids()==R().seats and T.connected()and G.GAME.round==0,'Defeat did not lead to a shared new run')
    write('duo.json',{ok=true,new_run=true,seat=R().seat,seats=R().seats,checks=q.checks,withdrawn=q.withdrawn,hands=q.hands,first_total=q.total,group_seconds=q.group_seconds,
      mods=q.mods,transport='lan-loopback',processes=R().seats})
    go(99)
  end
end
