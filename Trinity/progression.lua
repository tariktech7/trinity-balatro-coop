-- Co-op progression only; never changes native profile tables or achievements.
local P={}
function P.new() return {schema=1,decks={},discoveries={},runs={}} end
function P.valid(p)
  if type(p)~='table' or p.schema~=1 or type(p.decks)~='table' or type(p.runs)~='table' or type(p.discoveries)~='table' then return false end
  for key,wins in pairs(p.decks) do
    if type(key)~='string' or type(wins)~='table' then return false end
    for stake,n in pairs(wins) do if type(stake)~='number' or stake%1~=0 or stake<1 or stake>8 or type(n)~='number' or n<1 or n%1~=0 or n==math.huge then return false end end
  end
  for id,v in pairs(p.runs) do if type(id)~='string' or v~=true then return false end end
  for id,v in pairs(p.discoveries) do if type(id)~='string' or v~=true then return false end end
  return true
end
function P.rated(o)
  return type(o)=='table' and (o.mode=='classic' or o.mode=='trinity' or o.mode=='hardcore' or o.mode=='endless')
    and (o.seed==nil or o.seed=='')
end
function P.highest(p,deck,native)
  local n=0
  for i=1,8 do if (p.decks[deck] and (p.decks[deck][i] or 0)>0) or (native and native.wins and (native.wins[i] or 0)>0) then n=i end end
  return n
end
function P.limit(p,deck,profile)
  if profile.all_unlocked then return 8 end
  return math.min(8,1+P.highest(p,deck,(profile.deck_usage or {})[deck]))
end
function P.deck_available(p,center,profile,centers)
  if center.mod then return false end
  if center.unlocked or profile.all_unlocked then return true end
  local u=center.unlock_condition or {}
  if u.type=='win_deck' then return P.highest(p,u.deck,(profile.deck_usage or {})[u.deck])>0 end
  if u.type=='win_stake' then
    for key in pairs(p.decks) do if P.highest(p,key)>=u.stake then return true end end
  elseif u.type=='discover_amount' then
    local n=0
    for key,c in pairs(centers or {}) do
      if not c.mod and not c.omit and (c.set=='Joker' or c.consumeable or c.set=='Edition' or c.set=='Back' or c.set=='Voucher' or c.set=='Booster')
        and (c.discovered or p.discoveries[key]) then n=n+1 end
    end
    return n>=u.amount
  end
  return false
end
function P.record(p,o,run)
  if not P.rated(o) or type(run)~='string' or #run<1 or p.runs[run] then return false end
  if type(o.deck)~='string' or type(o.stake)~='number' or o.stake%1~=0 or o.stake<1 or o.stake>8 then return false end
  local wins=p.decks[o.deck] or {};p.decks[o.deck]=wins
  wins[o.stake]=(wins[o.stake] or 0)+1
  -- Native set_deck_win also fills the lower stakes on a higher-stake victory.
  for i=1,o.stake-1 do wins[i]=wins[i] or 1 end
  p.runs[run]=true;return true
end
return P
