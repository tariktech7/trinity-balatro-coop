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

end
