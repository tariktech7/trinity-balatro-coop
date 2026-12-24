local T=TRINITY
local P=T.progression
local function profile() return (T.profile_before or G.PROFILES)[G.SETTINGS.profile] end
local function location()
  local owner=tostring(T.STEAMNET.my_id())..':'..tostring(G.SETTINGS.profile)
  local dir=love.filesystem.getSaveDirectory()..(T.qa and '/TrinityQA' or '/Trinity')
  assert(T.fs.createDirectory(dir))
  return dir..'/progress-'..T.digest(owner):sub(1,24)..'.jkr',{kind='coop_progress_v1',owner=owner}
end
function T.coop_progress()
  local path,record=location()
  if T.progress_path~=path then
    T.progress_path=path;T.progress_record=record;T.progress_error=nil
    local data,err=T.storage.load(path,record)
    if data and P.valid(data) then T.progress=data
    elseif T.fs.getInfo(path) or T.fs.getInfo(path..'.bak') then
      T.progress=P.new();T.progress_error=err or 'Invalid co-op progress';T.error(T.progress_error)
    else T.progress=P.new() end
  end
  return T.progress,profile()
end
local function persist()
  if T.progress_error then return T.error(T.progress_error) end
  T.progress_dirty=true
  local ok,err=pcall(T.storage.write,T.progress_path,T.progress,T.progress_record)
  if not ok then T.error('Co-op progress could not be saved: '..tostring(err)) end
  if ok then T.progress_dirty=nil end
  return ok
end
function T.flush_coop_progress()
  local now=G.TIMERS.REAL
  if T.progress_dirty and now-(T.progress_retry or -10)>5 then T.progress_retry=now;persist() end
end
function T.coop_stake_limit(deck)
  local p,n=T.coop_progress();return P.limit(p,deck,n)
end
function T.coop_decks()
  local p,n=T.coop_progress();local decks={}
  for _,c in ipairs(G.P_CENTER_POOLS.Back) do if P.deck_available(p,c,n,G.P_CENTERS) then decks[#decks+1]=c end end
  table.sort(decks,function(a,b)return a.order<b.order end)
  return decks
end
function T.validate_run_settings(o)
  if not o or not G.P_CENTERS[o.deck] or not P.deck_available(T.coop_progress(),G.P_CENTERS[o.deck],profile(),G.P_CENTERS) then return nil,'Deck is not unlocked' end
  if type(o.stake)~='number' or o.stake%1~=0 or o.stake<1 or o.stake>T.coop_stake_limit(o.deck) then return nil,'Stake is not unlocked for this deck' end
  if not ({classic=true,trinity=true,hardcore=true,endless=true,quick=true})[o.mode] then return nil,'Invalid co-op mode' end
  if o.shop_mode~=nil and o.shop_mode~='shared' and o.shop_mode~='individual' then return nil,'Invalid shop mode' end
  return true
end
function T.record_coop_win()
  local v=T.view
  if not T.active() or T.solo_content or not v or v.phase=='DEFEAT' or (v.phase~='BLIND_COMPLETE' and v.cleared_round~=v.round) or v.round~=G.GAME.round
    or G.GAME.blind_on_deck~='Boss' or G.GAME.round_resets.ante<8 or (v.ante or 0)<8 then return end
  local p=T.coop_progress()
  local jokers={}
  for _,c in ipairs(G.jokers and G.jokers.cards or {}) do
    if c.config.center.key and not c.trinity_borrowed then jokers[#jokers+1]=c.config.center.key end
  end
  if P.record(p,T.options,T.run_id,jokers) then persist() end
end
local unlock_native=unlock_card
-- A co-op run is seeded for all seats, so Balatro ignores what it would unlock.
-- Rated runs remember it here and unlock it for real in the main menu.
function unlock_card(card,...)
  if T.active() and P.rated(T.options) and card and card.key and card.unlocked==false and not card.mod and not card.wip then
    local p=T.coop_progress();p.unlocks=p.unlocks or {}
    if not p.unlocks[card.key] then p.unlocks[card.key]=true;persist() end
  end
  return unlock_native(card,...)
end
-- During a run the native profile is a scratch copy that T.leave throws away, so
-- the transfer waits for the main menu, where the real profile is loaded again.
function T.transfer_coop_progress()
  if T.in_run or T.qa or T.solo_content or T.pending_run or T.profile_before or not G.MAIN_MENU_UI
    or G.STAGE~=G.STAGES.MAIN_MENU or not T.STEAMNET.my_id() then return end
  local stamp=tostring(G.SETTINGS.profile)..':'..tostring(T.run_id)
  if T.progress_transferred==stamp then return end
  T.progress_transferred=stamp
  local p,native=T.coop_progress()
  if T.progress_error or not native then return end
  local before=not p.backfilled or p.pending~=nil
  local changed=P.transfer(p,native,G.P_CENTERS)
  -- Steamodded reads wins through its own index, which a fresh entry lacks.
  if convert_save_data then convert_save_data(native,true) end
  for key in pairs(p.unlocks or {}) do
    local c=G.P_CENTERS[key]
    if c and c.unlocked==false then unlock_native(c);changed=true end
  end
  for key in pairs(p.discoveries) do
    local c=G.P_CENTERS[key] or G.P_BLINDS[key] or G.P_TAGS[key]
    if c and not c.discovered and c.unlocked~=false then c.discovered=true;c.alert=true;changed=true end
  end
  if changed then
    set_challenge_unlock();check_for_unlock({type='win_deck'});check_for_unlock({type='win_stake'})
    set_discover_tallies();set_profile_progress()
    G:save_progress();G:save_settings();G.FILE_HANDLER.force=true
  end
  if before then persist() end
end
local discover=discover_card
function discover_card(card,...)
  if T.active() and P.rated(T.options) and card and card.key and not card.mod and not card.wip then
    local p=T.coop_progress()
    if not p.discoveries[card.key] then p.discoveries[card.key]=true;persist() end
  end
  return discover(card,...)
end
