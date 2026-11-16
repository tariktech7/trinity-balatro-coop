local T=TRINITY
T.catalog={
 {'conductor','The Conductor','Der Dirigent',1,4,'After you, a teammate scores: next different player +20 Chips. Max 3/Blind.','Nach dir wertet ein Mitspieler: naechster anderer Spieler +20 Chips. Max. 3/Blind.'},
 {'relay_station','Relay Station','Relaisstation',1,4,'Your first hand/Blind gives the next teammate +15 Mult.','Deine erste Hand/Blind gibt dem naechsten Mitspieler +15 Mult.'},
 {'shared_spark','Shared Spark','Gemeinsamer Funke',2,6,'First team Chain/Blind: next different player +10% Co-op Chips.','Erste Team-Chain/Blind: naechster anderer Spieler +10% Coop-Chips.'},
 {'echo_pair','Echo Pair','Echo-Paar',2,6,'Match the preceding teammate hand category: your next hand +30 Chips. Once/Blind.','Gleiche Handart wie der letzte Mitspieler: deine naechste Hand +30 Chips. Einmal/Blind.'},
 {'high_card_courier','High Card Courier','Hohe-Karte-Kurier',1,4,'Your High Card gives the next teammate +25 Chips. Once/Blind.','Deine Hohe Karte gibt dem naechsten Mitspieler +25 Chips. Einmal/Blind.'},
 {'low_roller','Low Roller','Kleiner Einsatz',2,6,'Your first contribution below 10% of target arms +25 Mult for your next hand.','Erster Beitrag unter 10% des Ziels: deine naechste Hand erhaelt +25 Mult.'},
 {'brotherhood','Brotherhood','Bruderschaft',3,8,'After everyone has contributed: your next hand X1.5 Mult. Once/Blind.','Nachdem alle beigetragen haben: deine naechste Hand X1.5 Mult. Einmal/Blind.'},
 {'chain_weaver','Chain Weaver','Kettenweber',2,6,'First Chain involving you/Ante pays you $2 when the Blind clears.','Erste Chain mit dir/Ante zahlt dir $2 bei bestandener Blind.'},
 {'sponsor','The Sponsor','Der Sponsor',2,6,'After a clear, offer $2 to a teammate in Team actions. Accepted gift refunds $1. Once/Blind.','Nach einer Blind im Team-Menue $2 schenken. Annahme erstattet $1. Einmal/Blind.'},
 {'accountant','The Accountant','Der Buchhalter',1,4,'Clear with every player contributing: earn $2. Once/Blind.','Blind bestanden, alle haben beigetragen: erhalte $2. Einmal/Blind.'},
 {'mutual_funds','Mutual Funds','Gemeinschaftsfonds',3,8,'+1 Chips per dollar held by other players, max +100 Chips.','+1 Chips pro Dollar der Mitspieler, maximal +100 Chips.'},
 {'double_shift','Double Shift','Doppelschicht',3,8,'A teammate Pair followed by your Pair: +40 Mult. Once/Blind.','Paar eines Mitspielers, dann dein Paar: +40 Mult. Einmal/Blind.'},
 {'full_house_party','Full House Party','Full-House-Party',2,6,'After a teammate Full House, your next hand +30 Chips. Once/Blind.','Nach einem Full House eines Mitspielers: deine naechste Hand +30 Chips. Einmal/Blind.'},
 {'mechanic','The Mechanic','Der Mechaniker',2,6,'Your Straight gives the next different contributor +1 Discard. Once/Ante.','Deine Strasse gibt dem naechsten anderen Spieler +1 Abwurf. Einmal/Ante.'},
 {'flush_signal','Flush Signal','Flush-Signal',2,6,'First Flush/Blind gives next teammate +10% Co-op Chips.','Erster Flush/Blind gibt dem naechsten Mitspieler +10% Coop-Chips.'},
 {'four_leaf_pact','Four-Leaf Pact','Vierblattpakt',3,8,'Two players score Four of a Kind this Ante: those players earn $3 on clear. Once/Ante.','Zwei Spieler werten Vierling in diesem Ante: je $3 bei bestandener Blind. Einmal/Ante.'},
 {'mirror_friends','Mirror Friends','Spiegelfreunde',3,8,'Copy the previous teammate numeric Co-op Joker effect. No copy effects. Once/Blind.','Kopiere letzten numerischen Coop-Joker-Effekt eines Mitspielers. Keine Kopierer. Einmal/Blind.'},
 {'lucky_delivery','Lucky Delivery','Glueckslieferung',2,6,'In a Booster, offer one unchosen eligible consumable through Team actions. Once/Ante.','Im Booster eine nicht gewaehlte Verbrauchskarte im Team-Menue anbieten. Einmal/Ante.'},
 {'cleanup_crew','Cleanup Crew','Aufraeumtrupp',1,4,'A teammate uses their final Discard: your next hand +30 Chips. Once/Blind.','Mitspieler nutzt letzten Abwurf: deine naechste Hand +30 Chips. Einmal/Blind.'},
 {'red_thread','Red Thread','Roter Faden',3,8,'Two different first contributors: next team hand +10% Co-op Chips. Once/Blind.','Zwei verschiedene erste Beitraege: naechste Teamhand +10% Coop-Chips. Einmal/Blind.'},
 {'sidekick','Sidekick','Helfer',1,4,'Outscore the preceding teammate hand: their next hand +30 Chips. Once/Blind.','Uebertriff die letzte Mitspielerhand: deren naechste Hand +30 Chips. Einmal/Blind.'},
 {'anchor','The Anchor','Der Anker',3,8,'First Joker debuffed by Boss: next eligible hand +50 Chips. Once/Blind.','Erster Joker von Boss entkraeftet: naechste moegliche Hand +50 Chips. Einmal/Blind.'},
 {'encore','Encore','Zugabe',3,8,'After 3 different team categories: next hand X1.5 Mult. Once/Blind.','Nach 3 verschiedenen Team-Handarten: naechste Hand X1.5 Mult. Einmal/Blind.'},
 {'syndicate','The Syndicate','Das Syndikat',4,12,'Everyone contributed: your next hand X1.5 Mult; teammates next hand +10% Co-op Chips. Once/Ante.','Alle haben beigetragen: deine naechste Hand X1.5 Mult; Mitspieler +10% Coop-Chips. Einmal/Ante.'}
}
function T.content_enabled() return T.solo_content or T.active() and T.options and T.options.mode=='trinity' end
local function view() return T.hand_context or T.view or {players={},sy={history={},categories={}}} end
local function all_contributed(v)
  if not next(v.players or {}) then return false end
  for _,p in pairs(v.players) do if (p.played or 0)<1 then return false end end;return true
end
local numeric={low_roller=true,brotherhood=true,mutual_funds=true,double_shift=true,
  full_house_party=true,mirror_friends=true,anchor=true,encore=true,syndicate=true}
function T.joker_effect(key,card,context)
  if not T.content_enabled() or not context.joker_main or card.area~=G.jokers or card.debuff then return end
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
local function wrap(s)
  local lines={};while #s>48 do local i=s:sub(1,48):match('.*() ');i=i or 48;lines[#lines+1]=s:sub(1,i);s=s:sub(i+1) end
  lines[#lines+1]=s;return lines
end
for i,d in ipairs(T.catalog) do
  local key=d[1]
  SMODS.Joker({key=key,rarity=d[4],cost=d[5],config={extra={}},
    -- Existing game atlas is referenced at runtime, never copied into the mod ZIP.
    atlas='Joker',prefix_config={atlas=false},pos={x=(i-1)%10,y=math.floor((i-1)/10)},
    discovered=true,unlocked=true,blueprint_compat=numeric[key] and key~='mirror_friends' or false,
    loc_txt={['en-us']={name=d[2],text=wrap(d[6])},de={name=d[3],text=wrap(d[7])}},
    in_pool=function() return T.content_enabled() end,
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
