-- Ephemeral spectator data. Hidden hands never contain card identities.
local P={max_cards=128,interval=0.1,stale_after=3}
local phases={hand=true,play=true,shop=true,blind=true,waiting=true}
local function number(n,lo,hi)
  return type(n)=='number' and n==n and n>=lo and n<=hi
end
local function integer(n,lo,hi) return number(n,lo,hi) and n==math.floor(n) end
local function clamp(n,lo,hi) return math.max(lo,math.min(hi,n)) end
local function quantize(n) return math.floor(n*100+.5)/100 end
function P.clean(frame)
  if type(frame)~='table' or not integer(frame.seq,1,2147483647)
    or not integer(frame.round,0,1000000) or not phases[frame.phase]
    or type(frame.hand)~='table' or #frame.hand>P.max_cards
    or type(frame.play)~='table' or #frame.play>5 then return end
  if frame.epoch~=nil and not integer(frame.epoch,0,1000000) then return end
  local out={seq=frame.seq,epoch=frame.epoch or 0,round=frame.round,phase=frame.phase,hand={},play={}}
  if type(frame.back)=='string' and #frame.back<=64 then out.back=frame.back end
  local seen={}
  for _,c in ipairs(frame.hand) do
    if type(c)~='table' or not integer(c.id,1,2147483647) or seen[c.id]
      or not number(c.x,0,1) or not number(c.y,-.5,.5) then return end
    seen[c.id]=true
    out.hand[#out.hand+1]={id=c.id,x=c.x,y=c.y,selected=c.selected==true,drag=c.drag==true}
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
    out.play[#out.play+1]=card
  end
  return out
end
function P.capture(g,seq)
  local phase=g.STATE==g.STATES.SELECTING_HAND and 'hand'
    or g.STATE==g.STATES.SHOP and 'shop'
    or g.STATE==g.STATES.BLIND_SELECT and 'blind' or 'waiting'
  local f={seq=seq,round=g.GAME.round or 0,phase=phase,hand={},play={}}
  local back=g.GAME.selected_back
  f.back=back and back.effect and back.effect.center and back.effect.center.key or 'b_red'
  local area=g.hand
  -- Do not publish stale areas from the previous run or a shop/pack.
  if area and (phase=='hand' or g.STATE==g.STATES.HAND_PLAYED or g.STATE==g.STATES.DRAW_TO_HAND) then
    for _,c in ipairs(area.cards or {}) do
      if #f.hand>=P.max_cards then break end
      local t=c.VT or c.T
      f.hand[#f.hand+1]={id=c.sort_id,
        x=quantize(clamp((t.x-area.T.x)/math.max(.01,area.T.w-c.T.w),0,1)),
        y=quantize(clamp((t.y-area.T.y)/math.max(.01,area.T.h),-.5,.5)),
        selected=c.highlighted==true,drag=c.states and c.states.drag and c.states.drag.is==true}
    end
  end
  if g.play and g.STAGE==g.STAGES.RUN then
    for _,c in ipairs(g.play.cards or {}) do
      if #f.play>=5 then break end
      -- Boss-hidden cards remain backs until the native game reveals them.
      local revealed=c.facing=='front'
      local center=revealed and c.config.center and c.config.center.key or nil
      f.play[#f.play+1]={id=c.sort_id,center=center,
        front=revealed and center~='m_stone' and c.config.card_key or nil}
    end
  end
  if #f.play>0 then f.phase='play' end
  return P.clean(f)
end
function P.accept(cache,id,frame,at)
  local clean=P.clean(frame);if not clean then return false end
  local previous=cache[id]
  if previous and (clean.epoch<previous.frame.epoch or clean.epoch==previous.frame.epoch and clean.seq<=previous.frame.seq
    or clean.round<previous.frame.round) then return false end
  cache[id]={frame=clean,at=at};return true
end
function P.count(members)
  local connected,seats=0,0
  for _,m in pairs(members) do seats=seats+1;if m.connected then connected=connected+1 end end
  return connected,seats
end
return P
