-- Host-side post-score cooperation. Never evaluates cards or native Joker scoring.
local S={}
S.chains={
 {key='twin_pair',name='Twin Pair',a='Pair',b='Pair',pct=.10},
 {key='build_up',name='Build Up',a='Pair',b='Three of a Kind',money=1},
 {key='big_brother',name='Big Brother',a='Pair',b='Four of a Kind',pct=.15},
 {key='double_up',name='Double Up',a='Two Pair',b='Two Pair',discard=1},
 {key='house_edge',name='House Edge',a='Two Pair',b='Full House',fixed=40},
 {key='threefold',name='Threefold',a='Three of a Kind',b='Three of a Kind',pct=.12},
 {key='heavy_hit',name='Heavy Hit',a='Three of a Kind',b='Four of a Kind',pct=.20},
 {key='sequence',name='Sequence',a='Straight',b='Straight',discard=1},
 {key='cross_pattern',name='Cross Pattern',a='Straight',b='Full House',money=1},
 {key='cross_suit',name='Cross Suit',a='Straight',b='Flush',pct=.15},
 {key='double_flush',name='Double Flush',a='Flush',b='Flush',pct=.15},
 {key='full_tide',name='Full Tide',a='Flush',b='Full House',reroll=1,ante=true},
 {key='house_party',name='House Party',a='Full House',b='Full House',discard=1},
 {key='fourfold',name='Fourfold',a='Four of a Kind',b='Four of a Kind',pct=.25},
 {key='royal_link',name='Royal Link',a='Straight Flush',b='Flush',pct=.25},
 {key='trinity',name='Trinity',pct=.20}
}
function S.open(s,ante)
  if s.ante~=ante or not s.sy_ante then s.sy_ante={used={},fours={}} end
  s.ante=ante;s.sy={history={},used={},pending={},count=0,categories={},cleared=false}
  s.effect_serial=s.effect_serial or 0
  for _,p in pairs(s.players) do p.mail=p.mail or {} end
end
function S.mail(s,id,kind,amount,source,when)
  s.effect_serial=s.effect_serial+1
  local m={id=s.run..':'..s.effect_serial,kind=kind,amount=amount,source=source,when=when or 'now',round=s.round}
  s.players[id].mail[#s.players[id].mail+1]=m
  return m
end
local function once(s,key,ante)
  local used=ante and s.sy_ante.used or s.sy.used
  if used[key] then return false end;used[key]=true;return true
end
function S.queue(s,e)
  e.expires=(s.commits or 0)+3
  if (s.hand_groups or 0)>0 then e.expires_group=s.hand_groups+3 end
  s.sy.pending[#s.sy.pending+1]=e
end
local function expired(s,b)
  if b.expires_group then return (s.hand_groups or 0)>b.expires_group end
  return b.expires<(s.commits or 0)
end
function S.consume_native(s,id)
  local mods={chips=0,mult=0}
  local reserved={}
  for i=#s.sy.pending,1,-1 do local b=s.sy.pending[i]
    if expired(s,b) then table.remove(s.sy.pending,i)
    elseif (b.chips or b.mult) and (not b.target or b.target==id) and b.exclude~=id then
      mods.chips=mods.chips+(b.chips or 0);mods.mult=mods.mult+(b.mult or 0);reserved[#reserved+1]=b;table.remove(s.sy.pending,i)
    end
  end
  return mods,reserved
end
local function inventory(s,id,key,fn)
  for _,j in ipairs(s.players[id].jokers or {}) do
    if j.key=='j_trinity_'..key then fn(j.uid) end
  end
end
local function bonus(s,id,raw)
  local pct,fixed=0,0
  for i=#s.sy.pending,1,-1 do local b=s.sy.pending[i]
    if expired(s,b) then table.remove(s.sy.pending,i)
    elseif (b.pct or b.fixed) and b.exclude~=id and (not b.target or b.target==id) then
      pct=pct+(b.pct or 0);fixed=fixed+(b.fixed or 0);table.remove(s.sy.pending,i)
    end
  end
  local remaining=math.max(0,s.target-s.total)
  return math.floor(math.min(raw*math.min(.35,pct)+fixed,remaining*.20)),math.min(.35,pct)
end
local function detect(s,id,category)
  local h=s.sy.history;h[#h+1]={player=id,category=category,used=false}
  if #h>3 then table.remove(h,1) end
  if s.boss=='bl_trinity_silence' and not s.disabled then return end
  local a,b,c=h[1],h[2],h[3]
  local n=0;for _ in pairs(s.players) do n=n+1 end
  if c and not a.used and not b.used and not c.used and a.category~=b.category and a.category~=c.category and b.category~=c.category
    and ((n==2 and (a.player~=b.player or b.player~=c.player)) or (a.player~=b.player and a.player~=c.player and b.player~=c.player))
    and not s.sy.used.chain_trinity then
    a.used=true;b.used=true;c.used=true
    return S.chains[16],{a.player,b.player,c.player},n==2 and .12 or .20
  end
  a,b=h[#h-1],h[#h]
  if not a or a.used or b.used or a.player==b.player then return end
  for i=1,15 do local ch=S.chains[i]
    local used=ch.ante and s.sy_ante.used or s.sy.used
    if not used['chain_'..ch.key] and ((ch.a==a.category and ch.b==b.category) or (ch.b==a.category and ch.a==b.category)) then
      a.used=true;b.used=true;return ch,{a.player,b.player}
    end
  end
end
function S.after_score(s,id,m)
  local p=s.players[id];local raw=m.score
  local extra,pct=bonus(s,id,raw)
  local all_before=true;for who,v in pairs(s.players) do if who==id and v.played<2 or who~=id and v.played<1 then all_before=false end end
  if all_before and once(s,'collaboration') then extra=extra+math.floor(math.min(raw*math.min(.10,math.max(0,.35-pct)),math.max(0,s.target-s.total)*.10)) end
  local old=s.sy.history[#s.sy.history]
  local owned=false
  for _,player in pairs(s.players)do for _,j in ipairs(player.jokers or {})do if j.key:match('^j_trinity_')then owned=true;break end end end
  if s.options.mode=='trinity'or owned then
    for who,pl in pairs(s.players) do if who~=id then
      pl.signals=pl.signals or {}
      if m.category=='Pair' then pl.signals.pair=true end
      if m.category=='Full House' then pl.signals.full_house=true end
    end end
    if old and old.player~=id then inventory(s,old.player,'conductor',function(uid)
      local key='conductor_'..uid;local times=s.sy.used[key] or 0
      if times<3 then s.sy.used[key]=times+1;S.queue(s,{chips=20,exclude=id,source=uid}) end
    end) end
    if p.played==1 then
      inventory(s,id,'relay_station',function(uid) S.queue(s,{mult=15,exclude=id,source=uid}) end)
      if raw<s.target*.10 then p.signals=p.signals or {};p.signals.low_roller=true end
    end
    if old and old.player~=id and old.category==m.category then inventory(s,id,'echo_pair',function(uid)
      if once(s,'echo_'..uid) then S.queue(s,{chips=30,target=id,source=uid}) end
    end) end
    if m.category=='High Card' then inventory(s,id,'high_card_courier',function(uid)
      if once(s,'courier_'..uid) then S.queue(s,{chips=25,exclude=id,source=uid}) end
    end) end
    if m.category=='Flush' then inventory(s,id,'flush_signal',function(uid)
      if once(s,'flush_'..uid) then S.queue(s,{pct=.10,exclude=id,source=uid}) end
    end) end
    if m.category=='Straight' then inventory(s,id,'mechanic',function(uid)
      if once(s,'mechanic_'..uid,true) then S.queue(s,{discard=1,exclude=id,source=uid}) end
    end) end
    if old and old.player~=id and old.raw<raw then inventory(s,id,'sidekick',function(uid)
      if once(s,'sidekick_'..uid) then S.queue(s,{chips=30,target=old.player,source=uid}) end
    end) end
    if m.category=='Four of a Kind' then
      s.sy_ante.fours[id]=true
      for owner in pairs(s.players) do inventory(s,owner,'four_leaf_pact',function(uid)
        local n=0;for _ in pairs(s.sy_ante.fours) do n=n+1 end
        if n>=2 and once(s,'four_leaf_'..uid,true) then
          for who in pairs(s.sy_ante.fours) do S.mail(s,who,'money',3,uid,'clear') end
        end
      end) end
    end
    local firsts=0;for _,v in pairs(s.players) do if v.played>0 then firsts=firsts+1 end end
    if firsts>=2 then for owner in pairs(s.players) do inventory(s,owner,'red_thread',function(uid)
      if once(s,'thread_'..uid) then S.queue(s,{pct=.10,source=uid}) end
    end) end end
    local all=true;for _,pl in pairs(s.players) do if pl.played<1 then all=false end end
    if all then for owner in pairs(s.players) do inventory(s,owner,'syndicate',function(uid)
      if once(s,'syndicate_'..uid,true) then for who in pairs(s.players) do
        if who~=owner then S.queue(s,{pct=.10,target=who,source=uid}) end
      end end
    end) end end
    local ch,participants,override=detect(s,id,m.category)
    if ch then
      once(s,'chain_'..ch.key,ch.ante);s.sy.count=s.sy.count+1;s.sy.last_chain=ch.name;s.sy.last_chain_volley=s.volley
      if ch.pct or ch.fixed then S.queue(s,{pct=override or ch.pct,fixed=ch.fixed,exclude=id,source=ch.key}) end
      if ch.discard then S.mail(s,id,'discard',1,ch.key) end
      local unique={};for _,who in ipairs(participants) do unique[who]=true end
      for who in pairs(unique) do
        if ch.money then S.mail(s,who,'money',ch.money,ch.key,'clear') end
        if ch.reroll then S.mail(s,who,'reroll',1,ch.key,'clear') end
        inventory(s,who,'chain_weaver',function(uid)
          if once(s,'weaver_'..uid,true) then S.mail(s,who,'money',2,uid,'clear') end
        end)
      end
      if s.sy.count==1 then for owner in pairs(s.players) do inventory(s,owner,'shared_spark',function(uid)
        S.queue(s,{pct=.10,exclude=id,source=uid})
      end) end end
    end
    local latest=s.sy.history[#s.sy.history];if latest then latest.raw=raw end
  else
    s.sy.history={{player=id,category=m.category,raw=raw,used=false}}
  end
  -- An earned queued discard is delivered only to a different next contributor.
  for i=#s.sy.pending,1,-1 do local b=s.sy.pending[i]
    if b.discard and b.exclude~=id then S.mail(s,id,'discard',b.discard,b.source);table.remove(s.sy.pending,i) end
  end
  s.sy.categories[m.category or 'High Card']=true
  if type(m.numeric)=='table' and type(m.numeric.key)=='string' and type(m.numeric.value)=='number' then
    local allow={echo_pair=true,low_roller=true,brotherhood=true,mutual_funds=true,double_shift=true,full_house_party=true,anchor=true,encore=true,syndicate=true}
    local caps={chips=100,mult=40,xmult=1.5}
    if allow[m.numeric.key] and caps[m.numeric.kind] and m.numeric.value>0 and m.numeric.value<=caps[m.numeric.kind] then
      inventory(s,id,m.numeric.key,function() s.last_numeric={owner=id,key=m.numeric.key,kind=m.numeric.kind,value=m.numeric.value} end)
    end
  end
  s.commits=(s.commits or 0)+1
  return extra
end
function S.clear(s)
  if s.sy.cleared then return end;s.sy.cleared=true
  local all=true;for _,p in pairs(s.players) do if p.played<1 then all=false end end
  if all then for id in pairs(s.players) do inventory(s,id,'accountant',function(uid) S.mail(s,id,'money',2,uid,'clear') end) end end
end
function S.metadata(p,m)
  if type(m)~='table' then return end
  if type(m.money)=='number' and m.money==m.money and math.abs(m.money)<1e15 then p.money=m.money end
  if type(m.discards)=='number' and m.discards%1==0 and m.discards>=0 and m.discards<100 then p.discards=m.discards end
  if type(m.free_slots)=='number' and m.free_slots%1==0 and m.free_slots>=0 and m.free_slots<100 then p.free_slots=m.free_slots end
  for _,field in ipairs({'items','pack_items'}) do if type(m[field])=='table' and #m[field]<=100 then
    p[field]={}
    for _,item in ipairs(m[field]) do
      if type(item)=='table' and type(item.uid)=='string' and #item.uid<80 and type(item.key)=='string' and item.key:match('^c_') and #item.key<80 and
        (item.set=='Tarot' or item.set=='Planet' or item.set=='Spectral') then
        local edition={};for _,key in ipairs({'foil','holo','polychrome','negative'}) do if item.edition and item.edition[key]==true then edition[key]=true end end
        p[field][#p[field]+1]={key=item.key,uid=item.uid,set=item.set,edition=edition}
      end
    end
  end end
  if type(m.jokers)=='table' and #m.jokers<=100 then
    p.jokers={};for _,j in ipairs(m.jokers) do
      if type(j)=='table' and type(j.key)=='string' and #j.key<80 and type(j.uid)=='string' and #j.uid<80 then p.jokers[#p.jokers+1]={key=j.key,uid=j.uid} end
    end
  end
  if type(m.ack_mail)=='table' and #m.ack_mail<=256 then
    local ack={};for _,id in ipairs(m.ack_mail) do if type(id)=='string' then ack[id]=true end end
    for i=#(p.mail or {}),1,-1 do if ack[p.mail[i].id] then table.remove(p.mail,i) end end
  end
end
function S.status(s,id,m)
  local p=s.players[id];if not p then return end
  if s.sy and s.phase=='BLIND_ACTIVE' and (p.discards or 0)>0 and m.discards==0 then
    for who in pairs(s.players) do if who~=id then inventory(s,who,'cleanup_crew',function(uid)
      if once(s,'cleanup_'..uid) then S.queue(s,{chips=30,target=who,source=uid}) end
    end) end end
  end
  S.metadata(p,m)
end
return S
