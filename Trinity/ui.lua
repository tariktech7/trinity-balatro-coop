local T=TRINITY
-- Native overlay_menu starts at y=10 and jiggles the room on every rebuild.
-- Keep the native entry animation once, then refresh existing Trinity overlays
-- at their final position. Other mods/native menus retain their own behaviour.
function T.menu_overlay(args)
  local updating=G.OVERLAY_MENU and G.OVERLAY_MENU==T.overlay_box
  local jiggle=G.ROOM.jiggle
  if updating then
    args.config=args.config or {};args.config.offset={x=0,y=0}
  end
  G.FUNCS.overlay_menu(args)
  if updating then G.ROOM.jiggle=jiggle end
  T.overlay_box=G.OVERLAY_MENU
end
function T.loc(key,...)
  local value=localize('trinity_'..key)
  if select('#',...)>0 then return value:format(...) end
  return value
end
local K=T.kit
local text,btn=K.text,K.button
local function row(nodes) return K.row(nodes) end
local function trace(step) if T.trace then T.trace(step) end end
local function expert()
  return T.mod and T.mod.config and T.mod.config.expert_menu==true
end
local function item_name(item) return item and localize{type='name_text',set=item.set,key=item.key} or '-' end
function T.ui_lines(s,width)
  local language=G.SETTINGS and G.SETTINGS.language
  if language=='ja' or language=='ko' or language=='zh_CN' or language=='zh_TW' then
    width=math.max(1,math.floor(width*.55))
  end
  local utf8=require('utf8');local out,current={},''
  for word in tostring(s):gmatch('%S+') do
    while utf8.len(word)>width do
      if current~='' then out[#out+1]=current;current='' end
      local offset=utf8.offset(word,width+1);out[#out+1]=word:sub(1,offset-1);word=word:sub(offset)
    end
    if utf8.len(current)+utf8.len(word)+1>width and current~='' then out[#out+1]=current;current='' end
    current=current=='' and word or current..' '..word
  end
  if current~='' then out[#out+1]=current end;return out
end
local function menu_signature()
  local parts={T.lobby or '',T.status or '',T.short_code or ''}
  for _,k in ipairs({'mode','deck','stake','seed','shop_mode','memory_rounds','memory_seconds'}) do parts[#parts+1]=tostring(T.settings and T.settings[k]) end
  for _,id in ipairs(T.ids()) do local m=T.members[id];parts[#parts+1]=id..tostring(m.ready)..tostring(m.connected) end
  for id in pairs(T.invites) do parts[#parts+1]='invite:'..id end
  for id in pairs(T.friend_requests or {}) do parts[#parts+1]='request:'..id end
  -- Live LAN list: a new lobby or a lost one rebuilds the page on its own.
  for _,entry in ipairs(T.lan_lobbies or {}) do parts[#parts+1]='lan:'..tostring(entry.code)..':'..tostring(entry.name) end
  parts[#parts+1]='lanscan:'..tostring(T.lan_scanning)..':'..tostring(T.lan_blocked)..':'..tostring(T.lan_error)..':'..tostring(T.lan_foreign)..':'..tostring(T.lan_reason)
    if T.updater then parts[#parts+1]='update:'..T.updater.signature() end
    if T.menu_page=='friends' or (T.menu_page=='invite' and (expert() or T.invite_fallback)) then
    for _,friend in ipairs(T.steam_friends or {}) do
      parts[#parts+1]='friend:'..friend.id..':'..friend.name
    end
  end
  table.sort(parts);return table.concat(parts,'|')
end
local save_row_height,save_gap=1.36,.06
local save_list_id='trinity_save_list'
local function save_capacity()
  local os=love.system.getOS and love.system.getOS()
  if os=='Android' or os=='iOS' then return 3 end
  if T.STEAMNET.kind=='lan' and love.graphics and love.graphics.getDimensions then
    local w,h=love.graphics.getDimensions()
    if w<900 or h<540 then return 3 end
  end
  return 4
end
local function short_name(name,limit)
  local utf8=require('utf8')
  name=name:gsub('%s+',' ')
  local length=utf8.len(name)
  if not length then return '?' end
  if length>limit then return name:sub(1,utf8.offset(name,limit)-1)..'…' end
  return name
end
local function save_row(entry,index)
  local info={}
  local function line(value,scale,colour)
    info[#info+1]=K.row({text(value,scale,colour)},{align='cl',padding=0,maxw=6.1})
  end
  local saved=entry.unreadable and entry.previous or entry
  if saved and saved.names then
    local names={}
    for i,name in ipairs(saved.names) do names[i]=short_name(name,math.floor(28/#saved.names)) end
    line(table.concat(names,', '),.5)
    local deck=G.P_CENTERS[saved.deck] and localize{type='name_text',set='Back',key=saved.deck} or saved.deck or '?'
    local stake=G.P_CENTER_POOLS.Stake[saved.stake]
    local label=stake and localize{type='name_text',set='Stake',key=stake.key} or localize('k_stake')..' '..saved.stake
    -- Balatro's font has no middle dot and no arrow glyphs.
    line(deck..' / '..label..' / '..localize('k_ante')..' '..(saved.ante or '?')
      ..' / '..localize('k_round')..' '..saved.round,.37)
  end
  local date=os.date('%Y-%m-%d  %H:%M',saved.time)
  if entry.unreadable then date=T.loc('save_unreadable')..'   '..date end
  line(date,.33,entry.unreadable and G.C.ORANGE or G.C.JOKER_GREY)
  local function action(fn,label,colour,width,enabled)
    if enabled then
      return btn(fn,label,colour,{id=fn..'_'..index,ref_table=entry,
        col=true,minw=width,minh=.68,scale=.35})
    end
    return K.col({},{minw=width,padding=0})
  end
  local actions={
    action('trinity_resume_previous',T.loc('resume_previous'),G.C.GREY,2.55,entry.previous),
    action('trinity_resume',localize('b_continue'),G.C.BLUE,2.2,not entry.unreadable)}
  return K.panel({K.col(info,{align='cl',minw=6.2,maxw=6.2,maxh=1.2,padding=.025}),
    K.col({K.row(actions,{padding=.04})},{padding=0})},
    {align='cl',padding=.07,minh=save_row_height,emboss=0})
end
local function save_list_definition(list)
  local rows={}
  for i=1,list.visible do rows[i]=save_row(list.saves[T.save_offset+i],i) end
  local columns={K.col(rows,{padding=save_gap})}
  if list.last>0 then
    local height=list.visible*(save_row_height+save_gap)+save_gap
    local length=math.max(.48,height*list.visible/#list.saves)
    local top=(height-length)*T.save_offset/list.last
    local function segment(h,colour,id)
      return K.row({{n=G.UIT.B,config={w=.24,h=h,r=.08,colour=colour,id=id}}},{padding=0})
    end
    columns[2]={n=G.UIT.C,config={id='trinity_save_track',align='tm',padding=0,r=.08,colour=G.C.BLACK},
      nodes={segment(top),segment(length,G.C.UI.TEXT_LIGHT,'trinity_save_thumb'),segment(height-length-top)}}
  end
  return {n=G.UIT.ROOT,config={align='cm',colour=G.C.CLEAR,padding=0},nodes={K.row(columns,{padding=.06})}}
end
local function recovery_page(nodes,saves)
  local visible=math.min(save_capacity(),#saves)
  local list={saves=saves,visible=visible,last=#saves-visible}
  T.save_list=list
  T.save_offset=math.max(0,math.min(T.save_offset or 0,list.last))
  if visible==0 then
    nodes[#nodes+1]=K.panel({text(T.loc('no_checkpoint'),.4)},{minw=8,minh=3.3})
    return
  end
  nodes[#nodes+1]=row({{n=G.UIT.O,config={id=save_list_id,can_collide=false,
    object=UIBox{definition=save_list_definition(list),config={can_collide=false}}}}})
  if list.last>0 then
    nodes[#nodes+1]=row({btn('trinity_save_up','<',G.C.GREY,{col=true,minw=1.35,minh=.55,scale=.35}),
      btn('trinity_save_down','>',G.C.GREY,{col=true,minw=1.35,minh=.55,scale=.35})})
  end
end
local function save_slot()
  if T.menu_page=='recovery' and G.OVERLAY_MENU and G.OVERLAY_MENU==T.menu_box then
    return G.OVERLAY_MENU:get_UIE_by_ID(save_list_id)
  end
end
local function scroll_saves(slot,offset)
  local list=T.save_list
  offset=math.max(0,math.min(offset,list.last))
  if offset==T.save_offset then return end
  T.save_offset=offset
  K.replace_list(slot,save_list_definition(list))
end
local function step_saves(direction)
  local slot=save_slot()
  if slot and T.save_list.last>0 then scroll_saves(slot,T.save_offset+direction);return true end
end
G.FUNCS.trinity_save_up=function()step_saves(-1)end
G.FUNCS.trinity_save_down=function()step_saves(1)end
local native_wheel=love.wheelmoved
function love.wheelmoved(x,y)
  if y~=0 and step_saves(y<0 and 1 or -1) then return end
  if native_wheel then return native_wheel(x,y) end
end
-- Capture presses inside the list. Only a tap on the original button is
-- dispatched. A drag remains a drag even if it ends where it started.
local drag
local function inside(box,x,y,margin)
  margin=margin or 0
  return box and x>=box.x-margin and x<=box.x+box.w+margin and y>=box.y and y<=box.y+box.h
end
local function save_button(object,x,y)
  for i=1,T.save_list.visible do
    for _,action in ipairs({'trinity_resume_','trinity_resume_previous_'}) do
      local button=object:get_UIE_by_ID(action..i)
      if button and inside(button.VT,x,y) then return button end
    end
  end
end
local function point(x,y)
  local scale=G.TILESIZE*G.TILESCALE
  -- The list and buttons use coordinates local to the room.
  local room=G.ROOM.T
  return x/scale-room.x,y/scale-room.y
end
local function drag_thumb(slot,y)
  local fraction=(y-drag.track-drag.grab)/drag.travel
  scroll_saves(slot,math.floor(fraction*T.save_list.last+.5))
end
local native_press,native_move,native_release=love.mousepressed,love.mousemoved,love.mousereleased
function love.mousepressed(x,y,button,touch,...)
  local slot=button==1 and save_slot()
  if slot then
    local px,py=point(x,y)
    if inside(slot.VT,px,py) then
      local controller=G.CONTROLLER
      if controller.locks.frame or controller.locked and (not G.SETTINGS.paused or G.screenwipe) then return end
      controller:set_HID_flags(touch and 'touch' or 'mouse')
      local object=slot.config.object
      local track=object:get_UIE_by_ID('trinity_save_track')
      drag={slot=slot,object=object,x=px,y=py,offset=T.save_offset,button=save_button(object,px,py)}
      if track and inside(track.VT,px,py,.18) then
        local thumb=object:get_UIE_by_ID('trinity_save_thumb').VT
        drag.track=track.VT.y
        drag.grab=inside(thumb,px,py,.18) and py-thumb.y or thumb.h/2
        drag.travel=track.VT.h-thumb.h
        drag.moved=true
        drag_thumb(slot,py)
      end
      return
    end
  end
  if native_press then return native_press(x,y,button,touch,...) end
end
local function move_saves(x,y)
  if not drag or save_slot()~=drag.slot then return end
  local px,py=point(x,y)
  local dy=drag.y-py
  if not drag.moved and math.max(math.abs(px-drag.x),math.abs(dy))<.15 then return end
  drag.moved=true
  if drag.track then
    drag_thumb(drag.slot,py)
  else
    local step=math.floor(math.abs(dy)/(save_row_height+save_gap)+.5)
    scroll_saves(drag.slot,drag.offset+(dy<0 and -step or step))
  end
end
function love.mousemoved(x,y,...)
  if native_move then native_move(x,y,...) end
  move_saves(x,y)
end
local native_touchmove=love.touchmoved
function love.touchmoved(id,x,y,...)
  if native_touchmove then native_touchmove(id,x,y,...) end
  if drag then
    drag.touch_id=drag.touch_id or id
    if drag.touch_id==id then move_saves(x,y) end
  end
end
function love.mousereleased(x,y,button,...)
  if button==1 and drag then
    move_saves(x,y)
    local gesture=drag
    drag=nil
    if not gesture.moved and save_slot()==gesture.slot and gesture.slot.config.object==gesture.object then
      local px,py=point(x,y)
      local target=save_button(gesture.object,px,py)
      if target and target==gesture.button then target:click() end
    end
    return
  end
  if native_release then return native_release(x,y,button,...) end
end
local seat_colours={'RED','GREEN','BLUE','YELLOW'}
local function seat_row(i,id)
  local m=id and T.members[id]
  local state=m and (not m.connected and 'recovering' or m.ready and 'ready' or 'not_ready')
  local name=m and tostring(m.name)..(id==T.host and ' ['..T.loc('host_tag')..']' or '')
  -- A lost connection has a long name in most languages: it gets its own line.
  local lost=state=='recovering'
  return {n=G.UIT.R,config={align='cl',colour=m and G.C.L_BLACK or G.C.UI.TRANSPARENT_DARK,r=.1,padding=.08,minw=4.9,minh=.72,emboss=m and .05 or 0},nodes={
    {n=G.UIT.C,config={align='cm',minw=.16,minh=.5,r=.08,colour=m and G.C[seat_colours[i]] or G.C.CLEAR},nodes={}},
    {n=G.UIT.C,config={align='cl',minw=lost and 4.2 or 2.7,maxw=lost and 4.2 or 2.7},nodes=lost and {
        {n=G.UIT.R,config={align='cl'},nodes={text(name,.33)}},{n=G.UIT.R,config={align='cl'},nodes={text(T.loc(state),.26,G.C.ORANGE)}}}
      or m and {text(name,.38)} or {}},
    not lost and {n=G.UIT.C,config={align='cr',minw=1.5,maxw=1.5},nodes=state and {text(T.loc(state),.33,state=='ready' and G.C.GREEN or G.C.JOKER_GREY)} or {}} or nil}}
end
local function lobby_page(nodes,mode)
  local ids,host=T.ids(),T.is_host()
  local settings=T.settings or {mode='classic',deck='b_red',stake=1}
  local editable=T.can_edit_run()
  local connected=T.preview.count(T.members)
  local seats={K.row({text(T.loc('lobby')..'  '..connected..'/'..T.lobby_capacity(),.45)})}
  for i=1,math.max(#ids,T.lobby_capacity()) do seats[#seats+1]=seat_row(i,ids[i]) end
  local left={K.panel(seats,{padding=.1,minw=5.2})}
  local code=T.loc('lobby_code')..': '..(T.short_code or '...')
  left[#left+1]=btn('trinity_copy_code',code,T.short_code and G.C.GREY or false)
  if host and not T.joining and not T.in_run then
    local pending=0;for _ in pairs(T.friend_requests or {}) do pending=pending+1 end
    left[#left+1]=btn('trinity_invite_menu',T.loc('invite_players')..(pending>0 and ' ('..pending..')' or ''),G.C.PURPLE)
    if T.elect and not T.run_id and T.elect.successor(T.members,T.me) then
      left[#left+1]=btn('trinity_handover_menu',T.loc('hand_over'),G.C.GREY)
    end
  end
  local right={}
  if mode=='memory' then
    right[1]=K.panel({K.title(T.loc('mode_memory')),
      K.note(T.loc('memory_rule_grid')..' '..T.loc('memory_rule_win'),{width=50,minw=7,minh=2}),
      K.row({text(T.loc('memory_best_of',settings.memory_rounds or 5)..'   '..T.loc('memory_timer')..(' %d s'):format(settings.memory_seconds or 25),.38)})},{minh=3.3,minw=8})
  else
    right[1]=K.run_deck(settings.deck,settings.stake)
    right[2]=K.run_stake(settings.stake)
  end
  local mode_label=T.loc('mode_'..mode)
  local controls={}
  if editable then
    controls[1]=btn('trinity_mode',mode_label,G.C.RED,{col=true,minw=3.9})
    if mode~='memory' then controls[2]=btn('trinity_settings',T.loc('deck_and_stake'),G.C.RED,{col=true,minw=3.9}) end
  else controls[1]=K.col({text(mode_label,.42)},{minh=.7}) end
  right[#right+1]=K.row(controls,{padding=.1})
  nodes[#nodes+1]=K.row({K.col(left,{padding=.08,align='tm'}),K.col(right,{padding=.08,align='tm'})},{padding=.05})
  if mode~='memory' and (settings.shop_mode=='shared' or (settings.seed and settings.seed~='')) then
    local special={}
    if settings.shop_mode=='shared' then special[#special+1]=T.loc('shop_shared') end
    if settings.seed and settings.seed~='' then special[#special+1]=T.loc('seed')..': '..settings.seed..'  ('..T.loc('seed_unranked')..')' end
    nodes[#nodes+1]=K.row({text(table.concat(special,'   '),.3,G.C.ORANGE)})
  end
  local action
  if T.joining then action=K.col({text(T.loc('joining'),.5)},{minw=5,minh=.9})
  elseif T.in_run then action=nil
  elseif host then
    -- A click could only answer that somebody is missing; the seat list says who.
    local complete=#ids>=2
    for _,id in ipairs(ids) do local m=T.members[id];complete=complete and m.ready and m.connected end
    action=K.play('trinity_start',T.loc('start'),complete and G.C.BLUE or false,{col=true,minw=6})
  else
    local ready=T.members[T.me] and T.members[T.me].ready
    action=K.play('trinity_ready',T.loc(ready and 'mark_unready' or 'mark_ready'),ready and G.C.ORANGE or G.C.GREEN,{col=true,minw=6})
  end
  nodes[#nodes+1]=K.row({btn('trinity_leave',T.loc('leave'),G.C.RED,{col=true,minw=3.3,minh=.9,scale=.4}),action,
    not T.joining and btn('trinity_rules',T.loc('game_rules'),G.C.GREY,{col=true,minw=3.3,minh=.9,scale=.4}) or nil},{padding=.15})
end
local function lan_browser(nodes)
  local lobbies=T.lan_lobbies or {}
  local list={K.row({text(T.loc('lan_lobbies'),.42)})}
  if #lobbies>0 then
    for i=1,math.min(#lobbies,3) do
      local entry=lobbies[i]
      local fn='trinity_lan_lobby_'..i
      G.FUNCS[fn]=function()
        T.lan_scan_stop()
        T.lan_join(entry)
        T.menu(T.joining and 'lobby' or 'join')
      end
      list[#list+1]=btn(fn,(entry.name or 'LAN')..' - '..entry.code,G.C.GREEN)
    end
  else
    list[#list+1]=K.row({text(T.loc(T.lan_scanning and 'lan_searching' or 'lan_none'),.35,G.C.JOKER_GREY)},{minh=.7})
    if (T.lan_foreign or 0)>0 then list[#list+1]=K.warn(T.loc('lan_incompatible',T.lan_foreign),46) end
    if T.lan_error then list[#list+1]=K.warn(T.lan_error,46) end
  end
  if T.lan_blocked then list[#list+1]=K.warn(T.loc('lan_blocked_help'),46)
  elseif T.lan_reason and #lobbies==0 then list[#list+1]=K.warn(T.loc('lan_offline'),46) end
  list[#list+1]=btn('trinity_lan_rescan',T.loc('lan_rescan'),G.C.GREY,{minw=3.5,minh=.6,scale=.38})
  nodes[#nodes+1]=K.panel(list,{col=true,minw=5.6,minh=3.8,padding=.1})
end
local function join_page(nodes)
  local sides={}
  -- Local lobbies first: on a phone this is the normal way to play. A Steam
  -- session has no LAN transport, so the browser stays hidden there.
  if T.STEAMNET.kind=='lan' then lan_browser(sides) end
  T.join_input=T.join_input or {code=''}
  -- extended_corpus must stay off: Balatro's text_input_key shifts the digits
  -- 1-9 to !@#$%^&*( when extended_corpus and all_caps are both set, so a
  -- phone keyboard could not type the digits of a lobby code. The base corpus
  -- has 1-9 and turns 0 into O, which lobby_code.normalize maps back to 0.
  sides[#sides+1]=K.panel({K.row({text(T.loc('lobby_code'),.42)}),
    K.row({create_text_input({w=3.4,text_scale=.6,max_length=6,prompt_text=T.loc('code_prompt'),ref_table=T.join_input,ref_value='code',all_caps=true}),
      btn('trinity_paste_code',T.loc('paste_short'),G.C.BLUE,{col=true,minw=1.9,minh=.6,scale=.35})},{padding=.1}),
    K.play('trinity_join_code',T.loc('join'))},{col=true,minw=6.2,minh=3.8})
  nodes[#nodes+1]=K.row(sides,{padding=.1})
  local more={}
  if T.STEAMNET.available() and T.STEAMNET.kind~='lan' then more[1]=btn('trinity_friends_menu',T.loc('steam_friends'),G.C.RED,{col=true,minw=4}) end
  if next(T.invites) then more[#more+1]=btn('trinity_invitations_menu',T.loc('invitations'),G.C.PURPLE,{col=true,minw=4}) end
  if more[1] then nodes[#nodes+1]=K.row(more,{padding=.1}) end
end
function T.menu(page,saves)
  page=page or T.menu_page or 'host'
  if page=='root' or not T.lobby and (page=='lobby' or page=='invite' or page=='code' or page=='requests' or page=='handover') then page='host' end
  T.menu_page=page
  -- The LAN browser owns a UDP socket and only exists on the LAN transport, so
  -- it runs only while its page is open and never on a Steam page.
  if T.STEAMNET.kind=='lan' then
    if page=='join' then T.lan_scan_start() else T.lan_scan_stop() end
  end
  local traced=T.trace_page~=page
  if traced then T.trace_page=page;trace('menu:'..page..':start') end
  T.menu_buttons={};T.building_menu=true
  local mode=T.settings and T.settings.mode or 'classic'
  local nodes={}
  local back=({expert='trinity_host_menu',tests='trinity_expert_menu',code='trinity_invite_menu',invite='trinity_lobby_menu',
    handover='trinity_lobby_menu',friends='trinity_join_menu',requests='trinity_invite_menu',invitations='trinity_join_menu',
    update='trinity_root_menu'})[page] or 'exit_overlay_menu'
  local steam=T.STEAMNET.available()
  local top=page=='host' or page=='join' or page=='recovery'
  if top then
    saves=saves or T.storage.list()
    local tabs={{fn='trinity_host_menu',label=T.loc('host'),page='host'},{fn='trinity_join_menu',label=T.loc('join'),page='join'}}
    if page=='recovery' or #saves>0 then
      tabs[3]={fn='trinity_recovery_menu',label=localize('b_continue'),page='recovery'}
    end
    nodes[1]=K.tabs(tabs,page)
  end
  if page=='host' then
    nodes[#nodes+1]=K.panel({K.row({K.cards({'j_trinity_coop_handshake','j_trinity_coop_trader','j_trinity_coop_mania','j_trinity_coop_all_hands'},7.4)}),
      K.note(T.loc('rules_classic'),{minw=7.4,width=60})},{minw=8,minh=3.8})
    nodes[#nodes+1]=K.play('trinity_create',T.loc('create'))
    nodes[#nodes+1]=btn('trinity_expert_menu',T.loc('more_options'),G.C.GREY,{minw=3.5,minh=.6,scale=.38})
  elseif page=='join' then join_page(nodes)
  elseif page=='recovery' then
    recovery_page(nodes,saves)
  elseif page=='update' then
    nodes[#nodes+1]=K.title(T.loc('update_menu'))
    nodes[#nodes+1]=K.note(T.updater.status_text(),{minw=7,minh=1.2,scale=.36})
    local state=T.updater.state
    if state~='checking' and state~='installing' then
      nodes[#nodes+1]=btn('trinity_update_check',T.loc('update_check'))
    end
    if state=='available' then nodes[#nodes+1]=K.play('trinity_update_install',T.loc('update_install'),G.C.GREEN) end
  elseif page=='expert' then
    nodes[#nodes+1]=K.title(T.loc('more_options'))
    nodes[#nodes+1]=btn('trinity_expert_toggle',T.loc(expert() and 'expert_on' or 'expert_off'),expert() and G.C.GREEN or G.C.RED)
    if expert() then
      nodes[#nodes+1]=btn('trinity_content_menu',T.loc('content_menu'))
    end
  elseif page=='tests' then
    nodes[#nodes+1]=btn('trinity_test_joker',T.loc('test_joker')..': '..localize{type='name_text',set='Joker',key='j_trinity_'..T.catalog[T.test_joker or 1][1]},nil,{minw=7})
    nodes[#nodes+1]=btn('trinity_test_blind',T.loc('test_blind')..': '..(T.test_blind and localize{type='name_text',set='Blind',key='bl_trinity_'..T.blind_catalog[T.test_blind].key} or '-'),nil,{minw=7})
    nodes[#nodes+1]=btn('trinity_joker_help',T.loc('joker_help'),nil,{minw=7})
    nodes[#nodes+1]=K.play('trinity_solo_content',T.loc('solo_content'),nil,{minw=7})
  elseif page=='invitations' then
    nodes[#nodes+1]=K.title(T.loc('invitations'))
    local invite_ids={};for id in pairs(T.invites) do invite_ids[#invite_ids+1]=id end;table.sort(invite_ids)
    local pages=math.max(1,math.ceil(#invite_ids/4))
    T.invite_page=math.min(T.invite_page or 1,pages)
    for i=(T.invite_page-1)*4+1,math.min(T.invite_page*4,#invite_ids) do
      local id=invite_ids[i]
      local invitation=T.invites[id];local fn='trinity_accept_'..id
      G.FUNCS[fn]=function() T.join(id,invitation.token);T.menu('lobby') end
      nodes[#nodes+1]=btn(fn,T.loc('accept')..' '..invitation.name,G.C.GREEN,{minw=7})
    end
    if pages>1 then nodes[#nodes+1]=btn('trinity_next_invitation',T.invite_page..' / '..pages..' >',G.C.GREY) end
  elseif page=='code' and T.lobby then
    nodes[#nodes+1]=K.title(T.loc('share_code'))
    local code=T.short_code
    nodes[#nodes+1]=K.panel({code and text(code,.9,G.C.GREEN) or text(T.loc(T.code_creating and 'code_creating' or 'code_unavailable'),.38)},{minw=6,minh=1.4})
    if code then nodes[#nodes+1]=btn('trinity_copy_code',T.loc('copy_code'),G.C.BLUE)
    elseif T.is_host() and not T.code_creating then nodes[#nodes+1]=btn('trinity_retry_code',T.loc('code_retry')) end
  elseif page=='friends' then
    nodes[#nodes+1]=K.title(T.loc('steam_friends'))
    local friends=T.steam_friends or {}
    local last=math.max(1,math.ceil(#friends/4))
    T.friend_page=math.min(T.friend_page or 1,last)
    local list={}
    if #friends==0 then list[1]=K.row({text(T.loc('no_steam_friends'),.36)}) end
    for i=(T.friend_page-1)*4+1,math.min(T.friend_page*4,#friends) do
      local friend=friends[i]
      local fn='trinity_request_friend_'..i
      G.FUNCS[fn]=function() T.request_friend_join(friend.id);T.menu('friends') end
      list[#list+1]=K.row({K.col({text(friend.name,.4)},{align='cl',minw=4,maxw=4}),btn(fn,T.loc('send_friend_request'),G.C.GREEN,{col=true,minw=3.6,scale=.38})})
    end
    nodes[#nodes+1]=K.panel(list,{minw=8,minh=2.5})
    if last>1 then nodes[#nodes+1]=btn('trinity_next_friends',T.friend_page..' / '..last..' >',G.C.GREY) end
  elseif page=='requests' and T.lobby then
    nodes[#nodes+1]=K.title(T.loc('friend_requests'))
    local ids={}
    for id in pairs(T.friend_requests or {}) do ids[#ids+1]=id end
    table.sort(ids)
    local list={}
    if #ids==0 then list[1]=K.row({text(T.loc('no_friend_requests'),.36)}) end
    -- Limit each view to a few requests so the overlay fits smaller windows.
    for i=1,math.min(#ids,3) do
      local id=ids[i]
      local approve,decline='trinity_approve_friend_'..i,'trinity_decline_friend_'..i
      G.FUNCS[approve]=function() T.answer_friend_join(id,true);T.menu('requests') end
      G.FUNCS[decline]=function() T.answer_friend_join(id,false);T.menu('requests') end
      list[#list+1]=K.row({K.col({text(T.friend_requests[id].name,.4)},{align='cl',minw=3.6,maxw=3.6}),
        btn(approve,T.loc('approve_friend_request'),G.C.GREEN,{col=true,minw=2.3,scale=.38}),btn(decline,T.loc('decline_friend_request'),G.C.RED,{col=true,minw=2.3,scale=.38})},{padding=.08})
    end
    nodes[#nodes+1]=K.panel(list,{minw=8.8,minh=2.5})
  elseif page=='invite' and T.lobby then
    nodes[#nodes+1]=K.title(T.loc('invite_players'))
    if T.short_code then
      nodes[#nodes+1]=K.panel({text(T.short_code,.9,G.C.GREEN)},{minw=6,minh=1.4})
      nodes[#nodes+1]=btn('trinity_copy_code',T.loc('copy_code'),G.C.BLUE)
    else nodes[#nodes+1]=btn('trinity_code_menu',T.loc('share_code')) end
    if T.is_host() and (not T.run_id or T.resuming) then
      nodes[#nodes+1]=btn('trinity_invite',T.loc('invite'),G.C.PURPLE)
      if next(T.friend_requests or {}) then
        nodes[#nodes+1]=btn('trinity_requests_menu',T.loc('friend_requests'),G.C.GREEN)
      end
      if expert() or T.invite_fallback then
        for _,friend in ipairs(T.steam_friends or {}) do
          if not T.members[friend.id] then
            local fn='trinity_invite_'..friend.id
            G.FUNCS[fn]=function()
              T.send(friend.id,'invite',{token=T.lobby})
              T.status=T.loc('invite_sent')
              T.menu('invite')
            end
            nodes[#nodes+1]=btn(fn,friend.name)
            if #nodes>=7 then break end
          end
        end
      end
    end
  elseif page=='handover' and T.lobby then
    nodes[#nodes+1]=K.title(T.loc('hand_over'))
    local elect=T.elect
    for _,id in ipairs(elect and elect.members(T.members) or {}) do
      if id~=T.me then
        local fn='trinity_hand_over_'..id
        G.FUNCS[fn]=function() T.hand_over(id);G.FUNCS.exit_overlay_menu() end
        nodes[#nodes+1]=btn(fn,T.members[id].name)
      end
    end
  elseif page=='lobby' and T.lobby then lobby_page(nodes,mode) end
  if not steam and (page=='host' or T.status=='') then
    local diagnostic=T.STEAMNET.failure_code and T.STEAMNET.failure_code()
    local missing=T.loc('steam_required')..(diagnostic and ' ['..diagnostic..']' or '')
    if missing~=T.status then nodes[#nodes+1]=K.warn(missing) end
  end
  if T.status~='' then nodes[#nodes+1]=K.warn(T.status) end
  -- The version is visible on purpose: a device report can be matched to a build
  -- without guessing which mods folder is actually loaded.
  if top then
    nodes[#nodes+1]=btn('trinity_update_menu','TRINITY '..(T.version or '')..'  -  '..T.loc('update_menu'),G.C.GREY,{minw=5.5,minh=.5,scale=.3})
  end
  T.building_menu=false
  T.menu_overlay({definition=create_UIBox_generic_options({back_func=back,contents=nodes,padding=page=='lobby' and .1 or .15})})
  T.menu_open=true;T.menu_refresh=G.TIMERS.REAL
  T.menu_box=G.OVERLAY_MENU;T.menu_signature=menu_signature()
  if traced then trace('menu:'..page..':done') end
end
G.FUNCS.trinity_menu=function() T.menu() end
-- Like the Play menu: a saved run opens on Continue, otherwise on Host.
G.FUNCS.trinity_open_coop=function()
  if T.lobby then return T.menu('lobby') end
  local saves=T.storage.list()
  T.menu(#saves>0 and 'recovery' or 'host',saves)
end
G.FUNCS.trinity_root_menu=function() T.cancel_code_search();G.FUNCS.trinity_open_coop() end
G.FUNCS.trinity_host_menu=function() T.menu(T.lobby and 'lobby' or 'host') end
G.FUNCS.trinity_expert_menu=function() T.menu('expert') end
G.FUNCS.trinity_expert_toggle=function()
  local enabled=not expert()
  T.mod.config=T.mod.config or {}
  T.mod.config.expert_menu=enabled
  if not T.qa and not SMODS.save_mod_config(T.mod) then T.status=T.loc('expert_save_failed') end
  T.menu('expert')
end
G.FUNCS.trinity_join_menu=function() if T.lobby then T.menu('lobby') else T.menu('join') end end
G.FUNCS.trinity_lan_rescan=function()
  T.lan_lobbies={};T.lan_error=nil;T.lan_blocked=nil
  T.lan_scan_stop()
  T.lan_scan_start()
  T.menu('join')
end
G.FUNCS.trinity_invitations_menu=function() T.invite_page=1;T.menu('invitations') end
G.FUNCS.trinity_next_invitation=function()
  local count=0
  for _ in pairs(T.invites) do count=count+1 end
  T.invite_page=(T.invite_page or 1)%math.max(1,math.ceil(count/4))+1
  T.menu('invitations')
end
G.FUNCS.trinity_friends_menu=function()
  T.steam_friends=T.STEAMNET.friends_in_game()
  T.friend_page=1
  T.menu('friends')
end
G.FUNCS.trinity_next_friends=function()
  T.friend_page=T.friend_page%math.max(1,math.ceil(#T.steam_friends/4))+1
  T.menu('friends')
end
G.FUNCS.trinity_requests_menu=function() T.menu('requests') end
G.FUNCS.trinity_lobby_menu=function() T.menu('lobby') end
G.FUNCS.trinity_handover_menu=function() T.menu('handover') end
G.FUNCS.trinity_content_menu=function() T.menu('tests') end
G.FUNCS.trinity_recovery_menu=function() T.menu('recovery') end
G.FUNCS.trinity_invite_menu=function() T.menu('invite') end
G.FUNCS.trinity_code_menu=function() T.menu('code') end
G.FUNCS.trinity_retry_code=function() T.ensure_short_code();T.menu('code') end
G.FUNCS.trinity_copy_code=function()
  local code=T.lobby and T.short_code
  if code then love.system.setClipboardText(code);T.status=T.loc('code_copied');T.menu() end
end
G.FUNCS.trinity_paste_code=function()
  local code,err=T.lobby_code.normalize(love.system.getClipboardText())
  local hook=G.CONTROLLER and G.CONTROLLER.text_input_hook
  local input=hook and hook.config.ref_table.text
  if input and input.ref_table==T.join_input then
    G.FUNCS.text_input_key({key='return'})
  end
  if code then T.join_input.code=code else T.error(err) end
  T.menu('join')
end
local native_keypressed=love.keypressed
function love.keypressed(key,...)
  if key=='v' and T.menu_page=='join' and T.menu_box and G.OVERLAY_MENU==T.menu_box
    and love.keyboard.isDown('lctrl','rctrl') then
    G.FUNCS.trinity_paste_code()
    return
  end
  return native_keypressed(key,...)
end
G.FUNCS.trinity_join_code=function()
  local input=T.join_input or {code=''}
  local code=input.code
  local normalized=T.lobby_code.normalize(code)
  -- Balatro's text corpus has no zero, so a typed 0 arrives as O. Show the code
  -- the search actually uses instead of a character the host never generated.
  if normalized then input.code=normalized end
  local ok,err=pcall(function() T.join_code(normalized or code);T.menu(T.joining and 'lobby' or 'join') end)
  if not ok then
    T.error('Join failed: '..tostring(err))
    pcall(function() T.menu('join') end)
  end
end
G.FUNCS.trinity_create=function()
  trace('click:create')
  local ok,err=xpcall(function()
    T.create();T.menu(T.lobby and 'lobby' or 'host')
  end,debug.traceback)
  if not ok then
    T.lobby=nil;T.host=nil;T.members={};T.authority=nil;T.view=nil;T.run_id=nil
    T.code_creating=false;T.short_code=nil
    if T.STEAMNET and T.STEAMNET.directory_close then pcall(T.STEAMNET.directory_close) end
    T.error('Lobby menu failed: '..tostring(err))
    pcall(function() T.menu('host') end)
  end
end
local function resume_row(e,previous)
  T.status=''
  T.restore_checkpoint(e and e.config.ref_table,previous)
  T.menu(T.lobby and 'lobby' or 'recovery')
end
G.FUNCS.trinity_resume=function(e) resume_row(e,false) end
G.FUNCS.trinity_resume_previous=function(e) resume_row(e,true) end
G.FUNCS.trinity_test_joker=function() T.test_joker=(T.test_joker or 1)%#T.catalog+1;T.menu() end
G.FUNCS.trinity_test_blind=function() T.test_blind=(T.test_blind or 0)+1;if T.test_blind>#T.blind_catalog then T.test_blind=nil end;T.menu() end
G.FUNCS.trinity_solo_content=function()
  T.profile_before=copy_table(G.PROFILES);T.discovery_before={}
  for key,c in pairs(G.P_CENTERS) do T.discovery_before[key]={discovered=c.discovered,unlocked=c.unlocked,alerted=c.alerted} end
  G.FUNCS.exit_overlay_menu();T.solo_start=true
  G.GAME.viewed_back=Back(G.P_CENTERS.b_red)
  G.FUNCS.start_run(nil,{stake=1,seed='TRINITYT'})
end
G.FUNCS.trinity_joker_help=function()
  local key='j_trinity_'..T.catalog[T.test_joker or 1][1]
  local center,shelf=G.P_CENTERS[key],K.cards({key},G.CARD_W)
  local info=center.loc_vars and center:loc_vars({},shelf.config.object.cards[1]) or {}
  local lines={};localize{type='descriptions',key=info.key or key,set='Joker',nodes=lines,vars=info.vars or {}}
  T.menu_overlay({definition=create_UIBox_generic_options({back_func='trinity_content_menu',contents={
    K.panel({K.col({shelf}),K.col({K.title(localize{type='name_text',set='Joker',key=key}),K.note(lines,{minw=4,minh=1.5})})})}})})
end
function T.can_edit_run()
  return T.is_host() and T.lobby and not T.in_run and not T.run_id and not T.resuming
end
local function advanced_settings_available(s)
  return expert() or s.shop_mode=='shared' or (s.seed and s.seed~='')
end
G.FUNCS.trinity_advanced_settings=function()
  if not T.can_edit_run() or not advanced_settings_available(T.settings) then return end
  local s=T.settings
  local shared=s.shop_mode=='shared'
  T.menu_overlay({definition=create_UIBox_generic_options({back_func='trinity_rules',contents={
    K.title(T.loc('advanced_settings')),
    btn('trinity_shop_mode',T.loc(shared and 'shop_shared' or 'shop_individual'),G.C.RED,{minw=6}),
    shared and K.note(T.loc('shop_shared_help'),{minw=6}) or nil}})})
end
G.FUNCS.trinity_shop_mode=function()
  if not T.can_edit_run() or not advanced_settings_available(T.settings) then return end
  T.settings.shop_mode=T.settings.shop_mode=='shared' and 'individual' or 'shared'
  T.publish()
  if advanced_settings_available(T.settings) then G.FUNCS.trinity_advanced_settings() else T.mode_rules() end
end
local modes={'classic','trinity','hardcore','endless','quick','memory'}
G.FUNCS.trinity_mode=function()
  if not T.can_edit_run() then return end
  local list={}
  for _,mode in ipairs(modes) do
    local callback='trinity_mode_select_'..mode
    G.FUNCS[callback]=function()
      if not T.can_edit_run() then return end
      if mode=='memory' and #T.ids()>2 then
        T.status=T.loc('memory_two')
        return T.menu('lobby')
      end
      T.settings.mode=mode
      T.publish()
      G.FUNCS.trinity_mode()
    end
    list[#list+1]=btn(callback,T.loc('mode_'..mode),T.settings.mode==mode and G.C.BLUE or G.C.RED)
  end
  local mode=T.settings.mode
  local body=mode=='memory' and T.loc('memory_rule_grid')..' '..T.loc('memory_rule_win') or T.loc('rules_'..mode)
  T.menu_overlay({definition=create_UIBox_generic_options({back_func='trinity_lobby_menu',contents={
    K.row({K.col(list,{padding=.1}),
      K.panel({K.row({text(T.loc('mode_'..mode),.5)}),K.note(body,{width=32,minw=5.2,minh=3})},{col=true,minw=5.8,minh=4.9})},{padding=.1})}})})
end
G.FUNCS.trinity_memory_rounds=function(event)
  if not T.can_edit_run() or T.settings.mode~='memory' then return end
  T.settings.memory_rounds=2*event.to_key-1
  T.publish()
  T.mode_rules_signature=menu_signature()
end
G.FUNCS.trinity_memory_seconds=function(event)
  if not T.can_edit_run() or T.settings.mode~='memory' then return end
  T.settings.memory_seconds=5*event.to_key
  T.publish()
  T.mode_rules_signature=menu_signature()
end
-- What the New Run screen cannot say: how a team changes targets and unlocks.
G.FUNCS.trinity_run_details=function()
  local s=T.settings
  T.menu_overlay({definition=create_UIBox_generic_options({back_func='trinity_rules',contents={
    K.panel({K.title(T.loc('progress_title')),K.note(T.loc('progress_help'),{width=58,minw=8.4}),K.row({text(T.loc('seed_unranked'),.33,G.C.ORANGE)}),
      K.row({text(T.loc('balance_help'),.33)}),
      K.row({text('2: x2.1     3: x3.3     4: x4.6'..(s.mode=='hardcore' and '     Hardcore x1.25' or ''),.45,G.C.GOLD)})})}})})
end
-- Everything the player owns can be sent. The host knows the same wallet and
-- refuses more; the smaller number wins while a purchase is still on its way.
function T.gift_limit()
  local p=T.view and T.view.players and T.view.players[T.me]
  return math.max(0,math.floor(math.min(G.GAME.dollars or 0,p and p.money or 0)))
end
function T.offer(kind)
  if not T.active() or not T.connected() or G.CONTROLLER.locked or T.pending_action or T.resource_pending() or not T.recipient then return end
  T.offer_serial=math.max(T.offer_serial or 0,G.GAME.trinity_offer_serial or 0)+1;T.waiting_offer=true
  G.GAME.trinity_offer_serial=T.offer_serial
  local data={run=T.run_id,id=tostring(G.GAME.round)..'-'..T.offer_serial,to=T.recipient,kind=kind,amount=T.gift_amount or 1,metadata=T.metadata()}
  local items=data.metadata.items
  if kind=='consumable' then local i=T.gift_item or 1;data.uid=items[i] and items[i].uid end
  T.request('offer',data)
end
function T.team_menu(new_transfer)
  local view_settings=new_transfer=='view'
  local transfer=new_transfer==true
  local ids=T.ids();local others={};for _,id in ipairs(ids) do if id~=T.me then others[#others+1]=id end end
  if not T.recipient or not T.members[T.recipient] or T.recipient==T.me then T.recipient=others[1] end
  local nodes={K.title(T.loc(transfer and 'new_transfer' or view_settings and 'team_view' or 'team_actions'))}
  if not new_transfer and T.vote_ui_nodes then
    for _,node in ipairs(T.vote_ui_nodes(T)) do nodes[#nodes+1]=node end
  end
  if view_settings then
    nodes[#nodes+1]=btn('trinity_preview_toggle',T.loc(T.preview_hidden and 'preview_show' or 'preview_hide'))
    if not T.preview_hidden then
      nodes[#nodes+1]=btn('trinity_preview_focus',T.loc('preview_focus')..': '..(T.preview_focus and T.members[T.preview_focus] and T.members[T.preview_focus].name or T.loc('preview_all')))
    end
  end
  for _,id in ipairs(view_settings and expert() and ids or {}) do
    local m=T.members[id];local p=T.view and T.view.players[id]
    if p then
      local status=(p.hands or 0)..' '..T.loc('hands')..' / '..(p.discards or 0)..' '..T.loc('short_discard')..' / '..number_format(p.total or 0)..' + '..number_format(p.bonus or 0)
      if p.category then status=status..' / '..localize(p.category,'poker_hands') end
      if m.ping then status=status..' / '..m.ping..'ms' end
      nodes[#nodes+1]=row({text(m.name..': '..status,.25)})
    end
  end
  if T.status and T.status~='' then for _,line in ipairs(T.ui_lines(T.status,60))do nodes[#nodes+1]=row({text(line,.24,G.C.ORANGE)})end end
  if not new_transfer and T.can_withdraw() then nodes[#nodes+1]=btn('trinity_unready_hand',T.loc('hand_unready'),G.C.ORANGE) end
  if transfer then
  if #others>1 then
    nodes[#nodes+1]=btn('trinity_target',T.loc('recipient')..': '..tostring(T.recipient and T.members[T.recipient].name or '-'))
  elseif T.recipient then
    nodes[#nodes+1]=row({text(T.loc('recipient')..': '..T.members[T.recipient].name,.34)})
  end
  local limit=T.gift_limit()
  if limit>0 then
    T.gift_amount=math.max(1,math.min(limit,T.gift_amount or 1))
    if limit>1 then
      -- The slider covers any wallet, the buttons hit an exact dollar.
      local step={col=true,minw=.8,minh=.6}
      nodes[#nodes+1]=row({btn('trinity_amount_less','-',nil,step),
        create_slider{id='trinity_amount',w=4,h=.4,text_scale=.4,colour=G.C.MONEY,ref_table=T,ref_value='gift_amount',min=1,max=limit},
        btn('trinity_amount_more','+',nil,step)})
    else nodes[#nodes+1]=row({text(localize('$')..'1',.4,G.C.MONEY)}) end
    nodes[#nodes+1]=btn('trinity_gift_money',T.loc('gift_money'))
  end
  local own=T.view and T.view.players[T.me]
  if own and own.hands and own.hands>0 and T.view.phase=='BLIND_ACTIVE'
    and (not T.options or T.options.mode~='hardcore') then
    nodes[#nodes+1]=btn('trinity_gift_hand',T.loc('give_hand'))
  end
  local metadata=T.metadata()
  local items=metadata.items
  if (T.gift_item or 1)>#items then T.gift_item=1 end
  if #items>0 then
    if #items>1 then nodes[#nodes+1]=btn('trinity_item',T.loc('consumable')..': '..item_name(items[T.gift_item or 1]))
    else nodes[#nodes+1]=row({text(item_name(items[1]),.30)}) end
    nodes[#nodes+1]=btn('trinity_gift_card',T.loc('send_card'))
  end
  elseif not view_settings then
  if #others>0 then nodes[#nodes+1]=btn('trinity_new_transfer',T.loc('new_transfer')) end
  nodes[#nodes+1]=btn('trinity_team_view',T.loc('team_view'),G.C.GREY)
  if T.options and T.options.mode=='trinity' then nodes[#nodes+1]=btn('trinity_rules',T.loc('rules_title'),G.C.GREY) end
  local offers={};for id in pairs(T.view and T.view.offers or {}) do offers[#offers+1]=id end;table.sort(offers)
  local relevant={};for _,id in ipairs(offers) do local o=T.view.offers[id];if o.to==T.me or o.from==T.me then relevant[#relevant+1]=id end end
  if #relevant>1 then nodes[#nodes+1]=btn('trinity_next_offer',T.loc('next_offer')..' ('..#relevant..')') end
  local selected=relevant[(T.offer_page or 0)%math.max(1,#relevant)+1]
  for _,id in ipairs(offers) do local o=T.view.offers[id]
    if id==selected then
      nodes[#nodes+1]=row({text(T.loc('transfer_'..o.kind)..' '..(o.amount or item_name(o.item))..' / '..T.members[o.from].name,0.3)})
      local cancel='trinity_cancel_'..#nodes;G.FUNCS[cancel]=function() T.waiting_transfer=id;T.request('resolve_offer',{run=T.run_id,id=id,accept=false});G.FUNCS.exit_overlay_menu() end
      nodes[#nodes+1]=btn(cancel,T.loc('cancel'),G.C.RED)
      if o.to==T.me then
        local accept='trinity_accept_trade_'..#nodes;G.FUNCS[accept]=function()
          if o.item and #G.consumeables.cards>=G.consumeables.config.card_limit and not (o.item.edition and o.item.edition.negative) then T.error('No free consumable slot');return end
          T.waiting_transfer=id;T.request('resolve_offer',{run=T.run_id,id=id,accept=true});G.FUNCS.exit_overlay_menu()
        end
        nodes[#nodes+1]=btn(accept,T.loc('accept_trade'),G.C.GREEN)
      end
    end
  end
  end
  T.menu_overlay({definition=create_UIBox_generic_options({back_func=new_transfer and 'trinity_team' or 'exit_overlay_menu',contents=nodes})})
end
local function offer_order_key(id)
  local round,serial=tostring(id):match(':(%d+)-(%d+)$')
  if round and serial then return tonumber(round),tonumber(serial),tostring(id) end
  return 0,0,tostring(id)
end
function T.offer_popup_pick(view,me)
  local best,best_r,best_s,best_id
  for id,o in pairs(view and view.offers or {}) do
    if type(o)=='table' and o.to==me and (o.state==nil or o.state=='offered') and o.round==view.round then
      local r,s,k=offer_order_key(id)
      if not best or r<best_r or r==best_r and (s<best_s or s==best_s and k<best_id) then
        best=o;best_r=r;best_s=s;best_id=k
      end
    end
  end
  return best
end
function T.offer_popup_can(o,view,me,local_scoring,locked,free_slots)
  if not o or not view or not view.players then return false,false end
  local p,q=view.players[o.from],view.players[o.to]
  if not p or not q or o.to~=me then return false,false end
  if p.pending or q.pending or p.hand_ready or q.hand_ready or local_scoring then return false,false end
  if locked then return false,true end
  if o.round~=view.round then return false,true end
  if o.kind=='hand' then
    return view.phase=='BLIND_ACTIVE' and (p.hands or 0)>=1,true
  elseif o.kind=='money' then
    return (p.money or 0)>=(o.amount or 0),true
  elseif o.kind=='consumable' then
    local neg=o.item and o.item.edition and o.item.edition.negative
    local slots=free_slots
    if slots==nil then slots=G and G.consumeables and G.consumeables.config and G.consumeables.cards and (G.consumeables.config.card_limit-#G.consumeables.cards) or 0 end
    return o.item~=nil and (slots>=1 or neg==true),true
  end
  return false,true
end
function T.offer_popup_text(o)
  local m=T.members and T.members[o.from]
  local name=tostring(m and m.name or '?'):gsub('[%c]','')
  local utf8=require('utf8')
  if utf8.len(name) and utf8.len(name)>12 then name=name:sub(1,utf8.offset(name,13)-1)..'...' end
  if o.kind=='money' then return T.loc('offer_money',name,tostring(o.amount or 0))
  elseif o.kind=='hand' then return T.loc('offer_hand',name)
  else return T.loc('offer_card',name,item_name(o.item)) end
end
function T.offer_popup_remove()
  if T.offer_popup_box then
    if not T.offer_popup_box.REMOVED then T.offer_popup_box:remove() end
    T.offer_popup_box=nil
  end
  T.offer_popup_sig=nil;T.offer_popup_offer=nil
end
local function offer_popup_respond(accept)
  local o=T.offer_popup_offer
  if not o or T.offer_sent==o.id or T.waiting_transfer==o.id then return end
  local can_accept,can_decline=T.offer_popup_can(o,T.view,T.me,T.local_scoring,G and G.CONTROLLER and G.CONTROLLER.locked)
  if accept and not can_accept or not accept and not can_decline then return end
  T.offer_sent=o.id;T.waiting_transfer=o.id
  T.request('resolve_offer',{run=T.run_id,id=o.id,accept=accept})
  T.offer_popup_remove()
end
G.FUNCS.trinity_offer_popup_accept=function() offer_popup_respond(true) end
G.FUNCS.trinity_offer_popup_decline=function() offer_popup_respond(false) end
function T.offer_popup_update()
  if not T.active() or not T.connected() or not T.view or G.OVERLAY_MENU or G.STAGE~=G.STAGES.RUN then
    T.offer_popup_remove();T.offer_popup_last_id=nil;return
  end
  if T.offer_sent and not (T.view.offers and T.view.offers[T.offer_sent]) then T.offer_sent=nil end
  if T.offer_sent and T.waiting_transfer==nil then T.offer_sent=nil end
  local o=T.offer_popup_pick(T.view,T.me)
  if not o or o.id==T.offer_sent or o.id==T.waiting_transfer or not (T.members and T.members[o.from]) then
    T.offer_popup_remove();if not o then T.offer_popup_last_id=nil end;return
  end
  local can_accept,can_decline=T.offer_popup_can(o,T.view,T.me,T.local_scoring,G.CONTROLLER and G.CONTROLLER.locked)
  local text_str=T.offer_popup_text(o)
  local anchor_x=T.preview_box and not T.preview_box.REMOVED and -(T.preview_box.T.w+.18) or -.08
  local anchor_y=2.95
  local sig=table.concat({tostring(o.id),tostring(can_accept),tostring(can_decline),string.format('%.2f',anchor_x),text_str},'|')
  if sig==T.offer_popup_sig and T.offer_popup_box and not T.offer_popup_box.REMOVED then return end
  local is_new=T.offer_popup_last_id~=o.id
  T.offer_popup_remove()
  T.offer_popup_offer=o;T.offer_popup_sig=sig;T.offer_popup_last_id=o.id
  local lines={}
  for _,line in ipairs(T.ui_lines(text_str,24)) do lines[#lines+1]=K.row({text(line,.3,G.C.WHITE)},{padding=.02}) end
  lines[#lines+1]=K.row({
    K.button('trinity_offer_popup_accept',T.loc('offer_accept'),can_accept and G.C.GREEN or false,{col=true,minw=1.45,minh=.5,scale=.32}),
    K.button('trinity_offer_popup_decline',T.loc('offer_decline'),can_decline and G.C.RED or false,{col=true,minw=1.45,minh=.5,scale=.32}),
  },{padding=.06})
  local box=UIBox{definition={n=G.UIT.ROOT,config={align='cm',colour=G.C.BLACK,r=.1,padding=.1,emboss=.05},nodes=lines},
    config={align='tri',offset={x=is_new and anchor_x+2.0 or anchor_x,y=anchor_y},major=G.ROOM_ATTACH,bond='Weak'}}
  if is_new then
    box.alignment.offset.x=anchor_x
    if play_sound then play_sound('generic1',1.15,.65) end
  end
  T.offer_popup_box=box
end
G.FUNCS.trinity_team=function() T.team_menu() end
G.FUNCS.trinity_team_view=function() T.team_menu('view') end
G.FUNCS.trinity_preview_toggle=function() T.preview_hidden=not T.preview_hidden;T.team_menu('view') end
G.FUNCS.trinity_preview_focus=function()
  local ids={false};for _,id in ipairs(T.ids()) do if id~=T.me then ids[#ids+1]=id end end
  local next_index=1;for i,id in ipairs(ids) do if id==(T.preview_focus or false) then next_index=i%#ids+1;break end end
  T.preview_focus=ids[next_index] or nil;T.team_menu('view')
end
G.FUNCS.trinity_new_transfer=function() T.team_menu(true) end
G.FUNCS.trinity_next_offer=function() T.offer_page=(T.offer_page or 0)+1;T.team_menu() end
G.FUNCS.trinity_target=function()
  local ids={};for _,id in ipairs(T.ids()) do if id~=T.me then ids[#ids+1]=id end end
  local i=1;for k,id in ipairs(ids) do if id==T.recipient then i=k%#ids+1 end end;T.recipient=ids[i];T.team_menu(true)
end
for fn,change in pairs({trinity_amount_less=-1,trinity_amount_more=1}) do
  G.FUNCS[fn]=function() T.gift_amount=math.max(1,math.min(T.gift_limit(),(T.gift_amount or 1)+change));T.team_menu(true) end
end
G.FUNCS.trinity_item=function() local n=#T.metadata().items;if n>0 then T.gift_item=(T.gift_item or 1)%n+1 end;T.team_menu(true) end
function T.rules_menu()
  local index=(T.rule_page or 0)%#T.sy.chains+1;local ch=T.sy.chains[index]
  local category=ch.a and (localize(ch.a,'poker_hands')..' + '..localize(ch.b,'poker_hands')) or T.loc('trinity_combo')
  local reward=ch.money and T.loc('chain_money') or ch.discard and T.loc('chain_discard') or ch.reroll and T.loc('chain_reroll') or (ch.mult and '+'..ch.mult or 'X'..ch.xmult)..' '..T.loc('chain_mult')
  local lines=T.ui_lines(category,50)
  for _,line in ipairs(T.ui_lines(reward,50)) do lines[#lines+1]={{n=G.UIT.T,config={text=line,scale=.36,colour=G.C.ORANGE}}} end
  T.menu_overlay({definition=create_UIBox_generic_options({back_func=T.active() and 'trinity_team' or 'trinity_rules',contents={
    K.title(T.loc('rules_title')),K.note(T.loc('chain_rules'),{width=62,minw=8.6}),
    K.panel({K.row({text(index..'/'..#T.sy.chains..'  '..T.loc('chain_'..ch.key),.5)}),K.note(lines,{minw=7.6,minh=1.3,scale=.36})},{minw=8.6}),
    btn('trinity_rule_next',T.loc('next_chain'),G.C.BLUE)}})})
end
function T.mode_rules(show_guide)
  if T.active() then return T.rules_menu() end
  local settings=T.settings or {mode='classic'}
  local mode=T.lobby and settings.mode or 'classic'
  local nodes={K.title(T.loc('mode_'..mode))}
  local function section(title,body)
    nodes[#nodes+1]=K.panel({K.row({text(T.loc(title),.42)}),K.note(T.loc(body),{width=58,minw=8.2})},{minw=8.6,padding=.1})
  end
  if mode=='memory' and show_guide then
    section('memory_memorize_short','memory_rule_grid')
    section('memory_choose','memory_rule_choose')
    section('memory_score','memory_rule_win')
  elseif mode=='memory' then
    local rounds,seconds=settings.memory_rounds or 5,settings.memory_seconds or 25
    if T.can_edit_run() then
      local lengths,times={},{}
      for i=1,15,2 do lengths[#lengths+1]=T.loc('memory_best_of',i) end
      for i=5,90,5 do times[#times+1]=('%d s'):format(i) end
      local function arrows(id,options,current,callback)
        return row({create_option_cycle{id=id,options=options,current_option=current,
          opt_callback=callback,w=4.5,scale=.8,colour=G.C.RED,no_pips=true}})
      end
      nodes[#nodes+1]=arrows('memory_rounds_cycle',lengths,(rounds+1)/2,'trinity_memory_rounds')
      nodes[#nodes+1]=row({text(T.loc('memory_timer'),.4)})
      nodes[#nodes+1]=arrows('memory_timer_cycle',times,seconds/5,'trinity_memory_seconds')
    else
      nodes[#nodes+1]=K.panel({text(T.loc('memory_best_of',rounds)..'   '..T.loc('memory_timer')..('  %d s'):format(seconds),.42)},{minw=7,minh=1})
    end
    nodes[#nodes+1]=btn('trinity_mode_guide',T.loc('mode_guide'),G.C.BLUE)
  else
    section('rules_objective','rules_'..mode)
    section('rules_turns','rules_native_turns')
    if mode=='trinity' then nodes[#nodes+1]=btn('trinity_chain_rules_open',T.loc('rules_title')) end
    nodes[#nodes+1]=btn('trinity_run_details',T.loc('progress_title'),nil,{minw=7})
    if T.can_edit_run() and advanced_settings_available(settings) then
      nodes[#nodes+1]=btn('trinity_advanced_settings',T.loc('advanced_settings'),G.C.GREY)
    end
  end
  local back=show_guide and mode=='memory' and 'trinity_rules' or 'trinity_menu'
  T.menu_overlay({definition=create_UIBox_generic_options({back_func=back,contents=nodes})})
  T.mode_rules_box=G.OVERLAY_MENU
  T.mode_rules_show_guide=show_guide
  T.mode_rules_signature=menu_signature()
end
G.FUNCS.trinity_rules=function() T.mode_rules() end
G.FUNCS.trinity_mode_guide=function() T.mode_rules(true) end
G.FUNCS.trinity_chain_rules_open=function() T.rules_menu() end
G.FUNCS.trinity_rule_next=function() T.rule_page=(T.rule_page or 0)+1;T.rules_menu() end
for _,name in ipairs({'create_UIBox_win','create_UIBox_game_over'}) do
  local original=_G[name]
  _G[name]=function(...)
    local box=original(...)
    if T.active() and T.view then
      local s=T.view
      local column=box.nodes and box.nodes[1] and box.nodes[1].nodes and box.nodes[1].nodes[2]
      if column and column.nodes then column.nodes[#column.nodes+1]=row({text('TRINITY: '..tostring(s.clears or 0)..' '..T.loc('clears')..' / '..T.loc('best_team')..' '..number_format(s.best_team_total or s.total),.25,G.C.CHIPS)}) end
    end
    return box
  end
end
for fn,kind in pairs({trinity_gift_money='money',trinity_gift_hand='hand',trinity_gift_card='consumable'}) do
  G.FUNCS[fn]=function() T.offer(kind);G.FUNCS.exit_overlay_menu() end
end
G.FUNCS.trinity_ready=function()
  local m=T.members[T.me];T.request('ready',{value=not (m and m.ready)});T.menu()
end
G.FUNCS.trinity_start=function() T.start();if not T.pending_run and not T.memory_match then T.menu() end end
G.FUNCS.trinity_invite=function()
  if not T.STEAMNET.invite_dialog('+trinity_join '..T.me..' '..T.lobby) then
    T.invite_fallback=true
    T.error(T.loc('overlay_error'))
    T.menu('invite')
  end
end
G.FUNCS.trinity_update_menu=function() T.menu('update') end
G.FUNCS.trinity_update_check=function() T.updater.check();T.menu('update') end
G.FUNCS.trinity_update_install=function() T.updater.install() end
G.FUNCS.trinity_leave=function()
  if T.active() then save_run();G.FUNCS.go_to_menu();return end
  T.leave();T.menu()
end
local main_menu=create_UIBox_main_menu_buttons
function create_UIBox_main_menu_buttons(...)
  local box=main_menu(...)
  table.insert(box.nodes[1].nodes,{n=G.UIT.R,config={align='cm',padding=0.12},nodes={
    UIBox_button({button='trinity_open_coop',label={T.loc('coop_entry')},minw=3.6,minh=0.9,scale=0.55,colour=G.C.GREEN})}})
  return box
end
local function hud_remove()
  if T.hud then T.hud:remove();T.hud=nil end
end
function T.ui_update()
  -- A closed or replaced overlay must stop the browser, not leave its socket on.
  if T.STEAMNET.kind=='lan' and T.lan_scanning
    and not (T.menu_open and G.OVERLAY_MENU==T.menu_box and T.menu_page=='join') then
    T.lan_scan_stop()
  end
  if G.OVERLAY_MENU and G.OVERLAY_MENU==T.mode_rules_box and T.mode_rules_signature~=menu_signature() then
    T.mode_rules(T.mode_rules_show_guide)
  end
  if T.menu_open and G.OVERLAY_MENU==T.menu_box and G.TIMERS.REAL-(T.menu_refresh or 0)>0.25
    and not (G.CONTROLLER and G.CONTROLLER.text_input_hook)
    and T.menu_signature~=menu_signature() then T.menu() end
  if T.new_run_update then T.new_run_update() end
  if T.run_setup_update then T.run_setup_update() end
  if not T.active() then hud_remove();T.offer_popup_remove();return end
  if T.offer_popup_update then T.offer_popup_update() end
  if G.STATE==G.STATES.SHOP and G.shop then
    local b=G.shop:get_UIE_by_ID('next_round_button')
    if b then b.config.one_press=false;b.config.button='toggle_shop' end
    if G.GAME.trinity_shop_tax then
      for _,area in ipairs({G.shop_jokers,G.shop_booster,G.shop_vouchers}) do for _,c in ipairs(area and area.cards or {}) do if not c.trinity_tax then c:set_cost() end end end
    end
  end
  if G.TIMERS.REAL-(T.hud_at or -10)<0.5 then return end
  T.hud_at=G.TIMERS.REAL;hud_remove()
  -- The bounded preview sidebar contains team chips, readiness and team actions.
  -- A second top-exterior box was offscreen and overlapped native slots if moved in.
end
-- Teammates are told whether an open menu is the settings or another one.
for _,name in ipairs({'options','settings'})do
  local open=G.FUNCS[name]
  G.FUNCS[name]=function(...)open(...);T.settings_box=G.OVERLAY_MENU end
end
local update=Game.update
function Game:update(dt)
  -- Old Trinity builds could leave GAMESPEED fractional (or nil after the
  -- settings cycle read that value); the native update multiplies with it.
  if T.repair_gamespeed then T.repair_gamespeed() end
  update(self,dt)
  T.session_update();T.gameplay_update();T.ui_update();T.updater.update(dt)
  T.preview_ui_update(T.qa and T.qa.fixture);T.preview_reserve_space()
  if T.memory_update then T.memory_update() end
  T.qa_update(dt)
end

-- Clear transient feedback before navigation/new attempts, never during a passive
-- redraw. In particular, a failed recovery stays visible on its own page until
-- the player leaves or retries; it cannot follow them into another submenu.
for _,name in ipairs({
  'trinity_menu','trinity_open_coop','trinity_root_menu','trinity_host_menu',
  'trinity_join_menu','trinity_lobby_menu','trinity_content_menu',
  'trinity_expert_menu','trinity_invitations_menu',
  'trinity_friends_menu','trinity_requests_menu',
  'trinity_recovery_menu','trinity_invite_menu','trinity_code_menu',
  'trinity_run_details','trinity_joker_help','trinity_rules'
})do
  local original=G.FUNCS[name]
  G.FUNCS[name]=function(...)
    T.status='';T.cancel_code_search()
    return original(...)
  end
end
for _,name in ipairs({
  'trinity_paste_code','trinity_join_code','trinity_create',
  'trinity_retry_code','trinity_ready','trinity_start',
  'trinity_invite'
})do
  local original=G.FUNCS[name]
  G.FUNCS[name]=function(...) T.status='';return original(...) end
end
