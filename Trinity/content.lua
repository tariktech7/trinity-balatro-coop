local T=TRINITY
T.joker_text=T.load('joker_text.lua')
T.catalog={
 {'conductor','The Conductor','Der Dirigent',1,4},
 {'relay_station','Relay Station','Relaisstation',1,4},
 {'shared_spark','Shared Spark','Gemeinsamer Funke',2,6},
 {'echo_pair','Echo Pair','Echo-Paar',2,6},
 {'high_card_courier','High Card Courier','Hohe-Karte-Kurier',1,4},
 {'low_roller','Low Roller','Kleiner Einsatz',2,6},
 {'brotherhood','Brotherhood','Bruderschaft',3,8},
 {'chain_weaver','Chain Weaver','Kettenweber',2,6},
 {'sponsor','The Sponsor','Der Sponsor',2,6},
 {'accountant','The Accountant','Der Buchhalter',1,4},
 {'mutual_funds','Mutual Funds','Gemeinschaftsfonds',3,8},
 {'double_shift','Double Shift','Doppelschicht',3,8},
 {'full_house_party','Full House Party','Full-House-Party',2,6},
 {'mechanic','The Mechanic','Der Mechaniker',2,6},
 {'flush_signal','Flush Signal','Flush-Signal',2,6},
 {'four_leaf_pact','Four-Leaf Pact','Vierblattpakt',3,8},
 {'mirror_friends','Mirror Friends','Spiegelfreunde',3,8},
 {'lucky_delivery','Lucky Delivery','Glueckslieferung',2,6},
 {'cleanup_crew','Cleanup Crew','Aufraeumtrupp',1,4},
 {'red_thread','Red Thread','Roter Faden',3,8},
 {'sidekick','Sidekick','Helfer',1,4},
 {'anchor','The Anchor','Der Anker',3,8},
 {'encore','Encore','Zugabe',3,8},
 {'syndicate','The Syndicate','Das Syndikat',4,12}
}
function T.content_enabled() return T.solo_content or T.active() and T.options and T.options.mode=='trinity' end
function T.jokers_enabled() return T.solo_content or T.active() end
local function view() return T.hand_context or T.view or {players={},sy={history={},categories={}}} end
local function all_contributed(v)
  if not next(v.players or {}) then return false end
  for _,p in pairs(v.players) do if (p.played or 0)<1 then return false end end;return true
end
local numeric={low_roller=true,brotherhood=true,mutual_funds=true,double_shift=true,
  full_house_party=true,mirror_friends=true,anchor=true,encore=true,syndicate=true}
function T.joker_effect(key,card,context)
  if not T.jokers_enabled() or not context.joker_main or card.area~=G.jokers or card.debuff then return end
  local e=card.ability.extra
  if e.round~=G.GAME.round then e.round=G.GAME.round;e.used=false;e.pending=nil;e.armed=nil;e.hand=nil end
  local ante=G.GAME.round_resets.ante
  if e.ante~=ante then e.ante=ante;e.ante_used=false end
  local hand=tostring(G.GAME.round)..':'..tostring(G.GAME.current_round.hands_played)
  if e.hand==hand then return e.effect end
  e.hand=hand;e.effect=nil
  local v=view();local h=v.sy and v.sy.history or {};local last=h[#h]
  local other=last and last.player~=T.me
  local mine=v.players and v.players[T.me] or {played=0,total=0}
  local effect
  if key=='low_roller' and not e.used and mine.signals and mine.signals.low_roller then effect={mult=25}
  elseif key=='brotherhood' and not e.used and all_contributed(v) then effect={xmult=1.5}
  elseif key=='mutual_funds' then
    local money=0;for id,p in pairs(v.players or {}) do if id~=T.me then money=money+math.max(0,p.money or 0) end end
    if money>0 then effect={chips=math.min(100,money)} end
  elseif key=='double_shift' and not e.used and mine.signals and mine.signals.pair and context.scoring_name=='Pair' then effect={mult=40}
  elseif key=='full_house_party' and not e.used and mine.signals and mine.signals.full_house then effect={chips=30}
  elseif key=='mirror_friends' and not e.used and v.last_numeric and v.last_numeric.owner~=T.me then
    local n=v.last_numeric
    if n.key~='mirror_friends' and numeric[n.key] and (n.kind=='chips' or n.kind=='mult' or n.kind=='xmult') then
      local cap=({chips=100,mult=40,xmult=1.5})[n.kind]
      if type(n.value)=='number' and n.value>0 and n.value<=cap then effect={[n.kind]=n.value} end
    end
  elseif key=='anchor' and not e.used and e.boss_round==G.GAME.round then effect={chips=50}
  elseif key=='encore' and not e.used then
    local n=0;for _ in pairs(v.sy and v.sy.categories or {}) do n=n+1 end
    if n>=3 then effect={xmult=1.5} end
  elseif key=='syndicate' and not e.ante_used and all_contributed(v) then effect={xmult=1.5};e.ante_used=true end
  if effect then
    e.effect=effect;if key~='mutual_funds' then e.used=true end
    if key~='mirror_friends' then
      for _,kind in ipairs({'chips','mult','xmult'}) do if effect[kind] then T.last_numeric={key=key,kind=kind,value=effect[kind]} end end
    end
  end
  return effect
end
for i,d in ipairs(T.catalog) do
  local key=d[1]
  local description=assert(T.joker_text[key],'Missing Joker description: '..key)
  d[6]=table.concat(description.en,' ');d[7]=table.concat(description.de,' ')
  SMODS.Joker({key=key,rarity=d[4],cost=d[5],config={extra={}},
    -- Existing game atlas is referenced at runtime, never copied into the mod ZIP.
    atlas='Joker',prefix_config={atlas=false},pos={x=(i-1)%10,y=math.floor((i-1)/10)},
    discovered=true,unlocked=true,blueprint_compat=numeric[key] and key~='mirror_friends' or false,
    loc_txt={['en-us']={name=d[2],text=description.en},de={name=d[3],text=description.de}},
    in_pool=function() return T.jokers_enabled() end,
    calculate=function(self,card,context) return T.joker_effect(key,card,context) end})
end
function T.metadata()
  local m={money=G.GAME.dollars,discards=G.GAME.current_round.discards_left,jokers={},ack_mail={},items={},pack_items={},
    free_slots=math.max(0,G.consumeables.config.card_limit-#G.consumeables.cards)}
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
      elseif m.kind=='discard' and G.GAME.blind.in_blind then ease_discard(m.amount)
      elseif m.kind=='reroll' then G.GAME.current_round.free_rerolls=(G.GAME.current_round.free_rerolls or 0)+m.amount;calculate_reroll_cost(true)
      elseif m.kind=='remove_card' then
        local found=false
        for _,area in ipairs({G.consumeables,G.pack_cards or {cards={}}}) do for _,c in ipairs(area.cards) do
          if tostring(c.sort_id)==m.card.uid then c:remove_from_deck();c:remove();found=true;break end
        end end
        if not found then T.error('Transfer recovery: source card is missing');return end
      elseif m.kind=='receive_card' then
        local center=G.P_CENTERS[m.card.key]
        if not center or center.set~=m.card.set or #G.consumeables.cards>=G.consumeables.config.card_limit and not (m.card.edition and m.card.edition.negative) then
          T.error('Transfer waiting: recipient needs an eligible consumable slot');return
        end
        local c=create_card(m.card.set,G.consumeables,nil,nil,nil,nil,m.card.key,'trinity_transfer')
        if m.card.edition and next(m.card.edition) then c:set_edition(m.card.edition,true) end
        c:add_to_deck();G.consumeables:emplace(c)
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
  if not T.content_enabled() then return end
  if context.initial_scoring_step then
    local first=G.jokers.cards[1]
    if first and first.debuff and G.GAME.blind.boss then
      for _,c in ipairs(G.jokers.cards) do if c.config.center.key=='j_trinity_anchor' then c.ability.extra.boss_round=G.GAME.round end end
    end
  end
  if context.main_scoring and T.native_mods and not T.native_mods_used then
    T.native_mods_used=true
    return {chips=T.native_mods.chips or 0,mult=T.native_mods.mult or 0,message='Co-op'}
  end
end
