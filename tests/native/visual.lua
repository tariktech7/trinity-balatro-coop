return function(test)
local V=assert(loadfile('Trinity/visual.lua'))()
local P=assert(loadfile('Trinity/preview.lua'))()
local function view()
  return {run='fixture',round=1,volley=1,total=350,hand_barrier={active=true},show={round=1,volley=1,before=100,
    participants={1,2},results={s1={score=80,bonus=0,category='Pair'},s2={score=120,bonus=50,category='Flush'}}}}
end
test('held played cards never leak into the next released hand group',function()
  local cache={};local f={seq=1,round=1,volley=1,phase='play',hand={},play={{id=1,front='S_A'}}}
  assert(P.accept(cache,'a',f,0));f={seq=2,round=1,volley=2,phase='hand',hand={},play={}}
  assert(P.accept(cache,'a',f,1));assert(#P.presentation(cache.a,1)==0)
end)

test('transfer projection contains seat numbers and cannot bypass consent or mutate balances',function()
  local A=assert(loadfile('Trinity/authority.lua'))();local X=assert(loadfile('Trinity/transactions.lua'))()
  local s=A.new('run',{'b','a'});A.open(s,1,100);s.phase='SHOPS';s.players.a.money=5;s.players.b.money=0
  local id=assert(X.offer(s,'a',{id='fixture',to='b',kind='money',amount=1}));A.transfer_feedback(s,s.offers[id],'a')
  local f=A.view(s).transfer_feedback;assert(f.from==1 and f.to==2 and f.state=='offered' and not f.id)
  assert(s.players.a.money==5 and s.players.b.money==0)
  assert(X.resolve(s,'b',id,false,function()error('decline cannot pay')end));A.transfer_feedback(s,s.offers[id],'b')
  assert(A.view(s).transfer_feedback.state=='declined' and s.players.a.money==5)
  A.open(s,2,100);assert(not A.view(s).transfer_feedback)
end)
test('side panel keeps vote circles, waiting menus and team purchases without rebuilding idle objects',function()
  local key='1:Small'
  local v={phase='BLIND_SELECT',players={a={},b={}},ballot_key=key,ballot_signature='sig',
    plan={signature='sig'},ballots={{seat=2,action='skip'}}}
  local t={visual=V,preview=P,flow={native_key=function()return key end},view=v,me='a',lobby=true,
    members={a={connected=true,name='Me'},b={connected=true,name='Bugra'}},
    loc=function(k,name)return k=='in_settings' and name..' settings' or k end}
  local button={config={button='skip_blind'}}
  local g={STATE=1,STATES={BLIND_SELECT=1,SELECTING_HAND=2,SHOP=3},TIMERS={REAL=1},STAGE=1,STAGES={RUN=1},
    blind_select={},blind_select_opts={small={UIRoot=button}},GAME={blind_on_deck='Small'},hand={},jokers={},
    ROOM_ATTACH={T={w=20,h=12}},UIT={},C={UI={},DYN_UI={}}}
  local created=0
  local function object(args)
    created=created+1
    return {T={h=2},states={click={},drag={},hover={},collide={}},args=args,
      juice_up=function()end,remove=function(self)self.REMOVED=true end}
  end
  local env=setmetatable({TRINITY=t,G=g,number_format=tostring,UIBox=object,UIBox_button=object,
    Moveable=object,DynaText=object,require=function(name)assert(name=='utf8');return {len=string.len}end},{__index=_G})
  setfenv(assert(loadfile('Trinity/preview_ui.lua')),env)()
  local function update()
    g.TIMERS.REAL=g.TIMERS.REAL+.2;t.preview_ui_update()
  end
  local function contains(text,node)
    node=node or t.preview_box.args.definition
    if node.config and node.config.text==text then return true end
    for _,child in ipairs(node.nodes or {})do if contains(text,child)then return true end end
  end
  update()
  local mark=assert(t.vote_badges.skip)
  assert(mark.seats[2] and mark.args.config.major==button and contains('vote_skip') and contains('Bugra'))
  local before=created;update();assert(created==before)
  g.STATE=2;v.phase='BLIND_ACTIVE';v.players.a.hand_ready=true
  local f={phase='hand',menu='settings',hand={},play={}}
  t.previews={b={frame=f,at=g.TIMERS.REAL}}
  update();assert(mark.REMOVED and contains('status_settings'))
  g.TIMERS.REAL=g.TIMERS.REAL+.7;update()
  assert(t.menu_note and t.menu_note.note=='Bugra settings')
  before=created;update();assert(created==before)
  f.menu=nil;f.phase='shop';v.phase='BLIND_COMPLETE';update()
  assert(not t.menu_note and contains('preview_shop'))
  g.STATE=3;v.phase='SHOPS';v.coop={action='buy',votes={b=true}};update()
  assert(contains('coop_vote_buy 1/2'))
  v.coop.votes={};update();assert(not contains('coop_vote_buy 1/2'))
  -- Lobby menu closed before the first run: there is no team summary yet.
  t.lobby_capacity=function()return 2 end
  t.view=nil;t.preview_summary=nil;g.STATE=4;update();assert(contains('lobby 2/2'))
end)

test('Blind indicators show disagreement without changing unanimous native vote rules',function()
  local A=assert(loadfile('Trinity/authority.lua'))();local F=assert(loadfile('Trinity/flow.lua'))()
  local s=A.new('run',{'b','a'});local members={a={connected=true},b={connected=true}}
  F.capture(s,'0:Small',1,{Small='bl_small',Big='bl_big',Boss='bl_wall'},{})
  assert(F.vote(s,'a',{key=s.plan.key,signature=s.plan.signature,action='select'}))
  local open_model=V.indicators(A.view(s),members,'blind',s.plan.key)
  assert(open_model.count==1 and not open_model.unanimous and not s.choice)
  -- A new plan resets the votes.
  F.capture(s,'0:Small',1,{Small='bl_small',Big='bl_big',Boss='bl_wall'},{Small='tag_double'})
  assert(not s.votes.a and not s.votes.b)
  assert(F.vote(s,'a',{key=s.plan.key,signature=s.plan.signature,action='skip'}))
  local model=V.indicators(A.view(s),members,'blind',s.plan.key);assert(model.count==1 and not model.unanimous and not s.choice)
  assert(F.vote(s,'b',{key=s.plan.key,signature=s.plan.signature,action='select'}))
  model=V.indicators(A.view(s),members,'blind',s.plan.key);assert(model.count==2 and model.conflict and not model.unanimous and not s.choice)
  assert(F.vote(s,'b',{key=s.plan.key,signature=s.plan.signature,action='skip'}))
  model=V.indicators(A.view(s),members,'blind',s.plan.key);assert(model.unanimous and s.choice.action=='skip')
  assert(not V.indicators(A.view(s),members,'blind','0:Big'))
  F.capture(s,'0:Boss',1,{Small='bl_small',Big='bl_big',Boss='bl_wall'},{})
  assert(not F.vote(s,'a',{key=s.plan.key,signature=s.plan.signature,action='skip'}))
  model=V.indicators(A.view(s),members,'blind',s.plan.key);assert(model.count==0)
end)
test('ready and transfer indicators are read-only, seat stable and clear on phase changes',function()
  local members={a={connected=true},b={connected=true}}
  local v={round=1,phase='SHOPS',players={b={ready=false},a={ready=true}}}
  local m=V.indicators(v,members,'shop');assert(m.dots[1].seat==1 and m.count==1 and not m.unanimous)
  v.players.b.ready=true;m=V.indicators(v,members,'shop');assert(m.unanimous)
  v.transfer_feedback={from=1,to=2,round=1,seq=8,phase='SHOPS',state='offered'}
  assert(V.indicators(v,members,'shop').transfer.state=='offered')
  v.transfer_feedback.state='declined';assert(V.indicators(v,members,'shop').transfer.state=='declined')
  v.phase='BLIND_SELECT';assert(not V.indicators(v,members,'blind','1:Big'))
  v.phase='BLIND_ACTIVE';v.players.a={entered=true,hands=1,hand_ready=true};v.players.b={entered=true,hands=1}
  m=V.indicators(v,members,'hand');assert(m.count==1 and not m.conflict)
  members.a.connected=false;m=V.indicators(v,members,'hand');assert(m.count==0)
end)
test('completed contributions do not appear as disagreement with still-scoring peers',function()
  local v=view();v.phase='BLIND_ACTIVE';v.players={a={entered=true,hands=0},b={entered=true,hands=0,pending='x'}}
  local m=V.indicators(v,{a={connected=true},b={connected=true}},'hand')
  assert(m.count==2 and m.required==2 and not m.conflict and m.action=='resolving')
end)
test('visual sequence has identical stable seats for 2/3/4 viewers without player identifiers',function()
  for n=2,4 do
    local players={};for i=n,1,-1 do players['player'..i]={}end
    local ids=V.seats(players);for i=1,n do assert(ids[i]=='player'..i)end

  end
end)


test('Joker previews validate keys, editions and bounds while concealing hidden centers',function()
  local f={seq=1,round=1,volley=1,phase='play',hand={},play={},jokers={{key='j_joker',edition='foil',debuff=true,private='secret'}}}
  local clean=assert(P.clean(f));assert(clean.jokers[1].key=='j_joker' and clean.jokers[1].debuff and not clean.jokers[1].private)
  f.jokers[1].edition='fake';assert(not P.clean(f));f.jokers[1].edition=nil;f.jokers[1].key='../../bad';assert(not P.clean(f))
  f.jokers={{}};assert(P.clean(f).jokers[1].key==nil)
  for i=1,64 do f.jokers[i]={key='j_joker'}end;assert(P.clean(f))
  f.jokers[65]={key='j_joker'};assert(not P.clean(f))
end)
test('a teammate gets the live values of a Joker as numbers and known words, never as free text',function()
  local f={seq=1,round=1,volley=1,phase='play',hand={},play={},jokers={{id=1,key='j_green_joker',eternal=true,rental='yes',perish=3,
    vars={1,2,'@poker_hands:Two Pair','@suits_plural:Hearts','buy my mod','@name:secret',1/0,{},'@loyalty:4'}}}}
  local j=assert(P.clean(f)).jokers[1]
  assert(j.vars[1]==1 and j.vars[2]==2 and j.vars[3]=='@poker_hands:Two Pair'and j.vars[4]=='@suits_plural:Hearts'and j.vars[9]=='@loyalty:4','a live value is missing')
  for i=5,8 do assert(j.vars[i]==false,'an unknown value was passed on')end
  assert(j.eternal and j.perish==3 and j.rental==nil)
  f.jokers[1].vars=setmetatable({},{__index=function()return 1 end});assert(#(P.clean(f).jokers[1].vars or {})==0)
  local long={};for i=1,500 do long[i]=i end;f.jokers[1].vars=long;assert(#P.clean(f).jokers[1].vars<=12,'values are not bounded')
end)
test('the owner reads a Joker exactly as the game describes it to him',function()
  local real=rawget(_G,'localize')
  localize=function(key)return 'German '..tostring(key)end
  local own=localize
  local function card(key,vars,center)center=center or {};center.key=key
    return {config={center=center},generate_UIBox_ability_table=function(_,only)assert(only==true,'a popup was built');return vars()end}end
  local t=assert(P.facts(card('j_trousers',function()return {2,localize('Two Pair','poker_hands'),14}end)))
  assert(t[1]==2 and t[2]=='@poker_hands:Two Pair'and t[3]==14,'the word was sent in the own language')
  local loyal=P.facts(card('j_loyalty_card',function()return {4,6,localize{type='variable',key='loyalty_inactive',vars={3}}}end));assert(loyal[3]=='@loyalty:3')
  local cola=P.facts(card('j_diet_cola',function()return {localize{type='name_text',key='tag_double'}}end));assert(cola==nil or cola[1]==false)
  assert(P.facts(card('j_misprint',function()error('Misprint shows the next card of the deck')end))==nil)
  local team=P.facts(card('j_trinity_snowball',function()error('wrong path')end,{loc_vars=function(self,info,c)return {vars={5,c.config.center.key and 20}}end}));assert(team[2]==20)
  assert(P.facts(card('j_broken',function()error('other mod')end))==nil)
  assert(localize==own,'the game kept the replaced text function');localize=real
end)
test('authority exports immutable accepted raw scores and native chips/mult without score recomputation',function()
  local A=assert(loadfile('Trinity/authority.lua'))();local s=A.new('run',{'b','a'})
  A.open(s,1,10000);A.enter(s,'a',1,4,10000);A.enter(s,'b',1,4,10000)
  for _,id in ipairs({'a','b'})do assert(A.hand_ready(s,id,{run='run',round=1,action='x',volley=0}))end
  assert(A.release_hands(s));assert(s.show.before==0 and #s.show.participants==2)
  local score=123.25
  assert(A.score(s,'b',{run='run',round=1,action='x',score=score,hands=3,fingerprint=string.rep('a',64),category='Pair',visual={chips=99,mult=7}}))
  local v=A.view(s);assert(v.show.results.s2.score==score and v.total==score and v.show.results.s2.chips==99)
  v.show.results.s2.score=999;assert(s.show.results[2].score==score)
end)
local Q=assert(loadfile('Trinity/sequence.lua'))()
test('native sequence reserves once and grants stable seats only after all display acknowledgements',function()
  for n=2,4 do
    local s={players={},round=1,volley=1,seq=0,total=123};local members,grants={},{}
    for i=1,n do local id='p'..i;s.players[id]={hands=3};members[id]={connected=true};grants[id]={action=id,mods={chips=i}}end
    local id,g=Q.start(s,grants);assert(id=='p1'and g.action=='p1')
    assert(not Q.ack(s,'p1',{round=1,volley=1,index=1,phase='player'}))
    for i=1,n do
      assert(Q.current(s)=='p'..i);Q.finish(s,'p'..i,2)
      assert(not Q.ack(s,'outsider',{round=1,volley=1,index=i,phase='player'}))
      for j=1,n-1 do assert(Q.ack(s,'p'..j,{round=1,volley=1,index=i,phase='player'}))end
      assert(not Q.advance(s,members));assert(Q.ack(s,'p'..n,{round=1,volley=1,index=i,phase='player'}))
      local changed,next_id=Q.advance(s,members);assert(changed and next_id==(i<n and 'p'..(i+1)or nil))
    end
    assert(s.presentation_state.phase=='summary')
    assert(s.presentation_state.summary_seconds==Q.quiet_seconds,'a group without a team bonus must not pause')
    for j=1,n do assert(Q.ack(s,'p'..j,{round=1,volley=1,index=n+1,phase='summary'}))end
    assert(Q.advance(s,members));assert(not s.presentation and not s.presentation_state and s.total==123)
    for _,p in pairs(s.players)do assert(p.hands==3)end
  end
end)
test('the team tally adds every seat, the bonus and the shared hand exactly once',function()
  for n=2,4 do
    local s={phase='BLIND_ACTIVE',show={round=2,volley=3,results={}},sy={},coop={}};local sum=0
    for i=1,n do s.show.results[i]={score=i*100,bonus=i==n and 7 or 0,category='Pair'};sum=sum+i*100 end
    s.coop.last_hand={round=2,volley=3,score=960,category='Flush',steps={{},{},{},{},{}},frame={play={{},{},{},{},{}}}}
    local m=Q.tally(s,2,3);assert(#m.rows==n+2 and m.total==sum+967 and m.count_seconds>0 and m.seconds>m.count_seconds)
    s.coop.last_hand.volley=2;m=Q.tally(s,2,3);assert(#m.rows==n+1 and m.total==sum+7 and m.bonus==7 and m.count_seconds==0,'an old shared hand was counted again')
    s.show.results[n].bonus=0;assert(Q.tally(s,2,3).seconds<1.6,'a plain team hand waits too long')
    assert(not Q.tally(s,2,4),'a result from another hand was shown')
  end
  assert(not Q.tally({phase='BLIND_ACTIVE',show={round=1,volley=1,results={{score=5,category='Pair'}}}},1,1),'a lone hand needs no team total')
end)
test('Handshake shows eight localized contributions before the score and removes the box on exit',function()
  local function noop()end
  local box,shown,created,removed,overlay=nil,nil,0,0
  local t={run_id='r',sequence=Q,loc=function(k)return k end,stage_kit={
    make_area=function()return {T={},emplace=function(a,c)c.area=a end,remove=noop}end,
    make_card=function()return {remove=noop}end,hand=function(value)shown=value end,juice=noop,status=noop,name=function(seat)return 'Name'..seat end}}
  local g={FUNCS={},C={UI={}},UIT={},TIMERS={REAL=0},ROOM={T={h=11,w=20}},play={T={y=3}},hand={T={x=1,y=5,w=6}},CARD_H=2}
  local env=setmetatable({TRINITY=t,G=g,play_sound=noop,number_format=tostring,copy_table=function()return {y=3}end,
    localize=function(k)return type(k)=='table' and (k.vars and 'X'..k.vars[1] or k.key) or k end,
    UIBox=function(args)created=created+1;box=args.definition.nodes;overlay={remove=function()removed=removed+1 end};return overlay end},{__index=_G})
  setfenv(assert(loadfile('Trinity/ui_kit.lua')),env)()
  setfenv(assert(loadfile('Trinity/tally.lua')),env)()
  local h={round=1,volley=1,category='Pair',score=500,frame={play={{}}},steps={{card=1,chips=20,mult=2}},jokers={}}
  for i=1,8 do h.jokers[i]={seat=math.ceil(i/2),key='j_'..i,add_chips=5,add_mult=4,xmult=1.5,chips=20+i,mult=10}end
  t.view=view();t.view.coop={last_hand=h}
  t.tally_open(h);local duration=t.tally_model().joker_seconds;assert(duration>2 and duration<3)
  local function at(time)g.TIMERS.REAL=time;t.tally_update()end
  local first=Q.deal_seconds+Q.count_step
  at(first-.05);assert(not box)
  at(first+.05);assert(overlay.attention_text and #box==4 and #box[4].nodes==3 and shown.chips==21)
  assert(box[4].nodes[1].nodes[1].nodes[1].config.text=='Name4')
  local last=box[4].nodes[3].nodes
  assert(last[1].nodes[1].config.text=='j_8' and last[2].nodes[1].config.text=='+5 handshake_chips')
  assert(last[2].nodes[2].config.text=='+4 k_mult' and last[2].nodes[3].config.text=='X1.5')
  at(first+duration-.05);assert(created==1 and removed==0 and shown.chips==28)
  at(first+duration+.25);assert(removed==1 and shown.chip_total==500)
  t.tally_open(h);at(g.TIMERS.REAL+first+.05);t.tally_close()
  assert(created==2 and removed==2 and not t.tally_area)
end)
test('the Round score waits for the team total and then takes all of it',function()
  local t={run_id='r',sequence=Q,stage_kit={hand=function()end},active=function()return true end,loc=function(k)return k end}
  local seen;local env=setmetatable({TRINITY=t,play_sound=function()end,G={TIMERS={REAL=0},ROOM={jiggle=0},GAME={chips=700,current_round={current_hand={}}},FUNCS={}}},{__index=_G})
  env.G.FUNCS.chip_UI_set=function()seen=env.G.GAME.chips end
  setfenv(assert(loadfile('Trinity/tally.lua')),env)()
  local p={round=1,volley=2,phase='player'}
  t.view={total=700,presentation=p,show={round=1,volley=2,before=300,participants={1,2},results={s1={score=150,bonus=0},s2={score=250,bonus=0}}}}
  env.G.FUNCS.chip_UI_set();assert(seen==300 and env.G.GAME.chips==700,'the score moved early or the ledger was touched')
  t.tally_open(p);env.G.TIMERS.REAL=.2;t.tally_update();assert(t.shown_total(t.view)==300)
  env.G.TIMERS.REAL=Q.name_seconds+Q.hold_seconds+Q.drain_seconds/2;t.tally_update();local mid=t.shown_total(t.view);assert(mid>300 and mid<700)
  env.G.TIMERS.REAL=2;t.tally_update();assert(t.shown_total(t.view)==700)
  t.tally_close();t.view.show.participants={1};t.tally_revealed=nil;assert(t.shown_total(t.view)==700,'a lone hand was held back')
end)
test('native sequence freezes on disconnect and rejects stale acknowledgement epochs',function()
  local s={players={a={},b={}},round=2,volley=3,seq=0};local m={a={connected=true},b={connected=false}}
  Q.start(s,{a={},b={}});Q.finish(s,'a',0)
  assert(not Q.ack(s,'a',{round=1,volley=3,index=1,phase='player'}))
  assert(not Q.ack(s,'a',{round=2,volley=2,index=1,phase='player'}))
  for id in pairs(m)do assert(Q.ack(s,id,{round=2,volley=3,index=1,phase='player'}))end
  assert(not Q.advance(s,m));m.b.connected=true;local _,id=Q.advance(s,m);assert(id=='b')
end)
test('a teammate sees cards in the owner\'s order',function()
  local old={play={{id=1},{id=2},{id=3}},jokers={{id=7},{id=8},{id=9}},hand={}}
  local merged=Q.merge_frame(old,{play={{id=3},{id=1}},jokers={{id=9},{id=8},{id=7}},hand={}})
  local function ids(list)local out={};for i,d in ipairs(list)do out[i]=d.id end;return table.concat(out,',')end
  assert(ids(merged.jokers)=='9,8,7','moved Jokers kept their old order')
  assert(ids(merged.play)=='3,2,1','a lost card did not keep its place')
end)
test('a scoring text is recorded when it appears and brings its own wobble',function()
  local stub,queue=function()end,{}
  local G={TIMERS={REAL=10},SPEEDFACTOR=2,SETTINGS={GAMESPEED=1},hand={cards={}},jokers={cards={}},play={},
    E_MANAGER=setmetatable({},{__index={add_event=function(_,e)queue[#queue+1]=e end}})}
  local Card={juice_up=stub,highlight=stub}
  local card=setmetatable({sort_id=5},{__index=Card});G.play.cards={card}
  local t={run_id='run',me='a',local_scoring=true,native_tape={at=10,events={}},sequence=Q,
    visual={seats=function()return {}end},loc=function(k)return k end}
  local env=setmetatable({TRINITY=t,CardArea={draw=stub},Card=Card,Game={update=stub},UIBox=stub,G=G,
    card_eval_status_text=function(c)G.E_MANAGER:add_event{func=function()c:juice_up(.6,.1);return true end}end},{__index=_G})
  local chunk=assert(loadfile('Trinity/presentation.lua'));setfenv(chunk,env);chunk()
  env.card_eval_status_text(card,'chips',11);env.card_eval_status_text(card,'mult',4)
  assert(#t.native_tape.events==0 and #queue==2,'recorded while it was only queued')
  G.TIMERS.REAL=11;queue[1].func();G.TIMERS.REAL=12;queue[2].func()
  local tape=t.native_tape.events
  assert(#tape==2 and tape[1].kind=='status'and tape[2].kind=='status','the wobble was recorded a second time')
  assert(tape[1].at==1 and tape[2].at==2 and tape[1].amt==11 and tape[2].amt==4 and tape[1].pace==2)
  card:juice_up(.1);assert(#tape==3 and tape[3].kind=='juice','a wobble of its own was lost')
end)
test('native presentation events retain display values while rejecting executable and oversized data',function()
  local e=Q.clean_event{kind='status',at=.3,area='jokers',index=1,eval='extra',extra={message='+10',func=function()end,colour={1,.2,.3,1}}}
  assert(e.extra.message=='+10'and not e.extra.func and e.extra.colour[2]==.2)
  assert(not Q.clean_event{kind='score',at=0})
  assert(not Q.clean_event{kind='juice',at=0/0,area='play',index=1})
  local held=Q.clean_event{kind='status',at=0,area='hand',index=1,id=77,eval='h_x_mult',amt=1.5}
  assert(held and held.amt==1.5 and not held.id,'a held bonus is missing or names its hidden card')
  assert(not Q.clean_event{kind='status',at=0,area='hand',index=2,eval='chips'})
  assert(not Q.clean_event{kind='juice',at=0,area='hand',index=1})
  local hand=Q.clean_event{kind='hand',at=0,values={chips=10,mult=2,handname='Pair',run='secret'}}
  assert(hand.values.chips==10 and not hand.values.run)
end)
test('unchanged vote probes allocate zero native objects over ten thousand frames',function()
  local t={visual=V,flow={native_key=function()return 'fixture'end}}
  local env=setmetatable({TRINITY=t,G={FUNCS={}},Moveable=function()error('native object leaked')end,Sprite=function()error('sprite leaked')end},{__index=_G})
  env._G=env;local chunk=assert(loadfile('Trinity/preview_ui.lua'));setfenv(chunk,env);chunk()
  local source={members={a={connected=true},b={connected=true}},view={phase='BLIND_ACTIVE',players={a={entered=true,hands=3},b={entered=true,hands=3}}}}
  for i=1,10000 do local nodes,signature=t.vote_ui_nodes(source,'hand','fixture',true);assert(#nodes==0 and #signature>0)end
end)

test('session dispatches one native owner at a time and cannot bypass observer acknowledgements',function()
  local A=assert(loadfile('Trinity/authority.lua'))();local s=A.new('sequence',{'a','b'});A.open(s,1,10)
  assert(A.enter(s,'a',1,4,10));assert(A.enter(s,'b',1,4,10))
  local sent={};local t={A=A,sequence=Q,authority=s,me='a',host='a',lobby='lobby',run_id='sequence',in_run=true,
    native_receive=function()return 0 end,members={a={connected=true},b={connected=true}},
    STEAMNET={send=function(id,m)sent[#sent+1]={id=id,msg=m};return true end}}
  local env=setmetatable({TRINITY=t,G={TIMERS={REAL=0}},require=function(name)if name=='json'then return {}else return require(name)end end},{__index=_G})
  local chunk=assert(loadfile('Trinity/session.lua'));setfenv(chunk,env);chunk();t.publish=function()t.view=A.view(s)end
  local function send(id,kind,d)d=d or {};d.run=s.run;d.round=1;t.handle(id,{protocol=1,lobby='lobby',run=s.run,kind=kind,data=d})end
  send('a','begin',{action='a',volley=0});send('b','begin',{action='b',volley=0})
  assert(t.granted.action=='a'and #sent==0 and Q.current(s)=='a')
  send('b','begin',{action='b',volley=0});assert(#sent==0,'Queued seat received early grant')
  send('b','score',{action='b',score=99,hands=3,category='Pair',fingerprint=string.rep('a',64)})
  assert(s.total==0 and s.players.b.pending=='b','Queued hand scored early')
  local function score(id,value)send(id,'score',{action=id,score=value,hands=3,category='Pair',fingerprint=string.rep('a',64)})end
  local function ack(id,index,phase)send(id,'presentation_ack',{volley=1,index=index,phase=phase or 'player'})end
  score('a',10);assert(Q.current(s)=='a'and s.total==10 and s.phase=='BLIND_ACTIVE');ack('a',1);assert(Q.current(s)=='a');ack('b',1)
  assert(Q.current(s)=='b'and sent[#sent].msg.kind=='grant'and sent[#sent].msg.data.action=='b')
  score('b',15);ack('a',2);ack('b',2);assert(s.presentation_state.phase=='summary'and s.total==25 and s.phase=='BLIND_COMPLETE')
  ack('a',3,'summary');ack('b',3,'summary');assert(not s.presentation and s.players.a.hands==3 and s.players.b.hands==3)
end)

test('a rejected Blind choice is answered with its reason instead of dropped',function()
  local A=assert(loadfile('Trinity/authority.lua'))();local F=assert(loadfile('Trinity/flow.lua'))()
  local s=A.new('blind',{'a','b'})
  F.capture(s,'1:Small',1,{Small='bl_small',Big='bl_big',Boss='bl_wall'},{})
  local sent={}
  local t={A=A,flow=F,authority=s,me='a',host='a',lobby='lobby',run_id='blind',in_run=true,
    members={a={connected=true},b={connected=true}},
    message=function(msg)return msg end,debug=function()end,
    STEAMNET={send=function(id,m)sent[#sent+1]={id=id,msg=m};return true end}}
  local env=setmetatable({TRINITY=t,G={TIMERS={REAL=0},STATE=3,STATES={BLIND_SELECT=3},GAME={round=1,
    blind_on_deck='Small',round_resets={blind_choices={Small='bl_small',Big='bl_big',Boss='bl_wall'},blind_tags={}}}},
    require=function(name)if name=='json'then return {}else return require(name)end end},{__index=_G})
  local chunk=assert(loadfile('Trinity/session.lua'));setfenv(chunk,env);chunk()
  t.publish=function() end
  t.handle('b',{protocol=1,lobby='lobby',kind='choice',data={key='1:Big',action='select',signature='x'}})
  assert(#sent==1 and sent[1].id=='b' and sent[1].msg.kind=='error' and sent[1].msg.data.reason,'stale choice was dropped')
  t.handle('a',{protocol=1,lobby='lobby',kind='choice',data={key='1:Big',action='select',signature='x'}})
  assert(t.status and t.status:find('Blind selection changed',1,true),'own rejected choice stayed silent')
  t.handle('b',{protocol=1,lobby='lobby',kind='choice',data={key='1:Small',action='select',signature=s.plan.signature}})
  assert(s.votes.b=='select','valid choice did not reach the ledger')
end)

test('public hand frames retain played identities through destruction without exposing hidden cards',function()
  local old={play={{id=1,front='S_K'},{id=2,front='H_K'}},jokers={{id=3,key='j_joker'}}}
  local new={play={{id=2,front='H_K',center='m_gold'}},jokers={{id=3,key='j_joker',debuff=true}}}
  local merged=Q.merge_frame(old,new)
  assert(#merged.play==2 and merged.play[1].id==1 and merged.play[2].center=='m_gold')
  assert(#merged.jokers==1 and merged.jokers[1].debuff)
  local e=Q.clean_event{kind='motion',action='shatter',at=.2,area='play',index=1,id=1}
  assert(e and e.id==1 and e.action=='shatter')
  assert(not Q.clean_event{kind='motion',action='calculate_joker',at=.2,area='jokers',index=1,id=3})
end)

test('shared Joker edition presentation is bounded to its dedicated slot',function()
  assert(Q.clean_event{kind='status',at=.2,area='coop',index=1,eval='jokers',extra={message='X1.5'}})
  assert(not Q.clean_event{kind='juice',at=.2,area='coop',index=2})
end)

test('cancelled current native stage can finish without a score or public frame',function()
  local s={players={a={},b={}},round=1,volley=1,seq=0,total=0};local m={a={connected=true},b={connected=true}}
  Q.start(s,{a={},b={}});assert(Q.cancel(s,'a'));assert(s.presentation_state.canceled)
  for id in pairs(m)do assert(Q.ack(s,id,{round=1,volley=1,index=1,phase='player'}))end
  local _,id=Q.advance(s,m);assert(id=='b'and not s.presentation_state.canceled and s.total==0)
end)

test('a Blind tap keeps a request, repeats it at most twice and stops on its own ballot',function()
  local requests,errors,vanilla={},{},0
  local T={me='a',host='a',run_id='run',in_run=true,members={a={connected=true},b={connected=true}},
    view={plan={signature='sig',key='1:Small'}},requests=requests,
    active=function()return true end,is_host=function()return true end,connected=function()return true end,
    loc=function(key)return key end,message=function(msg)return msg end,
    error=function(msg)errors[#errors+1]=msg end,
    request=function(kind,data)requests[#requests+1]={kind=kind,data=data} end,
    metadata=function()return {}end,
    flow={native_key=function()return '1:Small'end,capture=function()return false end,capture_native=function()return false end},
    visual={seats=function(players)local ids={};for id in pairs(players)do ids[#ids+1]=id end;table.sort(ids);return ids end}}
  local blind_stub=function()vanilla=vanilla+1 end
  local env=setmetatable({TRINITY=T,CardArea={shuffle=function()end},Blind={set_blind=function()end},Card={},
    Game={update_draw_to_hand=function()end,update_hand_played=function()end,start_run=function()end,delete_run=function()end},
    get_blind_amount=function()return 0 end,pseudoseed=function()end,create_card_for_shop=function()end,
    get_pack=function()end,end_round=function()end,save_run=function()end,remove_save=function()end,SMODS={},
    G={STAGE=3,STAGES={RUN=3,MAIN_MENU=1},STATE=3,STATES={BLIND_SELECT=3,RUN=3,SELECTING_HAND=2,SHOP=4},TIMERS={REAL=0},
      CONTROLLER={locked=false},GAME={round=1,round_resets={ante=1}},SETTINGS={GAMESPEED=1},
      FUNCS={select_blind=blind_stub,skip_blind=blind_stub,play_cards_from_highlighted=function()end,
        can_play=function()end,discard_cards_from_highlighted=function()end,toggle_shop=function()end,
        reroll_boss=function()end}},
    require=function(name)if name=='json'then return {}else return require(name)end end},{__index=_G})
  local chunk=assert(loadfile('Trinity/gameplay.lua'));setfenv(chunk,env);chunk()
  local G=env.G
  G.FUNCS.select_blind({})
  assert(#requests==1 and requests[1].kind=='choice' and T.blind_intent,'tap was not registered')
  T.update_blind_intent();assert(#requests==1)
  T.view={plan={signature='sig',key='1:Small'},ballot_key='1:Small',ballot_signature='sig',
    players={a={},b={}},ballots={{seat=1,action='select'}}}
  T.update_blind_intent();assert(T.blind_intent==nil and #requests==1,'retry outlived the own ballot')
  T.view={plan={signature='sig',key='1:Small'},ballot_key='1:Small',ballot_signature='sig',
    players={a={},b={}},ballots={}}
  G.FUNCS.select_blind({});assert(#requests==2)
  G.TIMERS.REAL=G.TIMERS.REAL+1.1;T.update_blind_intent();assert(#requests==3)
  G.TIMERS.REAL=G.TIMERS.REAL+1.1;T.update_blind_intent();assert(#requests==4)
  G.TIMERS.REAL=G.TIMERS.REAL+1.1;T.update_blind_intent()
  assert(T.blind_intent==nil and #requests==4 and errors[#errors]:find('tap again',1,true),'retry kept running')
  T.view={}
  local before=#requests
  G.FUNCS.select_blind({})
  assert(T.blind_intent and vanilla==0 and #requests==before+1 and requests[#requests].kind=='status','missing plan was swallowed')
  T.update_blind_intent()
  -- A guest can reach the next Blind before the host: the old plan and its old
  -- unanimous choice are still in view, and a vote for them would be refused.
  T.blind_intent=nil;errors={}
  T.view={plan={key='0:Boss',signature='old'},players=T.view.players,ballots={}};T.choice={key='0:Boss',signature='old'}
  before=#requests;G.FUNCS.select_blind({});G.TIMERS.REAL=G.TIMERS.REAL+6;T.update_blind_intent()
  for i=before+1,#requests do assert(requests[i].kind~='choice','voted on the previous Blind')end
  assert(T.blind_intent and #errors==0,'an early tap was lost')
  before=#requests;T.view.plan={key=T.flow.native_key(G.GAME),signature='new'};T.update_blind_intent()
  assert(#requests==before+1 and requests[#requests].kind=='choice'and requests[#requests].data.signature=='new','the kept tap was not sent')
  T.choice=nil
  T.view=nil;T.update_blind_intent();assert(T.blind_intent==nil,'a vanished view kept the intent')
end)

test('a presentation still acknowledges on the Blind screen without a display',function()
  local requests={}
  local t={run_id='run',me='a',view={players={a={},b={}},presentation={round=1,volley=1,index=1,phase='summary',summary_seconds=0}},
    active=function()return true end,
    request=function(kind,data)requests[#requests+1]={kind=kind,data=data} end,
    visual={seats=function(players)local ids={};for id in pairs(players)do ids[#ids+1]=id end;table.sort(ids);return ids end},
    sequence={quiet_seconds=0,max_events=512},loc=function(k)return k end,
    native_display={key='stale'}}
  local stub=function()end
  local env=setmetatable({TRINITY=t,
    CardArea={draw=stub,shuffle=stub,add_to_highlighted=stub,remove_from_highlighted=stub,sort=stub},
    Card={juice_up=stub,add_to_deck=stub},Game={update=stub,start_run=stub,update_draw_to_hand=stub,update_hand_played=stub},
    card_eval_status_text=stub,Sprite=stub,UIBox=stub,Moveable=stub,
    G={TIMERS={REAL=10},STATE=3,STATES={BLIND_SELECT=3},SETTINGS={GAMESPEED=1},play={cards={}},hand={cards={}},jokers={cards={}},consumeables={cards={}}},
    love={graphics={setColor=stub},math={random=function()return 1 end},timer={getTime=function()return 0 end}},
    copy_table=function(v)return v end},{__index=_G})
  local chunk=assert(loadfile('Trinity/presentation.lua'));setfenv(chunk,env);chunk()
  t.presentation_update(t)
  local ack
  for _,r in ipairs(requests)do if r.kind=='presentation_ack'then ack=r end end
  assert(ack and ack.data.phase=='summary','a finished presentation was not acknowledged on the Blind screen')
  assert(t.native_display==nil,'the stale display was kept on the Blind screen')
end)

local function speed_fixture()
  local stub=function()end
  local G={TIMERS={REAL=10},SETTINGS={GAMESPEED=1},play={cards={}},hand={cards={}},jokers={cards={}},consumeables={cards={}}}
  local t={run_id='run',me='a',view={round=1,volley=1,presentation={index=1}},preview_serial=0,
    sequence={summary_seconds=0,max_events=512,clean_event=function(e)return e end,merge_frame=function(a,b)return a or b end},
    preview={begin_frame=function()return {round=1,volley=1,play={}} end,
      capture=function()return {round=1,volley=1,play={}} end},
    is_host=function()return true end,request=stub,loc=function(k)return k end,native_receive=stub,
    visual={seats=function()return {} end}}
  local env=setmetatable({TRINITY=t,CardArea={draw=stub},Card={juice_up=stub},Game={update=stub},
    card_eval_status_text=stub,UIBox=stub,copy_table=function(v)return v end,G=G},{__index=_G})
  local chunk=assert(loadfile('Trinity/presentation.lua'));setfenv(chunk,env);chunk()
  return t,G
end

test('native presentation never writes Balatro\'s game-speed setting',function()
  local t,G=speed_fixture()
  G.SETTINGS.GAMESPEED=1
  t.native_begin()
  assert(G.SETTINGS.GAMESPEED==1,'native_begin changed the game-speed setting')

  t.native_finish()
  assert(G.SETTINGS.GAMESPEED==1,'native_finish changed the game-speed setting')
  t.native_tape={round=1,volley=1,index=1,at=0,events={},sent=0}
  t.native_reset()
  assert(G.SETTINGS.GAMESPEED==1,'native_reset changed the game-speed setting')
end)

test('a nil or legacy fractional game speed is repaired before the native update',function()
  local t,G=speed_fixture()
  G.SETTINGS.GAMESPEED=nil
  assert(t.repair_gamespeed() and G.SETTINGS.GAMESPEED==1,'a nil speed was not repaired')
  G.SETTINGS.GAMESPEED=nil
  assert(t.repair_gamespeed() and G.SETTINGS.GAMESPEED==1,'a second nil speed was not repaired')
  for _,speed in ipairs({.375,.75,1.5,3})do
    local f,fg=speed_fixture()
    fg.SETTINGS.GAMESPEED=speed
    assert(f.repair_gamespeed() and fg.SETTINGS.GAMESPEED==1,'the legacy value '..speed..' was not repaired')
  end
  local f,fg=speed_fixture()
  fg.SETTINGS.GAMESPEED=2
  assert(not f.repair_gamespeed() and fg.SETTINGS.GAMESPEED==2,'a valid speed was changed')
  fg.SETTINGS.GAMESPEED=.75
  assert(not f.repair_gamespeed() and fg.SETTINGS.GAMESPEED==.75,'a later modded speed was changed')
end)

test('observer acknowledgement ignores legacy playback speeds at the original timing',function()
  local t,G=speed_fixture()
  local p={done=true,events=1}
  for _,speed in ipairs({.001,.75,1,64})do
    local stream={at=10,speed=speed,wait=.2,cursor=1,events={{at=.4}}}
    G.TIMERS.REAL=10.89;assert(not t.presentation_ready(p,stream),'legacy speed rushed the acknowledgement')
    G.TIMERS.REAL=10.91;assert(t.presentation_ready(p,stream),'legacy speed delayed the acknowledgement')
  end
end)

test('an observer finishes a hand only after its last effect was readable',function()
  local t,G=speed_fixture()
  local stream={at=10,wait=.2,cursor=1,events={{at=.4}}}
  local p={done=true,events=1}
  G.TIMERS.REAL=10.85;assert(not t.presentation_ready(p,stream),'acked before the last text was readable')
  G.TIMERS.REAL=10.95;assert(t.presentation_ready(p,stream),'waited too long')
  assert(not t.presentation_ready({done=false,events=1},stream),'acked a stage that is still running')
  stream.cursor=0;assert(not t.presentation_ready(p,stream),'acked with events left')
  -- The finished sum counts down for half a second at normal speed.
  stream.cursor=1;stream.events[1].config={drain=1}
  assert(not t.presentation_ready(p,stream),'the sum was cut off');G.TIMERS.REAL=11.15;assert(t.presentation_ready(p,stream))
end)

test('a teammate hand runs a moment behind and widens that distance only for a slow line',function()
  local t,G=speed_fixture()
  t.me='b';t.host='a';t.sequence=Q;t.preview={clean=function(f)return f end};t.is_host=function()return false end
  t.visual.seats=function()return {'a','b'}end
  t.view={round=1,volley=1,players={},presentation={round=1,volley=1,index=1,seat=1,phase='player'}}
  local function packet(offset,...)
    local events={};for i,at in ipairs({...})do events[i]={kind='juice',at=at,area='play',index=1}end
    assert(t.native_receive('a',{round=1,volley=1,frame={round=1,volley=1,play={},jokers={},hand={}},offset=offset,events=events},false))
  end
  G.TIMERS.REAL=10;packet(0,0);local stream=t.native_streams.a;local usual=stream.wait
  assert(usual>.12 and usual<=.25,'two packets do not fit into the head start')
  G.TIMERS.REAL=10.2;packet(1,.1,.15);assert(stream.wait==usual,'a punctual packet moved the hand')
  G.TIMERS.REAL=10.7;packet(3,.3);assert(stream.wait>=.4 and stream.wait<.5,'a late effect is not shown at its own distance')
  G.TIMERS.REAL=40;packet(4,.4);assert(stream.wait<=.6,'a lost line stops the hand')
end)

test('the score field of a teammate hand keeps only Balatro\'s own sounds and pulses',function()
  local e=Q.clean_event{kind='hand',at=1,values={chips=5},config={sound='button',volume=.4,pitch=9,nopulse=true,status='+15',func=function()end,drain=4}}
  assert(e.config.sound=='button'and e.config.volume==.4 and not e.config.pitch and e.config.nopulse and e.config.status=='+15'and e.config.drain==4 and not e.config.func)
  e=Q.clean_event{kind='hand',at=1,values={},config={sound='../music',drain=1/0,status=('x'):rep(99)}}
  assert(not e.config.sound and not e.config.drain and not e.config.status)
  assert(Q.clean_event{kind='motion',at=0,area='play',index=1,action='land'})
end)
test('leaving clears a pending Boss reroll and the Blind intent',function()
  local t={host='a',me='a',run_id='r',in_run=true,handed_over=true,members={},
    is_host=function()return true end,clear_visuals=function()end,lan_scan_stop=function()end,
    cancel_code_search=function()end,broadcast=function()end,preview_ui_remove=function()end,
    STEAMNET={kind='lan',set_connect=function()end,close=function()end,directory_close=function()end},
    preview_focus='x',boss_pending={id='old'},boss_queue={},boss_granted={},
    blind_intent={key='1:Small'},blind_choice_status='waiting'}
  local env=setmetatable({TRINITY=t,
    G={TIMERS={REAL=0},STATE=3,STATES={BLIND_SELECT=3},SETTINGS={}},
    require=function(name)if name=='json'then return {}else return require(name)end end},{__index=_G})
  local chunk=assert(loadfile('Trinity/session.lua'));setfenv(chunk,env);chunk()
  t.leave()
  assert(t.boss_pending==nil and t.boss_granted==nil and t.blind_intent==nil and t.blind_choice_status==nil,
    'leave kept stale Blind/Boss state for the next run')
end)

test('a vote circle sits on the chosen Blind button, moves with the vote and is not rebuilt',function()
  local made,removed,cfg=0,0
  local skip={config={button='skip_blind'}};local play={config={button='select_blind'}}
  local box={UIRoot={config={},children={{config={},children={skip}},play}}}
  local t={me='a',flow={native_key=function()return '1:Small'end},visual=V,loc=function(k)return k end}
  local function states()return {click={},drag={},hover={},collide={}}end
  local g={UIT={ROOT=1,C=1,T=2,O=3,R=4},C={},STATE=3,STATES={BLIND_SELECT=3},blind_select={},blind_select_opts={small=box},GAME={blind_on_deck='Small'}}
  local env=setmetatable({TRINITY=t,G=g,Moveable=function()return {states=states(),juice_up=function()end}end,
    UIBox=function(a)made=made+1;cfg=a.config;return {states=states(),remove=function(self)self.REMOVED=true;removed=removed+1 end}end},{__index=_G})
  env._G=env;local chunk=assert(loadfile('Trinity/preview_ui.lua'));setfenv(chunk,env);chunk()
  local ballots={{seat=1,action='select'}}
  local source={members={a={connected=true},b={connected=true}},view={phase='BLIND_SELECT',players={a={},b={}},
    plan={signature='sig'},ballot_key='1:Small',ballot_signature='sig',ballots=ballots}}
  for _=1,50 do t.vote_badges_update(source)end
  assert(made==1 and cfg.major==play and t.vote_badges.select.seats[1] and not t.vote_badges.skip)
  assert(t.vote_badges.select.states.click.can==false,'the circle would swallow a tap on the button')
  ballots[1].action='skip';ballots[2]={seat=2,action='skip'};t.vote_badges_update(source)
  assert(removed==1 and made==2 and cfg.major==skip and t.vote_badges.skip.seats[1] and t.vote_badges.skip.seats[2] and not t.vote_badges.select)
  g.blind_select_opts.small={UIRoot=box.UIRoot};t.vote_badges_update(source);assert(made==3 and removed==2,'a rebuilt Blind box kept the old circle')
  g.STATE=1;t.vote_badges_update(source);assert(removed==3 and not next(t.vote_badges))
end)

test('the Blind rows name the player and the picked Blind',function()
  local t={me='a',flow={native_key=function()return '1:Small'end},visual=V,
    members={a={connected=true,name='Anna'},b={connected=true,name='Ben'}},
    loc=function(key)return key end,message=function(msg)return msg end}
  local node=function(str)return {n=0,config={text=str}}end
  local env=setmetatable({TRINITY=t,G={UIT={C=1,T=2,O=3,R=4},C={GREEN={},RED={},ORANGE={},UI={}}},
    text=function(str,scale)return {n=0,config={text=str,scale=scale}}end,
    row=function(nodes)return {nodes=nodes}end,Sprite=function()return {}end,
    Moveable=function()return {states={click={},drag={},hover={},collide={}},juice_up=function()end}end,
    prep_draw=function()end,require=function(name)return name=='utf8'and {len=function(s)return #s end,offset=function(_,n)return n end}or require(name)end},{__index=_G})
  env._G=env;local chunk=assert(loadfile('Trinity/preview_ui.lua'));setfenv(chunk,env);chunk()
  local source={members=t.members,view={phase='BLIND_SELECT',
    players={a={},b={}},plan={signature='sig',key='1:Small'},ballot_key='1:Small',ballot_signature='sig',
    ballots={{seat=1,action='select'}}}}
  local nodes=t.vote_ui_nodes(source,'blind','1:Small')
  local texts={}
  local function walk(list)
    for _,item in ipairs(list or {})do
      if type(item)=='table'then
        if item.config and type(item.config.text)=='string'then texts[#texts+1]=item.config.text end
        if item.nodes then walk(item.nodes)end
      end
    end
  end
  walk(nodes)
  local joined=table.concat(texts,'|')
  assert(joined:find('Anna|blind_small',1,true),'the picked Blind is not named for the partner')
  assert(joined:find('Ben|vote_pending',1,true),'the waiting seat is not named')
end)

local function gameplay_fixture(select_stub,delete_stub)
  local stub=function()end
  local t={me='a',host='a',run_id='run',in_run=true,members={a={connected=true},b={connected=true}},
    active=function()return true end,is_host=function()return true end,
    request=stub,error=function()end,message=function(msg)return msg end,loc=function(key)return key end,
    visual={seats=function(players)local ids={};for id in pairs(players)do ids[#ids+1]=id end;table.sort(ids);return ids end},
    flow={native_key=function()return '1:Small'end,capture=function()return false end,capture_native=function()return false end},
    choice={key='1:Small',on_deck='Small',action='select',blind='bl_small'},apply_mail=stub,
    metadata=function()return {}end}
  local env=setmetatable({TRINITY=t,CardArea={shuffle=stub},Blind={set_blind=stub},Card={},refs={select=stub,skip=stub},
    Game={update_draw_to_hand=stub,update_hand_played=stub,start_run=stub,delete_run=delete_stub or stub,update=stub},
    get_blind_amount=function()return 0 end,pseudoseed=stub,create_card_for_shop=stub,get_pack=stub,
    end_round=stub,save_run=stub,remove_save=stub,SMODS={},number_format=function(n)return tostring(n)end,
    G={STAGE=3,STAGES={RUN=3,MAIN_MENU=1},STATE=3,STATES={BLIND_SELECT=3,RUN=3,SELECTING_HAND=2,SHOP=4},
      TIMERS={REAL=0},CONTROLLER={locked=false},SETTINGS={GAMESPEED=1},blind_select={},blind_select_opts={small={}},
      P_BLINDS={bl_small={}},GAME={round=1,round_resets={ante=1,blind_choices={Small='bl_small'}}},
      FUNCS={play_cards_from_highlighted=stub,select_blind=select_stub or stub,skip_blind=stub,can_play=stub,toggle_shop=stub,reroll_boss=stub}},
    require=function(name)if name=='json'then return {}else return require(name)end end},{__index=_G})
  local chunk=assert(loadfile('Trinity/gameplay.lua'));setfenv(chunk,env);chunk()
  return t,env.G,env
end

test('deleting a run clears the team objects before the native CardArea pass',function()
  local order={}
  local t,G,env=gameplay_fixture(nil,function()order[#order+1]='delete'end)
  t.active=function()return false end
  t.coop_remove=function()order[#order+1]='remove'end
  env.Game.delete_run(env.Game)
  assert(order[1]=='remove'and order[2]=='delete','the team slot survived into the destructive native pass')
end)

test('a unanimous Blind choice is applied exactly once',function()
  local selects=0
  local t,G,env=gameplay_fixture(function()selects=selects+1 end)
  t.gameplay_update();assert(selects==1,'a unanimous choice was not applied exactly once')
  t.gameplay_update();assert(selects==1,'the same choice was applied twice')
  -- The shared plan may only sync the choices; rebuilding the native Blind
  -- cards rendered blank and swallowed every tap.
  G.GAME.round_resets.blind_choices={Small='x',Big='y'}
  G.GAME.round_resets.blind_tags={Small='old'}
  G.STATE=G.STATES.BLIND_SELECT
  t.view={plan={ante=1,key='1:Small',signature='plan',
    choices={Small='bl_small',Big='bl_big',Boss='bl_wall'},tags={Small='t1',Big='t2'}}}
  env.UIBox=function()error('rebuilt the native Blind cards')end
  t.update_blind_plan()
  local r=G.GAME.round_resets
  assert(r.blind_choices.Boss=='bl_wall' and r.blind_choices.Small=='bl_small','shared Blind choices were not synced')
  assert(r.blind_tags.Small=='t1' and r.blind_tags.Big=='t2','shared Blind tags were not synced')
end)

test('the panel counts the seats of this run and never squeezes four votes into one row',function()
  local t={visual=V,flow={native_key=function()return 'k'end},loc=function(key)return key end,lobby_capacity=function()return 4 end}
  local moveable=function()return {states={click={},drag={},hover={},collide={}},juice_up=function(self)self.juiced=true end}end
  local env=setmetatable({TRINITY=t,G={UIT={C=1,T=2,O=3,R=4},C={GREEN={},RED={},ORANGE={},UI={}},FUNCS={}},Sprite=moveable,Moveable=moveable,require=function(name)return name=='utf8'and {len=function(s)return #s end,offset=function(_,n)return n end}or require(name)end},{__index=_G})
  env._G=env;local chunk=assert(loadfile('Trinity/preview_ui.lua'));setfenv(chunk,env);chunk()
  for n=2,4 do
    assert(t.seat_total({run_id='r'},n)==n,'a run of '..n..' was shown as four seats')
    local source={members={},view={phase='SHOPS',round=1,players={}}}
    for i=1,n do source.members['p'..i]={connected=true,name='P'..i};source.view.players['p'..i]={ready=i==1}end
    local function marks()
      local all={}
      for _,r in ipairs(t.vote_ui_nodes(source,'shop'))do
        local here=0
        for _,column in ipairs(r.nodes)do local object=column.nodes and column.nodes[1]and column.nodes[1].config.object
          if object then here=here+1;all[#all+1]=object end end
        assert(here<=1,'two votes share a row')
      end
      return all
    end
    local first=marks();assert(#first==n and first[1].juiced and not first[2].juiced,'a new vote is not highlighted')
    assert(not marks()[1].juiced,'an old vote jumps again on every redraw')
  end
  assert(t.seat_total({},2)==4,'an open lobby hides its free seats')
end)

test('a card copy leaves for the teammate without touching deck, sort order or Joker pool',function()
  local made,events={}, {}
  local G={ROOM={T={w=20,h=12}},CARD_W=1,CARD_H=1.4,sort_id=7,GAME={used_jokers={j_joker=true}},P_CARDS={},
    E_MANAGER={add_event=function(_,e)events[#events+1]=e end}}
  local t={};local stub=function()end
  local function states()return {click={},drag={},hover={},collide={}}end
  local env=setmetatable({TRINITY=t,G=G,play_sound=stub,Event=function(e)return e end,
    Card=function(x,y,w,h,front,center)
      G.sort_id=G.sort_id+1;G.GAME.used_jokers[center.key]=true
      local c={ID=50,T={x=x,y=y,w=w,h=h},VT={},states=states(),config={center=center}}
      function c:remove()self.REMOVED=true;G.GAME.used_jokers[center.key]=nil end
      made[#made+1]=c;return c
    end},{__index=_G})
  local chunk=assert(loadfile('Trinity/motion.lua'));setfenv(chunk,env);chunk()
  assert(t.motion.owner('765:3:12')=='765' and not t.motion.owner('x'))
  local card={T={x=1,y=2,w=1,h=1.4},VT={x=1,y=2,r=0,scale=1},config={center={key='j_blueprint'},card={}},facing='front'}
  t.preview_canvases={b={VT={x=15,y=5,w=3,h=1}}}
  local copy=t.motion.depart(card,'b')
  assert(copy.T.x==16 and copy.T.x~=copy.VT.x and copy.VT.x==1,'the copy does not travel from the card to the teammate')
  assert(G.sort_id==7 and not G.GAME.used_jokers.j_blueprint and not copy.area and copy.states.click.can==false)
  assert(events[1].blocking==false and events[1].func()and copy.REMOVED and G.GAME.used_jokers.j_joker)
end)

test('offer popup picks oldest offer, enforces host rules, avoids per-frame rebuilds and handles double-click',function()
  local boxes,removed,sounds,requests=0,0,0,{}
  local G={STAGE=1,STAGES={RUN=1},STATE=2,STATES={SHOP=2,BLIND_SELECT=3},TIMERS={REAL=1},
    UIT={R=1,C=2,T=3,O=4,ROOT=5},C={BLACK={},WHITE={},GREEN={},RED={},UI={TEXT_LIGHT={},BACKGROUND_INACTIVE={}}},
    CONTROLLER={locked=false},ROOM_ATTACH={T={w=20,h=12}},FUNCS={},
    consumeables={config={card_limit=2},cards={{},{}}}}
  local t={me='b',run_id='r',active=function()return true end,connected=function()return true end,
    members={a={name='Anna',connected=true},b={name='Ben',connected=true}},
    kit={row=function(n)return {nodes=n}end,text=function(s)return {text=s}end,button=function(fn,l,c)return {fn=fn,label=l,active=c~=false}end},
    request=function(kind,data)requests[#requests+1]={kind=kind,data=data}end,
    loc=function(k,...)local fmt={offer_money='%s offers $%s',offer_hand='%s offers 1 hand',offer_card='%s offers %s',offer_accept='Accept',offer_decline='Decline'};return fmt[k] and fmt[k]:format(...) or k end,
    fs={getInfo=function()return nil end},storage={path=function()return 'x'end},
    STEAMNET={kind='steam'},updater={update=function()end,signature=function()return ''end},
    view={round=1,phase='BLIND_ACTIVE',players={a={hands=3,money=10},b={hands=3,money=5}},offers={}}}
  local env=setmetatable({TRINITY=t,G=G,Game={update=function()end},
    love={system={getOS=function()return 'Windows'end,getClipboardText=function()return ''end}},
    create_UIBox_main_menu_buttons=function()return {nodes={{nodes={}}}}end,
    UIBox=function(args)boxes=boxes+1;return {alignment=args.config,T={w=3,h=1},remove=function(self)if not self.REMOVED then self.REMOVED=true;removed=removed+1 end end}end,
    play_sound=function()sounds=sounds+1 end,
    localize=function(v)if type(v)=='table'then return v.key end return tostring(v)end,
    require=function(n)if n=='utf8'then return {len=function(s)return #s end,offset=function(_,i)return i end}end;return require(n)end},{__index=_G})
  env._G=env;local chunk=assert(loadfile('Trinity/ui.lua'));setfenv(chunk,env);chunk()
  -- Oldest-first ordering (1-2 before 1-10), ignores own/canceled/stale offers.
  t.view.offers={
    ['a:1-10']={id='a:1-10',from='a',to='b',kind='money',amount=9,state='offered',round=1},
    ['a:1-2']={id='a:1-2',from='a',to='b',kind='hand',amount=1,state='offered',round=1},
    ['b:1-1']={id='b:1-1',from='b',to='a',kind='money',amount=1,state='offered',round=1},
    ['a:0-1']={id='a:0-1',from='a',to='b',kind='money',amount=1,state='offered',round=0},
  }
  local picked=t.offer_popup_pick(t.view,'b');assert(picked and picked.id=='a:1-2','did not pick oldest offer')
  -- Host-rule gating: blocked while scoring/hand_ready, full slot blocks accept only.
  local ca,cd=t.offer_popup_can(picked,t.view,'b',false,false,0);assert(ca and cd)
  t.view.players.b.hand_ready=true
  ca,cd=t.offer_popup_can(picked,t.view,'b',false,false,0);assert(not ca and not cd,'hand_ready must disable both buttons')
  t.view.players.b.hand_ready=nil
  local card_o={id='a:1-3',from='a',to='b',kind='consumable',item={key='c_fool',set='Tarot'},state='offered',round=1}
  ca,cd=t.offer_popup_can(card_o,t.view,'b',false,false,0);assert(not ca and cd,'full slot must disable accept and allow decline')
  card_o.item.edition={negative=true}
  ca,cd=t.offer_popup_can(card_o,t.view,'b',false,false,0);assert(ca and cd,'negative card fits with 0 free slots')
  -- Build once over 500 unchanged frames, one sound on appear.
  for _=1,500 do t.offer_popup_update() end
  assert(boxes==1 and sounds==1 and t.offer_popup_box~=nil,'popup rebuilt every frame')
  -- Double-click sends exactly one resolve_offer and closes immediately.
  G.FUNCS.trinity_offer_popup_accept();G.FUNCS.trinity_offer_popup_accept()
  assert(#requests==1 and requests[1].kind=='resolve_offer' and requests[1].data.id=='a:1-2' and requests[1].data.accept==true)
  assert(t.offer_popup_box==nil and removed==1)
  -- Removing the resolved offer reveals the next offer (a:1-10); overlay hides it.
  t.view.offers['a:1-2']=nil;t.waiting_transfer=nil
  t.offer_popup_update();assert(t.offer_popup_box~=nil and t.offer_popup_offer.id=='a:1-10' and boxes==2 and sounds==2)
  G.OVERLAY_MENU={};t.offer_popup_update();assert(t.offer_popup_box==nil and removed==2)
  G.OVERLAY_MENU=nil;t.offer_popup_update();assert(t.offer_popup_box~=nil)
  t.view.round=2;t.offer_popup_update();assert(t.offer_popup_box==nil,'stale round offer stayed visible')
end)

end
