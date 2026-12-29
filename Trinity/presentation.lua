-- Native, sequential hands. Observers replay presentation events, never scoring.
local T=TRINITY
local Q=T.sequence
local function now()return G.TIMERS.REAL end
-- Observers replay the owner's tape slower than real time. This is a playback
-- rate, never Balatro's own speed setting: its options cycle only knows
-- 0.5/1/2/4 and turns any other value into a nil write (see repair_gamespeed).
-- Everyone waits for every replay. One slowed-down teammate hand is nice to
-- watch; with three or four seats the same slow motion adds up to dead time.
local SLOWMO,TAIL=.75,.3
function T.replay_speed(seats)return seats>2 and 1 or SLOWMO end
local retire -- ends a stage visibly; defined with the display below
local function key(round,volley)return tostring(T.run_id)..':'..round..':'..volley end
local function seat_ids()return T.visual.seats(T.view and T.view.players)end
local function passive(c)
  c.trinity_hover_ok=false
  for _,state in ipairs({'click','drag','hover','collide'})do c.states[state].can=false end
  if c.states.focus then c.states.focus.can=false end
  c.no_ui=true
  if c.config then c.config.h_popup=nil end
  if c.children and c.children.h_popup then
    c.children.h_popup:remove();c.children.h_popup=nil
  end
end
local function allow_hover(c)
  c.trinity_hover_ok=true
  c.states.click.can=false;c.states.drag.can=false
  if c.states.focus then c.states.focus.can=false end
  c.states.hover.can=true;c.states.collide.can=true
  c.no_ui=false;c.bypass_lock=true;c.bypass_discovery_center=true;c.bypass_discovery_ui=true
end
local function clear_hover(c)
  if not c then return end
  passive(c)
  if c.stop_hover then c:stop_hover() end
  local ctrl=G and G.CONTROLLER
  if ctrl and ctrl.hovering and ctrl.hovering.target==c then
    c.states.hover.is=false;ctrl.hovering.target=nil
  end
  if ctrl and ctrl.cursor_hover and ctrl.cursor_hover.target==c then
    ctrl.cursor_hover.target=nil
  end
end
local function clear_display_hover(display)
  if not display then return end
  for _,area in ipairs(display.areas or {})do
    for _,c in ipairs(area.cards or {})do clear_hover(c) end
  end
  for _,item in ipairs(display.leaving or {})do clear_hover(item.card) end
end
local skip_ability={
  name=true,set=true,effect=true,order=true,bonus=true,forced_selection=true,
  h_mult=true,h_x_mult=true,h_dollars=true,p_dollars=true,
  x_chips=true,h_chips=true,h_x_chips=true,
  card_limit=true,extra_slots_used=true,hands_played_at_create=true,
  trinity_coop_uid=true,blueprint_compat_ui=true,blueprint_compat_check=true,
  queue_negative_removal=true,debuff_sources=true,extra_enhancement=true,consumeable=true,
}
local function ability_sig(v)
  local tv=type(v)
  if tv~='table' then return tv..':'..tostring(v) end
  local keys={};for k in pairs(v) do keys[#keys+1]=k end;table.sort(keys)
  local parts={};for i,k in ipairs(keys) do parts[i]=k..'='..ability_sig(v[k]) end
  return '{'..table.concat(parts,',')..'}'
end
local function apply_ability(dst,src,depth)
  if type(dst)~='table' or type(src)~='table' then return end
  depth=depth or 0;if depth>2 then return end
  for k,v in pairs(src) do
    if not (depth==0 and (skip_ability[k] or type(k)=='string' and k:match('^perma_'))) then
      if type(v)=='table' then
        if type(dst[k])~='table' then dst[k]={} end
        apply_ability(dst[k],v,depth+1)
      else dst[k]=v end
    end
  end
end
local function refresh_popup(c)
  if not (c.children and c.children.h_popup and not c.no_ui and c.facing=='front') then return end
  c.children.h_popup:remove();c.children.h_popup=nil
  c.ability_UIBox_table=c:generate_UIBox_ability_table()
  c.config.h_popup=G.UIDEF.card_h_popup(c)
  c.config.h_popup_config=c:align_h_popup()
  if Node and Node.hover then Node.hover(c) end
end
local function dummy_array(n)
  local t={};for i=1,n do t[i]=false end;return t
end
local native_gen_ui=Card.generate_UIBox_ability_table
if native_gen_ui then
  function Card:generate_UIBox_ability_table(...)
    local ctx=self.trinity_display_only and self.trinity_jctx
    if not ctx or self.no_ui then return native_gen_ui(self,...) end
    local orig_game,orig_jokers,orig_deck,orig_playing=G.GAME,G.jokers,G.deck,G.playing_cards
    local smods=rawget(_G,'SMODS')
    local orig_prob=smods and smods.get_probability_vars
    local proxy={}
    if ctx.dollars~=nil then proxy.dollars=ctx.dollars end
    if ctx.dollar_buffer~=nil then proxy.dollar_buffer=ctx.dollar_buffer end
    if ctx.start_deck~=nil then proxy.starting_deck_size=ctx.start_deck end
    if ctx.tarot~=nil then
      proxy.consumeable_usage_total=setmetatable({tarot=ctx.tarot},orig_game and orig_game.consumeable_usage_total and {__index=orig_game.consumeable_usage_total} or nil)
    end
    if ctx.planets~=nil then
      local usage={};for i=1,ctx.planets do usage['p'..i]={set='Planet'} end
      proxy.consumeable_usage=usage
    end
    if ctx.prob~=nil then proxy.probabilities={normal=ctx.prob} end
    if ctx.mail_rank or ctx.idol_rank or ctx.ancient_suit or ctx.castle_suit or ctx.idol_suit then
      local cr={}
      if ctx.mail_rank then cr.mail_card={rank=ctx.mail_rank} end
      if ctx.ancient_suit then cr.ancient_card={suit=ctx.ancient_suit} end
      if ctx.castle_suit then cr.castle_card={suit=ctx.castle_suit} end
      if ctx.idol_rank or ctx.idol_suit then cr.idol_card={rank=ctx.idol_rank or 'Ace',suit=ctx.idol_suit or 'Spades'} end
      proxy.current_round=setmetatable(cr,orig_game and orig_game.current_round and {__index=orig_game.current_round} or nil)
    end
    G.GAME=setmetatable(proxy,orig_game and {__index=orig_game} or nil)
    if ctx.jokers~=nil then G.jokers=setmetatable({cards=dummy_array(ctx.jokers)},{__index=orig_jokers}) end
    if ctx.deck~=nil then G.deck=setmetatable({cards=dummy_array(ctx.deck)},{__index=orig_deck}) end
    if ctx.playing~=nil then G.playing_cards=dummy_array(ctx.playing) end
    if ctx.prob~=nil and smods and orig_prob then
      smods.get_probability_vars=function(_,num,den,_,_,no_mod)
        if no_mod then return num,den end
        return num*ctx.prob,den
      end
    end
    local ok,r1,r2,r3=pcall(native_gen_ui,self,...)
    G.GAME=orig_game;G.jokers=orig_jokers;G.deck=orig_deck;G.playing_cards=orig_playing
    if smods then smods.get_probability_vars=orig_prob end
    -- A Joker that cannot live with the owner's numbers is shown with the local ones.
    if not ok then return native_gen_ui(self,...) end
    return r1,r2,r3
  end
end
-- Keep display-only cards from running center update callbacks or overwriting
-- the owner's scaling/context values with the viewer's own G.GAME/G.jokers.
local native_card_update=Card.update
if native_card_update then
  function Card:update(dt,...)
    if self.trinity_display_only then
      if self.flipping=='f2b' and self.VT and self.VT.w<=0 then self.sprite_facing='back';if self.pinch then self.pinch.x=false end end
      if self.flipping=='b2f' and self.VT and self.VT.w<=0 then self.sprite_facing='front';if self.pinch then self.pinch.x=false end end
      if not (self.states and self.states.focus and self.states.focus.is) and self.children and self.children.focused_ui then
        self.children.focused_ui:remove();self.children.focused_ui=nil
      end
      return
    end
    return native_card_update(self,dt,...)
  end
end
-- CardArea:set_ranks re-enables drag and collide on joker/hand areas.
local native_set_ranks=CardArea.set_ranks
if native_set_ranks then
  function CardArea:set_ranks(...)
    native_set_ranks(self,...)
    for _,c in ipairs(self.cards or {})do
      if c.trinity_display_only then
        if c.trinity_hover_ok then allow_hover(c) else passive(c) end
      end
    end
  end
end
local function record(e)
  local tape=T.native_tape
  if not tape or not T.local_scoring or #tape.events>=Q.max_events then return end
  tape.table=math.max(tape.table or 0,G.play and #G.play.cards or 0)
  e.at=now()-tape.at;e=Q.clean_event(e)
  if e then tape.events[#tape.events+1]=e end
end
local function target(c)
  if T.coop_slot_card and T.coop_slot_card()==c then return 'coop',1 end
  for _,area in ipairs({'play','jokers','hand'})do
    for i,card in ipairs(G[area] and G[area].cards or {})do if card==c then if area=='hand'then return area,1 end;return area,i,c.sort_id end end
  end
end
local native_status=card_eval_status_text
local function visible_status(extra)
  -- Every player reads team bonuses in the own language.
  local msg=tostring(extra and extra.message or '')
  local chain,amount=msg:match('^trinity_chain:(.-):(.+)$')
  if chain then
    local localized={}
    for k,v in pairs(extra) do localized[k]=v end
    localized.message=T.chain_name(chain)..' '..amount
    return localized
  end
  local jkey,jkind,jamt=msg:match('^trinity_joker:([%w_]+):(%w+):(.+)$')
  if jkey and T.joker_effect_text then
    local localized={}
    for k,v in pairs(extra) do localized[k]=v end
    localized.message=T.joker_effect_text(jkey,jkind,jamt)
    return localized
  end
  if msg=='trinity_coop_entry' then
    local localized={}
    for k,v in pairs(extra) do localized[k]=v end
    localized.message=T.loc('coop_entry')
    return localized
  end
  return extra
end
-- Balatro scores a whole hand at once and queues the texts. A text belongs on the
-- tape when it appears, not when it is queued; its own wobble comes with it.
function card_eval_status_text(card,eval,amt,percent,dir,extra)
  if not T.native_tape or not T.local_scoring then return native_status(card,eval,amt,percent,dir,visible_status(extra))end
  local shown=extra and extra.focus or card
  local area,index,id=target(shown)
  local function show(play,...)
    local a,i,sort=target(shown);if not a then a,i,sort=area,index,id end
    if a then record{kind='status',area=a,index=i,id=sort,eval=eval,amt=amt,percent=percent,dir=dir,extra=extra,pace=G.SPEEDFACTOR}end
    local before=T.native_motion_recording
    T.native_motion_recording=true
    local result=play(...);T.native_motion_recording=before;return result
  end
  if extra and extra.instant then return show(native_status,card,eval,amt,percent,dir,visible_status(extra))end
  local manager=G.E_MANAGER;local add=rawget(manager,'add_event')
  manager.add_event=function(self,event,...)
    self.add_event=add -- only the text itself, not what it triggers
    local func=event.func
    event.func=function(...)return show(func,...)end
    return self:add_event(event,...)
  end
  local result=native_status(card,eval,amt,percent,dir,visible_status(extra))
  manager.add_event=add
  return result
end
local native_juice=Card.juice_up
function Card:juice_up(a,b,...)
  if T.native_tape and T.local_scoring and not T.native_motion_recording then
    local area,index,id=target(self)
    -- Cards also wobble on their way to the discard pile. Teammates still see
    -- them on the table, where that would look like one more bonus.
    if area=='play'then
      if #G.play.cards<(T.native_tape.table or 0)then area=nil end
    end
    if area then record{kind='juice',area=area,index=index,id=id,a=a,b=b}end
  end
  return native_juice(self,a,b,...)
end
local native_motion={}
for _,name in ipairs({'flip','shatter','start_dissolve'})do
  local original=Card[name];native_motion[name]=original
  Card[name]=function(self,...)
    local area,index,id
    if T.native_tape and T.local_scoring then area,index,id=target(self)end
    if area then record{kind='motion',action=name,area=area,index=index,id=id}end
    T.native_motion_recording=true
    local result=original(self,...);T.native_motion_recording=nil;return result
  end
end
-- Scoring cards rise on the table and sink again.
local native_highlight=Card.highlight
function Card:highlight(on,...)
  if T.native_tape and T.local_scoring and self.area==G.play then
    local area,index,id=target(self)
    if area then record{kind='motion',action=on and 'raise'or 'lower',area=area,index=index,id=id}end
  end
  return native_highlight(self,on,...)
end
function T.capture_hand_display(values)
  if T.native_tape and T.local_scoring then record{kind='hand',values=values} end
end
local function show_hand(values)
  local hud=G.GAME.current_round.current_hand
  for _,field in ipairs({'chips','mult','handname','chip_total'}) do
    if values[field]~=nil then
      local box=(field=='chips'or field=='mult')and hud[field]~=values[field]and G.hand_text_area and G.hand_text_area[field]
      hud[field]=values[field]
      if box then box:update(0);box:juice_up()end
    end
  end
  if values.level~=nil then
    hud.hand_level=values.level=='' and '' or ' '..localize('k_lvl')..tostring(values.level)
  end
end
function T.native_begin()
  retire()
  T.native_completed=nil
  T.native_tape={round=T.view.round,volley=T.view.volley,index=T.view.presentation.index,at=now(),events={},sent=0,speed=T.replay_speed(#seat_ids())}
  T.native_tape.frame=T.preview.begin_frame(G,(T.preview_serial or 0)+1,T.native_tape.volley)
end
local function emit(message)
  if T.is_host()then T.native_receive(T.me,message,false)else T.request('presentation',message)end
end
function T.native_flush(force)
  local tape=T.native_tape;if not tape then return end
  if not force and now()-(tape.flushed or -10)<.1 then return end
  tape.flushed=now()
  local frame=T.local_preview_frame
  if frame and frame.round==tape.round and frame.volley==tape.volley and #frame.play>0 then tape.frame=Q.merge_frame(tape.frame,frame)end
  if not tape.frame then return end
  repeat
    local events={};local offset=tape.sent
    for i=offset+1,math.min(#tape.events,offset+32)do events[#events+1]=tape.events[i]end
    emit{run=T.run_id,round=tape.round,volley=tape.volley,frame=tape.frame,at=tape.flushed-tape.at,offset=offset,events=events,speed=tape.speed}
    tape.sent=tape.sent+#events
  until not force or tape.sent>=#tape.events
end
function T.native_finish()
  if T.native_tape then
    local frame=T.preview.capture(G,(T.preview_serial or 0)+1,T.native_tape.volley)
    if frame and #frame.play>0 then T.local_preview_frame=frame end
  end
  T.native_flush(true)
  local tape=T.native_tape
  T.native_tape=nil;T.native_completed=tape
  if not tape then return end
  return {round=tape.round,volley=tape.volley,index=tape.index,frame=tape.frame,count=#tape.events,speed=tape.speed}
end
function T.native_resend()
  local tape=T.native_completed;if not tape or not tape.frame then return end
  for offset=0,#tape.events,32 do
    local events={};for i=offset+1,math.min(#tape.events,offset+32)do events[#events+1]=tape.events[i]end
    emit{run=T.run_id,round=tape.round,volley=tape.volley,frame=tape.frame,offset=offset,events=events,speed=tape.speed}
  end
end
function T.native_receive(owner,message,final)
  if type(message)~='table' then return nil end
  local p=T.is_host() and T.authority and T.authority.presentation_state or T.view and T.view.presentation
  if not p or p.round~=message.round or p.volley~=message.volley or p.phase~='player'then return 0 end
  local ids=T.is_host() and T.visual.seats(T.authority.players)or seat_ids()
  if ids[p.seat]~=owner then return 0 end
  local frame=T.preview.clean(message.frame)
  if not frame or frame.round~=p.round or frame.volley~=p.volley then return nil end
  local offset=message.offset or 0
  if type(offset)~='number' or offset%1~=0 or offset<0 or offset>Q.max_events then return 0 end
  if not final and (type(message.events)~='table' or #message.events>32 or offset+#message.events>Q.max_events)then return 0 end
  local k=key(p.round,p.volley)
  T.native_streams=T.native_streams or {};T.native_snapshots=T.native_snapshots or {}
  local stream=T.native_streams[owner]
  if not stream or stream.key~=k then stream={key=k,at=now(),events={},cursor=0,stage=frame,due={}};T.native_streams[owner]=stream end
  if not final then
    local clean={}
    for i,e in ipairs(message.events)do clean[i]=Q.clean_event(e);if not clean[i]then return 0 end end
    -- Reliable ordered transport. Reject gaps rather than silently skipping effects.
    if offset>#stream.events then return #stream.events end
    for i,e in ipairs(clean)do if offset+i>#stream.events then stream.events[offset+i]=e end end
  end
  if final and (type(message.count)~='number' or message.count%1~=0 or message.count<0 or message.count>Q.max_events or #stream.events~=message.count)then return nil end
  if type(message.speed)=='number' and message.speed>0 and message.speed<=64 then stream.speed=message.speed end
  -- A changed card waits for its place on the tape, like every effect.
  local last=stream.events[#stream.events]
  local at=type(message.at)=='number'and message.at>=0 and message.at<3600 and message.at or last and last.at or 0
  if #stream.due<Q.max_events then stream.due[#stream.due+1]={at=at,frame=frame}end
  stream.frame=frame;T.native_snapshots[owner]={key=k,frame=frame}
  if T.is_host()then
    local packet={owner=owner,round=p.round,volley=p.volley,frame=frame,at=at,offset=offset,events=message.events or {},speed=stream.speed}
    -- Final snapshots are sent after the streamed event chunks, before done state.
    if final then packet.offset=#stream.events;packet.events={} end
    T.broadcast('presentation',packet)
  end
  return #stream.events
end
-- Seconds: the outgoing cards leave first, then the next hand comes in, then
-- the played cards travel from that hand to the table one after another.
local ENTER,PLAY,STEP,OUT=.18,.55,.1,.45
local function away(which,y)
  if which=='jokers'then return -G.CARD_H*1.6 end
  if which=='hand'then return G.ROOM.T.h+1 end
  return y
end
local function describe(d,which)
  local center=G.P_CENTERS[which=='jokers'and(d.key or '')or(d.center or 'c_base')]
  local front=which~='jokers'and d.front and G.P_CARDS[d.front]or nil
  return center or G.P_CENTERS.c_base,front,center~=nil and(which=='jokers'or d.front~=nil or d.center~=nil)
end
local function descriptor_signature(d)
  return table.concat({d.key or '',d.front or '',d.center or '',d.edition or '',d.seal or '',tostring(d.debuff==true)},':')
end
local function decorate(c,d)
  if c.trinity_display_only and c.set_edition and not c.added_to_deck then
    c:set_edition(d.edition and {[d.edition]=true}or nil,true,true)
  else
    c.edition=d.edition and {[d.edition]=true}or nil
  end
  c.seal=d.seal;c.debuff=d.debuff==true
  c.trinity_signature=descriptor_signature(d)
end
local function make_card(frame,d,which,x,y,owner)
  local center,front,known=describe(d,which)
  local back=G.P_CENTERS[frame.back or 'b_red']
  if not back or back.set~='Back'then back=G.P_CENTERS.b_red end
  local sort_id=G.sort_id
  local c=Card(x,y,G.CARD_W,G.CARD_H,front,center,{bypass_discovery_center=true,bypass_discovery_ui=true,bypass_back=back.pos})
  G.sort_id=sort_id;c.sort_id=-c.ID;c.native_id=d.id;c.trinity_display_only=true;passive(c)
  decorate(c,d);c.trinity_known=known
  if which~='jokers'or not known then c.facing='back';c.sprite_facing='back'
  else
    c.trinity_owner=owner
    c.trinity_jctx=frame.jctx
    apply_ability(c.ability,d.ability)
    c.trinity_ability_sig=ability_sig(d.ability)..'|'..ability_sig(frame.jctx)
    allow_hover(c)
  end
  return c
end
local function make_area(frame,which,rect,limit)
  local area=CardArea(rect.x,rect.y,rect.w,rect.h,{card_limit=limit,type=which=='hand'and 'hand'or which=='play'and 'play'or 'joker',no_card_count=which=='hand',highlight_limit=0})
  area.parent=G[which]
  return area
end
local function identity(d,index)return d.id or 'index'..index end
-- Seat the played card in the hand where its owner held it.
local function hand_position(owner,id)
  local entry=T.previews and T.previews[owner]
  for _,c in ipairs(entry and entry.frame.hand or {})do if c.id==id then return c.x end end
  return .5
end
local function land(display,due)
  for i=1,#display.travel do
    if #display.travel==0 or display.travel[1].at>due then return end
    local item=table.remove(display.travel,1);local c=item.card
    if not c.REMOVED and c.area==display.hand then
      display.hand:remove_card(c);c.highlighted=false
      display.play:emplace(c,nil,not c.trinity_known)
      play_sound('card1',.85+.04*#display.play.cards,.6)
    end
  end
end
local function order(area,list,cards)
  local rank={};for i,d in ipairs(list)do local c=cards[identity(d,i)];if c then rank[c]=i end end
  table.sort(area.cards,function(a,b)return (rank[a]or a.trinity_rank or 0)<(rank[b]or b.trinity_rank or 0)end)
  area:align_cards()
end
-- Bring the stage in line with the owner's newest public frame. Cards keep
-- their object for as long as the owner has them; nothing is ever rebuilt.
local function sync(display,frame,owner,opening)
  -- Table before hand: a played card must be claimed before its hand slot closes.
  for _,which in ipairs({'play','hand','jokers'})do
    local area,cards=display[which],display.cards[which];local present={}
    for i,d in ipairs(frame[which]or {})do
      local id=identity(d,i);present[id]=true
      local c=cards[id]
      if which=='play'and not c and display.cards.hand[id]then
        -- A formerly hidden hand card was just played.
        c=display.cards.hand[id];display.cards.hand[id]=nil;cards[id]=c
        local center,front,known=describe(d,'play')
        c:set_ability(center,true);if front then c:set_base(front,true)end
        decorate(c,d);c.trinity_known=known
        display.travel[#display.travel+1]={card=c,at=now()}
      elseif not c and not display.gone[which..tostring(id)]then
        local target=which=='play'and opening and display.hand or area
        local x,y
        if which=='jokers'then x,y=area.T.x+area.T.w/2,away('jokers')
        elseif opening then x,y=target.T.x+target.T.w/2,away('hand')
        elseif which=='hand'then x,y=G.deck.T.x,G.deck.T.y
        else x,y=display.hand.T.x+display.hand.T.w/2,display.hand.T.y end
        c=make_card(frame,d,which,x,y,owner);cards[id]=c
        if which=='play'and opening then
          c.highlighted=true;c.trinity_rank=1+hand_position(owner,d.id)*math.max(1,#frame.hand)
          display.hand:emplace(c,nil,true);display.travel[#display.travel+1]={card=c,at=now()+PLAY+(i-1)*STEP}
        else area:emplace(c,nil,which~='play'or not c.trinity_known)end
        if which=='jokers'and not opening then c.VT.y=c.T.y;c.VT.x=c.T.x;c:start_materialize()end
      elseif c and not c.REMOVED and c.trinity_signature~=descriptor_signature(d)then
        local center,front,known=describe(d,which)
        if which~='hand'then c:set_ability(center,true);if front then c:set_base(front,true)end end
        decorate(c,d)
        if which=='jokers'then
          if known then
            c.trinity_owner=owner
            c.trinity_jctx=frame.jctx
            apply_ability(c.ability,d.ability)
            c.trinity_ability_sig=ability_sig(d.ability)..'|'..ability_sig(frame.jctx)
            allow_hover(c)
            if c.area==area and c.facing=='back'then native_motion.flip(c)end
            refresh_popup(c)
          else
            c.trinity_ability_sig=nil;c.trinity_jctx=nil
            clear_hover(c)
            if c.area==area and c.facing=='front'then native_motion.flip(c)end
          end
        elseif known and not c.trinity_known and c.area==area and c.facing=='back'then native_motion.flip(c)end
        c.trinity_known=known
      elseif c and not c.REMOVED and which=='jokers' and c.trinity_known then
        local sig=ability_sig(d.ability)..'|'..ability_sig(frame.jctx)
        if c.trinity_ability_sig~=sig then
          c.trinity_owner=owner
          c.trinity_jctx=frame.jctx
          apply_ability(c.ability,d.ability)
          c.trinity_ability_sig=sig
          refresh_popup(c)
        end
      end
    end
    for id,c in pairs(cards)do if not present[id]then
      cards[id]=nil
      if not c.REMOVED and c.area then
        clear_hover(c)
        if which=='jokers'then native_motion.start_dissolve(c)
        else c.area:remove_card(c);display.leaving[#display.leaving+1]={card=c,at=now()} end
      end
    end end
    if area.cards and #area.cards>0 then order(area,frame[which]or {},cards)end
  end
  display.jokers.config.card_limit=frame.joker_limit or 5
end
local function leave_cards(list,all)
  for i=#list,1,-1 do
    local item=list[i]
    if all or item.card.REMOVED or now()-item.at>OUT then
      if not item.card.REMOVED then item.card:remove()end
      table.remove(list,i)
    else item.card.T.x=G.ROOM.T.w+2 end
  end
end
local function hold(display)
  if not display.hold then return end
  -- The cards wait outside until the previous owner's cards have left.
  for _,which in ipairs({'hand','jokers'})do for _,c in ipairs(display[which].cards or {})do
    c.VT.y=away(which);c.velocity.x=0;c.velocity.y=0;c.VT.x=c.T.x;c.VT.r=c.T.r
  end end
  if now()-display.at>=ENTER then display.hold=nil end
end
local function restore_hud(display)
  if display.saved_hud and G.GAME and G.GAME.current_round then
    local hud=G.GAME.current_round.current_hand
    if hud==display.hud then
      for field in pairs(hud) do if display.saved_hud[field]==nil then hud[field]=nil end end
      for field,value in pairs(display.saved_hud) do hud[field]=value end
    end
  end
end
local function drop_leaving()
  local old=T.native_leaving;T.native_leaving=nil
  if old then for _,area in ipairs(old.areas)do if not area.REMOVED then area:remove()end end end
end
-- End a stage visibly: played cards go to the discard side, the hand sinks,
-- the Jokers rise. Cleanup paths use presentation_remove instead.
function retire()
  local display=T.native_display
  if not display then return end
  if not display.remote then return T.presentation_remove()end
  drop_leaving();clear_display_hover(display);leave_cards(display.leaving,true)
  display.play.T.x=G.ROOM.T.w+2
  display.hand.T.y=away('hand');display.jokers.T.y=away('jokers')
  for _,area in ipairs(display.areas)do area.ARGS.invisible_area_types={joker=1,hand=1,play=1}end
  if display.caption then display.caption:remove()end
  restore_hud(display)
  T.native_leaving={areas=display.areas,play=display.play,jokers=display.jokers,hand=display.hand,at=now()}
  T.native_display=nil;T.native_own_at=now()
end
function T.presentation_remove()
  if T.tally_close then T.tally_close()end
  if T.native_leaving then clear_display_hover(T.native_leaving)end
  drop_leaving();T.native_own_at=nil
  local display=T.native_display
  if display then
    clear_display_hover(display)
    if display.leaving then leave_cards(display.leaving,true)end
    for _,area in ipairs(display.areas or {}) do if not area.REMOVED then area:remove() end end
    if display.caption then display.caption:remove()end
    restore_hud(display)
  end
  T.native_display=nil
end
local native_area_draw=CardArea.draw
-- Slide the player's own cards without touching their real positions.
local function draw_shifted(area,offset,...)
  love.graphics.push();love.graphics.translate(0,offset*G.TILESCALE*G.TILESIZE)
  native_area_draw(area,...)
  love.graphics.pop()
end
function CardArea:draw(...)
  local display,leaving=T.native_display,T.native_leaving
  if not display and not leaving and not T.native_own_at and not T.tally_area then return native_area_draw(self,...)end
  local which=self==G.play and 'play'or self==G.jokers and 'jokers'or self==G.hand and 'hand'
  local top=self==G.consumeables
  if not which and not top then return native_area_draw(self,...)end
  local distance=which=='hand'and G.CARD_H*1.8 or which=='play'and 0 or -G.CARD_H*1.6
  if which=='play'and T.tally_area and T.tally_area.cards then native_area_draw(T.tally_area,...)end
  if leaving and which and leaving[which].cards then native_area_draw(leaving[which],...)end
  if display and display.remote then
    if display.own_out and now()-display.at<ENTER and which~='play'then
      local t=(now()-display.at)/ENTER
      draw_shifted(self,distance*t*t,...)
    elseif which then native_area_draw(display[which],...)end
    return
  end
  local t=T.native_own_at and(now()-T.native_own_at-ENTER)/.3
  if not t or t>=1 then return native_area_draw(self,...)end
  if t<0 then if which=='play'then native_area_draw(self,...)end;return end
  return draw_shifted(self,distance*(1-t)^3,...)
end
-- A stream's speed is a playback rate, bounded so a bad or mixed-version
-- value can neither stall nor rush the acknowledgement the host waits for.
local function playback_rate(stream)
  local speed=stream and stream.speed
  if type(speed)~='number' or speed<.5 or speed>2 then return 1 end
  return speed
end
local function elapsed(stream)return (now()-stream.at)*playback_rate(stream)end
local function staged(stream)
  while stream.due[1]and stream.due[1].at<=elapsed(stream)do stream.stage=table.remove(stream.due,1).frame end
  return stream.stage
end
function T.presentation_ready(p,stream)
  if not (p and stream and p.done) then return false end
  local last=stream.events and stream.events[#stream.events]
  return (stream.cursor or 0)>=(p.events or 0)and elapsed(stream)>=(last and last.at or 0)+TAIL
end
-- The text exactly as its owner saw it, without the viewer's own event queue.
-- Its length follows the owner's game speed and the replay rate.
local function show_status(c,e,rate)
  local extra=copy_table(visible_status(e.extra)or {});extra.instant=true
  if e.area=='hand'then extra.no_juice=true end
  local text=attention_text
  attention_text=function(args)
    args.hold=(args.hold or 0)*(G.SPEEDFACTOR or 1)/((e.pace or 1)*rate)
    return text(args)
  end
  native_status(c,e.eval,e.amt,e.percent,e.dir,extra)
  attention_text=text
end
local function replay(display,stream)
  while stream.cursor<#stream.events do
    local e=stream.events[stream.cursor+1]
    if e.at>elapsed(stream) then break end
    stream.cursor=stream.cursor+1
    if e.kind=='hand'then
      stream.hud=stream.hud or {}
      for field,value in pairs(e.values) do stream.hud[field]=value end
      show_hand(e.values)
    else
      local c
      -- An effect on the table means the owner's cards have already arrived.
      if e.area=='play'then land(display,math.huge)end
      local area=e.area=='coop'and(T.coop_slot_area and T.coop_slot_area())or display[e.area]
      if e.area=='hand'then c=area
      elseif area and area.cards then
        if e.id and e.area~='coop'then for _,candidate in ipairs(area.cards)do if candidate.native_id==e.id then c=candidate;break end end
        else c=area.cards[e.index]end
      end
      if c then
        if e.kind=='juice'then native_juice(c,e.a,e.b)
        elseif e.action=='raise'or e.action=='lower'then
          c.highlighted=e.action=='raise';play_sound('cardSlide1',.85+.04*e.index)
        elseif e.kind=='motion'then
          if e.action~='flip'then display.gone[e.area..tostring(c.native_id)]=true end
          native_motion[e.action](c)
        else
          -- Native text looks at the area to pick its side and distance.
          local original_area,table_area=c.area,G[e.area];c.area=area
          if e.area~='coop'then G[e.area]=area end
          show_status(c,e,playback_rate(stream))
          c.area=original_area;G[e.area]=table_area
        end
      end
    end
  end
end
local function row(nodes)return {n=G.UIT.R,config={align='cm',padding=.04},nodes=nodes}end
local function seat_name(seat)
  local member=T.members and T.members[seat_ids()[seat]]
  local name=member and tostring(member.name or ''):gsub('[%c]','')or ''
  local utf8=require('utf8')
  if name==''or not utf8.len(name)then name=T.loc('show_player')..' '..seat
  elseif utf8.len(name)>16 then name=name:sub(1,utf8.offset(name,17)-1)..'...'end
  return name
end
-- Named in the consumable row, which is empty while a teammate is on stage.
local function caption(seat)
  local name=seat_name(seat)
  local title=DynaText({string={name},colours={G.C.WHITE},shadow=true,float=true,silent=true,pop_in=.1,scale=.45})
  return UIBox{definition={n=G.UIT.ROOT,config={align='cm',padding=.02,colour={0,0,0,0}},nodes={row({{n=G.UIT.O,config={object=title}}})}},config={instance_type='POPUP',align='cm',offset={x=0,y=0},major=G.consumeables or G.ROOM_ATTACH,bond='Weak'}}
end
local function save_hud(display)
  display.hud=G.GAME.current_round.current_hand
  display.saved_hud=copy_table(display.hud)
  return display
end
-- What tally.lua needs to build the last stage from the same parts.
T.stage_kit={make_card=make_card,make_area=make_area,hand=show_hand,juice=native_juice,status=native_status,name=seat_name}
local function summary(p,k)
  T.native_display=save_hud{key=k..':summary',areas={},at=now(),summary=true}
  T.tally_open(p)
end
-- Balatro's speed cycle only offers 0.5/1/2/4 and computes its own index as
-- GAMESPEED + 1. Trinity up to 0.4.24 wrote GAMESPEED*0.75 there, so the next
-- tap on that cycle read options[2.75] = nil, stored nil in the setting and
-- crashed the following frame in Game:update. Repair only the values those
-- builds could leave behind (and an already nil setting) before the native
-- update reads it; real modded speeds stay untouched.
local legacy_speed={[.375]=true,[.75]=true,[1.5]=true,[3]=true}
local legacy_repaired=false
function T.repair_gamespeed()
  local settings=G and G.SETTINGS
  if not settings then return false end
  local speed=settings.GAMESPEED
  if speed==nil then settings.GAMESPEED=1;return true end
  -- Only the first frame corrects a legacy fraction. A value that appears
  -- later belongs to another mod and must not be overwritten every frame.
  if not legacy_repaired then
    legacy_repaired=true
    if legacy_speed[speed] then settings.GAMESPEED=1;return true end
  end
  return false
end
function T.native_reset()
  T.presentation_remove()
  T.native_tape=nil;T.native_completed=nil;T.native_group=nil
  T.native_streams={};T.native_snapshots={};T.native_ack_key=nil
end
function T.presentation_update(source)
  if source~=T then return end -- Old layout fixtures are not real player stages.
  local p=T.view and T.view.presentation
  if T.tally_update then T.tally_update()end
  if T.native_leaving and now()-T.native_leaving.at>OUT then drop_leaving()end
  if T.native_own_at and now()-T.native_own_at>1 then T.native_own_at=nil end
  if not T.active()and not T.presentation_fixture then T.presentation_remove();return end
  if not p then
    if G.STATE==G.STATES.BLIND_SELECT then T.presentation_remove()else retire()end
    return
  end
  -- The Blind screen owns its cards: a stale hand display drawn over them hid
  -- the Blinds and no tap could reach them. The display is dropped, but the
  -- finished presentation still has to be acknowledged: Q.advance has no
  -- timeout, so a skipped ack would stall the whole lobby.
  if G.STATE==G.STATES.BLIND_SELECT then
    T.presentation_remove()
    local k=key(p.round,p.volley);local stage=k..':'..p.index..':'..p.phase
    if T.native_ack_key~=stage or now()-(T.native_ack_at or -10)>1 then
      T.native_ack_key=stage;T.native_ack_at=now()
      T.request('presentation_ack',{run=T.run_id,round=p.round,volley=p.volley,index=p.index,phase=p.phase})
    end
    return
  end
  local k=key(p.round,p.volley)
  if T.native_group~=k then
    retire();T.native_group=k;T.native_ack_key=nil
    -- Old groups never retain native objects or public card data indefinitely.
    for id,entry in pairs(T.native_snapshots or {})do if entry.key~=k then T.native_snapshots[id]=nil end end
    for id,entry in pairs(T.native_streams or {})do if entry.key~=k then T.native_streams[id]=nil end end
  end
  local stage=k..':'..p.index..':'..p.phase
  local ready=false
  if p.canceled then
    retire();ready=true
  elseif p.phase=='summary'then
    if not T.native_display or T.native_display.key~=k..':summary'then retire();summary(p,k)end
    ready=now()-T.native_display.at>=(p.summary_seconds or Q.quiet_seconds)
  else
    local id=seat_ids()[p.seat]
    if id==T.me then
      if not T.native_display or T.native_display.key~=stage then retire();T.native_display={key=stage,areas={},caption=caption(p.seat)}end
      ready=p.done and not T.local_scoring and not T.native_tape
    else
      local stream=T.native_streams and T.native_streams[id]
      if stream and stream.key==k then
        local display=T.native_display
        if not display or display.key~=stage then
          -- Between two teammates the player's own cards were never on stage.
          local own_visible=not(display and display.remote)
          retire()
          display=save_hud{key=stage,remote=true,areas={},at=now(),hold=true,own_out=own_visible,
            cards={play={},jokers={},hand={}},travel={},leaving={},gone={}}
          local play_rect=copy_table(G.play.T)
          play_rect.y=math.min(play_rect.y,G.hand.T.y-G.CARD_H-.15)
          local frame=staged(stream)
          display.play=make_area(frame,'play',play_rect,5)
          display.jokers=make_area(frame,'jokers',G.jokers.T,frame.joker_limit or 5)
          display.hand=make_area(frame,'hand',G.hand.T,math.max(1,#frame.hand+#frame.play))
          display.areas={display.play,display.jokers,display.hand};display.caption=caption(p.seat);T.native_display=display
          sync(display,frame,id,true);display.frame=frame
          show_hand(stream.hud or {chips=0,mult=0,handname='',level='',chip_total=0})
        else
          local frame=staged(stream)
          if display.frame~=frame then sync(display,frame,id);display.frame=frame end
        end
        hold(display);land(display,now());leave_cards(display.leaving)
        replay(T.native_display,stream)
        ready=T.presentation_ready(p,stream)
      end
    end
  end
  if ready and (T.native_ack_key~=stage or now()-(T.native_ack_at or -10)>1)then
    T.native_ack_key=stage;T.native_ack_at=now()
    T.request('presentation_ack',{run=T.run_id,round=p.round,volley=p.volley,index=p.index,phase=p.phase})
  end
end

-- Opt-in native fixture: one genuine Solo hand, then detached display objects.
-- No session/lobby/transport peers are created.
function T.sequence_qa_update(dt)
  local q=T.qa;if q.step==99 then return end
  q.clock=q.clock+dt
  if q.clock>60 then error('Sequential native QA timeout at '..q.step)end
  local function write(name,data)T.fs.write(q.request.output..'/'..name,require('json').encode(data))end
  if q.step==0 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and now()>3 then
    if not q.sized then q.sized=true;assert(love.window.setMode(q.request.width or 1280,q.request.height or 720,{resizable=true}));return end
    G.SETTINGS.tutorial_complete=true;G.FUNCS.start_run(nil,{stake=1,seed='NATIVESEQ'});q.step=1;q.clock=0
  elseif q.step==1 and G.STATE==G.STATES.BLIND_SELECT and G.blind_select and not G.CONTROLLER.locked then
    G.FUNCS.select_blind({UIBox=G.blind_select_opts.small,config={ref_table=G.P_BLINDS.bl_small}});q.step=2;q.clock=0
  elseif q.step==2 and G.STATE==G.STATES.SELECTING_HAND and #G.hand.cards>0 and not G.CONTROLLER.locked then
    local joker=create_card('Joker',G.jokers,nil,nil,nil,nil,'j_joker','sequence_qa');joker:add_to_deck();G.jokers:emplace(joker)
    if q.request.glass then G.hand.cards[1]:set_ability(G.P_CENTERS.m_glass);G.GAME.probabilities.normal=4 end
    G.GAME.blind.chips=1e100;q.before=G.GAME.chips;q.last_native_score=nil
    q.saved_view=T.view;q.saved_me=T.me;q.saved_run=T.run_id
    T.view={round=G.GAME.round,volley=1,presentation={index=1}};T.run_id='detached-native-qa'
    G.hand:add_to_highlighted(G.hand.cards[1]);T.local_scoring=true;T.native_begin()
    G.FUNCS.play_cards_from_highlighted();q.step=3;q.clock=0
  elseif q.step==3 then
    if G.play and #G.play.cards>0 then T.local_preview_frame=T.preview.capture(G,1,1);T.native_flush()end
    if q.last_native_score and G.STATE==G.STATES.SELECTING_HAND and not G.CONTROLLER.locked then
      T.local_scoring=false
      local tape=T.native_tape;q.frame=assert(tape.frame);q.events=tape.events
      local finished=T.native_finish();assert(finished.count>0,'Native effects not recorded')
      assert(G.GAME.chips-q.before==q.last_native_score,'Native score changed')
      q.raw=q.last_native_score;T.me='viewer';T.presentation_fixture=true
      T.view={round=G.GAME.round,volley=1,phase='BLIND_ACTIVE',total=q.raw, target=1e100,
        players={owner={},viewer={}},show={results={s1={score=q.raw,bonus=0,category=G.GAME.last_hand_played}}},
        presentation={round=G.GAME.round,volley=1,index=1,seat=1,phase='player',done=true,events=#q.events}}
      for offset=0,#q.events,32 do
        local events={};for i=offset+1,math.min(#q.events,offset+32)do events[#events+1]=q.events[i]end
        T.native_receive('owner',{round=G.GAME.round,volley=1,frame=q.frame,offset=offset,events=events},false)
      end
      q.original_hud=G.GAME.current_round.current_hand;q.native_sort=G.sort_id;q.step=4;q.clock=0
    end
  elseif q.step==4 and q.clock>2 then
    assert(T.native_display and T.native_display.remote and T.native_display.hand,'Native remote stage missing')
    assert(G.sort_id==q.native_sort,'Presentation changed gameplay sort IDs')
    love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/sequential-player.png',data:encode('png'):getString())end)
    q.object_baseline=#G.I.MOVEABLE;q.frames=0;q.seconds=0;q.step=5;q.clock=0
  elseif q.step==5 then
    q.frames=q.frames+1;q.seconds=q.seconds+dt
    local source={members={owner={connected=true},viewer={connected=true}},view=T.view}
    for i=1,20 do T.vote_ui_nodes(source,'hand','fixture',true)end
    if q.frames>=600 and q.seconds>1 then
      assert(#G.I.MOVEABLE<=q.object_baseline+2,'Native objects grow per frame')
      q.object_end=#G.I.MOVEABLE
      -- Hand over to a second teammate, whose frame then changes mid-hand.
      T.view.players.viewer2={}
      local d=T.native_display;q.native_cards=#G.I.CARD-#d.play.cards-#d.jokers.cards-#d.hand.cards
      T.view.presentation={round=G.GAME.round,volley=1,index=2,seat=3,phase='player',done=false,events=0}
      T.native_receive('viewer2',{round=G.GAME.round,volley=1,frame=q.frame,offset=0,events={}},false)
      q.step=51;q.clock=0
    end
  elseif q.step==51 and q.clock>1.1 then
    local d=assert(T.native_display,'Second teammate has no stage');assert(d.key:find(':2:player',1,true)and not T.native_leaving,'Stage change left the old cards behind')
    assert(#d.play.cards==#q.frame.play and #d.travel==0,'Played cards did not reach the table')
    local f=copy_table(q.frame);local moved=table.remove(f.hand,1)
    q.travelling=d.cards.hand[moved.id];f.play[#f.play+1]={id=moved.id,front='S_A'}
    f.hand[#f.hand+1]={id=999999,x=1,y=0};f.jokers={}
    T.native_receive('viewer2',{round=G.GAME.round,volley=1,frame=f,offset=0,events={}},false)
    q.step=52;q.clock=0
  elseif q.step==52 and q.clock>1.1 then
    local d=T.native_display
    assert(q.travelling and q.travelling.area==d.play and q.travelling.facing=='front','A played hand card was replaced instead of moved')
    assert(#d.hand.cards==#q.frame.hand and #d.jokers.cards==0,'Drawn or destroyed cards are out of step')
    T.view.presentation=nil;q.step=53;q.clock=0
  elseif q.step==53 and q.clock>1.1 then
    assert(not T.native_display and not T.native_leaving and not T.native_own_at,'The stage did not end')
    assert(#G.I.CARD==q.native_cards,'Stage cards leaked: '..#G.I.CARD..' / '..q.native_cards)
    do
      q.summary_players=2;q.summary_bounds={};q.step=61;q.clock=.3
    end
  elseif q.step==61 and q.clock>.2 then
    T.presentation_remove()
    local names={'owner','viewer','viewer2','viewer3'};T.view.players={};T.view.show={round=G.GAME.round,volley=1,before=0,participants={1,2},results={}}
    local layout=copy_table(q.frame)
    while #layout.play<5 do local c=copy_table(layout.play[1]);c.id=c.id+100+#layout.play;layout.play[#layout.play+1]=c end
    while #layout.jokers<8 do layout.jokers[#layout.jokers+1]=copy_table(layout.jokers[1])end
    for i=1,q.summary_players do
      T.view.players[names[i]]={};T.view.show.results['s'..i]={score=q.raw,bonus=i==q.summary_players and 10 or 0,category=G.GAME.last_hand_played}
      T.native_snapshots[names[i]]={key=key(G.GAME.round,1),frame=layout}
    end
    T.view.total=q.raw*q.summary_players+10
    if q.request.handshake then
      local steps={};for i=1,5 do steps[i]={card=i,add_chips=11,chips=100+11*i,mult=8}end
      layout.play[2].owner='viewer';layout.play[3].owner='viewer'
      T.view.coop={last_hand={round=G.GAME.round,volley=1,category='Straight Flush',score=1240,frame=layout,base_chips=100,base_mult=8,steps=steps},votes={},picks={}}
      if q.request.team_card then T.coop_native_fixture=true;T.view.coop.owned={key='handshake',share=50};T.coop_slot_update()end
      T.view.total=T.view.total+1240
    end
    T.view.presentation={round=G.GAME.round,volley=1,index=q.summary_players+1,phase='summary',summary_seconds=assert(Q.tally(T.view,G.GAME.round,1)).seconds}
    q.step=6;q.clock=0
  elseif q.step==6 and q.clock>T.view.presentation.summary_seconds-.02 then
    local display=assert(T.native_display);assert(display.summary,'Summary HUD missing')
    assert(G.GAME.current_round.current_hand==q.original_hud,'HUD binding was replaced')
    local model=assert(T.tally_model(),'Team total missing')
    assert(model.total==T.view.total and #model.rows==q.summary_players+(q.request.handshake and 2 or 1),'Team total does not match the ledger')
    assert(T.shown_total(T.view)==T.view.total,'The team total did not reach the Round score')
    q.summary_bounds[#q.summary_bounds+1]={players=q.summary_players,total=model.total}
    local file='sequential-summary-'..q.summary_players..'.png'
    love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/'..file,data:encode('png'):getString())end)
    if q.summary_players<4 then q.summary_players=q.summary_players+1;q.step=61;q.clock=0;return end
    write('sequential-native.json',{native_score=q.raw,native_delta=q.raw,
      trace_events=#q.events,frames=q.frames,mean_frame_ms=1000*q.seconds/q.frames,
      objects_before=q.object_baseline,objects_after=q.object_end,sort_ids_unchanged=G.sort_id==q.native_sort,
      summary_seconds=T.view.presentation.summary_seconds,summary_bounds=q.summary_bounds,width=love.graphics.getWidth(),height=love.graphics.getHeight(),
      session_members=0,real_peers=0,fixture_only=true,handshake=q.request.handshake==true,team_card=q.request.team_card==true})
    q.step=7;q.clock=0
  elseif q.step==7 and q.clock>.2 then
    T.presentation_remove();T.presentation_fixture=nil;T.view=q.saved_view;T.me=q.saved_me;T.run_id=q.saved_run
    if q.request.team_card then T.coop_native_fixture=nil;T.coop_remove()end
    q.step=99
  end
end
