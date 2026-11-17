-- Small native UIBoxes/Sprites, without Card objects or gameplay inventories.
local T=TRINITY
local function passive(obj)
  for _,key in ipairs({'click','drag','hover','collide'}) do obj.states[key].can=false end
end
local function canvas(id,source,focus,others,show_mode)
  local obj=Moveable(0,0,3.15,focus and 2.45 or others==2 and 1.64 or 1.27)
  if show_mode then obj.T.h=focus and 4.2 or 2.2;obj.VT.h=obj.T.h;obj.T.w=focus and 5 or 3.15;obj.VT.w=obj.T.w end
  obj.trinity_preview_canvas=true
  obj.preview_height=obj.T.h;obj.preview_scale=1
  if show_mode and focus then obj.preview_scale=1.35;obj.preview_height=3.1 end
  obj.sprites={};passive(obj)
  function obj:draw()
    local entry=source.previews and source.previews[id]
    if show_mode and id==source.me then entry=source.visual_self and source.visual_self[id] end
    if not entry or G.TIMERS.REAL-entry.at>T.preview.stale_after or not source.members[id] or not source.members[id].connected then return end
    if show_mode and source.visual_stage and (entry.frame.round~=source.visual_stage.round or entry.frame.volley~=source.visual_stage.volley) then return end
    local f=entry.frame;local used={};self.draw_rects={}
    local play=T.preview.presentation(entry,G.TIMERS.REAL)
    if #f.play>0 and not self.actual_play then self.flip_at=G.TIMERS.REAL end
    self.actual_play=#f.play>0
    local function card(key,x,y,w,h,front,center_key,joker,native)
      local scale=self.preview_scale
      x=(self.T.w-3.15*scale)/2+x*scale
      y=math.max(.02,math.min(y,self.preview_height-h-.02))*scale
      w=w*scale;h=h*scale
      self.draw_rects[key]={x=self.VT.x+x,y=self.VT.y+y,w=w,h=h}
      local center=G.P_CENTERS[f.back or 'b_red']
      if not center or center.set~='Back' then center=G.P_CENTERS.b_red end
      local atlas,pos=G.ASSET_ATLAS.centers,center.pos
      local face_center=center_key and G.P_CENTERS[center_key]
      if face_center and face_center.set~=(joker and 'Joker' or 'Enhanced') and face_center.key~='c_base' then face_center=nil end
      if face_center then atlas,pos=G.ASSET_ATLAS[face_center.atlas or 'centers'],face_center.pos end
      local base=front and G.P_CARDS[front]
      if base then atlas,pos=get_front_spriteinfo(base) end
      if native and native.children and native.children.center then
        local function reuse(sprite)
          local oldT,oldVT=sprite.T,sprite.VT
          local v={x=self.VT.x+x,y=self.VT.y+y,w=w,h=h,r=0,scale=1}
          sprite.T=v;sprite.VT=v
          local ok,err=pcall(function()
            sprite:draw_self()
            if joker and joker.edition and G.SHADERS[joker.edition] then sprite:draw_shader(joker.edition,nil,nil,true) end
            if joker and joker.debuff and G.SHADERS.debuff then sprite:draw_shader('debuff',nil,nil,true) end
          end)
          sprite.T=oldT;sprite.VT=oldVT
          if not ok then error(err) end
        end
        reuse(native.children.center)
        if base and native.children.front then reuse(native.children.front) end
        self.pulsed=self.pulsed or {}
        if not self.pulsed[key] then if not G.SETTINGS.reduced_motion and not (joker and joker.debuff) then native:juice_up(.2,.15) end;self.pulsed[key]=true end
        return
      end
      local sprite=self.sprites[key]
      if not sprite then
        sprite=Sprite(self.VT.x+x,self.VT.y+y,w,h,atlas,pos);sprite.parent=self;passive(sprite);self.sprites[key]=sprite
        if show_mode and not G.SETTINGS.reduced_motion and not (joker and joker.debuff) then sprite:juice_up(.2,.15) end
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
      if joker and joker.edition and G.SHADERS[joker.edition] then sprite:draw_shader(joker.edition,nil,nil,true) end
      if joker and joker.debuff and G.SHADERS.debuff then sprite:draw_shader('debuff',nil,nil,true) end
    end
    local playing=#play>0
    -- Give the relevant row most of the space. Selection rises like the native hand.
    local hand_w=playing and .21 or (focus and .9 or others==2 and .82 or .67)
    local hand_h=hand_w*1.36
    local hand_y=playing and 0 or (focus and .42 or others==2 and .34 or .26)
    local lift=playing and .02 or (focus and .40 or others==2 and .33 or .25)
    if not show_mode then for layer=1,2 do for _,c in ipairs(f.hand) do
      if (c.drag or c.selected) == (layer==2) then
        card('h'..c.id,c.x*(3.15-hand_w),hand_y+c.y*.12-(c.selected and lift or 0),hand_w,hand_h)
      end
    end end end
    if show_mode then
      local width=focus and .62 or .42
      local step=math.min(width+.05,(3.15-width)/math.max(1,#f.jokers-1))
      for i,j in ipairs(f.jokers or {})do
        local native=id==source.me and G.jokers and G.jokers.cards[i]
        -- Match local objects to transmitted keys; never guess a different Joker.
        if native and (not native.config.center or native.config.center.key~=j.key) then native=nil end
        card('j'..i,(3.15-width-step*(#f.jokers-1))/2+(i-1)*step,.03,width,width*1.36,nil,j.key,j,native)
      end
    end
    local width=focus and 1.14 or others==2 and .95 or .74;local step=math.min(width+.07,(3.15-width)/math.max(1,#play-1))
    for i,c in ipairs(play) do
      local flip=math.min(1,(G.TIMERS.REAL-(self.flip_at or -10))/.28)
      local scale=(c.front or c.center) and math.max(.04,math.abs(1-2*flip)) or 1
      local front=flip>=.5 and c.front or nil;local center=flip>=.5 and c.center or nil
      local native
      if show_mode and id==source.me and (front or center) then for _,candidate in ipairs(G.play and G.play.cards or {})do if candidate.sort_id==c.id then native=candidate end end end
      card('p'..c.id,(3.15-width-step*(#play-1))/2+(i-1)*step+(width-width*scale)/2,
        (show_mode and 1.05 or focus and .65 or others==2 and .28 or .24)+(1-flip)*.16,width*scale,width*1.36,front,center,nil,native)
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
local native_area_draw=CardArea.draw
function CardArea:draw(...)
  if T.visual_stage and (self==G.play or self==G.jokers or self==G.hand) then return end
  return native_area_draw(self,...)
end
function T.visual_remove()
  if T.visual_box then T.visual_box:remove();T.visual_box=nil end
  T.visual_box_key=nil;T.visual_stage=nil
end
function T.clear_visuals()
  T.visual_remove();T.visual_clock={};T.visual_self={};T.visual_self_serial=0;T.visual_skip=nil
end
function T.visual_ui_update(source)
  source.visual_clock=source.visual_clock or {}
  if source==T and source.view and source.view.show then
    local frame=T.preview.capture(G,(T.visual_self_serial or 0)+1,source.view.volley)
    T.visual_self_serial=frame and frame.seq or T.visual_self_serial
    source.visual_self=source.visual_self or {}
    if frame then T.preview.accept(source.visual_self,source.me,frame,G.TIMERS.REAL) end
  end
  local show=source.view and T.visual.clean_show(source.view.show)
  if show and not source.visual_clock.key then
    local id=T.visual.seats(source.view.players)[show.participants[1]]
    local entry=id==source.me and source.visual_self and source.visual_self[id] or source.previews and source.previews[id]
    if not entry or entry.frame.round~=show.round or entry.frame.volley~=show.volley or #T.preview.presentation(entry,G.TIMERS.REAL)==0 then
      T.visual_remove();return
    end
  end
  local stage,display=T.visual.update(source.visual_clock,source.view,G.TIMERS.REAL,T.show_mode or 'full',T.visual_skip~=nil and T.visual_skip==source.visual_clock.key)
  T.visual_skip=nil;source.visual_stage=stage
  if not stage then T.visual_remove();return end
  T.visual_stage=stage
  if stage.all and not source.visual_clock.reconcile_logged then
    source.visual_clock.reconcile_logged=true
    T.debug('Visual score reconciliation needed=%s',tostring(stage.reconcile==true))
  end
  local ids=T.visual.seats(source.view.players)
  source.visual_player_labels=source.visual_player_labels or {}
  for _,seat in ipairs(stage.participants)do
    local r=T.visual.result(source.view.show,seat)
    local labels=source.visual_player_labels[seat] or {};source.visual_player_labels[seat]=labels
    labels.hand=r and localize(r.category,'poker_hands')..' / '..number_format(r.score) or T.loc('show_waiting')
    labels.parts=r and r.chips and r.mult and 'Chips '..number_format(r.chips)..' / Mult '..number_format(r.mult) or ''
  end
  T.visual_labels=T.visual_labels or {}
  T.visual_labels.score=T.loc('team_chips')..' '..number_format(display)..' / '..number_format(stage.final)
  local result=stage.result
  T.visual_labels.detail=result and (localize(result.category,'poker_hands')..' / '..number_format(result.score)..
    (result.chips and result.mult and ' / Chips '..number_format(result.chips)..' / Mult '..number_format(result.mult) or '')) or T.loc('show_waiting')
  if stage.all then
    local details={}
    for _,seat in ipairs(stage.participants)do
      local r=T.visual.result(source.view.show,seat)
      if r then details[#details+1]=seat..': '..localize(r.category,'poker_hands')..' '..number_format(r.score) end
    end
    T.visual_labels.detail=table.concat(details,' / ')
  end
  local utf8=require('utf8')
  if utf8.len(T.visual_labels.detail)>64 then T.visual_labels.detail=T.visual_labels.detail:sub(1,utf8.offset(T.visual_labels.detail,65)-1)..'...' end
  local key=stage.key..':'..stage.step
  if key==T.visual_box_key then return end
  T.visual_remove();T.visual_stage=stage;T.visual_box_key=key
  local nodes={row({text(T.loc(stage.all and 'show_team' or 'show_player')..(stage.seat and ' '..stage.seat or ''),.32,G.C.GREEN)})}
  if source~=T then nodes[#nodes+1]=row({text('UI fixture / no peers',.18,G.C.ORANGE)}) end
  local participants=stage.all and stage.participants or {stage.seat}
  local line={}
  for _,seat in ipairs(participants)do
    local id=ids[seat]
    if id then
      local info={}
      for _,field in ipairs({'hand','parts'})do
        local label=text(nil,.17);label.config.ref_table=source.visual_player_labels[seat];label.config.ref_value=field
        info[#info+1]=row({label})
      end
      line[#line+1]={n=G.UIT.C,config={align='cm',padding=.03},nodes={row({text(T.loc('show_player')..' '..seat,.24)}),
        row({{n=G.UIT.O,config={object=canvas(id,source,not stage.all,#participants,true)}}}),info[1],info[2]}}
      if #line==2 then nodes[#nodes+1]=row(line);line={} end
    end
  end
  if #line>0 then nodes[#nodes+1]=row(line) end
  for _,field in ipairs({'score','detail'})do
    local label=text(nil,field=='score' and .32 or .19);label.config.ref_table=T.visual_labels;label.config.ref_value=field
    nodes[#nodes+1]=row({label})
  end
  nodes[#nodes+1]=row({UIBox_button({button='trinity_show_skip',label={T.loc('show_skip')},minw=2,minh=.35,scale=.25,colour=G.C.BLUE})})
  T.visual_box=UIBox({definition={n=G.UIT.ROOT,config={align='cm',colour=G.C.BLACK,r=.1,padding=.04},nodes=nodes},
    config={align='tmi',offset={x=.35,y=2.8},major=G.ROOM_ATTACH,bond='Weak'}})
end
G.FUNCS.trinity_show_skip=function()T.visual_skip=T.visual_stage and T.visual_stage.key end
local function vote_context()
  return G.STATE==G.STATES.BLIND_SELECT and 'blind' or G.STATE==G.STATES.SHOP and 'shop'
    or (G.STATE==G.STATES.SELECTING_HAND or G.STATE==G.STATES.HAND_PLAYED or G.STATE==G.STATES.DRAW_TO_HAND) and 'hand' or 'transfer'
end
local function vote_dot(seat,filled)
  local obj=Moveable(0,0,.22,.22);passive(obj)
  function obj:draw()
    prep_draw(self,1)
    love.graphics.setColor(({G.C.RED,G.C.GREEN,G.C.BLUE,G.C.YELLOW})[seat])
    love.graphics.setLineWidth(.025)
    love.graphics.circle(filled and 'fill' or 'line',self.VT.w/2,self.VT.h/2,math.min(self.VT.w,self.VT.h)*.42)
    love.graphics.pop()
  end
  return obj
end
function T.vote_ui_nodes(source,context,key)
  local model=T.visual.indicators(source.view,source.members,context or vote_context(),key or T.flow.native_key(G.GAME))
  if not model then return {},'' end
  local nodes,signature={}, {model.kind}
  if model.required>0 then
    local dots={}
    for _,dot in ipairs(model.dots)do
      local label=tostring(dot.seat)..' '..T.loc('vote_'..(dot.action or 'pending'))
      dots[#dots+1]={n=G.UIT.C,config={align='cm',padding=.015},nodes={row({{n=G.UIT.O,config={object=vote_dot(dot.seat,dot.action~=nil)}}}),row({text(label,.16)})}}
      signature[#signature+1]=dot.seat..':'..(dot.action or '-')
    end
    nodes[#nodes+1]=row(dots)
    local summary={text(model.count..'/'..model.required..' '..T.loc(model.conflict and 'vote_disagree' or 'vote_'..(model.action or 'open')),.21)}
    if model.unanimous then
      local check=Sprite(0,0,.22,.22,G.ASSET_ATLAS.icons,{x=1,y=0});passive(check)
      table.insert(summary,1,{n=G.UIT.O,config={object=check}})
    end
    nodes[#nodes+1]=row(summary)
  end
  if model.transfer then
    local f=model.transfer
    local dots={}
    if f.state=='accepted' then local check=Sprite(0,0,.2,.2,G.ASSET_ATLAS.icons,{x=1,y=0});passive(check);dots[#dots+1]={n=G.UIT.O,config={object=check}} end
    for _,seat in ipairs({f.from,f.to})do dots[#dots+1]={n=G.UIT.O,config={object=vote_dot(seat,seat==f.from or f.state~='offered')}} end
    dots[#dots+1]=text(T.loc('vote_transfer')..' '..(f.state=='offered' and '1/2' or '2/2')..' '..T.loc('vote_'..f.state),.18)
    nodes[#nodes+1]=row(dots);signature[#signature+1]=f.from..':'..f.to..':'..f.state..':'..tostring(f.seq)
  end
  return nodes,table.concat(signature,'|')
end
G.FUNCS.trinity_show_mode=function()
  local next_mode={full='short',short='off',off='full'}
  T.show_mode=next_mode[T.show_mode or 'full']
  T.mod.config=T.mod.config or {};T.mod.config.show_mode=T.show_mode;SMODS.save_mod_config(T.mod)
  if T.in_run then T.team_menu() else T.settings_menu() end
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
function T.preview_ui_update(fixture)
  local source=fixture or T
  if not source.lobby or T.joining or T.solo_content or G.OVERLAY_MENU then T.visual_remove();T.preview_ui_remove();return end
  T.visual_ui_update(source)
  local focus=source.preview_focus
  if focus and not source.members[focus] then focus=nil;source.preview_focus=nil end
  local connected,seats=T.preview.count(source.members)
  if seats==2 and not focus then for id in pairs(source.members) do if id~=source.me then focus=id end end end
  source.preview_labels=source.preview_labels or {}
  local nodes={row({text(T.loc('lobby')..' '..connected..'/4',.28,G.C.GREEN)})}
  local vote_nodes,vote_signature=T.vote_ui_nodes(source,source.qa_context,source.qa_key)
  for _,node in ipairs(vote_nodes)do nodes[#nodes+1]=node end
  if source.view then
    source.preview_summary=source.preview_summary or {}
    source.preview_summary.chips=T.loc('team_chips')..' '..number_format(source.view.total or 0)..' / '..number_format(source.view.target or 0)
    local chips=text(nil,.23,G.C.CHIPS);chips.config.ref_table=source.preview_summary;chips.config.ref_value='chips'
    nodes[#nodes+1]=row({chips})
    local barrier=source.view.hand_barrier
    source.preview_summary.barrier=barrier and type(barrier.ready)=='number' and type(barrier.required)=='number' and source.view.phase=='BLIND_ACTIVE' and
      (barrier.active and T.loc('hand_resolving') or T.loc('hand_ready')..' '..barrier.ready..'/'..barrier.required) or ''
    local ready=text(nil,.21,G.C.GREEN);ready.config.ref_table=source.preview_summary;ready.config.ref_value='barrier'
    nodes[#nodes+1]=row({ready})
  end
  if fixture then nodes[#nodes+1]=row({text('UI fixture / no peers',.18,G.C.ORANGE)}) end
  local signature={tostring(connected),tostring(seats),focus or 'all',
    tostring(G.ROOM_ATTACH.T.w),tostring(G.ROOM_ATTACH.T.h),tostring(G.deck and G.deck.T.y),
    tostring(T.preview_hidden),tostring(source.pending_action and source.pending_action.stage),tostring(source.view~=nil),source.status or '',
    source.view and source.view.sy and source.view.sy.last_chain or '',vote_signature}
  local ids={};for id in pairs(source.members) do ids[#ids+1]=id end;table.sort(ids)
  for _,id in ipairs(ids) do
    local m=source.members[id];local e=source.previews and source.previews[id]
    local fresh=m.connected and e and G.TIMERS.REAL-e.at<=T.preview.stale_after
    local f=fresh and e.frame
    local selected=0;if f then for _,c in ipairs(f.hand) do if c.selected then selected=selected+1 end end end
    local status=T.loc(T.preview.status(source.view,id,m))
    if f and f.phase=='hand' then status=status..' / '..selected..'/'..#f.hand end
    local name=tostring(m.name or '?'):gsub('[%c]','')
    local utf8=require('utf8');if utf8.len(name)>12 then name=name:sub(1,utf8.offset(name,13)-1)..'...' end
    source.preview_labels[id]=source.preview_labels[id] or {}
    source.preview_labels[id].name=name..(id==source.me and ' ('..T.loc('preview_you')..')' or '')
    source.preview_labels[id].status=status
    local short_name=name
    if utf8.len(short_name)>8 then short_name=short_name:sub(1,utf8.offset(short_name,9)-1) end
    source.preview_labels[id].combined=short_name..(id==source.me and ' ('..T.loc('preview_you')..')' or '')..' / '..status
    if utf8.len(source.preview_labels[id].combined)>28 then source.preview_labels[id].combined=source.preview_labels[id].combined:sub(1,utf8.offset(source.preview_labels[id].combined,29)-1) end
    local name_label=text(nil,.26,G.C.UI.TEXT_LIGHT)
    name_label.config.ref_table=source.preview_labels[id];name_label.config.ref_value='name'
    local label=text(nil,.26,G.C.UI.TEXT_LIGHT)
    label.config.ref_table=source.preview_labels[id];label.config.ref_value='status'
    if seats>=3 then
      local combined=text(nil,.21,G.C.UI.TEXT_LIGHT);combined.config.ref_table=source.preview_labels[id];combined.config.ref_value='combined'
      nodes[#nodes+1]=row({combined})
    else nodes[#nodes+1]=row({name_label});nodes[#nodes+1]=row({label}) end
    local show_cards=not source.visual_stage and not T.preview_hidden and id~=source.me and (not focus or focus==id)
    local has_cards=f and (#f.hand>0 or #T.preview.presentation(e,G.TIMERS.REAL)>0)
    if show_cards then
      if has_cards then nodes[#nodes+1]=row({{n=G.UIT.O,config={preview_id=id}}})
      else nodes[#nodes+1]=row({text(T.loc(f and f.phase=='shop' and 'preview_shop' or 'preview_waiting_cards'),.22,G.C.UI.TEXT_LIGHT)}) end
    end
    signature[#signature+1]=id..name..tostring(m.connected)
    signature[#signature+1]=tostring(show_cards and has_cards or false)..(f and f.phase or '')
  end
  if seats==1 then nodes[#nodes+1]=row({text(T.loc('preview_waiting'),.22)}) end
  if source.status and source.status~='' then
    local utf8=require('utf8');local message=source.status
    if utf8.len(message)>32 then message=message:sub(1,utf8.offset(message,33)-1)..'...' end
    nodes[#nodes+1]=row({text(message,.18,G.C.ORANGE)})
  end
  if source.view and source.view.sy and source.view.sy.last_chain then
    nodes[#nodes+1]=row({text('Chain: '..source.view.sy.last_chain,.2,G.C.PURPLE)})
  end
  if source.pending_action and source.pending_action.stage=='begin' then
    nodes[#nodes+1]=row({UIBox_button({button='trinity_unready_hand',label={T.loc('hand_unready')},minw=2,minh=.35,scale=.23,colour=G.C.ORANGE})})
  end
  nodes[#nodes+1]=row({UIBox_button({button='trinity_team',label={T.loc('team_actions')},minw=2,minh=.35,scale=.23,colour=G.C.BLUE})})
  local key=table.concat(signature,'|')
  if key==T.preview_ui_signature then return end
  T.preview_ui_remove();T.preview_ui_signature=key
  local canvases={};local canvas_height=0
  for _,r in ipairs(nodes) do for _,n in ipairs(r.nodes) do
    if n.config.preview_id then
      n.config.object=canvas(n.config.preview_id,source,focus~=nil,seats-1)
      canvases[#canvases+1]=n.config.object;canvas_height=canvas_height+n.config.object.T.h
    end
  end end
  T.preview_box=UIBox({definition={n=G.UIT.ROOT,config={align='cm',colour=G.C.BLACK,r=.1,padding=.06},nodes=nodes},
    config={align='tri',offset={x=-.08,y=2.95},major=G.ROOM_ATTACH,bond='Weak'}})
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
function T.visual_qa_update(dt)
  local q=T.qa;q.clock=q.clock+dt
  if q.clock>60 and q.step<99 then error('Visual QA timeout at '..q.step) end
  local function save(name,data)T.fs.write(q.request.output..'/'..name,require('json').encode(data))end
  local function fresh()
    if not q.fixture then return end
    for _,e in pairs(q.fixture.previews)do e.at=G.TIMERS.REAL end
    for _,e in pairs(q.fixture.visual_self or {})do e.at=G.TIMERS.REAL end
    if q.fixture.qa_elapsed then q.fixture.visual_clock.at=G.TIMERS.REAL-q.fixture.qa_elapsed end
  end
  fresh()
  if q.step==0 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and G.TIMERS.REAL>3 then
    if not q.sized then q.sized=true;assert(love.window.setMode(q.request.width,q.request.height,{resizable=true}));return end
    G.SETTINGS.tutorial_complete=true;G.FUNCS.start_run(nil,{stake=1,seed='VISUALQA'});q.step=1;q.clock=0
  elseif q.step==1 and G.STATE==G.STATES.BLIND_SELECT and G.blind_select and not G.CONTROLLER.locked then
    G.FUNCS.select_blind({UIBox=G.blind_select_opts.small,config={ref_table=G.P_BLINDS.bl_small}});q.step=2;q.clock=0
  elseif q.step==2 and G.STATE==G.STATES.SELECTING_HAND and #G.hand.cards>=5 and not G.CONTROLLER.locked then
    G.GAME.blind.chips=1e100;q.before=G.GAME.chips;q.last_native_score=nil
    G.hand:add_to_highlighted(G.hand.cards[1]);G.FUNCS.play_cards_from_highlighted();q.step=3;q.clock=0
  elseif q.step==3 and q.last_native_score and G.STATE==G.STATES.SELECTING_HAND and #G.hand.cards>=5 and not G.CONTROLLER.locked then
    local score=q.last_native_score;assert(G.GAME.chips-q.before==score,'Native score observer differs from actual chip delta')
    local s=T.A.new('native-identity',{'a','b'});T.A.open(s,1,1e100);T.A.enter(s,'a',1,4,1e100);T.A.enter(s,'b',1,4,1e100)
    assert(T.A.begin(s,'a',{run=s.run,round=1,action='native'}))
    assert(T.A.score(s,'a',{run=s.run,round=1,action='native',score=score,hands=3,fingerprint=string.rep('a',64),category=G.GAME.last_hand_played,visual=q.last_native_details}))
    assert(T.A.view(s).total==score and s.receipts['a:native'].score==score,'Accepted ledger value differs from native score')
    save('native-score-identity.json',{native_score=score,native_delta=G.GAME.chips-q.before,accepted_raw=s.receipts['a:native'].score,authority_total=s.total,details=q.last_native_details,real_peers=0})
    local j=create_card('Joker',G.jokers,nil,nil,nil,nil,'j_joker','visual_fixture');j:add_to_deck();G.jokers:emplace(j);j:set_edition({foil=true},true)
    q.moved={};for i=1,5 do local c=G.hand.cards[1];G.hand:remove_card(c);G.play:emplace(c);q.moved[#q.moved+1]=c end
    q.frame=assert(T.preview.capture(G,1,1));q.raw=score;q.before_sort=G.sort_id;q.results={};q.cases={}
    for n=2,4 do for step=1,n+1 do q.cases[#q.cases+1]={kind='show',n=n,step=step}end end
    for _,kind in ipairs({'show_skip','show_off','show_short','show_end'})do q.cases[#q.cases+1]={kind=kind,n=2,step=1}end
    for _,state in ipairs({'open','one','disagree','agree','boss','shop_one','shop_all','hand_one','hand_all','scoring','offered','accepted','declined','phase_clear','reconnect'})do q.cases[#q.cases+1]={kind=state,n=4}end
    q.case=1;q.step=4;q.clock=0
  elseif q.step==4 then
    local case=q.cases[q.case];local source={me='d',lobby='UI-only',members={},previews={},visual_self={},view={run='layout-'..q.case,round=G.GAME.round,total=0,players={},phase='BLIND_ACTIVE',volley=1,hand_barrier={active=false,ready=0,required=case.n}}}
    local ids=case.n==2 and {'a','d'} or case.n==3 and {'a','b','d'} or {'a','b','c','d'}
    for seat,id in ipairs(ids)do
      source.members[id]={name='Layout '..seat,connected=true};source.view.players[id]={entered=true,hands=3}
      local frame=copy_table(q.frame);frame.jokers[1]={key='j_joker',edition='foil',debuff=seat==1};frame.jokers[2]={key='j_unknown_fixture'}
      local entry={frame=frame,at=G.TIMERS.REAL}
      if id==source.me then source.visual_self[id]=entry else source.previews[id]=entry end
    end
    local v=source.view
    if case.kind:match('^show') then
      v.hand_barrier.active=true;v.show={round=v.round,volley=1,before=0,participants={},results={}}
      for seat,id in ipairs(ids)do v.players[id].pending='fixture';v.show.participants[seat]=seat;v.show.results['s'..seat]={score=q.raw,bonus=0,category='High Card',chips=q.last_native_details.chips,mult=q.last_native_details.mult};v.total=v.total+q.raw end
      source.qa_elapsed=(case.step-1)*1.1+(case.step>case.n and 1.6 or .5);source.visual_clock={key=v.run..':'..v.round..':1',at=G.TIMERS.REAL-source.qa_elapsed}
      if q.case==1 then source.qa_elapsed=nil;source.visual_clock={} end
      if case.kind=='show_short' then source.qa_elapsed=.1 end
      if case.kind=='show_end' then v.hand_barrier.active=false end
    else
      source.qa_context='blind';source.qa_key='1:Small';v.phase='BLIND_SELECT';v.plan={key='1:Small',signature='fixture'};v.ballot_key='1:Small';v.ballot_signature='fixture';v.ballots={}
      if case.kind=='one' then v.ballots={{seat=1,action='skip'}}
      elseif case.kind=='disagree' then v.ballots={{seat=1,action='skip'},{seat=2,action='select'}}
      elseif case.kind=='agree' then for seat=1,4 do v.ballots[seat]={seat=seat,action='skip'}end
      elseif case.kind=='boss' then source.qa_key='1:Boss';v.ballot_key='1:Boss';v.plan.key='1:Boss';v.ballots={{seat=1,action='skip'}}
      elseif case.kind=='phase_clear' then source.qa_key='1:Big'
      elseif case.kind=='reconnect' then v.ballots={{seat=1,action='skip'}};source.members.a.connected=false
      elseif case.kind:match('^shop') or ({offered=true,accepted=true,declined=true})[case.kind] then
        v.phase='SHOPS';source.qa_context='shop'
        for i,id in ipairs(ids)do v.players[id].ready=case.kind=='shop_all' or i==1 end
        if ({offered=true,accepted=true,declined=true})[case.kind]then v.transfer_feedback={round=v.round,phase=v.phase,seq=1,from=1,to=4,state=case.kind}end
      elseif case.kind:match('^hand') or case.kind=='scoring' then
        v.phase='BLIND_ACTIVE';source.qa_context='hand'
        for i,id in ipairs(ids)do v.players[id].hand_ready=case.kind=='hand_all' or i==1;if case.kind=='scoring' then v.players[id].pending='fixture' end end
        v.hand_barrier.active=case.kind=='scoring'
      end
    end
    -- Real JSON round trip catches sparse-table/wire differences, without network peers.
    local json=require('json');source.view=json.decode(json.encode(v))
    q.fixture=source;T.show_mode=case.kind=='show_off' and 'off' or case.kind=='show_short' and 'short' or 'full';q.skipped=false;q.step=5;q.clock=0
  elseif q.step==5 and q.cases[q.case].kind=='show_skip' and not q.skipped and q.clock>.2 then
    G.FUNCS.trinity_show_skip();q.skipped=true
  elseif q.step==5 and q.clock>.6 then
    local case=q.cases[q.case];local record={kind=case.kind,n=case.n,step=case.step}
    for name,box in pairs({sidebar=T.preview_box,show=T.visual_box})do
      local b=box.VT
      assert(b.x>=0 and b.y>=0 and b.x+b.w<=G.ROOM_ATTACH.T.w+.03 and b.y+b.h<=G.ROOM_ATTACH.T.h+.03,'Visual UI outside viewport: '..name)
      if name=='sidebar' then assert(b.y+b.h<=G.deck.T.y-.08,'Sidebar overlaps original deck')end
      record[name]={x=b.x,y=b.y,w=b.w,h=b.h}
    end
    if case.kind=='show' or case.kind=='show_short' then
      assert(T.visual_stage and T.visual_stage.step==case.step,'Wrong show stage');assert(T.visual_stage.final==q.fixture.view.total,'Wrong authoritative endpoint')
      if case.step>case.n then assert(T.visual_stage.score==q.fixture.view.total,'Displayed final score differs from authority')end
    elseif case.kind:match('^show') then assert(not T.visual_stage and not T.visual_box,'Skip/off/barrier exit failed')
    end
    for _,obj in ipairs(G.I.MOVEABLE)do if obj.trinity_preview_canvas then
      for _,b in pairs(obj.draw_rects or {})do assert(b.x>=0 and b.y>=0 and b.x+b.w<=G.ROOM_ATTACH.T.w+.03 and b.y+b.h<=G.ROOM_ATTACH.T.h+.03,'Card sprite outside viewport')end
    end end
    assert(G.sort_id==q.before_sort,'Visuals created gameplay Card objects')
    q.results[#q.results+1]=record;save('visual-bounds.json',q.results)
    local filename='visual-'..q.case..'-'..case.kind..'.png'
    love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/'..filename,data:encode('png'):getString())end)
    q.step=6;q.clock=0
  elseif q.step==6 and q.clock>.2 then
    if q.case<#q.cases then q.case=q.case+1;q.step=4;q.clock=0
    else
      q.fixture=nil;T.visual_remove();T.preview_ui_remove();T.preview_reserve_space()
      for _,c in ipairs(q.moved)do G.play:remove_card(c);G.hand:emplace(c)end
      save('visual-suite.json',{cases=#q.results,width=love.graphics.getWidth(),height=love.graphics.getHeight(),bounds=true,score_identity=true,sort_ids_unchanged=true,session_members=0,simulated_peers=false})
      q.step=99
    end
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
    q.fixture={me='local',lobby='layout-only',members={['local']={name='Local',connected=true}},previews={},view={phase='BLIND_ACTIVE',players={['local']={entered=true,hands=4}}}}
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
      source.view.players[id]={entered=true,hands=4,hand_ready=case.state=='hand' and i<case.seats-1}
      source.previews[id]={frame=f,at=G.TIMERS.REAL}
    end
    if q.clock>2 then
      q.bounds=q.bounds or {}
      local b=assert(T.preview_box).VT
      assert(b.x>=0 and b.y>=0 and b.x+b.w<=G.ROOM_ATTACH.T.w+.02,'Preview outside horizontal viewport')
      assert(b.y+b.h<=G.deck.T.y-.1,'Preview overlaps original deck')
      local record={seats=case.seats,state=case.state,deck_top=G.deck.T.y,box={x=b.x,y=b.y,w=b.w,h=b.h},canvases={}}
      for _,obj in ipairs(G.I.MOVEABLE) do if obj.trinity_preview_canvas and not obj.REMOVED then
        local v=obj.VT;local entry={x=v.x,y=v.y,w=v.w,h=v.h,sprites={}}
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
