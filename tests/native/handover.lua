return function(test)
local H=assert(loadfile('Trinity/handover.lua'))()

test('successor election is deterministic and skips disconnected seats',function()
  local members={b={connected=true},a={connected=true},c={connected=false}}
  assert(H.successor(members,'z')=='a')
  assert(H.successor(members,'a')=='b')
  assert(H.successor({a={connected=true}},'a')==nil)
  members.b.connected=false
  assert(H.successor(members,'a')==nil)
  assert(H.successor({},nil)==nil)
end)

test('host state validation rejects foreign lobbies, active runs and bad sizes',function()
  assert(H.state_ok({lobby='x',members={a={},b={}}},'x'))
  assert(not H.state_ok({lobby='y',members={a={},b={}}},'x'))
  assert(not H.state_ok({lobby='x',members={a={},b={}},run_id='run'},'x'))
  assert(not H.state_ok({lobby='x',members={a={},b={}},in_run=true},'x'))
  assert(not H.state_ok({lobby='x',members={a={}}},'x'))
  assert(not H.state_ok({lobby='x',members={a={},b={},c={},d={},e={}}},'x'))
  assert(not H.state_ok({lobby='x',members={a='x',b={}}},'x'))
  assert(not H.state_ok({lobby='x',members={a={},b={}},settings='classic'},'x'))
  assert(not H.state_ok(nil,'x'))
end)

test('adoption keeps seats, drops the previous host and requires a new code',function()
  local t={me='b',lobby='x',members={}}
  assert(H.adopt(t,{lobby='x',members={a={name='A',connected=true,ready=true},b={name='B',connected=true,ready=false}},settings={mode='trinity'}},'a'))
  assert(t.host=='b' and t.members.b.connected and t.members.b.ready)
  assert(t.members.a==nil and t.members.b.name=='B')
  assert(t.settings.mode=='trinity' and t.short_code==nil and t.host_lost==nil)
  local wrong={me='b',lobby='x',members={}}
  assert(not H.adopt(wrong,{lobby='x',members={a={},c={}}},'a'))
  assert(not H.adopt(wrong,{lobby='other',members={a={},b={}}},'a'))
end)

local function fixture(me,host,members)
  local savedT,savedG,preload,loaded=TRINITY,G,package.preload.json,package.loaded.json
  package.preload.json=function()return {}end;package.loaded.json=nil
  local sends={}
  local t={elect=H,me=me,host=host,lobby='tok',run_id=nil,in_run=false,members=members,
    settings={mode='classic'},status='',loc=function(key,...)if select('#',...)>0 then return key..':'..tostring((...))end return key end,
    message=function(msg)return msg end,
    STEAMNET={available=function()return true end,my_id=function()return me end,
      send=function(id,msg)sends[#sends+1]={id=id,msg=msg};return true end,
      accept=function()end,directory_close=function()end,directory_cancel_find=function()end,
      set_connect=function()end,close=function()end,friends_in_game=function()return {}end,
      is_friend=function()return false end,friend_name=function()return 'Code guest' end,
      receive=function()return {}end,directory_update=function()end}}
  TRINITY=t;G={TIMERS={REAL=10}}
  assert(loadfile('Trinity/session.lua'))()
  t.sends=sends
  t.ensure_short_code=function()t.code_made=true end
  t.publish=function()t.published=true end
  t.error=function(msg)t.status=msg end
  local function restore()TRINITY=savedT;G=savedG;package.preload.json=preload;package.loaded.json=loaded end
  return t,restore
end

test('handover sends the lobby snapshot, redirects members and never broadcasts close',function()
  local t,restore=fixture('a','a',{a={name='A',connected=true,ready=true},b={name='B',connected=true,ready=false}})
  assert(t.hand_over('b'))
  assert(#t.sends==2 and t.sends[1].id=='b' and t.sends[1].msg.kind=='handover')
  assert(t.sends[1].msg.data.lobby=='tok' and t.sends[1].msg.data.members.b)
  assert(t.sends[2].msg.kind=='host_change' and t.sends[2].msg.data.host=='b')
  for _,packet in ipairs(t.sends) do assert(packet.msg.kind~='close') end
  assert(t.lobby==nil and t.host==nil and t.members.a==nil)
  restore()
end)

test('handover is refused without a lobby or while a run is active',function()
  local t,restore=fixture('a','a',{a={connected=true},b={connected=true}})
  t.run_id='run'
  assert(t.hand_over('b')==nil and t.host=='a' and #t.sends==0 and t.status=='hand_over_unavailable')
  t.run_id=nil;t.lobby=nil
  assert(t.hand_over('b')==nil and t.status=='hand_over_unavailable')
  restore()
end)

test('the successor adopts the lobby from the previous host packet',function()
  local t,restore=fixture('b','a',{a={name='A',connected=true},b={name='B',connected=true}})
  t.handle('a',{protocol=1,kind='handover',lobby='tok',data={lobby='tok',prev='a',
    members={a={name='A',connected=true,ready=true},b={name='B',connected=true,ready=false}},
    settings={mode='trinity',deck='b_red',stake=1}}})
  assert(t.host=='b' and t.members.a==nil and t.members.b.connected)
  assert(t.settings.mode=='trinity' and t.code_made and t.published)
  assert(t.status=='host_taken_over')
  restore()
end)

test('a rejected handover packet does not change the guest lobby',function()
  local t,restore=fixture('b','a',{a={name='A',connected=true},b={name='B',connected=true}})
  t.handle('a',{protocol=1,kind='handover',lobby='tok',data={lobby='tok',run_id='live',members={a={},b={}}}})
  assert(t.host=='a' and t.members.a and not t.code_made and not t.published)
  restore()
end)

test('host_change redirects guests and only the elected successor may claim a silent host',function()
  local t,restore=fixture('c','a',{a={connected=true},b={connected=true},c={connected=true}})
  t.handle('a',{protocol=1,kind='host_change',lobby='tok',data={host='b',prev='a'}})
  assert(t.host=='b' and t.status=='host_handed_over:b')
  restore()
  local u,restore2=fixture('c','a',{a={connected=true},b={connected=true},c={connected=true}})
  u.host_seen=10
  u.handle('c',{protocol=1,kind='host_change',lobby='tok',data={host='c',prev='a'}})
  assert(u.host=='a')
  u.handle('b',{protocol=1,kind='host_change',lobby='tok',data={host='b',prev='a'}})
  assert(u.host=='a')
  u.in_run=true
  G.TIMERS.REAL=30
  u.handle('b',{protocol=1,kind='host_change',lobby='tok',data={host='b',prev='a'}})
  assert(u.host=='a')
  u.in_run=false
  u.handle('b',{protocol=1,kind='host_change',lobby='tok',data={host='b',prev='a'}})
  assert(u.host=='b')
  restore2()
end)

test('the adopted host admits a non-friend through its fresh code',function()
  local t,restore=fixture('b','a',{a={name='A',connected=true},b={name='B',connected=true}})
  t.fingerprint=function()return string.rep('a',64) end
  t.ids=function()local ids={}for id in pairs(t.members)do ids[#ids+1]=id end;table.sort(ids);return ids end
  t.lobby_capacity=function()return 4 end
  t.handle('a',{protocol=1,kind='handover',lobby='tok',data={lobby='tok',prev='a',
    members={a={name='A',connected=true},b={name='B',connected=true}},settings={mode='classic'}}})
  assert(t.code_join_enabled and t.code_made)
  t.handle('d',{protocol=1,kind='join',lobby='tok',data={by_code=true,fingerprint=string.rep('a',64)}})
  assert(t.members.d and t.members.d.connected)
  restore()
end)

test('a returning host steps down when the elected successor takes over',function()
  local t,restore=fixture('a','a',{a={connected=true},b={connected=true}})
  t.host_seen=10
  G.TIMERS.REAL=30
  t.handle('b',{protocol=1,kind='host_change',lobby='tok',data={host='b',prev='a'}})
  assert(t.lobby==nil and t.host==nil and t.status=='host_taken_over')
  restore()
end)

test('a silent host lets the elected successor take the lobby after the grace window',function()
  local t,restore=fixture('b','a',{a={connected=true},b={connected=true}})
  t.registered_join=true;t.registered_request=true;t.pending_connections={};t.last_scan=30;t.host_seen=0
  t.active=function()return false end
  t.members.a.seen=0;t.members.b.seen=30
  G.TIMERS.REAL=30
  t.session_update()
  assert(t.host=='a' and t.host_lost==30)
  G.TIMERS.REAL=35
  t.session_update()
  assert(t.host=='b' and t.members.a==nil and t.code_made)
  local announced=false
  for _,packet in ipairs(t.sends) do if packet.msg.kind=='host_change' and packet.msg.data.host=='b' then announced=true end end
  assert(announced)
  restore()
end)
end
