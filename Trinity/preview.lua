-- Ephemeral spectator data. Hidden hands never contain card identities.
local P={max_cards=128,interval=0.1,stale_after=3}
local phases={hand=true,play=true,shop=true,blind=true,waiting=true}
local function number(n,lo,hi)
  return type(n)=='number' and n==n and n>=lo and n<=hi
end
local function integer(n,lo,hi) return number(n,lo,hi) and n==math.floor(n) end
local function clamp(n,lo,hi) return math.max(lo,math.min(hi,n)) end
local function quantize(n) return math.floor(n*100+.5)/100 end
-- What a Joker's own text says right now. Words travel as keys of the game's
-- vocabulary and are read in the viewer's language; free text never travels.
local max_vars=12
local words={poker_hands=true,ranks=true,suits_singular=true,suits_plural=true}
local function clean_vars(list)
  if type(list)~='table' then return end
  local last=0;local out={}
  for i=1,max_vars do
    local value=rawget(list,i)
    if type(value)=='string' and #value<=64 then
      local set,key=value:match('^@([%a_]+):([%w_ ]+)$')
      if not (words[set] or set=='loyalty' and key:match('^%d%d?%d?$')) then value=false end
    elseif value~=nil and not number(value,-1e300,1e300) then value=false end
    if value~=nil then last=i;out[i]=value end
  end
  if last==0 then return end
  for i=1,last do if out[i]==nil then out[i]=false end end
  return out
end
function P.facts(card)
  if card.facing=='back' then return end
  local center=card.config.center
  -- Misprint has no fixed value, and its text shows the next card of the deck.
  if center.key=='j_misprint' then return end
  local real=localize
  localize=function(args,set,...)
    if type(args)=='string' and words[set] then return '@'..set..':'..args end
    if type(args)=='table' and args.type=='variable' and tostring(args.key):match('^loyalty_') then return '@loyalty:'..tostring(args.vars and args.vars[1]) end
    return real(args,set,...)
  end
  local ok,vars=pcall(function()
    if type(center.loc_vars)=='function' then local found=center:loc_vars({},card);return found and found.vars end
    return (card:generate_UIBox_ability_table(true))
  end)
  localize=real
  return ok and clean_vars(vars) or nil
end
function P.clean(frame,reveal)
  if type(frame)~='table' or not integer(frame.seq,1,2147483647)
    or not integer(frame.round,0,1000000) or not phases[frame.phase]
    or type(frame.hand)~='table' or #frame.hand>P.max_cards
    or type(frame.play)~='table' or #frame.play>5 then return end
  if frame.epoch~=nil and not integer(frame.epoch,0,1000000) then return end
  if frame.volley~=nil and not integer(frame.volley,0,1000000) then return end
  if frame.jokers~=nil and (type(frame.jokers)~='table' or #frame.jokers>64) then return end
  local out={joker_limit=integer(frame.joker_limit,0,128)and frame.joker_limit or 5,seq=frame.seq,epoch=frame.epoch or 0,round=frame.round,volley=frame.volley or 0,phase=frame.phase,hand={},play={},jokers={}}
  for i,j in ipairs(frame.jokers or {})do
    if type(j)~='table' or j.key~=nil and (type(j.key)~='string' or #j.key>96 or not j.key:match('^j_[%w_]+$')) then return end
    if j.edition~=nil and j.edition~='foil' and j.edition~='holo' and j.edition~='polychrome' and j.edition~='negative' then return end
    out.jokers[i]={id=integer(j.id,1,2147483647)and j.id or nil,key=j.key}
    if j.key then
      local item=out.jokers[i]
      item.edition=j.edition;item.debuff=j.debuff==true
      if j.key~='j_misprint' then item.vars=clean_vars(j.vars)end
      item.eternal=j.eternal==true or nil;item.rental=j.rental==true or nil
      item.perish=integer(j.perish,0,1000)and j.perish or nil
    end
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
    local item={id=j.sort_id,key=j.facing=='front' and j.config and j.config.center and j.config.center.key or nil,edition=j.facing=='front'and edition or nil,debuff=j.facing=='front'and j.debuff==true}
    -- Teammates can only point at these Jokers while this hand is on stage.
    if item.key and trinity and trinity.native_tape and g==G then
      item.vars=P.facts(j)
      local a=j.ability or {}
      item.eternal=a.eternal and true or nil;item.rental=a.rental and true or nil;item.perish=a.perishable and a.perish_tally or nil
    end
    f.jokers[#f.jokers+1]=item
  end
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
-- frame: the seat's own live frame. It knows who already left the cash-out screen.
function P.status(view,id,member,frame)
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
  if view.phase=='BLIND_COMPLETE' then return frame and frame.phase=='shop' and 'preview_shop' or 'preview_cashout' end
  return 'preview_blind'
end
return P
