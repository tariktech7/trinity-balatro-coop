-- Native, sequential hands. Observers replay presentation events, never scoring.
local T=TRINITY
local Q=T.sequence
local function now()return G.TIMERS.REAL end
local function key(round,volley)return tostring(T.run_id)..':'..round..':'..volley end
local function seat_ids()return T.visual.seats(T.view and T.view.players)end
local function passive(c)
  for _,state in ipairs({'click','drag','hover','collide'})do c.states[state].can=false end
  c.no_ui=true
end
local function record(e)
  local tape=T.native_tape
  if not tape or not T.local_scoring or #tape.events>=Q.max_events then return end
  e.at=now()-tape.at;e=Q.clean_event(e)
  if e then tape.events[#tape.events+1]=e end
end
local function target(c)
  if T.coop_slot and T.coop_slot.cards[1]==c then return 'coop',1 end
  for _,area in ipairs({'play','jokers'})do
    for i,card in ipairs(G[area] and G[area].cards or {})do if card==c then return area,i,c.sort_id end end
  end
end
local native_status=card_eval_status_text
function card_eval_status_text(card,eval,amt,percent,dir,extra)
  if T.native_tape and T.local_scoring then
    local area,index,id=target(extra and extra.focus or card)
    if area then record{kind='status',area=area,index=index,id=id,eval=eval,amt=amt,percent=percent,dir=dir,extra=extra}end
  end
  return native_status(card,eval,amt,percent,dir,extra)
end
local native_juice=Card.juice_up
function Card:juice_up(a,b,...)
  if T.native_tape and T.local_scoring and not T.native_motion_recording then
    local area,index,id=target(self);if area then record{kind='juice',area=area,index=index,id=id,a=a,b=b}end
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
local native_hand=update_hand_text
function update_hand_text(config,values)
  if T.native_tape and T.local_scoring then record{kind='hand',values=values}end
  return native_hand(config,values)
end
function T.native_begin()
  T.presentation_remove()
  T.native_completed=nil
  T.native_tape={round=T.view.round,volley=T.view.volley,index=T.view.presentation.index,at=now(),events={},sent=0,speed=(G.SETTINGS.GAMESPEED or 1)*.75}
  T.native_speed=G.SETTINGS.GAMESPEED
  G.SETTINGS.GAMESPEED=(T.native_speed or 1)*.75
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
    emit{run=T.run_id,round=tape.round,volley=tape.volley,frame=tape.frame,offset=offset,events=events,speed=tape.speed}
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
  if T.native_speed then G.SETTINGS.GAMESPEED=T.native_speed;T.native_speed=nil end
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
  if type(message)~='table' then return 0 end
  local p=T.is_host() and T.authority and T.authority.presentation_state or T.view and T.view.presentation
  if not p or p.round~=message.round or p.volley~=message.volley or p.phase~='player'then return 0 end
  local ids=T.is_host() and T.visual.seats(T.authority.players)or seat_ids()
  if ids[p.seat]~=owner then return 0 end
  local frame=T.preview.clean(message.frame)
  if not frame or frame.round~=p.round or frame.volley~=p.volley then return 0 end
  local offset=message.offset or 0
  if type(offset)~='number' or offset%1~=0 or offset<0 or offset>Q.max_events then return 0 end
  if not final and (type(message.events)~='table' or #message.events>32 or offset+#message.events>Q.max_events)then return 0 end
  local k=key(p.round,p.volley)
  T.native_streams=T.native_streams or {};T.native_snapshots=T.native_snapshots or {}
  local stream=T.native_streams[owner]
  if not stream or stream.key~=k then stream={key=k,at=now(),events={},cursor=0};T.native_streams[owner]=stream end
  if not final then
    local clean={}
    for i,e in ipairs(message.events)do clean[i]=Q.clean_event(e);if not clean[i]then return 0 end end
    -- Reliable ordered transport. Reject gaps rather than silently skipping effects.
    if offset>#stream.events then return #stream.events end
    for i,e in ipairs(clean)do if offset+i>#stream.events then stream.events[offset+i]=e end end
  end
  if final and (type(message.count)~='number' or message.count%1~=0 or message.count<0 or message.count>Q.max_events or #stream.events~=message.count)then return nil end
  if type(message.speed)=='number' and message.speed>0 and message.speed<=64 then stream.speed=message.speed end
  stream.frame=frame;T.native_snapshots[owner]={key=k,frame=frame}
  if T.is_host()then
    local packet={owner=owner,round=p.round,volley=p.volley,frame=frame,offset=offset,events=message.events or {},speed=stream.speed}
    -- Final snapshots are sent after the streamed event chunks, before done state.
    if final then packet.offset=#stream.events;packet.events={} end
    T.broadcast('presentation',packet)
  end
  return #stream.events
end
local function make_area(frame,which,rect,scale)
  local area=CardArea(rect.x,rect.y,rect.w,rect.h,{card_limit=which=='play'and 5 or(frame.joker_limit or G.jokers.config.card_limit or 5),type=scale<1 and 'title_2'or(which=='play'and 'play'or 'joker'),highlight_limit=0})
  area.trinity_row_proxy=which=='jokers'and scale==1
  if scale==1 then area.parent=G[which]end
  local descriptors=which=='play'and frame.play or frame.jokers
  for i,d in ipairs(descriptors or {})do
    local center=G.P_CENTERS[which=='play'and(d.center or 'c_base')or(d.key or '')]
    local front=which=='play'and d.front and G.P_CARDS[d.front]
    local known=center~=nil
    center=center or G.P_CENTERS.c_base
    local sort_id=G.sort_id
    local c=Card(rect.x,rect.y,G.CARD_W*scale,G.CARD_H*scale,front,center,{bypass_discovery_center=true,bypass_discovery_ui=true})
    G.sort_id=sort_id;c.sort_id=-c.ID;c.native_id=d.id;c.trinity_display_only=true;passive(c)
    c.edition=d.edition and {[d.edition]=true}or nil;c.seal=d.seal;c.debuff=d.debuff==true
    if not known or which=='play'and not d.front and not d.center then c.facing='back';c.sprite_facing='back'end
    area:emplace(c,nil,true)
  end
  return area
end
function T.presentation_remove()
  local display=T.native_display
  if display then
    if display.box then display.box:remove()
    else for _,area in ipairs(display.areas or {})do area:remove()end end
    if display.caption then display.caption:remove()end
    if display.speed then G.SETTINGS.GAMESPEED=display.speed end
    if display.hand and G.GAME and G.GAME.current_round then
      G.GAME.current_round.current_hand=display.hand
      native_hand({immediate=true},display.hand)
    end
  end
  T.native_display=nil
end
local native_area_draw=CardArea.draw
function CardArea:draw(...)
  local display=T.native_display
  if display and display.box and (self==G.play or self==G.jokers or self==G.hand or self==T.coop_slot)then return end
  if display and display.remote then
    if self==G.play then return native_area_draw(display.play,...)end
    if self==G.jokers then return native_area_draw(display.jokers,...)end
  end
  return native_area_draw(self,...)
end
local function replay(display,stream)
  while stream.cursor<#stream.events do
    local e=stream.events[stream.cursor+1]
    if e.at>now()-stream.at then break end
    stream.cursor=stream.cursor+1
    if e.kind=='hand'then native_hand({immediate=true},e.values)
    else
      local c
      local area=e.area=='coop'and T.coop_slot or display[e.area]
      if area then
        if e.id and e.area~='coop'then for _,candidate in ipairs(area.cards)do if candidate.native_id==e.id then c=candidate;break end end
        else c=area.cards[e.index]end
      end
      if c then
        if e.kind=='juice'then native_juice(c,e.a,e.b)
        elseif e.kind=='motion'then native_motion[e.action](c)
        else
          local original_area=c.area;c.area=area
          native_status(c,e.eval,e.amt,e.percent,e.dir,e.extra);c.area=original_area
        end
      end
    end
  end
end
local function label(value,scale,colour)return {n=G.UIT.T,config={text=value,scale=scale or .3,colour=colour or G.C.WHITE}}end
local function row(nodes)return {n=G.UIT.R,config={align='cm',padding=.04},nodes=nodes}end
local function caption(seat)
  return UIBox{definition={n=G.UIT.ROOT,config={align='cm',padding=.02,colour={0,0,0,0}},nodes={row({label(T.loc('show_player')..' '..seat,.3,G.C.GREEN)})}},config={instance_type='POPUP',align='tmi',offset={x=.35,y=.15},major=G.ROOM_ATTACH,bond='Weak'}}
end
local function summary(p,k)
  local display={key=k..':summary',areas={},at=now()};T.native_display=display
  local nodes={row({label(T.loc('show_team'),.45,G.C.GREEN)})}
  local width=math.min(12,G.ROOM_ATTACH.T.w-4)
  for seat,id in ipairs(seat_ids())do
    local result=T.visual.result(T.view.show,seat)
    if result then
      local snapshot=T.native_snapshots and T.native_snapshots[id]
      local cells={label(T.loc('show_player')..' '..seat,.28)}
      if snapshot and snapshot.key==k then
        for _,which in ipairs({'jokers','play'})do
          local area=make_area(snapshot.frame,which,{x=0,y=0,w=width*.35,h=.85},.48)
          display.areas[#display.areas+1]=area
          cells[#cells+1]={n=G.UIT.O,config={object=area}}
        end
      end
      nodes[#nodes+1]=row(cells)
      nodes[#nodes+1]=row({label(localize(result.category,'poker_hands')..': '..number_format(result.score)..'   '..T.loc('show_bonus')..': +'..number_format(result.bonus or 0),.25,G.C.CHIPS)})
    end
  end
  local hand=T.view.coop and T.view.coop.last_hand
  if hand and hand.round==p.round and hand.volley==p.volley then
    nodes[#nodes+1]=row({label('Handschlag: '..localize(hand.category,'poker_hands')..'  +'..number_format(hand.score),.3,G.C.GREEN)})
    local area=make_area(hand.frame,'play',{x=0,y=0,w=5,h=.75},.42);display.areas[#display.areas+1]=area
    nodes[#nodes+1]=row({{n=G.UIT.O,config={object=area}}})
  end
  nodes[#nodes+1]=row({label(T.loc('team_chips')..' '..number_format(T.view.total)..' / '..number_format(T.view.target),.4,G.C.MONEY)})
  if T.view.sy and T.view.sy.last_chain then nodes[#nodes+1]=row({label(tostring(T.view.sy.last_chain),.25,G.C.PURPLE)})end
  nodes[#nodes+1]=row({UIBox_button{button='trinity_show_skip',label={T.loc('show_continue')},minw=3,minh=.4,scale=.28}})
  display.box=UIBox{definition={n=G.UIT.ROOT,config={align='cm',colour=G.C.BLACK,r=.1,padding=.15},nodes=nodes},config={instance_type='POPUP',align='cm',offset={x=0,y=0},major=G.ROOM_ATTACH,bond='Weak'}}
end
G.FUNCS.trinity_show_skip=function()T.native_skip_summary=true end
local function frame_signature(frame)
  local parts={}
  for _,area in ipairs({'play','jokers'})do for _,d in ipairs(frame[area]or{})do
    parts[#parts+1]=table.concat({tostring(d.id or d.key),d.front or '',d.center or '',d.edition or '',d.seal or '',tostring(d.debuff)},':')
  end end
  return table.concat(parts,'|')
end
function T.native_reset()
  T.presentation_remove()
  if T.native_speed then G.SETTINGS.GAMESPEED=T.native_speed end
  T.native_speed=nil;T.native_tape=nil;T.native_completed=nil;T.native_group=nil
  T.native_streams={};T.native_snapshots={};T.native_ack_key=nil;T.native_skip_summary=nil
end
function T.presentation_update(source)
  if source~=T then return end -- Old layout fixtures are not real player stages.
  local p=T.view and T.view.presentation
  if not p or not T.active()and not T.presentation_fixture then T.presentation_remove();return end
  local k=key(p.round,p.volley)
  if T.native_group~=k then
    T.presentation_remove();T.native_group=k;T.native_ack_key=nil
    -- Old groups never retain native objects or public card data indefinitely.
    for id,entry in pairs(T.native_snapshots or {})do if entry.key~=k then T.native_snapshots[id]=nil end end
    for id,entry in pairs(T.native_streams or {})do if entry.key~=k then T.native_streams[id]=nil end end
  end
  local stage=k..':'..p.index..':'..p.phase
  local ready=false
  if p.canceled then
    T.presentation_remove();ready=true
  elseif p.phase=='summary'then
    if not T.native_display or T.native_display.key~=k..':summary'then T.presentation_remove();T.native_skip_summary=nil;summary(p,k)end
    ready=T.native_skip_summary or now()-T.native_display.at>=(p.summary_seconds or Q.summary_seconds)
  else
    local id=seat_ids()[p.seat]
    if id==T.me then
      if not T.native_display or T.native_display.key~=stage then T.presentation_remove();T.native_display={key=stage,areas={},caption=caption(p.seat)}end
      ready=p.done and not T.local_scoring and not T.native_tape
    else
      local stream=T.native_streams and T.native_streams[id]
      if stream and stream.key==k then
        local signature=frame_signature(stream.frame)
        if not T.native_display or T.native_display.key~=stage or T.native_display.signature~=signature then
          T.presentation_remove()
          local display={key=stage,signature=signature,remote=true,areas={},hand=copy_table(G.GAME.current_round.current_hand)}
          display.play=make_area(stream.frame,'play',G.play.T,1)
          display.jokers=make_area(stream.frame,'jokers',G.jokers.T,1)
          display.areas={display.play,display.jokers};display.caption=caption(p.seat);display.speed=G.SETTINGS.GAMESPEED;G.SETTINGS.GAMESPEED=stream.speed or display.speed*.75;T.native_display=display
        end
        replay(T.native_display,stream)
        local last=stream.events[#stream.events]
        ready=p.done and stream.cursor>=(p.events or 0)and now()-stream.at>=(last and last.at or 0)+.8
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
      q.native_sort=G.sort_id;q.step=4;q.clock=0
    end
  elseif q.step==4 and q.clock>2 then
    assert(T.native_display and T.native_display.remote,'Native remote stage missing')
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
      q.summary_players=2;q.summary_bounds={};q.step=61;q.clock=.3
    end
  elseif q.step==61 and q.clock>.2 then
    T.presentation_remove()
    local names={'owner','viewer','viewer2','viewer3'};T.view.players={};T.view.show.results={}
    local layout=copy_table(q.frame)
    while #layout.play<5 do local c=copy_table(layout.play[1]);c.id=c.id+100+#layout.play;layout.play[#layout.play+1]=c end
    while #layout.jokers<8 do layout.jokers[#layout.jokers+1]=copy_table(layout.jokers[1])end
    for i=1,q.summary_players do
      T.view.players[names[i]]={};T.view.show.results['s'..i]={score=q.raw,bonus=i==q.summary_players and 10 or 0,category=G.GAME.last_hand_played}
      T.native_snapshots[names[i]]={key=key(G.GAME.round,1),frame=layout}
    end
    T.view.total=q.raw*q.summary_players+10
    if q.request.handshake then
      T.view.coop={last_hand={round=G.GAME.round,volley=1,category='Straight Flush',score=960,frame=layout},votes={},picks={}}
      if q.request.team_card then T.coop_native_fixture=true;T.view.coop.owned={key='handshake',share=50};T.coop_slot_update()end
      T.view.total=T.view.total+960
    end
    T.view.presentation={round=G.GAME.round,volley=1,index=q.summary_players+1,phase='summary',summary_seconds=Q.summary_seconds}
    q.step=6;q.clock=0
  elseif q.step==6 and q.clock>.6 then
    local display=assert(T.native_display);assert(display.box,'Summary missing')
    if q.request.team_card then assert(T.coop_label and not T.coop_label.states.visible,'COOP label overlaps summary')end
    local b=display.box.T
    assert(b.x>=0 and b.y>=0 and b.x+b.w<=G.ROOM_ATTACH.T.w+.05 and b.y+b.h<=G.ROOM_ATTACH.T.h+.05,'Summary outside viewport')
    q.summary_bounds[#q.summary_bounds+1]={players=q.summary_players,x=b.x,y=b.y,w=b.w,h=b.h}
    local file='sequential-summary-'..q.summary_players..'.png'
    love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/'..file,data:encode('png'):getString())end)
    if q.summary_players<4 then q.summary_players=q.summary_players+1;q.step=61;q.clock=0;return end
    write('sequential-native.json',{native_score=q.raw,native_delta=G.GAME.chips-q.before,
      trace_events=#q.events,frames=q.frames,mean_frame_ms=1000*q.seconds/q.frames,
      objects_before=q.object_baseline,objects_after=q.object_end,sort_ids_unchanged=G.sort_id==q.native_sort,
      summary_seconds=Q.summary_seconds,summary_bounds=q.summary_bounds,width=love.graphics.getWidth(),height=love.graphics.getHeight(),
      session_members=0,real_peers=0,fixture_only=true,handshake=q.request.handshake==true,team_card=q.request.team_card==true})
    q.step=7;q.clock=0
  elseif q.step==7 and q.clock>.2 then
    T.presentation_remove();T.presentation_fixture=nil;T.view=q.saved_view;T.me=q.saved_me;T.run_id=q.saved_run
    if q.request.team_card then T.coop_native_fixture=nil;T.coop_remove()end
    q.step=99
  end
end
