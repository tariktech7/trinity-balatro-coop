-- Local native fixtures. The only actual lobby participant is the local host.
local T=TRINITY
local M=T.Memory
local json=require('json')
local function capture(q,name)
  love.graphics.captureScreenshot(function(data)
    assert(T.fs.write(q.request.output..'/'..name..'.png',data:encode('png'):getString()))
  end)
end
local function step(q,n)
  q.step=n
  q.clock=0
end
local function view(q,at)
  T.memory_view=M.view(q.match,1,at)
  assert(not T.lobby and not next(T.members))
end
function T.memory_qa_update(dt)
  local q=T.qa
  q.clock=q.clock+dt
  if q.step==99 then return end
  if q.clock>35 then error('Memory QA timeout at '..q.step) end
  if q.step==0 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and G.TIMERS.REAL>7 then
    local category,strength=T.memory_rank({'C_A','C_2','C_3','C_4','C_5'})
    assert(category=='Straight Flush' and strength[2]==5)
    assert(T.memory_rank({'H_A','H_K','H_Q','H_J','H_T'})=='Royal Flush')
    T.create()
    assert(T.is_host() and #T.ids()==1)
    T.menu('lobby')
    G.FUNCS.trinity_mode()
    step(q,1)
  elseif q.step==1 and q.clock>1 then
    capture(q,'01-game-mode')
    step(q,11)
  elseif q.step==11 and q.clock>.2 then
    G.FUNCS.trinity_mode_select_memory()
    assert(T.settings.mode=='memory' and T.lobby_capacity()==2)
    step(q,2)
  elseif q.step==2 and q.clock>1 then
    capture(q,'02-memory-lobby')
    step(q,21)
  elseif q.step==21 and q.clock>.2 then
    G.FUNCS.trinity_rules()
    local rounds=G.OVERLAY_MENU:get_UIE_by_ID('memory_rounds_cycle')
    local timer=G.OVERLAY_MENU:get_UIE_by_ID('memory_timer_cycle')
    assert(not rounds.children[2].config.button and not timer.children[2].config.button)
    G.FUNCS.option_cycle(rounds.children[3])
    G.FUNCS.option_cycle(rounds.children[3])
    G.FUNCS.option_cycle(timer.children[3])
    G.FUNCS.option_cycle(timer.children[1])
    assert(T.settings.memory_rounds==9 and T.settings.memory_seconds==25)
    step(q,3)
  elseif q.step==3 and q.clock>1 then
    capture(q,'03-memory-rules')
    step(q,31)
  elseif q.step==31 and q.clock>.2 then
    G.FUNCS.exit_overlay_menu()
    T.leave()
    q.match=M.new('detached-qa',{'fixture-local','fixture-other'},3,25,0,love.math.random)
    local s=q.match
    s.grid={'S_5','H_Q','D_4','C_K','S_9','H_2','D_A','C_9',
      'D_5','S_K','H_J','C_4','C_A','D_7','H_8','S_2'}
    s.board={'H_A','H_K','H_T'}
    for seat=1,2 do assert(M.action(s,seat,'loaded',{deal=1},0,T.memory_rank)) end
    view(q,0)
    step(q,4)
  elseif q.step==4 and q.clock>1 then
    capture(q,'04-memorize')
    step(q,41)
  elseif q.step==41 and q.clock>.2 then
    assert(M.tick(q.match,25,love.math.random))
    view(q,25)
    G.FUNCS.trinity_memory_pick(4)
    G.FUNCS.trinity_memory_pick(10)
    G.FUNCS.trinity_memory_pick(10)
    G.FUNCS.trinity_memory_pick(10)
    step(q,5)
  elseif q.step==5 and q.clock>1 then
    capture(q,'05-pick')
    step(q,51)
  elseif q.step==51 and q.clock>.2 then
    local s=q.match
    assert(M.action(s,1,'pick',{deal=1,a=4,b=10},26,T.memory_rank))
    assert(M.action(s,2,'pick',{deal=1,a=2,b=11},26,T.memory_rank))
    assert(s.winner==2 and s.result[1].category=='Three of a Kind' and s.result[2].category=='Royal Flush')
    view(q,26)
    step(q,6)
  elseif q.step==6 and q.clock>.7 then
    capture(q,'06-markers')
    step(q,61)
  elseif q.step==61 and q.clock>.16 then
    assert(M.tick(q.match,27,love.math.random))
    view(q,27)
    step(q,7)
  elseif q.step==7 and q.clock>.8 then
    capture(q,'07-reveal')
    step(q,71)
  elseif q.step==71 and q.clock>.2 then
    assert(M.tick(q.match,29,love.math.random))
    view(q,29)
    step(q,8)
  elseif q.step==8 and q.clock>1 then
    capture(q,'08-result')
    step(q,81)
  elseif q.step==81 and q.clock>.2 then
    local s=q.match
    for seat=1,2 do assert(M.action(s,seat,'ready',{deal=1},29,T.memory_rank)) end
    view(q,29)
    step(q,9)
  elseif q.step==9 and q.clock>.5 then
    capture(q,'09-ready')
    step(q,91)
  elseif q.step==91 and q.clock>.3 then
    assert(M.tick(q.match,30,love.math.random) and q.match.round==2)
    T.memory_view=nil
    T.memory_ui_close()
    assert(T.fs.write(q.request.output..'/memory-suite.json',json.encode({
      native_category=true,mode_menu=true,rules_settings=true,round_snapshots=true,
      native_result=true,next_round=true,real_remote_players=0
    })))
    step(q,99)
  end
end
