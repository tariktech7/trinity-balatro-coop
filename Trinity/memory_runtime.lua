local T=TRINITY
local M=T.Memory
local function now() return love.timer.getTime() end
function T.memory_rank(keys)
  local cards={}
  local ok,result=pcall(function()
    for _,key in ipairs(keys) do
      cards[#cards+1]=Card(0,0,G.CARD_W,G.CARD_H,assert(G.P_CARDS[key]),G.P_CENTERS.c_base,
        {bypass_discovery_center=true,bypass_discovery_ui=true})
    end
    return evaluate_poker_hand(cards)
  end)
  for _,card in ipairs(cards) do card:remove() end
  if not ok then error(result) end
  for i=#M.categories,1,-1 do
    local category=M.categories[i]
    if next(result[category] or {}) then
      local strength=M.tiebreak(category,keys)
      local display=category=='Straight Flush' and strength[2]==14 and 'Royal Flush' or category
      return display,strength
    end
  end
  error('Missing native Memory Poker result')
end
function T.memory_start(run,ids)
  if G.STAGE~=G.STAGES.MAIN_MENU then return T.error(T.loc('memory_main_menu')) end
  if #ids~=2 then return T.error(T.loc('memory_two')) end
  local rounds,seconds=T.settings.memory_rounds or 5,T.settings.memory_seconds or 25
  if not M.valid(rounds,seconds) then return T.error(T.loc('memory_bad_settings')) end
  local guest=ids[1]==T.me and ids[2] or ids[1]
  T.run_id=run
  T.memory_terminal=nil
  T.memory_match=M.new(run,{T.me,guest},rounds,seconds,now(),love.math.random)
  T.publish()
  return true
end
function T.memory_state(id)
  local s=T.memory_match or T.memory_terminal
  if s and s.expires and s.expires<=now() then
    T.memory_terminal=nil
    return
  end
  if s then
    local seat=id==s.ids[1] and 1 or id==s.ids[2] and 2
    if seat then return M.view(s,seat,now()) end
  end
end
function T.memory_receive(v)
  if type(v)~='table' or type(v.ids)~='table' or v.ids[1]~=T.host
    or v.ids[2]==T.host or v.ids[v.seat]~=T.me or not T.members[v.ids[2]]
    or type(v.run)~='string' or type(v.seq)~='number' or T.in_run or T.pending_run then return end
  if T.memory_closed_run==v.run or (T.run_id and T.run_id~=v.run) then return end
  local previous=T.memory_view
  if previous and v.seq<=previous.seq then return end
  if G.STAGE~=G.STAGES.MAIN_MENU then
    if not T.is_host() then T.send(T.host,'memory_abort',{run=v.run}) end
    return
  end
  local ok,balance=pcall(T.memory_history.update,v)
  v.head_to_head=ok and balance or previous and previous.head_to_head
  if not ok and T.memory_history_error~=balance then
    T.memory_history_error=balance
    T.debug('Memory Poker history: %s',tostring(balance))
  end
  if v.phase=='closed' or v.phase=='aborted' then
    T.memory_closed_run=v.run
    T.memory_view=nil
    T.run_id=nil
    T.memory_ui_close()
    if v.phase=='aborted' then T.status=T.loc('memory_interrupted') end
    T.menu('lobby')
    return
  end
  T.run_id=v.run
  T.memory_view=v
end
function T.memory_packet(from,kind,d)
  local s=T.memory_match
  if not s or not T.is_host() or d.run~=s.run then return end
  local seat=from==s.ids[1] and 1 or from==s.ids[2] and 2
  if not seat then return end
  if kind=='memory_abort' then
    s.phase,s.deadline='aborted',nil
    s.seq=s.seq+1
    T.publish()
    return
  end
  if kind~='memory_action' or not T.connected() then return end
  local ok,changed=pcall(M.action,s,seat,d.action,d,now(),T.memory_rank)
  if not ok then
    T.debug('Memory Poker native evaluation: %s',tostring(changed))
    s.phase,s.deadline='aborted',nil
    s.seq=s.seq+1
  end
  if changed or not ok then T.publish() end
end
function T.memory_update()
  if T.memory_match then
    local s=T.memory_match
    if not T.connected() then
      s.phase,s.deadline='aborted',nil
      s.seq=s.seq+1
      T.publish()
    elseif M.tick(s,now(),love.math.random) then T.publish() end
  end
  if T.memory_view then T.memory_ui_update(T.memory_view) end
end
