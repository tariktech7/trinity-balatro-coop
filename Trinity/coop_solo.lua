-- The actual local content test uses one real wallet, never a simulated teammate.
local T=TRINITY
local C=T.coop
local id='local-content-test'
local ids={id}
function T.coop_solo_state()
  if T.active()or not G.GAME or not G.GAME.trinity_solo_test or G.STAGE~=G.STAGES.RUN then return end
  local s=G.GAME.trinity_solo_coop
  if not s then
    s={run='content-test:'..tostring(G.GAME.pseudorandom.seed),round=G.GAME.round,seq=0,effect_serial=0,players={[id]={money=0,mail={},played=0}}}
    C.new(s);G.GAME.trinity_solo_coop=s
  end
  if s.round~=G.GAME.round then s.round=G.GAME.round;C.open(s);s.seq=s.seq+1 end
  s.phase=G.STATE==G.STATES.SHOP and 'SHOPS'or 'BLIND_ACTIVE'
  local p=s.players[id];p.money=G.GAME.dollars;p.in_shop=G.STATE==G.STATES.SHOP and G.shop~=nil
  p.coop_safe=not G.CONTROLLER.locked and p.in_shop
  return s
end
function T.coop_view()
  local s=T.coop_solo_state()
  if not s then return T.view end
  local p=s.players[id]
  if not T.solo_coop_view or T.solo_coop_view.ledger~=s or T.solo_coop_view.seq~=s.seq or T.solo_coop_view.phase~=s.phase or T.solo_coop_view.money~=p.money then
    T.solo_coop_view={ledger=s,seq=s.seq,phase=s.phase,money=p.money,players=s.players,coop=C.view(s,id),solo_test=true}
  end
  return T.solo_coop_view
end
function T.coop_ids()return T.coop_solo_state()and ids or T.ids()end
function T.coop_me()return T.coop_solo_state()and id or T.me end
function T.coop_member(who)
  if T.coop_solo_state()then return {name=T.loc('coop_solo_name')}end
  return T.members[who]
end
function T.coop_solo_request(kind,m)
  local s=T.coop_solo_state();if not s then return end
  if kind~='coop_vote'then return nil,'This effect needs a real teammate; the local test does not create one' end
  local previous=T.coop_slot and T.coop_slot.cards and T.coop_slot.cards[1]
  local ok,err=C.vote(s,id,m,true,T.sy.mail);if not ok then return nil,err end
  for _,mail in ipairs(s.players[id].mail)do
    G.GAME.trinity_mail=G.GAME.trinity_mail or {}
    if not G.GAME.trinity_mail[mail.id]then
      ease_dollars(mail.amount,true);G.GAME.trinity_mail[mail.id]=true
      if mail.coop_action=='buy'then
        T.coop_slot_update()
        local bought=T.coop_slot and T.coop_slot.cards and T.coop_slot.cards[1]
        if bought then
          G.GAME.current_round.jokers_purchased=(G.GAME.current_round.jokers_purchased or 0)+1
          SMODS.calculate_context{buying_card=true,card=bought}
        end
      elseif mail.coop_action=='sell'and previous then SMODS.calculate_context{selling_card=true,card=previous}
      elseif mail.coop_action=='reroll'then SMODS.calculate_context{reroll_shop=true,cost=-mail.amount}end
    end
    C.metadata(s,id,{ack_mail={mail.id}})
  end
  s.players[id].mail={};T.coop_slot_update();save_run();return true
end
