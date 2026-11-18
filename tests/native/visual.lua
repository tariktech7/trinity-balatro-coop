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
test('Blind indicators show disagreement without changing unanimous native vote rules',function()
  local A=assert(loadfile('Trinity/authority.lua'))();local F=assert(loadfile('Trinity/flow.lua'))()
  local s=A.new('run',{'b','a'});local members={a={connected=true},b={connected=true}}
  F.capture(s,'0:Small',1,{Small='bl_small',Big='bl_big',Boss='bl_wall'},{})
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


test('visual snapshots reject invalid seats, payloads and nonfinite score data',function()
  local v=view();v.show.participants={1,1};assert(not V.clean_show(v.show))
  v=view();v.show.results.s1.score=0/0;assert(not V.clean_show(v.show))
  v=view();v.show.results.s1.private='secret';local clean=V.clean_show(v.show);assert(not clean.results.s1.private)
end)
test('Joker previews validate keys, editions and bounds while concealing hidden centers',function()
  local f={seq=1,round=1,volley=1,phase='play',hand={},play={},jokers={{key='j_joker',edition='foil',debuff=true,private='secret'}}}
  local clean=assert(P.clean(f));assert(clean.jokers[1].key=='j_joker' and clean.jokers[1].debuff and not clean.jokers[1].private)
  f.jokers[1].edition='fake';assert(not P.clean(f));f.jokers[1].edition=nil;f.jokers[1].key='../../bad';assert(not P.clean(f))
  f.jokers={{}};assert(P.clean(f).jokers[1].key==nil)
  for i=1,64 do f.jokers[i]={key='j_joker'}end;assert(P.clean(f))
  f.jokers[65]={key='j_joker'};assert(not P.clean(f))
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
    assert(s.presentation_state.phase=='summary'and Q.summary_seconds==2)
    for j=1,n do assert(Q.ack(s,'p'..j,{round=1,volley=1,index=n+1,phase='summary'}))end
    assert(Q.advance(s,members));assert(not s.presentation and not s.presentation_state and s.total==123)
    for _,p in pairs(s.players)do assert(p.hands==3)end
  end
end)
test('native sequence freezes on disconnect and rejects stale acknowledgement epochs',function()
  local s={players={a={},b={}},round=2,volley=3,seq=0};local m={a={connected=true},b={connected=false}}
  Q.start(s,{a={},b={}});Q.finish(s,'a',0)
  assert(not Q.ack(s,'a',{round=1,volley=3,index=1,phase='player'}))
  assert(not Q.ack(s,'a',{round=2,volley=2,index=1,phase='player'}))
  for id in pairs(m)do assert(Q.ack(s,id,{round=2,volley=3,index=1,phase='player'}))end
  assert(not Q.advance(s,m));m.b.connected=true;local _,id=Q.advance(s,m);assert(id=='b')
end)
test('native presentation events retain display values while rejecting executable and oversized data',function()
  local e=Q.clean_event{kind='status',at=.3,area='jokers',index=1,eval='extra',extra={message='+10',func=function()end,colour={1,.2,.3,1}}}
  assert(e.extra.message=='+10'and not e.extra.func and e.extra.colour[2]==.2)
  assert(not Q.clean_event{kind='score',at=0})
  assert(not Q.clean_event{kind='juice',at=0/0,area='play',index=1})
  assert(not Q.clean_event{kind='status',at=0,area='hand',index=1,eval='chips'})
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

end
