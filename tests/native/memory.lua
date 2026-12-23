return function(test)
local M=assert(loadfile('Trinity/memory.lua'))()
local function first(a) return a end
local function fresh(rounds)
  return M.new('duel',{'host','guest'},rounds or 3,25,0,first)
end
local function act(s,seat,kind,now,a,b,rank)
  return M.action(s,seat,kind,{deal=s.deal,a=a,b=b},now,rank)
end
local function pick_phase(s)
  assert(act(s,1,'loaded',0))
  assert(not act(s,1,'loaded',0) and s.phase=='prepare')
  assert(act(s,2,'loaded',1) and s.phase=='memory')
  assert(not M.tick(s,25,first))
  assert(M.tick(s,26,first) and s.phase=='pick')
end
test('Memory Poker deals the same unique cards and keeps bank and opposing picks private',function()
  local s=fresh()
  assert(not M.view(s,1,0).grid and not M.view(s,2,0).board)
  act(s,1,'loaded',0);act(s,2,'loaded',1)
  local one,two=M.view(s,1,2),M.view(s,2,2)
  assert(#one.grid==16 and one.grid==two.grid and not two.board)
  local unique={}
  for _,group in ipairs({s.grid,s.board}) do
    for _,key in ipairs(group) do assert(not unique[key]);unique[key]=true end
  end
  M.tick(s,26,first)
  assert(not act(s,1,'pick',27,1,1) and not act(s,1,'pick',27,1,17))
  assert(not M.action(s,1,'pick',{deal=0,a=1,b=2},27))
  assert(act(s,1,'pick',27,1,2))
  one,two=M.view(s,1,27),M.view(s,2,27)
  assert(#two.board==3 and not two.grid and not two.picks and not two.mine)
  assert(one.mine[1]==1 and two.locked[1] and not two.locked[2])
  assert(not act(s,1,'pick',27,3,4))
end)
test('Memory Poker marks before revealing and credits a majority only once',function()
  local s=fresh(1)
  pick_phase(s)
  local function rank(keys)
    return 'High Card',{keys[4]==s.grid[1] and 2 or 1}
  end
  act(s,1,'pick',27,1,2,rank);assert(act(s,2,'pick',27,3,4,rank))
  local v=M.view(s,2,27)
  assert(v.phase=='markers' and #v.picks==2 and not v.revealed and not v.result)
  assert(M.tick(s,28,first))
  v=M.view(s,2,28);assert(v.phase=='reveal' and #v.revealed==4 and not v.result)
  assert(M.tick(s,30,first) and s.phase=='result' and s.wins[1]==1 and s.champion==1)
  assert(not M.tick(s,31,first) and s.wins[1]==1)
  assert(act(s,2,'ready',31) and not act(s,2,'ready',31) and s.phase=='result')
  assert(act(s,1,'ready',31) and s.phase=='advance')
  assert(M.tick(s,32,first) and s.phase=='closed')
end)
test('Memory Poker accepts shared selections and exact ties redeal the same round',function()
  local s=fresh()
  pick_phase(s)
  local function rank()return 'Flush',{6,14,13,12,9,3} end
  act(s,1,'pick',27,1,2,rank);act(s,2,'pick',27,2,1,rank)
  M.tick(s,28,first);M.tick(s,30,first)
  assert(s.winner==0 and s.wins[1]==0 and s.wins[2]==0)
  act(s,1,'ready',31);act(s,2,'ready',31);M.tick(s,32,first)
  assert(s.deal==2 and s.round==1 and s.phase=='prepare' and not s.picks[1])
  assert(not M.action(s,1,'loaded',{deal=1},33))
end)
test('Memory Poker orders native categories, kickers, ace-low and equal suits correctly',function()
  local function compare(category,a,b)
    return M.compare(M.tiebreak(category,a),M.tiebreak(category,b))
  end
  assert(compare('Straight',{'C_A','D_2','C_3','S_4','H_5'},{'D_2','D_3','C_4','S_5','H_6'})==-1)
  assert(compare('Pair',{'C_K','D_K','C_2','S_3','H_4'},{'D_Q','H_Q','C_A','S_J','H_T'})==1)
  assert(compare('Pair',{'C_K','D_K','C_J','S_3','H_4'},{'D_K','H_K','C_J','S_3','H_5'})==-1)
  assert(compare('Flush',{'C_A','C_K','C_J','C_3','C_4'},{'D_A','D_K','D_J','D_3','D_4'})==0)
  assert(M.compare(M.tiebreak('Full House',{'C_K','D_K','H_K','S_2','H_2'}),
    M.tiebreak('Flush',{'D_A','D_K','D_J','D_3','D_4'}))==1)
  assert(M.valid(5,25) and not M.valid(4,25) and not M.valid(5,0) and not M.valid(5,91))
end)
test('All-time duels count completed matches once per opponent and survive a restart',function()
  local files={}
  local function copy(data)
    local matches={}
    for run,result in pairs(data.matches) do matches[run]=result end
    return {matches=matches}
  end
  local T={Memory=M,digest=function(owner)return owner end,fs={
    getInfo=function(path)return files[path] end,createDirectory=function()return true end},
    storage={load=function(path)return copy(files[path]) end,
      write=function(path,data)files[path]=copy(data);return true end}}
  local function reopen()
    local env=setmetatable({TRINITY=T,love={filesystem={getSaveDirectory=function()return 'test' end}}},{__index=_G})
    return setfenv(assert(loadfile('Trinity/memory_history.lua')),env)()
  end
  local h=reopen()
  local v={ids={'one','two'},seat=1,run='bo9',rounds=9,wins={5,3},champion=1,phase='result'}
  assert(h.update(v).wins==1)
  v.phase='closed'
  assert(h.update(v).wins==1)
  h=reopen()
  assert(h.update(v).wins==1)
  v.run='bo11';v.rounds=11;v.wins={3,6};v.champion=2
  assert(h.update(v).losses==1)
  v.run='unfinished';v.phase='aborted';v.champion=nil
  assert(h.update(v).losses==1 and h.update(v).wins==1)
  v.ids={'two','one'};v.seat=2
  assert(h.update(v).wins==1 and h.update(v).losses==1)
  v.ids={'three','one'}
  assert(h.update(v).wins==0 and h.update(v).losses==0)
end)
test('Steam dispatcher selects the duel, admits two seats and authenticates round commands',function()
  local sent={}
  local clock=0
  local function node(me)
    local T={Memory=M,me=me,host='host',lobby='test',settings={mode='memory'},
      members={host={ready=true,connected=true}},active=function()return false end,
      loc=function(k)return k end,message=function(k)return k end,debug=function()end,
      memory_history={update=function(v)return {wins=v.seat==v.champion and 1 or 0,losses=v.seat~=v.champion and v.champion and 1 or 0}end},
      memory_ui_close=function()end,memory_ui_update=function()end,menu=function()end,
      STEAMNET={is_friend=function()return true end,friend_name=function(id)return id end,
        my_id=function()return me end,send=function(to,packet)sent[to]=packet;return true end}}
    local env=setmetatable({TRINITY=T,G={STAGE=1,STAGES={MAIN_MENU=1},TIMERS={REAL=0}},
      love={timer={getTime=function()return clock end},math={random=first},
        data={hash=function()return string.rep('x',32)end}},
      require=function(name)if name=='json' then return {} end;return require(name)end},{__index=_G})
    T.flow=assert(loadfile('Trinity/flow.lua'))()
    setfenv(assert(loadfile('Trinity/session.lua')),env)()
    T.fingerprint=function()return 'same' end
    setfenv(assert(loadfile('Trinity/memory_runtime.lua')),env)()
    return T
  end
  local host,guest=node('host'),node('guest')
  host.settings.memory_rounds=1
  local function packet(kind,data,lobby)
    return {protocol=1,kind=kind,data=data,lobby=lobby or 'test'}
  end
  host.handle('guest',packet('join',{fingerprint='same'}))
  host.handle('third',packet('join',{fingerprint='same'}))
  assert(host.members.guest and not host.members.third)
  host.handle('guest',packet('ready',{value=true}))
  assert(host.start()==true and host.memory_match and not host.pending_run and not host.authority)
  local start=sent.guest
  guest.handle('stranger',start)
  assert(not guest.memory_view)
  guest.handle('host',start)
  assert(guest.memory_view.phase=='prepare' and guest.memory_view.seat==2)
  local run=host.run_id
  host.request('memory_action',{run=run,deal=1,action='loaded'})
  host.handle('guest',packet('ready',{run=run,deal=1,action='loaded'}))
  host.handle('guest',packet('memory_action',{run='wrong',deal=1,action='loaded'}))
  host.handle('guest',packet('memory_action',{run=run,deal=1,action='loaded'},'wrong'))
  assert(host.memory_match.phase=='prepare')
  guest.request('memory_action',{run=run,deal=1,action='loaded'})
  host.handle('guest',sent.host)
  guest.handle('host',sent.guest)
  assert(host.memory_view.phase=='memory' and #guest.memory_view.grid==16)
  guest.handle('host',start)
  assert(guest.memory_view.phase=='memory')
  clock=25
  host.memory_update()
  guest.handle('host',sent.guest)
  assert(guest.memory_view.phase=='pick' and #guest.memory_view.board==3 and not guest.memory_view.grid)
  host.memory_rank=function(keys)
    return 'High Card',{keys[4]==host.memory_match.grid[1] and 2 or 1}
  end
  host.request('memory_action',{run=run,deal=1,action='pick',a=1,b=2})
  guest.handle('host',sent.guest)
  assert(not guest.memory_view.picks and not guest.memory_view.mine)
  guest.request('memory_action',{run=run,deal=1,action='pick',a=3,b=4})
  host.handle('guest',sent.host)
  guest.handle('host',sent.guest)
  assert(guest.memory_view.phase=='markers')
  clock=26;host.memory_update();clock=28;host.memory_update()
  guest.handle('host',sent.guest)
  assert(guest.memory_view.phase=='result' and guest.memory_view.champion==1)
  assert(host.memory_view.head_to_head.wins==1 and guest.memory_view.head_to_head.losses==1)
  host.request('memory_action',{run=run,deal=1,action='ready'})
  guest.request('memory_action',{run=run,deal=1,action='ready'})
  host.handle('guest',sent.host)
  clock=29;host.memory_update()
  guest.handle('host',sent.guest)
  assert(not host.memory_match and not host.run_id and not guest.memory_view and not guest.run_id)
  assert(host.lobby=='test' and guest.lobby=='test')
  host.publish()
  assert(sent.guest.data.memory.phase=='closed')
end)
end
