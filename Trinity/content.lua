local T=TRINITY
SMODS.Atlas{key='regular_jokers',path='regular_jokers.png',px=71,py=95}
T.catalog={};for i,d in ipairs(T.sy.jokers) do T.catalog[i]={d.key,d.rarity,d.cost} end
function T.content_enabled() return T.solo_content or T.active() and T.options and T.options.mode=='trinity' end
function T.jokers_enabled() return T.solo_content or T.active() end
-- Live card text: what the team Joker is worth right now.
local function team_state(card)
  local v=T.active() and T.view
  if not v or not v.team or not card or not card.sort_id then return nil end
  return v,v.team.gain[tostring(T.me)..':'..tostring(card.sort_id)] or 0
end
function T.joker_vars(d,card)
  local v,gain=team_state(card);local k=d.key
  if k=='snowball' then return {d.step,gain or 0}
  elseif k=='golden_thread' then return {d.xmult+(gain or 0),d.step}
  elseif k=='jackpot' then return {d.step,d.per,d.cap,v and T.sy.jackpot_mult(d,v) or 0}
  elseif k=='third_act' then return {d.xmult,d.every,d.every-(v and v.team.groups or 0)%d.every}
  elseif k=='team_clover' then return {d.odds,d.xmult}
  elseif k=='clean_sweep' then return {d.money,d.groups} end
  return {d.mult or d.chips or d.xmult or d.money or d.reroll or d.discard or d.hand}
end
for _,d in ipairs(T.sy.jokers) do
  SMODS.Joker({key=d.key,rarity=d.rarity,cost=d.cost,config={extra={}},
    atlas='regular_jokers',pos={x=(d.art-1)%6,y=math.floor((d.art-1)/6)},
    discovered=true,unlocked=true,blueprint_compat=false,
    loc_vars=function(self,info,card) return {vars=T.joker_vars(d,card)} end,
    in_pool=function() return T.jokers_enabled() end})
end
function T.metadata()
  local m={money=G.GAME.dollars,discards=G.GAME.current_round.discards_left,jokers={},ack_mail={},items={},pack_items={},
    free_slots=math.max(0,G.consumeables.config.card_limit-#G.consumeables.cards)}
  m.ante_vouchers=G.GAME.trinity_ante
  local p=T.view and T.view.players[T.me]
  for _,entry in ipairs(p and p.mail or {}) do
    if G.GAME.trinity_mail and G.GAME.trinity_mail[entry.id] and #m.ack_mail<256 then m.ack_mail[#m.ack_mail+1]=entry.id end
  end
  for _,c in ipairs(G.jokers.cards) do
    if not c.debuff then m.jokers[#m.jokers+1]={key=c.config.center.key,uid=tostring(c.sort_id)} end
  end
  for _,which in ipairs({{'items',G.consumeables},{'pack_items',G.pack_cards}}) do
    for _,c in ipairs(which[2] and which[2].cards or {}) do
      local set=c.ability.set
      if set=='Tarot' or set=='Planet' or set=='Spectral' then
        m[which[1]][#m[which[1]]+1]={key=c.config.center.key,uid=tostring(c.sort_id),set=set,edition=c.edition}
      end
    end
  end
  return m
end
function T.resource_pending()
  if not T.active() then return false end
  if T.view and T.view.presentation then return true end
  local p=T.view and T.view.players[T.me]
  if T.waiting_offer or T.waiting_transfer or p and p.offering then return true end
  for _,m in ipairs(p and p.mail or {}) do
    if T.mail_eligible(m) and not (G.GAME.trinity_mail and G.GAME.trinity_mail[m.id]) then return true end
  end
  return false
end
function T.mail_eligible(m)
  if m.when~='clear' then return true end
  return T.view and (m.round<T.view.round or (T.view.phase~='BLIND_ACTIVE' and T.view.phase~='DEFEAT'))
    and (G.STATE==G.STATES.SHOP or G.STATE==G.STATES.BLIND_SELECT)
end
function T.apply_mail()
  if not T.active() or T.pending_action or G.CONTROLLER.locked then return end
  local p=T.view and T.view.players[T.me];if not p then return end
  G.GAME.trinity_mail=G.GAME.trinity_mail or {}
  for _,m in ipairs(p.mail or {}) do
    local clear=T.mail_eligible(m)
    if not G.GAME.trinity_mail[m.id] and clear then
      if m.kind=='money' then ease_dollars(m.amount,true)
      elseif m.kind=='hand' then ease_hands_played(m.amount)
      elseif m.kind=='ante' then
        local r=G.GAME.round_resets;ease_ante(-m.amount);r.blind_ante=(r.blind_ante or r.ante)-m.amount
      elseif m.kind=='discard' and G.GAME.blind.in_blind then ease_discard(m.amount)
      elseif m.kind=='reroll' then G.GAME.current_round.free_rerolls=(G.GAME.current_round.free_rerolls or 0)+m.amount;calculate_reroll_cost(true)
      elseif m.kind=='remove_card' then
        local found=false
        for _,area in ipairs({G.consumeables,G.pack_cards or {cards={}}}) do for _,c in ipairs(area.cards) do
          if tostring(c.sort_id)==m.card.uid then T.motion.depart(c,m.with);c:remove_from_deck();c:remove();found=true;break end
        end end
        if not found then T.error('Transfer recovery: source card is missing');return end
      elseif m.kind=='receive_card' then
        local center=G.P_CENTERS[m.card.key]
        if not center or center.set~=m.card.set or #G.consumeables.cards>=G.consumeables.config.card_limit and not (m.card.edition and m.card.edition.negative) then
          T.error('Transfer waiting: recipient needs an eligible consumable slot');return
        end
        local c=create_card(m.card.set,G.consumeables,nil,nil,nil,nil,m.card.key,'trinity_transfer')
        if m.card.edition and next(m.card.edition) then c:set_edition(m.card.edition,true) end
        T.motion.arrive(c,m.with);c:add_to_deck();G.consumeables:emplace(c)
      end
      G.GAME.trinity_mail[m.id]=true
    end
  end
end
T.mod.calculate=function(self,context)
  if T.active() and T.view and T.view.bones_saved and context.end_of_round and context.game_over and context.main_eval
    and #SMODS.find_card('j_mr_bones')==0 then
    return {message=localize('k_saved_ex'),saved='ph_mr_bones',colour=G.C.RED}
  end
  if context.buying_card or context.open_booster then T.clear_shop_tax(context.card) end
  if not T.jokers_enabled() or not T.native_mods then return end
  local mods=T.native_mods
  -- Team bonuses belong on the played hand, where every player can see them.
  local hand=context.full_hand or {};local card=hand[math.ceil(#hand/2)]
  if context.main_scoring and not T.native_mods_used then
    T.native_mods_used=true
    for _,source in ipairs(mods.sources or {}) do if source.owner==T.me then
      for _,c in ipairs(G.jokers.cards) do if tostring(c.sort_id)==source.uid then c:juice_up(.5,.4) end end
    end end
    if (mods.chips or 0)~=0 or (mods.mult or 0)~=0 then
      return {chips=mods.chips or 0,mult=mods.mult or 0,message='trinity_coop_entry',message_card=card}
    end
  elseif context.final_scoring_step and not T.native_xmult_used then
    -- After every personal Joker, so X Mult multiplies the finished hand.
    T.native_xmult_used=true
    local effect=(mods.xmult or 1)>1 and {xmult=mods.xmult,message_card=card}or nil
    for _,c in ipairs(mods.chain or {})do
      if c.mult then effect={mult=c.mult,mult_message={message='trinity_chain:'..c.name..':+'..c.mult,colour=G.C.MULT,sound='multhit1'},message_card=card,extra=effect}end
      if c.xmult then effect={xmult=c.xmult,xmult_message={message='trinity_chain:'..c.name..':X'..c.xmult,colour=G.C.MULT,sound='multhit2',volume=.7},message_card=card,extra=effect}end
    end
    return effect
  end
end
