-- Small native UIBoxes/Sprites, without Card objects or gameplay inventories.
local T=TRINITY
local function passive(obj)
  for _,key in ipairs({'click','drag','hover','collide'}) do obj.states[key].can=false end
end
local function canvas(id,source,focus,others)
  local obj=Moveable(0,0,3.15,focus and 2.45 or others==2 and 1.64 or 1.27)
  obj.sprites={};passive(obj)
  function obj:draw()
    local entry=source.previews and source.previews[id]
    if not entry or G.TIMERS.REAL-entry.at>T.preview.stale_after or not source.members[id] or not source.members[id].connected then return end
    local f=entry.frame;local used={}
    local play=T.preview.presentation(entry,G.TIMERS.REAL)
    if #f.play>0 and not self.actual_play then self.flip_at=G.TIMERS.REAL end
    self.actual_play=#f.play>0
    local function card(key,x,y,w,h,front,center_key)
      local center=G.P_CENTERS[f.back or 'b_red']
      if not center or center.set~='Back' then center=G.P_CENTERS.b_red end
      local atlas,pos=G.ASSET_ATLAS.centers,center.pos
      local face_center=center_key and G.P_CENTERS[center_key]
      if face_center and face_center.set~='Enhanced' and face_center.key~='c_base' then face_center=nil end
      if face_center then atlas,pos=G.ASSET_ATLAS[face_center.atlas or 'centers'],face_center.pos end
      local base=front and G.P_CARDS[front]
      if base then atlas,pos=get_front_spriteinfo(base) end
      local sprite=self.sprites[key]
      if not sprite then
        sprite=Sprite(self.VT.x+x,self.VT.y+y,w,h,atlas,pos);sprite.parent=self;passive(sprite);self.sprites[key]=sprite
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
      sprite.T.w=w;sprite.T.h=h;sprite.VT.w=w;sprite.VT.h=h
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
    end
    local playing=#play>0
    -- Give the relevant row most of the space. Selection rises like the native hand.
    local hand_w=playing and .21 or (focus and .9 or others==2 and .82 or .67)
    local hand_h=hand_w*1.36
    local hand_y=playing and 0 or (focus and .42 or others==2 and .34 or .26)
    local lift=playing and .02 or (focus and .40 or others==2 and .33 or .25)
    for layer=1,2 do for _,c in ipairs(f.hand) do
      if (c.drag or c.selected) == (layer==2) then
        card('h'..c.id,c.x*(3.15-hand_w),hand_y+c.y*.12-(c.selected and lift or 0),hand_w,hand_h)
      end
    end end
    local width=focus and 1.14 or others==2 and .95 or .74;local step=math.min(width+.07,(3.15-width)/math.max(1,#play-1))
    for i,c in ipairs(play) do
      local flip=math.min(1,(G.TIMERS.REAL-(self.flip_at or -10))/.28)
      local scale=(c.front or c.center) and math.max(.04,math.abs(1-2*flip)) or 1
      local front=flip>=.5 and c.front or nil;local center=flip>=.5 and c.center or nil
      card('p'..c.id,(3.15-width-step*(#play-1))/2+(i-1)*step+(width-width*scale)/2,
        (focus and .65 or others==2 and .28 or .24)+(1-flip)*.16,width*scale,width*1.36,front,center)
    end
    for key,sprite in pairs(self.sprites) do if not used[key] then sprite:remove();self.sprites[key]=nil end end
  end
  function obj:remove()
    for _,sprite in pairs(self.sprites) do sprite:remove() end
    self.sprites={};Moveable.remove(self)
  end
  return obj
end
local function row(nodes) return {n=G.UIT.R,config={align='cm',padding=.025},nodes=nodes} end
local function text(value,scale,colour) return {n=G.UIT.T,config={text=value,scale=scale,colour=colour or G.C.WHITE}} end
function T.preview_ui_remove()
  if T.preview_box then T.preview_box:remove();T.preview_box=nil end
  T.preview_ui_signature=nil
  if T.preview_hand_area then
    local a=T.preview_hand_area
    if math.abs(a.area.T.w-a.width)<.001 then a.area.T.w=a.original end
    T.preview_hand_area=nil
  end
end
function T.preview_ui_update(fixture)
  local source=fixture or T
  if not source.lobby or T.joining or T.solo_content or G.OVERLAY_MENU or T.preview_hidden then T.preview_ui_remove();return end
  local focus=source.preview_focus
  if focus and not source.members[focus] then focus=nil;source.preview_focus=nil end
  local connected,seats=T.preview.count(source.members)
  if seats==2 and not focus then for id in pairs(source.members) do if id~=source.me then focus=id end end end
  source.preview_labels=source.preview_labels or {}
  local nodes={row({text(T.loc('lobby')..' '..connected..'/4',.28,G.C.GREEN)})}
  if fixture then nodes[#nodes+1]=row({text('UI fixture / no peers',.18,G.C.ORANGE)}) end
  local signature={tostring(connected),tostring(seats),focus or 'all'}
  local ids={};for id in pairs(source.members) do ids[#ids+1]=id end;table.sort(ids)
  for _,id in ipairs(ids) do if id~=source.me then
    local m=source.members[id];local e=source.previews and source.previews[id]
    local fresh=m.connected and e and G.TIMERS.REAL-e.at<=T.preview.stale_after
    local f=fresh and e.frame
    local selected=0;if f then for _,c in ipairs(f.hand) do if c.selected then selected=selected+1 end end end
    local player=source.view and source.view.players[id]
    local status=not m.connected and T.loc('recovering') or not f and '...'
      or player and player.hand_ready and 'OK' or selected..'/'..#f.hand
    local name=tostring(m.name or '?'):gsub('[%c]','')
    local utf8=require('utf8');if utf8.len(name)>12 then name=name:sub(1,utf8.offset(name,13)-1)..'...' end
    source.preview_labels[id]=source.preview_labels[id] or {}
    source.preview_labels[id].status=name..'  '..status
    local label=text(nil,.26,G.C.UI.TEXT_LIGHT)
    label.config.ref_table=source.preview_labels[id];label.config.ref_value='status'
    nodes[#nodes+1]=row({label})
    if not focus or focus==id then nodes[#nodes+1]=row({{n=G.UIT.O,config={preview_id=id}}}) end
    signature[#signature+1]=id..name..tostring(m.connected)
  end end
  if seats==1 then nodes[#nodes+1]=row({text(T.loc('preview_waiting'),.22)}) end
  local key=table.concat(signature,'|')
  if key==T.preview_ui_signature then return end
  T.preview_ui_remove();T.preview_ui_signature=key
  for _,r in ipairs(nodes) do for _,n in ipairs(r.nodes) do
    if n.config.preview_id then n.config.object=canvas(n.config.preview_id,source,focus~=nil,seats-1) end
  end end
  T.preview_box=UIBox({definition={n=G.UIT.ROOT,config={align='cm',colour=G.C.BLACK,r=.1,padding=.06},nodes=nodes},
    config={align='tri',offset={x=-.08,y=2.95},major=G.ROOM_ATTACH,bond='Weak'}})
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

-- Explicit local layout fixture: no session members, invitations or peer traffic.
function T.preview_qa_update(dt)
  local q=T.qa;q.clock=q.clock+dt
  if q.clock>45 then error('Preview native UI fixture timed out at '..q.step) end
  local function write(name,value) T.fs.write(q.request.output..'/'..name,require('json').encode(value)) end
  if q.step==0 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and G.TIMERS.REAL>3 then
    if q.request.width and not q.sized then
      q.sized=true;assert(love.window.setMode(q.request.width,q.request.height,{resizable=true}));q.clock=0;return
    end
    G.SETTINGS.tutorial_complete=true;G.FUNCS.start_run(nil,{stake=1,seed='PREVIEWQ'});q.step=1
  elseif q.step==1 and G.STATE==G.STATES.BLIND_SELECT and G.blind_select and not G.CONTROLLER.locked then
    G.FUNCS.select_blind({UIBox=G.blind_select_opts.small,config={ref_table=G.P_BLINDS.bl_small}});q.step=2
  elseif q.step==2 and G.STATE==G.STATES.SELECTING_HAND and #G.hand.cards>=5 and not G.CONTROLLER.locked then
    q.fixture={me='local',lobby='layout-only',members={['local']={name='Local',connected=true}},previews={},view={players={}}}
    q.layout_cases={{seats=2,state='hand'},{seats=3,state='hand'},{seats=4,state='hand'},{seats=4,state='play'},{seats=4,state='focus'}}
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
      source.view.players[id]={hand_ready=case.state=='hand' and i<case.seats-1}
      source.previews[id]={frame=f,at=G.TIMERS.REAL}
    end
    if q.clock>2 then
      local file='preview-'..case.seats..'-'..case.state..'.png'
      love.graphics.captureScreenshot(function(data) T.fs.write(q.request.output..'/'..file,data:encode('png'):getString()) end)
      if q.layout_case==#q.layout_cases then
        q.step=4;q.clock=0
      else q.layout_case=q.layout_case+1;q.clock=0 end
    end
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
