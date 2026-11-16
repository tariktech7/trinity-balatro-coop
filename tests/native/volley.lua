return function(test)
local A=assert(loadfile('Trinity/authority.lua'))()
local X=assert(loadfile('Trinity/transactions.lua'))()
local S=assert(loadfile('Trinity/synergy.lua'))()
local function setup(n)
  local ids={};for i=1,n do ids[i]='p'..i end
  local s=A.new('run',ids);A.open(s,1,1000)
  for _,id in ipairs(ids) do assert(A.enter(s,id,1,4,1000)) end
  return s,ids
end
local function ready(s,id,action,volley) return A.hand_ready(s,id,{run=s.run,round=s.round,action=action or id,volley=volley or s.volley}) end
local function unready(s,id,action) return A.hand_unready(s,id,{run=s.run,round=s.round,action=action or id}) end
local function score(s,id,n,hands)
  return A.score(s,id,{run=s.run,round=s.round,action=id,score=n,hands=hands or 3,fingerprint=string.rep('a',64),category='Pair'})
end
test('2/3/4 players ready privately without spending then reserve every hand in one volley',function()
  for n=2,4 do local s,ids=setup(n)
    for i,id in ipairs(ids) do
      assert(ready(s,id));assert(s.players[id].hands==4 and not s.players[id].pending)
      if i<n then assert(not A.release_hands(s)) end
    end
    local grants=assert(A.release_hands(s));assert(s.volley==1)
    for _,id in ipairs(ids) do assert(grants[id].action==id and grants[id].volley==1);assert(s.players[id].hands==3 and not s.players[id].hand_ready) end
    assert(not A.release_hands(s));assert(A.hand_barrier(s).active)
  end
end)
test('withdrawing ready costs no hand; duplicate release/retry cannot spend twice',function()
  local s,ids=setup(2);assert(ready(s,ids[1]));assert(unready(s,ids[1]));assert(unready(s,ids[1]))
  assert(s.players[ids[1]].hands==4);assert(ready(s,ids[2]));assert(not A.release_hands(s))
  assert(ready(s,ids[1]));assert(A.release_hands(s));assert(ready(s,ids[1],ids[1],0))
  assert(not unready(s,ids[1]));assert(s.players[ids[1]].hands==3)
end)
test('exhausted players do not block; every player must enter the native Blind first',function()
  local s,ids=setup(3);assert(A.exhaust(s,ids[3],1))
  assert(ready(s,ids[1]));assert(ready(s,ids[2]));local grants=assert(A.release_hands(s));assert(not grants[ids[3]])
  s=A.new('run',{'a','b'});A.open(s,1,1000);assert(A.enter(s,'a',1,4,1000));assert(ready(s,'a'));assert(not A.release_hands(s))
  assert(A.enter(s,'b',1,0,1000));assert(A.release_hands(s))
end)
test('disconnect clears queued readiness and rejects delayed old-volley packets',function()
  local s,ids=setup(2);assert(ready(s,ids[1]));A.reset_hand_ready(s)
  assert(not s.players[ids[1]].hand_ready and s.players[ids[1]].hands==4 and s.volley==1)
  assert(not ready(s,ids[1],'old',0));assert(ready(s,ids[1],'new',1))
  assert(not A.hand_ready(s,'outsider',{run='run',round=1,action='x',volley=1}))
end)
test('volley waits for all native results even if its first result passes the target',function()
  local s,ids=setup(3);for _,id in ipairs(ids) do assert(ready(s,id)) end;assert(A.release_hands(s))
  assert(score(s,ids[1],1200));assert(s.phase=='BLIND_ACTIVE')
  assert(score(s,ids[2],100));assert(s.phase=='BLIND_ACTIVE')
  assert(score(s,ids[3],50));assert(s.phase=='BLIND_COMPLETE' and s.total==1350)
end)
test('ready locks transfers and an unfinished volley cannot release the next one',function()
  local s,ids=setup(2);s.players[ids[1]].money=5
  assert(ready(s,ids[1]));assert(not X.offer(s,ids[1],{to=ids[2],id='money',kind='money',amount=1}))
  assert(not X.offer(s,ids[2],{to=ids[1],id='hand',kind='hand'}))
  assert(ready(s,ids[2]));assert(A.release_hands(s));assert(score(s,ids[1],20))
  assert(ready(s,ids[1],'next'));assert(not A.release_hands(s));assert(score(s,ids[2],20))
  assert(ready(s,ids[2],'next'));assert(A.release_hands(s));assert(s.volley==2)
end)
test('host routes group grants only after all ready and acknowledges safe withdrawal',function()
  local savedT,savedG,preload,loaded=TRINITY,G,package.preload.json,package.loaded.json
  package.preload.json=function() return {} end;package.loaded.json=nil
  local s,ids=setup(2);local sent={}
  local t={A=A,me='host',host='host',lobby='lobby',run_id='run',authority=s,in_run=true,
    members={p1={connected=true},p2={connected=true}},STEAMNET={send=function(id,m)sent[#sent+1]={id=id,msg=m};return true end}}
  TRINITY=t;G={TIMERS={REAL=1}};assert(loadfile('Trinity/session.lua'))();t.publish=function()end
  local function packet(id,kind) t.handle(id,{protocol=1,lobby='lobby',run='run',kind=kind,data={run='run',round=1,action=id,volley=0}}) end
  packet('p1','begin');assert(#sent==0);packet('p1','unready_hand');assert(sent[1].msg.kind=='unready_result' and sent[1].msg.data.ok)
  sent={};packet('p1','begin');packet('p2','begin');assert(#sent==2)
  for _,m in ipairs(sent)do assert(m.msg.kind=='grant' and m.msg.data.volley==1)end
  packet('p1','begin');assert(s.players.p1.hands==3)
  TRINITY=savedT;G=savedG;package.preload.json=preload;package.loaded.json=loaded
end)
test('host recovers its own waiting input without attempting a Steam loopback rejection',function()
  local savedT,savedG,preload,loaded=TRINITY,G,package.preload.json,package.loaded.json
  package.preload.json=function()return {}end;package.loaded.json=nil
  local s=setup(2);local sent=0
  local t={A=A,me='p1',host='p1',lobby='lobby',run_id='run',authority=s,in_run=true,pending_action={id='a'},
    members={p1={connected=true},p2={connected=false}},STEAMNET={send=function()sent=sent+1 end}}
  TRINITY=t;G={TIMERS={REAL=20}};assert(loadfile('Trinity/session.lua'))();t.error=function(msg)t.status=msg end
  t.handle('p1',{protocol=1,lobby='lobby',run='run',kind='begin',data={run='run',round=1,action='a',volley=0}})
  assert(not t.pending_action and sent==0 and t.status=='A player is recovering')
  TRINITY=savedT;G=savedG;package.preload.json=preload;package.loaded.json=loaded
end)
test('four-player Relay Station bonus survives the first group until the next native reservation',function()
  local s,ids=setup(4);s.options.mode='trinity'
  S.metadata(s.players.p1,{jokers={{key='j_trinity_relay_station',uid='relay'}}})
  for _,id in ipairs(ids)do assert(ready(s,id))end;assert(A.release_hands(s))
  for _,id in ipairs(ids)do assert(score(s,id,20))end
  assert(s.commits==4 and s.hand_groups==1)
  for _,id in ipairs(ids)do assert(ready(s,id,'next'))end
  local grants=assert(A.release_hands(s));assert(grants.p2.mods.mult==15 and s.hand_groups==2)
end)
test('queued buffs expire after three released groups, not readiness resets or teammate commits',function()
  local s=setup(4);s.hand_groups=1;S.queue(s,{chips=20,target='p2'})
  s.commits=100;s.volley=99;local mods=S.consume_native(s,'p2');assert(mods.chips==20)
  S.queue(s,{chips=30,target='p2'});s.hand_groups=5
  mods=S.consume_native(s,'p2');assert(mods.chips==0 and #s.sy.pending==0)
end)
end
