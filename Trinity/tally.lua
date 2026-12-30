-- The end of a team hand, told entirely by Balatro's own score field: the shared
-- hand is dealt and counted like any native hand, then the team total appears in
-- the same place and drains into the Round score.
-- Display only. Numbers come from the host's ledger, nothing is scored here.
local T=TRINITY
local Q=T.sequence
local kit=T.stage_kit
local open
local function now()return G.TIMERS.REAL end
local function key(p)return tostring(T.run_id)..':'..p.round..':'..p.volley end
-- The ledger grows with every hand. The Round score waits for the team total, so
-- one number moves once instead of jumping behind the players' backs.
function T.shown_total(view,total)
  total=total or view and view.total or 0
  local p,show=view and view.presentation,view and view.show
  if not p or not show or show.round~=p.round or show.volley~=p.volley or #(show.participants or {})<2
    or type(show.before)~='number'or T.tally_revealed==key(p)then return total end
  if open and open.draining then return math.floor(show.before+(total-show.before)*open.draining)end
  return show.before
end
local chip_text=G.FUNCS.chip_UI_set
G.FUNCS.chip_UI_set=function(e)
  if not T.active()and not T.presentation_fixture then return chip_text(e)end
  local real=G.GAME.chips;G.GAME.chips=T.shown_total(T.view,real)
  chip_text(e);G.GAME.chips=real
end
local function category(name)
  local ok,text=pcall(localize,name,'poker_hands')
  return ok and type(text)=='string'and text~='ERROR'and text or tostring(name)
end
local function deal(hand)
  local rect=copy_table(G.play.T);rect.y=math.min(rect.y,G.hand.T.y-G.CARD_H-.15)
  local area=kit.make_area(hand.frame,'play',rect,5);local cards={}
  -- Every card comes from the player who played it.
  local box=T.preview_box and not T.preview_box.REMOVED and T.preview_box.T
  for i,d in ipairs(hand.frame.play)do
    local mine=d.owner==nil or d.owner==T.me
    local x=mine and G.hand.T.x+G.hand.T.w/2 or box and box.x or G.deck.T.x
    local y=mine and G.ROOM.T.h+.5 or box and box.y+box.h/2 or G.deck.T.y
    cards[i]=kit.make_card(hand.frame,d,'play',x,y)
  end
  return area,cards
end
-- Show all seats together. Each pair stays on screen long enough to read
-- while the score field advances through the host's ordered results.
local function joker_box(jokers)
  local K=T.kit
  local rows,columns,seat={}
  for _,j in ipairs(jokers)do
    if j.seat~=seat then
      seat=j.seat
      columns={K.col({K.row({K.text(T.stage_kit.name(seat),.28,G.C.ORANGE)},{maxw=1.9})},{minw=1.9})}
      rows[#rows+1]=K.row(columns,{padding=.09})
    end
    local name=localize{type='name_text',set='Joker',key=j.key}
    local amounts={}
    if j.add_chips~=0 then
      amounts[#amounts+1]=K.text((j.add_chips>0 and '+' or '')..number_format(j.add_chips)..' '..T.loc('handshake_chips'),.3,G.C.CHIPS)
    end
    if j.add_mult~=0 then
      amounts[#amounts+1]=K.text((j.add_mult>0 and '+' or '')..number_format(j.add_mult)..' '..localize('k_mult'),.3,G.C.MULT)
    end
    if j.xmult~=1 then
      amounts[#amounts+1]=K.text(localize{type='variable',key='a_xmult',vars={number_format(j.xmult)}},.3,G.C.MULT)
    end
    if #amounts==0 then amounts[1]=K.text('0',.3,G.C.UI.TEXT_INACTIVE)end
    columns[#columns+1]=K.col({K.row({K.text(name,.3)},{maxw=4.2}),K.row(amounts,{maxw=4.2})},{minw=4.2,padding=.02})
  end
  return UIBox{definition={n=G.UIT.ROOT,config={id='trinity_handshake_breakdown',align='cm',colour=G.C.BLACK,r=.1,padding=.13},nodes=rows},
    config={align='cm',major=G.play,bond='Weak',offset={x=0,y=0}}}
end
local function clear_jokers(t)
  if t.breakdown then t.breakdown:remove();t.breakdown=nil end
end
local function clear_table(t)
  clear_jokers(t)
  if not t.area then return end
  for _,c in ipairs(t.cards)do if not c.REMOVED and not c.area then c:remove()end end
  if not t.area.REMOVED then t.area:remove()end
  t.area=nil;T.tally_area=nil
end
function T.tally_close()
  local t=open;if not t then return end
  clear_table(t);T.tally_revealed=t.key;open=nil
end
function T.tally_open(p)
  T.tally_close()
  local model=Q.tally(T.view,p.round,p.volley);if not model then T.tally_revealed=key(p);return end
  open={key=key(p),at=now(),model=model,step=0,dealt=0}
  if model.count_seconds>0 then open.area,open.cards=deal(model.hand);T.tally_area=open.area end
end
function T.tally_model()return open and open.model end
local function once(t,name)if t[name]then return false end;t[name]=true;return true end
local function count(t,age)
  local hand,model=t.model.hand,t.model
  while t.dealt<#t.cards and age>=.05+t.dealt*Q.deal_step do
    t.dealt=t.dealt+1;t.area:emplace(t.cards[t.dealt],nil,false);play_sound('card1',.85+.05*t.dealt,.6)
    if t.dealt==1 then
      kit.hand{handname=category(hand.category),level='',chips=hand.base_chips or 0,mult=hand.base_mult or 0,chip_total=0}
      local team=T.coop_slot_card and T.coop_slot_card();if team then kit.juice(team,.6,.5)end
    end
  end
  local steps=hand.steps or {}
  while t.step<#steps and age>=Q.deal_seconds+t.step*Q.count_step do
    t.step=t.step+1;local s=steps[t.step];local c=t.cards[s.card]
    if c and not c.REMOVED then
      local shown=s.xmult and s.xmult>1 and 'x_mult'or s.add_mult and s.add_mult>0 and 'mult'or 'chips'
      local amount=shown=='x_mult'and s.xmult or shown=='mult'and s.add_mult or s.add_chips or 0
      local play=G.play;G.play=t.area
      if amount~=0 then kit.status(c,shown,amount,.8+.07*t.step,nil,{instant=true})end
      G.play=play;kit.juice(c,.4,.3)
    end
    kit.hand{chips=s.chips,mult=s.mult}
  end
  local after_cards=age-Q.deal_seconds-#steps*Q.count_step
  if model.joker_seconds>0 and after_cards>=0 and after_cards<model.joker_seconds then
    -- Balatro draws a box with this mark above the played cards.
    if once(t,'jokers')then t.breakdown=joker_box(hand.jokers);t.breakdown.attention_text=true end
    local index=math.min(#hand.jokers,1+math.floor(after_cards/.2))
    if index~=t.joker_index then
      t.joker_index=index
      local j=hand.jokers[index]
      kit.hand{chips=j.chips,mult=j.mult}
    end
  elseif after_cards>=model.joker_seconds then clear_jokers(t)end
  if after_cards>=model.joker_seconds+.2 and once(t,'counted')then
    kit.hand{handname='',level='',chips=0,mult=0,chip_total=hand.score};play_sound('button',.9,.6)
  end
  if age>=model.count_seconds-.3 and once(t,'left')then t.area.T.x=G.ROOM.T.w+2 end
  if age>=model.count_seconds-.1 and once(t,'cleared')then kit.hand{chip_total=0}end
end
function T.tally_update()
  local t=open;if not t then return end
  local model=t.model;local age=now()-t.at
  if age<model.count_seconds then return count(t,age)end
  clear_table(t);age=age-model.count_seconds
  if model.bonus>0 or model.chain then
    if once(t,'bonus')then
      kit.hand{handname=model.chain and T.chain_name(model.chain)or T.loc('show_bonus'),level='',chips=model.bonus,mult=model.bonus>0 and 1 or 0,chip_total=0};play_sound('chips1',1.1,.7)
    end
    age=age-Q.bonus_seconds;if age<0 then return end
  end
  if once(t,'named')then kit.hand{handname=T.loc('tally_total'),level='',chips=0,mult=0,chip_total=0};play_sound('button',1,.6)end
  if age>=Q.name_seconds and once(t,'summed')then
    kit.hand{handname='',chip_total=model.total};play_sound('chips2',1,.9);G.ROOM.jiggle=G.ROOM.jiggle+.5
  end
  -- The same half-second drain as after a native hand.
  local drain=(age-Q.name_seconds-Q.hold_seconds)/Q.drain_seconds
  if drain>=0 then
    t.draining=math.min(1,drain)
    G.GAME.current_round.current_hand.chip_total=math.floor(model.total*(1-t.draining))
    if t.draining==1 then T.tally_revealed=t.key end
  end
end
