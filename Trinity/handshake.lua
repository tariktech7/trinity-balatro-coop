-- Score only the winning combination. No Card constructor, load, add_to_deck
-- or UI registration is needed for a Joker to run its native calculations.
local T=TRINITY
local function noop()end
local function empty()return {}end
-- Do not retain CardArea, render objects or changes made by a failed pass.
local function played_copy(c,area)
  return setmetatable({config={center=c.config and c.config.center,card_key=c.config and c.config.card_key},
    base=copy_table(c.base),ability=copy_table(c.ability),edition=copy_table(c.edition),seal=c.seal,
    ID=c.ID,sort_id=c.sort_id,unique_val=c.unique_val,debuff=c.debuff,facing=c.facing,lucky_trigger=c.lucky_trigger,
    area=area,trinity_borrowed=true,juice_up=noop,set_ability=noop},{__index=Card})
end
local function placeholders(n)
  local cards={}
  for i=1,n or 0 do cards[i]=false end
  return cards
end
local function virtual_joker(entry,index,job)
  local snapshot=entry.joker
  local center=assert(G.P_CENTERS[snapshot.key])
  assert(center.set=='Joker' and not center.key:match('^j_trinity_'))
  local config=center.config
  local ability={name=center.name,effect=center.effect,set='Joker',type=config.type or '',mult=config.mult or 0,
    x_mult=config.Xmult or 1,t_mult=config.t_mult or 0,t_chips=config.t_chips or 0,
    extra=copy_table(config.extra)}
  for key,value in pairs(snapshot.values)do
    if key=='extra' and type(value)=='table' then
      if type(ability.extra)=='table' then
        for field,n in pairs(value)do if type(ability.extra[field])=='number' then ability.extra[field]=n end end
      end
    else ability[key]=value end
  end
  local card=setmetatable({config={center=center,center_key=center.key},ability=ability,
    facing='front',area=G.jokers,sort_id=-index,ID=-index,juice_up=noop,trinity_borrowed=true},{__index=Card})
  -- No held cards are shared. An empty table would make Blackboard
  -- succeed unconditionally, even when copied by Blueprint.
  if snapshot.key=='j_blackboard' then card.calculate_joker=noop
  else
    -- Blueprint and Brainstorm call their target directly. Preserve the
    -- failing target's index on exceptions so the copier survives a retry.
    function card:calculate_joker(context)
      local previous=job.current;job.current=index
      local effect,post=Card.calculate_joker(self,context)
      job.current=previous
      return effect,post
    end
  end
  if snapshot.edition then
    local key='e_'..snapshot.edition
    card.edition=copy_table(assert(G.P_CENTERS[key]).config)
    card.edition.key=key;card.edition[snapshot.edition]=true
  end
  return card
end

-- A slice runs between two yields of the search worker. Restore even nil
-- globals before returning to the game, including on an exception in a Joker.
local function resume_score(job)
  local real_game,real_mods=G,SMODS
  local old_chips,old_mult=hand_chips,mult
  local hand_text,status,money,juice=update_hand_text,card_eval_status_text,ease_dollars,juice_card_until
  local create,duplicate=create_card,copy_card
  local random,seed=love.math.random,love.math.setRandomSeed
  G,SMODS=job.world,job.mods
  hand_chips,mult=job.chips,job.mult
  update_hand_text,card_eval_status_text,ease_dollars,juice_card_until=noop,noop,noop,noop
  create_card,copy_card=noop,noop
  love.math.random,love.math.setRandomSeed=math.random,math.randomseed
  local ok,err=coroutine.resume(job.thread)
  job.chips,job.mult=hand_chips,mult
  love.math.random,love.math.setRandomSeed=random,seed
  create_card,copy_card=create,duplicate
  update_hand_text,card_eval_status_text,ease_dollars,juice_card_until=hand_text,status,money,juice
  hand_chips,mult=old_chips,old_mult
  G,SMODS=real_game,real_mods
  return ok,err
end

local function new_job(w)
  local game={dollars=0,dollar_buffer=0,consumeable_buffer=0,modifiers={},blind={},
    current_round={},hands={},probabilities={normal=1},round_resets={ante=G.GAME.round_resets.ante},
    pseudorandom={seed=tostring(T.run_id)..':handshake:'..w.round..':'..w.volley}}
  -- Keep only static registries from the real game. No live inventory, events,
  -- held cards, profile or object lists are reachable through this table.
  local world={GAME=game,C=G.C,P_CENTERS=G.P_CENTERS,P_SEALS=G.P_SEALS,handlist=G.handlist,
    localization=G.localization,LANG=G.LANG,SETTINGS={language=G.SETTINGS.language,paused=false},
    TIMERS={REAL=0,TOTAL=0},contexts={},ARGS={},E_MANAGER={add_event=noop},I={},
    jokers={cards={},config={card_limit=5}},play={cards={}},hand={cards={}},
    deck={cards={}},playing_cards={},consumeables={cards={},config={card_limit=0}},vouchers={cards={}}}
  local params={}
  for _,key in ipairs({'chips','mult'})do
    params[key]=setmetatable({current=w.best['base_'..key]},{__index=SMODS.Scoring_Parameters[key]})
  end
  local mods=setmetatable({Scoring_Parameters=params,Calculation_Controls={chips=true,mult=true},
    context_stack={},post_prob={},calculate_context=empty,calculate_effect=noop,
    create_card=noop,add_card=noop,destroy_cards=noop,
    optional_features={cardareas={}},get_card_areas=function()return {world.jokers}end},
    {__index=SMODS})
  return {world=world,mods=mods,chips=w.best.base_chips,mult=w.best.base_mult,rows={},steps={}}
end

local function valid(n)return type(n)=='number' and n>=0 and n<math.huge end
-- Native scoring parameters apply the numeric effects, including XMult. Never
-- execute callbacks, money, removal or creation requests in the returned table.
local function apply(effect,row)
  if type(effect)~='table'then return end
  for _,field in ipairs({'chips','mult'})do
    local param=SMODS.Scoring_Parameters[field]
    for _,key in ipairs(param.calculation_keys)do
      local n=effect[key]
      if n~=nil then
        assert(type(n)=='number' and math.abs(n)<math.huge)
        local before=param.current
        param:calc_effect({remove_default_message=true},nil,key,n)
        assert(valid(param.current) and valid(hand_chips*mult))
        if row and before~=param.current then
          if field=='chips'then row.add_chips=row.add_chips+param.current-before
          elseif key=='mult' or key=='mult_mod' or key=='h_mult'then row.add_mult=row.add_mult+param.current-before
          else row.xmult=row.xmult*n end
        end
      end
    end
  end
end

local function score(w,job,skipped)
  local hand=w.best
  local full=G.play.cards
  for i,c in ipairs(w.best_cards)do full[i]=played_copy(c,G.play)end
  local poker=evaluate_poker_hand(full)
  local jokers=G.jokers.cards
  local entries={}
  for i,entry in ipairs(w.jokers)do
    if not skipped[i]then
      job.current=i
      local card=virtual_joker(entry,i,job)
      jokers[#jokers+1]=card
      local owner=entry.owner
      local history=copy_table(owner.history or {})
      local h=history[hand.category] or {played=0,played_this_round=0}
      h.played=h.played+1;h.played_this_round=h.played_this_round+1
      history[hand.category]=h
      entries[card]={index=i,owner=owner,history=history,deck=placeholders(owner.deck),playing=placeholders(owner.size),
        row={key=entry.joker.key,seat=entry.seat,add_chips=0,add_mult=0,xmult=1}}
    end
  end
  job.current=nil
  G.jokers.config.card_limit=math.max(5,#jokers)
  -- SMODS normally gets these modifiers via add_to_deck and a global
  -- context broadcast. Only selected Oops copies participate here.
  SMODS.get_probability_vars=function(trigger,num,denom,identifier,from_roll,no_mod)
    if not no_mod then
      for _,j in ipairs(jokers)do
        if j.config.center_key=='j_oops' then
          local effect=j:calculate_joker{mod_probability=true,numerator=num,denominator=denom}
          if effect then num=effect.numerator or num end
        end
      end
    end
    return num,denom
  end
  local scoring,positions={},{}
  local included={}
  for _,step in ipairs(hand.steps)do included[step.card]=true end
  local splash=next(find_joker('Splash'))
  for i,c in ipairs(full)do
    if included[i] or splash then
      scoring[#scoring+1]=c;positions[c]=i
    end
  end
  local function evaluate(card,context)
    local e=entries[card];job.current=e.index
    local owner=e.owner
    G.GAME.dollars=owner.money;G.GAME.dollar_buffer=0
    G.GAME.current_round={hands_left=owner.hands,discards_left=owner.discards,
      idol_card={id=owner.idol_id,suit=owner.idol_suit},ancient_card={suit=owner.ancient_suit}}
    G.GAME.hands_played=owner.played or 0
    G.GAME.hands=e.history
    G.GAME.consumeable_usage_total={tarot=owner.tarot or 0}
    G.deck.cards=e.deck;G.playing_cards=e.playing;G.GAME.starting_deck_size=owner.start
    context.full_hand=full;context.scoring_hand=scoring
    context.scoring_name=hand.category;context.poker_hands=poker
    local effect
    if context.edition then effect=card:calculate_edition(context)
    else effect=card:calculate_joker(context)end
    if context.repetition then
      local n=type(effect)=='table' and effect.repetitions or 0
      assert(valid(n) and n%1==0 and n<=8)
      return n
    end
    apply(effect,e.row)
  end

  -- Native growth (e.g. Spare Trousers) belongs to this pass alone.
  for _,j in ipairs(jokers)do evaluate(j,{cardarea=G.jokers,before=true})end
  coroutine.yield()

  -- A red seal and each Joker retrigger repeat both the card and the
  -- individual native callbacks. Keep the display bounded to one step per card.
  for _,c in ipairs(scoring)do
    if not c.debuff then
      local pos=positions[c]
      local v=w.best_values[pos]
      local repeats={}
      for i=1,v.repeats do repeats[i]=false end
      for _,j in ipairs(jokers)do
        local n=evaluate(j,{cardarea=G.play,other_card=c,repetition=true})
        for i=1,n do repeats[#repeats+1]=j end
      end
      for i,source in ipairs(repeats)do
        job.current=source and entries[source].index or nil
        local row=source and entries[source].row or nil
        apply({chips=v.chips,mult=v.mult,x_mult=math.max(1,v.xmult or 1)},row)
        apply(v.edition,row)
        for _,j in ipairs(jokers)do
          evaluate(j,{cardarea=G.play,other_card=c,individual=true,retrigger_card=i>1 or nil})
        end
        coroutine.yield()
      end
      job.steps[#job.steps+1]={card=pos,chips=hand_chips,mult=mult,add_chips=v.chips+(v.edition.chips or 0),
        add_mult=v.mult+(v.edition.mult or 0),xmult=math.max(1,v.xmult or 1)*(v.edition.x_mult or 1)}
    end
  end
  for _,j in ipairs(jokers)do
    if j.edition then evaluate(j,{cardarea=G.jokers,edition=true,pre_joker=true})end
    evaluate(j,{cardarea=G.jokers,joker_main=true})
    for _,other in ipairs(jokers)do evaluate(other,{other_joker=j,other_main=j})end
    if j.edition then evaluate(j,{cardarea=G.jokers,edition=true,post_joker=true})end
    local row=entries[j].row
    row.chips=hand_chips;row.mult=mult
    job.rows[#job.rows+1]=row
    coroutine.yield()
  end
  job.current=nil
end

function T.score_handshake_jokers(w)
  local skipped={}
  local rng_state=w.random:getState()
  while true do
    local job=new_job(w)
    job.thread=coroutine.create(function()score(w,job,skipped)end)
    local ok,err
    repeat
      coroutine.yield()
      ok,err=resume_score(job)
    until not ok or coroutine.status(job.thread)=='dead'
    if ok then
      local total=math.floor(G.GAME.current_scoring_calculation:func(job.chips,job.mult))
      if valid(total)then
        w.best.score=total;w.best.chips=job.chips;w.best.mult=job.mult
        w.best.steps=job.steps;w.best.jokers=job.rows
      end
      return
    end
    -- Discard the whole partial pass (including earlier per-card triggers),
    -- then replay the winner without the failing Joker. At most eight retries.
    if not job.current or skipped[job.current]then
      if T.debug then T.debug('Handshake kept the card score: %s',tostring(err))end
      return
    end
    skipped[job.current]=true
    w.random:setState(rng_state)
    if T.debug then T.debug('Handshake skipped %s: %s',w.jokers[job.current].joker.key,tostring(err))end
  end
end
