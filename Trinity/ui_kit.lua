-- The building blocks Balatro's own menus are made of. Every co-op menu uses
-- these instead of private sizes and colours, so it looks like the game.
local T=TRINITY
local K={};T.kit=K
function K.text(value,scale,colour)
  return {n=G.UIT.T,config={text=tostring(value),scale=scale or .4,colour=colour or G.C.UI.TEXT_LIGHT,shadow=true}}
end
function K.row(nodes,o)
  o=o or {};return {n=G.UIT.R,config={align=o.align or 'cm',padding=o.padding or .05,minw=o.minw,minh=o.minh,maxw=o.maxw},nodes=nodes}
end
function K.col(nodes,o)
  o=o or {};return {n=G.UIT.C,config={align=o.align or 'cm',padding=o.padding or .05,minw=o.minw,minh=o.minh,maxw=o.maxw,maxh=o.maxh},nodes=nodes}
end
-- Options-menu button. colour=false is the game's greyed-out, dead button.
function K.button(fn,label,colour,o)
  o=o or {}
  local dead=colour==false
  if T.building_menu and not dead then T.menu_buttons[#T.menu_buttons+1]=fn end
  return UIBox_button({button=dead and 'nil' or fn,id=o.id or fn,ref_table=o.ref_table,col=o.col,label={label},minw=o.minw or 5,minh=o.minh or .7,scale=o.scale or .45,
    choice=o.choice,chosen=o.chosen,colour=dead and G.C.UI.BACKGROUND_INACTIVE or colour or G.C.RED,focus_args=o.focus_args})
end
-- The one action a page is about, like PLAY.
function K.play(fn,label,colour,o)
  o=o or {};return K.button(fn,label,colour==nil and G.C.BLUE or colour,{col=o.col,minw=o.minw or 5,minh=.9,scale=.65})
end
function K.panel(nodes,o)
  o=o or {}
  return {n=o.col and G.UIT.C or G.UIT.R,config={align=o.align or 'cm',colour=o.colour or G.C.BLACK,padding=o.padding or .15,r=.1,
    emboss=o.emboss or .05,minw=o.minw,minh=o.minh},nodes=nodes}
end
-- A fixed slot owns its UIBox, including the native nodes it registers.
function K.replace_list(slot,definition)
  slot.config.object:remove()
  local object=UIBox{definition=definition,config={parent=slot,align='tli',
    xy_bond='Strong',can_collide=false}}
  slot.config.object=object
  object:set_role{role_type='Minor',major=slot,xy_bond='Strong',wh_bond='Weak',scale_bond='Weak'}
  object:move_with_major(0)
  object.UIRoot:initialize_VT()
end
function K.title(value) return K.row({K.text(value,.5)}) end
-- White description box with the game's dark text.
function K.note(lines,o)
  o=o or {}
  local rows={}
  for _,line in ipairs(type(lines)=='table' and lines or T.ui_lines(lines,o.width or 52)) do
    rows[#rows+1]={n=G.UIT.R,config={align='cm',padding=.01},nodes=type(line)=='table' and line
      or {{n=G.UIT.T,config={text=line,scale=o.scale or .32,colour=G.C.UI.TEXT_DARK}}}}
  end
  return {n=G.UIT.R,config={align='cm',colour=G.C.WHITE,r=.1,padding=.1,minw=o.minw,minh=o.minh},nodes=rows}
end
function K.warn(value,width)
  local rows={}
  for _,line in ipairs(T.ui_lines(value,width or 68)) do rows[#rows+1]=K.row({K.text(line,.3,G.C.ORANGE)},{padding=.01}) end
  return K.row(rows,{padding=.03})
end
-- Same markup and shoulder-button behaviour as create_tabs. The page is rebuilt
-- by T.menu, which also keeps its live data and its transport in step.
function K.tabs(list,current)
  local nodes={}
  for _,tab in ipairs(list) do
    nodes[#nodes+1]=K.button(tab.fn,tab.label,G.C.RED,{col=true,minw=2.5,minh=.8,scale=.5,choice=true,chosen=tab.page==current,focus_args={type='none'}})
  end
  local function shoulder(button,x)
    return {n=G.UIT.C,config={minw=.7,align='cm',colour=G.C.CLEAR,func='set_button_pip',
      focus_args={button=button,type='none',orientation='cm',scale=.7,offset={x=x,y=0}}},nodes={}}
  end
  return {n=G.UIT.R,config={align='cm',colour=G.C.CLEAR},nodes={shoulder('leftshoulder',-.1),
    {n=G.UIT.C,config={id='tab_shoulders',align='cm',padding=.15,group=1,collideable=true,focus_args={type='tab',nav='wide'}},nodes=nodes},
    shoulder('rightshoulder',.1)}}
end
local function area(w,h,config)
  return CardArea(G.ROOM.T.x+.2*G.ROOM.T.w/2,G.ROOM.T.h,w,h,config)
end
-- The deck stack of the New Run screen, with the player's own win sticker.
function K.deck(key)
  local center=G.P_CENTERS[key]
  local stack=area(G.CARD_W,G.CARD_H,{card_limit=5,type='deck',highlight_limit=0,deck_height=.75,thin_draw=1})
  for i=1,10 do
    local card=Card(stack.T.x,stack.T.y,G.CARD_W,G.CARD_H,nil,center)
    card.sprite_facing='back';card.facing='back';card.no_ui=true
    card.children.back:remove()
    card.children.back=SMODS.create_sprite(card.T.x,card.T.y,card.T.w,card.T.h,center.atlas or 'centers',center.pos,center.sprite_args)
    local back=card.children.back
    back.states.hover=card.states.hover;back.states.click=card.states.click;back.states.drag=card.states.drag
    back.states.collide.can=false;back:set_role({major=card,role_type='Glued',draw_major=card})
    card.states.drag.can=false
    if i==10 then card.sticker=get_deck_win_sticker(center) end
    stack:emplace(card)
  end
  return {n=G.UIT.O,config={object=stack}}
end
-- A hoverable row of cards, as in the collection.
function K.cards(keys,width)
  local shelf=area(width,G.CARD_H,{card_limit=#keys,type='title',highlight_limit=0})
  for _,key in ipairs(keys) do
    local card=Card(shelf.T.x,shelf.T.y,G.CARD_W,G.CARD_H,nil,G.P_CENTERS[key],{bypass_discovery_center=true,bypass_discovery_ui=true})
    card.states.drag.can=false;shelf:emplace(card)
  end
  return {n=G.UIT.O,config={object=shelf}}
end
local function box(definition) return {n=G.UIT.O,config={object=UIBox{definition=definition,config={offset={x=0,y=0}}}}} end
-- Deck name, effect and this player's wins per stake: the New Run panel.
function K.run_deck(key,stake)
  -- Flat copy: Steamodded's Plasma Deck refers to itself, which copy_table cannot end.
  local center={};for k,v in pairs(G.P_CENTERS[key]) do center[k]=v end
  setmetatable(center,getmetatable(G.P_CENTERS[key]));center.unlocked=true
  G.viewed_stake=stake
  return K.panel({
    {n=G.UIT.C,config={align='cm'},nodes={K.deck(key)}},
    {n=G.UIT.C,config={align='cm',minh=1.7,r=.1,colour=G.C.L_BLACK,padding=.1},nodes={
      {n=G.UIT.R,config={align='cm',r=.1,minw=4,maxw=4,minh=.6},nodes={K.text(localize{type='name_text',set='Back',key=key},.5)}},
      {n=G.UIT.R,config={align='cm',colour=G.C.WHITE,minh=1.7,minw=4,r=.1},nodes={box(Back(center):generate_UI(center))}}}},
    {n=G.UIT.C,config={align='cm'},nodes={box(G.UIDEF.deck_stake_column(key))}}})
end
function K.run_stake(stake)
  local chip=get_stake_sprite(stake)
  return K.panel({
    {n=G.UIT.C,config={align='cm'},nodes={{n=G.UIT.T,config={text=localize('k_stake'),scale=.4,colour=G.C.L_BLACK,vert=true}}}},
    {n=G.UIT.C,config={align='cm',padding=.1},nodes={
      {n=G.UIT.C,config={align='cm'},nodes={{n=G.UIT.O,config={object=chip,can_collide=false}}}},G.UIDEF.stake_description(stake)}}},{padding=0})
end
return K
