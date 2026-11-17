return function(test)
local function fixture(fn)
  local savedT,savedG,oldffi,oldjson=TRINITY,G,package.loaded.ffi,package.loaded.json
  local ffi=require('ffi')
  local api={};local jobs={};local joined=false;local left,refresh,owners=0,0,0
  local metadata={trinity_token=string.rep('a',32),trinity_code='Z7J9TT',trinity_fingerprint=string.rep('b',64)}
  local done,info,reason=0
  local ptr=ffi.cast('void*',1)
  setmetatable(api,{__index=function(_,key)
    if key:match('^SteamAPI_Steam') then return function()return ptr end end
    error('Unexpected Steam call: '..key)
  end})
  api.SteamAPI_ISteamUser_GetSteamID=function()return ffi.new('uint64_t',11111111111111111)end
  api.SteamAPI_ISteamNetworkingUtils_InitRelayNetworkAccess=function()end
  api.SteamAPI_ISteamMatchmaking_AddRequestLobbyListStringFilter=function()end
  api.SteamAPI_ISteamMatchmaking_AddRequestLobbyListDistanceFilter=function()end
  api.SteamAPI_ISteamMatchmaking_AddRequestLobbyListResultCountFilter=function()end
  api.SteamAPI_ISteamMatchmaking_RequestLobbyList=function()jobs[1]={ready=true,count=1};return 1 end
  api.SteamAPI_ISteamMatchmaking_GetLobbyByIndex=function()return 42 end
  api.SteamAPI_ISteamMatchmaking_JoinLobby=function()jobs[2]={ready=false,response=1};return 2 end
  api.SteamAPI_ISteamMatchmaking_RequestLobbyData=function()refresh=refresh+1;return true end
  api.SteamAPI_ISteamMatchmaking_GetLobbyOwner=function()
    assert(joined,'owner must not be queried before LobbyEnter success');owners=owners+1
    return ffi.new('uint64_t',22222222222222222)
  end
  api.SteamAPI_ISteamMatchmaking_GetLobbyData=function(_,_,key)return metadata[key] or ''end
  api.SteamAPI_ISteamMatchmaking_LeaveLobby=function()left=left+1;joined=false end
  api.SteamAPI_ISteamUtils_IsAPICallCompleted=function(_,handle)return jobs[tonumber(handle)].ready end
  api.SteamAPI_ISteamUtils_GetAPICallResult=function(_,handle,out,_,callback)
    local job=jobs[tonumber(handle)]
    if callback==510 then out[0].count=job.count
    else assert(callback==504);out[0].lobby=42;out[0].response=job.response;joined=job.response==1 end
    return true
  end
  local wrapper=setmetatable({load=function()return api end},{__index=ffi})
  package.loaded.ffi=wrapper;package.loaded.json={}
  TRINITY={id='fixture',debug=function(_,diagnostic)
    if diagnostic and #metadata.trinity_token>0 then assert(not diagnostic:find(metadata.trinity_token,1,true)) end
  end};G={STEAM={},TIMERS={REAL=0}}
  assert(loadfile('Trinity/net/steam.lua'))()
  local sn=TRINITY.STEAMNET
  local f={sn=sn,metadata=metadata,jobs=jobs}
  function f.search()sn.directory_find('Z7J9TT',function(value,err)done=done+1;info=value;reason=err end);sn.directory_update()end
  function f.enter(response)jobs[2].response=response or 1;jobs[2].ready=true;sn.directory_update()end
  function f.state()return done,info,reason,left,refresh,owners end
  local ok,err=pcall(fn,f)
  TRINITY=savedT;G=savedG;package.loaded.ffi=oldffi;package.loaded.json=oldjson
  assert(ok,err)
end
test('code directory waits for Steam membership before reading canonical owner',function()
  fixture(function(f)
    f.search();local done,_,_,_,_,owners=f.state();assert(done==0 and owners==0)
    f.enter();f.sn.directory_update()
    local n,info,err,left,refresh=f.state()
    assert(n==1 and not err and info.code=='Z7J9TT' and #info.host==17 and #info.fingerprint==64)
    assert(left==1 and refresh>=1)
  end)
end)
test('directory refreshes delayed metadata and rejects malformed token until bounded timeout',function()
  fixture(function(f)
    f.metadata.trinity_token='';f.search();f.enter();f.sn.directory_update()
    assert(f.state()==0);G.TIMERS.REAL=2;f.sn.directory_update()
    f.metadata.trinity_token=string.rep('a',32);f.sn.directory_update()
    local n,info,_,left,refresh=f.state();assert(n==1 and info and left==1 and refresh>=2)
  end)
  fixture(function(f)
    f.metadata.trinity_token=string.rep('z',32);f.search();f.enter();f.sn.directory_update()
    G.TIMERS.REAL=8;f.sn.directory_update();f.sn.directory_update()
    local n,info,err,left=f.state();assert(n==1 and not info and err=='Lobby data unavailable; retry' and left==1)
  end)
end)
test('cancelled or timed out Steam entry leaves late lobby and never admits a guest',function()
  for _,timeout in ipairs({false,true})do
    fixture(function(f)
      f.search()
      if timeout then G.TIMERS.REAL=26;f.sn.directory_update() else f.sn.directory_cancel_find() end
      f.enter();f.sn.directory_update()
      local n,info,err,left,_,owners=f.state()
      assert(n==(timeout and 1 or 0) and not info and left==1 and owners==0)
      if timeout then assert(err=='Steam lobby request timed out')end
    end)
  end
end)
test('failed Steam lobby entry never reads owner or transport credentials',function()
  fixture(function(f)
    f.search();f.enter(2);f.sn.directory_update()
    local n,info,err,left,_,owners=f.state();assert(n==1 and not info and err=='Steam lobby entry failed: 2' and left==0 and owners==0)
  end)
end)
test('metadata cancellation leaves transient membership and never calls stale completion',function()
  fixture(function(f)
    f.metadata.trinity_token='';f.search();f.enter();f.sn.directory_update()
    f.sn.directory_cancel_find();G.TIMERS.REAL=10;f.sn.directory_update()
    local n,info,_,left=f.state();assert(n==0 and not info and left==1)
  end)
end)
test('directory never accepts a mismatched code or malformed fingerprint',function()
  for _,field in ipairs({'trinity_code','trinity_fingerprint'})do
    fixture(function(f)
      f.metadata[field]='wrong';f.search();f.enter();G.TIMERS.REAL=8;f.sn.directory_update()
      local n,info,err,left=f.state();assert(n==1 and not info and err and left==1)
    end)
  end
end)
end
