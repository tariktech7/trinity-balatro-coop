-- Which saved copies of one run belong together. The host's ledger is the truth;
-- a teammate may resume from the same place or from slightly before it, because
-- every game writes its own checkpoint at its own moment.
local R={}
local SLOTS={Small=1,Big=2,Boss=3}
-- Order inside one round: hand play, payout/shop, next Blind choice.
local ACTIVE,AFTER,SELECT=1,2,3
local function key_parts(key)
  local round,slot=tostring(key):match('^(%d+):(%a+)$')
  return tonumber(round),slot
end
function R.native_position(native,states)
  local game=type(native)=='table'and native.GAME
  if type(game)~='table'or type(game.round)~='number'then return end
  local state=native.STATE
  local stage=state==states.BLIND_SELECT and SELECT
    or(state==states.SELECTING_HAND or state==states.HAND_PLAYED or state==states.DRAW_TO_HAND)and ACTIVE or AFTER
  local current=type(game.current_round)=='table'and game.current_round or {}
  return {round=game.round,stage=stage,slot=stage==SELECT and game.blind_on_deck or nil,hands=current.hands_left}
end
function R.ledger_position(s)
  local stage=s.phase=='BLIND_ACTIVE'and ACTIVE or s.phase=='BLIND_SELECT'and SELECT or AFTER
  local round,slot=key_parts(s.plan and s.plan.key)
  return {round=s.round,stage=stage,slot=stage==SELECT and round==s.round and slot or nil}
end
-- 0: same place, more: that many steps to catch up, nil: cannot belong together.
function R.distance(host,copy)
  if type(copy)~='table'or type(copy.round)~='number'or type(copy.stage)~='number'then return end
  local behind=(host.round*3+host.stage)-(copy.round*3+copy.stage)
  if behind<0 or copy.round<host.round-1 or copy.round<host.round and copy.stage<AFTER then return end
  if behind==0 and host.slot then
    -- The saved slot can still be the previous one, so only a real lead counts.
    local own,theirs=SLOTS[host.slot],SLOTS[copy.slot]or 0
    if theirs==own+1 then return end
  end
  return behind
end
function R.valid_query(run,ids,me,host)
  if type(run)~='string' or #run<1 or #run>64 or type(ids)~='table' or #ids<2 or #ids>4 then return false end
  local seen,count={},0
  for k,id in pairs(ids) do
    if type(k)~='number' or k%1~=0 or k<1 or k>#ids or type(id)~='string' or #id<1 or #id>128 or seen[id] then return false end
    seen[id]=true;count=count+1
  end
  return count==#ids and seen[me] and seen[host]
end
local function counter(v)return type(v)=='number' and v>=0 and v<=1000000 and v%1==0 end
function R.valid_copy(c,run)
  return type(c)=='table' and c.run==run and type(c.id)=='string' and #c.id>0 and #c.id<=64
    and counter(c.round) and (c.stage==ACTIVE or c.stage==AFTER or c.stage==SELECT)
    and (c.slot==nil or SLOTS[c.slot]) and (c.hands==nil or counter(c.hands))
end
function R.pick(host,copies,run,hands)
  if type(copies)~='table' or #copies>2 then return end
  local best,score
  for i=1,#copies do
    local c=copies[i]
    if R.valid_copy(c,run) then
      local behind=R.distance(host,c)
      if behind then
        -- Outside a hand Balatro has already refilled the counter: newest first.
        local playing=host.stage==ACTIVE and c.stage==ACTIVE
        local value=behind*100+(playing and math.min(50,math.abs((tonumber(c.hands)or 0)-(hands or 0)))or 0)+i*.1
        if not score or value<score then best,score=c,value end
      end
    end
  end
  return best
end
-- A seat that resumed on an older Blind screen repeats the team's past choice.
function R.follow(view,key)
  local plan=view and view.plan
  local round,slot=key_parts(plan and plan.key)
  local own_round,own=key_parts(key)
  if not round or round~=own_round or not SLOTS[slot]or not SLOTS[own]then return end
  local action
  if own==slot and view.round==round+1 then action='select'
  elseif SLOTS[own]<SLOTS[slot]then action='skip'else return end
  return {key=key,action=action,on_deck=own,blind=plan.choices[own],tag=plan.tags and plan.tags[own],signature=plan.signature}
end
-- The last shop the whole team has already left, so a late seat may leave it too.
function R.passed_shop(s)
  if s.round<1 then return end
  return s.phase=='BLIND_SELECT'and s.round or s.phase=='BLIND_ACTIVE'and s.round-1 or nil
end
-- Hand ids count up per seat; a copy from before a scored hand must not reuse one.
function R.last_serial(action)return tonumber(tostring(action):match('%-(%d+)$'))or 0 end
return R
