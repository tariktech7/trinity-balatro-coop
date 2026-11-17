return function(test)
local C=assert(loadfile('Trinity/lobby_code.lua'))()
test('six-character codes normalize pasted case, spacing and readable aliases',function()
  assert(C.normalize(' z7j9tt ' )=='Z7J9TT')
  assert(C.normalize('Z7-J9-TT')=='Z7J9TT')
  assert(C.normalize('Oo-Ii-Ll')=='001111')
  local generated=C.generate('0123456789abcdef0123456789abcdef')
  assert(#generated==6 and C.normalize(generated)==generated)
end)
test('short code input rejects missing characters, symbols and oversized clipboard data',function()
  for _,code in ipairs({'','ABC','ABCDEFG','ABC@EF',string.rep('x',129)}) do assert(not C.normalize(code))end
end)
test('host admits a nonfriend only with code opt-in, exact token, matching fingerprint and space',function()
  local savedT,savedG,preload,loaded=TRINITY,G,package.preload.json,package.loaded.json
  package.preload.json=function()return {}end;package.loaded.json=nil
  local t={me='host',host='host',lobby='secret',members={host={connected=true}},code_join_enabled=true,
    STEAMNET={is_friend=function()return false end,friend_name=function()return 'Code guest'end,send=function()return true end}}
  TRINITY=t;G={TIMERS={REAL=10}};assert(loadfile('Trinity/session.lua'))();t.publish=function()end;t.fingerprint=function()return 'same'end
  local function join(id,token,by_code,fingerprint)t.handle(id,{protocol=1,kind='join',lobby=token,data={by_code=by_code,fingerprint=fingerprint or 'same'}})end
  join('a','wrong',true);join('b','secret',false);join('c','secret',true,'wrong');assert(not t.members.a and not t.members.b and not t.members.c)
  join('a','secret',true);join('b','secret',true);join('c','secret',true);assert(#t.ids()==4)
  join('d','secret',true);assert(not t.members.d)
  t.members.a=nil;t.code_join_enabled=false;join('d','secret',true);assert(not t.members.d)
  TRINITY=savedT;G=savedG;package.preload.json=preload;package.loaded.json=loaded
end)
test('short-code lookup validates compatibility and ignores cancelled async results',function()
  local savedT,savedG,preload,loaded=TRINITY,G,package.preload.json,package.loaded.json
  package.preload.json=function()return {}end;package.loaded.json=nil
  local callbacks={};local accepted=0
  local t={lobby_code=C,members={},loc=function(k)return k end,message=function(msg)return msg end,
    STEAMNET={available=function()return true end,my_id=function()return '99999999999999999'end,
      directory_find=function(code,fn)callbacks[#callbacks+1]=fn end,directory_cancel_find=function()end,
      accept=function()accepted=accepted+1 end}}
  TRINITY=t;G={TIMERS={REAL=10}};assert(loadfile('Trinity/session.lua'))();t.error=function(msg)t.status=msg end;t.fingerprint=function()return 'same'end
  local info={host='12345678901234567',token=string.rep('a',32),fingerprint='same'}
  t.join_code('Z7J9TT');assert(t.code_lookup_pending and not t.joining)
  t.cancel_code_search();callbacks[1](info);assert(not t.joining and accepted==0)
  t.join_code('Z7J9TT');callbacks[2]({host=info.host,token=info.token,fingerprint='wrong'});assert(not t.joining and accepted==0)
  t.join_code('Z7J9TT');callbacks[3](info);assert(t.joining and t.host==info.host and t.short_code=='Z7J9TT' and accepted==1)
  TRINITY=savedT;G=savedG;package.preload.json=preload;package.loaded.json=loaded
end)
test('code transport acceptance is bounded and expired unadmitted sessions are closed',function()
  local savedT,savedG,preload,loaded=TRINITY,G,package.preload.json,package.loaded.json
  package.preload.json=function()return {}end;package.loaded.json=nil
  local handler;local accepted,closed=0,0
  local t={me='host',host='host',lobby='secret',members={host={connected=true}},code_join_enabled=true,
    registered_join=true,last_scan=10,last_beat=10,pending_connections={},active=function()return false end,
    STEAMNET={available=function()return true end,my_id=function()return 'host'end,is_friend=function()return false end,
      on_session_requested=function(fn)handler=fn;return true end,receive=function()return {}end,
      accept=function()accepted=accepted+1 end,close=function()closed=closed+1 end,friends_in_game=function()return {}end}}
  TRINITY=t;G={TIMERS={REAL=10}};assert(loadfile('Trinity/session.lua'))();t.publish=function()end
  t.session_update();for i=1,20 do handler('stranger'..i)end;assert(accepted==8)
  G.TIMERS.REAL=26;t.session_update();assert(closed==8 and not next(t.pending_connections))
  t.code_join_enabled=false;handler('other');assert(accepted==8)
  TRINITY=savedT;G=savedG;package.preload.json=preload;package.loaded.json=loaded
end)
test('Steam invite dispatch runs after registration in menus and opens the joining lobby',function()
  local savedT,savedG,preload,loaded=TRINITY,G,package.preload.json,package.loaded.json
  package.preload.json=function()return {}end;package.loaded.json=nil
  local callback,pumps,menus=nil,0,{}
  local t={members={},invites={},message=function(s)return s end,debug=function()end,active=function()return false end,
    menu=function(page)menus[#menus+1]=page end,
    STEAMNET={available=function()return true end,my_id=function()return '22222222222222222'end,
      on_session_requested=function()return true end,on_join_requested=function(fn)callback=fn;return true end,
      launch_line=function()return ''end,accept=function()return true end,receive=function()return {}end,
      friends_in_game=function()return {}end,send=function()return true end,directory_update=function()end}}
  TRINITY=t;G={TIMERS={REAL=10},STEAM={runCallbacks=function()
    pumps=pumps+1;assert(callback,'callback must register before dispatch')
    if pumps==1 then callback('11111111111111111','+trinity_join 11111111111111111 '..string.rep('a',32)) end
  end}}
  assert(loadfile('Trinity/session.lua'))();t.fingerprint=function()return 'same'end
  t.session_update();assert(pumps==1 and t.joining and t.host=='11111111111111111' and menus[1]=='lobby')
  t.session_update();assert(pumps==2 and #menus==1)
  G.STEAM.runCallbacks=function()error('fixture dispatcher failure')end
  t.session_update();assert(t.callback_error)
  G.STEAM=nil;t.session_update()
  TRINITY=savedT;G=savedG;package.preload.json=preload;package.loaded.json=loaded
end)
test('host loss pauses once, exposes leave menu and stops repeated timeout messages',function()
  local savedT,savedG,loaded=TRINITY,G,package.loaded.json
  package.loaded.json={}
  local errors,menus=0,0
  local t={me='guest',host='host',lobby='secret',members={},in_run=true,host_seen=0,
    registered_join=true,registered_request=true,pending_connections={},last_scan=30,
    active=function()return false end,menu=function(page)assert(page=='lobby');menus=menus+1 end,
    STEAMNET={available=function()return true end,my_id=function()return 'guest'end,
      accept=function()end,receive=function()return {}end,send=function()return true end,friends_in_game=function()return {}end}}
  TRINITY=t;G={TIMERS={REAL=30}};assert(loadfile('Trinity/session.lua'))()
  t.error=function()errors=errors+1 end
  t.session_update();assert(t.recovering and errors==1 and menus==1)
  for i=31,50 do G.TIMERS.REAL=i;t.session_update()end
  assert(errors==1 and menus==1)
  TRINITY=savedT;G=savedG;package.loaded.json=loaded
end)
test('all 24 Joker registrations use explicit readable bilingual tooltip lines',function()
  local savedT,savedSMODS=TRINITY,SMODS
  local registered={};local t={mod={},load=function(file)return assert(loadfile('Trinity/'..file))()end}
  TRINITY=t;SMODS={Joker=function(d)registered[#registered+1]=d end};assert(loadfile('Trinity/content.lua'))()
  assert(#registered==24)
  for _,j in ipairs(registered) do
    for _,lang in ipairs({'de','en-us'})do
      local lines=j.loc_txt[lang].text;assert(#lines>=3 and #lines<=6)
      for _,line in ipairs(lines) do assert(#line:gsub('{[^}]*}','')<=45)end
    end
  end
  TRINITY=savedT;SMODS=savedSMODS
end)
end
