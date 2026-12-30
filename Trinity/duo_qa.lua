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
-- The voter's circle must sit on the button that was chosen, and only there.
local function voted_on(action,count)
  local mine;for seat,id in ipairs(T.visual.seats(T.view.players))do if id==T.me then mine=seat end end
  local other=T.vote_badges[action=='skip'and 'select'or 'skip'];local mark=T.vote_badges[action]
  check(mark and not mark.REMOVED,'No vote circle on '..action)
  if count then local n=0;for _ in pairs(mark.seats)do n=n+1 end;check(n==count,'Wrong number of vote circles')
  else check(mark.seats[mine],'Own vote circle is missing')end
  check(not(other and other.seats[mine]),'The old vote circle stayed')
end
local function playable()
  return G.STATE==G.STATES.SELECTING_HAND and not G.CONTROLLER.locked and G.buttons and #G.hand.cards>=5
    and T.view and T.view.phase=='BLIND_ACTIVE' and not T.view.presentation and not T.pending_action
    and not(T.view.hand_barrier and T.view.hand_barrier.active) and not T.resource_pending()
end
-- What a player really sees while a hand is counted: every text and every wobble
-- on a card, in order. The owner's own screen is the reference for the others.
local seen,pointing={},false
local function witness(what,card,text)
  local p=T.view and T.view.presentation
  if pointing or not p or p.phase~='player'or type(card)~='table'then return end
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
      -- Limit screenshots to the two-player run so captures do not stall larger groups.
      if R().seats==2 and tostring(text):find('X1.5',1,true)and which=='play'and not T.qa['chain'..key]then T.qa['chain'..key]=true;local name=own and 'chain-own'or 'chain-watched'
        G.E_MANAGER:add_event(Event{trigger='after',timer='REAL',delay=.12,blocking=false,blockable=false,func=function()shot(name);return true end})
      end
      list[#list+1]={what=what..' '..which..(which=='hand'and ''or i)..' '..(text or ''),at=G.TIMERS.REAL}
      return
    end end
  end
end
local pointer={x=-100,y=-100}
local function watch_effects()
  local text,juice=attention_text,Moveable.juice_up
  attention_text=function(args)witness('text',args and args.major,type(args.text)=='string'and args.text);return text(args)end
  -- The real mouse may rest on a Joker in a test window. Its wobble is no
  -- effect, so the game never learns where the pointer is.
  love.mouse.getPosition=function()return pointer.x,pointer.y end
  local hover=Card.hover;function Card:hover(...)pointing=true;hover(self,...);pointing=false end
  Moveable.juice_up=function(self,...)witness('juice',self);return juice(self,...)end
end
-- Everything else a counted hand consists of: sounds, the score field and its
-- pulses, with the real time it happened.
local stage,field={},{}
local function log_stage(what)
  local p=T.view and T.view.presentation
  if pointing or not p or p.phase~='player'then return end
  local own=T.native_tape and T.local_scoring;local d=T.native_display
  if not own and not(d and d.remote)then return end
  local key=p.volley..'-'..p.seat..(own and '-own'or '-watch'..R().seat)
  stage[key]=stage[key]or {};local list=stage[key]
  list[#list+1]={what=what,at=G.TIMERS.REAL}
end
local function watch_stage()
  local sound,juice,pulse=play_sound,UIElement.juice_up,DynaText.pulse
  play_sound=function(name,pitch,volume)log_stage(('sound %s %.2f'):format(name,pitch or 1));return sound(name,pitch,volume)end
  local function part(object)
    for name,box in pairs(G.hand_text_area or {})do if box==object or type(box)=='table'and box.config and box.config.object==object then return name end end
  end
  UIElement.juice_up=function(self,...)local name=part(self);if name then log_stage('juice '..name)end;return juice(self,...)end
  DynaText.pulse=function(self,...)local name=part(self);if name then log_stage('pulse '..name)end;return pulse(self,...)end
end
local function poll_stage()
  local hud=G.GAME.current_round.current_hand
  for _,name in ipairs({'handname','hand_level','chips','mult','chip_total'})do
    local value=tostring(hud[name]);if field[name]~=value then field[name]=value;log_stage(name..' = '..value)end
  end
end
local function save_effects()
  for key,list in pairs(stage)do
    local f=assert(io.open(R().shared..'/stage-'..key,'wb'));f:write(json.encode(list));f:close()
  end
  for key,list in pairs(seen)do
    local f=assert(io.open(R().shared..'/effects-'..key,'wb'));list.table=nil;f:write(json.encode(list));f:close()
  end
  flag('effects')
end
-- One slow frame may show two effects at once, so only a clear drift fails.
local function compare_effects()
  local own=0
  for volley=1,8 do for seat=1,R().seats do if seat~=R().seat then
    local raw=read('effects-'..volley..'-'..seat..'-own')
    if raw then
      local mine=seen[volley..'-'..seat..'-watch'..R().seat]or {};local theirs=json.decode(raw);own=own+#theirs
      for i=1,math.max(#theirs,#mine)do
        local a,b=theirs[i],mine[i]
        check(a and b and a.what==b.what,'Effect '..i..' of hand '..volley..'/'..seat..' differs: '..tostring(a and a.what)..' / '..tostring(b and b.what))
        check(math.abs((b.at-mine[1].at)-(a.at-theirs[1].at))<.2,'Effect '..i..' of hand '..volley..'/'..seat..' is out of time')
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
-- The words a player reads on a Joker, exactly as the native popup gets them.
local function popup_words(card)
  local words={}
  local function walk(node)
    if type(node)~='table'then return end
    local c=node.config
    if c and c.text then words[#words+1]=tostring(c.text)end
    local object=c and c.object
    for _,s in ipairs(object and object.config and type(object.config.string)=='table'and object.config.string or {})do words[#words+1]=tostring(type(s)=='table'and s.string or s)end
    for _,child in ipairs(node.nodes or node)do walk(child)end
  end
  walk(card.ability_UIBox_table.main)
  return (table.concat(words):gsub('%s+',' '))
end
-- A pointer of our own instead of the real mouse; everything after it is native.
local told,wanted={},{}
local function note_own_jokers()
  local growing;for _,c in ipairs(G.jokers.cards)do if c.config.center.key=='j_green_joker'then growing=c.ability.mult end end
  if not growing or told.mult==growing then return end
  told.mult=growing;told.list=told.list or {}
  for _,c in ipairs(G.jokers.cards)do
    c.ability_UIBox_table=c:generate_UIBox_ability_table()
    told.list[#told.list+1]={key=c.config.center.key,words=popup_words(c)}
  end
  local f=assert(io.open(R().shared..'/jokers-'..R().seat,'wb'));f:write(json.encode(told.list));f:close()
end
local function point_at_jokers()
  note_own_jokers()
  local d=T.native_display;pointer.x,pointer.y=-100,-100
  if pointer.card and(not d or not d.remote or pointer.display~=d)then
    check(pointer.card.REMOVED or not pointer.card.children.h_popup,'A Joker popup outlived its hand');pointer.card=nil
  end
  if not d or not d.remote or d.hold or G.TIMERS.REAL-d.at<.5 then return end
  local p=T.view and T.view.presentation;if not p or p.phase~='player'then return end
  if pointer.display~=d then pointer.display=d;pointer.index=1;pointer.since=G.TIMERS.REAL end
  local c=d.jokers.cards[pointer.index];if not c then return end
  local unit=G.TILESCALE*G.TILESIZE
  pointer.x=(c.VT.x+c.VT.w/2+G.ROOM.T.x)*unit;pointer.y=(c.VT.y+c.VT.h/2+G.ROOM.T.y)*unit
  if c.children.h_popup and G.TIMERS.REAL-pointer.since>.25 then
    pointer.card=c
    local key=c.config.center.key
    wanted[#wanted+1]={seat=p.seat,key=key,words=popup_words(c)}
    check(not c.states.click.can and not c.states.drag.can,'A teammate Joker can be clicked')
    check((c.ability.eternal==true)==(key=='j_green_joker'),'A sticker is missing or wrong')
    if (key=='j_green_joker'or key=='j_todo_list'or key:find('trinity'))and not T.qa['popup'..key]then T.qa['popup'..key]=true;shot('popup-'..key)end
    pointer.index=pointer.index+1;pointer.since=G.TIMERS.REAL
  end
end
local function compare_jokers()
  local kinds={}
  for _,w in ipairs(wanted)do
    local match=false
    for _,own in ipairs(json.decode(assert(read('jokers-'..w.seat))))do if own.key==w.key and own.words==w.words then match=true end end
    check(match,'Seat '..w.seat..' '..w.key..' reads differently here: '..w.words)
    kinds[w.key]=true
  end
  local n=0;for _ in pairs(kinds)do n=n+1 end
  check(kinds.j_green_joker and kinds.j_todo_list and n>=4,'Too few teammate Jokers were pointed at: '..#wanted)
  T.qa.pointed=#wanted
end
local function play_button()return G.buttons and G.buttons:get_UIE_by_ID('play_button')end
local function settings_peer()
  local id=T.view and T.visual.seats(T.view.players)[2]
  local preview=id and T.previews and T.previews[id]
  return id,preview and G.TIMERS.REAL-preview.at<=T.preview.stale_after and preview.frame or nil
end
local function hand_button_details()
  local b=play_button();local blind=G.GAME.blind;local view=T.view;local own=mine()
  local id=settings_peer();local peer=id and view.players[id]
  local probe={config={}}
  if b and G.hand and blind then G.FUNCS.can_play(probe)end
  return ' play='..tostring(b and b.config.button)..' play_probe='..tostring(probe.config.button)
    ..' highlighted='..tostring(G.hand and #G.hand.highlighted)
    ..' block_play='..tostring(blind and blind.block_play)..' play_limit='..tostring(G.GAME.starting_params.play_limit)
    ..' round='..tostring(G.GAME.round)..' view_round='..tostring(view and view.round)
    ..' entered='..tostring(own and own.entered)..' peer_entered='..tostring(peer and peer.entered)
    ..' presentation='..tostring(view and view.presentation~=nil)..' resource='..tostring(T.resource_pending())
    ..' barrier_active='..tostring(view and view.hand_barrier and view.hand_barrier.active)
end
local function cash_button()
  for _,box in ipairs(G.I.UIBOX)do local b=box:get_UIE_by_ID('cash_out_button');if b and b.config.button=='cash_out'then return b end end
end
-- Two players need a second hand to see their Chain pay out, and the settings
-- check in the second Blind must not end it with its first hand.
local blind_amount=get_blind_amount
function get_blind_amount(...)
  local amount=blind_amount(...)
  return T.qa and R().test=='duo_suite'and (R().seats==2 or G.GAME.round>=1 and T.qa.step>=16) and amount*(R().seats==2 and 90 or 60) or amount
end
function T.duo_qa_update(dt)
  local q=T.qa;if q.step~=13 then pointer.x,pointer.y=-100,-100 end
  if q.step==99 then return end
  q.clock=q.clock+dt;local host=R().seat==1
  if q.clock>((q.step==13 or q.step==17.5) and 75 or q.step>17 and q.step<19 and 75 or 25)then
    error('Timeout in step '..q.step..' status='..tostring(T.status)..' state='..tostring(G.STATE)..' phase='..tostring(T.view and T.view.phase)
      ..' pending='..tostring(T.pending_action and T.pending_action.stage)..' members='..#T.ids()
      ..' overlay='..tostring(G.OVERLAY_MENU~=nil)..' votes='..tostring(T.new_run_votes~=nil)..' recovering='..tostring(T.recovering)..' connected='..tostring(T.connected())
      ..(q.step>=17 and q.step<18 and hand_button_details() or ''))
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
    voted_on('skip');q.changed=true;shot('blind-changed');press(blind_button('select_blind_button'),'select again');go(6)
  elseif q.step==8 and others('voted')then
    if not q.votes_at then q.votes_at=q.clock end
    if q.clock-q.votes_at<1 then return end
    voted_on('select',R().seats-1);shot('votes')
    check(G.STATE==G.STATES.BLIND_SELECT,'Blind started before everyone agreed')
    press(blind_button('select_blind_button'),'select');go(9)
  elseif q.step==9 and playable()and q.clock>1 then
    q.withdrawn=q.withdrawn or 0
    if not q.dressed then
      -- Scoring cards, held cards and Jokers that all have something to show.
      q.dressed=true;watch_effects();watch_stage()
      for i,c in ipairs(G.hand.cards)do
        c:set_base(G.P_CARDS['H_'..c.config.card_key:sub(3)]) -- two Flushes make a Chain
        if i%4==0 then c:set_edition({foil=true},true,true)
        else c:set_ability(G.P_CENTERS[({'m_mult','m_bonus','m_steel'})[i%4]])end
      end
      for _,key in ipairs({'j_joker','j_even_steven','j_odd_todd'})do
        local joker=create_card('Joker',G.jokers,nil,nil,nil,nil,key,'duo');joker:add_to_deck();G.jokers:emplace(joker)
      end
      -- Two Jokers whose text only their owner knows: one has grown, one names a hand.
      for _,key in ipairs({'j_todo_list','j_green_joker'})do
        local joker=create_card('Joker',G.jokers,nil,nil,nil,nil,key,'duo');joker:add_to_deck();G.jokers:emplace(joker,1)
        if key=='j_green_joker'then joker.ability.mult=10*R().seat;joker:set_eternal(true)
        else joker.ability.to_do_poker_hand=({'Pair','Two Pair','Straight','Full House'})[R().seat]end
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
    point_at_jokers();poll_stage()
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
  elseif q.step==13.5 and others('effects')then
    compare_effects();compare_jokers()
    if R().hands_only then write('duo.json',{ok=true,hands_only=true,pointed=q.pointed,checks=q.checks});go(99)else go(14)end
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
    q.old_run=T.run_id
    q.boss_choice=T.view.plan.key
    press(blind_button('select_blind_button'),'second Blind')
    go(R().seat==2 and 17.2 or 17)
  elseif q.step==17 and playable()and mine()and mine().entered then
    local id,frame=settings_peer()
    if not frame or frame.menu~='settings'then return end
    check(not T.view.players[id].entered,'Seat 2 entered before the menu paused it')
    check(not T.menu_note,'Settings note appeared while the local hand was free')
    q.menu_seen_at=q.menu_seen_at or q.clock
    if q.clock-q.menu_seen_at<1 then return end
    shot('second-blind')
    G.hand:unhighlight_all();for i=1,5 do G.hand:add_to_highlighted(G.hand.cards[#G.hand.cards+1-i])end
    check(#G.hand.highlighted==5,'Could not select five cards in the Boss Blind')
    go(17.1)
  elseif q.step==17.1 then
    local b=play_button()
    if b and b.config.button=='play_cards_from_highlighted' and playable()then
      check(not T.menu_note,'Settings note appeared before locking the hand')
      press(b,'lock while seat 2 is in settings')
      check(T.pending_action and T.pending_action.stage=='begin','Play did not lock the hand')
      go(17.15)
    end
  elseif q.step==17.15 and mine().hand_ready and T.menu_note then
    local id,frame=settings_peer()
    check(frame and frame.menu=='settings' and not T.view.players[id].entered,'The menu did not hold up the Blind entry')
    check(T.menu_note.note==T.loc('in_settings',T.members[id].name),'The wrong player is named: '..T.menu_note.note)
    q.note_at=q.note_at or q.clock
    if q.clock<q.note_at+1.5 then return end
    if not q.note_shot then q.note_shot=true;shot('in-settings');return end
    flag('saw-menu');go(17.3)
  elseif q.step==17.2 then
    if not q.settings_open and T.choices_applied and T.choices_applied[q.boss_choice]then
      -- Native selection queued its events this frame. Pausing now holds those
      -- events until the menu closes, while the other seats can enter the Blind.
      check(G.STATE==G.STATES.BLIND_SELECT,'Seat 2 left Blind selection before opening settings')
      G.FUNCS.options();q.settings_open=true
    elseif q.settings_open and others('saw-menu')then
      G.FUNCS.exit_overlay_menu();go(17.4)
    end
  elseif q.step==17.3 then
    local id,frame=settings_peer()
    if frame and not frame.menu and T.view.players[id].entered and not T.menu_note then
      check(mine().hand_ready,'Closing the menu lost the locked hand')
      flag('menu-cleared');go(17.5)
    end
  elseif q.step==17.4 and playable()and mine()and mine().entered and others('menu-cleared')then
    if not q.resume_selected then
      shot('second-blind')
      G.hand:unhighlight_all();for i=1,5 do G.hand:add_to_highlighted(G.hand.cards[i])end
      check(#G.hand.highlighted==5,'Seat 2 could not select a hand after closing the menu')
      q.resume_selected=true;return
    end
    local b=play_button()
    if b and b.config.button=='play_cards_from_highlighted'then
      press(b,'play after closing settings');go(17.5)
    end
  elseif q.step==17.5 and mine().played>0 and not T.pending_action and not T.view.presentation then
    check(not T.menu_note,'The settings note returned while play resumed')
    go(18)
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
    q.saved={run=T.run_id,round=G.GAME.round,hands=G.GAME.current_round.hands_left,money=G.GAME.dollars,
      path=T.storage.group_path(T.me,T.members)}
    flag('resume');go(22.1)
  elseif q.step==22.1 and others('resume')and q.clock>1 then
    -- Everyone leaves. Then the host resumes and nobody has to do more than join.
    G.FUNCS.go_to_menu();q.closed_at=os.time();go(22.2)
  elseif q.step==22.2 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and not T.lobby and not G.CONTROLLER.locked and q.clock>2 then
    if os.time()<=q.closed_at then return end -- timestamps have one-second resolution
    -- Add a newer, unrelated group in the isolated QA directory. The host
    -- must click the right row and seat two must find it by code alone.
    local other=assert(T.storage.load(q.saved.path))
    check(other.run==q.saved.run,'Missing checkpoint before Resume')
    other.run='qa-foreign';other.host='foreign';other.authority=nil
    other.members={[other.me]={name='QA'},foreign={name='Other group'}}
    other.view={run=other.run,players={[other.me]={},foreign={}}}
    q.foreign=T.storage.group_path(other.me,other.members)
    assert(T.storage.save_checkpoint(other))
    q.foreign_digest=T.digest(assert(T.fs.read(q.foreign)))
    -- A saved run opens the co-op menu on its Continue tab.
    G.FUNCS.trinity_open_coop();check(T.menu_page=='recovery','The co-op menu hides the saved run');go(22.25)
  elseif q.step==22.25 and q.clock>3 then
    if not q.continue_shot then q.continue_shot=true;shot('continue');return end
    if q.clock<4 then return end
    local first=G.OVERLAY_MENU:get_UIE_by_ID('trinity_resume_1')
    local second=G.OVERLAY_MENU:get_UIE_by_ID('trinity_resume_2')
    check(first.config.ref_table.run=='qa-foreign' and second.config.ref_table.run==q.saved.run,'Wrong order on Continue')
    if R().seat==2 then go(22.4)
    else
      press(second,'Continue original group')
      if host then
        check(T.resuming and T.run_id==q.saved.run,'The host could not resume: '..tostring(T.status));go(22.3)
      else check(T.joining,'Resume did not wait for the host: '..tostring(T.status));go(22.5) end
    end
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
    save_run()
    check(T.digest(assert(T.fs.read(q.foreign)))==q.foreign_digest and not T.fs.getInfo(q.foreign..'.bak'),
      'Resuming changed the other group')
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
    write('duo.json',{ok=true,new_run=true,menu_wait=true,seat=R().seat,seats=R().seats,checks=q.checks,withdrawn=q.withdrawn,hands=q.hands,pointed=q.pointed,first_total=q.total,group_seconds=q.group_seconds,
      mods=q.mods,transport='lan-loopback',processes=R().seats})
    go(99)
  end
end
