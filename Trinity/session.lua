local T=TRINITY
local SN=T.STEAMNET
local json=require('json')
local H=T.elect
local function now() return G.TIMERS and G.TIMERS.REAL or 0 end
-- On-device triage. A freeze leaves the last completed step in
-- Trinity/lan-trace.txt, which is the only way to debug a phone we do not have.
-- Every failure is swallowed: tracing must never be able to break a menu.
local trace_lines={}
function T.trace(step)
  if T.trace_off then return end
  local ok=pcall(function()
    local fs=love and love.filesystem
    if not fs or not fs.write then return end
    if fs.createDirectory then pcall(fs.createDirectory,'Trinity') end
    trace_lines[#trace_lines+1]=string.format('%.2f %s',love.timer.getTime(),tostring(step))
    while #trace_lines>80 do table.remove(trace_lines,1) end
    local head=string.format('version=%s\nos=%s\n',T.version,tostring(love.system and love.system.getOS and love.system.getOS()))
    fs.write('Trinity/lan-trace.txt',head..table.concat(trace_lines,'\n')..'\n')
  end)
  if not ok then T.trace_off=true end
end
function T.digest(s) return (love.data.hash('sha256',s):gsub('.',function(c) return string.format('%02x',c:byte()) end)) end
function T.fingerprint()
  -- Use the installed versions and mod list on every platform. Reading all 52
  -- source files was the first host-only failure path on iOS and also made a
  -- desktop host reject a phone with an identical build. A version bump is the
  -- supported compatibility boundary.
  local mods={tostring(G.VERSION),tostring(SMODS.version),T.version}
  for _,m in ipairs(SMODS.mod_list or {}) do if not m.disabled then mods[#mods+1]=m.id..':'..tostring(m.version) end end
  table.sort(mods)
  return T.digest(table.concat(mods,'\n'))
end
local function uid() return T.digest(tostring(love.math.random())..tostring(love.timer.getTime())..tostring(os.time())..tostring(SN.my_id())):sub(1,32) end
function T.ids()
  local ids={};for id in pairs(T.members) do ids[#ids+1]=id end;table.sort(ids);return ids
end
local function valid_token(token)
  return type(token)=='string' and #token==32 and token:match('^%x+$')
end
local function packet(kind,data)
  return {protocol=1,kind=kind,data=data or {},lobby=T.lobby,run=T.run_id}
end
function T.send(id,kind,data) return SN.send(id,packet(kind,data)) end
function T.broadcast(kind,data)
  for id in pairs(T.members) do if id~=T.me then T.send(id,kind,data) end end
end
function T.is_host() return T.me~=nil and T.host==T.me end
function T.error(msg, diagnostic)
  T.status=T.message(msg)..(diagnostic and ' ['..diagnostic..']' or '')
  T.debug('%s',T.status)
end

local function steam_unavailable()
  return T.error('Steam networking unavailable. Launch Balatro through logged-in Steam.', SN.failure_code and SN.failure_code())
end
local function host_abort(message)
  -- A late listener callback must not leave the lobby page pointing at a host
  -- that has no code. Clear the same lifecycle fields as the initial catch and
  -- return to the safe Host page.
  T.lobby=nil;T.host=nil;T.members={};T.authority=nil;T.view=nil;T.run_id=nil
  T.code_creating=false;T.short_code=nil;T.join_by_code=false;T.joining=false;T.code_pending=nil;T.trace_frame=nil
  T.code_lookup_pending=false;T.pending_connections={};T.friend_request=nil;T.friend_requests={}
  T.join_started=nil;T.last_join=nil;T.recovering=nil;T.host_lost=nil;T.handed_over=nil
  T.previews={};T.preview_epochs={};T.preview_serial=0;T.preview_sent_at=nil
  if SN.directory_close then pcall(SN.directory_close) end
  T.error(message)
  if T.menu then pcall(T.menu,'host') end
end
function T.ensure_short_code()
  if not T.is_host() or not T.lobby or T.code_creating then return end
  local token=T.lobby;T.code_creating=true;T.short_code=nil
  local ok,err=pcall(function()
    T.trace('code:generate')
    -- A resumed lobby keeps its old code, so the code in the group chat still works.
    local code=T.saved_code or T.lobby_code.generate(uid());T.saved_code=nil
    T.trace('code:directory-host')
    SN.directory_host(code,token,T.fingerprint(),function(info,reason)
      T.trace('code:callback')
      -- The listener answers from a later poll. T.publish() is the first code
      -- that reads the lobby state after that callback, so keep it inside the
      -- same guard instead of letting a late error escape the UI loop.
      local handled,late_err=pcall(function()
        if T.lobby~=token then return end
        T.code_creating=false
        if info then T.short_code=info.code;if not T.resuming then T.status='' end;T.trace('code:publish');T.publish();T.trace('code:published') else T.error(reason) end
      end)
      if not handled then host_abort('Lobby code failed: '..tostring(late_err)) end
    end)
    T.trace('code:returned')
  end)
  if not ok then host_abort('Lobby code failed: '..tostring(err)) end
end
function T.cancel_code_search()
  T.code_lookup_pending=false;T.code_search_generation=(T.code_search_generation or 0)+1
  if SN.directory_cancel_find then SN.directory_cancel_find() end
end
-- LAN lobby browser. A phone should not have to type six characters when the
-- other phone sits in the same Wi-Fi: the join page lists every open lobby and
-- one tap joins it through the cached advert, without a second search.
function T.lan_scan_start()
  if T.lan_scanning or T.joining or T.code_lookup_pending then return end
  if T.STEAMNET.kind ~= 'lan' or not SN.directory_browse then return end
  T.lan_lobbies = T.lan_lobbies or {}
  T.lan_scanning = true
  T.lan_error = nil
  local function update(list, _, reason)
    T.lan_lobbies = type(list) == 'table' and list or {}
    T.lan_error = reason
    T.lan_blocked = SN.lan_blocked and SN.lan_blocked() or nil
    T.lan_foreign = SN.lan_foreign and SN.lan_foreign() or 0
    T.lan_reason = SN.lan_reason and SN.lan_reason() or nil
  end
  -- A throwing fingerprint or transport must not escape into Game:update.
  local ok, started = pcall(function() return SN.directory_browse(T.fingerprint(), update) end)
  -- An unavailable UDP socket already answered the callback with its reason.
  if not ok or not started then
    T.lan_scanning = false
    if not ok then T.lan_error = 'LAN discovery unavailable' end
  end
end
function T.lan_scan_stop()
  T.lan_scanning = false
  T.lan_reason = nil
  if SN.directory_browse_stop then pcall(SN.directory_browse_stop) end
end
function T.lan_join(entry)
  if type(entry) ~= 'table' or type(entry.code) ~= 'string' then return end
  return T.join_code(entry.code)
end
-- The host has a saved run open, but it has not been started again yet.
local function resuming_lobby() return T.resuming and not T.in_run end
-- A new lobby takes anyone; a run only takes its own missing players back.
local function seat_open(id)
  if not T.is_host() or not T.lobby then return false end
  if not T.run_id then return not T.in_run and #T.ids()<T.lobby_capacity() end
  if not T.authority then return false end
  if id then return T.members[id]~=nil and not T.members[id].connected end
  for _,m in pairs(T.members) do if not m.connected then return true end end
  return false
end
function T.publish()
  if not T.is_host() then return end
  if T.authority and T.active() and G.STATE==G.STATES.BLIND_SELECT and not T.boss_pending then
    T.flow.capture_native(T.authority,G.GAME)
    T.choice=T.authority.choice
  end
  T.view=T.authority and T.A.view(T.authority,T.me) or nil
  if SN.directory_set_open then SN.directory_set_open(seat_open()) end
  for id in pairs(T.members) do if id~=T.me then
    T.send(id,'state',{members=T.members,short_code=T.short_code,state=T.authority and T.A.view(T.authority,id) or nil,resuming=resuming_lobby() or nil,
      memory=T.memory_state and T.memory_state(id),choice=T.choice,shop_go=T.shop_go,new_run=T.new_run_votes,settings=T.settings,ping_at=now()})
  end end
  if T.memory_match then
    local v=T.memory_state(T.me)
    if v.phase=='closed' or v.phase=='aborted' then
      T.memory_terminal=T.memory_match
      T.memory_terminal.expires=love.timer.getTime()+15
      T.memory_match=nil
    end
    T.memory_receive(v)
  end
end
function T.lobby_capacity()
  return T.settings and T.settings.mode=='memory' and 2 or 4
end
local function mobile_lan_required()
  local os_name=love and love.system and love.system.getOS and love.system.getOS()
  if os_name~='iOS' and os_name~='Android' then return false end
  if T.STEAMNET and T.STEAMNET.kind=='lan' then return false end
  T.error('LAN is not enabled.')
  return true
end
function T.create()
  local function create_lobby()
    T.trace('create:start')
    if mobile_lan_required() then T.trace('create:lan-required');return end
    T.trace('create:lan-ok')
    if T.clear_visuals then T.clear_visuals() end
    T.trace('create:visuals')
    T.previews={};T.preview_epochs={};T.preview_serial=0;T.preview_sent_at=nil
    if not SN.available() then T.trace('create:no-transport');return steam_unavailable() end
    T.trace('create:transport')
    T.me=SN.my_id();T.host=T.me;T.lobby=uid();T.run_id=nil;T.authority=nil;T.view=nil;T.members={};T.votes={};T.choice=nil;T.shop_go=nil
    T.members[T.me]={name=SN.my_name() or 'Host',ready=true,connected=true,seen=now()}
    T.code_join_enabled=true;T.pending_connections={};T.join_by_code=false
    T.status=''
    T.settings=T.settings or {mode='classic',deck='b_red',stake=1,seed=''}
    SN.set_connect('+trinity_join '..T.me..' '..T.lobby)
    T.trace('create:members')
    -- Game:update runs the click and this session tick in the same frame, so
    -- "next tick" would still be before the draw. Count two ticks: the lobby
    -- page is drawn once before the code and the listener are opened.
    T.code_pending=2;T.trace_frame=true
    return true
  end
  local ok,err=xpcall(create_lobby,debug.traceback)
  if not ok then
    host_abort('Lobby creation failed: '..tostring(err))
    return nil
  end
end
function T.join(host,token,by_code)
  if mobile_lan_required() then return end
  if not SN.available() then return steam_unavailable() end
  if T.in_run then return T.error('Leave the current run before joining another lobby.') end
  if T.lobby then
    if T.host==host and T.lobby==token then return true end
    return T.error('Leave the current lobby before joining another')
  end
  if not (type(host)=='string' and host:match('^%d+$') and #host==17 and valid_token(token)) then return T.error('Invalid or expired Steam invite') end
  T.me=SN.my_id();if host==T.me then return end
  if T.clear_visuals then T.clear_visuals() end
  T.previews={};T.preview_epochs={};T.preview_serial=0;T.preview_sent_at=nil
  T.cancel_code_search()
  T.friend_request=nil
  T.join_by_code=by_code==true;T.join_started=now();T.last_join_sent=nil
  T.host=host;T.lobby=token;T.members={};T.joining=true;T.last_join=-10;T.status=T.message('Joining host...');SN.accept(host)
  return true
end
local request_lifetime=60
function T.request_friend_join(id)
  if T.lobby or T.in_run or T.code_lookup_pending or not SN.is_friend(id) then return end
  local pending=T.friend_request
  if pending and now()-pending.at<request_lifetime then return end
  pending={id=id,nonce=uid(),at=now()}
  if not T.send(id,'friend_join_request',{nonce=pending.nonce,fingerprint=T.fingerprint()}) then
    T.status=T.loc('friend_request_failed')
    return
  end
  T.friend_request=pending
  T.status=T.loc('friend_request_sent')
end
function T.answer_friend_join(id,approve)
  local request=T.friend_requests and T.friend_requests[id]
  if not request or now()-request.at>=request_lifetime then return end
  if not T.send(id,'friend_join_reply',{nonce=request.nonce,token=approve and seat_open(id) and T.lobby or nil}) then
    T.status=T.loc('friend_request_failed')
    return
  end
  T.friend_requests[id]=nil
end
function T.join_code(code)
  if mobile_lan_required() then return end
  local normalized,err=T.lobby_code.normalize(code)
  if not normalized then return T.error(err) end
  if normalized==T.short_code and T.is_host() then return T.error('This is your own lobby code') end
  if T.lobby then return T.error('Leave the current lobby before joining another') end
  if T.code_lookup_pending then return end
  T.lan_scan_stop()
  T.code_lookup_pending=true;T.code_search_generation=(T.code_search_generation or 0)+1
  local generation=T.code_search_generation;T.status=T.loc('code_searching')
  SN.directory_find(normalized,function(info,reason)
    if not T.code_lookup_pending or generation~=T.code_search_generation then return end
    T.code_lookup_pending=false
    if not info then T.error(reason)
    elseif info.fingerprint~=T.fingerprint() then T.error('Version/mod fingerprint mismatch')
    elseif info.host==SN.my_id() then T.error('This is your own lobby code')
    else T.join(info.host,info.token,true);T.short_code=normalized end
    if T.menu then T.menu(T.joining and 'lobby' or 'join') end
  end)
end
function T.hand_over(target)
  if T.STEAMNET.kind == 'lan' or not H or not T.is_host() or not T.lobby or T.in_run or T.run_id then
    T.status=T.loc('hand_over_unavailable');return
  end
  if type(target)~='string' or target==T.me or not T.members[target] or not T.members[target].connected then
    T.status=T.loc('hand_over_unavailable');return
  end
  if not T.send(target,'handover',{lobby=T.lobby,members=T.members,settings=T.settings,prev=T.me}) then
    T.status=T.loc('hand_over_failed');return
  end
  T.broadcast('host_change',{host=target,prev=T.me})
  T.handed_over=true
  T.leave()
  return true
end
-- Everything that belongs to one run. The lobby itself is not touched.
function T.end_run()
  T.in_run=false;T.status='';T.choice=nil;T.shop_go=nil;T.leaving_shop=nil;T.pending_action=nil
  T.view=nil;T.new_run_votes=nil;T.unready_result=nil
  T.blind_choice_status=nil;T.blind_intent=nil
  T.boss_pending=nil;T.boss_granted=nil;T.boss_queue=nil
  T.native_mods=nil;T.hand_context=nil
  if T.all_hands_restore_own then T.all_hands_restore_own() end
  T.waiting_offer=nil;T.waiting_transfer=nil;T.granted=nil;T.local_scoring=false
  T.save_deferred=false;T.last_croupier=nil
  if T.preview_ui_remove then T.preview_ui_remove() end
  if T.profile_before then G.PROFILES=T.profile_before;T.profile_before=nil end
  if T.discovery_before then
    for key,v in pairs(T.discovery_before) do
      local c=G.P_CENTERS[key]
      if c then c.discovered=v.discovered;c.unlocked=v.unlocked;c.alerted=v.alerted end
    end
    T.discovery_before=nil
  end
  T.progress_transferred=nil
end
function T.leave()
  if T.host and T.is_host() and not T.handed_over and H and H.successor
    and T.STEAMNET.kind ~= 'lan' and not T.in_run and not T.run_id then
    local successor=H.successor(T.members,T.me)
    if successor then return T.hand_over(successor) end
  end
  if T.clear_visuals then T.clear_visuals() end
  T.lan_scan_stop();T.cancel_code_search();if SN.directory_close then SN.directory_close() end
  T.short_code=nil;T.code_creating=false;T.code_pending=nil;T.trace_frame=nil;T.friend_request=nil;T.friend_requests={}
  T.invite_fallback=nil
  if T.host then
    if T.is_host() then
      if not T.handed_over then T.broadcast('close') end
    else T.send(T.host,'leave') end
  end
  -- Reliable sends are queued. Closing an admitted peer immediately can drop
  -- the final close/leave packet and strand them in a lobby that no longer exists.
  -- Steam expires idle peer sessions on its own.
  if T.joining and T.host and not T.is_host() then SN.close(T.host) end
  SN.set_connect(nil)
  T.host=nil;T.lobby=nil;T.members={};T.authority=nil;T.view=nil;T.joining=false;T.run_id=nil
  T.memory_match=nil;T.memory_view=nil;T.memory_closed_run=nil;T.memory_terminal=nil
  if T.memory_ui_close then T.memory_ui_close() end
  T.unready_result=nil;T.preview_focus=nil
  for id in pairs(T.pending_connections or {}) do SN.close(id) end
  T.pending_connections={};T.code_join_enabled=false;T.join_by_code=false;T.join_started=nil;T.menu_page='root'
  T.solo_content=false;T.resuming=false;T.loading_resume=false;T.saved_code=nil;T.copies=nil;T.follow=nil;T.align=nil;T.linking=nil
  T.handed_over=nil;T.host_lost=nil
  T.resume_run=nil;T.resume_only=nil;T.restored=nil;T.pending_run=nil;T.restarting=nil;T.recovering=false
  T.previews={};T.preview_epochs={};T.preview_serial=0;T.preview_sent_at=nil
  T.end_run()
end
function T.start()
  local ids=T.ids();if not T.is_host() or #ids<2 or #ids>4 then return T.error('Need 2–4 connected players') end
  if T.in_run or T.pending_run or T.memory_match then return end
  for _,m in pairs(T.members) do if not m.ready or not m.connected then return T.error('All players must be ready and connected') end end
  if not T.resuming then
    if T.settings and T.settings.mode=='memory' then return T.memory_start(uid(),ids) end
    if T.validate_run_settings then local ok,err=T.validate_run_settings(T.settings);if not ok then return T.error(err) end end
    T.votes={};T.choice=nil;T.shop_go=nil
    T.run_id=uid();T.options=copy_table(T.settings or {mode='classic',deck='b_red',stake=1})
    T.authority=T.A.new(T.run_id,ids,T.options)
  end
  local copies
  if T.resuming then
    copies={};for id,m in pairs(T.members) do copies[id]=m.copy;m.copy=nil end
  end
  local data={run=T.run_id,resume=T.resuming,copies=copies,seed=type(T.options.seed)=='string' and T.options.seed~='' and T.options.seed or tostring(love.math.random(10000000,99999999)),ids=ids,stake=T.options.stake or 1,options=T.options}
  T.broadcast('start',data);T.pending_run=data;T.publish()
end
-- Same lobby, next run. Every seat swaps to the new run only when its native
-- table is cleared, so packets of the old run can never reach the new one.
function T.restart_run()
  local ids=T.ids()
  if not T.is_host() or not T.in_run or T.pending_run or T.restarting then return nil,'All players must be ready and connected' end
  if #ids<2 or not T.connected() then return nil,'All players must be ready and connected' end
  local options=copy_table(T.settings or T.options)
  options.seed='' -- a typed seed belongs to the run it was typed for
  if T.validate_run_settings then local ok,err=T.validate_run_settings(options);if not ok then return nil,err end end
  T.new_run_votes=nil
  local data={run=uid(),restart=true,seed=tostring(love.math.random(10000000,99999999)),ids=ids,stake=options.stake or 1,options=options}
  T.broadcast('restart',data);T.pending_run=data;return true
end
-- Called between the two native tables of a restart.
function T.next_run(d)
  T.end_run()
  T.votes={};T.shop_go=nil;T.run_id=d.run;T.options=d.options
  T.previews={};T.authority=T.is_host() and T.A.new(d.run,d.ids,d.options) or nil
end
function T.request(kind,data)
  if not T.host then return end
  if T.is_host() then return T.handle(T.me,packet(kind,data)) end
  return T.send(T.host,kind,data)
end
local function phase_key() return T.flow.native_key(G.GAME) end
local function all_connected()
  for _,m in pairs(T.members) do if not m.connected then return false end end;return true
end
-- The own game keeps its table; joining again happens by itself.
local function lose_host(message)
  T.recovering=true;T.copies=nil;T.last_join=nil;T.error(message)
  if T.STEAMNET.kind=='lan' then SN.close(T.host) end
end
local function grant_hand(id,grant)
  if id==T.me then T.granted=grant else T.send(id,'grant',grant) end
end
local function release_hands()
  if not T.authority or not all_connected() then return end
  local s=T.authority
  if T.sequence and s.presentation then
    local changed,id,grant=T.sequence.advance(s,T.members)
    if id then T.A.late_mods(s,id);grant_hand(id,grant)end
    return changed
  end
  local grants=T.A.release_hands(s)
  if grants and T.sequence then
    local id,grant=T.sequence.start(s,grants);grant_hand(id,grant)
  else for id,grant in pairs(grants or {})do grant_hand(id,grant)end end
end
-- A restarted game lost everything it had in the air: give its hand back and
-- free the others. What it already scored stays in the ledger.
function T.release_seat(id)
  local s=T.authority;local p=s and s.players[id];if not p then return end
  T.sequence.drop(s,id)
  if p.pending then T.A.cancel(s,id,p.pending) end
  p.ready=false
  for key,offer in pairs(T.X.view(s)) do if offer.from==id or offer.to==id then T.X.resolve(s,id,key,false) end end
  if s.reroll and s.reroll.owner==id then s.reroll=nil;s.seq=s.seq+1 end
end
function T.connected() return T.host~=nil and not(T.in_run and T.recovering) and next(T.members)~=nil and not T.joining and all_connected() end
local function host_action(from,kind,d)
  local s=T.authority
  if kind=='ready' and not T.in_run then T.members[from].ready=d.value==true;T.publish();return end
  if resuming_lobby() then return end -- a game that is still open has to load its copy first
  if kind=='choice' then
    -- Never drop a tap silently: the player otherwise sees a dead Blind button.
    if not s then
      if from==T.me then T.error('No shared Blind plan yet') else T.send(from,'error',{reason='No shared Blind plan yet'}) end
      return
    end
    local reason
    if type(d.key)~='string' or d.key~=phase_key() then reason='Blind selection changed; confirm the current choice'
    elseif not all_connected() then reason='A player is recovering' end
    if reason then
      -- Drop the queued tap as well, so the panel cannot keep showing a pick
      -- the ledger refused.
      if from==T.me then T.blind_intent=nil;T.blind_choice_status=nil;T.error(reason)
      else T.send(from,'error',{reason=reason}) end
      return
    end
    local ok,err=T.flow.vote(s,from,d)
    if not ok then if from==T.me then T.error(err) else T.send(from,'error',{reason=err}) end end
    T.choice=s.choice;T.publish()
    return
  end
  if not s or d.run~=s.run then return end
  if kind=='new_run' then
    local ok,err=T.new_run_vote(from,d.value)
    if not ok then if from==T.me then T.error(err) else T.send(from,'error',{reason=err}) end end
    T.publish();return
  end
  local ok,err
  if kind=='reroll_begin' or kind=='reroll_commit' then
    local result
    if not all_connected() then err='A player is recovering'
    elseif kind=='reroll_begin' then result,err=T.flow.reserve(s,from,d)
    else result,err=T.flow.commit(s,from,d,type(d.boss)=='string' and G.P_BLINDS[d.boss] and G.P_BLINDS[d.boss].boss) end
    if kind=='reroll_commit' and result then G.GAME.round_resets.blind_choices.Boss=result;T.choice=nil end
    local response={id=d.id,ok=result~=nil,done=type(result)=='string',reason=err}
    if from==T.me then T.boss_granted=response else T.send(from,'reroll_result',response) end
    T.publish();return
  elseif kind=='enter' then
    if d.boss~=s.boss then err='Native Boss differs from shared selection' else ok,err=T.A.enter(s,from,d.round,d.hands,d.target) end
  elseif kind=='blind_change' and d.round==s.round then ok,err=T.A.retarget(s,d.target,d.disabled)
  elseif kind=='begin' then
    if type(d.metadata)=='table'then T.sy.metadata(s.players[from],d.metadata);if T.coop then T.coop.metadata(s,from,d.metadata);if d.metadata.coop_level_events then T.coop.level_events(s,from,d.metadata.coop_level_events,T.sy.mail)end end end
    if not all_connected() then
      -- A waiting seat repeats its request. Rejecting an accepted hand would make
      -- that game forget it while the ledger waits for it forever.
      local p=s.players[from]
      if d.action and (p.pending==d.action or p.hand_ready==d.action) then return end
      if from==T.me then T.pending_action=nil;T.granted=nil;T.error('A player is recovering')
      else T.send(from,'reject',{action=d.action,reason='A player is recovering'}) end
      return
    end
    ok,err=T.A.hand_ready(s,from,d)
    if ok and T.coop and s.players[from].hand_ready then T.coop.ready_selection(s,from,d)end
    if ok and s.players[from].pending==d.action and (not s.presentation or T.sequence.current(s)==from)then
      local cached=s.presentation and s.presentation.grants[from]
      grant_hand(from,cached or {action=d.action,round=d.round,mods=s.players[from].mods,volley=s.volley})
    end
  elseif kind=='unready_hand' then
    ok,err=T.A.hand_unready(s,from,d)
    local response={action=d.action,ok=ok==true,reason=err}
    if from==T.me then T.unready_result=response else T.send(from,'unready_result',response) end
    T.publish();return
  elseif kind=='presentation_ack' and T.sequence then
    ok=T.sequence.ack(s,from,d)
  elseif kind=='score' then
    if s.presentation and T.sequence.current(s)~=from and not s.receipts[from..':'..tostring(d.action)]then
      err='Wait for your native hand stage'
    else
      ok,err=T.A.score(s,from,d)
      if ok and s.presentation then
        local events=0;if T.native_receive then events=T.native_receive(from,d.presentation,true)end
        if events~=nil then T.sequence.finish(s,from,events)end
      end
    end
  elseif kind=='coop_level'then
    if not T.coop then return end
    ok,err=T.coop.level_events(s,from,d.events,T.sy.mail)
  elseif kind=='coop_vote'or kind=='coop_activate'or kind=='coop_pick'then
    if not T.coop then return end
    if type(d.metadata)=='table'then T.sy.metadata(s.players[from],d.metadata);T.coop.metadata(s,from,d.metadata)end
    if kind=='coop_vote'then ok,err=T.coop.vote(s,from,d,all_connected(),T.sy.mail)
    elseif kind=='coop_activate'then ok,err=T.coop.activate(s,from,d,all_connected())
    else ok,err=T.coop.pick(s,from,d,all_connected(),T.sy.mail)end
  elseif kind=='status' and type(d.metadata)=='table' then T.sy.status(s,from,d.metadata);if T.coop then T.coop.metadata(s,from,d.metadata,all_connected()and T.sy.mail or nil);if d.metadata.coop_level_events then T.coop.level_events(s,from,d.metadata.coop_level_events,T.sy.mail)end end;s.seq=s.seq+1;ok=true
  elseif kind=='offer' then
    if type(d.metadata)=='table' then T.sy.metadata(s.players[from],d.metadata) end
    local id;id,err=T.X.offer(s,from,d);ok=id~=nil
    if ok then T.A.transfer_feedback(s,s.offers[id],from) end
    if from==T.me then T.waiting_offer=nil else T.send(from,'offer_result',{ok=ok,reason=err}) end
  elseif kind=='resolve_offer' then
    ok,err=T.X.resolve(s,from,d.id,d.accept==true,T.sy.mail)
    if ok then T.A.transfer_feedback(s,s.offers[d.id],from) end
  elseif kind=='cancel' then
    ok,err=T.A.cancel(s,from,d.action)
    if ok and T.sequence then T.sequence.cancel(s,from)end
  elseif kind=='exhaust' then ok,err=T.A.exhaust(s,from,d.round)
  elseif kind=='shop_ready' then
    -- A voucher bought just before Ready still reaches everybody in the shop.
    T.sy.status(s,from,d.metadata)
    if T.coop and T.coop.pending(s)then
      local reason='Finish the team transaction first'
      if from==T.me then T.error(reason) else T.send(from,'error',{reason=reason}) end
      return
    end
    if d.round~=s.round or (s.phase~='BLIND_COMPLETE' and s.phase~='SHOPS') or next(T.X.view(s)) then return end
    s.phase='SHOPS';s.players[from].ready=d.value==true;s.seq=s.seq+1
    local all=all_connected();for _,p in pairs(s.players) do if not p.ready then all=false end end
    if all then T.shop_go=s.round;s.phase='BLIND_SELECT' end
    ok=true
  end
  if ok then release_hands();T.publish()
  elseif err then
    if from==T.me then
      T.error(err)
      if kind=='begin' and T.pending_action and T.pending_action.id==d.action then T.pending_action=nil end
    else T.send(from,'reject',{action=d.action,reason=err}) end
  end
end
function T.handle(from,m)
  if type(m)~='table' or m.protocol~=1 or type(m.kind)~='string' or type(m.data)~='table' then return end
  local d=m.data;local kind=m.kind
  T.rates=T.rates or {}
  local rate=T.rates[from]
  if not rate or now()-rate.at>1 then rate={at=now(),count=0};T.rates[from]=rate end
  if kind=='presentation'then rate.native=(rate.native or 0)+1;if rate.native>32 then return end
  else rate.count=rate.count+1;if rate.count>64 then return end end
  if kind=='friend_join_request' then
    if not valid_token(d.nonce) or not SN.is_friend(from) then return end
    local compatible=d.fingerprint==T.fingerprint()
    if not seat_open(from) or not compatible then
      T.send(from,'friend_join_reply',{nonce=d.nonce,incompatible=not compatible})
      return
    end
    -- An original player of this run does not have to be approved again.
    if T.run_id then T.send(from,'friend_join_reply',{nonce=d.nonce,token=T.lobby});return end
    T.friend_requests=T.friend_requests or {}
    T.friend_requests[from]={nonce=d.nonce,at=now(),name=SN.friend_name(from)}
    return
  end
  if kind=='friend_join_reply' then
    local pending=T.friend_request
    if not pending or from~=pending.id or d.nonce~=pending.nonce or now()-pending.at>=request_lifetime then return end
    T.friend_request=nil
    if valid_token(d.token) and T.join(from,d.token) then
      if T.menu then T.menu('lobby') end
    elseif d.incompatible then T.error('Version/mod fingerprint mismatch')
    else T.status=T.loc('friend_request_declined') end
    return
  end
  if kind=='invite' and not T.in_run and type(d.token)=='string' and #d.token==32 and SN.is_friend(from) then
    T.invites[from]={name=SN.friend_name(from),token=d.token};return
  end
  if not T.lobby or m.lobby~=T.lobby then
    -- An out-of-date Steam invite should fail immediately, using its original
    -- token so the joining client can authenticate the reply against its attempt.
    if kind=='join' and valid_token(m.lobby) and SN.is_friend(from) and not (d.waiting and not T.lobby) then
      SN.send(from,{protocol=1,kind='error',lobby=m.lobby,data={reason='Invalid or expired Steam invite'}})
    end
    return
  end
  if kind=='handover' and from==T.host and T.lobby and not T.is_host() then
    local ok,err=H and H.adopt(T,d,from)
    if not ok then T.send(from,'error',{reason='Host handover rejected: '..tostring(err)});return end
    T.ensure_short_code()
    T.status=T.loc('host_taken_over')
    T.publish()
    return
  end
  if kind=='host_change' and type(d.host)=='string' then
    if T.in_run then return end
    local prev=T.host
    local expected=H and prev and H.successor(T.members or {},prev)
    -- Only the current host may redirect at will; an elected successor may
    -- claim the lobby only after the current host has actually gone silent.
    local silent=prev and (now()-(T.host_seen or 0))>12
    if d.host~=T.me and prev and (from==prev or (silent and from==expected and from==d.host and d.prev==prev)) then
      local was_host=T.is_host()
      T.host=d.host;T.host_seen=now();T.host_lost=nil;T.recovering=false
      if T.members[d.host] then T.members[d.host].connected=true;T.members[d.host].seen=now() end
      SN.accept(d.host)
      if was_host and from~=prev then
        -- A host that was already replaced must not keep a second, stale lobby.
        T.leave()
        T.status=T.loc('host_taken_over')
        if T.menu then T.menu('join') end
        return
      end
      T.status=T.loc('host_handed_over',(T.members[d.host] and T.members[d.host].name) or d.host)
    end
    return
  end
  if kind=='resume_query' then
    if from~=T.host or T.is_host() or not (T.joining or T.in_run and T.recovering) then return end
    if not T.recovery.valid_query(d.run,d.ids,T.me,T.host) or d.run~=m.run then return end
    if T.resume_run and d.run~=T.resume_run or T.in_run and d.run~=T.run_id then return end
    if not T.copies then
      T.copies=T.storage.copies(d.run,d.ids,T.resume_only)
      T.last_join=-10
    end
    return
  end
  if kind=='join' and T.is_host() then
    if not SN.is_friend(from) and not (T.code_join_enabled and d.by_code==true) and not (T.run_id and T.members[from]) then return end
    if d.fingerprint~=T.fingerprint() then T.send(from,'error',{reason='Version/mod fingerprint mismatch'});return end
    if T.run_id and not T.members[from] then T.send(from,'error',{reason='Run already started; no late join'});return end
    if not T.members[from] and #T.ids()>=T.lobby_capacity() then T.send(from,'error',{reason='Lobby full'});return end
    if d.selected and d.selected~=T.run_id then
      T.send(from,'error',{reason='Matching original checkpoint required for recovery'});return
    end
    -- A game that kept running only lost the connection. Everyone else resumes
    -- from the saved copy that fits this ledger.
    local copy
    if T.authority and not (T.in_run and d.live==true and m.run==T.run_id) then
      if d.copies==nil then
        T.send(from,'resume_query',{run=T.run_id,ids=T.ids()});return
      end
      local p=T.authority.players[from]
      copy=T.recovery.pick(T.recovery.ledger_position(T.authority),d.copies,T.run_id,p and p.hands)
      if not copy then
        local known=false
        for i=1,2 do
          local c=type(d.copies)=='table' and d.copies[i]
          if type(c)=='table' and c.run==T.run_id then known=true end
        end
        T.send(from,'error',{reason=known and 'Checkpoint action/hand state mismatch; recover matching backup' or 'Matching original checkpoint required for recovery'});return
      end
    end
    T.members[from]=T.members[from] or {name=SN.friend_name(from),ready=false}
    T.members[from].seen=now();T.members[from].connected=true
    if T.pending_connections then T.pending_connections[from]=nil end
    if T.authority then T.A.reset_hand_ready(T.authority) end
    -- A rejoining process starts its ephemeral sequence at one again.
    if T.previews then T.previews[from]=nil end
    T.preview_epochs=T.preview_epochs or {};T.preview_epochs[from]=(T.preview_epochs[from] or 0)+1
    if copy then
      T.members[from].ready=true
      if T.in_run then
        T.release_seat(from)
        T.send(from,'start',{run=T.run_id,resume=true,copies={[from]=copy.id},seed='',ids=T.ids(),stake=T.options.stake or 1,options=T.options})
        release_hands()
      else T.members[from].copy=copy.id end
    end
    T.publish();return
  end
  if from~=T.host and not T.members[from] then return end
  if T.members[from] then
    T.members[from].seen=now()
    if not (T.is_host() and resuming_lobby()) or T.members[from].copy then T.members[from].connected=true end
  end
  if kind=='heartbeat' then
    if T.is_host() and type(d.echo)=='number' and d.echo<=now() and now()-d.echo<10 then T.members[from].ping=math.floor((now()-d.echo)*1000) end
    return
  end
  if kind=='presentation' then
    if T.in_run and m.run==T.run_id and T.native_receive then
      if T.is_host()then
        if T.members[from] and T.members[from].connected and T.authority and T.sequence.current(T.authority)==from then T.native_receive(from,d,false)end
      elseif from==T.host and type(d.owner)=='string' and T.members[d.owner]then T.native_receive(d.owner,d,false)end
    end
    return
  end
  if kind=='preview' then
    if not T.run_id or m.run~=T.run_id or not T.in_run then return end
    T.previews=T.previews or {}
    if T.is_host() then
      if not T.members[from] or not T.members[from].connected then return end
      local previous=T.previews[from]
      if previous and now()-previous.at<T.preview.interval*.8 then return end
      local reveal=T.coop and T.authority and T.coop.owns(T.authority,'trader')and T.authority.coop.revealed==T.authority.round
      local frame=T.preview.clean(d.frame,reveal);if not frame then return end
      frame.epoch=T.preview_epochs and T.preview_epochs[from] or 0
      if T.preview.accept(T.previews,from,frame,now(),reveal) then
        for id in pairs(T.members) do if id~=T.me and id~=from then T.send(id,'preview',{owner=from,frame=T.previews[from].frame}) end end
      end
    elseif from==T.host and type(d.owner)=='string' and d.owner~=T.me and T.members[d.owner] then
      T.preview.accept(T.previews,d.owner,d.frame,now(),T.coop_reveal and T.coop_reveal())
    end
    return
  end
  if kind=='leave' and T.is_host() then
    if T.memory_match then
      T.memory_packet(from,'memory_abort',{run=T.run_id})
      T.members[from]=nil
      T.publish()
      return
    end
    if T.authority then T.A.reset_hand_ready(T.authority) end
    if T.in_run or T.resuming then
      T.members[from].connected=false;T.members[from].seen=-100;T.members[from].copy=nil
      if not T.in_run then T.members[from].ready=false end
    else T.members[from]=nil end
    T.publish();return
  end
  if from==T.host then
    T.host_seen=now()
    if kind=='error' then
      T.blind_intent=nil;T.blind_choice_status=nil
      if T.joining then
        T.leave()
        T.error(d.reason or 'Steam session error')
        if T.menu then T.menu('join') end
      else T.error(d.reason or 'Steam session error') end
      return
    end
    if kind=='close' then
      if T.memory_view then
        T.leave()
        T.status=T.loc('memory_interrupted')
        if T.menu then T.menu('join') end
      elseif T.in_run then lose_host('Host disconnected. Run paused; keep game open for recovery.')
      else T.leave() end;return
    end
    if T.resume_run and (kind=='state' and m.run~=T.resume_run or kind=='start' and (not d.resume or d.run~=T.resume_run)) then return end
    if kind=='state' then
      if type(d.members)~='table' or not d.members[T.me] then return end
      -- A run already lists its missing players; only the answer to the own join counts.
      if T.joining and d.members[T.me].connected==false then return end
      if T.joining then T.status='';T.join_started=nil end
      T.host_lost=nil
      if T.in_run and d.resuming and not T.pending_run then
        -- The host reopened this run. Stay paused until it starts again.
        T.members=d.members;T.recovering=true
        if type(d.ping_at)=='number' then T.send(T.host,'heartbeat',{echo=d.ping_at}) end
        return
      end
      T.members=d.members;T.joining=false;T.recovering=false;T.settings=d.settings or T.settings
      if T.invites then T.invites[from]=nil end
      if d.short_code and T.lobby_code then T.short_code=T.lobby_code.normalize(d.short_code) end
      if type(d.ping_at)=='number' then T.send(T.host,'heartbeat',{echo=d.ping_at}) end
      if type(d.state)=='table' and d.state.run==T.run_id and (not T.view or d.state.seq>=T.view.seq) then T.view=d.state end
      T.choice=T.flow.next_choice(T.choice,d.choice,T.view);T.shop_go=d.shop_go
      T.new_run_votes=type(d.new_run)=='table' and d.new_run or nil
      if d.memory and T.memory_receive then T.memory_receive(d.memory) end
      return
    elseif kind=='start' and (not T.in_run or d.resume and T.recovering and d.run==T.run_id) and type(d.run)=='string' and type(d.seed)=='string' and type(d.ids)=='table' and #d.ids>=2 and #d.ids<=4 then
      if d.resume then
        if not T.recovery.valid_query(d.run,d.ids,T.me,T.host) or type(d.copies)~='table' then return end
        local chosen=d.copies[T.me]
        if type(chosen)~='string' or #chosen>64 or T.resume_only and chosen~=T.resume_only then return end
      end
      T.run_id=d.run;T.options=d.options or {mode='classic'};T.pending_run=d;return
    elseif kind=='restart' and T.in_run and not T.restarting and type(d.run)=='string' and d.run~=T.run_id and type(d.seed)=='string' and type(d.ids)=='table' and #d.ids>=2 and #d.ids<=4 then
      d.restart=true;d.options=type(d.options)=='table' and d.options or T.options;T.pending_run=d;return
    elseif kind=='grant' and T.pending_action and d.action==T.pending_action.id then
      if T.sy and T.sy.clean_mods then d.mods=T.sy.clean_mods(d.mods) end
      T.granted=d;return
    elseif kind=='unready_result' then T.unready_result=d;return
    elseif kind=='reject' then
      if T.pending_action and d.action==T.pending_action.id and T.pending_action.stage=='begin' then T.pending_action=nil end
      T.waiting_transfer=nil;T.error(d.reason or 'Hand rejected');return
    elseif kind=='offer_result' then
      T.waiting_offer=nil;if not d.ok then T.error(d.reason or 'Transfer rejected') end;return
    elseif kind=='reroll_result' then T.boss_granted=d;return
    end
  end
  if T.is_host() and T.members[from] then
    if T.memory_match then return T.memory_packet(from,kind,d) end
    return host_action(from,kind,d)
  end
end
-- Balatro restarts its clock on the way to the main menu. Every "not before"
-- mark of the last run would then lie minutes ahead: packets were dropped and
-- nothing was sent until the new clock had caught up.
local function follow_clock()
  local t=now()
  if t<(T.clock or 0) then
    for _,mark in ipairs({'last_scan','last_beat','last_join','last_link','last_status','hud_at','preview_sent_at',
      'preview_layout_at','menu_refresh','coop_menu_at','progress_retry','native_ack_at','native_own_at'}) do T[mark]=nil end
    T.rates={}
    if T.host_seen then T.host_seen=t end
    for _,m in pairs(T.members) do if m.seen and m.seen>t then m.seen=t end end
  end
  T.clock=t
end
function T.session_update()
  local ok,err=xpcall(function()
  if not SN.available() then return end
  T.me=T.me or SN.my_id()
  follow_clock()
  if not T.registered_session_request and SN.on_session_requested then
    T.registered_session_request=SN.on_session_requested(function(id)
      if id==T.host or T.members[id] or SN.is_friend(id) then SN.accept(id);return end
      if not T.lobby or not T.is_host() or not T.code_join_enabled or T.run_id or #T.ids()>=T.lobby_capacity() then return end
      T.pending_connections=T.pending_connections or {};local count=0;for _ in pairs(T.pending_connections) do count=count+1 end
      if count>=8 and not T.pending_connections[id] then return end
      T.pending_connections[id]=T.pending_connections[id] or now();SN.accept(id)
    end)
  end
  if not T.registered_join then
    T.registered_join=SN.on_join_requested(function(_,connect)
      local host,token=connect:match('trinity_join%s+(%d+)%s+(%x+)')
      T.debug('Steam invite callback received; valid=%s',tostring(host~=nil))
      if host then
        T.join(host,token)
        if not T.in_run and not T.memory_view and T.menu then T.menu(T.lobby and 'lobby' or 'join') end
      end
    end)
    local host,token=SN.launch_line():match('trinity_join%s+(%d+)%s+(%x+)');if host and T.join(host,token) and T.menu then T.menu('lobby') end
  end
  -- Balatro does not pump luasteam callbacks in its normal menu update.
  -- Register first, then dispatch on the game thread even while an overlay is open.
  if G.STEAM and type(G.STEAM.runCallbacks)=='function' then
    local ok,err=pcall(G.STEAM.runCallbacks)
    if not ok and T.callback_error~=tostring(err) then
      T.callback_error=tostring(err);T.debug('Steam callback dispatch failed: %s',T.callback_error)
    elseif ok then T.callback_error=nil end
  end
  if T.trace_frame then T.trace('pump:start') end
  if SN.directory_update then SN.directory_update() end
  if T.trace_frame then T.trace('pump:done') end
  if T.code_pending then
    T.code_pending=T.code_pending-1
    if T.code_pending<=0 then
      T.code_pending=nil
      T.trace('frame:code-start')
      T.ensure_short_code()
      T.trace('frame:code-done')
    end
  end
  local t=now()
  if T.friend_request and t-T.friend_request.at>=request_lifetime then
    T.friend_request=nil;T.status=T.loc('friend_request_expired')
  end
  for id,request in pairs(T.friend_requests or {}) do
    if t-request.at>=request_lifetime or not seat_open(id) then T.friend_requests[id]=nil end
  end
  for id,at in pairs(T.pending_connections or {}) do
    if T.members[id] then T.pending_connections[id]=nil
    elseif t-at>15 then SN.close(id);T.pending_connections[id]=nil;if T.rates then T.rates[id]=nil end end
  end
  if t-(T.last_scan or -10)>1 then
    T.last_scan=t
    T.steam_friends=SN.friends_in_game()
    for _,f in ipairs(T.steam_friends) do SN.accept(f.id) end
    if T.host and T.host~=T.me then SN.accept(T.host) end
  end
  for _,p in ipairs(SN.receive()) do
    local ok,err=pcall(T.handle,p.from,p.msg);if not ok then T.error('Rejected session packet: '..tostring(err)) end
  end
  if T.active() and not T.recovering and t-(T.preview_sent_at or -10)>=T.preview.interval then
    T.preview_sent_at=t;T.preview_serial=(T.preview_serial or 0)+1
    local frame=T.preview.capture(G,T.preview_serial,T.view and T.view.volley or 0)
    T.local_preview_frame=frame
    if frame then
      local signature=frame.phase..':'..#frame.hand..':'..#frame.play
      if T.preview_capture_signature~=signature then
        T.preview_capture_signature=signature
        T.debug('Preview capture: phase=%s hand=%d play=%d',frame.phase,#frame.hand,#frame.play)
      end
      if T.is_host() then T.broadcast('preview',{owner=T.me,frame=frame})
      else T.send(T.host,'preview',{frame=frame}) end
    end
  end
  if T.native_flush then T.native_flush()end
  local rejoining=T.in_run and T.recovering and not T.is_host() and not T.pending_run
  -- LAN needs a new socket after the host restarted; Steam finds it by its id.
  if (T.joining or rejoining) and T.short_code and SN.linked and not SN.linked() and not T.linking and t-(T.last_link or -10)>3 then
    T.last_link=t;T.linking=true
    SN.directory_find(T.short_code,function() T.linking=nil end)
  end
  if (T.joining or rejoining) and not T.linking and t-(T.last_join or -10)>2 then
    T.last_join=t
    local sent=T.send(T.host,'join',{fingerprint=T.fingerprint(),by_code=T.join_by_code,copies=T.copies,
      selected=T.resume_run,live=rejoining or nil,waiting=(rejoining or T.restored~=nil) or nil})
    if sent~=T.last_join_sent then
      T.debug('Join handshake queued by Steam: %s',tostring(sent))
      T.last_join_sent=sent
    end
  end
  if T.joining and T.join_started and t-T.join_started>35 then
    if SN.connection_state then T.debug('Steam join timeout, connection state=%s',tostring(SN.connection_state(T.host))) end
    T.leave();T.menu_page='join';T.error('Join timed out; check code and host');if T.menu then T.menu('join') end
  end
  if T.lobby and t-(T.last_beat or -10)>1 then
    T.last_beat=t
    if T.is_host() then
      for id,m in pairs(T.members) do if id~=T.me and t-(m.seen or 0)>12 then
        if m.connected and T.authority then T.A.reset_hand_ready(T.authority) end
        m.connected=false
      end end
      T.publish()
    else
      T.send(T.host,'heartbeat')
      if not T.in_run and not T.pending_run and not T.joining and not T.recovering and t-(T.host_seen or t)>12 then
        local successor=T.host and H and H.successor(T.members or {},T.host)
        if successor==T.me and T.lobby then
          if not T.host_lost then T.host_lost=t
          elseif t-T.host_lost>4 then
            local previous=T.host
            T.host=T.me;T.host_seen=t;T.recovering=false;T.host_lost=nil
            T.short_code=nil;T.ensure_short_code()
            T.broadcast('host_change',{host=T.me,prev=previous})
            if previous then T.members[previous]=nil end
            T.publish()
            T.status=T.loc('host_taken_over')
          end
        elseif T.host_lost then
          if t-T.host_lost>16 then
            T.leave()
            T.error('Host disconnected. Join a new lobby.')
            if T.menu then T.menu('join') end
          end
        else T.host_lost=t end
      elseif T.in_run and not T.recovering and t-(T.host_seen or t)>12 then
        lose_host('Host connection lost; transitions and input paused')
        if T.menu then T.menu('lobby') end
      end
    end
  end
  if T.trace_frame and not T.code_pending then T.trace_frame=nil;T.trace('frame:end') end
  end,debug.traceback)
  if not ok then
    -- A throwing frame must not leave the one-shot trace armed: it would
    -- rewrite the file every frame for the rest of the session.
    T.trace_frame=nil
    local text='session update: '..tostring(err)
    if T.loop_error~=text then
      T.loop_error=text
      if T.debug then pcall(T.debug,'Session update failed: %s',text) end
      pcall(T.error,'Session update failed: '..tostring(err))
    end
  end
end
if jit then jit.off(T.session_update,true) end
