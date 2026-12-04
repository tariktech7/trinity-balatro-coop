-- Adapted from Dallowin/balatro-coop, commit 167476b1, GPL-3.0. See LICENSE.txt and CREDITS.md.
-- Steam P2P transport: messages go straight to the partner through Steam
-- (ISteamNetworkingMessages: NAT punching, Valve's relays when that fails),
-- no server in between. The game's luasteam has no networking, so the flat
-- Steam API is called with LuaJIT FFI from the steam_api library the game
-- already loaded.
--
-- Steam ids travel as decimal strings ('7656119...').

TRINITY.STEAMNET = TRINITY.STEAMNET or {}
local SN = TRINITY.STEAMNET

local APP_ID = 2379780 -- Balatro
local CHANNEL = 19
local SEND_FLAGS = 8 + 32 -- reliable, restart a broken session
local FRIEND_FLAG_IMMEDIATE = 4
local MAX_RECEIVE = 64

local ffi_ok, ffi = pcall(require, 'ffi')
local json_ok, json = pcall(require, 'json')

local lib, msgs_iface, friends_iface, my_id64
local failure, retry_at = nil, 0

local DECLS = {
	'typedef struct { uint64_t game_id; uint32_t game_ip; uint16_t game_port; uint16_t query_port; uint64_t lobby; } trinity_FriendGameInfo;',
	'typedef struct { void* data; int size; uint32_t conn; uint8_t peer[136]; } trinity_NetMessage;',
	'void* SteamAPI_SteamNetworkingMessages_SteamAPI_v002();',
	'void* SteamAPI_SteamNetworkingUtils_SteamAPI_v004();',
	'void* SteamAPI_SteamNetworkingUtils_SteamAPI_v003();',
	'void SteamAPI_ISteamNetworkingUtils_InitRelayNetworkAccess(void* self);',
	'void* SteamAPI_SteamFriends_v018();',
	'void* SteamAPI_SteamFriends_v017();',
	'void* SteamAPI_SteamUser_v023();',
	'void* SteamAPI_SteamUser_v022();',
	'void* SteamAPI_SteamUser_v021();',
	'uint64_t SteamAPI_ISteamUser_GetSteamID(void* self);',
	'const char* SteamAPI_ISteamFriends_GetPersonaName(void* self);',
	'int SteamAPI_ISteamFriends_GetFriendCount(void* self, int flags);',
	'uint64_t SteamAPI_ISteamFriends_GetFriendByIndex(void* self, int index, int flags);',
	'const char* SteamAPI_ISteamFriends_GetFriendPersonaName(void* self, uint64_t id);',
	'bool SteamAPI_ISteamFriends_GetFriendGamePlayed(void* self, uint64_t id, trinity_FriendGameInfo* info);',
	'void SteamAPI_SteamNetworkingIdentity_SetSteamID64(void* self, uint64_t id);',
	'uint64_t SteamAPI_SteamNetworkingIdentity_GetSteamID64(void* self);',
	'int SteamAPI_ISteamNetworkingMessages_SendMessageToUser(void* self, const void* identity, const char* data, uint32_t size, int flags, int channel);',
	'int SteamAPI_ISteamNetworkingMessages_ReceiveMessagesOnChannel(void* self, int channel, trinity_NetMessage** out, int max);',
	'bool SteamAPI_ISteamNetworkingMessages_AcceptSessionWithUser(void* self, const void* identity);',
	'bool SteamAPI_ISteamNetworkingMessages_CloseSessionWithUser(void* self, const void* identity);',
	'int SteamAPI_ISteamNetworkingMessages_GetSessionConnectionInfo(void* self, const void* identity, void* info, void* status);',
	'void SteamAPI_SteamNetworkingMessage_t_Release(trinity_NetMessage* msg);',
	'void SteamAPI_ISteamFriends_ActivateGameOverlayInviteDialogConnectString(void* self, const char* connect);',
	'bool SteamAPI_ISteamFriends_SetRichPresence(void* self, const char* key, const char* value);',
	'void* SteamAPI_SteamApps_v008();',
	'int SteamAPI_ISteamApps_GetLaunchCommandLine(void* self, char* out, int size);',
	'const char* SteamAPI_ISteamFriends_GetFriendRichPresence(void* self, uint64_t id, const char* key);',
	'typedef struct { void** vtable; uint8_t flags; int32_t id; } trinity_CallbackBase;',
	'typedef struct { uint64_t friend_id; char connect[256]; } trinity_JoinRequested;',
	'void SteamAPI_RegisterCallback(trinity_CallbackBase* callback, int id);',
 'void* SteamAPI_SteamMatchmaking_v009();',
 'void* SteamAPI_SteamUtils_v010();',
 'uint64_t SteamAPI_ISteamMatchmaking_CreateLobby(void*, int, int);',
 'bool SteamAPI_ISteamMatchmaking_SetLobbyData(void*, uint64_t, const char*, const char*);',
 'const char* SteamAPI_ISteamMatchmaking_GetLobbyData(void*, uint64_t, const char*);',
 'uint64_t SteamAPI_ISteamMatchmaking_GetLobbyOwner(void*, uint64_t);',
 'uint64_t SteamAPI_ISteamMatchmaking_JoinLobby(void*, uint64_t);',
 'bool SteamAPI_ISteamMatchmaking_RequestLobbyData(void*, uint64_t);',
 'void SteamAPI_ISteamMatchmaking_AddRequestLobbyListStringFilter(void*, const char*, const char*, int);',
 'void SteamAPI_ISteamMatchmaking_AddRequestLobbyListDistanceFilter(void*, int);',
 'void SteamAPI_ISteamMatchmaking_AddRequestLobbyListResultCountFilter(void*, int);',
 'uint64_t SteamAPI_ISteamMatchmaking_RequestLobbyList(void*);',
 'uint64_t SteamAPI_ISteamMatchmaking_GetLobbyByIndex(void*, int);',
 'void SteamAPI_ISteamMatchmaking_LeaveLobby(void*, uint64_t);',
 'bool SteamAPI_ISteamMatchmaking_SetLobbyJoinable(void*, uint64_t, bool);',
 'bool SteamAPI_ISteamUtils_IsAPICallCompleted(void*, uint64_t, bool*);',
 'bool SteamAPI_ISteamUtils_GetAPICallResult(void*, uint64_t, void*, int, int, bool*);',
 'typedef struct { uint32_t count; } trinity_LobbyList;',
}

-- Valve uses 4-byte packing for these callbacks on macOS/Linux and 8 on Windows.
local darwin = jit and jit.os == 'OSX'
local small_callbacks = darwin or jit and jit.os == 'Linux'
DECLS[#DECLS+1] = ('#pragma pack(push, %d)\n'):format(small_callbacks and 4 or 8)..[[
typedef struct { int result; uint64_t lobby; } trinity_LobbyCreated;
typedef struct { uint64_t lobby; uint32_t permissions; bool locked; uint32_t response; } trinity_LobbyEnter;
#pragma pack(pop)
]]

local function library_paths()
  if not darwin then return {'steam_api64', 'steam_api', 'libsteam_api'} end

  local paths = {}
  -- Balatro's own luasteam loader uses this directory for its native module.
  local base = love.filesystem.getSourceBaseDirectory()
  if base then paths[#paths+1] = base..'/libsteam_api.dylib' end
  local app = os.getenv('TRINITY_MAC_GAME')
  if app then
    paths[#paths+1] = app..'/Contents/Resources/libsteam_api.dylib'
    paths[#paths+1] = app..'/Contents/MacOS/libsteam_api.dylib'
    paths[#paths+1] = app..'/Contents/Frameworks/libsteam_api.dylib'
  end
  paths[#paths+1] = 'libsteam_api.dylib'
  return paths
end

local function interface(library, accessors)
  for _,name in ipairs(accessors) do
    local ok, value = pcall(function() return library[name]() end)
    if ok and value ~= nil then return value end
  end
end

local function fail(code, detail)
  if failure ~= code then
    sendWarnMessage('steam: '..code..(detail and ' ('..detail..')' or ''), TRINITY.id)
  end
  failure = code
  return false
end

local function id_string(id64)
	return (tostring(id64):gsub('ULL$', ''))
end

-- Valve callback 1251 carries one SteamNetworkingIdentity (136 bytes).
-- Accepting transport does not admit a lobby member; session.lua checks its token.
local request_cb
local resolve
function SN.on_session_requested(handler)
  if request_cb or not resolve() then return request_cb~=nil end
  local ok,err=pcall(function()
    local run=ffi.cast('void (*)(void*, void*)',function(_,param)
      local accepted,reason=pcall(function()
        local id=id_string(lib.SteamAPI_SteamNetworkingIdentity_GetSteamID64(param))
        if id~='0' then handler(id) end
      end)
      if not accepted then sendWarnMessage('steam: session request failed: '..tostring(reason),TRINITY.id) end
    end)
    local size=ffi.cast('int (*)(void*)',function()return 136 end)
    local vtable=ffi.new('void*[3]');vtable[0]=ffi.cast('void*',run);vtable[1]=ffi.cast('void*',run);vtable[2]=ffi.cast('void*',size)
    local base=ffi.new('trinity_CallbackBase');base.vtable=vtable;base.flags=0;base.id=1251
    lib.SteamAPI_RegisterCallback(base,1251)
    request_cb={run=run,size=size,vtable=vtable,base=base}
  end)
  if not ok then sendWarnMessage('steam: session callback unavailable: '..tostring(err),TRINITY.id) end
  return ok
end

local function id64_of(s)
	local v = ffi.new('uint64_t', 0)
	for d in tostring(s):gmatch('%d') do
		v = v * 10 + tonumber(d)
	end
	return v
end

local declared
resolve=function()
  if lib then return true end
  if not G.STEAM then return fail('APP') end
  if not ffi_ok or not json_ok then return fail('RUNTIME') end

  local now = G.TIMERS.REAL
  if now < retry_at then return false end
  retry_at = now + 2
  if not declared then
    for _, decl in ipairs(DECLS) do
      pcall(ffi.cdef, decl) -- already declared (another mod, a reload) is fine
    end
    declared = true
  end

  local reason, detail = 'LIB', nil
  for _, path in ipairs(library_paths()) do
    local loaded, candidate = pcall(ffi.load, path)
    if loaded and candidate then
      local user = interface(candidate, {'SteamAPI_SteamUser_v023', 'SteamAPI_SteamUser_v022', 'SteamAPI_SteamUser_v021'})
      local friends = interface(candidate, {'SteamAPI_SteamFriends_v018', 'SteamAPI_SteamFriends_v017'})
      local messages = interface(candidate, {'SteamAPI_SteamNetworkingMessages_SteamAPI_v002'})
      if not user then
        reason, detail = 'USER', 'SteamUser accessor unavailable'
      elseif not friends or not messages then
        reason, detail = 'NET', not friends and 'SteamFriends accessor unavailable' or 'SteamNetworkingMessages accessor unavailable'
      else
        local ok, id = pcall(function() return candidate.SteamAPI_ISteamUser_GetSteamID(user) end)
        if ok and id ~= nil and id ~= 0 then
          lib, msgs_iface, friends_iface, my_id64 = candidate, messages, friends, id
          local utils = interface(lib, {'SteamAPI_SteamNetworkingUtils_SteamAPI_v004', 'SteamAPI_SteamNetworkingUtils_SteamAPI_v003'})
          if utils then
            pcall(function() lib.SteamAPI_ISteamNetworkingUtils_InitRelayNetworkAccess(utils) end)
          end
          failure = nil
          return true
        end
        reason, detail = 'USER', 'Steam user identity unavailable'
      end
    end
  end
  return fail(reason, detail)
end

function SN.available()
  return resolve()
end

function SN.failure_code()
  return failure and 'STEAM-'..failure or nil
end

function SN.my_id()
	return resolve() and id_string(my_id64) or nil
end

function SN.my_name()
	if not resolve() then
		return nil
	end
	local ok, name = pcall(function()
		return ffi.string(lib.SteamAPI_ISteamFriends_GetPersonaName(friends_iface))
	end)
	return ok and name ~= '' and name or nil
end

-- Friends who are running Balatro right now: { { id =, name = }, ... }
function SN.friends_in_game()
	local out = {}
	if not resolve() then
		return out
	end
	local info = ffi.new('trinity_FriendGameInfo')
	local n = lib.SteamAPI_ISteamFriends_GetFriendCount(friends_iface, FRIEND_FLAG_IMMEDIATE)
	for i = 0, n - 1 do
		local id = lib.SteamAPI_ISteamFriends_GetFriendByIndex(friends_iface, i, FRIEND_FLAG_IMMEDIATE)
		if lib.SteamAPI_ISteamFriends_GetFriendGamePlayed(friends_iface, id, info)
			and tonumber(info.game_id % 16777216) == APP_ID then
			out[#out + 1] = {
				id = id_string(id),
				name = ffi.string(lib.SteamAPI_ISteamFriends_GetFriendPersonaName(friends_iface, id)),
			}
		end
	end
	for _, f in ipairs(out) do
		f.connect = SN.friend_connect(f.id)
	end
	table.sort(out, function(a, b)
		return a.name:lower() < b.name:lower()
	end)
	return out
end

local identities = {}
local function identity(id)
	if not identities[id] then
		local buf = ffi.new('uint64_t[20]') -- SteamNetworkingIdentity is 136 bytes
		lib.SteamAPI_SteamNetworkingIdentity_SetSteamID64(buf, id64_of(id))
		identities[id] = buf
	end
	return identities[id]
end

-- Sends a table (JSON) to a player. Returns true when Steam took it.
function SN.send(id, tbl)
	if not resolve() or not id then
		return false
	end
	local ok, data = pcall(json.encode, tbl)
	if not ok then
		sendWarnMessage('steam: encode failed: ' .. tostring(data), TRINITY.id)
		return false
	end
	if #data > 65536 then return false end
	local result = lib.SteamAPI_ISteamNetworkingMessages_SendMessageToUser(msgs_iface, identity(id), data, #data, SEND_FLAGS, CHANNEL)
	if result ~= 1 then
		TRINITY.debug('steam: send failed: result %d', tonumber(result))
		return false
	end
	return true
end

-- Messages that arrived since the last call: { { from = id, msg = table }, ... }
function SN.connection_state(id)
	if not resolve() or not id then return end
	local ok, state = pcall(function()
		return lib.SteamAPI_ISteamNetworkingMessages_GetSessionConnectionInfo(msgs_iface, identity(id), nil, nil)
	end)
	if ok then return tonumber(state) end
end

local out_buf
function SN.receive()
	local out = {}
	if not resolve() then
		return out
	end
	out_buf = out_buf or ffi.new('trinity_NetMessage*[?]', MAX_RECEIVE)
	local n = lib.SteamAPI_ISteamNetworkingMessages_ReceiveMessagesOnChannel(msgs_iface, CHANNEL, out_buf, MAX_RECEIVE)
	for i = 0, n - 1 do
		local m = out_buf[i]
		local data = m.size > 0 and m.size <= 65536 and ffi.string(m.data, m.size) or ''
		local from = id_string(lib.SteamAPI_SteamNetworkingIdentity_GetSteamID64(m.peer))
		lib.SteamAPI_SteamNetworkingMessage_t_Release(m)
		local ok, msg = pcall(json.decode, data)
		if ok and type(msg) == 'table' then
			out[#out + 1] = { from = from, msg = msg }
		end
	end
	return out
end

-- Only Steam's own immediate friend enumeration establishes friend membership.
function SN.is_friend(id)
	if not resolve() or type(id) ~= 'string' then return false end
	local n=lib.SteamAPI_ISteamFriends_GetFriendCount(friends_iface, FRIEND_FLAG_IMMEDIATE)
	for i=0,n-1 do
		if id_string(lib.SteamAPI_ISteamFriends_GetFriendByIndex(friends_iface,i,FRIEND_FLAG_IMMEDIATE))==id then return true end
	end
	return false
end
function SN.friend_name(id)
	if not resolve() then return 'Steam friend' end
	local ok,name=pcall(function()
    local ptr=lib.SteamAPI_ISteamFriends_GetFriendPersonaName(friends_iface,id64_of(id))
    return ptr~=nil and ffi.string(ptr) or nil
  end)
  return ok and name and name~='' and name or 'Steam player'
end

-- Someone who messages us first has to be accepted before their messages
-- come through. True if there was a pending session with that player.
function SN.accept(id)
	return resolve() and lib.SteamAPI_ISteamNetworkingMessages_AcceptSessionWithUser(msgs_iface, identity(id)) or false
end

function SN.close(id)
	if resolve() and id then
		lib.SteamAPI_ISteamNetworkingMessages_CloseSessionWithUser(msgs_iface, identity(id))
		identities[id]=nil
	end
end

-- Steam's own invite window: the chosen friends get an invite in Steam chat.
-- Accepting it starts Balatro (if it isn't running) with `connect` on its
-- command line.
function SN.invite_dialog(connect)
	if not resolve() then
		return false
	end
	local ok = pcall(lib.SteamAPI_ISteamFriends_ActivateGameOverlayInviteDialogConnectString, friends_iface, connect)
	return ok
end

-- Rich presence 'connect': "Join game" in the Steam friends list launches
-- Balatro with it, like an invite. nil clears it.
function SN.set_connect(connect)
	if resolve() then
		pcall(lib.SteamAPI_ISteamFriends_SetRichPresence, friends_iface, 'connect', connect or '')
	end
end

-- The command line Balatro was started with (where Steam puts an accepted
-- invite's connect string), from both the process arguments and Steam.
function SN.launch_line()
	local parts = {}
	for _, a in ipairs(arg or {}) do
		parts[#parts + 1] = tostring(a)
	end
	if resolve() then
		pcall(function()
			local buf = ffi.new('char[1024]')
			local n = lib.SteamAPI_ISteamApps_GetLaunchCommandLine(lib.SteamAPI_SteamApps_v008(), buf, 1024)
			if n > 0 then
				parts[#parts + 1] = ffi.string(buf)
			end
		end)
	end
	return table.concat(parts, ' ')
end

-- A friend's rich presence 'connect' (what "Join game" would launch with).
function SN.friend_connect(id)
	if not resolve() then
		return ''
	end
	local ok, v = pcall(function()
		local p = lib.SteamAPI_ISteamFriends_GetFriendRichPresence(friends_iface, id64_of(id), 'connect')
		return p ~= nil and ffi.string(p) or ''
	end)
	return ok and v or ''
end

-- "Join" on an invite (or "Join game") while Balatro is already running:
-- Steam doesn't relaunch the game, it posts GameRichPresenceJoinRequested_t
-- (id 337) instead. luasteam has no such callback, so we register our own:
-- a CCallbackBase whose vtable is LuaJIT callbacks. Both Run overloads get
-- the same handler (their order differs between compilers; only the second
-- argument, the callback data, is read), the third slot returns the size.
-- Steam runs it from SteamAPI_RunCallbacks (luasteam's runCallbacks).
local join_cb -- kept referenced: Steam holds raw pointers into it
function SN.on_join_requested(handler)
	if join_cb or not resolve() then
		return join_cb ~= nil
	end
	local ok, err = pcall(function()
		local run = ffi.cast('void (*)(void*, void*)', function(_, param)
			local ok2, err2 = pcall(function()
				local data = ffi.cast('trinity_JoinRequested*', param)
				handler(id_string(data.friend_id), ffi.string(data.connect))
			end)
			if not ok2 then
				sendWarnMessage('steam: join request handler failed: ' .. tostring(err2), TRINITY.id)
			end
		end)
		local size = ffi.cast('int (*)(void*)', function()
			return ffi.sizeof('trinity_JoinRequested')
		end)
		local vtable = ffi.new('void*[3]')
		vtable[0] = ffi.cast('void*', run)
		vtable[1] = ffi.cast('void*', run)
		vtable[2] = ffi.cast('void*', size)
		local base = ffi.new('trinity_CallbackBase')
		base.vtable = vtable
		base.flags = 0
		base.id = 337
		lib.SteamAPI_RegisterCallback(base, 337)
		join_cb = { run = run, size = size, vtable = vtable, base = base }
	end)
	if not ok then
		sendWarnMessage('steam: join callback not registered: ' .. tostring(err), TRINITY.id)
	end
	return ok
end

-- Steam-backed six-character directory; gameplay still uses the existing P2P channel.
local matchmaking,utils
local directory_jobs={}
local hosted_lobby,hosted_open
local function directory_ready()
  if not resolve() then return false end
  if matchmaking and utils then return true end
  local ok=pcall(function()
    matchmaking=lib.SteamAPI_SteamMatchmaking_v009()
    utils=lib.SteamAPI_SteamUtils_v010()
  end)
  return ok and matchmaking~=nil and utils~=nil
end
local function directory_time() return G.TIMERS.REAL end
function SN.directory_host(code,token,fingerprint,done)
  if not directory_ready() then done(nil,'Steam lobby search unavailable');return end
  if directory_jobs.create then done(nil,'Steam lobby creation busy; retry');return end
  if hosted_lobby then lib.SteamAPI_ISteamMatchmaking_LeaveLobby(matchmaking,hosted_lobby);hosted_lobby=nil end
  local handle=lib.SteamAPI_ISteamMatchmaking_CreateLobby(matchmaking,3,4)
  if handle==0 then done(nil,'Steam lobby creation failed');return end
  directory_jobs.create={handle=handle,at=directory_time(),type='trinity_LobbyCreated',callback=513,done=done,code=code,token=token,fingerprint=fingerprint}
end
function SN.directory_find(code,done)
  if not directory_ready() then done(nil,'Steam lobby search unavailable');return end
  if directory_jobs.find or directory_jobs.enter or directory_jobs.metadata then done(nil,'Steam lobby search busy; retry');return end
  lib.SteamAPI_ISteamMatchmaking_AddRequestLobbyListStringFilter(matchmaking,'trinity_namespace','trinity_v1',0)
  lib.SteamAPI_ISteamMatchmaking_AddRequestLobbyListStringFilter(matchmaking,'trinity_code',code,0)
  lib.SteamAPI_ISteamMatchmaking_AddRequestLobbyListDistanceFilter(matchmaking,3)
  lib.SteamAPI_ISteamMatchmaking_AddRequestLobbyListResultCountFilter(matchmaking,2)
  local handle=lib.SteamAPI_ISteamMatchmaking_RequestLobbyList(matchmaking)
  if handle==0 then done(nil,'Steam lobby search failed');return end
  directory_jobs.find={handle=handle,at=directory_time(),type='trinity_LobbyList',callback=510,done=done,code=code}
end
function SN.directory_set_open(open)
  if hosted_lobby and open~=hosted_open then
    hosted_open=open;lib.SteamAPI_ISteamMatchmaking_SetLobbyJoinable(matchmaking,hosted_lobby,open)
  end
end
function SN.directory_cancel_find()
  if directory_jobs.find then directory_jobs.find.cancelled=true end
  if directory_jobs.enter then directory_jobs.enter.cancelled=true end
  local job=directory_jobs.metadata
  if job then
    if job.lobby~=hosted_lobby then lib.SteamAPI_ISteamMatchmaking_LeaveLobby(matchmaking,job.lobby) end
    directory_jobs.metadata=nil
  end
end
function SN.directory_close()
  if hosted_lobby then lib.SteamAPI_ISteamMatchmaking_LeaveLobby(matchmaking,hosted_lobby);hosted_lobby=nil;hosted_open=nil end
  if directory_jobs.create then directory_jobs.create.cancelled=true end
  SN.directory_cancel_find()
end
local function directory_result(kind,job,result)
  if kind=='create' then
    if result.result~=1 then if not job.cancelled then job.done(nil,'Steam lobby creation failed: '..result.result) end;return end
    if job.cancelled then lib.SteamAPI_ISteamMatchmaking_LeaveLobby(matchmaking,result.lobby);return end
    hosted_lobby=ffi.new('uint64_t',result.lobby);hosted_open=true
    for key,value in pairs({trinity_namespace='trinity_v1',trinity_code=job.code,trinity_token=job.token,trinity_fingerprint=job.fingerprint}) do
      if not lib.SteamAPI_ISteamMatchmaking_SetLobbyData(matchmaking,hosted_lobby,key,value) then
        SN.directory_close();job.done(nil,'Steam lobby publication failed');return
      end
    end
    job.done({code=job.code});return
  end
  if kind=='enter' then
    if result.response~=1 then
      if not job.cancelled then job.done(nil,'Steam lobby entry failed: '..tonumber(result.response)) end
      return
    end
    if job.cancelled then
      if result.lobby~=hosted_lobby then lib.SteamAPI_ISteamMatchmaking_LeaveLobby(matchmaking,result.lobby) end
      return
    end
    job.lobby=ffi.new('uint64_t',result.lobby);job.at=directory_time()
    directory_jobs.metadata=job
    lib.SteamAPI_ISteamMatchmaking_RequestLobbyData(matchmaking,job.lobby)
    return
  end
  if job.cancelled then return end
  if result.count==0 then job.done(nil,'Lobby code not found');return end
  if result.count~=1 then job.done(nil,'Lobby code is ambiguous; host must recreate');return end
  local lobby=ffi.new('uint64_t',lib.SteamAPI_ISteamMatchmaking_GetLobbyByIndex(matchmaking,0))
  -- GetLobbyOwner requires membership, even when search already supplied metadata.
  -- Own-directory QA must never leave the host's published lobby.
  if lobby==hosted_lobby then
    job.lobby=lobby;job.at=directory_time();directory_jobs.metadata=job;return
  end
  local handle=lib.SteamAPI_ISteamMatchmaking_JoinLobby(matchmaking,lobby)
  if handle==0 then job.done(nil,'Steam lobby entry failed');return end
  directory_jobs.enter={handle=handle,at=directory_time(),type='trinity_LobbyEnter',callback=504,done=job.done,code=job.code}
end
local function directory_metadata(job)
  local lobby=job.lobby
  local function data(key)
    local ptr=lib.SteamAPI_ISteamMatchmaking_GetLobbyData(matchmaking,lobby,key)
    return ptr~=nil and ffi.string(ptr) or ''
  end
  local host=id_string(lib.SteamAPI_ISteamMatchmaking_GetLobbyOwner(matchmaking,lobby))
  local token=data('trinity_token')
  local fingerprint=data('trinity_fingerprint')
  local owner_ok=#host==17 and host:match('^%d+$')~=nil
  local hex_ok=token:match('^%x+$')~=nil
  local code_ok=data('trinity_code')==job.code
  local valid=owner_ok and #token==32 and hex_ok and code_ok and #fingerprint==64 and fingerprint:match('^%x+$')
  local diagnostic=string.format('owner_len=%d token_len=%d token_hex=%s code_match=%s fingerprint_len=%d',#host,#token,tostring(hex_ok),tostring(code_ok),#fingerprint)
  if diagnostic~=job.diagnostic then
    job.diagnostic=diagnostic;TRINITY.debug('Steam lobby metadata: %s',diagnostic)
  end
  if valid or directory_time()-job.at>=8 then
    directory_jobs.metadata=nil
    if lobby~=hosted_lobby then lib.SteamAPI_ISteamMatchmaking_LeaveLobby(matchmaking,lobby) end
    if valid then
      TRINITY.debug('Steam code lookup validated')
      job.done({host=host,token=token,fingerprint=fingerprint,code=job.code})
    else job.done(nil,'Lobby data unavailable; retry') end
  elseif not job.refresh_at or directory_time()-job.refresh_at>=1 then
    job.refresh_at=directory_time()
    lib.SteamAPI_ISteamMatchmaking_RequestLobbyData(matchmaking,lobby)
  end
end
function SN.directory_update()
  if not next(directory_jobs) or not directory_ready() then return end
  local metadata=directory_jobs.metadata
  if metadata then directory_metadata(metadata) end
  for _,kind in ipairs({'create','find','enter'}) do
    local job=directory_jobs[kind]
    if job then
    local failed=ffi.new('bool[1]')
    local complete=lib.SteamAPI_ISteamUtils_IsAPICallCompleted(utils,job.handle,failed)
    if complete then
      directory_jobs[kind]=nil
      local result=ffi.new(job.type..'[1]')
      local ok=lib.SteamAPI_ISteamUtils_GetAPICallResult(utils,job.handle,result,ffi.sizeof(job.type),job.callback,failed)
      if ok and not failed[0] then
        local ran,err=pcall(directory_result,kind,job,result[0])
        if not ran and not job.cancelled then job.done(nil,'Steam lobby result failed: '..tostring(err)) end
      elseif not job.cancelled then job.done(nil,'Steam lobby request failed') end
    elseif directory_time()-job.at>25 and not job.notified then
      job.notified=true;job.cancelled=true;job.done(nil,'Steam lobby request timed out')
      -- Keep a cancelled Create handle until completion so a late lobby is left.
      if kind=='find' then directory_jobs[kind]=nil end
    end
    end
  end
end

-- Phones have no Steam client. A `lan.json` in the mod folder switches the
-- same session logic onto the LAN transport; nothing changes without it.
local lan_ok, lan = pcall(TRINITY.load, 'net/lan.lua')
if lan_ok and lan and lan.enabled and lan.enabled() then TRINITY.STEAMNET = lan end
