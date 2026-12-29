-- Host-owned shared Joker ledger. No native game objects or callbacks on the wire.
local C={keys={'handshake','trader','mania','all_hands'},price=50,reroll=100,max_swaps=3}
local function ids(s)local a={};for id in pairs(s.players)do a[#a+1]=id end;table.sort(a);return a end
local function finite(n)return type(n)=='number'and n==n and math.abs(n)<math.huge end
local function copy(v,depth,budget)
  depth=depth or 0;budget=budget or {n=0};budget.n=budget.n+1
  if depth>14 or budget.n>5000 then error('Card snapshot limit')end
  if type(v)=='number'then assert(finite(v),'Invalid card number');return v end
  if type(v)=='string'then assert(#v<=1024,'Card string limit');return v end
  if type(v)=='boolean'or v==nil then return v end
  assert(type(v)=='table'and getmetatable(v)==nil,'Only primitive card data allowed')
  local out={};for k,x in pairs(v)do assert(type(k)=='string'or type(k)=='number','Invalid card key');out[k]=copy(x,depth+1,budget)end;return out
end
C.copy=copy
function C.equal(a,b)
  if type(a)~=type(b)then return false end;if type(a)~='table'then return a==b end
  for k,v in pairs(a)do if not C.equal(v,b[k])then return false end end
  for k in pairs(b)do if a[k]==nil then return false end end;return true
end
local function play_data(m)
  local cards,levels,seen={},{},{}
  for _,item in ipairs(type(m.coop_cards)=='table'and m.coop_cards or {})do
    if #cards>=5 then break end;local v=C.clean_card(item,false);if v and not seen[v.uid]then cards[#cards+1]=v;seen[v.uid]=true end
  end
  if type(m.coop_levels)=='table'then for category,level in pairs(m.coop_levels)do
    if type(category)=='string'and #category<64 and type(level)=='table'and finite(level.chips)and level.chips>=0 and finite(level.mult)and level.mult>=0 then levels[category]={chips=level.chips,mult=level.mult}end
  end end
  return cards,levels
end
local function merge_levels(h)
  h.levels={};for _,set in pairs(h.level_sets)do for category,level in pairs(set)do
    local old=h.levels[category];if not old or level.chips*level.mult>old.chips*old.mult then h.levels[category]=level end
  end end
end
-- Freeze the row when Play is accepted. Later status packets and personal
-- scoring (growth, destruction, etc.) must not change this group's Jokers.
local function hand_joker(item)
  local v=C.clean_card(item,true)
  if not v then return end
  local saved=v.save
  local key=saved.save_fields.center
  local center=G and G.P_CENTERS and G.P_CENTERS[key]
  if saved.facing~='front' or key:match('^j_trinity_') or center and center.set~='Joker' then return end
  local ability=saved.ability
  if type(ability)~='table' or ability.set~='Joker' or ability.perma_debuff then return end
  -- No load hooks, save fields, display strings or arbitrary ability tables.
  local values={}
  for _,field in ipairs({'mult','x_mult','t_mult','t_chips','stone_tally','steel_tally',
    'driver_tally','caino_xmult','hands_played_at_create','loyalty_remaining'})do
    local n=ability[field]
    if n~=nil then
      if not finite(n) or math.abs(n)>1e15 then return end
      values[field]=n
    end
  end
  if type(ability.extra)=='table' then
    values.extra={};local count=0
    for k,n in pairs(ability.extra)do
      count=count+1
      if count>32 or type(k)~='string' or #k>48 then return end
      if finite(n) and math.abs(n)<=1e15 then values.extra[k]=n end
    end
  elseif finite(ability.extra) and math.abs(ability.extra)<=1e15 then values.extra=ability.extra end
  local edition
  if saved.edition then
    if type(saved.edition)~='table' then return end
    for _,kind in ipairs({'foil','holo','polychrome','negative'})do
      if saved.edition[kind]==true then
        if edition then return end
        edition=kind
      end
    end
  end
  return {key=key,values=values,edition=edition},v.uid
end
function C.handshake_jokers(row)
  local chosen,seen={},{}
  if type(row)~='table' or #row>32 then return chosen end
  for i=1,#row do
    local joker,uid=hand_joker(row[i])
    if joker and not seen[uid]then
      seen[uid]=true
      chosen[#chosen==0 and 1 or 2]=joker
    end
  end
  return chosen
end
local function owner_state(p,m,levels)
  local function count(n,limit)
    return finite(n) and n>=0 and n%1==0 and n<=limit and n or 0
  end
  local suits={Hearts=true,Clubs=true,Diamonds=true,Spades=true}
  local history={}
  local n=0
  if type(levels)=='table'then for name,level in pairs(levels)do
    if n>=32 then break end
    if type(name)=='string' and #name<64 and type(level)=='table' then
      history[name]={played=count(level.played,1e6),played_this_round=count(level.played_this_round,1e6),visible=level.visible==true}
      n=n+1
    end
  end end
  return {history=history,played=count(m.coop_played,1e6),tarot=count(m.coop_tarot,1e6),
    idol_id=count(m.coop_idol_id,14),idol_suit=suits[m.coop_idol_suit] and m.coop_idol_suit,
    ancient_suit=suits[m.coop_ancient_suit] and m.coop_ancient_suit,
    money=finite(m.money) and math.abs(m.money)<1e15 and m.money or 0,
    discards=count(m.discards,100),hands=math.max(0,count(p.hands,100)-1),
    deck=count(m.coop_deck,1024),size=count(m.coop_size,1024),start=count(m.coop_start,1024)}
end
function C.ready_selection(s,id,m)
  if C.owns(s,'handshake')then
    local p=s.players[id]
    if p.coop_selection and p.coop_selection.action==m.action then return end
    local cards,levels=play_data(m)
    local meta=type(m.metadata)=='table' and m.metadata or {}
    p.coop_selection={action=m.action,cards=cards,levels=levels,
      jokers=C.handshake_jokers(meta.coop_jokers),owner=owner_state(p,meta,m.coop_levels)}
  end
end
function C.random(seed,key)
  local h=12345;for c in (tostring(seed)..':'..key):gmatch('.')do h=(h*131+c:byte())%2147483647 end
  -- Decorrelate adjacent hand/seat labels without advancing native game RNG.
  for _=1,3 do h=(h*16807)%2147483647 end;return h/2147483647
end
function C.new(s)
  s.coop={revision=1,draw=0,spent=false,votes={},swaps=0,picks={},mania={targets={},used={}}}
  C.offer(s)
end
function C.offer(s)
  local c=s.coop;local previous=c.offer and c.offer.key;c.draw=c.draw+1
  local pool={};for _,key in ipairs(C.keys)do if key~=previous then pool[#pool+1]=key end end
  local key=pool[1+math.floor(C.random(s.run,'offer:'..c.draw)*#pool)]
  local roll=C.random(s.run,'edition:'..c.draw);local edition=roll<.0015 and 'polychrome'or roll<.0085 and 'holo'or roll<.0185 and 'foil'or nil
  c.offer={key=key,edition=edition,share=edition=='polychrome'and 75 or edition=='holo'and 60 or edition=='foil'and 55 or C.price}
end
function C.open(s)
  local c=s.coop;if not c then return end
  c.swaps=0;c.picks={};c.revealed=nil;c.handshake=nil;c.last_hand=nil;c.votes={};c.action=nil
  c.mania={targets={},used={}}
end
function C.owns(s,key)return s.coop and s.coop.owned and s.coop.owned.key==key end
function C.enter(s,id,hands)
  local c=s.coop;if not c or c.mania.targets[id]~=nil or not C.owns(s,'mania')then return end
  local r=C.random(s.run,'mania:'..s.round..':'..id)
  local target=0
  if r<.75 and hands>0 then
    local scaled=r/.75*hands*(hands+1)/2;local sum=0
    for h=1,hands do sum=sum+h;if scaled<sum then target=h;break end end
  end
  c.mania.targets[id]=target
end
function C.locked(s,id)
  local c=s.coop;return c and(c.pending~=nil or c.votes[id]~=nil or c.picks[id]~=nil)
end
function C.pending(s)return s.coop and(s.coop.pending~=nil or next(s.coop.votes)~=nil or next(s.coop.picks)~=nil)end
function C.cancel_votes(s)
  if s.coop then
    if next(s.coop.votes)or next(s.coop.picks)then s.coop.revision=s.coop.revision+1 end
    s.coop.votes={};s.coop.action=nil;s.coop.picks={};s.seq=s.seq+1
  end
end
function C.clean_card(item,joker)
  if type(item)~='table'or type(item.uid)~='string'or #item.uid<1 or #item.uid>128 or type(item.save)~='table'then return end
  local ok,saved=pcall(copy,item.save);if not ok or type(saved.save_fields)~='table'then return end
  local key=saved.save_fields.center
  if type(key)~='string'or #key>96 then return end
  local g=rawget(_G,'G')
  if g and g.P_CENTERS and not g.P_CENTERS[key]then return end
  for _,field in ipairs({'sort_id','playing_card','unique_val__saved_ID'})do local n=saved[field];if n~=nil and(not finite(n)or n<0 or n>2147483647 or n%1~=0)then return end end
  if joker then
    if not key:match('^j_[%w_]+$')or key:match('^j_trinity_coop_')or saved.debuff then return end
  else
    if key~='c_base'and not key:match('^m_[%w_]+$')then return end
    if type(saved.save_fields.card)~='string'or not saved.save_fields.card:match('^[SHDC]_[2-9TJQKA]$')then return end
  end
  return {uid=item.uid,save=saved}
end
-- With `mail` (every seat connected) a decision that only waited for a
-- teammate's animation is completed as soon as that seat reports itself ready.
local settle_decision
local function valid_hand_name(name)
  return type(name)=='string'and #name>=1 and #name<=64 and not name:find('%c')
end
local function clean_own_levels(raw)
  if type(raw)~='table'then return nil end
  local out,n={},0
  for name,level in pairs(raw)do
    if n>=64 then break end
    if valid_hand_name(name)and finite(level)and level%1==0 and level>=0 and level<=10000 then
      out[name]=level;n=n+1
    end
  end
  return n>0 and out or nil
end
local function clean_level_events(raw)
  if type(raw)~='table'then return nil end
  local out={}
  for i=1,math.min(#raw,64)do
    local ev=raw[i]
    if type(ev)=='table'and finite(ev.seq)and ev.seq%1==0 and ev.seq>=1 and ev.seq<=1e9
      and valid_hand_name(ev.hand)and finite(ev.delta)and ev.delta%1==0 and ev.delta~=0 and math.abs(ev.delta)<=1000 then
      out[#out+1]={seq=ev.seq,hand=ev.hand,delta=ev.delta}
    end
  end
  return #out>0 and out or nil
end
function C.sum_levels(s)
  local sums={}
  for _,p in pairs(s.players or {})do
    for name,level in pairs(p.own_levels or {})do
      sums[name]=(sums[name] or 0)+level
    end
  end
  return sums
end
-- A level can only be lost down to 1: The Arm checks the team sum, not the seat.
function C.own_after(level,delta)
  return math.max(math.min(level,1),math.min(10000,level+delta))
end
function C.level_events(s,id,raw,mail)
  local p=s.players and s.players[id];if not p then return nil,'Unknown player'end
  local events=clean_level_events(raw);if not events then return false end
  table.sort(events,function(a,b)return a.seq<b.seq end)
  local owned=C.owns(s,'all_hands')
  local changed=false
  local order=ids(s)
  for _,ev in ipairs(events)do
    if ev.seq>(p.level_seq or 0)then
      p.level_seq=ev.seq
      p.own_levels=p.own_levels or {}
      p.own_levels[ev.hand]=C.own_after(p.own_levels[ev.hand] or 1,ev.delta)
      if owned and ev.delta>0 then
        for _,other in ipairs(order)do
          if other~=id then
            local op=s.players[other]
            op.own_levels=op.own_levels or {}
            op.own_levels[ev.hand]=C.own_after(op.own_levels[ev.hand] or 1,ev.delta)
            if mail then
              local entry=mail(s,other,'coop_level',ev.delta,'all_hands:'..id..':'..ev.seq,'now','coop_all_hands')
              entry.hand=ev.hand;entry.from_seat=id
            end
          end
        end
      end
      changed=true
    end
  end
  if changed then s.seq=s.seq+1 end
  return true
end
function C.metadata(s,id,m,mail)
  local p=s.players[id];if not p or type(m)~='table'then return end
  p.in_shop=m.coop_shop==true
  if m.coop_safe~=nil then p.coop_safe=m.coop_safe==true end
  if m.coop_own_levels~=nil then
    local levels=clean_own_levels(m.coop_own_levels)
    if levels then
      if C.owns(s,'all_hands')then
        p.own_levels=p.own_levels or {}
        for name,level in pairs(levels)do
          if p.own_levels[name]==nil then p.own_levels[name]=level;s.seq=s.seq+1 end
        end
      elseif not p.own_levels or not C.equal(p.own_levels,levels)then
        p.own_levels=levels
      end
    end
  end
  if C.owns(s,'handshake')then
    -- Only ready_selection needs this row. Do not retain full Joker saves.
    p.coop_jokers=nil
  elseif type(m.coop_jokers)=='table'and #m.coop_jokers<=32 then
    p.coop_jokers={};for _,item in ipairs(m.coop_jokers)do local v=C.clean_card(item,true);if v then p.coop_jokers[#p.coop_jokers+1]=v end end
  elseif m.coop_jokers~=nil then p.coop_jokers={}end
  if C.owns(s,'trader')and s.coop.revealed==s.round and type(m.coop_hand)=='table'and #m.coop_hand<=128 then
    p.coop_hand={};local seen={};for _,item in ipairs(m.coop_hand)do
      local v=type(item)=='table'and type(item.uid)=='string'and #item.uid<=128 and #item.uid>0 and {uid=item.uid}
      if v and item.save then v=C.clean_card(item,false)end
      if v and not seen[v.uid]then p.coop_hand[#p.coop_hand+1]=v;seen[v.uid]=true end
    end
  end
  if s.coop and s.coop.pending and type(m.ack_mail)=='table'then
    local pending=s.coop.pending
    for _,ack in ipairs(m.ack_mail)do if pending.waiting[id]==ack then pending.waiting[id]=nil end end
    if not next(pending.waiting)then s.coop.pending=nil;s.seq=s.seq+1 end
  end
  if mail and s.coop and s.coop.action and(s.phase=='SHOPS'or s.phase=='BLIND_COMPLETE')then settle_decision(s,mail)end
end
local function transaction(s,kind,mail,amount,items,event_card)
  local c=s.coop;c.revision=c.revision+1;c.pending={kind=kind,waiting={}}
  for _,id in ipairs(ids(s))do
    if not items or items[id]then
      local entry=mail(s,id,items and 'coop_swap'or 'money',amount or 0,'coop:'..c.revision)
      entry.coop_action=kind;entry.coop_card=event_card and copy(event_card)
      if items then entry.swap=items[id]else s.players[id].money=s.players[id].money+amount end
      c.pending.waiting[id]=entry.id;s.players[id].ready=false
    end
  end
  c.votes={};c.action=nil;c.picks={};s.seq=s.seq+1
end
local function share_of(c,action)
  if action=='buy'and not c.spent and c.offer then return c.offer.share
  elseif action=='reroll'and not c.spent and c.offer then return C.reroll+50*(c.draw-1)
  elseif action=='sell'and c.owned then return -math.floor(c.owned.share/2)end
end
function settle_decision(s,mail)
  local c=s.coop;local action=c.action;local share=share_of(c,action)
  if c.pending or not share then return true end
  local waiting=false
  for who,q in pairs(s.players)do
    if not c.votes[who]then return true end
    if not finite(q.money)or share>0 and q.money<share then return nil,'A player must return to the shop with enough money'end
    if not q.in_shop or not q.coop_safe or q.ready or q.pending or q.offering then waiting=true end
  end
  if waiting then return true end
  local event_card=c.owned or c.offer
  if action=='buy'then c.owned=copy(c.offer);c.spent=true;c.offer=nil
  elseif action=='reroll'then C.offer(s)
  else c.owned=nil end
  transaction(s,action,mail,-share,nil,event_card);return true
end
function C.vote(s,id,m,connected,mail)
  local c=s.coop;local p=s.players[id]
  if not c or not p or not connected or m.round~=s.round or m.revision~=c.revision or c.pending then return nil,'Team offer changed or a transaction is pending' end
  if m.action=='cancel'then if c.votes[id]then C.cancel_votes(s)end;return true end
  if s.phase~='SHOPS'and s.phase~='BLIND_COMPLETE'then return nil,'Team purchases are only available in the shop' end
  if not p.in_shop or not p.coop_safe or p.ready or p.pending or p.offering then return nil,'Return to the shop, wait for animations and withdraw Ready first' end
  if c.action and c.action~=m.action then return nil,'Cancel the current team decision first' end
  local share=share_of(c,m.action)
  if not share then return nil,'This run has already used its team purchase' end
  if share>0 and(not finite(p.money)or p.money<share)then return nil,'Every player must afford their own full share' end
  c.action=m.action;c.votes[id]=true;p.ready=false;s.seq=s.seq+1
  return settle_decision(s,mail)
end
function C.activate(s,id,m,connected)
  if not s.players[id]or not connected or m.round~=s.round or s.phase~='BLIND_ACTIVE'or s.presentation or C.pending(s)or not C.owns(s,'trader')then return nil,'The Trader is not available right now' end
  if s.coop.revealed~=s.round then for _,p in pairs(s.players)do p.coop_hand=nil end end
  s.coop.revealed=s.round;s.seq=s.seq+1;return true
end
function C.pick(s,id,m,connected,mail)
  local c=s.coop;local p,q=s.players[id],s.players[m.to]
  if not c or not p or not connected or m.round~=s.round or m.revision~=c.revision or c.pending then return nil,'Trade is stale or pending' end
  if m.cancel then C.cancel_votes(s);return true end
  if not q or id==m.to or not C.owns(s,'trader')or c.revealed~=s.round or c.swaps>=C.max_swaps or s.phase~='BLIND_ACTIVE'or s.presentation then return nil,'No card swaps available' end
  if not p.coop_safe or not q.coop_safe then return nil,'Wait for native card animations to finish' end
  for _,pl in pairs(s.players)do if pl.pending or pl.hand_ready or pl.offering then return nil,'Withdraw Play/Ready and finish pending transfers before swapping' end end
  local function find(pl,uid)for _,v in ipairs(pl.coop_hand or {})do if v.uid==uid then return v end end end
  local own=find(p,m.uid);if not own then return nil,'Select an available card from your own hand' end
  if not find(q,m.expected)then return nil,'Both players must select one card and wait for the live preview' end
  local snapshot=C.clean_card(m.card or own,false)
  if not snapshot or snapshot.uid~=m.uid then return nil,'Missing or invalid selected card snapshot' end
  local previous=c.picks[id]
  if previous and(previous.to~=m.to or previous.uid~=m.uid or previous.expected~=m.expected)then C.cancel_votes(s);return nil,'Trade pair changed; both players must confirm again' end
  c.picks[id]={to=m.to,uid=m.uid,expected=m.expected,card=snapshot};p.ready=false;s.seq=s.seq+1
  local other=c.picks[m.to];if not other or other.to~=id then return true end
  if other.uid~=m.expected or other.expected~=m.uid then C.cancel_votes(s);return nil,'Trade pair changed; both players must confirm again' end
  local theirs=find(q,other.uid);if not theirs then return nil,'Partner card changed; choose again' end
  own=snapshot;theirs=other.card
  c.swaps=c.swaps+1
  transaction(s,'swap',mail,0,{[id]={out=own,incoming=theirs,with=m.to},[m.to]={out=theirs,incoming=own,with=id}})
  p.coop_hand=nil;q.coop_hand=nil;return true
end
function C.prepare(s,grants)
  local c=s.coop;if not c or not c.owned then return end
  local order=ids(s)
  if c.owned.key=='handshake'then
    local count=0;for _ in pairs(grants)do count=count+1 end
    if count>=2 then
      local h={round=s.round,volley=s.volley,waiting={},hands={},levels={},level_sets={},rows={},revision=1,prepared=true};c.handshake=h
      for seat,id in ipairs(order)do
        local grant=grants[id]
        if grant then
          h.waiting[id]=true
          local p=s.players[id].coop_selection
          if p and p.action==grant.action then
            h.rows[id]={seat=seat,jokers=p.jokers or {},owner=p.owner}
            h.hands[id]=copy(p.cards);h.level_sets[id]=copy(p.levels)
          end
          if not h.hands[id] or #h.hands[id]==0 then h.prepared=false end
        end
      end
      merge_levels(h)
    end
  elseif c.owned.key=='mania'then
    for id,grant in pairs(grants)do
      local pl=s.players[id]
      if not c.mania.used[id]and c.mania.targets[id]==pl.played+1 then
        grant.coop_borrowed={}
        for _,who in ipairs(order)do if who~=id then
          local pool=copy(s.players[who].coop_jokers or {});local limit=#order==2 and #pool or #order==3 and 3 or 2
          local indices,selected={},{};for i=1,#pool do indices[i]=i end
          if limit<#pool then for i=#pool,2,-1 do local j=1+math.floor(C.random(s.run,'borrow:'..s.round..':'..id..':'..who..':'..i)*i);indices[i],indices[j]=indices[j],indices[i]end end
          for i=1,math.min(limit,#pool)do selected[indices[i]]=true end
          -- Select a random subset, but retain native order (Blueprint/Brainstorm).
          for i,item in ipairs(pool)do if selected[i]then grant.coop_borrowed[#grant.coop_borrowed+1]=item end end
        end end
        grant.coop_mania=true
      end
    end
  end
end
function C.result(s,id,m)
  local c=s.coop;if not c then return end
  if C.owns(s,'mania')and c.mania.targets[id]==s.players[id].played then c.mania.used[id]=true end
  local h=c.handshake
  if h and h.waiting[id]then
    h.waiting[id]=nil
    local cards,levels=play_data(m)
    if not C.equal(h.hands[id],cards)or not C.equal(h.level_sets[id],levels)then h.revision=(h.revision or 0)+1 end
    h.hands[id]=cards;h.level_sets[id]=levels;merge_levels(h)
  end
end
function C.cancel_hand(s,id)
  local h=s.coop and s.coop.handshake
  if h and h.waiting[id]then
    h.waiting[id]=nil;h.hands[id]={};h.level_sets[id]=nil
    if h.rows then h.rows[id]=nil end
    h.revision=(h.revision or 0)+1;merge_levels(h)
  end
end
function C.hand_pending(s)return s.coop and s.coop.handshake~=nil end
function C.finish_hand(s,result)
  local c=s.coop;local h=c and c.handshake
  if not h or next(h.waiting)or not result or not finite(result.score)or result.score<0 or not finite(s.total+result.score)then return nil,'Invalid shared-hand result' end
  s.total=s.total+result.score;c.last_hand=result;c.handshake=nil;s.seq=s.seq+1;return true
end
function C.view(s,viewer)
  local c=s.coop;if not c then return end
  local picks={};for id,p in pairs(c.picks)do picks[id]={to=p.to,uid=p.uid}end
  local vp=viewer and s.players and s.players[viewer]
  return {revision=c.revision,offer=c.offer and copy(c.offer),owned=c.owned and copy(c.owned),spent=c.spent,reroll=C.reroll+50*(c.draw-1),
    votes=copy(c.votes),action=c.action,pending=c.pending~=nil,swaps=c.swaps,revealed=c.revealed==s.round,picks=picks,last_hand=c.last_hand and copy(c.last_hand),
    hand_pending=c.handshake~=nil,mania_used=viewer and c.mania.used[viewer]==true,
    all_hands_levels=C.owns(s,'all_hands')and C.sum_levels(s)or nil,
    level_ack=vp and vp.level_seq or 0}
end
return C
