-- Small native UIBoxes/Sprites, without Card objects or gameplay inventories.
local T=TRINITY
local function passive(obj)
  for _,key in ipairs({'click','drag','hover','collide'}) do obj.states[key].can=false end
end
local function canvas(id,source)
  local obj=Moveable(0,0,2.45,.95)
  obj.sprites={};passive(obj)
  function obj:draw()
    local entry=source.previews and source.previews[id]
    if not entry or G.TIMERS.REAL-entry.at>T.preview.stale_after or not source.members[id] or not source.members[id].connected then return end
    local f=entry.frame;local used={}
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
    -- Draw dragged/selected backs last, so they stay visible over the fan.
    for layer=1,2 do for _,c in ipairs(f.hand) do
      if (c.drag or c.selected) == (layer==2) then
        card('h'..c.id,c.x*2.08,.1+c.y*.24-(c.selected and .07 or 0),.29,.39)
      end
    end end
    local width=.30;local step=math.min(.38,2.05/math.max(1,#f.play-1))
    for i,c in ipairs(f.play) do card('p'..c.id,(2.45-width-step*(#f.play-1))/2+(i-1)*step,.51,width,.41,c.front,c.center) end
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
end
function T.preview_ui_update(fixture)
  local source=fixture or T
  if not source.lobby or T.joining or T.solo_content or G.OVERLAY_MENU or T.preview_hidden then T.preview_ui_remove();return end
  local connected,seats=T.preview.count(source.members)
  source.preview_labels=source.preview_labels or {}
  local nodes={row({text(T.loc('lobby')..' '..connected..'/4',.28,G.C.GREEN)})}
  if fixture then nodes[#nodes+1]=row({text('UI fixture / no peers',.18,G.C.ORANGE)}) end
  local signature={tostring(connected),tostring(seats)}
  local ids={};for id in pairs(source.members) do ids[#ids+1]=id end;table.sort(ids)
  for _,id in ipairs(ids) do if id~=source.me then
    local m=source.members[id];local e=source.previews and source.previews[id]
    local fresh=m.connected and e and G.TIMERS.REAL-e.at<=T.preview.stale_after
    local f=fresh and e.frame
    local selected=0;if f then for _,c in ipairs(f.hand) do if c.selected then selected=selected+1 end end end
    local status=not m.connected and T.loc('recovering') or not f and T.loc('preview_waiting')
      or T.loc('preview_'..f.phase)..' / '..#f.hand..' '..T.loc('preview_cards')..' / '..selected..' '..T.loc('preview_selected')
    local name=tostring(m.name or '?'):gsub('[%c]','')
    local utf8=require('utf8');if utf8.len(name)>20 then name=name:sub(1,utf8.offset(name,21)-1)..'...' end
    nodes[#nodes+1]=row({text(name,.25)})
    source.preview_labels[id]=source.preview_labels[id] or {}
    source.preview_labels[id].status=status
    local label=text(nil,.18,G.C.UI.TEXT_LIGHT)
    label.config.ref_table=source.preview_labels[id];label.config.ref_value='status'
    nodes[#nodes+1]=row({label})
    nodes[#nodes+1]=row({{n=G.UIT.O,config={preview_id=id}}})
    signature[#signature+1]=id..name..tostring(m.connected)
  end end
  if seats==1 then nodes[#nodes+1]=row({text(T.loc('preview_waiting'),.22)}) end
  local key=table.concat(signature,'|')
  if key==T.preview_ui_signature then return end
  T.preview_ui_remove();T.preview_ui_signature=key
  for _,r in ipairs(nodes) do for _,n in ipairs(r.nodes) do
    if n.config.preview_id then n.config.object=canvas(n.config.preview_id,source) end
  end end
  T.preview_box=UIBox({definition={n=G.UIT.ROOT,config={align='cm',colour=G.C.BLACK,r=.1,padding=.06},nodes=nodes},
    config={align='tri',offset={x=-.08,y=2.95},major=G.ROOM_ATTACH,bond='Weak'}})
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
    q.fixture={me='local',lobby='layout-only',members={['local']={name='Local',connected=true}},previews={}}
    q.fixture_seats=2;q.before_sort_id=G.sort_id;q.clock=0;q.step=3
  elseif q.step==3 then
    local source=q.fixture
    for i=1,q.fixture_seats-1 do
      local id='fixture'..i
      source.members[id]={name='Layout '..i,connected=true}
      local f=assert(T.preview.capture(G,1))
      f.hand[1].selected=true;f.hand[2].x=(math.sin(G.TIMERS.REAL*1.5+i)+1)/2;f.hand[2].drag=true
      f.play={{id=100001,front='H_K'},{id=100002,front='S_A'},{id=100003}}
      source.previews[id]={frame=f,at=G.TIMERS.REAL}
    end
    if q.clock>2 then
      local seats=q.fixture_seats
      love.graphics.captureScreenshot(function(data) T.fs.write(q.request.output..'/preview-'..seats..'-seats.png',data:encode('png'):getString()) end)
      if seats==4 then
        assert(G.sort_id==q.before_sort_id,'Preview must not create gameplay Card objects')
        write('preview-layout.json',{seats={2,3,4},native_sprites=true,session_members=0,simulated_peers=false,
          hand_cards=#G.hand.cards,sort_id=G.sort_id,playing_cards=#G.playing_cards,
          width=love.graphics.getWidth(),height=love.graphics.getHeight()})
        q.step=99;q.clock=0
      else q.fixture_seats=seats+1;q.clock=0 end
    end
  elseif q.step==99 then
    for id,e in pairs(q.fixture.previews) do
      e.at=G.TIMERS.REAL;e.frame.hand[2].x=(math.sin(G.TIMERS.REAL*1.5+tonumber(id:match('%d+')))+1)/2
    end
    q.clock=0
  end
end
