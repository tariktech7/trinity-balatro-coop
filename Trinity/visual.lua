-- Read-only presentation. No ledger mutations, native actions or scoring formulas.
local V={}
local function finite(n)return type(n)=='number' and n==n and n>=0 and n<math.huge end
function V.seats(players)
  local ids={};for id in pairs(players or {})do ids[#ids+1]=id end;table.sort(ids);return ids
end
function V.result(show,seat)return show and show.results and show.results['s'..tostring(seat)] end
function V.clean_show(show)
  local function integer(n)return finite(n) and n%1==0 and n<=1000000 end
  if type(show)~='table' or not integer(show.round) or not integer(show.volley) or not finite(show.before)
    or type(show.participants)~='table' or #show.participants<1 or #show.participants>4 or type(show.results)~='table' then return end
  local out={round=show.round,volley=show.volley,before=show.before,participants={},results={}};local seen={}
  for i,seat in ipairs(show.participants)do
    if not integer(seat) or seat<1 or seat>4 or seen[seat] then return end
    seen[seat]=true;out.participants[i]=seat
    local r=V.result(show,seat)
    if r~=nil then
      if type(r)~='table' or not finite(r.score) or not finite(r.bonus or 0) or type(r.category)~='string' or #r.category>64 then return end
      out.results['s'..seat]={score=r.score,bonus=r.bonus,category=r.category,
        chips=finite(r.chips) and r.chips or nil,mult=finite(r.mult) and r.mult or nil}
    end
  end
  return out
end
function V.update(cache,view,now,mode,skip)
  local show=view and V.clean_show(view.show)
  if not show or show.round~=view.round or show.volley~=view.volley or not view.hand_barrier or not view.hand_barrier.active or mode=='off' then
    cache.key=nil;return nil,view and view.total or 0
  end
  local key=tostring(view.run)..':'..show.round..':'..show.volley
  if cache.key~=key then cache.key=key;cache.at=now;cache.skipped=false;cache.reconcile_logged=nil end
  if skip then cache.skipped=true end
  if cache.skipped then return nil,view.total end
  local single=mode=='short' and .25 or 1.1
  local all=mode=='short' and .4 or 1.5
  local elapsed=math.max(0,now-cache.at)
  local step=math.min(#show.participants+1,math.floor(elapsed/single)+1)
  local start=step<=#show.participants and (step-1)*single or #show.participants*single
  local ratio=math.min(1,math.max(0,(elapsed-start)/(step<=#show.participants and single or all)))
  local a,b=show.before,show.before
  for i,seat in ipairs(show.participants)do
    local r=V.result(show,seat)
    if r and finite(r.score) and finite(b+r.score) then
      a=b;b=b+r.score
    else a=b end
    if i==step then break end
  end
  if step>#show.participants then
    a=b;b=view.total -- exact authoritative endpoint, including co-op bonuses
  end
  local shown=ratio>=1 and b or a+(b-a)*ratio
  if not finite(shown) then shown=view.total end
  return {key=key,step=step,seat=show.participants[step],all=step>#show.participants,
    participants=show.participants,round=show.round,volley=show.volley,score=shown,
    final=view.total,reconcile=step>#show.participants and a~=b,result=V.result(show,show.participants[step])},shown
end
function V.indicators(view,members,context,key)
  if not view or not ({blind=true,shop=true,hand=true,transfer=true})[context] then return end
  local ids=V.seats(view.players);if #ids<2 or #ids>4 then return end
  local out={kind=context,dots={},count=0,required=0,unanimous=false,conflict=false}
  local first
  for seat,id in ipairs(ids)do
    local p=view.players[id];local action,required
    if context=='blind' and view.phase=='BLIND_SELECT' and type(key)=='string' and key==view.ballot_key and view.plan and view.ballot_signature==view.plan.signature then
      required=true
      for i,vote in ipairs(type(view.ballots)=='table' and view.ballots or {})do
        if i>4 then break end
        if type(vote)=='table' and vote.seat==seat and (vote.action=='select' or vote.action=='skip') and not (key:match(':Boss$') and vote.action=='skip') then action=vote.action end
      end
    elseif context=='shop' and (view.phase=='SHOPS' or view.phase=='BLIND_SELECT' or view.phase=='BLIND_COMPLETE') then
      required=true;action=p.ready and 'ready' or nil
    elseif context=='hand' and view.phase=='BLIND_ACTIVE' then
      local finished=view.hand_barrier and view.hand_barrier.active and view.show and view.show.round==view.round and view.show.volley==view.volley and V.result(view.show,seat)
      required=p.entered and (p.hands or 0)>0 or p.pending~=nil or finished~=nil and finished~=false
      action=p.pending and 'resolving' or finished and 'scored' or p.hand_ready and 'ready' or nil
    end
    if required then
      out.required=out.required+1
      if not members[id] or not members[id].connected then action=nil end
      if action then
        out.count=out.count+1
        if context=='blind' and first and first~=action then out.conflict=true end;first=first or action
      end
    end
    out.dots[#out.dots+1]={seat=seat,action=action,required=required==true}
  end
  out.unanimous=out.required>0 and out.count==out.required and not out.conflict
  out.action=context=='hand' and view.hand_barrier and view.hand_barrier.active and 'resolving' or first
  local transfer=view.transfer_feedback
  if type(transfer)=='table' and transfer.round==view.round and transfer.phase==view.phase and
    type(transfer.from)=='number' and type(transfer.to)=='number' and ids[transfer.from] and ids[transfer.to] and transfer.from~=transfer.to and
    ({offered=true,accepted=true,declined=true,canceled=true})[transfer.state] then
    out.transfer={from=transfer.from,to=transfer.to,state=transfer.state,seq=transfer.seq,round=transfer.round}
  end
  if out.required==0 and not out.transfer then return end
  return out
end
return V
