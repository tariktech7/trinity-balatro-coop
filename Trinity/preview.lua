-- Ephemeral spectator data. Hidden hands never contain card identities.
local P={max_cards=128,interval=0.1,stale_after=3}
local phases={hand=true,play=true,shop=true,blind=true,waiting=true}
local function number(n,lo,hi)
  return type(n)=='number' and n==n and n>=lo and n<=hi
end
local function integer(n,lo,hi) return number(n,lo,hi) and n==math.floor(n) end
local function clamp(n,lo,hi) return math.max(lo,math.min(hi,n)) end
local function quantize(n) return math.floor(n*100+.5)/100 end
local skip_ability={
  name=true,set=true,effect=true,order=true,bonus=true,forced_selection=true,
  h_mult=true,h_x_mult=true,h_dollars=true,p_dollars=true,
  x_chips=true,h_chips=true,h_x_chips=true,
  card_limit=true,extra_slots_used=true,hands_played_at_create=true,
  trinity_coop_uid=true,blueprint_compat_ui=true,blueprint_compat_check=true,
  queue_negative_removal=true,debuff_sources=true,extra_enhancement=true,consumeable=true,
}
local function skipped_ability_key(k,depth)
  return depth==0 and (skip_ability[k] or k:match('^perma_')~=nil)
end
local function ability_key_ok(k)
  return type(k)=='string' and #k>0 and #k<=32 and k:match('^[%a_][%w_]*$')~=nil
end
local function clean_ability_value(v,depth,state)
  local tv=type(v)
  if tv=='boolean' then return v,true end
  if tv=='number' then
    if number(v,-1e300,1e300) then return v,true end
    return nil,false
  end
  if tv=='string' then
    if #v<=64 and not v:find('[%c]') then return v,true end
    return nil,false
  end
  if tv=='table' then
    if depth>=2 then return nil,false end
    local out={};local count=0
    for k,val in pairs(v) do
      if not ability_key_ok(k) then return nil,false end
      if not skipped_ability_key(k,depth) then
        count=count+1;state.total=state.total+1
        if count>24 or state.total>32 then return nil,false end
        local cv,ok=clean_ability_value(val,depth+1,state)
        if not ok then return nil,false end
        out[k]=cv
      end
    end
    if next(out) then return out,true end
    return nil,true
  end
  return nil,false
end
local function clean_ability(raw)
  if type(raw)~='table' then return nil end
  local out,ok=clean_ability_value(raw,0,{total=0})
  if ok then return out end
  return nil
end
local function capture_ability_value(v,depth,state)
  local tv=type(v)
  if tv=='boolean' then return v end
  if tv=='number' then return number(v,-1e300,1e300) and v or nil end
  if tv=='string' then return (#v<=64 and not v:find('[%c]')) and v or nil end
  if tv=='table' and depth<2 then
    local keys={}
    for k in pairs(v) do
      if ability_key_ok(k) and not skipped_ability_key(k,depth) then keys[#keys+1]=k end
    end
    table.sort(keys)
    local out={};local count=0
    for _,k in ipairs(keys) do
      if count>=24 or state.total>=30 then break end -- room for the enclosing tables
      local cv=capture_ability_value(v[k],depth+1,state)
      if cv~=nil then out[k]=cv;count=count+1;state.total=state.total+1 end
    end
    if next(out) then return out end
  end
  return nil
end
local function capture_ability(raw)
  if type(raw)~='table' then return nil end
  return capture_ability_value(raw,0,{total=0})
end
local valid_suits={Spades=true,Hearts=true,Clubs=true,Diamonds=true}
local valid_ranks={['2']=true,['3']=true,['4']=true,['5']=true,['6']=true,['7']=true,['8']=true,['9']=true,['10']=true,
  Jack=true,Queen=true,King=true,Ace=true}
local jctx_fields={
  j_fortune_teller={'tarot'},j_blue_joker={'deck'},j_abstract={'jokers'},
  j_erosion={'playing','start_deck'},j_mail={'mail_rank'},j_bull={'dollars'},
  j_ancient={'ancient_suit'},j_castle={'castle_suit'},j_idol={'idol_rank','idol_suit'},
  j_satellite={'planets'},j_bootstraps={'dollars','dollar_buffer'},
  j_8_ball={'prob'},j_space={'prob'},j_gros_michel={'prob'},j_business={'prob'},
  j_hallucination={'prob'},j_bloodstone={'prob'},j_cavendish={'prob'},j_reserved_parking={'prob'},
}
local jctx_checks={
  tarot=function(v) return integer(v,0,100000) end,
  planets=function(v) return integer(v,0,1000) end,
  deck=function(v) return integer(v,0,1000) end,
  playing=function(v) return integer(v,0,1000) end,
  start_deck=function(v) return integer(v,0,1000) end,
  jokers=function(v) return integer(v,0,128) end,
  dollars=function(v) return number(v,-1e15,1e15) end,
  dollar_buffer=function(v) return number(v,-1e15,1e15) end,
  prob=function(v) return number(v,0,1e6) end,
  mail_rank=function(v) return valid_ranks[v]==true end,
  idol_rank=function(v) return valid_ranks[v]==true end,
  ancient_suit=function(v) return valid_suits[v]==true end,
  castle_suit=function(v) return valid_suits[v]==true end,
  idol_suit=function(v) return valid_suits[v]==true end,
}
local function clean_jctx(raw)
  if type(raw)~='table' then return nil end
  local out,count={},0
  for k,v in pairs(raw) do
    local check=jctx_checks[k]
    count=count+1
    if not check or count>14 or not check(v) then return nil end
    out[k]=v
  end
  if next(out) then return out end
  return nil
end
local function capture_jctx(g,jokers)
  local need={}
  for _,j in ipairs(jokers or {}) do
    local fields=j.key and jctx_fields[j.key]
    if fields then for _,name in ipairs(fields) do need[name]=true end end
  end
  if not next(need) then return nil end
  local gm=g.GAME or {};local cr=gm.current_round or {};local out={}
  if need.tarot and gm.consumeable_usage_total and integer(gm.consumeable_usage_total.tarot,0,100000) then
    out.tarot=gm.consumeable_usage_total.tarot
  end
  if need.planets and type(gm.consumeable_usage)=='table' then
    local n=0;for _,v in pairs(gm.consumeable_usage) do if type(v)=='table' and v.set=='Planet' then n=n+1 end end
    if n<=1000 then out.planets=n end
  end
  if need.deck and g.deck and type(g.deck.cards)=='table' then out.deck=math.min(1000,#g.deck.cards) end
  if need.playing and type(g.playing_cards)=='table' then out.playing=math.min(1000,#g.playing_cards) end
  if need.start_deck and integer(gm.starting_deck_size,0,1000) then out.start_deck=gm.starting_deck_size end
  if need.jokers and g.jokers and type(g.jokers.cards)=='table' then out.jokers=math.min(128,#g.jokers.cards) end
  if need.dollars and number(gm.dollars,-1e15,1e15) then out.dollars=gm.dollars end
  if need.dollar_buffer and number(gm.dollar_buffer or 0,-1e15,1e15) then out.dollar_buffer=gm.dollar_buffer or 0 end
  if need.prob and gm.probabilities and number(gm.probabilities.normal,0,1e6) then out.prob=gm.probabilities.normal end
  if need.mail_rank and cr.mail_card and valid_ranks[cr.mail_card.rank] then out.mail_rank=cr.mail_card.rank end
  if need.idol_rank and cr.idol_card and valid_ranks[cr.idol_card.rank] then out.idol_rank=cr.idol_card.rank end
  if need.ancient_suit and cr.ancient_card and valid_suits[cr.ancient_card.suit] then out.ancient_suit=cr.ancient_card.suit end
  if need.castle_suit and cr.castle_card and valid_suits[cr.castle_card.suit] then out.castle_suit=cr.castle_card.suit end
  if need.idol_suit and cr.idol_card and valid_suits[cr.idol_card.suit] then out.idol_suit=cr.idol_card.suit end
  return next(out) and out or nil
end
function P.clean(frame,reveal)
  if type(frame)~='table' or not integer(frame.seq,1,2147483647)
    or not integer(frame.round,0,1000000) or not phases[frame.phase]
    or type(frame.hand)~='table' or #frame.hand>P.max_cards
    or type(frame.play)~='table' or #frame.play>5 then return end
  if frame.epoch~=nil and not integer(frame.epoch,0,1000000) then return end
  if frame.volley~=nil and not integer(frame.volley,0,1000000) then return end
  if frame.jokers~=nil and (type(frame.jokers)~='table' or #frame.jokers>64) then return end
  local out={joker_limit=integer(frame.joker_limit,0,128)and frame.joker_limit or 5,seq=frame.seq,epoch=frame.epoch or 0,round=frame.round,volley=frame.volley or 0,phase=frame.phase,hand={},play={},jokers={},jctx=clean_jctx(frame.jctx)}
  for i,j in ipairs(frame.jokers or {})do
    if type(j)~='table' or j.key~=nil and (type(j.key)~='string' or #j.key>96 or not j.key:match('^j_[%w_]+$')) then return end
    if j.edition~=nil and j.edition~='foil' and j.edition~='holo' and j.edition~='polychrome' and j.edition~='negative' then return end
    out.jokers[i]={id=integer(j.id,1,2147483647)and j.id or nil,key=j.key,edition=j.edition,debuff=j.debuff==true,
      ability=j.key and clean_ability(j.ability) or nil}
  end
  if frame.menu=='settings' or frame.menu=='menu' then out.menu=frame.menu end
  if type(frame.back)=='string' and #frame.back<=64 then out.back=frame.back end
  local seen={}
  for _,c in ipairs(frame.hand) do
    if type(c)~='table' or not integer(c.id,1,2147483647) or seen[c.id]
      or not number(c.x,0,1) or not number(c.y,-.5,.5) then return end
    seen[c.id]=true
    local item={id=c.id,x=c.x,y=c.y,selected=c.selected==true,drag=c.drag==true}
    if reveal then
      if type(c.uid)=='string'and #c.uid<=128 then item.uid=c.uid end
      if type(c.front)=='string'and c.front:match('^[SHDC]_[2-9TJQKA]$')then item.front=c.front end
      if type(c.center)=='string'and #c.center<64 and(c.center=='c_base'or c.center:match('^m_%w+$'))then item.center=c.center end
      if ({foil=true,holo=true,polychrome=true,negative=true})[c.edition]then item.edition=c.edition end
      if ({Red=true,Blue=true,Gold=true,Purple=true})[c.seal]then item.seal=c.seal end;item.debuff=c.debuff==true
    end
    out.hand[#out.hand+1]=item
  end
  for _,c in ipairs(frame.play) do
    if type(c)~='table' or not integer(c.id,1,2147483647) or seen[c.id] then return end
    seen[c.id]=true
    local card={id=c.id}
    if c.front~=nil then
      if type(c.front)~='string' or not c.front:match('^[SHDC]_[2-9TJQKA]$') then return end
      card.front=c.front
    end
    if c.center~=nil then
      if type(c.center)~='string' or #c.center>64 or not (c.center=='c_base' or c.center:match('^m_%w+$')) then return end
      card.center=c.center
    end
    if c.edition~=nil and not ({foil=true,holo=true,polychrome=true,negative=true})[c.edition]then return end
    if c.seal~=nil and not ({Red=true,Blue=true,Gold=true,Purple=true})[c.seal]then return end
    card.edition=c.edition;card.seal=c.seal;card.debuff=c.debuff==true
    out.play[#out.play+1]=card
  end
  return out
end
local function public_card(c)
  local revealed=c.facing=='front'
  local center=revealed and c.config.center and c.config.center.key or nil
  local edition;for _,k in ipairs({'negative','polychrome','holo','foil'})do if c.edition and c.edition[k]then edition=k;break end end
  return {id=c.sort_id,center=center,edition=revealed and edition or nil,seal=revealed and c.seal or nil,debuff=revealed and c.debuff==true,
    front=revealed and center~='m_stone' and c.config.card_key or nil}
end
function P.capture(g,seq,volley)
  local trinity=rawget(_G,'TRINITY');local reveal=trinity and trinity.coop_reveal and g==G and trinity.coop_reveal()
  local phase=g.STATE==g.STATES.SELECTING_HAND and 'hand'
    or g.STATE==g.STATES.SHOP and 'shop'
    or g.STATE==g.STATES.BLIND_SELECT and 'blind' or 'waiting'
  local f={joker_limit=g.jokers and g.jokers.config and g.jokers.config.card_limit or 5,seq=seq,round=g.GAME.round or 0,volley=volley or 0,phase=phase,hand={},play={},jokers={}}
  for _,j in ipairs(g.jokers and g.jokers.cards or {})do
    if #f.jokers>=64 then break end
    local edition
    for _,key in ipairs({'negative','polychrome','holo','foil'})do if j.edition and j.edition[key] then edition=key;break end end
    local shown=j.facing=='front'
    local key=shown and j.config and j.config.center and j.config.center.key or nil
    f.jokers[#f.jokers+1]={id=j.sort_id,key=key,edition=shown and edition or nil,debuff=shown and j.debuff==true,
      ability=key and capture_ability(j.ability) or nil}
  end
  f.jctx=capture_jctx(g,f.jokers)
  -- An open menu pauses this game, so everyone else has to wait for it.
  if g.OVERLAY_MENU and g.SETTINGS and g.SETTINGS.paused then
    f.menu=trinity and trinity.settings_box==g.OVERLAY_MENU and 'settings' or 'menu'
  end
  local back=g.GAME.selected_back
  f.back=back and back.effect and back.effect.center and back.effect.center.key or 'b_red'
  local area=g.hand
  -- Do not publish stale areas from the previous run or a shop/pack.
  if area and (phase=='hand' or g.STATE==g.STATES.HAND_PLAYED or g.STATE==g.STATES.DRAW_TO_HAND) then
    for _,c in ipairs(area.cards or {}) do
      if #f.hand>=P.max_cards then break end
      local t=c.VT or c.T
      local item={id=c.sort_id,
        x=quantize(clamp((t.x-area.T.x)/math.max(.01,area.T.w-c.T.w),0,1)),
        y=quantize(clamp((t.y-area.T.y)/math.max(.01,area.T.h),-.5,.5)),
        selected=c.highlighted==true,drag=c.states and c.states.drag and c.states.drag.is==true}
      if reveal then for key,value in pairs(public_card(c))do item[key]=value end;item.uid=trinity.coop_uid and trinity.coop_uid(c)end
      f.hand[#f.hand+1]=item
    end
  end
  if g.play and g.STAGE==g.STAGES.RUN then
    for _,c in ipairs(g.play.cards or {}) do
      if #f.play>=5 then break end
      f.play[#f.play+1]=public_card(c)
    end
  end
  if #f.play>0 then f.phase='play' end
  return P.clean(f,reveal)
end
function P.begin_frame(g,seq,volley)
  local f=P.capture(g,seq,volley);if not f then return end
  local selected={};f.play={}
  -- Balatro plays from left to right, not in the order the cards were clicked.
  local picked={};for i,c in ipairs(g.hand.highlighted or {})do picked[i]=c end
  table.sort(picked,function(a,b)return a.T.x<b.T.x end)
  for _,c in ipairs(picked)do
    if #f.play>=5 then break end
    selected[c.sort_id]=true;f.play[#f.play+1]=public_card(c)
  end
  local hand={};for _,c in ipairs(f.hand)do if not selected[c.id]then hand[#hand+1]=c end end
  f.hand=hand;f.phase='play';return P.clean(f)
end
function P.accept(cache,id,frame,at,reveal)
  local clean=P.clean(frame,reveal);if not clean then return false end
  local previous=cache[id]
  if previous and (clean.epoch<previous.frame.epoch or clean.epoch==previous.frame.epoch and clean.seq<=previous.frame.seq
    or clean.round<previous.frame.round) then return false end
  local last=previous and previous.frame.round==clean.round and previous.frame.volley==clean.volley and previous.last_play or nil
  if #clean.play>0 then last={cards=clean.play,until_at=at+4} end
  cache[id]={frame=clean,at=at,last_play=last};return true
end
function P.presentation(entry,at)
  local f=entry.frame;local selected=0
  for _,c in ipairs(f.hand) do if c.selected then selected=selected+1 end end
  local play=f.play
  if #play==0 and selected==0 and f.phase=='hand' and entry.last_play and at<entry.last_play.until_at then play=entry.last_play.cards end
  return play,selected
end
function P.count(members)
  local connected,seats=0,0
  for _,m in pairs(members) do seats=seats+1;if m.connected then connected=connected+1 end end
  return connected,seats
end
-- Who keeps this player waiting with an open menu? Only once there is nothing
-- left to do here, so the note never disturbs someone who is still playing.
function P.blocker(source,at)
  local view=source.view;local p=view and view.players and view.players[source.me]
  if not p or view.phase~='BLIND_ACTIVE' and view.phase~='BLIND_COMPLETE' then return end
  if view.phase=='BLIND_ACTIVE' and not (view.presentation or p.hand_ready or p.pending or p.entered and (p.hands or 0)<=0) then return end
  local ids={};for id in pairs(source.members)do ids[#ids+1]=id end;table.sort(ids)
  for _,id in ipairs(ids)do
    local e=source.previews and source.previews[id]
    local peer=view.players[id]
    -- Before release, a late entrant still holds up the group. A seat that has
    -- already locked its hand or spent all its hands has nothing left to do.
    local waits_for_peer=view.phase~='BLIND_ACTIVE' or view.presentation or p.pending
      or peer and (not peer.entered or (peer.hands or 0)>0 and not peer.hand_ready)
    if id~=source.me and waits_for_peer and source.members[id].connected
      and e and at-e.at<=P.stale_after and e.frame.menu then return id,e.frame.menu end
  end
end
function P.status(view,id,member)
  if not member.connected then return 'recovering' end
  local p=view and view.players and view.players[id]
  if not p then return member.ready and 'ready' or 'not_ready' end
  if view.phase=='SHOPS' then return p.ready and 'ready' or 'not_ready' end
  if view.phase=='BLIND_ACTIVE' then
    if p.pending then
      if view.presentation and view.presentation.phase=='player'then
        local ids={};for who in pairs(view.players)do ids[#ids+1]=who end;table.sort(ids)
        if ids[view.presentation.seat]~=id then return 'hand_queued'end
      end
      return 'hand_resolving'
    end
    if not p.entered then return 'preview_blind' end
    if (p.hands or 0)<=0 then return 'preview_no_hands' end
    return p.hand_ready and 'ready' or 'not_ready'
  end
  if view.phase=='BLIND_COMPLETE' then return 'preview_cashout' end
  return 'preview_blind'
end
return P
