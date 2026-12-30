-- Host-side post-score cooperation. Never evaluates cards or native Joker scoring.
-- Chain mult is counted by Balatro inside the receiving player's next hand.
local S={chain_cap=2}
S.chains={
 {key='twin_pair',name='Twin Pair',a='Pair',b='Pair',xmult=1.2},
 {key='build_up',name='Build Up',a='Pair',b='Three of a Kind',money=1},
 {key='big_brother',name='Big Brother',a='Pair',b='Four of a Kind',xmult=1.4},
 {key='double_up',name='Double Up',a='Two Pair',b='Two Pair',discard=1},
 {key='house_edge',name='House Edge',a='Two Pair',b='Full House',mult=10},
 {key='threefold',name='Threefold',a='Three of a Kind',b='Three of a Kind',xmult=1.3},
 {key='heavy_hit',name='Heavy Hit',a='Three of a Kind',b='Four of a Kind',xmult=1.5},
 {key='sequence',name='Sequence',a='Straight',b='Straight',discard=1},
 {key='cross_pattern',name='Cross Pattern',a='Straight',b='Full House',money=1},
 {key='cross_suit',name='Cross Suit',a='Straight',b='Flush',xmult=1.4},
 {key='double_flush',name='Double Flush',a='Flush',b='Flush',xmult=1.5},
 {key='full_tide',name='Full Tide',a='Flush',b='Full House',reroll=1,ante=true},
 {key='house_party',name='House Party',a='Full House',b='Full House',discard=1},
 {key='fourfold',name='Fourfold',a='Four of a Kind',b='Four of a Kind',xmult=1.75},
 {key='royal_link',name='Royal Link',a='Straight Flush',b='Flush',xmult=1.75},
 {key='trinity',name='Trinity',xmult=1.5}
}
function S.open(s,ante)
  if s.ante~=ante or not s.sy_ante then s.sy_ante={used={},fours={}} end
  s.ante=ante;s.sy={history={},used={},pending={},count=0,categories={},cleared=false}
  s.effect_serial=s.effect_serial or 0
  for _,p in pairs(s.players) do p.mail=p.mail or {} end
end
function S.mail(s,id,kind,amount,source,when,joker)
  s.effect_serial=s.effect_serial+1
  local m={id=s.run..':'..s.effect_serial,kind=kind,amount=amount,source=source,when=when or 'now',round=s.round}
  if type(joker)=='string' and #joker<=64 and joker:match('^[%w_]+$') then m.joker=joker end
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
function S.consume_native(s,id,cap)
  local mods={chips=0,mult=0}
  local reserved,room={},cap or S.chain_cap
  for i=#s.sy.pending,1,-1 do local b=s.sy.pending[i]
    if expired(s,b) then table.remove(s.sy.pending,i)
    elseif b.chain then
      -- A hand that already has its X2 leaves further Chains for the next hand.
      if b.exclude~=id and s.players[id] and (not b.xmult or room>1.001) then
        local x=b.xmult and math.min(b.xmult,room)
        if x then room=room/x end
        mods.chain=mods.chain or {};mods.chain[#mods.chain+1]={name=b.chain,xmult=x and x>1 and x or nil,mult=b.mult}
        reserved[#reserved+1]=b;table.remove(s.sy.pending,i)
      end
    elseif (b.chips or b.mult) and (not b.target or b.target==id) and b.exclude~=id then
      mods.chips=mods.chips+(b.chips or 0);mods.mult=mods.mult+(b.mult or 0);reserved[#reserved+1]=b;table.remove(s.sy.pending,i)
    end
  end
  return mods,reserved
end
-- Team Jokers. Every effect reaches every player of the run in the same shared
-- hand, so each card does the same job with two, three or four players. The host
-- evaluates them once per released hand group; clients only add the result.
-- art = tile in the 6x4 regular_jokers atlas.
S.jokers={
 {key='maestro',rarity=1,cost=5,art=1,mult=5},
 {key='team_radio',rarity=1,cost=5,art=2,chips=35},
 {key='kickoff',rarity=1,cost=5,art=3,mult=15},
 {key='mixed_bag',rarity=1,cost=5,art=4,chips=60},
 {key='payday',rarity=1,cost=6,art=9,money=2},
 {key='care_package',rarity=1,cost=5,art=18,reroll=1},
 {key='snowball',rarity=2,cost=6,art=6,step=2},
 {key='jackpot',rarity=2,cost=6,art=11,per=10,step=3,cap=18},
 {key='tune_up',rarity=2,cost=6,art=14,discard=1},
 {key='flare',rarity=2,cost=6,art=15,mult=14},
 {key='team_clover',rarity=2,cost=6,art=16,odds=3,xmult=1.75},
 {key='clean_sweep',rarity=2,cost=6,art=19,money=4,groups=2},
 {key='anchor_chain',rarity=2,cost=7,art=22,xmult=1.5},
 {key='third_act',rarity=2,cost=7,art=23,every=3,xmult=2},
 {key='full_force',rarity=3,cost=8,art=7,xmult=1.5},
 {key='overtime',rarity=3,cost=8,art=12,xmult=2},
 {key='copycats',rarity=3,cost=8,art=17,xmult=1.75},
 {key='golden_thread',rarity=3,cost=8,art=20,xmult=1.2,step=.2},
 {key='reinforcements',rarity=3,cost=8,art=21,hand=1},
 {key='inner_circle',rarity=4,cost=20,art=24,xmult=2},
}
S.joker_defs={};for _,d in ipairs(S.jokers) do S.joker_defs['j_trinity_'..d.key]=d end
local function sorted(s) local ids={};for id in pairs(s.players) do ids[#ids+1]=id end;table.sort(ids);return ids end
local function each_team_joker(s,fn)
  for _,id in ipairs(sorted(s)) do for _,j in ipairs(s.players[id].jokers or {}) do
    local d=S.joker_defs[j.key];if d then fn(d,id..':'..j.uid,id,j.uid) end
  end end
end
local function boss(s) return type(s.boss)=='string' and s.boss~='bl_small' and s.boss~='bl_big' end
local flushes={Flush=true,['Straight Flush']=true,['Flush House']=true,['Flush Five']=true}
function S.jackpot_mult(d,s)
  local money,n=0,0;for _,p in pairs(s.players) do money=money+math.max(0,p.money or 0);n=n+1 end
  return math.min(d.cap,math.floor(money/math.max(1,n)/d.per)*d.step)
end
-- ids: seats that play in this group. Every seat receives the same bonus.
function S.team_mods(s,ids)
  s.team=s.team or {gain={},groups=0}
  s.team.groups=s.team.groups+1
  local out={chips=0,mult=0,xmult=1,sources={}}
  local counts,kinds,most,full,last,flush={},0,0,true,false,false
  for _,id in ipairs(ids) do
    local p=s.players[id];local plan=p.plan or {}
    if plan.category then
      if not counts[plan.category] then kinds=kinds+1 end
      counts[plan.category]=(counts[plan.category] or 0)+1;most=math.max(most,counts[plan.category])
      if flushes[plan.category] then flush=true end
    end
    if plan.cards~=5 then full=false end
    if (p.hands or 0)<1 then last=true end
  end
  each_team_joker(s,function(d,ref,id,uid)
    local k,chips,mult,xmult=d.key,0,0,1
    if k=='maestro' then mult=d.mult
    elseif k=='team_radio' then chips=d.chips
    elseif k=='kickoff' then if s.hand_groups==1 then mult=d.mult end
    elseif k=='mixed_bag' then if kinds>=2 then chips=d.chips end
    elseif k=='snowball' then mult=s.team.gain[ref] or 0
    elseif k=='jackpot' then mult=S.jackpot_mult(d,s)
    elseif k=='flare' then if flush then mult=d.mult end
    elseif k=='team_clover' then
      if S.random(s.run,'clover:'..s.round..':'..s.hand_groups..':'..ref)<1/d.odds then xmult=d.xmult end
    elseif k=='anchor_chain' then if boss(s) then xmult=d.xmult end
    elseif k=='third_act' then if s.team.groups%d.every==0 then xmult=d.xmult end
    elseif k=='full_force' then if #ids>0 and full then xmult=d.xmult end
    elseif k=='overtime' then if last then xmult=d.xmult end
    elseif k=='copycats' then if most>=2 then xmult=d.xmult end
    elseif k=='golden_thread' then xmult=d.xmult+(s.team.gain[ref] or 0)
    elseif k=='inner_circle' then xmult=d.xmult end
    if chips>0 or mult>0 or xmult>1 then
      out.chips=out.chips+chips;out.mult=out.mult+mult;out.xmult=out.xmult*xmult
      out.sources[#out.sources+1]={owner=id,uid=uid,key=d.key,
        chips=chips>0 and chips or nil,mult=mult>0 and mult or nil,xmult=xmult>1 and xmult or nil}
    end
  end)
  return out
end
local function finite_num(n,lo,hi)
  return type(n)=='number' and n==n and n>=lo and n<=(hi or 1e15)
end
function S.clean_mods(raw)
  local out={chips=0,mult=0,xmult=1,sources={}}
  if type(raw)~='table' then return out end
  if finite_num(raw.chips,0) then out.chips=raw.chips end
  if finite_num(raw.mult,0) then out.mult=raw.mult end
  if finite_num(raw.xmult,1) then out.xmult=raw.xmult end
  if type(raw.sources)=='table' then
    for i=1,math.min(#raw.sources,64) do
      local src=raw.sources[i]
      if type(src)=='table' and type(src.owner)=='string' and #src.owner<=80 and type(src.uid)=='string' and #src.uid<=80 then
        local valid=true
        local item={owner=src.owner,uid=src.uid}
        if src.key~=nil then
          if type(src.key)=='string' and #src.key<=64 and src.key:match('^[%w_]+$') then item.key=src.key else valid=false end
        end
        if src.chips~=nil then
          if finite_num(src.chips,0) and src.chips>0 then item.chips=src.chips else valid=false end
        end
        if src.mult~=nil then
          if finite_num(src.mult,0) and src.mult>0 then item.mult=src.mult else valid=false end
        end
        if src.xmult~=nil then
          if finite_num(src.xmult,1) and src.xmult>1 then item.xmult=src.xmult else valid=false end
        end
        if valid then out.sources[#out.sources+1]=item end
      end
    end
  end
  if type(raw.chain)=='table' then
    out.chain={}
    for i=1,math.min(#raw.chain,16) do
      local c=raw.chain[i]
      if type(c)=='table' and type(c.name)=='string' and #c.name<=64 then
        local item={name=c.name}
        if finite_num(c.mult,0) and c.mult>0 then item.mult=c.mult end
        if finite_num(c.xmult,1) and c.xmult>1 then item.xmult=c.xmult end
        if item.mult or item.xmult then out.chain[#out.chain+1]=item end
      end
    end
    if #out.chain==0 then out.chain=nil end
  end
  return out
end
function S.random(seed,key)
  local h=12345;for c in (tostring(seed)..':'..key):gmatch('.') do h=(h*131+c:byte())%2147483647 end
  for _=1,3 do h=(h*16807)%2147483647 end;return h/2147483647
end
-- Extra hands/discards arrive with the player's own entry receipt, before that
-- player can commit a hand; the wallet mail and the ledger stay in step.
function S.team_enter(s,id)
  each_team_joker(s,function(d,ref)
    if d.hand then s.players[id].hands=s.players[id].hands+d.hand;S.mail(s,id,'hand',d.hand,ref,nil,d.key)
    elseif d.discard then S.mail(s,id,'discard',d.discard,ref,nil,d.key) end
  end)
end
function S.team_clear(s)
  s.team=s.team or {gain={},groups=0}
  each_team_joker(s,function(d,ref,owner)
    if d.key=='snowball' or d.key=='golden_thread' and boss(s) then
      s.team.gain[ref]=(s.team.gain[ref] or 0)+d.step
      if s.players[owner] then S.mail(s,owner,'growth',d.step,ref,'clear',d.key) end
    elseif d.money and (not d.groups or (s.hand_groups or 0)<=d.groups) then
      for who in pairs(s.players) do S.mail(s,who,'money',d.money,ref,'clear',d.key) end
    elseif d.reroll then for who in pairs(s.players) do S.mail(s,who,'reroll',d.reroll,ref,'clear',d.key) end end
  end)
end
function S.team_view(s)
  local v={groups=s.team and s.team.groups or 0,gain={}}
  for ref,n in pairs(s.team and s.team.gain or {}) do v.gain[ref]=n end
  return v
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
    return S.chains[16],{a.player,b.player,c.player},n==2 and 1.3 or nil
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
  local extra=0
  local all_before=true;for who,v in pairs(s.players) do if who==id and v.played<2 or who~=id and v.played<1 then all_before=false end end
  if all_before and once(s,'collaboration') then extra=math.floor(math.min(raw*.10,math.max(0,s.target-s.total)*.10)) end
  if s.options.mode=='trinity' then
    local ch,participants,override=detect(s,id,m.category)
    if ch then
      once(s,'chain_'..ch.key,ch.ante);s.sy.count=s.sy.count+1;s.sy.last_chain=ch.name;s.sy.last_chain_volley=s.volley
      if ch.xmult or ch.mult then S.queue(s,{chain=ch.name,xmult=override or ch.xmult,mult=ch.mult,exclude=id,source=ch.key}) end
      if ch.discard then S.mail(s,id,'discard',1,ch.key) end
      local unique={};for _,who in ipairs(participants) do unique[who]=true end
      for who in pairs(unique) do
        if ch.money then S.mail(s,who,'money',ch.money,ch.key,'clear') end
        if ch.reroll then S.mail(s,who,'reroll',1,ch.key,'clear') end
      end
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
  s.commits=(s.commits or 0)+1
  return extra
end
function S.clear(s)
  if s.sy.cleared then return end;s.sy.cleared=true
  S.team_clear(s)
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
-- Hieroglyph and Petroglyph lower the Ante, and a team has only one. The buyer pays
-- with the own hand or discard; everybody else follows once per bought voucher.
S.ante_vouchers={v_hieroglyph=true,v_petroglyph=true}
function S.team_ante(s,id,list)
  local p=s.players[id];if type(list)~='table' then return end
  p.ante_vouchers=p.ante_vouchers or {}
  for i=1,2 do local key=list[i]
    if type(key)=='string' and S.ante_vouchers[key] and not p.ante_vouchers[key] then
      p.ante_vouchers[key]=true
      for _,who in ipairs(sorted(s)) do if who~=id then S.mail(s,who,'ante',1,key..':'..id,'clear') end end
    end
  end
end
function S.status(s,id,m)
  local p=s.players[id];if not p then return end
  S.metadata(p,m);if type(m)=='table' then S.team_ante(s,id,m.ante_vouchers) end
end
return S
