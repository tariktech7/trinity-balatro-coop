-- Host-owned presentation gate. Scoring/reservations stay in authority.lua.
-- The two-second pause exists to read a team bonus. Without one there is nothing
-- to show, so the next hand may start almost at once.
local Q={summary_seconds=2,quiet_seconds=.25,max_events=512}
local function pause(s)
  for _,r in pairs(s.show and s.show.results or {})do if (r.bonus or 0)>0 then return Q.summary_seconds end end
  if s.sy and s.sy.last_chain and s.sy.last_chain_volley==s.volley then return Q.summary_seconds end
  local hand=s.coop and s.coop.last_hand
  if hand and hand.round==s.round and hand.volley==s.volley then return Q.summary_seconds end
  return Q.quiet_seconds
end
local function ids(s)local out={};for id in pairs(s.players)do out[#out+1]=id end;table.sort(out);return out end
local function project(s)
  local q=s.presentation
  if not q then s.presentation_state=nil;return end
  local seat;for i,id in ipairs(ids(s))do if id==q.order[q.index]then seat=i end end
  s.presentation_state={round=s.round,volley=s.volley,index=q.index,seat=seat,
    phase=q.phase,done=q.done==true,canceled=q.canceled==true,events=q.events or 0,summary_seconds=pause(s)}
  s.seq=s.seq+1
end
function Q.start(s,grants)
  local order={};for id in pairs(grants)do order[#order+1]=id end;table.sort(order)
  assert(#order>0 and not s.presentation)
  s.presentation={order=order,grants=grants,index=1,phase='player',acks={}}
  project(s);return order[1],grants[order[1]]
end
function Q.current(s)local q=s.presentation;return q and q.phase=='player' and q.order[q.index]end
function Q.finish(s,id,events)
  local q=s.presentation
  if not q or Q.current(s)~=id or q.done then return end
  q.done=true;q.events=math.min(Q.max_events,math.max(0,events or 0));project(s)
end
function Q.cancel(s,id)
  local q=s.presentation;if not q or Q.current(s)~=id then return end
  q.canceled=true;q.done=true;q.events=0;project(s);return true
end
function Q.ack(s,id,m)
  local q=s.presentation
  if not q or not s.players[id] or m.round~=s.round or m.volley~=s.volley
    or m.index~=q.index or m.phase~=q.phase or q.phase=='player' and not q.done then return end
  q.acks[id]=true;return true
end
function Q.advance(s,members)
  local q=s.presentation;if not q then return end
  for id in pairs(s.players)do if not members[id] or not members[id].connected or not q.acks[id]then return end end
  if q.phase=='player'and q.index==#q.order and s.coop and s.coop.handshake then return end
  if q.phase=='summary'then s.presentation=nil;project(s);return true end
  q.index=q.index+1;q.acks={};q.done=false;q.canceled=nil;q.events=0
  if q.index>#q.order then q.phase='summary';project(s);return true end
  project(s);local id=q.order[q.index];return true,id,q.grants[id]
end
-- Only a small primitive tree is allowed across the wire. Never deserialize Lua
-- objects/functions or invoke a remote Joker's calculate/set_ability callback.
local function scalar(n)return type(n)=='number' and n==n and math.abs(n)<1e300 end
function Q.clean_event(e)
  if type(e)~='table' or not scalar(e.at) or e.at<0 or e.at>3600 then return end
  if e.kind~='status' and e.kind~='juice' and e.kind~='hand' and e.kind~='motion' then return end
  local out={kind=e.kind,at=e.at}
  if e.kind~='hand'then
    if e.area~='play' and e.area~='jokers' and e.area~='coop'then return end
    if type(e.index)~='number' or e.index%1~=0 or e.index<1 or e.index>(e.area=='play' and 5 or e.area=='coop'and 1 or 64)then return end
    out.area=e.area;out.index=e.index
    if type(e.id)=='number' and e.id%1==0 and e.id>0 and e.id<2147483648 then out.id=e.id end
  end
  if e.kind=='status'then
    if type(e.eval)~='string' or #e.eval>32 then return end
    out.eval=e.eval;out.amt=scalar(e.amt) and e.amt or nil
    out.percent=scalar(e.percent) and e.percent or nil
    out.dir=e.dir=='down' and 'down' or nil
    out.extra={}
    for k,v in pairs(type(e.extra)=='table' and e.extra or {})do
      if ({message=true,edition=true,mult_mod=true,chip_mod=true,Xmult_mod=true,delay=true,instant=true,level_up=true})[k]
        and (type(v)=='boolean' or scalar(v) or type(v)=='string' and #v<=160)then out.extra[k]=v end
    end
    if type(e.extra)=='table' and type(e.extra.colour)=='table'then
      local c=e.extra.colour
      if scalar(c[1])and scalar(c[2])and scalar(c[3])then out.extra.colour={c[1],c[2],c[3],scalar(c[4])and c[4]or 1}end
    end
  elseif e.kind=='motion'then
    if not ({flip=true,shatter=true,start_dissolve=true})[e.action]then return end
    out.action=e.action
  elseif e.kind=='hand'then
    out.values={}
    for _,k in ipairs({'chips','mult','handname','level','chip_total'})do
      local v=e.values and e.values[k]
      if scalar(v) or type(v)=='string' and #v<=96 then out.values[k]=v end
    end
  else out.a=scalar(e.a)and e.a or .2;out.b=scalar(e.b)and e.b or .1 end
  return out
end
function Q.merge_frame(old,new)
  if not old then return new end
  -- Keep the original public cards through destruction/discard for the final
  -- overview; replace descriptors only when the owner actually reveals/changes it.
  for _,area in ipairs({'play','jokers'})do
    local list,seen={},{}
    for i,d in ipairs(old[area])do list[i]=d;seen[d.id or ('index'..i)]=i end
    for i,d in ipairs(new[area])do
      local id=d.id or ('index'..i);local index=seen[id]
      if index then list[index]=d
      elseif #list<(area=='play'and 5 or 64)then list[#list+1]=d;seen[id]=#list end
    end
    new[area]=list
  end
  local played={}
  for _,card in ipairs(new.play) do played[card.id]=true end
  local hand={}
  for _,card in ipairs(new.hand or {}) do if not played[card.id] then hand[#hand+1]=card end end
  new.hand=hand
  return new
end
return Q
