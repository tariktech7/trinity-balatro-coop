-- Small native UIBoxes/Sprites, without Card objects or gameplay inventories.
local T=TRINITY
local function passive(obj)
  for _,key in ipairs({'click','drag','hover','collide'}) do obj.states[key].can=false end
end
local function canvas(id,source,focus,others)
  local obj=Moveable(0,0,3.15,focus and 2.45 or others==2 and 1.64 or 1.27)
  obj.trinity_preview_canvas=true
  obj.preview_height=obj.T.h;obj.preview_scale=1
  obj.sprites={};obj.leaving={};passive(obj)
  function obj:draw()
    local entry=source.previews and source.previews[id]
    if not entry or G.TIMERS.REAL-entry.at>T.preview.stale_after or not source.members[id] or not source.members[id].connected then return end
    local f=entry.frame;local used={};self.draw_rects={}
    local play=T.preview.presentation(entry,G.TIMERS.REAL)
    if #f.play>0 and not self.actual_play then self.flip_at=G.TIMERS.REAL end
    self.actual_play=#f.play>0
    -- squeeze narrows a flipping card around its own centre.
    local function card(key,x,y,w,h,front,center_key,squeeze)
      squeeze=squeeze or 1
      local scale=self.preview_scale
      x=(self.T.w-3.15*scale)/2+x*scale
      y=math.max(.02,math.min(y,self.preview_height-h-.02))*scale
      w=w*scale;h=h*scale
      self.draw_rects[key]={x=self.VT.x+x,y=self.VT.y+y,w=w,h=h}
      local center=G.P_CENTERS[f.back or 'b_red']
      if not center or center.set~='Back' then center=G.P_CENTERS.b_red end
      local atlas,pos=G.ASSET_ATLAS.centers,center.pos
      local face_center=center_key and G.P_CENTERS[center_key]
      if face_center and face_center.set~='Enhanced' and face_center.key~='c_base' then face_center=nil end
      if face_center then atlas,pos=G.ASSET_ATLAS[face_center.atlas or 'centers'],face_center.pos end
      local base=front and G.P_CARDS[front]
      if base then atlas,pos=get_front_spriteinfo(base) end
      local sprite=self.sprites[key]
      local from=not sprite and key:sub(1,1)=='p'and 'h'..key:sub(2)
      if from and self.sprites[from]then
        -- The played card is the hand card, so it keeps its sprite and travels.
        sprite=self.sprites[from];self.sprites[key]=sprite;self.sprites[from]=nil
        self.sprites[key..':base'],self.sprites[from..':base']=self.sprites[from..':base'],nil
        if sprite.atlas~=atlas or sprite.sprite_pos.x~=pos.x or sprite.sprite_pos.y~=pos.y then sprite.atlas=atlas;sprite:set_sprite_pos(pos)end
      end
      if not sprite then
        -- New cards are dealt from the right edge once the panel has been shown.
        local start=self.seen and self.T.w-w or x
        sprite=Sprite(self.VT.x+start,self.VT.y+y,w,h,atlas,pos);sprite.preview_w=w;sprite.parent=self;passive(sprite);self.sprites[key]=sprite
      elseif sprite.atlas~=atlas or sprite.sprite_pos.x~=pos.x or sprite.sprite_pos.y~=pos.y then
        sprite.atlas=atlas;sprite:set_sprite_pos(pos)
      end
      used[key]=true
      -- The game already eases hand/drag positions before capture. Ease network steps too.
      local target_x,target_y=self.VT.x+x,self.VT.y+y
      sprite.T.x=target_x;sprite.T.y=target_y
      local blend=1-math.exp(-18*(G.real_dt or .016))
      sprite.VT.x=sprite.VT.x+(target_x-sprite.VT.x)*blend
      sprite.VT.y=sprite.VT.y+(target_y-sprite.VT.y)*blend
      sprite.preview_w=(sprite.preview_w or w)+(w-(sprite.preview_w or w))*blend
      sprite.T.w=w;sprite.T.h=h;sprite.VT.w=sprite.preview_w*squeeze;sprite.VT.h=sprite.VT.h+(h-sprite.VT.h)*blend
      local settled=sprite.VT.x;sprite.VT.x=settled+sprite.preview_w*(1-squeeze)/2
      -- Front atlases contain just the rank/suit ink; draw the native card base first.
      if base then
        local backing=self.sprites[key..':base']
        local base_center=face_center or G.P_CENTERS.c_base
        local base_atlas=G.ASSET_ATLAS[base_center.atlas or 'centers']
        if not backing then backing=Sprite(0,0,w,h,base_atlas,base_center.pos);backing.parent=self;passive(backing);self.sprites[key..':base']=backing
        elseif backing.atlas~=base_atlas or backing.sprite_pos.x~=base_center.pos.x or backing.sprite_pos.y~=base_center.pos.y then
          backing.atlas=base_atlas;backing:set_sprite_pos(base_center.pos)
        end
        used[key..':base']=true
        for _,transform in ipairs({'T','VT'}) do for _,k in ipairs({'x','y','w','h'}) do backing[transform][k]=sprite[transform][k] end end
        backing:draw()
      end
      sprite:draw()
      sprite.VT.x=settled
    end
    local playing=#play>0
    -- Give the relevant row most of the space. Selection rises like the native hand.
    local hand_w=playing and .21 or (focus and .9 or others==2 and .82 or .67)
    local hand_h=hand_w*1.36
    local hand_y=playing and 0 or (focus and .42 or others==2 and .34 or .26)
    local lift=playing and .02 or (focus and .40 or others==2 and .33 or .25)
    for layer=1,2 do for _,c in ipairs(f.hand) do
      if (c.drag or c.selected) == (layer==2) then
        local reveal=source==T and T.coop_reveal and T.coop_reveal()and source.view.round==f.round
        card('h'..c.id,c.x*(3.15-hand_w),hand_y+c.y*.12-(c.selected and lift or 0),hand_w,hand_h,reveal and c.front or nil,reveal and c.center or nil)
      end
    end end
    local width=focus and 1.14 or others==2 and .95 or .74;local step=math.min(width+.07,(3.15-width)/math.max(1,#play-1))
    for i,c in ipairs(play) do
      local flip=math.min(1,(G.TIMERS.REAL-(self.flip_at or -10))/.28)
      local scale=(c.front or c.center) and math.max(.04,math.abs(1-2*flip)) or 1
      local front=flip>=.5 and c.front or nil;local center=flip>=.5 and c.center or nil
      card('p'..c.id,(3.15-width-step*(#play-1))/2+(i-1)*step,
        (focus and .65 or others==2 and .28 or .24)+(1-flip)*.16,width,width*1.36,front,center,scale)
    end
    for key,sprite in pairs(self.sprites) do if not used[key] then
      self.sprites[key]=nil
      self.leaving[#self.leaving+1]={sprite=sprite,at=G.TIMERS.REAL,base=key:sub(-5)==':base',w=sprite.VT.w,h=sprite.VT.h,x=sprite.VT.x,y=sprite.VT.y}
    end end
    -- Cards that left the hand shrink away towards the discard side.
    for layer=1,2 do for i=#self.leaving,1,-1 do
      local item=self.leaving[i];local t=(G.TIMERS.REAL-item.at)/.22
      if t>=1 then item.sprite:remove();table.remove(self.leaving,i)
      elseif item.base==(layer==1)then
        local v=item.sprite.VT;v.w=item.w*(1-t);v.h=item.h*(1-t)
        v.x=item.x+(self.VT.x+self.T.w-item.x)*t*t;v.y=item.y+(item.h-v.h)/2
        item.sprite:draw()
      end
    end end
    self.seen=true
  end
  function obj:remove()
    for _,sprite in pairs(self.sprites) do sprite:remove() end
    for _,item in ipairs(self.leaving) do item.sprite:remove() end
    self.sprites={};self.leaving={};Moveable.remove(self)
  end
  return obj
end
-- A rebuilt panel takes over its predecessor's cards instead of redealing them.
local function inherit(obj,old)
  for _,field in ipairs({'sprites','leaving'})do obj[field],old[field]=old[field],{}end
  for _,sprite in pairs(obj.sprites)do sprite.parent=obj end
  for _,item in ipairs(obj.leaving)do item.sprite.parent=obj end
  obj.actual_play,obj.flip_at,obj.seen=old.actual_play,old.flip_at,old.seen
end
-- The panel is built like Balatro's own field on the left: a coloured frame, a
-- dark ground and one raised box per topic, with the text sizes used there.
local WIDE,TEXT,NAME=3.15,.34,.38
local function row(nodes,maxw) return {n=G.UIT.R,config={align='cm',padding=.02,maxw=maxw},nodes=nodes} end
local function text(value,scale,colour) return {n=G.UIT.T,config={text=value,scale=scale or TEXT,colour=colour or G.C.UI.TEXT_LIGHT,shadow=true}} end
local function box(nodes) return {n=G.UIT.R,config={align='cm',padding=.05,minw=WIDE+.1,r=.1,emboss=.05,colour=G.C.DYN_UI.BOSS_MAIN},nodes=nodes} end
-- Dot, name and state of one player. Long words shrink to their own column.
local function line(mark,name,state,colour)
  return {n=G.UIT.R,config={align='cm',padding=.02},nodes={
    {n=G.UIT.C,config={align='cm',minw=.34},nodes={mark}},
    {n=G.UIT.C,config={align='cl',minw=1.32,maxw=1.32},nodes={text(name,NAME)}},
    {n=G.UIT.C,config={align='cm',minw=.1},nodes={}},
    {n=G.UIT.C,config={align='cr',minw=1.36,maxw=1.36},nodes={text(state,TEXT,colour)}}}}
end
local function lines(value,colour,limit)
  local out={}
  for i,part in ipairs(T.ui_lines(value,23))do
    if i>(limit or 3)then break end
    out[i]=row({text(part,.3,colour)},WIDE)
  end
  return out
end
local function short(name,length)
  local utf8=require('utf8');name=tostring(name or '?'):gsub('[%c]','')
  if not utf8.len(name)then return '?'end
  return utf8.len(name)>length and name:sub(1,utf8.offset(name,length+1)-1)or name
end
-- Two words stand below each other, as on Run Info.
local function panel_button(action,label,colour,wide)
  local words={};for word in label:gsub('%-','- '):gmatch('%S+')do words[#words+1]=word end
  if wide or #words~=2 then words={label}end
  return UIBox_button({button=action,label=words,col=true,minw=wide and WIDE or 1.52,minh=wide and .5 or .72,scale=.34,colour=colour})
end
function T.visual_remove()
  if T.presentation_remove then T.presentation_remove() end
end
function T.clear_visuals()
  if T.native_reset then T.native_reset()end
  T.visual_remove();T.native_streams={};T.native_snapshots={};T.native_tape=nil
end
function T.visual_ui_update(source)
  if T.presentation_update then T.presentation_update(source) end
end
local function vote_context()
  return G.STATE==G.STATES.BLIND_SELECT and 'blind' or G.STATE==G.STATES.SHOP and 'shop'
    or (G.STATE==G.STATES.SELECTING_HAND or G.STATE==G.STATES.HAND_PLAYED or G.STATE==G.STATES.DRAW_TO_HAND) and 'hand' or 'transfer'
end
local function vote_dot(seat,filled)
  local obj=Moveable(0,0,.26,.26);passive(obj)
  function obj:draw()
    prep_draw(self,1)
    love.graphics.setColor(({G.C.RED,G.C.GREEN,G.C.BLUE,G.C.YELLOW})[seat])
    love.graphics.setLineWidth(.035)
    love.graphics.circle(filled and 'fill' or 'line',self.VT.w/2,self.VT.h/2,math.min(self.VT.w,self.VT.h)*.42)
    love.graphics.pop()
  end
  return obj
end
-- Slot names are the mod's own words: native Blind names change per Boss, the
-- player only needs to know which of the three slots was picked.
local function blind_slot_label(slot)
  if slot=='Small' or slot=='Big' or slot=='Boss' then return T.loc('blind_'..string.lower(slot)) end
  return slot and tostring(slot) or nil
end
local function dot_label(dot,blind_key)
  if dot.action=='skip' then return T.loc('vote_skip') end
  if dot.action=='select' and blind_key then return blind_slot_label(blind_key:match(':([^:]+)$')) or T.loc('vote_select') end
  return T.loc('vote_'..(dot.action or 'pending'))
end
function T.vote_ui_nodes(source,context,key,probe)
  local blind_key=key or T.flow.native_key(G.GAME)
  local model=T.visual.indicators(source.view,source.members,context or vote_context(),blind_key)
  if not model then return {},'' end
  local signature={model.kind}
  for _,dot in ipairs(model.dots)do signature[#signature+1]=dot.seat..':'..(dot.action or '-')end
  if model.transfer then local f=model.transfer;signature[#signature+1]=f.from..':'..f.to..':'..f.state..':'..tostring(f.seq)end
  local fingerprint=table.concat(signature,'|')
  if probe then return {},fingerprint end
  local nodes={}
  -- One heading for the shared Blind decision; every row below names the slot.
  -- While hands are played every seat's own box already says who is ready.
  local covers=model.required>0 and model.kind~='hand'
  if covers then
    if model.kind=='blind' then nodes[#nodes+1]=row({text(T.loc('blind_choice'),NAME,G.C.GREEN)}) end
    source.vote_marks=source.vote_marks or {}
    for _,dot in ipairs(model.dots)do
      local mark=vote_dot(dot.seat,dot.action~=nil)
      local state=model.kind..':'..tostring(dot.action)
      if source.vote_marks[dot.seat]~=state then
        source.vote_marks[dot.seat]=state
        if dot.action then mark:juice_up(.6,.3)end
      end
      nodes[#nodes+1]=line({n=G.UIT.O,config={object=mark}},short(dot.name or dot.seat,10),
        dot_label(dot,model.kind=='blind' and blind_key or nil),dot.action=='skip'and G.C.ORANGE or dot.action and G.C.GREEN or nil)
    end
    if model.conflict then nodes[#nodes+1]=row({text(T.loc('vote_disagree'),TEXT,G.C.ORANGE)},WIDE)end
  end
  if model.transfer then
    local f=model.transfer
    local dots={}
    if f.state=='accepted' then local check=Sprite(0,0,.26,.26,G.ASSET_ATLAS.icons,{x=1,y=0});passive(check);dots[#dots+1]={n=G.UIT.O,config={object=check}} end
    for _,seat in ipairs({f.from,f.to})do dots[#dots+1]={n=G.UIT.O,config={object=vote_dot(seat,seat==f.from or f.state~='offered')}} end
    dots[#dots+1]=text(' '..T.loc('vote_transfer')..': '..T.loc('vote_'..f.state),.3)
    nodes[#nodes+1]=row(dots,WIDE);signature[#signature+1]=f.from..':'..f.to..':'..f.state..':'..tostring(f.seq)
  end
  return nodes,fingerprint,covers
end
function T.preview_ui_remove()
  if T.preview_box then T.preview_box:remove();T.preview_box=nil end
  T.preview_ui_signature=nil
  if T.preview_hand_area then
    local a=T.preview_hand_area
    if math.abs(a.area.T.w-a.width)<.001 then a.area.T.w=a.original end
    T.preview_hand_area=nil
  end
end
-- A run is full with the seats it started with; only an open lobby has room.
function T.seat_total(source,seats)
  if source.run_id or source.view then return seats end
  return T.lobby_capacity()
end
-- "Bugra is in the settings", below the Jokers while the game waits for Bugra.
function T.menu_note_update(source)
  local id,menu
  if source and not G.OVERLAY_MENU and G.hand and G.STAGE==G.STAGES.RUN
    and G.STATE~=G.STATES.SHOP and G.STATE~=G.STATES.BLIND_SELECT then id,menu=T.preview.blocker(source,G.TIMERS.REAL)end
  -- A short look into a menu is not worth a message.
  local note=id and T.loc(menu=='settings'and 'in_settings'or 'in_menu',short(source.members[id].name,12))
  if note~=T.menu_note_text then T.menu_note_text=note;T.menu_note_at=G.TIMERS.REAL end
  if T.menu_note and (T.menu_note.REMOVED or T.menu_note.note~=note)then
    if not T.menu_note.REMOVED then T.menu_note:remove()end
    T.menu_note=nil
  end
  if not note or T.menu_note or G.TIMERS.REAL-T.menu_note_at<.6 then return end
  T.menu_note=UIBox({definition={n=G.UIT.ROOT,config={align='cm',colour=G.C.BLACK,r=.1,padding=.18,emboss=.05},nodes={
    {n=G.UIT.O,config={object=DynaText({string={note},colours={G.C.ORANGE},shadow=true,float=true,silent=true,pop_in=0,scale=.5})}}}},
    config={align='bm',offset={x=0,y=.45},major=G.jokers,bond='Weak'}})
  T.menu_note.note=note
end
-- One filled circle per vote, in the voter's colour, on the corner of the very
-- button that was chosen. Rebuilt only when a vote or the Blind box changes.
local function find_button(e,action)
  if e.config and e.config.button==action then return e end
  for _,c in pairs(e.children or {})do local found=find_button(c,action);if found then return found end end
end
local function badge(seat)
  local obj=Moveable(0,0,.36,.36);passive(obj);obj.seat=seat
  function obj:draw()
    prep_draw(self,1)
    love.graphics.setColor(G.C.WHITE);love.graphics.circle('fill',self.VT.w/2,self.VT.h/2,self.VT.w*.5)
    love.graphics.setColor(({G.C.RED,G.C.GREEN,G.C.BLUE,G.C.YELLOW})[seat]);love.graphics.circle('fill',self.VT.w/2,self.VT.h/2,self.VT.w*.38)
    love.graphics.pop()
  end
  return obj
end
function T.vote_badges_update(source)
  local marks=T.vote_badges or {};T.vote_badges=marks
  local which=G.STATE==G.STATES.BLIND_SELECT and G.blind_select and G.GAME.blind_on_deck
  local box=which and G.blind_select_opts and G.blind_select_opts[which:lower()]
  local model=box and not box.REMOVED and box.UIRoot and source and source.view
    and T.visual.indicators(source.view,source.members,'blind',T.flow.native_key(G.GAME))
  for _,action in ipairs({'select','skip'})do
    local seats={}
    for _,dot in ipairs(model and model.dots or {})do if dot.action==action then seats[#seats+1]=dot.seat end end
    local key=table.concat(seats,',')
    local mark=marks[action]
    if mark and (mark.key~=key or mark.owner~=box or mark.REMOVED)then
      if not mark.REMOVED then mark:remove()end
      marks[action]=nil
    end
    local button=#seats>0 and not marks[action] and find_button(box.UIRoot,action..'_blind')
    if button then
      local nodes={}
      for _,seat in ipairs(seats)do
        local dot=badge(seat)
        if not(mark and mark.seats[seat])then dot:juice_up(.6,.3)end
        nodes[#nodes+1]={n=G.UIT.C,config={align='cm',padding=.02},nodes={{n=G.UIT.O,config={object=dot}}}}
      end
      local ui=UIBox{definition={n=G.UIT.ROOT,config={align='cm',colour=G.C.CLEAR},nodes={{n=G.UIT.R,config={align='cm'},nodes=nodes}}},
        config={align='tri',offset={x=.16,y=-.2},major=button,bond='Strong'}}
      passive(ui);ui.key=key;ui.owner=box;ui.seats={}
      for _,seat in ipairs(seats)do ui.seats[seat]=true end
      marks[action]=ui
    end
  end
end
-- Wide windows leave a free border beside the table; the panel leans into it.
function T.preview_shift()return -.08+math.max(0,math.min(.4,(G.ROOM and G.ROOM.T.x or 0)-.3))end
-- True while every player owes the same decision, so the votes name them all.
function T.votes_open(source,context,key)
  local model=T.visual.indicators(source.view,source.members,context or vote_context(),key or T.flow.native_key(G.GAME))
  if not model or model.required==0 or model.kind=='hand'then return false end
  local ids=T.visual.seats(source.view.players);local own
  for _,dot in ipairs(model.dots)do if ids[dot.seat]==source.me then own=dot.action end end
  return true,own
end
function T.preview_ui_update(fixture)
  local source=fixture or T
  if T.presentation_fixture then T.presentation_update(T);return end
  T.menu_note_update(source.lobby and not T.joining and not T.solo_content and source or nil)
  T.vote_badges_update(source.lobby and not T.joining and not T.solo_content and source or nil)
  if not source.lobby or T.joining or T.solo_content or G.OVERLAY_MENU then T.visual_remove();T.preview_ui_remove();return end
  T.visual_ui_update(source)
  if source==T and G.TIMERS.REAL-(T.preview_layout_at or -10)<.1 then return end
  T.preview_layout_at=G.TIMERS.REAL
  local focus=source.preview_focus
  if focus and not source.members[focus] then focus=nil;source.preview_focus=nil end
  local connected,seats=T.preview.count(source.members)
  if seats==2 and not focus then for id in pairs(source.members) do if id~=source.me then focus=id end end end
  source.preview_labels=source.preview_labels or {}
  -- This runs ten times a second and mostly ends at the signature check below.
  -- Describe objects here and create them after it: every Moveable, Sprite or
  -- DynaText made before that check would stay in G.I forever and cost FPS.
  local nodes={}
  -- During a run the boxes already show who is there; only a gap needs a line.
  if not source.view or connected<seats then
    nodes[1]=row({text(T.loc('lobby')..' '..connected..'/'..T.seat_total(source,seats),NAME,connected<seats and G.C.ORANGE or G.C.GREEN)})
  end
  local _,vote_signature=T.vote_ui_nodes(source,source.qa_context,source.qa_key,true)
  local blind_screen=G.STATE==G.STATES.BLIND_SELECT
  -- Boxes for votes replace the plain player rows on the Blind screen and in the shop.
  local voting,own_vote=T.votes_open(source,source.qa_context,source.qa_key)
  if source.view then
    source.preview_summary=source.preview_summary or {}
    source.preview_summary.chips=T.loc('team_chips')..' '..number_format(T.shown_total and T.shown_total(source.view)or source.view.total or 0)..' / '..number_format(source.view.target or 0)
    local chips=text(nil,.3,G.C.CHIPS);chips.config.ref_table=source.preview_summary;chips.config.ref_value='chips'
    -- The native Round score shows the same number while a Blind is played.
    if source.view.phase~='BLIND_ACTIVE' and G.STATE~=G.STATES.BLIND_SELECT and (source.view.target or 0)>0 then nodes[#nodes+1]=row({chips},WIDE)end
    local barrier=source.view.hand_barrier
    source.preview_summary.barrier=barrier and type(barrier.ready)=='number' and type(barrier.required)=='number' and source.view.phase=='BLIND_ACTIVE' and
      (barrier.active and T.loc('vote_resolving') or T.loc('hand_ready')..' '..barrier.ready..'/'..barrier.required) or ''
    local ready=text(nil,TEXT,G.C.GREEN);ready.config.ref_table=source.preview_summary;ready.config.ref_value='barrier'
    if source.view.phase=='BLIND_ACTIVE' and seats==2 and source.preview_summary.barrier~='' then nodes[#nodes+1]=row({ready},WIDE)end
  end
  if fixture then nodes[#nodes+1]=row({text('UI fixture / no peers',.2,G.C.ORANGE)}) end
  local top=#nodes
  local signature={tostring(connected),tostring(seats),focus or 'all',
    tostring(G.ROOM_ATTACH.T.w),tostring(G.ROOM_ATTACH.T.h),tostring(G.deck and G.deck.T.y),
    tostring(T.preview_hidden),tostring(voting),tostring(source.preview_summary and source.preview_summary.barrier~=''),tostring(source.pending_action and source.pending_action.stage),tostring(source.view~=nil),source.view and tostring(source.view.phase)or '',source.status or '',tostring(G.STATE),
    G.STATE==G.STATES.BLIND_SELECT and source.blind_choice_status or '',
    source.view and tostring(source.view.plan~=nil) or 'nil',
    source.view and source.view.presentation and source.view.sy and source.view.sy.last_chain_volley==source.view.presentation.volley and source.view.sy.last_chain or '',vote_signature}
  local ids={};for id in pairs(source.members) do ids[#ids+1]=id end;table.sort(ids)
  local shared
  for _,id in ipairs(ids) do
    local m=source.members[id];local e=source.previews and source.previews[id]
    local fresh=m.connected and e and G.TIMERS.REAL-e.at<=T.preview.stale_after
    local f=fresh and e.frame
    local selected=0;if f then for _,c in ipairs(f.hand) do if c.selected then selected=selected+1 end end end
    local menu=id~=source.me and f and f.menu
    local state=menu and 'status_'..menu or T.preview.status(source.view,id,m,id==source.me and source==T and {phase=G.STATE==G.STATES.SHOP and 'shop' or nil} or f)
    -- One word is enough next to a name; the sentence would be too small to read.
    local status=T.loc(({hand_queued='vote_queued',hand_resolving='vote_resolving'})[state]or state)
    if f and f.phase=='hand' and not menu then status=status..' '..selected..'/'..#f.hand end
    local name=id==source.me and T.loc('preview_you')or short(m.name,12)
    source.preview_labels[id]=source.preview_labels[id] or {}
    source.preview_labels[id].name=name
    local seat;for i,other in ipairs(ids)do if other==id then seat=i end end
    local p=source.view and source.view.players and source.view.players[id]
    local locked=p and (p.hand_ready or p.pending)and true or false
    -- What a teammate can still do, for gifts and for timing the last hands.
    source.preview_labels[id].stock=p and T.loc('preview_stock',math.max(0,p.hands or 0),number_format(math.floor(p.money or 0)))or ''
    local parts={}
    local colour=(menu or not m.connected) and G.C.ORANGE or(locked or p and p.ready)and G.C.GREEN or nil
    if m.connected then parts[1]=line({n=G.UIT.O,config={dot={seat,locked or p and p.ready and true or false}}},name,status,colour)
    else
      parts[1]=line({n=G.UIT.O,config={dot={seat,false}}},name,'...',colour)
      for _,part in ipairs(lines(status,colour,2))do parts[#parts+1]=part end
    end
    if seats==2 and p and source.view.phase=='BLIND_ACTIVE' and id~=source.me then
      local stock=text(nil,TEXT,G.C.MONEY);stock.config.ref_table=source.preview_labels[id];stock.config.ref_value='stock';parts[#parts+1]=row({stock},WIDE)
    end
    -- The Blind screen must stay clear: no card previews over the native Blinds.
    local show_cards=not T.preview_hidden and id~=source.me
      and G.STATE~=G.STATES.BLIND_SELECT and (not focus or focus==id)
    local has_cards=f and (#f.hand>0 or #T.preview.presentation(e,G.TIMERS.REAL)>0)
    if show_cards then
      if has_cards then parts[#parts+1]=row({{n=G.UIT.O,config={preview_id=id}}})
      -- Outside a Blind nobody holds cards; the status line already says where they are.
      elseif not source.view or source.view.phase=='BLIND_ACTIVE' then parts[#parts+1]=row({text(T.loc('preview_waiting_cards'),.3)},WIDE) end
    end
    -- Without cards one box holds everybody and leaves room for the team Joker.
    if blind_screen and not voting then
      shared=shared or {};for _,part in ipairs(parts)do shared[#shared+1]=part end
    elseif not voting then nodes[#nodes+1]=box(parts)end
    signature[#signature+1]=id..name..status..tostring(m.connected)..tostring(locked)..tostring(p and p.ready)
    signature[#signature+1]=tostring(show_cards and has_cards or false)..(f and f.phase or '')
  end
  if shared then nodes[#nodes+1]=box(shared)end
  if seats==1 then nodes[#nodes+1]=row({text(T.loc('preview_waiting'),.3)},WIDE) end
  local message=source.status
  -- The own choice already stands in the list.
  if blind_screen and source.blind_choice_status then message=not own_vote and source.blind_choice_status or nil end
  if message and message~='' then
    for _,part in ipairs(lines(message,G.C.ORANGE,seats>2 and not voting and 2 or 3))do nodes[#nodes+1]=part end
  end
  if source.view and source.view.presentation and source.view.sy and source.view.sy.last_chain
    and source.view.sy.last_chain_volley==source.view.presentation.volley then
    nodes[#nodes+1]=row({text(T.loc('chain')..': '..T.chain_name(source.view.sy.last_chain),TEXT,G.C.PURPLE)},WIDE)
  end
  -- An open team purchase holds back Next Round, so everybody has to see it.
  local co=source.view and source.view.coop
  if co and co.action and next(co.votes or {}) then
    local yes=0;for _ in pairs(co.votes)do yes=yes+1 end
    local purchase=T.loc('coop_vote_'..co.action)..' '..yes..'/'..seats
    nodes[#nodes+1]=row({text(purchase,TEXT,G.C.GREEN)},WIDE);signature[#signature+1]=purchase
  end
  local pair=source.view and(source.view.coop or fixture)
  signature[#signature+1]=tostring(not not pair)
  local key=table.concat(signature,'|')
  if key==T.preview_ui_signature then return end
  nodes[#nodes+1]={n=G.UIT.R,config={align='cm',padding=.05},nodes={
    pair and panel_button('trinity_coop_menu',T.loc('coop_short'),G.C.GREEN)or nil}}
  local buttons=nodes[#nodes].nodes;buttons[#buttons+1]=panel_button('trinity_team',T.loc('team_actions'),G.C.BLUE,not pair)
  -- Detach the live cards first; removing the box would delete them.
  local previous={}
  for id,obj in pairs(T.preview_canvases or {})do if not obj.REMOVED then
    previous[id]={sprites=obj.sprites,leaving=obj.leaving,actual_play=obj.actual_play,flip_at=obj.flip_at,seen=obj.seen}
    obj.sprites={};obj.leaving={}
  end end
  T.preview_ui_remove();T.preview_ui_signature=key;T.preview_canvases={}
  -- Without a plan there is nothing to vote on yet; say so instead of showing a
  -- Blind screen that looks like a dead button.
  local insert_at=top+1
  if G.STATE==G.STATES.BLIND_SELECT and source.view and not source.view.plan and seats>=2 then
    for _,part in ipairs(lines(T.loc('blind_waiting'),G.C.ORANGE)) do table.insert(nodes,insert_at,part);insert_at=insert_at+1 end
  end
  local vote_nodes=T.vote_ui_nodes(source,source.qa_context,source.qa_key)
  if #vote_nodes>0 then table.insert(nodes,insert_at,box(vote_nodes))end
  local canvases={};local canvas_height=0
  local function fill(list)for _,n in ipairs(list or {})do
    if n.config and n.config.dot then n.config.object=vote_dot(n.config.dot[1],n.config.dot[2]) end
    if n.config and n.config.preview_id then
      n.config.object=canvas(n.config.preview_id,source,focus~=nil,seats-1)
      local id=n.config.preview_id;T.preview_canvases[id]=n.config.object
      if previous[id]then inherit(n.config.object,previous[id]);previous[id]=nil end
      canvases[#canvases+1]=n.config.object;canvas_height=canvas_height+n.config.object.T.h
    end
    fill(n.nodes)
  end end
  fill(nodes)
  for _,old in pairs(previous)do
    for _,sprite in pairs(old.sprites)do sprite:remove()end
    for _,item in ipairs(old.leaving)do item.sprite:remove()end
  end
  T.preview_box=UIBox({definition={n=G.UIT.ROOT,config={align='cm',colour=G.C.DYN_UI.MAIN,r=.1,padding=.05},nodes={
      {n=G.UIT.R,config={align='cm',colour=G.C.DYN_UI.BOSS_DARK,r=.1,padding=.05},nodes=nodes}}},
    config={align='tri',offset={x=T.preview_shift(),y=2.95},major=G.ROOM_ATTACH,bond='Weak'}})
  local bottom=G.ROOM_ATTACH.T.h-.12
  if G.STAGE==G.STAGES.RUN and G.deck then bottom=math.min(bottom,G.deck.T.y-.12) end
  local available=bottom-2.95
  if canvas_height>0 and T.preview_box.T.h>available then
    local scale=math.max(.05,math.min(1,(available-(T.preview_box.T.h-canvas_height))/canvas_height))
    for _,obj in ipairs(canvases)do obj.preview_scale=scale;obj.T.h=obj.preview_height*scale end
    T.preview_box:recalculate()
  end
end

function T.preview_reserve_space()
  local show=T.preview_box and G.hand and G.STAGE==G.STAGES.RUN
  local a=T.preview_hand_area
  if a and (not show or a.area~=G.hand) then
    if math.abs(a.area.T.w-a.width)<.001 then a.area.T.w=a.original end
    T.preview_hand_area=nil;a=nil
  end
  if show and not a then
    local width=math.max(4,G.hand.T.w-.85)
    T.preview_hand_area={area=G.hand,original=G.hand.T.w,width=width};G.hand.T.w=width
  end
end

-- Native rendering fixtures only. These never create session members or peers.
function T.visual_qa_update(dt)return T.sequence_qa_update(dt)end
-- Explicit local layout fixture: no session members, invitations or peer traffic.
function T.preview_qa_update(dt)
  local q=T.qa;q.clock=q.clock+dt
  if q.clock>45 then error('Preview native UI fixture timed out at '..q.step) end
  local function write(name,value) T.fs.write(q.request.output..'/'..name,require('json').encode(value)) end
  if q.step==0 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and G.TIMERS.REAL>3 then
    if q.request.width and not q.sized then
      q.sized=true;assert(love.window.setMode(q.request.width,q.request.height,{resizable=true}));q.clock=0;return
    end
    if q.request.language then G.SETTINGS.language=q.request.language;G:set_language();SMODS.load_mod_localization(T.mod.path,T.mod.id)end
    G.SETTINGS.tutorial_complete=true;G.FUNCS.start_run(nil,{stake=1,seed='PREVIEWQ'});q.step=1
  elseif q.step==1 and G.STATE==G.STATES.BLIND_SELECT and G.blind_select and not G.CONTROLLER.locked then
    G.FUNCS.select_blind({UIBox=G.blind_select_opts.small,config={ref_table=G.P_BLINDS.bl_small}});q.step=2
  elseif q.step==2 and G.STATE==G.STATES.SELECTING_HAND and #G.hand.cards>=5 and not G.CONTROLLER.locked then
    q.fixture={me='local',lobby='layout-only',members={['local']={name='Local',connected=true}},previews={},view={phase='BLIND_ACTIVE',players={['local']={entered=true,hands=4}}}}
    q.layout_cases={{seats=2,state='hand'},{seats=3,state='hand'},{seats=4,state='hand'},{seats=4,state='play'},{seats=4,state='focus'}}
    if q.request.scenes then q.layout_cases={{seats=q.request.scenes,state='hand'}}end
    if q.request.team_card then T.coop_native_fixture=true;T.coop_view=function()return {coop={owned={key='handshake',share=50}}}end;T.coop_ids=function()return {'local','fixture1'}end end
    q.layout_case=1;q.before_sort_id=G.sort_id;q.before_hand_width=G.hand.T.w;q.clock=0;q.step=3
  elseif q.step==3 then
    local source=q.fixture
    local case=q.layout_cases[q.layout_case]
    source.preview_focus=case.state=='focus' and 'fixture2' or nil
    for i=1,case.seats-1 do
      local id='fixture'..i
      source.members[id]={name=({'Layout Alex','Layout Sam','Layout Robin'})[i],connected=true}
      local f=assert(T.preview.capture(G,1))
      for k,c in ipairs(f.hand) do c.x=(k-1)/(#f.hand-1);c.y=0;c.selected=k<=2;c.drag=false end
      f.play={}
      if case.state~='hand' then
        for k,front in ipairs({'S_A','H_A','C_A','D_K','S_K'}) do
          local c=table.remove(f.hand,1);f.play[k]={id=c.id,front=front}
        end
        f.phase='play'
        for k,c in ipairs(f.hand) do c.selected=false;c.x=(k-1)/math.max(1,#f.hand-1) end
      end
      source.view.players[id]={entered=true,hands=4,hand_ready=case.state=='hand' and i<case.seats-1}
      source.previews[id]={frame=f,at=G.TIMERS.REAL}
    end
    if q.clock>2 then
      q.bounds=q.bounds or {}
      local b=assert(T.preview_box).VT
      assert(b.x>=0 and b.y>=0 and b.x+b.w<=G.ROOM_ATTACH.T.w+math.max(.02,G.ROOM.T.x-.1),'Preview outside horizontal viewport')
      assert(b.y+b.h<=G.deck.T.y-.1,'Preview overlaps original deck')
      local team=T.coop_slot_card()
      if q.request.team_card then
        local v=assert(team,'Team Joker missing').VT
        assert(v.x+v.w<=b.x or v.y>=b.y+b.h,'Team Joker overlaps the team panel')
        assert(v.x+v.w<=G.deck.T.x+.25 or v.y+v.h<=G.deck.T.y,'Team Joker overlaps the deck')
      end
      local record={seats=case.seats,state=case.state,deck_top=G.deck.T.y,box={x=b.x,y=b.y,w=b.w,h=b.h},canvases={}}
      for _,obj in ipairs(G.I.MOVEABLE) do if obj.trinity_preview_canvas and not obj.REMOVED then
        local v=obj.VT;local entry={x=v.x,y=v.y,w=v.w,h=v.h,sprites={}}
        assert(obj.preview_scale>=.55,'The cards in the panel are too small: '..obj.preview_scale)
        for key,sprite in pairs(obj.sprites)do
          local s=sprite.VT;entry.sprites[key]={x=s.x,y=s.y,w=s.w,h=s.h}
          assert(s.x>=b.x-.02 and s.x+s.w<=b.x+b.w+.02 and s.y>=b.y-.02 and s.y+s.h<=b.y+b.h+.02,'Preview sprite outside panel')
        end
        record.canvases[#record.canvases+1]=entry
      end end
      assert(#record.canvases==(case.state=='focus' and 1 or case.seats-1),'Missing native preview canvas')
      assert(source.preview_labels['local'].name:find(T.loc('preview_you'),1,true),'Local player label missing')
      q.bounds[#q.bounds+1]=record;write('preview-bounds.json',q.bounds)
      local file='preview-'..case.seats..'-'..case.state..'.png'
      love.graphics.captureScreenshot(function(data) T.fs.write(q.request.output..'/'..file,data:encode('png'):getString()) end)
      if q.layout_case==#q.layout_cases then
        q.step=4;q.clock=0
      else q.layout_case=q.layout_case+1;q.clock=0 end
    end
  elseif q.request.scenes and q.step>=4 and q.step<=10 then
    -- The same panel next to five played cards, the shop and the next Blinds.
    for _,e in pairs(q.fixture.previews)do e.at=G.TIMERS.REAL end
    q.fixture.preview_focus=nil
    local function shot(name)
      love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/scene-'..name..'.png',data:encode('png'):getString())end)
    end
    local function box(o)local v=o.VT;return {x=v.x,y=v.y,w=v.w,h=v.h}end
    local function record(name,objects)
      q.scenes=q.scenes or {};local out={panel=T.preview_box and box(T.preview_box),team=T.coop_slot_card() and box(T.coop_slot_card()),others={}}
      for _,o in ipairs(objects)do out.others[#out.others+1]=box(o)end
      q.scenes[name]=out;write('scenes.json',q.scenes);shot(name)
      local a=out.team
      if a then for _,b in ipairs(out.others)do
        assert(a.x+.05>=b.x+b.w or a.x+a.w<=b.x+.05 or a.y+.05>=b.y+b.h or a.y+a.h<=b.y+.05,'Team Joker covers something in scene '..name)
      end end
    end
    if q.step==4 and q.clock>.4 then
      G.GAME.blind.chips=1;G.hand:unhighlight_all();for i=1,5 do G.hand:add_to_highlighted(G.hand.cards[i])end
      G.FUNCS.play_cards_from_highlighted();q.step=5;q.clock=0
    elseif q.step==5 and #G.play.cards==5 and q.clock>.9 then record('play',G.play.cards);q.step=6;q.clock=0
    elseif q.step==6 and G.STATE==G.STATES.ROUND_EVAL and q.clock>2 then
      for _,b in ipairs(G.I.UIBOX)do local e=b:get_UIE_by_ID('cash_out_button');if e and e.config.button=='cash_out' then G.FUNCS.cash_out(e);q.step=7;q.clock=0;break end end
    elseif q.step==7 and G.STATE==G.STATES.SHOP and G.shop and q.clock>4 then record('shop',{G.shop,G.shop_jokers});q.step=8;q.clock=0
    elseif q.step==8 and q.clock>.3 then G.FUNCS.toggle_shop();q.step=9;q.clock=0
    elseif q.step==9 and G.STATE==G.STATES.BLIND_SELECT and G.blind_select and q.clock>3 then
      record('blind',{G.blind_select_opts.small,G.blind_select_opts.big,G.blind_select_opts.boss});q.step=10;q.clock=0
    elseif q.step==10 and q.clock>.5 then write('scenes-done.json',true);q.step=99 end
  elseif q.step==4 and q.clock>.4 then
        assert(G.sort_id==q.before_sort_id,'Preview must not create gameplay Card objects')
        T.preview_ui_remove();T.preview_reserve_space()
        assert(G.hand.T.w==q.before_hand_width,'Hand layout must be restored when the sidebar closes')
        write('preview-layout.json',{seats={2,3,4},states={'hand','play','focus'},native_sprites=true,session_members=0,simulated_peers=false,
          hand_cards=#G.hand.cards,sort_id=G.sort_id,playing_cards=#G.playing_cards,
          hand_width_restored=true,
          width=love.graphics.getWidth(),height=love.graphics.getHeight()})
        q.step=99;q.clock=0
  elseif q.step==99 then
    for id,e in pairs(q.fixture.previews) do
      e.at=G.TIMERS.REAL
    end
    q.clock=0
  end
end
