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
test('host fingerprint uses installed versions without reading mod files',function()
  local savedT,savedG,savedSMODS,savedLove,savedJson=TRINITY,G,SMODS,love,package.loaded.json
  local reads=0
  local t={version='v',mod={path='phone/Trinity/'},languages={'en-us'},
    fs={read=function() reads=reads+1; error('host must not read mod files') end}}
  TRINITY=t;G={VERSION='game'};SMODS={version='smods',mod_list={}}
  love={data={hash=function(_,text) return string.rep('#',32) end}}
  package.loaded.json={}
  assert(loadfile('Trinity/session.lua'))()
  local fingerprint=t.fingerprint()
  assert(#fingerprint==64 and reads==0 and t.fingerprint_error==nil)
  TRINITY=savedT;G=savedG;SMODS=savedSMODS;love=savedLove;package.loaded.json=savedJson
end)

test('a no-code host failure clears the lobby and returns to the Host page', function()
  local savedT,savedG,savedLove,preload,loaded=TRINITY,G,love,package.preload.json,package.loaded.json
  package.preload.json=function()return {}end;package.loaded.json=nil
  local menus,closed=0,0
  local t={lobby_code={generate=function()return 'ABC123' end},message=function(s)return s end,debug=function()end,
    fingerprint=function()return 'same'end,publish=function()error('publish failed')end,
    menu=function(page)assert(page=='host');menus=menus+1 end,
    STEAMNET={available=function()return true end,my_id=function()return 'host'end,my_name=function()return 'Host'end,
      set_connect=function()return true end,directory_close=function()closed=closed+1 end,
      directory_host=function(code,token,fp,fn)fn({code=code}) end}}
  TRINITY=t;G={TIMERS={REAL=10}}
  love={math={random=function()return 1 end},timer={getTime=function()return 1 end},
    data={hash=function()return string.rep('#',32)end}}
  assert(loadfile('Trinity/session.lua'))()
  t.create()
  assert(type(t.code_pending)=='number' and t.code_pending>0,'create did not defer the code')
  t.ensure_short_code()
  assert(t.lobby==nil and t.host==nil and not next(t.members) and t.status:find('Lobby code failed',1,true))
  assert(t.code_creating==false and closed==1 and menus==1)
  TRINITY=savedT;G=savedG;love=savedLove;package.preload.json=preload;package.loaded.json=loaded
end)

test('a throwing transport pump does not escape the game update loop', function()
  local savedT,savedG,preload,loaded=TRINITY,G,package.preload.json,package.loaded.json
  package.preload.json=function()return {}end;package.loaded.json=nil
  local errors=0
  local t={me='host',registered_session_request=true,registered_join=true,members={},pending_connections={},
    last_scan=10,active=function()return false end,message=function(s)return s end,debug=function()end,
    error=function(msg)errors=errors+1;t.status=msg end,
    STEAMNET={available=function()return true end,my_id=function()return 'host'end,
      directory_update=function()end,receive=function()error('receive failed')end,
      friends_in_game=function()return {}end,accept=function()end,send=function()return true end}}
  TRINITY=t;G={TIMERS={REAL=10}};assert(loadfile('Trinity/session.lua'))()
  t.error=function(msg)errors=errors+1;t.status=msg end
  assert(pcall(t.session_update))
  assert(t.loop_error:find('receive failed',1,true) and errors==1 and t.status:find('Session update failed',1,true))
  t.STEAMNET.receive=function()return{}end
  t.STEAMNET.friends_in_game=function()error('friend scan failed')end;G.TIMERS.REAL=12
  assert(pcall(t.session_update))
  assert(t.loop_error:find('friend scan failed',1,true) and errors==2)
  TRINITY=savedT;G=savedG;package.preload.json=preload;package.loaded.json=loaded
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
  t.fingerprint=function()return 'same' end;t.debug=function()end
  t.session_update();assert(t.recovering and errors==1 and menus==1)
  for i=31,50 do G.TIMERS.REAL=i;t.session_update()end
  assert(errors==1 and menus==1)
  TRINITY=savedT;G=savedG;package.loaded.json=loaded
end)
test('all regular Joker registrations map to unique cells in the native atlas',function()
  local savedT,savedSMODS=TRINITY,SMODS
  local registered,atlas={}
  TRINITY={mod={},sy=assert(loadfile('Trinity/synergy.lua'))()};SMODS={Atlas=function(d)atlas=d end,Joker=function(d)registered[#registered+1]=d end}
  assert(loadfile('Trinity/content.lua'))()
  assert(#registered==20 and atlas.px==71 and atlas.py==95)
  local occupied={}
  for _,j in ipairs(registered) do
    local x,y=j.pos.x,j.pos.y
    assert(j.blueprint_compat==false,'team effects must not be copied')
    assert(j.atlas==atlas.key and x>=0 and x<6 and y>=0 and y<4)
    local cell=y*6+x
    assert(not occupied[cell])
    occupied[cell]=true
  end
  TRINITY=savedT;SMODS=savedSMODS
end)

local function menu_fixture(GameUpdate)
  local t={status='',members={},invites={},STEAMNET={available=function()return true end},
    ids=function()return {}end,active=function()return false end,
    storage={list=function()return {}end},
    lobby_code=C,cancel_code_search=function()end}
  -- Define after initialization so closures refer to this fixture, not a global.
  t.error=function(msg)t.status=msg end
  t.restore_checkpoint=function()t.error('checkpoint-error')end
  t.join_code=function()t.error('join-error')end
  t.lan_scan_start=function()t.lan_scans=(t.lan_scans or 0)+1 end
  t.lan_scan_stop=function()end
  local g={FUNCS={},ROOM={jiggle=0,T={x=0,y=0}},TIMERS={REAL=1},SETTINGS={language='en-us'},P_CENTERS={},P_CENTER_POOLS={Stake={}},
    TILESIZE=1,TILESCALE=1,I={UIBOX={},NODE={}},CONTROLLER={locks={},set_HID_flags=function()end},
    UIT={T=1,R=2,C=3,O=4,ROOT=5,B=6},C={WHITE={},BLUE={},GREEN={},ORANGE={},RED={},PURPLE={},UI={TEXT_LIGHT={},TEXT_DARK={},TEXT_INACTIVE={},BACKGROUND_INACTIVE={}}}}
  local env=setmetatable({TRINITY=t,G=g,Game={update=GameUpdate},localize=function(key)return key end,
    create_UIBox_main_menu_buttons=function()end,create_UIBox_win=function()end,create_UIBox_game_over=function()end,
    UIBox_button=function(args)return {config=args} end,
    create_UIBox_generic_options=function(args)return {nodes=args.contents} end,
    create_text_input=function(args)t.text_input=args;return args end,love={
      keypressed=function(key)t.native_key=key end,
      mousepressed=function()t.native_presses=(t.native_presses or 0)+1 end,
      mousereleased=function()t.native_releases=(t.native_releases or 0)+1 end,
      graphics={getDimensions=function()return t.width or 1280,t.height or 720 end},
      keyboard={isDown=function()return t.ctrl end},
      system={getClipboardText=function()return t.clipboard or ''end}}
  },{__index=_G})
  env._G=env
  env.require=function(name)
    if name=='utf8' then return {len=function(s)return #s end,offset=function(_,i)return i end}end
    return require(name)
  end
  -- Model the native UIBox ownership of inner objects and their registries.
  function env.UIBox(args)
    local box={definition=args.definition,registry={},UIRoot={initialize_VT=function()end},
      set_role=function()end,move_with_major=function()end}
    g.I.UIBOX[box]=true
    local function build(def)
      local node={config=def.config or {},children={}}
      g.I.NODE[node]=true;box.registry[#box.registry+1]=node
      local id=node.config.id or ''
      local row=tonumber(id:match('^trinity_resume.*_(%d+)$'))
      if row then
        local x=id:find('previous',1,true) and 9 or 7
        node.VT={x=x,y=(row-1)*1.42+.4,w=2,h=.68}
      elseif id=='trinity_save_list' then node.VT={x=0,y=0,w=12,h=6}
      elseif id=='trinity_save_track' then
        local a,b,c=def.nodes[1].nodes[1],def.nodes[2].nodes[1],def.nodes[3].nodes[1]
        node.VT={x=11.6,y=0,w=.24,h=a.config.h+b.config.h+c.config.h}
      elseif id=='trinity_save_thumb' then node.VT={x=11.6,y=0,w=.24,h=node.config.h} end
      function node:click()
        assert(g.I.NODE[self],'clicked removed node')
        g.FUNCS[self.config.button](self)
      end
      for _,child in ipairs(def.nodes or {})do node.children[#node.children+1]=build(child) end
      if id=='trinity_save_track' then node.children[2].children[1].VT.y=def.nodes[1].nodes[1].config.h end
      return node
    end
    build(args.definition)
    function box:get_UIE_by_ID(id)
      for _,node in ipairs(self.registry)do
        if node.config.id==id then return node end
        local object=node.config.object
        local hit=object and object:get_UIE_by_ID(id)
        if hit then return hit end
      end
    end
    function box:remove()
      assert(g.I.UIBOX[self],'removed a UIBox twice')
      for _,node in ipairs(self.registry)do
        if node.config.object then node.config.object:remove();node.config.object=nil end
        g.I.NODE[node]=nil
      end
      g.I.UIBOX[self]=nil
    end
    return box
  end
  g.FUNCS.overlay_menu=function(args)
    t.offset=args.config and args.config.offset.y or 10
    if g.OVERLAY_MENU then g.OVERLAY_MENU:remove() end
    g.ROOM.jiggle=g.ROOM.jiggle+1;g.OVERLAY_MENU=env.UIBox(args)
  end
  for _,file in ipairs({'ui_kit','ui'}) do local chunk=assert(loadfile('Trinity/'..file..'.lua'));setfenv(chunk,env);chunk() end
  t.kit.cards=function()return {} end -- needs the real renderer
  return t,g,env.love,env.Game
end

test('the Game:update wrapper repairs a nil game speed before the native update',function()
  local seen
  local g
  local native=function(self,dt) seen=g.SETTINGS.GAMESPEED end
  local t,fixture,love,Game=menu_fixture(native)
  g=fixture
  t.session_update=function()end;t.gameplay_update=function()end;t.ui_update=function()end
  t.updater={update=function()end};t.preview_ui_update=function()end
  t.preview_reserve_space=function()end;t.qa_update=function()end
  t.repair_gamespeed=function()
    if g.SETTINGS.GAMESPEED==nil then g.SETTINGS.GAMESPEED=1;return true end
    return false
  end
  g.SETTINGS.GAMESPEED=nil
  Game.update(Game,0)
  assert(seen==1,'the native update ran before the speed repair')
end)

test('create opens the LAN listener on the next frame, not inside the click',function()
  local savedT,savedG,savedS,savedLove,preload,loaded=TRINITY,G,SMODS,love,package.preload.json,package.loaded.json
  package.preload.json=function()return {}end;package.loaded.json=nil
  local hosted=0
  local t={me='host',registered_session_request=true,registered_join=true,members={},pending_connections={},
    lobby='token',host='host',last_scan=10,active=function()return false end,message=function(s)return s end,
    debug=function()end,error=function(msg)t.status=msg end,version='0.4.20-dev',
    lobby_code={generate=function()return 'ABC123' end},
    publish=function()end,
    STEAMNET={available=function()return true end,my_id=function()return 'host'end,my_name=function()return 'Host'end,
      directory_update=function()end,receive=function()return {}end,friends_in_game=function()return {}end,
      accept=function()end,send=function()return true end,
      directory_host=function(code,token,fp,fn)hosted=hosted+1;fn({code=code}) end}}
  TRINITY=t;G={TIMERS={REAL=10},VERSION='1.0'};SMODS={version='1.0.0',mod_list={}}
  love={math={random=function()return 1 end},timer={getTime=function()return 1 end},
    data={hash=function()return string.rep('#',32)end},system={getOS=function()return 'iOS' end},
    filesystem={write=function()return true end,createDirectory=function()return true end}}
  assert(loadfile('Trinity/session.lua'))()
  t.code_pending=2;t.trace_frame=true
  t.session_update()
  assert(hosted==0,'listener opened before a frame was drawn')
  assert(t.code_pending==1,'the deferral did not count down')
  t.session_update()
  assert(hosted==1,'listener was not opened by the drawn frame')
  assert(not t.code_pending and t.short_code=='ABC123','code did not arrive')
  TRINITY=savedT;G=savedG;SMODS=savedS;love=savedLove;package.preload.json=preload;package.loaded.json=loaded
end)

test('a throwing frame disarms the one-shot trace',function()
  local savedT,savedG,savedLove,preload,loaded=TRINITY,G,love,package.preload.json,package.loaded.json
  package.preload.json=function()return {}end;package.loaded.json=nil
  local writes=0
  local t={me='host',host='host',lobby='token',version='0.4.20-dev',registered_join=true,
    registered_session_request=true,message=function(s)return s end,debug=function()end,
    error=function(msg)t.status=msg end,active=function()return false end,
    STEAMNET={available=function()return true end,my_id=function()return 'host'end,
      directory_update=function()error('pump exploded')end}}
  TRINITY=t;G={TIMERS={REAL=10}}
  love={math={random=function()return 1 end},timer={getTime=function()return 1 end},
    data={hash=function()return string.rep('#',32)end},system={getOS=function()return 'iOS' end},
    filesystem={write=function()writes=writes+1;return true end,createDirectory=function()return true end}}
  assert(loadfile('Trinity/session.lua'))()
  t.trace_frame=true
  t.session_update()
  assert(t.trace_frame==nil,'the trace stayed armed after a throwing frame')
  assert(t.status and t.status:find('Session update failed',1,true),'failure was not reported')
  local before=writes
  t.session_update()
  assert(writes==before,'a later frame wrote the trace again')
  TRINITY=savedT;G=savedG;love=savedLove;package.preload.json=preload;package.loaded.json=loaded
end)

test('create-lobby tracing records the last step and survives a failing disk',function()
  local savedT,savedG,savedLove,preload,loaded=TRINITY,G,love,package.preload.json,package.loaded.json
  package.preload.json=function()return {}end;package.loaded.json=nil
  local files={}
  local t={version='0.0-test'}
  TRINITY=t;G={TIMERS={REAL=10}}
  love={timer={getTime=function()return 12.5 end},system={getOS=function()return 'iOS' end},
    filesystem={write=function(path,data)files[path]=data;return true end,
      createDirectory=function()return true end}}
  assert(loadfile('Trinity/session.lua'))()
  t.trace('create:start');t.trace('create:members')
  local text=files['Trinity/lan-trace.txt']
  assert(type(text)=='string','trace file missing')
  assert(text:find('version=0.0-test',1,true) and text:find('os=iOS',1,true),'header missing')
  assert(text:find('create:start',1,true) and text:find('create:members',1,true),'steps missing')
  assert(text:find('create:members',1,true)>text:find('create:start',1,true),'steps out of order')
  love.filesystem.write=function() error('disk full') end
  assert(pcall(t.trace,'create:after-failure'))
  assert(t.trace_off==true,'failing disk did not disable tracing')
  TRINITY=savedT;G=savedG;love=savedLove;package.preload.json=preload;package.loaded.json=loaded
end)

test('create-lobby button catches a host error and returns to the Host page',function()
  local t,g=menu_fixture()
  t.create=function() error('simulated host failure') end
  g.FUNCS.trinity_host_menu()
  g.FUNCS.trinity_create()
  assert(t.menu_page=='host' and t.status:find('Lobby',1,true))
end)

test('menu errors dismiss on navigation/reopen but survive failed actions and passive refresh',function()
  local t,g=menu_fixture();g.FUNCS.trinity_open_coop();g.FUNCS.trinity_join_menu()
  g.FUNCS.trinity_recovery_menu();g.FUNCS.trinity_resume();assert(t.status=='checkpoint-error')
  g.TIMERS.REAL=2;t.ui_update();assert(t.status=='checkpoint-error','refresh erased failure')
  g.FUNCS.trinity_join_menu();assert(t.status=='')
  g.FUNCS.trinity_join_code();assert(t.status=='join-error')
  g.FUNCS.trinity_root_menu();g.FUNCS.trinity_join_menu();assert(t.status=='')
  t.status='old';g.OVERLAY_MENU=nil;g.FUNCS.trinity_open_coop();assert(t.status=='')
end)

test('paste clears stale feedback and refreshes without replaying native entry animation',function()
  local t,g=menu_fixture();g.FUNCS.trinity_join_menu();assert(t.offset==10)
  local jiggle=g.ROOM.jiggle;t.status='old';t.clipboard=' z7-j9-tt '
  g.FUNCS.trinity_paste_code();assert(t.join_input.code=='Z7J9TT' and t.status=='')
  assert(t.offset==0 and g.ROOM.jiggle==jiggle)
  t.clipboard='?';g.FUNCS.trinity_paste_code();assert(t.status~='')
  assert(t.offset==0 and g.ROOM.jiggle==jiggle)
  g.OVERLAY_MENU={remove=function()end};t.menu('join');assert(t.offset==10,'foreign overlay treated as Trinity refresh')
end)

test('leaving join cancels pending lookup while asynchronous errors stay visible',function()
  local t,g=menu_fixture();local cancelled=0
  t.cancel_code_search=function()cancelled=cancelled+1 end
  g.FUNCS.trinity_join_menu();t.status='late-error';g.TIMERS.REAL=3;t.ui_update()
  assert(t.status=='late-error');g.FUNCS.trinity_host_menu()
  assert(cancelled==2 and t.status=='' and t.menu_page=='host')
end)
test('Ctrl+V pastes a normalized code even while the native code field is focused',function()
  local t,g,love=menu_fixture()
  t.clipboard=' z7-j9-tt ';t.ctrl=true
  g.FUNCS.trinity_join_menu()
  g.CONTROLLER={text_input_hook={config={ref_table={text={ref_table=t.join_input}}}}}
  g.FUNCS.text_input_key=function(args)
    assert(args.key=='return')
    g.CONTROLLER.text_input_hook=nil
  end
  love.keypressed('v')
  assert(t.join_input.code=='Z7J9TT' and not t.native_key and not g.CONTROLLER.text_input_hook)
  g.FUNCS.trinity_root_menu();love.keypressed('v');assert(t.native_key=='v')
end)

test('the lobby-code field keeps digits typable on the phone keyboard',function()
  local t,g=menu_fixture();g.FUNCS.trinity_join_menu()
  local input=assert(t.text_input,'join page built no text input')
  assert(input.max_length==6 and input.all_caps,'join field config changed')
  -- Balatro's text_input_key shifts 1-9 to !@#$%^&*( when extended_corpus and
  -- all_caps are both set, so a phone keyboard could not type the digits of a
  -- lobby code. The base corpus keeps 1-9 and turns 0 into O.
  assert(not input.extended_corpus,'extended corpus turns digits into symbols')
  assert(C.normalize('0K3M9P')=='0K3M9P','digits are rejected')
  assert(C.normalize('OK3M9P')=='0K3M9P','a typed O must stand for 0')
  assert(C.normalize('Z7J9TT')=='Z7J9TT')
  -- The field cannot display a zero (the text corpus has none), so after the
  -- attempt it must show the code the search actually used.
  t.join_input.code='OK3M9P';g.FUNCS.trinity_join_code()
  assert(t.join_input.code=='0K3M9P','the field kept an O the host never generates')
end)

test('the join page lists local lobbies and one tap joins the listed code', function()
  local t,g=menu_fixture()
  local joined= nil
  t.join_code=function(code) joined=code end
  t.lan_join=function(entry) joined=entry and entry.code or joined end
  t.STEAMNET.kind='lan'
  t.lan_lobbies={{code='ABC123',name='Anna'}}
  t.lan_scanning=true
  g.FUNCS.trinity_join_menu()
  assert(t.lan_scans==1,'the join page did not start the browser')
  local button
  for _,name in ipairs(t.menu_buttons) do if name=='trinity_lan_lobby_1' then button=name end end
  assert(button,'no LAN lobby row on the join page')
  g.FUNCS.trinity_lan_lobby_1()
  assert(joined=='ABC123','the row did not join its own code')
end)

test('an empty browser offers a rescan and explains a blocked phone network', function()
  local t,g=menu_fixture()
  t.STEAMNET.kind='lan'
  t.lan_lobbies={}
  t.lan_scanning=false
  t.lan_blocked=true
  t.lan_error='LAN discovery unavailable (errno 65)'
  g.FUNCS.trinity_join_menu()
  local rescan,offered= nil,false
  for _,name in ipairs(t.menu_buttons) do
    if name=='trinity_lan_rescan' then rescan=name end
    if name:match('^trinity_lan_lobby_') then offered=true end
  end
  assert(rescan and not offered,'empty list did not offer a rescan')
  assert(t.status=='' ,'the hint was reported as a join failure')
end)

test('a Steam join page never shows the LAN browser', function()
  local t,g=menu_fixture()
  t.lan_lobbies={{code='ABC123',name='Anna'}}
  t.lan_scanning=true
  g.FUNCS.trinity_join_menu()
  assert(t.lan_scans==nil,'the browser was started on a Steam page')
  for _,name in ipairs(t.menu_buttons) do
    assert(name~='trinity_lan_rescan' and not tostring(name):match('^trinity_lan_lobby_'),
      'LAN UI leaked onto the Steam join page: '..tostring(name))
  end
end)

test('normal navigation hides empty recovery and expert tools while keeping real invitations reachable',function()
  local t,g=menu_fixture()
  t.mod={config={}}
  t.qa=true
  local function has(button)
    for _,name in ipairs(t.menu_buttons) do if name==button then return true end end
    return false
  end
  g.FUNCS.trinity_host_menu()
  assert(has('trinity_create') and has('trinity_expert_menu'))
  assert(not has('trinity_content_menu') and not has('trinity_recovery_menu'))
  g.FUNCS.trinity_expert_menu()
  assert(not has('trinity_content_menu') and not has('trinity_resume_previous'))
  t.storage.list=function()return {{run='a',names={'Sam'},deck='b_red',stake=1,round=1,time=1234}} end
  g.FUNCS.trinity_expert_toggle()
  assert(t.mod.config.expert_menu and has('trinity_content_menu') and not has('trinity_resume_previous'))
  g.FUNCS.trinity_expert_toggle()
  assert(not t.mod.config.expert_menu and not has('trinity_content_menu'))
  g.FUNCS.trinity_join_menu()
  assert(has('trinity_recovery_menu') and not has('trinity_invitations_menu'))
  t.invites.friend={name='Friend',token='token'}
  t.menu('join')
  assert(has('trinity_invitations_menu') and not has('trinity_accept_friend'))
  g.FUNCS.trinity_invitations_menu()
  assert(has('trinity_accept_friend'))
  g.FUNCS.trinity_join_menu()
  g.FUNCS.trinity_recovery_menu()
  assert(has('trinity_resume') and not has('trinity_resume_previous'))
end)

local function scroll_fixture(count)
  local t,g,love=menu_fixture()
  t.saves={}
  for i=1,count do
    t.saves[i]={run=i,names={('X'):rep(90),'Anna','Bob'},deck='b_red',stake=2,round=4,ante=1,time=1234,previous={}}
  end
  t.storage.list=function()return t.saves end
  t.restore_checkpoint=function(entry,previous)
    t.selected=entry.run;t.previous=previous;t.attempts=(t.attempts or 0)+1
    t.error('checkpoint-error')
  end
  local function node(id)return g.OVERLAY_MENU:get_UIE_by_ID(id) end
  local function run(row)
    local button=node('trinity_resume_'..row)
    return button and button.config.ref_table.run
  end
  g.FUNCS.trinity_recovery_menu()
  return t,g,love,node,run
end
test('group saves: wheel clamps to the visible window and preserves the offset',function()
  for _,count in ipairs({0,1,4,5,30}) do
    local t,g,love,node,run=scroll_fixture(count)
    assert(t.save_list.visible==math.min(count,4))
    assert((node('trinity_save_thumb')~=nil)==(count>4))
    local overlay=g.OVERLAY_MENU
    local slot=node('trinity_save_list')
    love.wheelmoved(0,1)
    for i=1,35 do love.wheelmoved(0,-1) end
    assert(t.save_offset==math.max(0,count-4) and overlay==g.OVERLAY_MENU)
    if count>0 then assert(run(math.min(4,count))==count and slot==node('trinity_save_list'))end
    if count>4 then
      local thumb,track=node('trinity_save_thumb').VT,node('trinity_save_track').VT
      assert(thumb.h<track.h and math.abs(thumb.y+thumb.h-track.h)<1e-8)
      g.FUNCS.trinity_save_up();assert(t.save_offset==count-5)
      g.FUNCS.trinity_save_down();assert(t.save_offset==count-4)
      node('trinity_resume_previous_2'):click()
      assert(t.selected==count-2 and t.previous and t.status=='checkpoint-error' and t.save_offset==count-4)
      g.FUNCS.trinity_host_menu();g.FUNCS.trinity_open_coop()
      assert(t.save_offset==count-4)
      t.saves={{unreadable=true,time=1234}}
      g.FUNCS.trinity_recovery_menu()
      assert(t.save_offset==0 and not node('trinity_resume_1'))
    end
  end
end)
test('group saves: scrolling removes each old list and leaves the overlay and focusable arrows in place',function()
  local t,g,love,node,run=scroll_fixture(30)
  local function count(registry)local n=0;for _ in pairs(registry)do n=n+1 end;return n end
  local boxes,nodes=count(g.I.UIBOX),count(g.I.NODE)
  local slot,arrow=node('trinity_save_list'),node('trinity_save_down')
  for i=1,26 do
    local old=slot.config.object
    love.wheelmoved(0,-1)
    assert(run(1)==i+1 and not g.I.UIBOX[old] and slot.config.object~=old)
    assert(node('trinity_save_down')==arrow and count(g.I.UIBOX)==boxes and count(g.I.NODE)==nodes)
  end
  local old=slot.config.object
  love.wheelmoved(0,-1);assert(slot.config.object==old)
  g.OVERLAY_MENU:remove();g.OVERLAY_MENU=nil
  assert(not next(g.I.UIBOX) and not next(g.I.NODE))
  love.wheelmoved(0,-1);assert(t.save_offset==26)
end)
test('group saves: room offset keeps tabs clickable and routes Resume to its visible row',function()
  for _,touch in ipairs({false,true}) do
    local t,g,love,node=scroll_fixture(5)
    g.ROOM.T={x=1.5,y=1.42}
    g.TILESIZE,g.TILESCALE=20,2
    local scale=g.TILESIZE*g.TILESCALE
    local function tap(x,y)
      x=(x+g.ROOM.T.x)*scale
      y=(y+g.ROOM.T.y)*scale
      love.mousepressed(x,y,1,touch)
      love.mousereleased(x,y,1,touch)
    end
    local list=node('trinity_save_list').VT
    tap(list.x+4,list.y-.5) -- Tab above the list.
    assert(t.native_presses==1 and t.native_releases==1,'the list swallowed a tab click')
    assert(not t.attempts)
    local button=node('trinity_resume_2').VT
    tap(button.x+button.w/2,button.y+button.h/2)
    assert(t.attempts==1 and t.selected==2 and not t.previous,'the visible Resume button did not select its row')
    assert(t.native_presses==1 and t.native_releases==1,'Resume leaked to native input')
  end
end)
test('group saves: thumb drag, touch swipe and canceled taps never activate a row',function()
  local t,g,love,node,run=scroll_fixture(30)
  local thumb=node('trinity_save_thumb').VT
  love.mousepressed(thumb.x+.1,thumb.y+.2,1)
  love.mousemoved(thumb.x+.1,8)
  love.mousereleased(thumb.x+.1,8,1)
  assert(run(4)==30 and not t.attempts)
  local target=node('trinity_resume_1').VT
  local x,y=target.x+.2,target.y+.2
  love.mousepressed(x,y,1,true)
  love.touchmoved('finger',x,y+1.5)
  assert(run(1)==26)
  love.touchmoved('finger',x,y)
  love.mousereleased(x,y,1,true)
  assert(run(1)==27 and not t.attempts)
  love.mousepressed(x,y,1)
  love.mousemoved(x+.2,y);love.mousereleased(x,y,1)
  assert(not t.attempts)
  love.mousepressed(x,y,1)
  love.wheelmoved(0,1);love.mousereleased(x,y,1)
  assert(not t.attempts and run(1)==26)
  love.mousepressed(x,y,1,true);love.mousereleased(x,y,1,true)
  assert(t.attempts==1 and t.selected==26 and t.save_offset==25)
  assert(not t.native_presses and not t.native_releases)
  love.mousepressed(15,9,1);love.mousereleased(15,9,1)
  assert(t.native_presses==1 and t.native_releases==1)
  t.STEAMNET.kind='lan';t.width=844;t.height=390
  g.FUNCS.trinity_recovery_menu()
  assert(t.save_list.visible==3 and t.save_offset==25 and not node('trinity_resume_4'))
end)

test('friend approval uses the normal handshake and a rejected join can be retried',function()
  local savedT,savedG,loaded=TRINITY,G,package.loaded.json
  package.loaded.json={}
  local host,guest='11111111111111111','22222222222222222'
  local nonce,token=string.rep('a',32),string.rep('b',32)
  local sent
  local t={me=host,host=host,lobby=token,members={[host]={}},
    loc=function(k)return k end,message=function(s)return s end,debug=function()end,
    STEAMNET={available=function()return true end,my_id=function()return guest end,
      is_friend=function(id)return id==guest end,friend_name=function()return 'Friend' end,
      accept=function()end,close=function()end,set_connect=function()end,
      send=function(id,packet)sent={id=id,packet=packet};return true end}}
  t.flow=assert(loadfile('Trinity/flow.lua'))()
  TRINITY=t;G={TIMERS={REAL=10}};assert(loadfile('Trinity/session.lua'))()
  t.fingerprint=function()return 'same'end
  local request={protocol=1,kind='friend_join_request',data={nonce=nonce,fingerprint='same'}}
  t.handle('stranger',request);assert(not t.friend_requests)
  t.handle(guest,request);assert(t.friend_requests[guest] and not sent)
  t.answer_friend_join(guest,true);assert(sent.id==guest and sent.packet.data.token==token)
  t.lobby=nil;t.host=nil;t.members={};t.friend_request={id=host,nonce=nonce,at=10}
  t.handle('stranger',sent.packet);assert(not t.joining and t.friend_request)
  t.handle(host,sent.packet);assert(t.joining and t.host==host and t.lobby==token and not t.friend_request)
  G.TIMERS.REAL=20;assert(t.join(host,token) and t.join_started==10)
  t.handle(host,{protocol=1,kind='error',lobby=token,data={reason='Lobby full'}})
  assert(not t.lobby and not t.joining and t.status=='Lobby full')
  assert(t.join(host,token,true))
  t.handle(host,{protocol=1,kind='state',lobby=token,data={members={[host]={},[guest]={}}}})
  assert(not t.joining and t.status=='')
  assert(t.join(host,token) and t.members[guest] and not t.joining)
  TRINITY=savedT;G=savedG;package.loaded.json=loaded
end)
test('the LAN browser feeds the join page and joins the listed lobby', function()
  local savedT,savedG,preload,loaded=TRINITY,G,package.preload.json,package.loaded.json
  package.preload.json=function()return {}end;package.loaded.json=nil
  local callback,stopped,requested=nil,0,nil
  local t={members={},loc=function(k)return k end,message=function(s)return s end,lobby_code=C,
    STEAMNET={available=function()return true end,kind='lan',my_id=function()return '22222222222222222'end,
      directory_browse=function(fingerprint,fn)callback=fn;return true end,
      directory_browse_stop=function()stopped=stopped+1 end,
      directory_find=function(code,fn)requested=code end,
      directory_cancel_find=function()end,accept=function()end}}
  TRINITY=t;G={TIMERS={REAL=10}};assert(loadfile('Trinity/session.lua'))()
  t.fingerprint=function()return 'same'end
  t.error=function(msg)t.status=msg end
  t.lan_scan_start()
  assert(t.lan_scanning and callback,'the browser did not start')
  callback({{code='ABC123',name='Anna'}},false,nil)
  assert(#t.lan_lobbies==1 and t.lan_lobbies[1].name=='Anna','the list was dropped')
  t.lan_join(t.lan_lobbies[1])
  assert(requested=='ABC123','the tap did not hand the listed code to the search')
  assert(not t.lan_scanning and stopped==1,'the browser kept running during the join')
  TRINITY=savedT;G=savedG;package.preload.json=preload;package.loaded.json=loaded
end)
end
