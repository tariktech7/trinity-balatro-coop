local T=TRINITY
local clock=love.timer.getTime
local red,blue,gold=HEX('FF655A'),HEX('61BAFF'),HEX('FFD675')
local colors={red,blue}
local ui

local function text(value,size,colour)
  return {n=G.UIT.T,config={text=value,scale=size,colour=colour or G.C.WHITE,shadow=true}}
end
local function live(key,size)
  local node=text(ui[key],size)
  node.config.ref_table,node.config.ref_value=ui,key
  return node
end
local function row(nodes,padding)
  return {n=G.UIT.R,config={align='cm',padding=padding or .035},nodes=nodes}
end
local function column(nodes,width)
  return {n=G.UIT.C,config={align='cm',minw=width or 0,padding=.04},nodes=nodes}
end
local function gap(w,h)
  return {n=G.UIT.B,config={w=w,h=h or .01}}
end
local function button(id,action,key,width,colour)
  return {n=G.UIT.C,config={id=id,button=action,align='cm',minw=width,minh=.52,r=.12,
    padding=.08,colour=colour,hover=true},nodes={live(key,.30)}}
end
local function back_button()
  return UIBox_button{button='trinity_memory_exit',label={T.loc('memory_leave')},
    minw=2.3,minh=.43,scale=.29,colour=G.C.GREY}
end
local function contains(picks,index)
  return picks and (picks[1]==index or picks[2]==index)
end
local function name(v,seat)
  if seat==v.seat then return T.loc('memory_you') end
  local member=T.members[v.ids[seat]]
  local value=member and member.name or T.loc('memory_opponent')
  local utf8=require('utf8')
  local length=utf8.len(value)
  if not length then return T.loc('memory_opponent') end
  if length>16 then return value:sub(1,utf8.offset(value,16)-1)..'…' end
  return value
end
local function tile(key,height,hidden,index)
  local card=Card(0,0,height*G.CARD_W/G.CARD_H,height,G.P_CARDS[key or 'S_A'],G.P_CENTERS.c_base,
    {bypass_discovery_center=true,bypass_discovery_ui=true})
  card.no_ui=true
  card.ambient_tilt=G.SETTINGS.reduced_motion and 0 or .2
  card.zoom=not G.SETTINGS.reduced_motion
  card.states.drag.can=false
  card.states.hover.can=true
  card.states.click.can=index~=nil
  if hidden then card.facing,card.sprite_facing='back','back' end
  card.hover=function(self)
    if not G.SETTINGS.reduced_motion then self:juice_up(.05,.03) end
    play_sound('paper1',.96,.28)
  end
  local update=card.update
  card.update=function(self,dt)
    self.T.r=G.SETTINGS.reduced_motion and 0 or math.sin(G.TIMERS.REAL*1.65+self.ID*1.31)*.012
    update(self,dt)
  end
  if index then
    card.click=function() G.FUNCS.trinity_memory_pick(index) end
    local draw=card.draw
    card.draw=function(self,layer)
      draw(self,layer)
      if not ui or layer=='shadow' or not self.states.visible then return end
      local v=T.memory_view
      local own=contains(ui.pick,index)
      local other=v.picks and contains(v.picks[3-v.seat],index)
      if not own and not other then return end
      prep_draw(self,1)
      local function dot(x,colour)
        love.graphics.setColor(.10,.13,.14,1)
        love.graphics.circle('fill',x,.19,.155)
        love.graphics.setColor(colour)
        love.graphics.circle('fill',x,.19,.112)
      end
      if own then dot(self.VT.w-.18,colors[v.seat]) end
      if other then dot(self.VT.w-(own and .52 or .18),colors[3-v.seat]) end
      love.graphics.pop()
    end
  end
  return {n=G.UIT.O,config={object=card}},card
end
local function crown()
  local obj=Moveable(0,0,.38,.32)
  obj.states.collide.can=false
  function obj:draw()
    prep_draw(self,1)
    love.graphics.setColor(gold)
    love.graphics.polygon('fill',.02,.07,.11,.16,.19,.02,.27,.16,.36,.07,.31,.26,.07,.26)
    love.graphics.rectangle('fill',.07,.28,.24,.035)
    love.graphics.pop()
  end
  return {n=G.UIT.O,config={object=obj}}
end
local function viewport()
  local scale=G.TILESIZE*G.TILESCALE
  return love.graphics.getWidth()/scale,love.graphics.getHeight()/scale
end
local function open(rows,screen)
  T.menu_overlay{definition={n=G.UIT.ROOT,config={align='cm',colour=G.C.CLEAR},nodes=rows},
    config={offset={x=0,y=0},no_esc=true}}
  ui.box,ui.screen=G.OVERLAY_MENU,screen
end
local function balance_line(v)
  local balance=v.head_to_head
  if balance then return row({text(T.loc('memory_all_time',balance.wins,balance.losses),.23,G.C.UI.TEXT_INACTIVE)}) end
end
local function table_screen(v)
  local width,height=viewport()
  local aspect=G.CARD_W/G.CARD_H
  local side_width,column_gap=4.4,.44
  local size=.96*math.min(3.35,(height-2.25)/4,(width-2*side_width-3*column_gap-1.05)/(4*aspect))
  local side_gap=math.max(.08,(width-(4*size*aspect+3*column_gap+.14)-2*side_width-.92)/2)
  local rows={row({text(T.loc('mode_memory'),.40)},.01)}
  local board={}
  ui.board,ui.cards={},{}
  for i=1,3 do
    if i>1 then board[#board+1]=gap(.18) end
    local node,card=tile(nil,1.26,true)
    board[#board+1],ui.board[i]=node,card
  end
  rows[#rows+1]=row(board,.025)
  rows[#rows+1]=row({gap(.01,.22)},0)
  for y=0,3 do
    local cells={}
    for x=1,4 do
      local i=y*4+x
      if x>1 then cells[#cells+1]=gap(column_gap) end
      local node,card=tile(v.grid and v.grid[i],size,v.phase~='memory',i)
      cells[#cells+1],ui.cards[i]=node,card
    end
    rows[#rows+1]=row(cells,.015)
  end
  local left=column({
    row({text(T.loc('memory_best_of',v.rounds),.30,gold)}),
    row({text(T.loc('memory_round'):format(v.round),.30)}),
    row({live('status',.29)},.19),
    row({back_button()},.10)
  },side_width)
  local side={
    row({text(T.loc('memory_score'),.30,gold)}),
    row({text(name(v,1),.27,red),gap(.22),text(tostring(v.wins[1]),.32)}),
    row({text(name(v,2),.27,blue),gap(.22),text(tostring(v.wins[2]),.32)}),
  }
  side[#side+1]=balance_line(v)
  side[#side+1]=row({button('memory_play','trinity_memory_play','action',3.55,G.C.GREY)},.19)
  local right=column(side,side_width)
  open({row({left,gap(side_gap),column(rows),gap(side_gap),right},.01)},'table')
end
local function result_screen(v)
  local width,height=viewport()
  local size=math.min(3.8,(width-10)/(5*G.CARD_W/G.CARD_H),(height-3.7)/2)
  local function hand_row(i)
    local hand=v.result[i]
    local cards={}
    for j,key in ipairs(hand.cards) do
      if j>1 then cards[#cards+1]=gap(j==4 and .46 or .14) end
      cards[#cards+1]=(tile(key,size,false))
    end
    local title={text(hand.category=='Royal Flush' and T.loc('royal_flush') or localize(hand.category,'poker_hands'),.39)}
    if i==v.winner then title[#title+1]=crown() end
    return row({column({row({text(name(v,i),.32,colors[i])})},3.55),
      column({row(cards,.025)}),column({row(title,.10)},4.65)},.13)
  end
  local headline=v.champion and T.loc('memory_match_won'):format(name(v,v.champion))
    or v.winner==0 and T.loc('memory_tie') or T.loc('memory_round_won'):format(name(v,v.winner))
  local rows={
    row({text(T.loc('mode_memory'),.53)},.07),
    row({text(T.loc('memory_round'):format(v.round)..'  /  '..headline,.32,gold)},.07),
    row({text(name(v,1),.29,red),gap(.18),text(v.wins[1]..' : '..v.wins[2],.40),
      gap(.18),text(name(v,2),.29,blue)},.06),
  }
  if v.champion then rows[#rows+1]=balance_line(v) end
  rows[#rows+1]=hand_row(1)
  rows[#rows+1]=hand_row(2)
  rows[#rows+1]=row({button('memory_continue','trinity_memory_continue','action',5.7,G.C.BLUE),
    gap(.35),back_button()},.16)
  open(rows,'result')
end
local function reveal(card,key)
  card:set_base(G.P_CARDS[key],true)
  if card.facing=='back' then card:flip() end
end
local function send(v,action,a,b)
  T.request('memory_action',{run=v.run,deal=v.deal,action=action,a=a,b=b})
end
function T.memory_ui_update(v)
  local now=clock()
  if not ui or ui.deal~=v.deal or ui.run~=v.run then
    local felt=ui and ui.felt
    ui={deal=v.deal,run=v.run,pick={},felt=felt,action='',status=''}
  end
  if v.mine then ui.pick=v.mine end
  if v.phase=='prepare' then
    if ui.screen~='prepare' then
      open({row({text(T.loc('mode_memory'),.53)}),row({text(T.loc('memory_waiting'),.34)}),
        row({back_button()})},'prepare')
      ui.ack_at=now+.15
    elseif now>=ui.ack_at then
      ui.ack_at=now+1
      send(v,'loaded')
    end
    return
  end
  if v.phase=='result' or v.phase=='advance' then
    local title=v.champion and T.loc('memory_lobby') or v.winner==0 and T.loc('memory_repeat'):format(v.round)
      or T.loc('memory_next'):format(v.round+1)
    local count=(v.ready[1] and 1 or 0)+(v.ready[2] and 1 or 0)
    ui.action=title..'  '..count..'/2'
    if ui.screen~='result' then result_screen(v) end
    ui.box:get_UIE_by_ID('memory_continue').config.colour=(ui.ready_pending or v.ready[v.seat]) and G.C.GREY or G.C.BLUE
    if ui.ready_pending and not v.ready[v.seat] and now>=ui.retry_at then
      ui.retry_at=now+1
      send(v,'ready')
    end
    return
  end
  if v.phase=='memory' and not ui.ends then ui.ends=now+v.remaining end
  local memory=v.phase=='memory' and now<ui.ends
  ui.status=memory and T.loc('memory_memorize'):format(math.ceil(ui.ends-now)) or T.loc('memory_choose')
  ui.action=memory and T.loc('memory_memorize_short') or T.loc('memory_play'):format(#ui.pick)
  if ui.screen~='table' then table_screen(v) end
  if not memory and not ui.hidden then
    ui.hidden=true
    for _,card in ipairs(ui.cards) do if card.facing=='front' then card:flip() end end
  end
  if v.board and not ui.bank_shown then
    ui.bank_shown=true
    for i,key in ipairs(v.board) do reveal(ui.board[i],key) end
  elseif v.phase=='memory' and not memory then ui.status=T.loc('memory_waiting') end
  if v.phase=='markers' or v.phase=='reveal' then
    ui.status=T.loc(v.phase=='markers' and 'memory_both' or 'memory_reveal')
    ui.action=T.loc('memory_locked')
    if v.revealed and not ui.revealed then
      ui.revealed=true
      for _,entry in ipairs(v.revealed) do reveal(ui.cards[entry.index],entry.key) end
    end
  elseif v.phase=='pick' and (ui.pick_pending or v.locked[v.seat]) then
    ui.status=T.loc('memory_wait_opponent')
    ui.action=T.loc('memory_locked')
    if ui.pick_pending and not v.locked[v.seat] and now>=ui.retry_at then
      ui.retry_at=now+1
      send(v,'pick',ui.pick[1],ui.pick[2])
    end
  end
  local play=ui.box:get_UIE_by_ID('memory_play').config
  play.colour=v.phase=='pick' and #ui.pick==2 and not ui.pick_pending and not v.locked[v.seat] and G.C.RED or G.C.GREY
end
G.FUNCS.trinity_memory_pick=function(index)
  local v=T.memory_view
  if not v or v.phase~='pick' or ui.pick_pending or v.locked[v.seat] then return end
  for i,value in ipairs(ui.pick) do
    if value==index then table.remove(ui.pick,i);return end
  end
  if #ui.pick<2 then ui.pick[#ui.pick+1]=index end
end
G.FUNCS.trinity_memory_play=function()
  local v=T.memory_view
  if not v or v.phase~='pick' or ui.pick_pending or v.locked[v.seat] or #ui.pick~=2 then return end
  ui.pick_pending,ui.retry_at=true,clock()+1
  send(v,'pick',ui.pick[1],ui.pick[2])
end
G.FUNCS.trinity_memory_continue=function()
  local v=T.memory_view
  if not v or v.phase~='result' or ui.ready_pending or v.ready[v.seat] then return end
  ui.ready_pending,ui.retry_at=true,clock()+1
  send(v,'ready')
end
G.FUNCS.trinity_memory_exit=function()
  if not T.memory_view then return end
  T.leave()
  T.menu('root')
end
function T.memory_ui_close()
  if not ui then return end
  if G.OVERLAY_MENU==ui.box then G.FUNCS.exit_overlay_menu() end
  if ui.felt then ui.felt:remove() end
  ui=nil
end
local native_draw=Game.draw
function Game:draw(...)
  if not ui or G.OVERLAY_MENU~=ui.box then return native_draw(self,...) end
  if not ui.felt then
    local felt=Sprite(-30,-6,G.ROOM.T.w+60,G.ROOM.T.h+12,G.ASSET_ATLAS.ui_1,{x=2,y=0})
    felt.parent=G.ROOM_ATTACH
    felt.states.collide.can=false
    felt:set_alignment{major=G.ROOM_ATTACH,type='cm',bond='Strong',offset={x=0,y=0}}
    felt:define_draw_steps({{shader='background',send={
      {name='time',ref_table=G.TIMERS,ref_value='REAL_SHADER'},{name='spin_time',val=0},
      {name='colour_1',val=HEX('31734F')},{name='colour_2',val=HEX('508D64')},
      {name='colour_3',val=HEX('244F3F')},{name='contrast',val=1.15},{name='spin_amount',val=0}
    }}})
    ui.felt=felt
  end
  local back,logo,hide=self.SPLASH_BACK,self.SPLASH_LOGO,self.F_HIDE_BG
  self.SPLASH_BACK,self.SPLASH_LOGO,self.F_HIDE_BG=ui.felt,nil,true
  local ok,err=pcall(native_draw,self,...)
  self.SPLASH_BACK,self.SPLASH_LOGO,self.F_HIDE_BG=back,logo,hide
  if not ok then error(err,0) end
end
