-- Shared native Blind choices/tags. This never generates a Boss or a Tag itself.
local F={}
function F.native_key(game)
  if type(game)~='table' or type(game.round)~='number' then return end
  local slot=game.blind_on_deck
  if slot~='Small' and slot~='Big' and slot~='Boss' then return end
  local r=game.round_resets
  if type(r)~='table' or type(r.blind_choices)~='table' or type(r.blind_tags)~='table' then return end
  for _,which in ipairs({'Small','Big','Boss'}) do
    if type(r.blind_choices[which])~='string' then return end
  end
  return tostring(game.round)..':'..slot
end
local function signature(p)
  return table.concat({p.key,tostring(p.ante),p.choices.Small,p.choices.Big,p.choices.Boss,p.tags.Small or '',p.tags.Big or ''},'|')
end
function F.capture(s,key,ante,choices,tags)
  if s.reroll then return end
  local p={key=key,ante=ante,choices={Small=choices.Small,Big=choices.Big,Boss=choices.Boss},tags={Small=tags.Small,Big=tags.Big}}
  p.signature=signature(p)
  if s.plan and s.plan.signature==p.signature then return end
  s.plan=p;s.votes={};s.choice=nil;s.seq=s.seq+1;return true
end
-- Read the native Blind plan from a game table. Both the heartbeat publish and
-- the immediate publish use this, so ante/choices/tags are read in one place.
function F.capture_native(s,game)
  if not s or type(game)~='table' or type(game.round_resets)~='table' then return false end
  local key=F.native_key(game)
  if not key then return false end
  local r=game.round_resets
  return F.capture(s,key,r.ante,r.blind_choices,r.blind_tags)==true
end
function F.vote(s,id,m)
  local p=s.plan
  if not s.players[id] or s.phase~='BLIND_SELECT' or not p or s.reroll or m.key~=p.key or m.signature~=p.signature
    or (m.action~='select' and m.action~='skip') then return nil,'Blind selection changed; confirm the current choice' end
  local which=m.key:match(':([^:]+)$')
  if which~='Small' and which~='Big' and which~='Boss' then return nil,'invalid native Blind slot' end
  if which=='Boss' and m.action=='skip' then return nil,'Boss Blinds cannot be skipped' end
  -- The slot is the plan key's own slot, so equal keys already mean equal Blinds.
  s.votes=s.votes or {};s.votes[id]=m.action
  for who in pairs(s.players) do if s.votes[who]~=m.action then return true end end
  s.choice={key=p.key,action=m.action,on_deck=which,blind=p.choices[which],tag=p.tags[which],signature=p.signature}
  return true
end
function F.reserve(s,id,m)
  s.reroll_receipts=s.reroll_receipts or {}
  local previous=s.reroll_receipts[id..':'..tostring(m.id)]
  if previous then return previous end
  if s.reroll and s.reroll.owner==id and s.reroll.id==m.id then return true end
  if not s.players[id] or type(m.id)~='string' or #m.id>96 or not s.plan or m.key~=s.plan.key
    or s.phase~='BLIND_SELECT' or s.choice or s.reroll then return nil,'Wait for the current shared Blind decision' end
  s.reroll={owner=id,id=m.id,key=m.key};s.votes={};s.seq=s.seq+1;return true
end
function F.commit(s,id,m,valid_boss)
  local receipt=id..':'..tostring(m.id)
  if s.reroll_receipts and s.reroll_receipts[receipt] then return s.reroll_receipts[receipt] end
  local r=s.reroll
  if not r or r.owner~=id or r.id~=m.id or r.key~=m.key or not valid_boss then return nil,'Invalid shared Boss reroll' end
  s.plan.choices.Boss=m.boss;s.plan.signature=signature(s.plan)
  s.reroll_receipts[receipt]=m.boss;s.reroll=nil;s.votes={};s.choice=nil;s.seq=s.seq+1
  return m.boss
end
-- The host drops its decision as soon as it enters or skips the Blind. A seat
-- that is still busy keeps its copy until it has followed; only the same open
-- Blind without a decision (a Boss reroll) really takes it back.
function F.next_choice(own,incoming,view)
  if incoming or not own or not view then return incoming end
  if view.phase=='BLIND_SELECT' and (not view.plan or view.plan.key==own.key) then return end
  return own
end
return F
