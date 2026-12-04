-- Lobby host handover. No Steam calls and no evaluated Lua; adoption applies a
-- validated lobby snapshot to the session table. A run keeps its authoritative
-- ledger on the host, so handing over is limited to a lobby without an active run.
local H={}
function H.members(members)
  local ids={}
  for id,m in pairs(members or {}) do
    if type(id)=='string' and type(m)=='table' and m.connected~=false then ids[#ids+1]=id end
  end
  table.sort(ids)
  return ids
end
-- Deterministic successor: lowest Steam ID among the connected members left.
function H.successor(members,leaving)
  for _,id in ipairs(H.members(members)) do if id~=leaving then return id end end
end
function H.state_ok(d,lobby)
  if type(d)~='table' then return false,'missing host state' end
  if type(lobby)~='string' or d.lobby~=lobby then return false,'foreign lobby' end
  if type(d.members)~='table' then return false,'missing lobby members' end
  if d.run_id~=nil or d.in_run then return false,'run already started' end
  if d.settings~=nil and type(d.settings)~='table' then return false,'invalid lobby settings' end
  local count=0
  for id,m in pairs(d.members) do
    if type(id)~='string' or type(m)~='table' then return false,'invalid lobby member' end
    count=count+1
  end
  if count<2 or count>4 then return false,'invalid lobby size' end
  return true
end
-- Adopt a lobby snapshot. The previous host leaves the seat list.
function H.adopt(t,d,from)
  local ok,err=H.state_ok(d,t.lobby)
  if not ok then return nil,err end
  if not d.members[t.me] then return nil,'lobby does not contain this seat' end
  local members={}
  for id,m in pairs(d.members) do
    members[id]={name=tostring(m.name or id),ready=m.ready==true,connected=m.connected==true,seen=0}
  end
  members[from]=nil
  members[t.me].connected=true;members[t.me].ready=true;members[t.me].seen=0
  t.members=members
  t.settings=d.settings or t.settings
  t.run_id=nil;t.in_run=false;t.authority=nil;t.view=nil;t.pending_run=nil
  t.host=t.me;t.joining=false;t.recovering=false;t.short_code=nil;t.host_lost=nil
  -- A host bootstraps the same join permissions as in T.create: the fresh short
  -- code must admit non-friends exactly like the original lobby did.
  t.code_join_enabled=true;t.join_by_code=false;t.pending_connections={};t.code_creating=nil
  return true
end
return H
