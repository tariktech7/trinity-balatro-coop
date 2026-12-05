return function(test)
local function setup()
  local c=assert(loadfile('Trinity/coop.lua'))();local sy=assert(loadfile('Trinity/synergy.lua'))()
  local game={STAGE=1,STAGES={RUN=1},STATE=2,STATES={SHOP=2},shop={},CONTROLLER={locked=false},SETTINGS={language='en-us'},GAME={trinity_solo_test=true,round=1,dollars=1000,pseudorandom={seed='test'},current_round={}}}
  local t={coop=c,sy=sy,active=function()return false end,ids=function()return {}end,members={}}
  local events={};local env=setmetatable({TRINITY=t,G=game,SMODS={calculate_context=function(x)events[#events+1]=x end},ease_dollars=function(x)game.GAME.dollars=game.GAME.dollars+x end,save_run=function()end},{__index=_G})
  local chunk=assert(loadfile('Trinity/coop_solo.lua'));setfenv(chunk,env);chunk()
  t.coop_slot_update=function()local co=t.coop_view().coop;t.coop_slot={cards=co.owned and {{key=co.owned.key}}or {}}end
  t.coop_slot_card=function()local slot=t.coop_slot;return slot and slot.cards and slot.cards[1] end
  local function vote(action)local s=t.coop_solo_state();return t.coop_solo_request('coop_vote',{round=s.round,revision=s.coop.revision,action=action})end
  return t,game,vote,events
end
test('local content-test offer persists across shops and normal rerolls',function()
  local t,g=setup();local s=t.coop_solo_state();local offer=s.coop.offer
  g.STATE=3;assert(t.coop_view().coop.offer.key==offer.key);g.STATE=2;g.GAME.round=2
  assert(t.coop_solo_state().coop.offer==offer and not t.host and not t.authority and not next(t.members))
  assert(#t.coop_ids()==1 and t.coop_view().solo_test)
end)
test('local content-test purchase reroll sale use one real wallet and consume the run purchase',function()
  local t,g,vote,events=setup();assert(vote('reroll'));assert(g.GAME.dollars==900)
  local share=t.coop_view().coop.offer.share;assert(vote('buy'));assert(g.GAME.dollars==900-share)
  assert(vote('sell'));assert(g.GAME.dollars==900-share+math.floor(share/2))
  assert(not vote('buy')and not vote('reroll'));assert(t.coop_view().coop.spent and not t.coop_view().coop.offer)
  assert(#events==3 and events[1].reroll_shop and events[2].buying_card and events[3].selling_card)
end)
test('local content test cannot bypass funds or create a fake teammate effect',function()
  local t,g,vote=setup();g.GAME.dollars=0;assert(not vote('buy'));assert(t.coop_view().coop.offer)
  assert(not t.coop_solo_request('coop_activate',{}));assert(not next(t.members))
end)
test('new local content test receives a fresh purchase and ordinary Solo gets no offer',function()
  local t,g,vote=setup();assert(vote('buy'));assert(t.coop_view().coop.spent)
  g.GAME={trinity_solo_test=true,round=1,dollars=1000,pseudorandom={seed='new'},current_round={}}
  assert(not t.coop_view().coop.spent and t.coop_view().coop.offer)
  g.GAME.trinity_solo_test=nil;assert(not t.coop_solo_state()and not t.coop_view())
end)
end
