-- Host-owned presentation gate. Scoring/reservations stay in authority.lua.
-- Seconds. bonus/name/hold/drain play out in Balatro's own score field (tally.lua).
local Q={quiet_seconds=.25,max_events=512,bonus_seconds=.9,name_seconds=.4,hold_seconds=.65,drain_seconds=.4,
  deal_step=.09,deal_seconds=.8,count_step=.2,count_hold=1.1}
-- One model for the host's timing and every seat's display: the rows of the
-- finished group, the shared hand if there was one, and the sum of both.
function Q.tally(s,round,volley)
  local show=s.show
  if not show or show.round~=round or show.volley~=volley then return end
  local rows,total,bonus={},0,0
  for seat=1,4 do
    local r=show.results[seat]or show.results['s'..seat]
    if r then rows[#rows+1]={kind='seat',seat=seat,score=r.score,category=r.category};total=total+r.score;bonus=bonus+(r.bonus or 0)end
  end
  local hand=s.coop and s.coop.last_hand
  if not hand or hand.round~=round or hand.volley~=volley or not(hand.score>0)then hand=nil end
  local chain=s.sy and s.sy.last_chain_volley==volley and s.sy.last_chain or nil
  if #rows==0 or #rows==1 and bonus==0 and not hand and not chain then return end
  if bonus>0 then rows[#rows+1]={kind='bonus',score=bonus}end
  if hand then rows[#rows+1]={kind='hand',score=hand.score,category=hand.category}end
  total=total+bonus+(hand and hand.score or 0)
  local dealt=hand and hand.frame and hand.frame.play and #hand.frame.play>0
  local jokers=dealt and #(hand.jokers or {}) or 0
  local joker_seconds=jokers>0 and .9+.23*math.min(jokers,8) or 0
  local count=dealt and Q.deal_seconds+#(hand.steps or {})*Q.count_step+joker_seconds+Q.count_hold or 0
  return {rows=rows,total=total,bonus=bonus,chain=chain,hand=hand,count_seconds=count,joker_seconds=joker_seconds,
    seconds=count+((bonus>0 or chain)and Q.bonus_seconds or 0)+Q.name_seconds+Q.hold_seconds+Q.drain_seconds+.05}
end
local function pause(s)local model=Q.tally(s,s.round,s.volley);return model and model.seconds or Q.quiet_seconds end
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
-- A restarted game has neither the running animation nor its hand any more.
function Q.drop(s,id)
  local q=s.presentation;if not q then return end
  q.absent=q.absent or {};q.absent[id]=true
  if Q.current(s)==id and not q.done then Q.cancel(s,id)end
end
function Q.ack(s,id,m)
  local q=s.presentation
  if not q or not s.players[id] or m.round~=s.round or m.volley~=s.volley
    or m.index~=q.index or m.phase~=q.phase or q.phase=='player' and not q.done then return end
  q.acks[id]=true;return true
end
function Q.advance(s,members)
  local q=s.presentation;if not q then return end
  for id in pairs(s.players)do if not members[id] or not members[id].connected or not(q.acks[id]or q.absent and q.absent[id])then return end end
  if q.phase=='player'and q.index==#q.order and s.coop and s.coop.handshake then return end
  if q.phase=='summary'then s.presentation=nil;project(s);return true end
  q.index=q.index+1;q.acks={};q.done=false;q.canceled=nil;q.events=0
  if q.index>#q.order then q.phase='summary';project(s);return true end
  local id=q.order[q.index]
  if q.absent and q.absent[id]then q.done=true;q.canceled=true;project(s);return true end
  project(s);return true,id,q.grants[id]
end
-- Only a small primitive tree is allowed across the wire. Never deserialize Lua
-- objects/functions or invoke a remote Joker's calculate/set_ability callback.
local function scalar(n)return type(n)=='number' and n==n and math.abs(n)<1e300 end
local effect_sounds={};for _,name in ipairs({'button','cancel','card1','chips1','chips2','coin3','foil1','foil2','generic1','holo1','multhit1','multhit2',
  'negative','other1','polychrome1','slice1','tar1','tarot1','tarot2','timpani','xchips','gong','whoosh1'})do effect_sounds[name]=true end
function Q.clean_event(e)
  if type(e)~='table' or not scalar(e.at) or e.at<0 or e.at>3600 then return end
  if e.kind~='status' and e.kind~='juice' and e.kind~='hand' and e.kind~='motion' then return end
  local out={kind=e.kind,at=e.at}
  if e.kind~='hand'then
    -- A bonus from a held card is public, but not which hidden card gave it.
    if e.area~='play' and e.area~='jokers' and e.area~='coop' and (e.area~='hand' or e.kind~='status')then return end
    if type(e.index)~='number' or e.index%1~=0 or e.index<1 or e.index>(e.area=='play' and 5 or (e.area=='coop'or e.area=='hand')and 1 or 64)then return end
    out.area=e.area;out.index=e.index
    if e.area~='hand'and type(e.id)=='number' and e.id%1==0 and e.id>0 and e.id<2147483648 then out.id=e.id end
  end
  if e.kind=='status'then
    if type(e.eval)~='string' or #e.eval>32 then return end
    out.eval=e.eval;out.amt=scalar(e.amt) and e.amt or nil
    out.percent=scalar(e.percent) and e.percent or nil
    out.dir=e.dir=='down' and 'down' or nil
    out.pace=scalar(e.pace) and e.pace>=.25 and e.pace<=64 and e.pace or nil
    out.extra={}
    for k,v in pairs(type(e.extra)=='table' and e.extra or {})do
      if ({message=true,edition=true,mult_mod=true,chip_mod=true,Xmult_mod=true,Xchip_mod=true,swap=true,no_juice=true,delay=true,level_up=true})[k]
        and (type(v)=='boolean' or scalar(v) or type(v)=='string' and #v<=160)then out.extra[k]=v end
    end
    if type(e.extra)=='table' and type(e.extra.colour)=='table'then
      local c=e.extra.colour
      if scalar(c[1])and scalar(c[2])and scalar(c[3])then out.extra.colour={c[1],c[2],c[3],scalar(c[4])and c[4]or 1}end
    end
    if type(e.extra)=='table'then
      for _,k in ipairs({'sound','sound_override'})do if effect_sounds[e.extra[k]or false]then out.extra[k]=e.extra[k]end end
      local volume,pitch=e.extra.volume,e.extra.pitch
      if scalar(volume)and volume>=0 and volume<=3 then out.extra.volume=volume end
      if scalar(pitch)and pitch>0 and pitch<=3 then out.extra.pitch=pitch end
    end
  elseif e.kind=='motion'then
    if not ({flip=true,shatter=true,start_dissolve=true,raise=true,lower=true,land=true})[e.action]then return end
    out.action=e.action
  elseif e.kind=='hand'then
    out.values={}
    for _,k in ipairs({'chips','mult','handname','level','chip_total'})do
      local v=e.values and e.values[k]
      if scalar(v) or type(v)=='string' and #v<=96 then out.values[k]=v end
    end
    -- How the owner's score field moved: only Balatro's own two field sounds.
    local c=type(e.config)=='table'and e.config or {}
    out.config={sound=(c.sound=='button'or c.sound=='chips2')and c.sound or nil,nopulse=c.nopulse==true or nil,
      modded=c.modded==true or nil,still=c.still==true or nil,status=c.status==true or type(c.status)=='string'and #c.status<=32 and c.status or nil}
    for _,k in ipairs({'volume','pitch'})do if scalar(c[k])and c[k]>0 and c[k]<=2 then out.config[k]=c[k]end end
    if scalar(c.drain)and c.drain>=.25 and c.drain<=64 then out.config.drain=c.drain end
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
    -- Cards the owner still has keep the owner's order around the lost ones.
    local rest,taken={},0
    for i,d in ipairs(new[area])do rest[d.id or ('index'..i)]=true end
    for i,d in ipairs(list)do if rest[d.id or ('index'..i)]then
      taken=taken+1;list[i]=new[area][taken]or d
    end end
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
