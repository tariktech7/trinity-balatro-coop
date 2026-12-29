return function(test)
local function fixture()
  local t={run_id='fixture'}
  local G={GAME={dollars=91,round_resets={ante=2},pseudorandom={seed='real'},
    current_scoring_calculation={func=function(_,chips,mult)return chips*mult end}},
    P_CENTERS={},SETTINGS={language='en-us'},jokers={cards={{ability={mult=99}}}},deck={cards={}},
    E_MANAGER={add_event=function()error('queued a real event')end}}
  local SMODS={Scoring_Parameters={},context_stack={},post_prob={}}
  local env=setmetatable({TRINITY=t,G=G,SMODS=SMODS,Card={},hand_chips=100,mult=9,
    love={math={random=function()error('real RNG')end}},copy_table=assert(loadfile('Trinity/coop.lua'))().copy,
    find_joker=function()return {}end,evaluate_poker_hand=function(cards)assert(cards[1].unique_val==.25);return {Pair={cards}}end},{__index=_G})
  SMODS.Scoring_Parameters.chips={current=100,calculation_keys={'chip_mod','chips'},
    calc_effect=function(self,_,_,_,n)self.current=self.current+n;env.hand_chips=self.current end}
  SMODS.Scoring_Parameters.mult={current=9,calculation_keys={'mult_mod','mult','x_mult','Xmult_mod'},
    calc_effect=function(self,_,_,key,n)
      if key=='x_mult' or key=='Xmult_mod'then self.current=self.current*n else self.current=self.current+n end
      env.mult=self.current
    end}
  function env.Card:calculate_joker(ctx)return self.config.center:calculate(self,ctx)end
  function env.Card:calculate_edition(ctx)
    if ctx.pre_joker then return {chips=self.edition.chips}end
    if ctx.post_joker then return {x_mult=self.edition.x_mult}end
  end
  G.P_CENTERS.e_foil={config={chips=50}};G.P_CENTERS.e_polychrome={config={x_mult=1.5}}
  local w={round=1,volley=1,best_cards={{unique_val=.25},{unique_val=.5}},jokers={},best_values={},
    random={getState=function()return 'initial'end,setState=function(_,s)assert(s=='initial')end},
    best={base_chips=10,base_mult=2,category='Pair',steps={{card=1},{card=2}}}}
  for i=1,2 do w.best_values[i]={chips=7,mult=0,xmult=1,repeats=1,edition={}}end
  local function add(key,calc,edition)
    G.P_CENTERS[key]={key=key,set='Joker',config={},name=key,calculate=calc}
    local i=#w.jokers+1
    w.jokers[i]={seat=math.ceil(i/2),owner={money=i*10,hands=3,discards=1,deck=i*5,size=52,start=52},
      joker={key=key,edition=edition,values={}}}
  end
  setfenv(assert(loadfile('Trinity/handshake.lua')),env)()
  local function run()
    local co=coroutine.create(function()t.score_handshake_jokers(w)end)
    local ticks=0
    repeat
      local ok,err=coroutine.resume(co);assert(ok,err)
      ticks=ticks+1;assert(ticks<200)
      assert(env.G==G and env.SMODS==SMODS and env.hand_chips==100 and env.mult==9)
      assert(G.GAME.dollars==91 and G.GAME.pseudorandom.seed=='real' and G.jokers.cards[1].ability.mult==99)
      assert(SMODS.Scoring_Parameters.mult.current==9 and #SMODS.post_prob==0 and #SMODS.context_stack==0)
    until coroutine.status(co)=='dead'
    return w.best
  end
  return add,run,env,w
end
test('Handshake uses native card, retrigger, edition and Joker callbacks in stable order',function()
  local add,run,env=fixture()
  add('j_first',function(_,card,c)
    if c.individual then assert(c.cardarea==env.G.play);return {mult=2}end
    if c.joker_main then assert(c.poker_hands.Pair[1]==c.full_hand);return {mult_mod=4}end
  end,'foil')
  add('j_second',function(_,card,c)
    if c.repetition and c.other_card==c.scoring_hand[1]then return {repetitions=1}end
    if c.joker_main then return {Xmult_mod=2}end
  end,'polychrome')
  add('j_third',function(_,card,c)
    if c.joker_main then return {chip_mod=env.G.GAME.dollars+#env.G.deck.cards,mult_mod=3}end
  end)
  local result=run()
  assert(result.chips==126 and result.mult==39 and result.score==4914)
  assert(#result.jokers==3 and result.jokers[1].add_mult==10 and result.jokers[1].add_chips==50)
  assert(result.jokers[2].add_chips==7 and result.jokers[2].xmult==3 and result.jokers[3].seat==2)
end)
test('Handshake isolates native before growth and suit effects, even across a failed pass',function()
  local add,run,env,w=fixture()
  add('j_broken',function(_,card,c)
    if c.before then c.full_hand[1].debuff=true end
    if c.joker_main then error('retry')end
  end)
  add('j_scaling',function(_,card,c)
    if c.before then card.ability.mult=card.ability.mult+2 end
    if c.individual and card.ability.effect=='Suit Mult' then return {mult=3}end
    if c.joker_main then return {mult_mod=card.ability.mult}end
  end)
  env.G.P_CENTERS.j_scaling.effect='Suit Mult'
  w.jokers[2].joker.values.mult=4
  local result=run()
  assert(result.chips==24 and result.mult==14 and result.jokers[1].add_mult==12)
  assert(not w.best_cards[1].debuff and w.jokers[2].joker.values.mult==4)
end)
test('Handshake skips a failing Blueprint target without dropping Blueprint itself',function()
  local add,run,env=fixture()
  add('j_blueprint',function(_,card,c)
    if c.joker_main then return env.G.jokers.cards[2]:calculate_joker(c)end
  end)
  add('j_broken',function(_,card,c)if c.joker_main then error('broken copy target')end end)
  add('j_good',function(_,card,c)if c.joker_main then return {mult_mod=4}end end)
  local result=run()
  assert(#result.jokers==2 and result.jokers[1].key=='j_blueprint' and result.score==240)
end)
test('Handshake keeps owner counters private and never treats the hidden hand as all black',function()
  local add,run,env,w=fixture()
  add('j_blackboard',function()return {Xmult_mod=3}end,'foil')
  add('j_counter',function(_,card,c)
    if c.joker_main then
      local game=env.G.GAME
      local hand=game.hands[c.scoring_name]
      assert(hand.played==7 and hand.played_this_round==2 and #env.G.hand.cards==0)
      assert(game.consumeable_usage_total.tarot==5 and game.current_round.ancient_card.suit=='Clubs')
      return {mult_mod=hand.played}
    end
  end)
  local owner=w.jokers[2].owner
  owner.history={Pair={played=6,played_this_round=1}};owner.tarot=5;owner.ancient_suit='Clubs'
  local result=run()
  assert(result.score==666 and owner.history.Pair.played==6 and result.jokers[1].xmult==1)
  assert(not result.jokers[2].owner and not result.jokers[2].history)
end)
test('Handshake rolls back a throwing Joker, restores globals between slices and continues',function()
  local add,run,env,w=fixture()
  local state,leaks=0,0
  local function real_effect()leaks=leaks+1 end
  env.create_card=real_effect;env.copy_card=real_effect;env.ease_dollars=real_effect
  env.SMODS.destroy_cards=real_effect;env.SMODS.create_card=real_effect
  local real_random=env.love.math.random
  env.math=setmetatable({random=function()state=state+1;return state end},{__index=math})
  w.random={getState=function()return state end,setState=function(_,s)state=s end}
  add('j_bad',function(_,card,c)
    if c.individual then return {chips=1000}end
    if c.joker_main then
      env.G.GAME.dollars=-1;env.G.GAME.pseudorandom.seed='wrong'
      env.ease_dollars(999);env.create_card();env.copy_card();env.SMODS.create_card();env.SMODS.destroy_cards(card)
      env.love.math.random()
      env.G.jokers.cards[1].ability.mult=0;env.G.E_MANAGER:add_event({})
      env.SMODS.context_stack[1]={};env.SMODS.post_prob[1]={}
      error('broken Joker')
    end
  end,'foil')
  add('j_good',function(_,card,c)if c.joker_main then return {mult_mod=4,func=function()error('effect callback')end}end end)
  local result=run()
  assert(leaks==0 and state==0 and env.love.math.random==real_random)
  assert(env.create_card==real_effect and env.copy_card==real_effect and env.ease_dollars==real_effect)
  assert(result.score==144 and #result.jokers==1 and result.jokers[1].key=='j_good')
end)
end
