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
  if not show or not view.hand_barrier or not view.hand_barrier.active or mode=='off' then
    cache.key=nil;return nil,view and view.total or 0
  end
  local key=tostring(view.run)..':'..show.round..':'..show.volley
  if cache.key~=key then cache.key=key;cache.at=now;cache.skipped=false end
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
    final=view.total,result=V.result(show,show.participants[step])},shown
end
return V
