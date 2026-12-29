return function(test)
local R=assert(loadfile('Trinity/recovery.lua'))()
local Q=assert(loadfile('Trinity/sequence.lua'))()
local STATES={SELECTING_HAND=1,HAND_PLAYED=2,DRAW_TO_HAND=3,SHOP=5,BLIND_SELECT=7,ROUND_EVAL=8}
local function copy(id,round,stage,hands,slot)return {id=id,run='r',round=round,stage=stage,hands=hands,slot=slot}end

test('a saved table is placed by its round and screen',function()
  local function at(state,round,slot)return R.native_position({STATE=state,GAME={round=round,blind_on_deck=slot,current_round={hands_left=3}}},STATES)end
  assert(at(1,2).stage==1 and at(1,2).hands==3 and at(1,2).round==2)
  assert(at(5,2).stage==2 and at(8,2).stage==2)
  assert(at(7,2,'Big').stage==3 and at(7,2,'Big').slot=='Big')
  assert(R.native_position({STATE=1},STATES)==nil and R.native_position(nil,STATES)==nil)
end)
test('the host accepts the same place or a slightly older copy, never a newer one',function()
  local active={round=2,stage=1}
  assert(R.distance(active,copy('a',2,1))==0)
  assert(R.distance(active,copy('a',1,3))==1 and R.distance(active,copy('a',1,2))==2)
  assert(R.distance(active,copy('a',1,1))==nil,'an unfinished earlier Blind cannot catch up')
  assert(R.distance(active,copy('a',2,2))==nil and R.distance(active,copy('a',3,1))==nil)
  local shop={round=2,stage=2};assert(R.distance(shop,copy('a',2,1))==1)
  local blind={round=2,stage=3,slot='Small'}
  assert(R.distance(blind,copy('a',2,3,0,'Small'))==0)
  assert(R.distance(blind,copy('a',2,3,0,'Big'))==nil,'a seat that already skipped is ahead')
  assert(R.distance({round=3,stage=3,slot='Small'},copy('a',3,3,0,'Boss'))==0,'a stale slot is not a lead')
end)
test('the closest copy of the right run wins',function()
  local host={round=2,stage=1}
  assert(R.pick(host,{copy('new',2,2),copy('old',2,1,3)},'r',3).id=='old')
  assert(R.pick(host,{copy('three',2,1,3),copy('four',2,1,4)},'r',4).id=='four')
  assert(R.pick({round=2,stage=2},{copy('shop',2,2,4),copy('payout',2,2,3)},'r',3).id=='shop')
  assert(R.pick(host,{copy('back',1,3),copy('here',2,1,1)},'r',4).id=='here')
  assert(R.pick(host,{copy('x',2,1)},'other',4)==nil)
  assert(R.pick(host,nil,'r')==nil and R.pick(host,{false,'x',{run='r'}},'r')==nil)
end)
test('a late seat repeats the decision the team already made',function()
  local plan={key='1:Big',choices={Small='bl_small',Big='bl_big',Boss='bl_hook'},tags={Small='tag_a',Big='tag_b'},signature='s'}
  local c=R.follow({round=2,plan=plan},'1:Big');assert(c.action=='select'and c.on_deck=='Big'and c.blind=='bl_big')
  c=R.follow({round=2,plan=plan},'1:Small');assert(c.action=='skip'and c.tag=='tag_a')
  assert(R.follow({round=1,plan=plan},'1:Big')==nil,'an open vote is not repeated')
  assert(R.follow({round=2,plan=plan},'0:Small')==nil and R.follow({round=2},'1:Big')==nil)
  assert(R.passed_shop({round=2,phase='BLIND_ACTIVE'})==1 and R.passed_shop({round=2,phase='BLIND_SELECT'})==2)
  assert(R.passed_shop({round=2,phase='SHOPS'})==nil and R.passed_shop({round=0,phase='BLIND_SELECT'})==nil)
  assert(R.last_serial('765-3-12')==12 and R.last_serial(nil)==0)
end)
test('a restarted seat never blocks the shared hand display',function()
  local s={round=1,volley=1,seq=0,players={a={},b={},c={}}}
  local members={a={connected=true},b={connected=true},c={connected=true}}
  Q.start(s,{a={action='1'},b={action='2'},c={action='3'}})
  Q.drop(s,'b');Q.finish(s,'a',0)
  for _,id in ipairs({'a','c'})do Q.ack(s,id,{round=1,volley=1,index=1,phase='player'})end
  local moved,id=Q.advance(s,members);assert(moved and not id and s.presentation_state.canceled)
  for _,who in ipairs({'a','c'})do Q.ack(s,who,{round=1,volley=1,index=2,phase='player'})end
  moved,id=Q.advance(s,members);assert(moved and id=='c')
  -- Losing the seat whose hand is on stage skips that hand as well.
  Q.drop(s,'c');Q.ack(s,'a',{round=1,volley=1,index=3,phase='player'})
  assert(Q.advance(s,members)and s.presentation.phase=='summary')
  Q.ack(s,'a',{round=1,volley=1,index=4,phase='summary'})
  assert(Q.advance(s,members)and not s.presentation)
end)

local function host_fixture(resuming)
  local savedT,savedG,preload,loaded=TRINITY,G,package.preload.json,package.loaded.json
  package.preload.json=function()return {}end;package.loaded.json=nil
  local sent={}
  local A=assert(loadfile('Trinity/authority.lua'))
  local t={code_join_enabled=true,me='h',host='h',lobby=('a'):rep(32),run_id='r',in_run=not resuming,resuming=resuming,members={h={name='H',connected=true,ready=true},g={name='G',connected=false}},
    options={mode='classic',seed='X'},settings={mode='classic'},status='',recovery=R,sequence=Q,flow=assert(loadfile('Trinity/flow.lua'))(),
    X=assert(loadfile('Trinity/transactions.lua'))(),message=function(m)return m end,debug=function()end,active=function()return not resuming end,
    STEAMNET={available=function()return true end,my_id=function()return 'h'end,is_friend=function()return false end,friend_name=function()return 'G'end,
      send=function(id,m)sent[#sent+1]={id=id,kind=m.kind,data=m.data};return true end,close=function()end,directory_set_open=function(open)sent.open=open end}}
  TRINITY=nil;t.A=A();TRINITY=t;G={TIMERS={REAL=10},STATES=STATES,STATE=1,GAME={round=1}}
  assert(loadfile('Trinity/session.lua'))();t.fingerprint=function()return 'same'end
  t.authority=t.A.new('r',{'g','h'},{mode='classic'});t.authority.phase='BLIND_ACTIVE';t.authority.round=1;t.authority.target=300
  for _,p in pairs(t.authority.players)do p.entered=true;p.hands=3 end
  local function find(kind)for i=#sent,1,-1 do if sent[i].kind==kind then return sent[i]end end end
  local function join(d)d.fingerprint='same';t.handle('g',{protocol=1,kind='join',lobby=t.lobby,run=d.run,data=d})end
  return t,join,find,sent,function()TRINITY=savedT;G=savedG;package.preload.json=preload;package.loaded.json=loaded end
end
test('a resumed lobby stays open and takes its players back with their saved copy',function()
  local t,join,find,sent,restore=host_fixture(true)
  t.publish();assert(sent.open==true,'the recovery lobby was closed')
  join({});local query=assert(find('resume_query')).data
  assert(query.run=='r' and #query.ids==2 and not t.members.g.connected)
  join({selected='another',copies={copy('good',1,1)}});assert(not t.members.g.connected)
  join({copies={}});assert(find('error').data.reason:find('Matching original') and not t.members.g.connected)
  join({copies={copy('late',2,1)}});assert(find('error').data.reason:find('mismatch') and not t.members.g.connected)
  -- A game that is still open must choose a copy too; a heartbeat is not enough.
  t.handle('g',{protocol=1,kind='heartbeat',lobby=t.lobby,data={}});assert(not t.members.g.connected)
  join({copies={copy('good',1,1,3)}})
  assert(t.members.g.connected and t.members.g.ready and t.members.g.copy=='good');t.publish();assert(sent.open==false)
  t.start();local start=find('start').data
  assert(start.resume and start.run=='r' and start.copies.g=='good')
  -- Leaving the recovery lobby must not remove an original player.
  t.pending_run=nil;t.handle('g',{protocol=1,kind='leave',lobby=t.lobby,data={}});assert(t.members.g and not t.members.g.connected)
  t.handle('x',{protocol=1,kind='join',lobby=t.lobby,data={fingerprint='same',by_code=true,copies={copy('good',1,1,3)}}})
  assert(not t.members.x and find('error').data.reason:find('already started'));restore()
end)
test('a guest only offers copies to the correct host for the selected run',function()
  local t,_,_,_,restore=host_fixture(true)
  t.me='g';t.joining=true;t.run_id=nil;t.resume_run='r';t.resume_only='previous'
  local calls=0
  t.storage={copies=function(run,ids,only)
    calls=calls+1;assert(run=='r' and #ids==2 and only=='previous');return {copy(only,1,1)}
  end}
  local function query(from,run,ids)
    t.handle(from,{protocol=1,kind='resume_query',run=run,lobby=t.lobby,data={run=run,ids=ids}})
  end
  query('g','r',{'g','h'});query('h','other',{'g','h'});query('h','r',{'g','g'})
  query('h','r',{'g','h','a','b','c'});query('h','r',{'h','x'})
  assert(calls==0)
  query('h','r',{'g','h'});query('h','r',{'g','h'})
  assert(calls==1 and t.copies[1].id=='previous')
  t.handle('h',{protocol=1,kind='start',lobby=t.lobby,data={run='other',ids={'g','h'},seed='X',resume=true}})
  assert(not t.pending_run)
  assert(not R.pick({round=1,stage=1},{copy('a',1,1),copy('b',1,1),copy('c',1,1)},'r'))
  assert(not R.pick({round=1,stage=1},{copy(('a'):rep(65),1,1)},'r'))
  restore()
end)
test('the first join sends no catalogue and the reply offers only the requested run',function()
  local t,_,find,_,restore=host_fixture(true)
  t.me='g';t.joining=true;t.run_id=nil;t.authority=nil;t.resuming=false;t.members={}
  t.registered_session_request=true;t.registered_join=true
  t.STEAMNET.receive=function()return {}end;t.STEAMNET.friends_in_game=function()return {}end;t.STEAMNET.accept=function()end
  t.storage={copies=function(run,ids)assert(run=='r' and #ids==2);return {copy('good',1,1)}end}
  t.session_update()
  assert(not t.loop_error,t.loop_error);local first=assert(find('join'));assert(not first.data.copies)
  t.handle('h',{protocol=1,kind='resume_query',lobby=t.lobby,run='r',data={run='r',ids={'g','h'}}})
  t.session_update()
  local reply=assert(find('join'));assert(reply~=first and #reply.data.copies==1 and reply.data.copies[1].id=='good')
  restore()
end)
test('going back to the main menu does not silence the session',function()
  local t,_,find,sent,restore=host_fixture(true)
  local inbox={}
  t.registered_session_request=true;t.registered_join=true;t.STEAMNET.friends_in_game=function()return {}end;t.STEAMNET.accept=function()end
  t.STEAMNET.receive=function()local list=inbox;inbox={};return list end
  G.TIMERS.REAL=600;t.session_update();assert(find('state'))
  local function flood()for i=1,40 do inbox[i]={from='g',msg={protocol=1,kind='heartbeat',lobby=t.lobby,data={}}}end end
  flood();t.session_update()
  -- The native menu sets its clock back to 12 seconds.
  G.TIMERS.REAL=12;for i=#sent,1,-1 do sent[i]=nil end
  flood();t.session_update();assert(find('state'),'the host stopped sending')
  G.TIMERS.REAL=12.1;inbox={{from='g',msg={protocol=1,kind='join',lobby=t.lobby,data={fingerprint='same',copies={copy('good',1,1,3)}}}}}
  t.session_update();assert(t.members.g.connected,'the join was dropped');restore()
end)
test('a guest keeps joining until the host has really let it in',function()
  local t,_,_,_,restore=host_fixture(true)
  t.me='g';t.joining=true;t.run_id=nil;t.view=nil
  local function state(connected)t.handle('h',{protocol=1,kind='state',lobby=t.lobby,data={members={h={connected=true},g={connected=connected}}}})end
  state(false);assert(t.joining);state(true);assert(not t.joining);restore()
end)
test('a restarted game re-enters a running run and gets its hand back',function()
  local t,join,find,sent,restore=host_fixture(false)
  t.authority.players.g.pending='g-1-4';t.authority.players.g.hands=2
  t.publish();assert(sent.open==true)
  join({copies={copy('good',1,1,3)}})
  assert(t.members.g.connected and t.authority.players.g.pending==nil and t.authority.players.g.hands==3)
  assert(find('start').data.resume and find('start').data.copies.g=='good')
  -- A connection that only dropped keeps its live table.
  for i=#sent,1,-1 do sent[i]=nil end;t.members.g.connected=false
  join({copies={},live=true,run='r'});assert(t.members.g.connected and not find('start') and not find('error'));restore()
end)
end
