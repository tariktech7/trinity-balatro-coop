local T=TRINITY
local json=require('json')
function T.active() return T.in_run and G.STAGE==G.STAGES.RUN and T.host~=nil end
local function round() return G.GAME.round end
local function count() local n=0;for _ in pairs(T.members) do n=n+1 end;return n end
local function safe()
  return not (T.view and T.view.presentation) and not T.pending_action and not T.local_scoring and G.STATE==G.STATES.SELECTING_HAND
    and not G.CONTROLLER.locked
end
local refs={}
-- Vanilla marks Play, Discard, Select, Skip and the buy/sell buttons one_press:
-- the click disables the UIElement before its callback runs and only a rebuilt
-- UI frees it again. Whenever co-op answers a click without that native rebuild,
-- the button has to be armed again or it stays dead for the rest of the screen.
local function rearm(e) if type(e)=='table' then e.disable_button=nil end end
T.rearm_button=rearm
-- A locked selection can be taken back until the whole group is released.
function T.can_withdraw()
  local p,v=T.pending_action,T.view
  return p~=nil and p.stage=='begin' and not p.withdraw and not T.granted and v~=nil and not v.presentation
    and not (v.hand_barrier and v.hand_barrier.active) and T.connected()
end
refs.blind_amount=get_blind_amount
function get_blind_amount(ante,...)
  local amount=refs.blind_amount(ante,...)
  if T.active() then return T.scaling.amount(amount,count(),ante,T.options and T.options.mode) end
  return amount
end
refs.shuffle=CardArea.shuffle
function CardArea:shuffle(seed)
  if T.active() and self==G.deck then seed=(seed or 'shuffle')..'_trinity_'..T.me end
  return refs.shuffle(self,seed)
end
function T.capture_score(value,chips,mult)
  if SMODS.get_scoring_parameter then
    chips=SMODS.get_scoring_parameter('chips')
    mult=SMODS.get_scoring_parameter('mult')
  end
  if T.active() and T.local_scoring then
    T.resolved_native_score=value
    T.resolved_native_details={chips=type(chips)=='number' and chips>=0 and chips<math.huge and chips or nil,
      mult=type(mult)=='number' and mult>=0 and mult<math.huge and mult or nil}
  end
  if T.qa then T.qa.last_native_score=value;T.qa.last_native_details={chips=chips,mult=mult} end
  if T.active() and T.local_scoring then return 0 end -- the shared ledger applies the captured value
  return value
end
refs.set_blind=Blind.set_blind
function Blind:set_blind(blind,reset,silent)
  refs.set_blind(self,blind,reset,silent)
  if T.active() and blind and not reset and not T.loading_resume and type(self.chips)=='number' and self.chips>0 then
    -- get_blind_amount scales both the native selection preview and actual Blind.
    T.native_target=self.chips;T.entered_round=nil;T.ended_round=nil;T.round_exit_latch=nil;T.pending_action=nil;T.local_scoring=false
    if T.is_host() then T.A.open(T.authority,round(),self.chips,G.GAME.round_resets.ante,blind.key);T.choice=nil;T.publish() end
  end
end
-- What the own game already displays for the selection: the host compares these
-- names for team Jokers such as Copycats and never evaluates cards itself.
local function hand_plan()
  local info=G.FUNCS.get_poker_hand_info
  if not info then return nil end
  local ok,category=pcall(info,G.hand.highlighted)
  return {category=ok and type(category)=='string' and category~='NULL' and category or nil,cards=#G.hand.highlighted}
end
-- The local content test has no host, so the own seat evaluates its Jokers alone.
function T.solo_team_state()
  local jokers={}
  for _,c in ipairs(G.jokers and G.jokers.cards or {}) do if not c.debuff then jokers[#jokers+1]={key=c.config.center.key,uid=tostring(c.sort_id)} end end
  local played=G.GAME.current_round.hands_played or 0
  return {run='solo',round=round(),boss=G.GAME.blind and G.GAME.blind.config.blind.key,hand_groups=played+1,team={gain={},groups=G.GAME.hands_played or 0},
    players={[T.me or 'solo']={jokers=jokers,money=G.GAME.dollars,hands=G.GAME.current_round.hands_left-1,plan=hand_plan()}}}
end
refs.play=G.FUNCS.play_cards_from_highlighted
G.FUNCS.play_cards_from_highlighted=function(e,...)
  if T.solo_content and not T.active() then
    local state=T.solo_team_state();local seats={};for id in pairs(state.players) do seats[#seats+1]=id end;table.sort(seats)
    T.native_mods=T.sy.team_mods(state,seats);T.native_mods_used=false;T.native_xmult_used=false
  end
  if not T.active() or T.native_play then return refs.play(e,...) end
  rearm(e)
  if not safe() or T.resource_pending() or not T.connected() or not T.view or T.view.phase~='BLIND_ACTIVE' then return end
  local ids,seen={},{};for _,c in ipairs(G.hand.highlighted) do
    if seen[c.sort_id] or c.area~=G.hand then T.error('Invalid duplicate or unowned card selection');return end
    ids[#ids+1]=c.sort_id;seen[c.sort_id]=true
  end
  if #ids<1 or #ids>5 or G.GAME.current_round.hands_left<1 then return end
  local seat=T.view.players[T.me]
  T.action_serial=math.max(T.action_serial or 0,G.GAME.trinity_serial or 0,T.recovery.last_serial(seat and seat.last))+1
  G.GAME.trinity_serial=T.action_serial
  if T.view.hand_barrier and T.view.hand_barrier.active then return end
  T.pending_action={id=T.me..'-'..round()..'-'..T.action_serial,cards=ids,stage='begin',at=-10,volley=T.view.volley or 0,plan=hand_plan(),locked_at=G.TIMERS.REAL}
  if T.coop_capture_selection then T.coop_capture_selection(T.pending_action)end
end
G.FUNCS.trinity_unready_hand=function(e)
  rearm(e)
  -- The same button locks and unlocks, so a double click must not undo itself.
  if not T.can_withdraw() or G.TIMERS.REAL-(T.pending_action.locked_at or -10)<.3 then return end
  T.pending_action.withdraw=true;T.pending_action.at=-10
end
local function hand_locked() return T.active() and T.pending_action and T.pending_action.stage=='begin' and not T.native_play end
for _,name in ipairs({'add_to_highlighted','remove_from_highlighted','sort'}) do
  local original=CardArea[name]
  if original then CardArea[name]=function(self,...)
    if self==G.hand and hand_locked() then return end
    return original(self,...)
  end end
end
-- A right click still clears a locked selection, so pick the reserved cards again.
function T.select_reserved(cards)
  local selected,owned={},{}
  for _,c in ipairs(G.hand.highlighted) do selected[c.sort_id]=true end
  local valid=#G.hand.highlighted==#cards
  for _,id in ipairs(cards) do if not selected[id] then valid=false;break end end
  if valid then return true end
  for _,c in ipairs(G.hand.cards) do owned[c.sort_id]=c end
  for _,id in ipairs(cards) do if not owned[id] then return false end end
  T.native_play=true
  G.hand:unhighlight_all()
  -- Cerulean Bell's forced card stays selected here; adding it again would count twice.
  selected={};for _,c in ipairs(G.hand.highlighted) do selected[c.sort_id]=true end
  for _,id in ipairs(cards) do if not selected[id] then G.hand:add_to_highlighted(owned[id]) end end
  T.native_play=false
  return #G.hand.highlighted==#cards
end
for _,name in ipairs({'click','drag'}) do
  local original=Card[name]
  if original then Card[name]=function(self,...)
    if self.area==G.hand and hand_locked() then return end
    return original(self,...)
  end end
end
-- Play turns into Withdraw while the own hand is locked in. The native text
-- node is only pointed at a live value; the button itself stays vanilla.
T.play_label={text=''}
local function play_label(e)
  local line=e.children and e.children[1];local node=line and line.children and line.children[1]
  if not node or not node.config or not node.config.text then return end
  if node.config.ref_table~=T.play_label then
    node.config.ref_table=T.play_label;node.config.ref_value='text';node.config.prev_value=node.config.text
  end
  return node
end
refs.can_play=G.FUNCS.can_play
G.FUNCS.can_play=function(e)
  local label=play_label(e)
  if T.active() and T.can_withdraw() then
    if label then T.play_label.text=T.loc('hand_unready') end
    e.config.button='trinity_unready_hand';e.config.colour=G.C.ORANGE
    return
  end
  if label then T.play_label.text=localize('b_play_hand') end
  refs.can_play(e)
  if T.active() and (not T.connected() or T.pending_action or T.resource_pending() or not T.view or T.view.phase~='BLIND_ACTIVE' or T.view.presentation or T.view.hand_barrier and T.view.hand_barrier.active) then
    e.config.button=nil;e.config.colour=G.C.UI.BACKGROUND_INACTIVE
  end
end
local function discard_blocked()
  return T.active() and (T.pending_action or T.resource_pending() or not T.connected() or not T.view or T.view.presentation or T.view.phase~='BLIND_ACTIVE')
end
refs.discard=G.FUNCS.discard_cards_from_highlighted
G.FUNCS.discard_cards_from_highlighted=function(e,...)
  if discard_blocked() then return rearm(e) end
  return refs.discard(e,...)
end
refs.can_discard=G.FUNCS.can_discard
G.FUNCS.can_discard=function(e)
  refs.can_discard(e)
  if discard_blocked() then e.config.button=nil;e.config.colour=G.C.UI.BACKGROUND_INACTIVE end
end
refs.draw_to_hand=Game.update_draw_to_hand
function Game:update_draw_to_hand(dt)
  if T.active() then
    local view=T.view
    if T.pending_action or T.local_scoring or not view or view.presentation then return end
    if view.round==round() and (view.phase=='BLIND_COMPLETE' or view.phase=='DEFEAT' or view.cleared_round==round()) then
      G.GAME.chips=view.total
      G.STATE=G.STATES.NEW_ROUND;G.STATE_COMPLETE=false
      return
    end
  end
  return refs.draw_to_hand(self,dt)
end

-- Shop generation uses independent native RNG streams. Shared mode uses the
-- same stream on each seat for the corresponding shop and reroll.
local shop_scope
local native_seed=pseudoseed
function pseudoseed(key,predict_seed,...)
  if shop_scope and type(key)=='string' and key~='seed' then key=shop_scope..key end
  return native_seed(key,predict_seed,...)
end
local function with_shop_seed(kind,generate,...)
  if not T.active() then return generate(...) end
  local previous=shop_scope
  local owner=T.options and T.options.shop_mode=='shared' and 'shared' or T.me
  shop_scope='trinity_shop:'..owner..':'..kind..':'
  local ok,result=pcall(generate,...)
  shop_scope=previous
  if not ok then error(result,0) end
  return result
end
local native_shop_card=create_card_for_shop
function create_card_for_shop(area,...)
  if area~=G.shop_jokers then return native_shop_card(area,...) end
  return with_shop_seed('stock:'..round(),native_shop_card,area,...)
end
local native_pack=get_pack
function get_pack(key,...)
  if key~='shop_pack' then return native_pack(key,...) end
  return with_shop_seed('packs:'..round(),native_pack,key,...)
end
if SMODS and SMODS.get_next_vouchers then
  local native_vouchers=SMODS.get_next_vouchers
  function SMODS.get_next_vouchers(...)
    return with_shop_seed('vouchers',native_vouchers,...)
  end
end
refs.update_hand=Game.update_hand_played
function Game:update_hand_played(dt)
  if not T.active() then return refs.update_hand(self,dt) end
  if self.buttons then self.buttons:remove();self.buttons=nil end
  if self.shop then self.shop:remove();self.shop=nil end
  if not G.STATE_COMPLETE then
    G.STATE_COMPLETE=true
    G.E_MANAGER:add_event(Event({trigger='immediate',func=function()
      local p=T.pending_action
      if not p or p.stage~='scoring' then T.error('Missing accepted native hand; paused');return true end
      local score=T.resolved_native_score
      if not T.A.finite(score) then T.error('Nonfinite/unsupported native score; paused');return true end
      p.stage='score';p.score=score;p.visual=T.resolved_native_details;p.hands=G.GAME.current_round.hands_left;p.category=G.GAME.last_hand_played
      p.fingerprint=T.digest(STR_PACK({round=round(),score=score,hands=p.hands,played=G.GAME.current_round.hands_played,cards=p.cards}))
      p.presentation=T.native_finish and T.native_finish()
      if T.coop_finish_native then T.coop_finish_native()end
      p.at=-10;T.local_scoring=false
      G.STATE=G.STATES.DRAW_TO_HAND;G.STATE_COMPLETE=false
      return true
    end}))
  end
end
refs.end_round=end_round
function end_round(...)
  if T.active() then
    if T.ended_round==round() then return end
    if not T.view or T.view.round~=round() or (T.view.phase~='BLIND_COMPLETE' and T.view.phase~='DEFEAT' and T.view.cleared_round~=round()) or T.pending_action or T.view and T.view.presentation then
      if G.GAME.blind.in_blind and not T.pending_action and not (T.view and T.view.presentation)then T.request('exhaust',{run=T.run_id,round=round()}) end
      return
    end
    if T.record_coop_win then T.record_coop_win() end
    T.ended_round=round();G.GAME.chips=T.view.total
  end
  return refs.end_round(...)
end
refs.select=G.FUNCS.select_blind;refs.skip=G.FUNCS.skip_blind
-- A zero-hand native client can already be waiting in NEW_ROUND while another
-- seat/summary is still active. Re-arm that deferred exit exactly once afterwards.
function T.resume_round_exit()
  local s=T.view
  if not T.active() or not s or s.round~=round() or s.presentation or T.pending_action or T.local_scoring
    or G.STATE~=G.STATES.NEW_ROUND or G.CONTROLLER.locked or not T.connected()
    or T.ended_round==round() or T.round_exit_latch==round() then return end
  if s.phase=='BLIND_COMPLETE' or s.phase=='DEFEAT' or s.cleared_round==round()then
    T.round_exit_latch=round();G.GAME.chips=s.total;G.STATE_COMPLETE=false
  end
end
-- The host's plan has to exist before a tap can register. Waiting for the next
-- one-second heartbeat left the first tap of every Blind screen unanswered.
function T.publish_plan_now()
  if not T.is_host() or not T.authority or not T.active() then return false end
  if G.STATE~=G.STATES.BLIND_SELECT or T.boss_pending then return false end
  -- capture_native() dedupes by plan signature, so no extra key cache is needed.
  if not T.flow.capture_native(T.authority,G.GAME) then return false end
  T.publish();return true
end
for key,kind in pairs({select_blind='select',skip_blind='skip'}) do
  local original=G.FUNCS[key]
  G.FUNCS[key]=function(e,...)
    if not T.active() or T.applying_choice then return original(e,...) end
    local native_key=T.flow.native_key(G.GAME)
    -- Outside the shared Blind screen (and while a Boss reroll runs) vanilla
    -- keeps its own behaviour.
    if G.STATE~=G.STATES.BLIND_SELECT or not native_key then return original(e,...) end
    -- Everyone may change their mind until the choice is unanimous.
    rearm(e)
    if T.boss_pending or (T.view and T.view.reroll) then
      -- Kept as well: the reroll ends by itself and the tap follows then.
      T.blind_intent={key=native_key,action=kind,at=G.TIMERS.REAL}
      T.blind_choice_status=T.loc('blind_waiting');return
    end
    if T.is_host() and T.view and not T.view.plan then T.publish_plan_now() end
    local plan=T.view and T.view.plan
    local behind=plan and plan.key~=native_key
    -- Keep the tap and send it as soon as the plan exists instead of swallowing
    -- it: a dropped click looked exactly like a dead Blind button.
    T.blind_intent={key=native_key,action=kind,at=G.TIMERS.REAL}
    if behind then
      -- This seat left the shop before the host: the plan in view still belongs
      -- to the previous Blind and the host would refuse a vote for it.
      T.blind_choice_status=T.loc('blind_waiting');return
    end
    if not plan then
      T.blind_choice_status=T.loc('blind_waiting')
      if T.view then T.request('status',{run=T.run_id,metadata=T.metadata()}) end
      return
    end
    T.blind_intent.signature=plan.signature;T.blind_intent.sent=G.TIMERS.REAL
    T.request('choice',{key=native_key,action=kind,signature=plan.signature})
    T.blind_choice_status=T.message('Blind choice registered; waiting for unanimous confirmation')
  end
end
function T.blind_abort(reason)
  T.blind_intent=nil;T.blind_choice_status=nil
  T.error(reason)
end
-- A registered tap is repeated while the screen is open, so an early or dropped
-- choice is not lost. It stops on the own ballot, on a new plan, or after three
-- attempts; every repeat costs a state broadcast for the whole lobby.
function T.update_blind_intent()
  local intent=T.blind_intent
  local view,key=T.view,T.flow.native_key(G.GAME)
  local rerolling=T.boss_pending or view and view.reroll
  if not intent then
    -- A Boss reroll withdraws every vote; do not keep saying "registered".
    if T.blind_choice_status and not rerolling and not (T.choice and T.choice.key==key) and view and view.plan and view.plan.key==key and view.ballot_key==key then
      for seat,id in ipairs(T.visual.seats(view.players)) do if id==T.me then
        for _,vote in ipairs(type(view.ballots)=='table' and view.ballots or {}) do if type(vote)=='table' and vote.seat==seat then return end end
      end end
      T.blind_choice_status=nil
    end
    return
  end
  if rerolling and G.STATE==G.STATES.BLIND_SELECT and intent.key==key then intent.at=G.TIMERS.REAL;return end
  if G.STATE~=G.STATES.BLIND_SELECT or not view or not key then return T.blind_abort('Blind screen closed') end
  local plan,now=view.plan,G.TIMERS.REAL
  if not plan then
    if now-intent.at>4 then return T.blind_abort('Blind decision unavailable; ask the host to restart the run') end
    if now-(intent.asked or -10)>.5 and (intent.asks or 0)<3 then
      intent.asks=(intent.asks or 0)+1;intent.asked=now
      T.request('status',{run=T.run_id,metadata=T.metadata()})
    end
    return
  end
  -- Keep the tap until the host's plan reaches the Blind it was meant for.
  if plan.key~=key and intent.key==key then return end
  local acknowledged
  if view.ballot_key==key and view.ballot_signature==plan.signature then
    for seat,id in ipairs(T.visual.seats(view.players)) do if id==T.me then
      for _,vote in ipairs(type(view.ballots)=='table' and view.ballots or {}) do
        if type(vote)=='table' and vote.seat==seat and vote.action==intent.action then acknowledged=true end
      end
    end end
  end
  if acknowledged or (T.choice and T.choice.signature==plan.signature) then T.blind_intent=nil;return end
  if intent.key~=key then return T.blind_abort('Blind screen closed') end
  if intent.signature~=plan.signature then
    -- A rebuilt plan (Boss reroll) still refers to the same slot, so keep it.
    intent.signature=plan.signature;intent.sent=-10
  end
  if now-(intent.sent or -10)<=1 then return end
  intent.attempts=(intent.attempts or 1)+1
  if intent.attempts>3 then return T.blind_abort('Blind choice was not confirmed; tap again') end
  intent.sent=now
  T.blind_choice_status=T.message('Blind choice registered; waiting for unanimous confirmation')
  T.request('choice',{key=key,action=intent.action,signature=plan.signature})
end
refs.reroll_boss=G.FUNCS.reroll_boss
G.FUNCS.reroll_boss=function(e,...)
  if not T.active() then return refs.reroll_boss(e,...) end
  local native_key=T.flow.native_key(G.GAME)
  if not native_key then return end
  local tag=G.from_boss_tag
  if not tag and (not T.connected() or T.boss_pending or not T.view or T.view.reroll) then return end
  if not tag and ((G.GAME.dollars-G.GAME.bankrupt_at)<10 or not (G.GAME.used_vouchers.v_retcon or G.GAME.used_vouchers.v_directors_cut and not G.GAME.round_resets.boss_rerolled)) then return end
  G.GAME.trinity_reroll_serial=(G.GAME.trinity_reroll_serial or 0)+1
  local pending={id=T.me..':'..G.GAME.trinity_reroll_serial,key=native_key,e=e,
    tag=tag,stage='begin',at=-10}
  if T.boss_pending then T.boss_queue=T.boss_queue or {};T.boss_queue[#T.boss_queue+1]=pending else T.boss_pending=pending end
  G.from_boss_tag=nil
end
local function update_blind_plan()
  local plan=T.view and T.view.plan
  local key=T.flow.native_key(G.GAME)
  if not key or not plan or plan.ante~=G.GAME.round_resets.ante or plan.key~=key
    or G.STATE~=G.STATES.BLIND_SELECT or T.boss_pending or G.CONTROLLER.locked then return end
  -- Only sync the shared choices. Never rebuild the native Blind cards: they are
  -- the tappable buttons, and a rebuilt copy rendered blank and swallowed taps.
  local r=G.GAME.round_resets
  for _,which in ipairs({'Small','Big','Boss'}) do
    if r.blind_choices[which]~=plan.choices[which] or r.blind_tags[which]~=plan.tags[which] then
      r.blind_choices[which]=plan.choices[which];r.blind_tags[which]=plan.tags[which]
    end
  end
end
T.update_blind_plan=update_blind_plan
-- Remember a bought voucher that lowers the Ante; the host passes it on. A deck or
-- challenge that starts with one applies it on every seat by itself (no card).
refs.apply_to_run=Card.apply_to_run
function Card:apply_to_run(center,...)
  refs.apply_to_run(self,center,...)
  local key=self and self.config and self.config.center and self.config.center.key
  if key and T.active() and T.sy.ante_vouchers[key] then
    G.GAME.trinity_ante=G.GAME.trinity_ante or {};G.GAME.trinity_ante[#G.GAME.trinity_ante+1]=key
  end
end
refs.shop=G.FUNCS.toggle_shop
G.FUNCS.toggle_shop=function(e,...)
  if not T.active() then return refs.shop(e,...) end
  if T.leaving_shop then return end
  if G.STATE~=G.STATES.SHOP or G.CONTROLLER.locked or T.resource_pending() then return end
  local p=T.view and T.view.players[T.me]
  T.request('shop_ready',{run=T.run_id,round=round(),value=not (p and p.ready),
    metadata=T.metadata and T.metadata()})
end
function T.update_shop_exit()
  if T.leaving_shop and G.STATE~=G.STATES.SHOP then T.leaving_shop=nil end
  if G.STATE~=G.STATES.SHOP or T.shop_go~=round() or T.leaving_shop then return end
  -- Vanilla queues movement/removal events; STATE remains SHOP for 0.5 seconds.
  -- Keep the latch throughout that interval, including native button reentry.
  if not G.shop or not G.SHOP_SIGN or G.CONTROLLER.locked or
    not T.connected() or T.resource_pending() then return end
  T.leaving_shop=true
  refs.shop()
end
-- Ready stays set until the next Blind starts, but it only closes the shop. On the
-- Blind screen a pack from a skip Tag has to open and cards can be used again.
local function shop_closed()
  local p=T.view and T.view.players[T.me]
  return G.STATE==G.STATES.SHOP and p~=nil and p.ready
end
for _,key in ipairs({'can_buy','can_buy_and_use','can_redeem','can_open','can_reroll','can_use_consumeable','can_sell_card','can_select_card','can_skip_booster'}) do
  local original=G.FUNCS[key]
  if original then G.FUNCS[key]=function(e,...)
    original(e,...)
    if T.active() and (not T.connected() or T.pending_action or T.resource_pending() or shop_closed()) then
      e.config.button=nil;e.config.colour=G.C.UI.BACKGROUND_INACTIVE
    end
  end end
end
for _,key in ipairs({'buy_from_shop','use_card','reroll_shop'}) do
  local original=G.FUNCS[key]
  if original then G.FUNCS[key]=function(e,...)
    -- A Tag opens its pack once. Refusing it would leave the pack lying around.
    local card=key=='use_card'and e and e.config and e.config.ref_table
    local free=type(card)=='table'and card.from_tag and card.ability.set=='Booster'
    if T.active() and not free and (not T.connected() or T.pending_action or T.resource_pending() or shop_closed()) then return rearm(e) end
    return original(e,...)
  end end
end
refs.save=save_run
function save_run()
  -- Menu/start-run events can retain Trinity flags after the native run is gone.
  -- The native serializer requires a live Blind and cannot save that handoff.
  if not G or G.STAGE~=G.STAGES.RUN or not G.GAME or not G.GAME.blind then return end
  if T.qa and T.qa.verify_native_save then return refs.save() end
  if not T.in_run and not T.qa and not T.solo_content and not T.solo_start then return refs.save() end
  if T.all_hands_saving then T.all_hands_saving(refs.save) else refs.save() end
  -- Reuse the complete native serializer, but never dispatch its Solo save request.
  local native=G.ARGS.save_run;G.ARGS.save_run=nil;G.FILE_HANDLER.run=nil
  if native then
    local unsafe=(T.view and T.view.presentation)~=nil or T.pending_action~=nil or T.local_scoring or T.boss_pending~=nil or T.authority and T.authority.reroll~=nil
    if T.view and T.view.coop and(T.view.coop.pending or T.view.coop.action or next(T.view.coop.picks or {}))then unsafe=true end
    for _,p in pairs(T.authority and T.authority.players or {}) do if p.pending or p.hand_ready or p.offering then unsafe=true end end
    if T.in_run and not T.view then unsafe=true end -- a run that is still loading
    if unsafe then T.save_deferred=true;return end
    local data={code=T.short_code,run=T.run_id,me=T.me,host=T.host,
      lobby=T.lobby,members=T.members,authority=T.authority,view=T.view,native=native,options=T.options}
    local ok,err
    local suite=T.qa and T.qa.request and T.qa.request.test
    if T.in_run and (not T.qa or suite=='duo_suite' or suite=='campaign_suite') then
      ok,err=pcall(T.storage.save_checkpoint,data)
    else
      local path=T.storage.path()
      T.fs.createDirectory((path:gsub('/[^/]*$','')))
      ok,err=pcall(T.storage.write,path,data)
    end
    if not ok then T.error('Co-op checkpoint failed: '..tostring(err)) end
  end
end
refs.remove_save=remove_save
function remove_save(...) if T.in_run or T.qa or T.solo_content or T.solo_start then return end;return refs.remove_save(...) end
for _,key in ipairs({'save_progress','save_settings'}) do
  local original=Game[key]
  if original then Game[key]=function(self,...)
    if T.in_run or T.qa or T.solo_content or T.solo_start then return end
    return original(self,...)
  end end
end
refs.delete=Game.delete_run
function Game:delete_run(...)
  local restart=T.restarting
  local active=T.active() or T.solo_content
  -- Only the places where Balatro saves by itself can be loaded again.
  local stable=G.STATE==G.STATES.SELECTING_HAND or G.STATE==G.STATES.ROUND_EVAL or G.STATE==G.STATES.SHOP or G.STATE==G.STATES.BLIND_SELECT
  if active and not restart and stable then save_run() end
  -- Remove detachable team objects before the native pass clears every
  -- CardArea; otherwise a removed slot is still reachable from Joker lookups.
  if T.coop_remove then T.coop_remove() end
  local result=refs.delete(self,...)
  if restart then T.next_run(restart) elseif active then T.leave() end
  return result
end
-- Only the Skip click may be refused. end_consumeable is Balatro's own single call
-- after a taken card; without it the pack would stay off screen for good.
refs.skip_booster=G.FUNCS.skip_booster
if refs.skip_booster then G.FUNCS.skip_booster=function(e,...)
  if T.active() and (not T.connected() or T.resource_pending()) then return rearm(e) end
  return refs.skip_booster(e,...)
end end
for _,key in ipairs({'sell_card','use_consumeable'}) do
  local original=Card[key]
  if original then Card[key]=function(self,...)
    if T.active() and (not T.connected() or T.pending_action or T.resource_pending() or shop_closed()) then return end
    return original(self,...)
  end end
end
local native_start=Game.start_run
function Game:start_run(args)
  local solo=T.solo_start;T.solo_start=nil
  local restart=T.restarting
  if restart then
    T.restarting=nil;T.begin_run()
    if restart.resume then T.native_target=T.restored.view.target end
  end
  if not solo and not T.active()then T.solo_content=false end
  if solo then T.solo_content=true end
  native_start(self,args)
  if G.GAME.trinity_solo_test then T.solo_content=true end
  if solo then
    T.solo_content=true;G.GAME.trinity_solo_test=true
    local key=T.catalog[T.test_joker or 1][1]
    local c=create_card('Joker',G.jokers,nil,nil,nil,nil,'j_trinity_'..key,'trinity_solo_test');c:add_to_deck();G.jokers:emplace(c)
    if T.test_blind then G.GAME.round_resets.blind_choices.Boss='bl_trinity_'..T.blind_catalog[T.test_blind].key end
  end
  if T.active() and T.options and T.options.mode=='quick' then G.GAME.win_ante=4 end
  if T.active() and T.options and T.options.mode=='endless' then G.GAME.win_notified=true end
end
-- Shared by the first run of a lobby and every restart.
function T.begin_run()
  T.profile_before=copy_table(G.PROFILES)
  T.discovery_before={}
  for key,c in pairs(G.P_CENTERS) do T.discovery_before[key]={discovered=c.discovered,unlocked=c.unlocked,alerted=c.alerted} end
  T.in_run=true;T.status='';T.choices_applied={};T.native_target=nil;T.entered_round=nil;T.ended_round=nil;T.round_exit_latch=nil
  T.blind_intent=nil;T.blind_choice_status=nil;if not T.is_host() then T.choice=nil end
  T.options=T.options or {mode='classic'}
  G.GAME.viewed_back=Back(G.P_CENTERS[T.options.deck or 'b_red'])
end
function T.gameplay_update()
  if T.flush_coop_progress then T.flush_coop_progress() end
  if T.transfer_coop_progress then T.transfer_coop_progress() end
  if T.pending_run then
    local d=T.pending_run;T.pending_run=nil
    if d.restart and T.active() then
      T.restarting=d
      if G.OVERLAY_MENU then G.FUNCS.exit_overlay_menu() end
      G.FUNCS.start_run(nil,{stake=d.stake,seed=d.seed});return
    end
    if d.resume then
      local data=T.is_host() and T.restored or T.storage.copy(type(d.copies)=='table' and d.copies[T.me],d.run,d.ids)
      if not data or data.run~=d.run then T.error('Matching local checkpoint missing');return end
      T.resume_run=nil;T.resume_only=nil;T.copies=nil
      T.restored=data;T.follow=not T.is_host();T.align=true
      if T.active() then
        -- This game stayed open while the host restarted.
        T.recovering=false;T.loading_resume=true
        T.restarting=d
        if G.OVERLAY_MENU then G.FUNCS.exit_overlay_menu() end
        G.FUNCS.start_run(nil,{savetext=data.native});return
      end
    end
    if G.STAGE==G.STAGES.RUN then T.error('Finish or leave the Solo run before starting Co-op');return end
    if T.clear_visuals then T.clear_visuals() end
    T.options=d.options or {mode='classic'};T.begin_run()
    G.FUNCS.exit_overlay_menu()
    if d.resume then
      T.loading_resume=true;T.native_target=T.restored.view.target
      G.FUNCS.start_run(nil,{savetext=T.restored.native})
    else G.FUNCS.start_run(nil,{stake=d.stake,seed=d.seed}) end
  end
  if T.solo_content and G.STAGE==G.STAGES.RUN and G.GAME.blind and G.GAME.blind.config.blind.key=='bl_trinity_croupier'
    and G.STATE==G.STATES.SELECTING_HAND and not G.CONTROLLER.locked then
    local suit=T.croupier_suit()
    if suit~=T.last_croupier then T.last_croupier=suit;for _,c in ipairs(G.playing_cards) do G.GAME.blind:debuff_card(c) end;G.GAME.blind:set_text() end
  end
  if not T.active() then return end
  if T.loading_resume and not T.restarting and G.STATE==T.restored.native.STATE then T.loading_resume=false;T.resuming=false end
  local reroll=T.boss_pending
  if reroll then
    local response=T.boss_granted
    if response and response.id==reroll.id then
      T.boss_granted=nil
      if not response.ok then
        T.error(response.reason)
        if reroll.tag then reroll.stage='begin';reroll.at=G.TIMERS.REAL else T.boss_pending=nil end
      elseif response.done then T.boss_pending=nil;T.save_deferred=true
      elseif reroll.stage=='begin' then
        reroll.stage='native';reroll.started=G.TIMERS.REAL;G.from_boss_tag=reroll.tag
        refs.reroll_boss(reroll.e)
      end
    end
    if T.boss_pending then
      if reroll.stage=='native' and G.TIMERS.REAL-reroll.started>1 and not G.CONTROLLER.locks.boss_reroll and not G.CONTROLLER.locked then reroll.stage='commit';reroll.at=-10 end
      if reroll.stage~='native' and G.TIMERS.REAL-reroll.at>1 then
        reroll.at=G.TIMERS.REAL;T.request(reroll.stage=='begin' and 'reroll_begin' or 'reroll_commit',
          {run=T.run_id,id=reroll.id,key=reroll.key,boss=G.GAME.round_resets.blind_choices.Boss})
      end
    end
  end
  if not T.boss_pending and T.boss_queue and #T.boss_queue>0 then T.boss_pending=table.remove(T.boss_queue,1) end
  T.publish_plan_now()
  T.update_blind_intent()
  update_blind_plan()
  local native_key=T.flow.native_key(G.GAME)
  if T.follow and T.view and native_key then
    if G.STATE==G.STATES.BLIND_SELECT and not T.choice then T.choice=T.recovery.follow(T.view,native_key) end
    local plan=T.view.plan
    if T.view.round==round() and (T.view.phase~='BLIND_SELECT' or plan and plan.key==native_key) then T.follow=nil end
  end
  if native_key and T.choice and G.STATE==G.STATES.BLIND_SELECT and G.blind_select and not G.CONTROLLER.locked then
    local c=T.choice;T.choices_applied=T.choices_applied or {}
    if c.key==native_key and not T.choices_applied[c.key] then
      local opt=G.blind_select_opts and G.blind_select_opts[c.on_deck:lower()]
      if opt then
        T.blind_choice_status=nil
        T.choices_applied[c.key]=true;T.applying_choice=true
        if c.action=='skip' then refs.skip({UIBox=opt}) else
          local key=c.blind or G.GAME.round_resets.blind_choices[c.on_deck]
          refs.select({UIBox=opt,config={ref_table=G.P_BLINDS[key]}})
        end
        T.applying_choice=false
      end
    end
  end
  local s=T.view
  if G.GAME.blind and G.GAME.blind.in_blind and T.native_target and s and s.round==round() then
    T.blind_choice_status=nil
    if not T.local_scoring then G.GAME.chips=s.total end
    if not T.local_scoring then
      local blind=G.GAME.blind
      if s.disabled and not blind.disabled then blind:disable();blind.chips=s.target;blind.chip_text=number_format(s.target) end
      if blind.chips<s.target or blind.disabled and not s.disabled then
        T.request('blind_change',{run=T.run_id,round=round(),target=math.min(blind.chips,s.target),disabled=blind.disabled==true})
      elseif s.target<blind.chips then blind.chips=s.target;blind.chip_text=number_format(s.target) end
      T.native_target=blind.chips
    end
    if s.players[T.me] and not s.players[T.me].entered and G.STATE==G.STATES.SELECTING_HAND then
      T.request('enter',{run=T.run_id,round=round(),hands=G.GAME.current_round.hands_left,target=T.native_target,boss=G.GAME.blind.config.blind.key})
    end
    local p=T.pending_action
    local unready=T.unready_result
    if p and p.stage=='begin' and unready and unready.action==p.id then
      T.unready_result=nil
      if unready.ok then T.pending_action=nil;T.granted=nil;p=nil
      else p.withdraw=nil end
    end
    if p and p.stage=='begin' and T.granted and T.granted.action==p.id and (not T.sequence or s.presentation and s.presentation.phase=='player' and T.visual.seats(s.players)[s.presentation.seat]==T.me and T.granted.volley==s.volley)
      and G.STATE==G.STATES.SELECTING_HAND and not G.CONTROLLER.locked and G.play and #G.play.cards==0 then
      if not T.select_reserved(p.cards) then
        T.error('Reserved cards are no longer in your hand. Select your hand again.')
        T.request('cancel',{run=T.run_id,round=round(),action=p.id});T.pending_action=nil;T.granted=nil
      else
        T.native_mods=T.granted.mods;T.native_mods_used=false;T.native_xmult_used=false;T.hand_context=copy_table(T.view)
        if T.coop_begin_native then T.coop_begin_native(T.granted)end
        T.granted=nil;p.stage='scoring';T.resolved_native_score=nil;T.local_scoring=true;T.native_play=true
        if G.OVERLAY_MENU then G.FUNCS.exit_overlay_menu() end
        if T.native_begin then T.native_begin()end
        refs.play();T.native_play=false
      end
    elseif p and (p.stage=='begin' or p.stage=='score') and G.TIMERS.REAL-p.at>1 then
      p.at=G.TIMERS.REAL
      if p.stage=='score' and T.native_resend then T.native_resend()end
      T.request(p.stage=='begin' and p.withdraw and 'unready_hand' or p.stage,{run=T.run_id,round=round(),action=p.id,volley=p.volley,score=p.score,hands=p.hands,category=p.category,plan=p.plan,fingerprint=p.fingerprint,metadata=T.metadata(),visual=p.visual,presentation=p.presentation,coop_cards=p.coop_cards,coop_levels=p.coop_levels})
    end
    if p and p.stage=='score' and s.players[T.me] and s.players[T.me].last==p.id and (not s.presentation or s.presentation.done or s.presentation.phase=='summary' or s.presentation.index>(p.presentation and p.presentation.index or 0))then T.pending_action=nil;T.hand_context=nil;T.native_mods=nil;T.save_deferred=true end
    if safe() then
      G.GAME.chips=s.total
      -- The ledger knows how many hands this seat has really played.
      local seat=T.align and s.players[T.me]
      if seat and seat.entered then T.align=nil;G.GAME.current_round.hands_left=seat.hands end
      if T.save_deferred then T.save_deferred=false;save_run() end
      if (s.phase=='BLIND_COMPLETE' or s.phase=='DEFEAT' or s.cleared_round==round()) and T.connected() then
        G.STATE=G.STATES.NEW_ROUND;G.STATE_COMPLETE=false
      end
    end
  end
  if T.view and T.view.boss=='bl_trinity_croupier' and safe() then
    local suit=T.croupier_suit()
    if suit~=T.last_croupier then T.last_croupier=suit;for _,c in ipairs(G.playing_cards) do G.GAME.blind:debuff_card(c) end;G.GAME.blind:set_text() end
  end
  T.apply_mail()
  T.resume_round_exit()
  if T.waiting_transfer and not (T.view and T.view.offers and T.view.offers[T.waiting_transfer]) then T.waiting_transfer=nil end
  if T.save_deferred and (G.STATE==G.STATES.BLIND_SELECT or G.STATE==G.STATES.SHOP) and not G.CONTROLLER.locked
    and not T.boss_pending and not (T.view and T.view.reroll) and not T.resource_pending() then T.save_deferred=false;save_run() end
  if not T.pending_action and G.TIMERS.REAL-(T.last_status or -10)>1 then
    T.last_status=G.TIMERS.REAL;T.request('status',{run=T.run_id,metadata=T.metadata()})
  end
  T.update_shop_exit()
end
