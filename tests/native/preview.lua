return function(test)
local P=assert(loadfile('Trinity/preview.lua'))()
test('preview readiness uses each player and the active hand or shop barrier',function()
  local m={connected=true,ready=true};local p={entered=true,hands=4,hand_ready=false,ready=false}
  local v={phase='BLIND_ACTIVE',players={a=p,b={entered=true,hands=4,hand_ready=true}}}
  assert(P.status(v,'a',m)=='not_ready' and P.status(v,'b',m)=='ready')
  p.hand_ready=true;assert(P.status(v,'a',m)=='ready')
  p.pending='action';assert(P.status(v,'a',m)=='hand_resolving');p.pending=nil
  p.hands=0;assert(P.status(v,'a',m)=='preview_no_hands')
  v.phase='SHOPS';assert(P.status(v,'a',m)=='not_ready');p.ready=true;assert(P.status(v,'a',m)=='ready')
  v.phase='BLIND_COMPLETE';assert(P.status(v,'a',m)=='preview_cashout'and P.status(v,'a',m,{phase='shop'})=='preview_shop')
  m.connected=false;assert(P.status(v,'a',m)=='recovering')
end)
local function frame(seq)
  return {seq=seq or 1,round=1,phase='hand',back='b_red',hand={{id=1,x=.2,y=0,selected=true}},play={}}
end
test('spectator hand strips identities and private fields before relay',function()
  local f=frame();f.hand[1].front='S_A';f.hand[1].center='m_lucky';f.secret='private'
  local clean=assert(P.clean(f));assert(not clean.hand[1].front and not clean.hand[1].center and not clean.secret)
  f.play={{id=2,front='H_K'}};clean=assert(P.clean(f));assert(clean.play[1].front=='H_K')
end)
test('spectator payload bounds reject oversized, malformed and nonfinite frames',function()
  for _,change in ipairs({function(f) f.seq=0 end,function(f) f.hand[1].x=0/0 end,
    function(f) f.hand[1].y=math.huge end,function(f) f.play={{id=2,front='../../secret'}} end,
    function(f) f.hand[2]=f.hand[1] end,function(f) for i=1,129 do f.hand[i]={id=i,x=0,y=0} end end,
    function(f) f.play={{id=1,front='S_A'}} end}) do local f=frame();change(f);assert(not P.clean(f)) end
end)
test('spectator cache rejects replay and old rounds and tracks live occupancy',function()
  local cache={};assert(P.accept(cache,'a',frame(2),10));assert(not P.accept(cache,'a',frame(1),11))
  local f=frame(3);f.round=0;assert(not P.accept(cache,'a',f,11));assert(cache.a.at==10)
  f=frame(1);f.epoch=1;assert(P.accept(cache,'a',f,12));assert(not P.accept(cache,'a',frame(99),13))
  local connected,seats=P.count({a={connected=true},b={connected=false},c={connected=true}})
  assert(connected==2 and seats==3)
end)
test('revealed result stays visible briefly but next selection takes priority',function()
  local cache={};local f=frame();f.hand[1].selected=false;f.play={{id=2,front='H_K'}}
  assert(P.accept(cache,'a',f,10));f=frame(2);f.hand[1].selected=false
  assert(P.accept(cache,'a',f,11));assert(#P.presentation(cache.a,12)==1)
  f=frame(3);assert(P.accept(cache,'a',f,12));assert(#P.presentation(cache.a,12)==0)
  f=frame(4);f.hand[1].selected=false;assert(P.accept(cache,'a',f,13));assert(#P.presentation(cache.a,15)==0)
end)
test('native spectator capture conceals hand and face-down played cards while preserving drag',function()
  local g={STATE=1,STAGE=1,STAGES={RUN=1},STATES={SELECTING_HAND=1,SHOP=2,BLIND_SELECT=3,HAND_PLAYED=4,DRAW_TO_HAND=5},
    GAME={round=1},hand={T={x=0,y=0,w=10,h=2},cards={
      {sort_id=1,T={x=2,y=0,w=1},config={card_key='S_A'},highlighted=true,states={drag={is=true}}}}},
    play={cards={{sort_id=2,facing='back',config={card_key='H_A'}}}}}
  local f=assert(P.capture(g,1));assert(f.hand[1].drag and f.hand[1].selected and not f.hand[1].front)
  assert(not f.play[1].front);g.play.cards[1].facing='front'
  assert(P.capture(g,2).play[1].front=='H_A')
  g.play.cards[1].config.center={key='m_stone'}
  local stone=P.capture(g,3).play[1];assert(stone.center=='m_stone' and not stone.front)
  g.STATE=2;g.play.cards={}
  assert(#P.capture(g,3).hand==0)
end)
test('an open menu is reported, and only a player who has to wait is told who blocks',function()
  local g={STATE=1,STAGE=1,STAGES={RUN=1},STATES={SELECTING_HAND=1,SHOP=2,BLIND_SELECT=3,HAND_PLAYED=4,DRAW_TO_HAND=5},GAME={round=1},SETTINGS={paused=false}}
  assert(not P.capture(g,1).menu);g.OVERLAY_MENU={};assert(not P.capture(g,2).menu)
  g.SETTINGS.paused=true;assert(P.capture(g,3).menu=='menu')
  local f=frame(4);f.menu='shell';assert(P.clean(f).menu==nil);f.menu='settings';assert(P.clean(f).menu=='settings')
  local cache={};assert(P.accept(cache,'b',f,10))
  local own={entered=true,hands=2};local s={me='a',members={a={connected=true},b={connected=true}},previews=cache,view={phase='BLIND_ACTIVE',players={a=own,b={}}}}
  assert(not P.blocker(s,10));own.hand_ready=true;local id,menu=P.blocker(s,10);assert(id=='b' and menu=='settings')
  assert(not P.blocker(s,14),'a silent player is not in a menu')
  s.view.phase='SHOPS';assert(not P.blocker(s,10));s.view.phase='BLIND_COMPLETE';assert(P.blocker(s,10)=='b')
  s.members.b.connected=false;assert(not P.blocker(s,10))
end)
test('a late Blind entry blocks release only after the local player locks a hand',function()
  local A=assert(loadfile('Trinity/authority.lua'))()
  local state=A.new('run',{'a','b','c'});A.open(state,2,1000)
  assert(A.enter(state,'a',2,4,1000));assert(A.enter(state,'b',2,4,1000))
  local action={run='run',round=2,volley=0,action='hand'}
  assert(A.hand_ready(state,'b',action))
  local members={a={connected=true},b={connected=true},c={connected=true}}
  local s={me='a',members=members,view=A.view(state,'a'),previews={}}
  local f=frame();f.menu='settings';f.round=2;assert(P.accept(s.previews,'b',f,10))
  f.menu='menu';f.round=1;assert(P.accept(s.previews,'c',f,10))
  assert(not P.blocker(s,10),'the local player can still choose and lock a hand')
  assert(A.hand_ready(state,'a',action),'the missing enter cannot prevent the local lock')
  assert(not A.release_hands(state),'the group must wait for the missing enter')
  s.view=A.view(state,'a')
  local id,menu=P.blocker(s,10);assert(id=='c' and menu=='menu','the teammate who already locked a hand is not holding up release')
  f.seq=f.seq+1;f.menu=nil;assert(P.accept(s.previews,'c',f,11))
  assert(not P.blocker(s,11),'the note disappears when the menu closes')
  assert(A.enter(state,'c',2,4,1000));assert(A.hand_ready(state,'c',action));assert(A.release_hands(state))
end)
test('host stamps preview ownership and rejects outsiders, cross-run packets and replays',function()
  local savedT,savedG,preload,loaded=TRINITY,G,package.preload.json,package.loaded.json
  package.preload.json=function() return {} end;package.loaded.json=nil
  local sent={}
  local t={preview=P,previews={},me='host',host='host',lobby='lobby',run_id='run',in_run=true,
    members={host={connected=true},a={connected=true},b={connected=true},c={connected=true}},
    STEAMNET={send=function(id,m) sent[#sent+1]={id=id,msg=m};return true end}}
  TRINITY=t;G={TIMERS={REAL=10}}
  assert(loadfile('Trinity/session.lua'))()
  local function send(from,run,seq)
    t.handle(from,{protocol=1,kind='preview',lobby='lobby',run=run,data={owner='host',frame=frame(seq)}})
  end
  send('outsider','run',1);send('a','other',1);assert(#sent==0)
  send('a','run',1);assert(#sent==2 and sent[1].msg.data.owner=='a')
  assert(sent[1].id~='a' and sent[2].id~='a');G.TIMERS.REAL=11
  send('a','run',1);assert(#sent==2)
  send('a','run',2);assert(#sent==4)
  t.host='a';t.me='b';t.previews={};G.TIMERS.REAL=12
  t.handle('c',{protocol=1,kind='preview',lobby='lobby',run='run',data={owner='a',frame=frame()}})
  assert(not next(t.previews))
  t.handle('a',{protocol=1,kind='preview',lobby='lobby',run='run',data={owner='c',frame=frame()}})
  assert(t.previews.c)
  TRINITY=savedT;G=savedG;package.preload.json=preload;package.loaded.json=loaded
end)
test('granted fast hands have a public frame before animation while unrevealed data stays concealed',function()
  local c={sort_id=11,facing='front',highlighted=true,T={x=0,y=0,w=1,h=1},config={center={key='c_base'},card_key='S_K'},edition={foil=true},seal='Gold'}
  local other={sort_id=12,facing='back',T={x=1,y=0,w=1,h=1},config={center={key='m_gold'},card_key='H_A'}}
  local g={STATE=1,STAGE=1,STATES={SELECTING_HAND=1},STAGES={RUN=1},GAME={round=1},hand={T={x=0,y=0,w=4,h=1},cards={c,other},highlighted={c}}}
  local f=assert(P.begin_frame(g,1,2));assert(#f.play==1 and f.play[1].front=='S_K'and #f.hand==1 and f.hand[1].id==12)
  assert(not f.hand[1].front and #g.hand.cards==2 and c.facing=='front')
  c.facing='back';f=assert(P.begin_frame(g,2,2));assert(not f.play[1].front and not f.play[1].center and not f.play[1].edition and not f.play[1].seal)
end)

test('stage captures owner values and stickers only on visible jokers',function()
  local g={STATE=1,STAGE=1,STAGES={RUN=1},STATES={SELECTING_HAND=1},GAME={round=2},
    jokers={cards={
      {sort_id=7,facing='front',edition={holo=true},debuff=true,config={center={key='j_green_joker'}},
        ability={mult=12,perishable=true,perish_tally=0,rental=true},
        generate_UIBox_ability_table=function(self,only)assert(only);return {self.ability.mult}end},
      {sort_id=8,facing='back',edition={polychrome=true},debuff=true,config={center={key='j_joker'}},
        ability={eternal=true},generate_UIBox_ability_table=function()return {99}end}
    }}}
  local t={};local env={TRINITY=t,G=g};env._G=env;setmetatable(env,{__index=_G})
  local chunk=assert(loadfile('Trinity/preview.lua'));setfenv(chunk,env);local p=chunk()
  assert(not p.capture(g,9,1).jokers[1].vars)
  t.native_tape={}
  local f=assert(p.capture(g,10,1));local j1,j2=f.jokers[1],f.jokers[2]
  assert(j1.key=='j_green_joker' and j1.edition=='holo' and j1.debuff)
  assert(j1.vars[1]==12 and j1.rental and j1.perish==0 and not j1.ability)
  assert(not j2.key and not j2.edition and not j2.debuff and not j2.vars and not j2.eternal)
  assert(not p.facts(g.jokers.cards[2]))
end)

test('joker hover facts reject invalid, nested, oversized and hidden data on relay',function()
  local f=frame()
  local vars={0,'@ranks:King',{},0/0,math.huge,-math.huge,'free text',true,'@bad:key',
    '@suits_plural:'..string.rep('x',65),'@loyalty:1000',42,99}
  f.jokers={{key='j_joker',vars=vars},{id=8,vars=vars,rental=true,debuff=true,edition='foil'},
    {key='j_misprint',vars={123}}}
  local j=assert(P.clean(f)).jokers
  assert(#j[1].vars==12 and j[1].vars[1]==0 and j[1].vars[2]=='@ranks:King' and j[1].vars[12]==42)
  for i=3,11 do assert(j[1].vars[i]==false)end
  assert(not j[2].vars and not j[2].edition and not j[2].rental and not j[2].debuff and not j[3].vars)
end)

test('presentation enables hover only on face-up remote jokers, keeps hand passive and cleans popups',function()
  local removed,native_updates=0,0
  local ctrl={hovering={},cursor_hover={}}
  local function popup()
    return {remove=function(self)if not self.REMOVED then self.REMOVED=true;removed=removed+1 end end}
  end
  local function area_ctor(x,y,w,h,cfg)
    local a={T={x=x,y=y,w=w,h=h},config=cfg or {},cards={},ARGS={}}
    function a:emplace(c)self.cards[#self.cards+1]=c;c.area=self;if self.set_ranks then self:set_ranks()end end
    function a:remove_card(c)for i,v in ipairs(self.cards)do if v==c then table.remove(self.cards,i);break end end;c.area=nil;if self.set_ranks then self:set_ranks()end end
    function a:align_cards()end
    function a:remove()self.REMOVED=true;for i=#self.cards,1,-1 do local c=self.cards[i];c.area=nil;if c.remove then c:remove()end end end
    return a
  end
  local card_id=0
  local Card={juice_up=function()end,highlight=function()end,update=function()native_updates=native_updates+1 end,
    flip=function(c)c.facing=c.facing=='back'and 'front'or 'back'end,
    shatter=function(c)if c.area then c.area:remove_card(c)end;c.REMOVED=true end,
    start_dissolve=function(c)if c.area then c.area:remove_card(c)end;c.REMOVED=true end}
  local env
  function Card:generate_UIBox_ability_table()
    if self.ability.name=='Misprint' then error('native hint would read the viewer deck')end
    return env.localize{type='descriptions',key=self.config.center.key,vars={self.ability.mult}}
  end
  local function card_ctor(x,y,w,h,front,center)
    card_id=card_id+1
    local c=setmetatable({ID=card_id,T={x=x,y=y,w=w,h=h},VT={x=x,y=y,w=w,h=h,r=0},velocity={x=0,y=0},
      facing='front',sprite_facing='front',config={center=center},children={},
      ability={name=center.name,set=center.set,mult=0,extra={hand_add=1,discard_sub=1}},
      states={click={can=true},drag={can=true},hover={can=true},collide={can=true},focus={can=true}}}, {__index=Card})
    function c:set_ability(nc)self.config.center=nc;self.ability={name=nc.name,set=nc.set,mult=0,extra={hand_add=1,discard_sub=1}}end
    function c:set_base()end
    function c:set_edition(ed)self.edition=ed and {type=next(ed),[next(ed)]=true}or nil end
    function c:start_materialize()end
    function c:stop_hover()if self.children.h_popup then self.children.h_popup:remove();self.children.h_popup=nil end end
    function c:align_h_popup()return {}end
    function c:remove()if self.children.h_popup then self.children.h_popup:remove();self.children.h_popup=nil end;self.REMOVED=true end
    return c
  end
  local G={TIMERS={REAL=10},STATE=1,STATES={SELECTING_HAND=1,BLIND_SELECT=3},SETTINGS={GAMESPEED=1},
    GAME={current_round={current_hand={}}},
    CARD_W=2,CARD_H=2.8,ROOM={T={w=20,h=12}},sort_id=100,CONTROLLER=ctrl,
    P_CENTERS={c_base={set='Default'},b_red={set='Back',pos={x=0,y=0}},j_green_joker={key='j_green_joker',name='Green Joker',set='Joker'}},
    P_CARDS={S_A={}},deck={T={x=0,y=0}},
    play={T={x=4,y=4,w=6,h=3},cards={}},jokers={T={x=2,y=0,w=8,h=3},cards={}},hand={T={x=2,y=8,w=8,h=3},cards={}},
    UIT={R=1,O=2},C={WHITE={}},
    UIDEF={card_h_popup=function(c)return popup()end}}
  local t={run_id='r',me='viewer',active=function()return true end,request=function()end,
    loc=function(k)return k end,sequence=assert(loadfile('Trinity/sequence.lua'))(),
    preview=P,visual={seats=function()return {'owner','viewer'}end},
    members={owner={name='Mate',connected=true},viewer={name='Me',connected=true}},
    view={round=1,volley=1,players={owner={},viewer={}},
      presentation={round=1,volley=1,index=1,seat=1,phase='player',done=false,events=0}},
    joker_effect_text=function(key,kind,amount)return key..' '..amount..' '..kind end,
    native_streams={owner={key='r:1:1',at=10,wait=.2,events={},cursor=0,due={},
      stage={round=1,volley=1,joker_limit=5,back='b_red',play={},
        hand={{id=10,x=.2,y=0}},
        jokers={
          {id=1,key='j_green_joker',edition='foil',debuff=true,vars={12}},
          {id=2}
        }}}}}
  local CardArea={draw=function()end,set_ranks=function(self)for _,c in ipairs(self.cards)do c.states.drag.can=true;c.states.collide.can=true end end}
  env=setmetatable({TRINITY=t,G=G,localize=function(a)return a.vars end,Card=setmetatable(Card,{__call=function(_,...)return card_ctor(...)end}),
    CardArea=setmetatable(CardArea,{__call=function(_,...)return setmetatable(area_ctor(...),{__index=CardArea})end}),
    Node={hover=function(c)c.children.h_popup=popup()end},
    DynaText=function()return {}end,UIBox=function()return {remove=function()end}end,
    Game={update=function()end},card_eval_status_text=function(c,eval,amt,percent,dir,extra)c.message=extra.message end,
    copy_table=function(x)local o={};for k,v in pairs(x)do o[k]=v end;return o end,
    require=function(n)if n=='utf8'then return {len=function(s)return #s end,offset=function(_,i)return i end}end;return require(n)end,
    play_sound=function()end},{__index=_G})
  local chunk=assert(loadfile('Trinity/presentation.lua'));setfenv(chunk,env);chunk()
  t.presentation_update(t)
  local d=assert(t.native_display)
  local j_vis,j_hid,h_card=d.cards.jokers[1],d.cards.jokers[2],d.cards.hand[10]
  assert(j_vis.states.hover.can and j_vis.states.collide.can and not j_vis.no_ui and j_vis.bypass_lock)
  assert(not j_vis.states.click.can and not j_vis.states.drag.can and not j_vis.states.focus.can)
  assert(j_vis:generate_UIBox_ability_table()[1]==12 and j_vis.edition.type=='foil' and j_vis.edition.foil and j_vis.debuff and j_vis.trinity_owner=='owner')
  assert(not j_hid.states.hover.can and not j_hid.states.collide.can and j_hid.no_ui and j_hid.facing=='back')
  assert(not h_card.states.hover.can and not h_card.states.collide.can and h_card.no_ui and h_card.facing=='back')
  assert(t.stage_kit.name(1)=='Mate')
  local effect=t.sequence.clean_event{kind='status',at=.1,area='jokers',index=1,eval='extra',
    extra={message='trinity_joker:maestro:mult:+5'}}
  t.native_streams.owner.events={effect}
  env.card_eval_status_text(j_vis,'extra',nil,nil,nil,effect.extra)
  assert(j_vis.message=='maestro +5 mult');j_vis.message=nil
  G.TIMERS.REAL=10.4;t.presentation_update(t)
  assert(j_vis.message=='maestro +5 mult' and effect.extra.message=='trinity_joker:maestro:mult:+5')
  j_vis:update(0.016);assert(native_updates==0,'display card ran native Card:update')
  -- The other display copies (card flights and the Handshake search) must
  -- also stay detached from native center updates.
  Card.update({trinity_display_only=true},.016)
  assert(native_updates==0)
  Card.update({},.016);assert(native_updates==1)
  -- Open popup, then update owner scaling value in place without replacing the card.
  j_vis.children.h_popup=popup();ctrl.hovering.target=j_vis
  t.native_streams.owner.stage={round=1,volley=1,joker_limit=5,back='b_red',play={},hand={{id=10,x=.2,y=0}},
    jokers={{id=1,key='j_green_joker',edition='foil',debuff=true,vars={15}},{id=2}}}
  t.presentation_update(t)
  assert(d.cards.jokers[1]==j_vis and j_vis.ability_UIBox_table[1]==15 and j_vis.children.h_popup and removed==1,'popup did not refresh live')
  local original=env.localize
  local broken=function()error('broken tooltip')end
  env.localize=broken
  assert(not pcall(j_vis.generate_UIBox_ability_table,j_vis) and env.localize==broken)
  env.localize=original
  -- Hiding an already open Joker must also close its popup.
  local function change(first)
    t.native_streams.owner.stage={round=1,volley=1,play={},hand={{id=10,x=.2,y=0}},jokers={first,{id=2}}}
    t.presentation_update(t)
  end
  change({id=1})
  assert(not j_vis.trinity_vars and not j_vis.states.hover.can and not j_vis.children.h_popup and j_vis.facing=='back')
  assert(not ctrl.hovering.target and removed==2)
  assert(not j_vis.ability_UIBox_table and not j_vis.config.h_popup)
  G.P_CENTERS.j_misprint={key='j_misprint',name='Misprint',set='Joker'}
  change({id=1,key='j_misprint'})
  assert(j_vis:generate_UIBox_ability_table() and j_vis.ability.name=='Misprint')
  G.localization={misc={poker_hands={Pair='Paar'}}}
  G.P_CENTERS.j_todo_list={key='j_todo_list',name='To Do List',set='Joker'}
  change({id=1,key='j_todo_list',vars={4,'@poker_hands:Pair'}})
  assert(j_vis:generate_UIBox_ability_table()[2]=='Paar')
  change({id=1,key='j_green_joker',vars={16}})
  assert(j_vis.states.hover.can and j_vis:generate_UIBox_ability_table()[1]==16)
  j_vis.children.h_popup=popup();ctrl.hovering.target=j_vis
  -- Remove joker: popup disappears and hover target clears.
  t.native_streams.owner.stage={round=1,volley=1,joker_limit=5,back='b_red',play={},hand={{id=10,x=.2,y=0}},jokers={{id=2}}}
  t.presentation_update(t)
  assert(not j_vis.children.h_popup and not j_vis.states.hover.can and j_vis.no_ui and ctrl.hovering.target==nil and removed==3,'removed joker kept popup')
  -- Cleanup removes remaining display cleanly.
  t.presentation_remove()
  assert(t.native_display==nil and G.sort_id==100)
end)

test('trinity scaling jokers resolve team gain for the remote owner and original id',function()
  local S=assert(loadfile('Trinity/synergy.lua'))()
  local t={me='viewer',sy=S,active=function()return true end,mod={},
    view={team={groups=4,gain={['owner:42']=10,['viewer:-99']=2}}}}
  local env=setmetatable({TRINITY=t,SMODS={Atlas=function()end,Joker=function()end}},{__index=_G})
  local chunk=assert(loadfile('Trinity/content.lua'));setfenv(chunk,env);chunk()
  local snow=S.joker_defs.j_trinity_snowball
  local thread=S.joker_defs.j_trinity_golden_thread
  local own_vars=t.joker_vars(snow,{sort_id=-99})
  local mate_vars=t.joker_vars(snow,{sort_id=-99,native_id=42,trinity_owner='owner'})
  assert(own_vars[2]==2 and mate_vars[2]==10,'snowball did not read owner gain')
  local mate_thread=t.joker_vars(thread,{sort_id=-99,native_id=42,trinity_owner='owner'})
  assert(mate_thread[1]==thread.xmult+10,'golden thread did not read owner gain')
end)

test('Trinity loc_vars travel as bounded facts with the original team gain',function()
  local S=assert(loadfile('Trinity/synergy.lua'))()
  local t={me='owner',sy=S,active=function()return true end,mod={},view={team={groups=4,gain={['owner:42']=10}}}}
  local centers={}
  local env=setmetatable({TRINITY=t,SMODS={Atlas=function()end,Joker=function(j)centers[j.key]=j end}},{__index=_G})
  local chunk=assert(loadfile('Trinity/content.lua'));setfenv(chunk,env);chunk()
  local f=frame();f.jokers={}
  for i,key in ipairs({'snowball','golden_thread'})do
    local center=assert(centers[key])
    f.jokers[i]={key='j_trinity_'..key,vars=P.facts({config={center=center},sort_id=42})}
  end
  local j=assert(P.clean(f)).jokers
  assert(j[1].vars[2]==10 and j[2].vars[1]==S.joker_defs.j_trinity_golden_thread.xmult+10)
end)

end
