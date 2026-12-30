local T=TRINITY
local C=T.coop
local function live()
  if not(T.active()or T.coop_native_fixture or T.coop_solo_state())then return end
  local view=T.coop_view();return view and view.coop
end
-- One owner for the detached team slot: a CardArea in Game:delete_run has
-- already lost its cards, so every reader asks through these accessors.
function T.coop_slot_area()
  local slot=T.coop_slot
  if slot and slot.cards and not slot.REMOVED then return slot end
end
function T.coop_slot_card()
  local area=T.coop_slot_area()
  return area and area.cards[1]
end
local function round()return G.GAME.round end
local registry=setmetatable({},{__mode='v'})
local function uid(card)
  local id=card.ability.trinity_coop_uid
  if not id or registry[id]and registry[id]~=card then
    G.GAME.trinity_coop_serial=(G.GAME.trinity_coop_serial or 0)+1
    id=tostring(T.me or 'native')..':'..G.GAME.trinity_coop_serial..':'..card.sort_id
    card.ability.trinity_coop_uid=id
  end
  registry[id]=card;return id
end
T.coop_uid=uid
function T.coop_snapshot(card)
  local old=cardTable;local saved=card:save();cardTable=old
  return {uid=uid(card),save=C.copy(saved)}
end
local function clone(item,virtual)
  local saved=C.copy(item.save);local fields=saved.save_fields
  local center=assert(G.P_CENTERS[fields.center],'Unknown native card center')
  local front=fields.card and assert(G.P_CARDS[fields.card],'Unknown native card front')
  local c=Card(0,0,G.CARD_W,G.CARD_H,front,center,{bypass_discovery_center=true,bypass_discovery_ui=true})
  local native_sort=c.sort_id;c:load(saved);c.sort_id=native_sort
  c.added_to_deck=false;c.joker_added_to_deck_but_debuffed=nil;c.ability.queue_negative_removal=nil
  c.bypass_discovery_center=true;c.bypass_discovery_ui=true;c.trinity_borrowed=virtual==true
  if virtual and fields.center:match('^j_trinity_')and type(c.ability.extra)=='table'then c.ability.extra.hand=nil;c.ability.extra.effect=nil end
  c.ability.trinity_coop_uid=item.uid;c.highlighted=false
  return c
end
T.coop_clone=clone
local function remove_virtual(c)
  if not c or c.removed or c.REMOVED then return end
  c.added_to_deck=false;c.joker_added_to_deck_but_debuffed=nil;c.ability.queue_negative_removal=nil
  local used=G.GAME.used_jokers and G.GAME.used_jokers[c.config.center.key]
  c:remove()
  if G.GAME.used_jokers then G.GAME.used_jokers[c.config.center.key]=used end
end
local native_remove=Card.remove_from_deck
function Card:remove_from_deck(...)
  if self.trinity_borrowed or self.trinity_team then self.added_to_deck=false;return end
  return native_remove(self,...)
end
local function all_hands_view()
  if not(T.active()or T.coop_native_fixture)then return end
  local view=T.coop_view();local co=view and view.coop
  if co and co.owned and co.owned.key=='all_hands'and type(co.all_hands_levels)=='table'then return co end
end
local function ensure_own_levels()
  if not(G and G.GAME and G.GAME.hands)then return end
  if not G.GAME.trinity_own_levels then
    G.GAME.trinity_own_levels={}
    for name,hand in pairs(G.GAME.hands)do
      if type(hand)=='table'and type(hand.level)=='number'then G.GAME.trinity_own_levels[name]=hand.level end
    end
  end
  return G.GAME.trinity_own_levels
end
local function apply_hand_level(name,level)
  local h=G and G.GAME and G.GAME.hands and G.GAME.hands[name]
  if not h or type(level)~='number'then return end
  level=math.max(0,math.floor(level))
  h.level=level
  if type(h.s_chips)=='number'and type(h.l_chips)=='number'then h.chips=math.max(h.s_chips+h.l_chips*(level-1),0)end
  if type(h.s_mult)=='number'and type(h.l_mult)=='number'then h.mult=math.max(h.s_mult+h.l_mult*(level-1),1)end
end
function T.all_hands_restore_own()
  if not(G and G.GAME and G.GAME.hands and G.GAME.trinity_all_hands_applied)then return false end
  local own=G.GAME.trinity_own_levels
  if type(own)=='table'then
    for name,level in pairs(own)do apply_hand_level(name,level)end
  end
  G.GAME.trinity_all_hands_applied=false
  return true
end
-- The serializer sees the own levels; then this exact table state returns, also
-- in the middle of a hand, where a sync would wait.
function T.all_hands_saving(save)
  local shown
  if G.GAME.trinity_all_hands_applied then
    shown={};for name,hand in pairs(G.GAME.hands)do shown[name]={hand.level,hand.chips,hand.mult}end
    T.all_hands_restore_own()
  end
  local ok,err=pcall(save)
  if shown then
    for name,v in pairs(shown)do local hand=G.GAME.hands[name];hand.level,hand.chips,hand.mult=v[1],v[2],v[3]end
    G.GAME.trinity_all_hands_applied=true
  end
  if not ok then error(err,0)end
end
function T.all_hands_sync()
  if not(G and G.GAME and G.GAME.hands)then return end
  if T.local_scoring then return end
  local co=live()
  if co and type(co.level_ack)=='number'and type(G.GAME.trinity_level_outbox)=='table'then
    for i=#G.GAME.trinity_level_outbox,1,-1 do
      if G.GAME.trinity_level_outbox[i].seq<=co.level_ack then table.remove(G.GAME.trinity_level_outbox,i)end
    end
  end
  local active_co=all_hands_view()
  if not active_co then
    if G.GAME.trinity_all_hands_applied then T.all_hands_restore_own()
    elseif G.GAME.trinity_own_levels then
      for name,hand in pairs(G.GAME.hands)do
        if type(hand)=='table'and type(hand.level)=='number'then G.GAME.trinity_own_levels[name]=hand.level end
      end
    end
    return
  end
  local own=ensure_own_levels()
  local pending_delta={}
  for _,ev in ipairs(G.GAME.trinity_level_outbox or {})do
    pending_delta[ev.hand]=(pending_delta[ev.hand] or 0)+ev.delta
  end
  for name,sum in pairs(active_co.all_hands_levels)do
    if type(sum)=='number'and G.GAME.hands[name]then
      apply_hand_level(name,sum+(pending_delta[name] or 0))
    end
  end
  G.GAME.trinity_all_hands_applied=true
end
local function queue_level_delta(hand,delta)
  if not(G and G.GAME and delta~=0 and all_hands_view()and T.active())then return end
  -- After a rejoin with an older save the host may already know later numbers.
  local co=T.coop_view().coop
  G.GAME.trinity_level_seq=math.max(G.GAME.trinity_level_seq or 0,co.level_ack or 0)+1
  local outbox=G.GAME.trinity_level_outbox or {};G.GAME.trinity_level_outbox=outbox
  local ev={seq=G.GAME.trinity_level_seq,hand=hand,delta=delta}
  if #outbox<64 then outbox[#outbox+1]=ev end
  if T.connected and T.connected()then T.request('coop_level',{run=T.run_id,events={ev}})end
end
if SMODS and SMODS.upgrade_poker_hands then
  local native_upgrade=SMODS.upgrade_poker_hands
  function SMODS.upgrade_poker_hands(args)
    if not(args and args.func and G and G.GAME and G.GAME.hands and(T.active()or T.coop_native_fixture))then return native_upgrade(args)end
    local hands=args.hands or G.handlist or {}
    if type(hands)=='string'then hands={hands}end
    local own=not T.all_hands_applying and ensure_own_levels() or nil
    local before={}
    for _,hand in ipairs(hands)do
      local h=G.GAME.hands[hand]
      if type(h)=='table'and type(h.level)=='number'then before[hand]=h.level end
    end
    local result=native_upgrade(args)
    if own then
      for _,hand in ipairs(hands)do
        local h=G.GAME.hands[hand]
        local b=before[hand]
        if b and type(h)=='table'and type(h.level)=='number'then
          local delta=h.level-b
          if delta~=0 then
            local old=own[hand] or b
            own[hand]=C.own_after(old,delta)
            if h.level<0 then apply_hand_level(hand,0)end
            queue_level_delta(hand,own[hand]-old)
          end
        end
      end
    end
    return result
  end
end
function T.coop_joker_vars(key)
  if key=='all_hands'then
    local co=all_hands_view()
    local lvl=co and co.all_hands_levels and co.all_hands_levels.Flush
      or (G and G.GAME and G.GAME.hands and G.GAME.hands.Flush and G.GAME.hands.Flush.level)or 1
    return {lvl}
  end
  return {}
end
local metadata=T.metadata
function T.metadata()
  local m=metadata();local co=live()
  m.coop_shop=G.STATE==G.STATES.SHOP and G.shop~=nil
  m.coop_safe=not G.CONTROLLER.locked and not T.local_scoring and(G.STATE==G.STATES.SHOP or G.STATE==G.STATES.SELECTING_HAND)
  if G and G.GAME and G.GAME.hands then
    local own=G.GAME.trinity_all_hands_applied and G.GAME.trinity_own_levels or nil
    m.coop_own_levels={}
    local n=0
    for name,hand in pairs(G.GAME.hands)do
      if n>=64 then break end
      local lvl=own and own[name] or (type(hand)=='table'and hand.level)
      if type(name)=='string'and #name<=64 and type(lvl)=='number'and lvl==lvl and lvl>=0 and lvl<=10000 and lvl%1==0 then
        m.coop_own_levels[name]=lvl;n=n+1
      end
    end
    if G.GAME.trinity_level_outbox and #G.GAME.trinity_level_outbox>0 then
      m.coop_level_events=C.copy(G.GAME.trinity_level_outbox)
    end
  end
  if co then
    m.coop_jokers={}
    local handshake=co.owned and co.owned.key=='handshake'
    local hidden={}
    if handshake then
      m.coop_deck=#(G.deck and G.deck.cards or {});m.coop_size=#(G.playing_cards or {});m.coop_start=G.GAME.starting_deck_size
      m.coop_played=G.GAME.hands_played
      m.coop_tarot=G.GAME.consumeable_usage_total and G.GAME.consumeable_usage_total.tarot
    end
    for _,card in ipairs(G.jokers.cards)do
      if not card.trinity_borrowed and not card.debuff then
        if not handshake then
          m.coop_jokers[#m.coop_jokers+1]=T.coop_snapshot(card)
        elseif card.facing~='front' then
          hidden[tostring(card.sort_id)]=true
        elseif not card.config.center.key:match('^j_trinity_')then
          -- Avoid save hooks and inventory IDs. The host checks and reduces
          -- this row before it can enter the scoring worker.
          local key=card.config.center.key
          local item={uid=tostring(card.sort_id),save={save_fields={center=key},facing=card.facing,
            ability=card.ability,edition=card.edition}}
          local ok,snapshot=pcall(C.copy,item)
          if ok then m.coop_jokers[#m.coop_jokers+1]=snapshot end
          local r=G.GAME.current_round
          if key=='j_idol' and r.idol_card then m.coop_idol_id=r.idol_card.id;m.coop_idol_suit=r.idol_card.suit end
          if key=='j_ancient' and r.ancient_card then m.coop_ancient_suit=r.ancient_card.suit end
        end
      end
    end
    if next(hidden)then
      for i=#m.jokers,1,-1 do if hidden[m.jokers[i].uid]then table.remove(m.jokers,i)end end
    end
    if co.owned and co.owned.key=='trader'and co.revealed then
      m.coop_hand={};for _,card in ipairs(G.hand.cards)do m.coop_hand[#m.coop_hand+1]={uid=uid(card)}end
    end
  end
  return m
end
local resource_pending=T.resource_pending
function T.resource_pending()
  local co=live()
  if co and(co.pending or co.votes[T.me]or next(co.picks))then return true end
  return resource_pending()
end
function T.coop_reveal()local co=live();return co and co.owned and co.owned.key=='trader'and co.revealed end
local apply_mail=T.apply_mail
function T.apply_mail()
  local co=(T.active()or T.coop_native_fixture)and live();local events={}
  for _,m in ipairs(co and T.view.players[T.me]and T.view.players[T.me].mail or {})do
    if m.coop_action and m.kind=='money'and not(G.GAME.trinity_mail and G.GAME.trinity_mail[m.id])then events[#events+1]=m end
  end
  if co and not T.pending_action and not G.CONTROLLER.locked then
    G.GAME.trinity_mail=G.GAME.trinity_mail or {}
    for _,m in ipairs(T.view.players[T.me]and T.view.players[T.me].mail or {})do
      if m.kind=='coop_swap'and not G.GAME.trinity_mail[m.id]then
        local outgoing
        for _,card in ipairs(G.hand.cards)do if uid(card)==m.swap.out.uid then outgoing=card;break end end
        if not outgoing then T.error('Trade paused: original card is not in your hand');return end
        local incoming=clone(m.swap.incoming,false)
        G.playing_card=(G.playing_card or #G.playing_cards)+1;incoming.playing_card=G.playing_card
        -- Construct before deleting anything; exchange one real deck member for one.
        T.motion.depart(outgoing,m.swap.with);T.motion.arrive(incoming,m.swap.with)
        outgoing:remove_from_deck();outgoing:remove()
        incoming:add_to_deck();G.playing_cards[#G.playing_cards+1]=incoming;G.hand:emplace(incoming)
        incoming.ability.trinity_coop_uid=m.swap.incoming.uid;registry[m.swap.incoming.uid]=incoming
        if G.GAME.blind then G.GAME.blind:debuff_card(incoming)end
        G.GAME.trinity_mail[m.id]=true;T.save_deferred=true
        playing_card_joker_effects({incoming})
      end
    end
  end
  if co and not T.pending_action and not T.local_scoring and not G.CONTROLLER.locked then
    G.GAME.trinity_mail=G.GAME.trinity_mail or {}
    local level_changed=false
    for _,m in ipairs(T.view and T.view.players and T.view.players[T.me]and T.view.players[T.me].mail or {})do
      if m.kind=='coop_level'and not G.GAME.trinity_mail[m.id]then
        local hand=m.hand
        local amt=m.amount
        if type(hand)=='string'and G.GAME.hands and G.GAME.hands[hand]and type(amt)=='number'and amt==amt and amt%1==0 and amt>0 and amt<=1000 then
          T.all_hands_applying=true
          -- Book first: a failing message must not add the level again.
          G.GAME.trinity_mail[m.id]=true;level_changed=true
          local own=ensure_own_levels()
          own[hand]=C.own_after(own[hand] or G.GAME.hands[hand].level,amt)
          local ok,err=pcall(function()
            if not all_hands_view()and level_up_hand then level_up_hand(nil,hand,true,amt)end
            local slot_card=T.coop_slot_card()
            local hname=localize and localize(hand,'poker_hands')or hand
            local text=T.loc and T.loc('coop_level_up',hname,amt)or (hname..' +'..amt)
            if slot_card and card_eval_status_text then
              card_eval_status_text(slot_card,'extra',nil,nil,nil,{message=text,colour=G.C.BLUE})
              slot_card:juice_up(.4,.3)
            elseif attention_text then
              attention_text{text=text,scale=.7,hold=1.2,align='cm',major=G.jokers or G.ROOM_ATTACH,backdrop_colour=G.C.BLUE,colour=G.C.UI.TEXT_LIGHT}
            end
          end)
          T.all_hands_applying=nil
          if not ok and T.debug then T.debug('All Hands In message: %s',tostring(err))end
        else
          G.GAME.trinity_mail[m.id]=true
        end
      end
    end
    if level_changed then T.all_hands_sync();T.save_deferred=true end
  end
  local result=apply_mail()
  for _,m in ipairs(events)do if G.GAME.trinity_mail and G.GAME.trinity_mail[m.id]then
    if m.coop_action=='buy'then
      T.coop_slot_update()
      local bought=T.coop_slot_card()
      if bought then
        G.GAME.current_round.jokers_purchased=(G.GAME.current_round.jokers_purchased or 0)+1
        SMODS.calculate_context{buying_card=true,card=bought}
      end
      T.all_hands_sync()
    elseif m.coop_action=='sell'then
      local c=T.coop_slot_card()
      local temporary=false
      if not c and m.coop_card then
        c=Card(0,0,G.CARD_W,G.CARD_H,nil,G.P_CENTERS['j_trinity_coop_'..m.coop_card.key],{bypass_discovery_center=true})
        c.trinity_team=true;c.states.visible=false;temporary=true
      end
      if c then SMODS.calculate_context{selling_card=true,card=c}end
      if temporary then remove_virtual(c)end
      T.all_hands_sync()
    elseif m.coop_action=='reroll'then SMODS.calculate_context{reroll_shop=true,cost=-m.amount}end
  end end
  return result
end
function T.coop_capture_selection(pending)
  if pending then
    pending.coop_cards={};pending.coop_levels={}
    local selected={};for _,card in ipairs(G.hand.highlighted)do selected[#selected+1]=card end
    table.sort(selected,function(a,b)return a.T.x==b.T.x and a.sort_id<b.sort_id or a.T.x<b.T.x end)
    for _,card in ipairs(selected)do pending.coop_cards[#pending.coop_cards+1]=T.coop_snapshot(card)end
    local co=live()
    local handshake=co and co.owned and co.owned.key=='handshake'
    for category,hand in pairs(G.GAME.hands)do
      local level={chips=hand.chips,mult=hand.mult}
      if handshake then level.played=hand.played;level.played_this_round=hand.played_this_round;level.visible=hand.visible end
      pending.coop_levels[category]=level
    end
  end
end
function T.coop_begin_native(grant)
  T.coop_capture_selection(T.pending_action)
  T.coop_borrowed={}
  for _,item in ipairs(grant.coop_borrowed or {})do
    local c=clone(item,true);c.facing='front';c.sprite_facing='front';c.trinity_borrowed=true
    T.motion.arrive(c,T.motion.owner(item.uid));G.jokers:emplace(c);T.coop_borrowed[#T.coop_borrowed+1]=c
  end
  local mania=T.coop_slot_card()
  if grant.coop_mania and mania then
    mania:juice_up(.5,.4)
    attention_text{ text=localize{type='name_text',set='Joker',key='j_trinity_coop_mania'}..'!',scale=.8,hold=1.5,align='cm',major=G.jokers,colour=G.C.GREEN}
  end
end
function T.coop_finish_native(silent)
  for _,card in ipairs(T.coop_borrowed or {})do
    if not silent and not card.REMOVED and not card.removed then T.motion.depart(card,T.motion.owner(card.ability.trinity_coop_uid))end
    remove_virtual(card)
  end
  T.coop_borrowed=nil
end
local areas=SMODS.get_card_areas
function SMODS.get_card_areas(kind,context)
  local out=areas(kind,context)
  -- Game:delete clears CardAreas while Jokers are still being removed, so a
  -- slot that survived that pass no longer has a cards field. Testing the
  -- slot first (and before live()) keeps the native poker evaluator safe.
  local slot=T.coop_slot_area()
  if kind=='jokers'and slot and #slot.cards>0 and not T.coop_evaluating and live()then out[#out+1]=slot end
  return out
end
-- Match native opaque card stock and corner coverage once per atlas upload.
-- Generated source PNGs remain untouched; no original texture ships with the mod.
function T.prepare_coop_atlas(atlas)
  atlas=atlas or G.ASSET_ATLAS.trinity_coop_jokers
  if not atlas or not atlas.image_data or atlas.trinity_native_image==atlas.image then return end
  local original=G.ASSET_ATLAS.Joker;local path
  for _,v in ipairs(G.asset_atli or {})do if original and v.name==original.name then path=v.path;break end end
  if not path then return end
  local native=love.image.newImageData(path);local data=atlas.image_data:clone()
  local scale=data:getHeight()/95;local cols=math.max(1,math.floor(data:getWidth()/(71*scale)+.5));local native_scale=native:getWidth()/710
  for col=0,cols-1 do for y=0,95*scale-1 do for x=0,71*scale-1 do
    local r,g,b,a=data:getPixel(col*71*scale+x,y)
    local nr,ng,nb,coverage=native:getPixel(math.floor(x/scale*native_scale),math.floor(y/scale*native_scale))
    if math.min(r,g,b)>=.94 then r,g,b=1,1,1 end
    if x<3*scale or x>=68*scale or y<3*scale or y>=92*scale then r,g,b=nr,ng,nb end
    data:setPixel(col*71*scale+x,y,r,g,b,a*coverage)
  end end end
  if atlas.trinity_native_data then atlas.trinity_native_data:release()end
  atlas.image:replacePixels(data);atlas.trinity_native_data=data;atlas.trinity_native_image=atlas.image;native:release()
end
SMODS.Atlas{key='coop_jokers',path='coop_jokers.png',px=71,py=95,
  inject=function(self)SMODS.Atlas.inject(self);T.prepare_coop_atlas(G.ASSET_ATLAS[self.key])end}
for i,key in ipairs(C.keys)do
  SMODS.Joker{key='coop_'..key,atlas='coop_jokers',pos={x=i-1,y=0},rarity=4,cost=100,unlocked=true,discovered=true,
    blueprint_compat=false,eternal_compat=false,perishable_compat=false,
    loc_vars=function(self,info,card)return {vars=T.coop_joker_vars(key)}end,
    in_pool=function()return false end,calculate=function()end}
end
local function clear_tag(field)
  local box=T[field];T[field]=nil
  if box and not box.REMOVED then box:remove()end
end
local function clear_tags()clear_tag('coop_label');clear_tag('coop_price')end
local function tag(card,align,y,value,scale,colour,fill)
  return UIBox{definition={n=G.UIT.ROOT,config={align='cm',colour=darken(G.C.BLACK,.2),shadow=true,r=.05,padding=.04},nodes={
      {n=G.UIT.R,config={align='cm',colour=fill or lighten(G.C.BLACK,.1),r=.1,emboss=.05,padding=.05},nodes={
        {n=G.UIT.T,config={text=value,scale=scale,colour=colour,shadow=true}}}}}},
    config={align=align,offset={x=0,y=y},major=card,bond='Weak'}}
end
-- The slot is free at once; only the detached picture dissolves like a sold Joker.
local function retire(card)
  T.coop_slot:remove_card(card);T.motion.passive(card)
  for _,name in ipairs({'h_popup','use_button'})do if card.children[name]then card.children[name]:remove();card.children[name]=nil end end
  card:start_dissolve()
end
local function clean_slot()
  local area=T.coop_slot;T.coop_slot=nil
  if area and not area.REMOVED and area.cards then
    for i=#area.cards,1,-1 do remove_virtual(area.cards[i])end;area:remove()
  end
  clear_tags();T.coop_slot_signature=nil;T.coop_card_signature=nil
end
function T.coop_remove()
  T.all_hands_restore_own()
  T.coop_finish_native(true);clean_slot()
  if T.coop_worker then for _,card in ipairs(T.coop_worker.cards or {})do remove_virtual(card)end end
  T.coop_worker=nil;T.coop_fault=nil
end
local leave=T.leave
function T.leave()T.coop_remove();return leave()end
local card_click=Card.click
function Card:click(...)
  if self.trinity_team then if G.FUNCS.trinity_coop_menu then G.FUNCS.trinity_coop_menu()end;return end
  return card_click(self,...)
end
local card_sell=Card.sell_card
function Card:sell_card(...)
  if self.trinity_team then if G.FUNCS.trinity_coop_menu then G.FUNCS.trinity_coop_menu()end;return end
  return card_sell(self,...)
end
local set_cost=Card.set_cost
function Card:set_cost(...)
  local result=set_cost(self,...)
  if self.trinity_team and self.trinity_team_share then
    local count=#T.coop_ids();self.cost=self.trinity_team_share*count;self.sell_cost=math.floor(self.trinity_team_share/2)*count
  end
  return result
end
-- The team Joker belongs to everyone, so it never sits in anybody's Joker row.
-- It lives at the shared deck: above it when the team panel leaves room,
-- otherwise in the gap to its left. Both stay clear of the hand, shop and Blinds.
local slot_scale,slot_narrow=.62,.47
local align_cards=CardArea.align_cards
function CardArea:align_cards(...)
  if self.trinity_team_layout then return end
  return align_cards(self,...)
end
local function place_slot()
  local area,c=T.coop_slot,T.coop_slot_card()
  if not G.deck then return end
  local deck=G.deck.T
  local top=G.consumeables and G.consumeables.T.y+G.consumeables.T.h or 0
  if T.preview_box and not T.preview_box.REMOVED then top=T.preview_box.T.y+T.preview_box.T.h end
  -- On the Blind screen the gap beside the deck belongs to the Boss Blind.
  local fits=math.min(slot_scale,(deck.y-top-.75)/G.CARD_H)
  local above=fits>=(G.STATE==G.STATES.BLIND_SELECT and .3 or slot_scale)
  local scale=above and fits or slot_narrow
  local w,h=G.CARD_W*scale,G.CARD_H*scale
  area.T.w=w;area.T.h=h
  if above then area.T.x=deck.x+(deck.w-w)/2;area.T.y=deck.y-.3-h
  else area.T.x=deck.x+.2-w;area.T.y=deck.y+deck.h-.35-h end
  if c then c.T.w=w;c.T.h=h end
  if c and not c.states.drag.is then c.T.x=area.T.x;c.T.y=area.T.y;c.T.r=0 end
end
function T.coop_slot_update()
  T.prepare_coop_atlas()
  if T.coop_slot and(T.coop_slot.REMOVED or not T.coop_slot.cards)then clean_slot()end
  local co=live()
  if not co or not G.jokers then if T.coop_slot then clean_slot()end;return end
  if not T.coop_slot then
    T.coop_slot=CardArea(G.deck and G.deck.T.x or 0,G.deck and G.deck.T.y or 0,G.CARD_W*slot_scale,G.CARD_H*slot_scale,{card_limit=1,type='joker',highlight_limit=0,no_card_count=true})
    T.coop_slot.trinity_team_layout=true
    T.coop_slot.ARGS.invisible_area_types={joker=1}
  end
  local owned=co.owned or G.STATE==G.STATES.SHOP and co.offer
  local offer=owned and not co.owned
  local card_sig=owned and owned.key..':'..tostring(owned.edition)..':'..owned.share or 'empty'
  local sig=card_sig..':'..tostring(offer)
  if T.coop_slot_signature~=sig then
    local c=T.coop_slot_card()
    -- Buying keeps the very same card on the table; only its price tag goes.
    local kept=c and T.coop_card_signature==card_sig
    clear_tags()
    if not kept then
      for i=#T.coop_slot.cards,1,-1 do retire(T.coop_slot.cards[i])end
      c=nil
    end
    if owned and not c then
      local sort=G.sort_id
      c=Card(T.coop_slot.T.x,T.coop_slot.T.y,G.CARD_W*slot_scale,G.CARD_H*slot_scale,nil,G.P_CENTERS['j_trinity_coop_'..owned.key],{bypass_discovery_center=true})
      G.sort_id=sort;c.sort_id=-c.ID
      c.trinity_team=true;c.trinity_team_share=owned.share;c.added_to_deck=false
      c.states.drag.can=false;c.cost=owned.share*#T.coop_ids();c.sell_cost=math.floor(owned.share/2)*#T.coop_ids()
      if owned.edition then c:set_edition({[owned.edition]=true},true,true)end
      T.coop_slot:emplace(c);c:start_materialize()
    elseif kept and not offer then c:juice_up(.5,.4);play_sound('card1')end
    -- The price hangs above the card, as in the shop, until the team has bought it.
    if offer then T.coop_price=tag(c,'tm',-.02,'$'..owned.share,.34,G.C.MONEY)
    elseif owned then T.coop_label=tag(c,'tm',-.02,T.loc('coop_entry'),.28,G.C.WHITE,G.C.GREEN)end
    T.coop_slot_signature=sig;T.coop_card_signature=card_sig
  end
  place_slot()
end
local use_sell=G.UIDEF.use_and_sell_buttons
function G.UIDEF.use_and_sell_buttons(card)
  if card.trinity_team then return {n=G.UIT.ROOT,config={align='cm',padding=.05,colour=G.C.CLEAR},nodes={UIBox_button{button='trinity_coop_menu',label={T.loc('coop_short')},minw=1,minh=.4,scale=.3,colour=G.C.GREEN}}}end
  return use_sell(card)
end
-- Bounded native classification job. Native Card objects are created once, not per candidate/frame.
local function isolated_random(rng,fn,...)
  local random,seed=math.random,math.randomseed
  math.random=function(a,b)if a==nil then return rng:random()elseif b==nil then return rng:random(a)else return rng:random(a,b)end end
  -- Native pseudoseed returns fractional seeds; preserve their entropy.
  math.randomseed=function(value)rng:setSeed(math.floor((value%1)*4294967296),math.floor(value)%4294967296)end
  local ok,result=pcall(fn,...);math.random=random;math.randomseed=seed
  if not ok then error(result)end;return result
end
local function descriptor(card,index)
  local edition;for _,key in ipairs({'foil','holo','polychrome','negative'})do if card.edition and card.edition[key]then edition=key;break end end
  local seen=card.facing=='front'
  return {id=index,front=seen and card.config.card_key or nil,center=seen and card.config.center.key or nil,edition=seen and edition or nil,seal=seen and card.seal or nil,debuff=card.debuff==true}
end
function T.coop_start_hand_job(h)
  local w={cards={},owner={},values={},levels=h.levels,indices={},round=h.round,volley=h.volley,revision=h.revision,best_rank=math.huge,best_score=-1,owners=0,tested=0}
  w.jokers={}
  local order={};for id in pairs(h.hands)do order[#order+1]=id end;table.sort(order)
  for _,id in ipairs(order)do
    if #h.hands[id]>0 then
      w.owners=w.owners+1
      local row=h.rows and h.rows[id]
      for _,joker in ipairs(row and row.jokers or {})do
        w.jokers[#w.jokers+1]={seat=row.seat,owner=row.owner,joker=joker}
      end
    end
    for _,item in ipairs(h.hands[id])do
      local sort=G.sort_id;local c=clone(item,true);G.sort_id=sort;c.sort_id=-c.ID;c.states.visible=false;c.trinity_display_only=true
      w.cards[#w.cards+1]=c;w.owner[#w.cards]=id
    end
  end
  w.size=math.min(5,#w.cards);for i=1,w.size do w.indices[i]=i end
  if w.size==0 or w.owners<2 then w.done=true end
  -- Read each native card's numeric modifiers only once. No money/destruction/end-round effects.
  local saved_jokers=G.jokers.cards;G.jokers.cards={};T.coop_evaluating=true
  local rng=G.GAME.pseudorandom;G.GAME.pseudorandom=copy_table(rng)
  local seed_function=pseudoseed;local probabilities=G.GAME.probabilities;G.GAME.probabilities={normal=1}
  pseudoseed=function(seed,...)if type(seed)=='string'then seed='trinity_handshake:'..tostring(T.run_id)..':'..h.round..':'..h.volley..':'..seed end;return seed_function(seed,...)end
  local ok,err=pcall(function()
    for i,c in ipairs(w.cards)do
      w.values[i]={chips=c.debuff and 0 or c:get_chip_bonus(),mult=c.debuff and 0 or c:get_chip_mult(),xmult=c.debuff and 1 or c:get_chip_x_mult(),
        edition=c.debuff and {}or c.edition or {},repeats=not c.debuff and c.seal=='Red'and 2 or 1}
    end
  end)
  G.jokers.cards=saved_jokers;G.GAME.pseudorandom=rng;pseudoseed=seed_function;G.GAME.probabilities=probabilities;T.coop_evaluating=false
  if not ok then for _,c in ipairs(w.cards)do remove_virtual(c)end;error(err)end
  return w
end
local start_hand_job=T.coop_start_hand_job
function T.coop_start_hand_job(h)
  local seed=1+math.floor(C.random(tostring(T.run_id)..':'..h.round,'handshake:'..h.volley)*2147483646)
  local rng=love.math.newRandomGenerator(seed)
  local w=isolated_random(rng,start_hand_job,h);w.random=rng;return w
end
local function candidate(w,indices,known)
  indices=indices or w.indices
  local cards={};local lookup={}
  for _,index in ipairs(indices)do cards[#cards+1]=w.cards[index];lookup[w.cards[index]]=index end
  local category,scoring,rank
  if known then category=known;rank=w.ranks[known];scoring=cards
  else
    local hands=evaluate_poker_hand(cards)
    for i,key in ipairs(G.handlist)do if hands[key]and hands[key][1]then category=key;scoring=hands[key][1];rank=i;break end end
  end
  if not category or rank>w.best_rank then return end
  local base=w.levels[category]or G.GAME.hands[category];local chips,mult=base.chips,base.mult;local steps={}
  local included={};for _,card in ipairs(scoring)do included[card]=true end
  for position,card in ipairs(cards)do if included[card]or SMODS.always_scores(card)then
    local v=w.values[lookup[card]]
    for _=1,v.repeats do
      chips=chips+v.chips+(v.edition.chips or 0);mult=(mult+v.mult+(v.edition.mult or 0))*math.max(1,v.xmult or 1)*(v.edition.x_mult or 1)
      steps[#steps+1]={card=position,chips=chips,mult=mult,value=v}
    end
  end end
  local score=math.floor(G.GAME.current_scoring_calculation:func(chips,mult))
  if rank<w.best_rank or score>w.best_score then
    if #w.jokers>0 then
      w.best_cards=cards;w.best_values={}
      for i,c in ipairs(cards)do w.best_values[i]=w.values[lookup[c]]end
    end
    w.best_rank=rank;w.best_score=score;w.best={score=score,chips=chips,mult=mult,category=category,round=w.round,volley=w.volley,frame={hand={},play={},jokers={}},
      base_chips=base.chips,base_mult=base.mult,steps={}}
    for i,card in ipairs(cards)do local d=descriptor(card,i);d.owner=w.owner[lookup[card]];w.best.frame.play[i]=d end
    for i,s in ipairs(steps)do local v=s.value
      w.best.steps[i]={card=s.card,chips=s.chips,mult=s.mult,add_chips=v.chips+(v.edition.chips or 0),add_mult=v.mult+(v.edition.mult or 0),xmult=math.max(1,v.xmult or 1)*(v.edition.x_mult or 1)}
    end
  end
end
local function choose(pool,n,callback)
  local selected={}
  local function visit(at,left)
    if left==0 then callback(selected);return end
    for i=at,#pool-left+1 do selected[n-left+1]=pool[i];visit(i+1,left-1)end
  end
  if #pool>=n then visit(1,n)end
end
local function job_generator(w)
  local lookup={};for i,c in ipairs(w.cards)do lookup[c]=i end
  local function emit(items,known)
    local indices={};for _,c in ipairs(items)do indices[#indices+1]=lookup[c]end;table.sort(indices)
    candidate(w,indices,known);w.tested=w.tested+1;coroutine.yield()
  end
  local function full()choose(w.cards,w.size,function(items)emit(items)end)end
  if w.exhaustive or #w.cards<5 then full();return end
  local allowed={['Flush Five']=true,['Flush House']=true,['Five of a Kind']=true,['Straight Flush']=true,['Four of a Kind']=true,['Full House']=true,Flush=true,Straight=true,['Three of a Kind']=true,['Two Pair']=true,Pair=true,['High Card']=true}
  w.ranks={};for rank,name in ipairs(G.handlist)do w.ranks[name]=rank;if not allowed[name]then full();return end end
  -- Native same-rank and same-suit groups prune impossible subsets. Every new
  -- structural pattern is still classified by the game's own poker evaluator.
  local fives=get_X_same(5,w.cards,true)
  for _,group in ipairs(fives)do choose(group,5,function(items)emit(items)end)end
  if w.best_rank==w.ranks['Flush Five']then w.pruned=true;return end
  local flushes={}
  for _,suit in ipairs({'Spades','Hearts','Clubs','Diamonds'})do
    local group={};for _,c in ipairs(w.cards)do if c:is_suit(suit,nil,true)then group[#group+1]=c end end
    if #group>=5 then flushes[#flushes+1]=group end
  end
  local function houses(pool)
    local threes,twos=get_X_same(3,pool,true),get_X_same(2,pool,true)
    for _,a in ipairs(threes)do for _,b in ipairs(twos)do if a[1]:get_id()~=b[1]:get_id()then
      choose(a,3,function(first)choose(b,2,function(second)emit{first[1],first[2],first[3],second[1],second[2]}end)end)
    end end end
  end
  for _,pool in ipairs(flushes)do houses(pool)end
  if w.best_rank<=w.ranks['Five of a Kind']then w.pruned=true;return end
  for _,pool in ipairs(flushes)do
    local groups=get_X_same(1,pool,true)
    choose(groups,5,function(pattern)
      local sample={};for i,g in ipairs(pattern)do sample[i]=g[1]end
      local evaluated=evaluate_poker_hand(sample)
      local straight=evaluated['Straight Flush']and evaluated['Straight Flush'][1]
      w.patterns=(w.patterns or 0)+1;coroutine.yield()
      if straight then
        local selection={}
        local function variants(i)
          if i==6 then emit(selection,'Straight Flush');return end
          for _,card in ipairs(pattern[i])do selection[i]=card;variants(i+1)end
        end
        variants(1)
      end
    end)
  end
  if w.best_rank<=w.ranks['Straight Flush']then w.pruned=true;return end
  for _,group in ipairs(get_X_same(4,w.cards,true))do choose(group,4,function(quads)
    local selected={};for _,c in ipairs(quads)do selected[c]=true end
    for _,kicker in ipairs(w.cards)do if not selected[kicker]then emit{quads[1],quads[2],quads[3],quads[4],kicker}end end
  end)end
  if w.best_rank<=w.ranks['Four of a Kind']then w.pruned=true;return end
  houses(w.cards)
  if w.best_rank<=w.ranks['Full House']then w.pruned=true;return end
  if #flushes>0 then
    -- Higher categories have been exhausted. All five cards of this native suit
    -- group score as a Flush, so only numeric card bonuses vary between subsets.
    for _,pool in ipairs(flushes)do choose(pool,5,function(items)emit(items,'Flush')end)end
    w.pruned=true;return
  end
  full()
end
function T.coop_step_hand_job(w,budget)
  local until_time=love.timer.getTime()+(budget or .002)
  local original=G.jokers.cards;G.jokers.cards={};T.coop_evaluating=true
  local ok,err=pcall(function()
    if not w.co then w.co=coroutine.create(function()
      job_generator(w)
      if w.best and #w.jokers>0 then T.score_handshake_jokers(w)end
    end)end
    while not w.done and love.timer.getTime()<until_time do
      local resumed,error_text=coroutine.resume(w.co);assert(resumed,error_text)
      if coroutine.status(w.co)=='dead'then w.done=true end
    end
  end)
  G.jokers.cards=original;T.coop_evaluating=false
  if not ok then error(err)end
  return w.done
end
local step_hand_job=T.coop_step_hand_job
function T.coop_step_hand_job(w,budget)return isolated_random(w.random,step_hand_job,w,budget)end
function T.coop_runtime_update()
  T.coop_slot_update()
  T.all_hands_sync()
  if not live()or not T.is_host()then return end
  local s=T.authority;local h=s and s.coop and s.coop.handshake
  if not h or next(h.waiting)and not h.prepared then return end
  if T.coop_worker and T.coop_worker.revision~=h.revision then for _,card in ipairs(T.coop_worker.cards)do remove_virtual(card)end;T.coop_worker=nil end
  if not T.coop_worker then T.coop_worker=T.coop_start_hand_job(h)end
  local w=T.coop_worker
  if not w.done then T.coop_step_hand_job(w)end
  if w.done and not next(h.waiting)then
    local result=w.best or {score=0,category='High Card',round=h.round,volley=h.volley,frame={hand={},play={},jokers={}}}
    for _,card in ipairs(w.cards)do remove_virtual(card)end;T.coop_worker=nil
    assert(T.A.finish_team_hand(s,result))
    if s.presentation then T.sequence.advance(s,T.members)end
    T.publish();T.save_deferred=true
  end
end
local runtime_update=T.coop_runtime_update
function T.coop_runtime_update()
  if T.coop_fault then return end
  local ok,err=xpcall(runtime_update,debug.traceback)
  if not ok then
    T.coop_fault=tostring(err)
    if T.coop_worker then for _,card in ipairs(T.coop_worker.cards)do pcall(remove_virtual,card)end;T.coop_worker=nil end
    T.error('Team Joker paused safely: '..tostring(err))
  end
end
