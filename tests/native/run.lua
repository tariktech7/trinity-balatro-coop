-- These fixtures repeatedly swap global environments in a .NET-hosted Lua state.
-- Run them interpreted; this does not change JIT settings in the actual game.
if jit then jit.off() end
local A=assert(loadfile('Trinity/authority.lua'))()
local count=0
-- Print the failure before raising: a silent exit hides which check broke.
local function test(name,fn) local ok,err=pcall(fn);if not ok then print('FAIL '..name..': '..tostring(err)) end;assert(ok,name..': '..tostring(err));count=count+1;print('PASS '..name) end
local function setup(n)
  local ids={};for i=1,n do ids[i]='player'..i end
  local s=A.new('run',ids);A.open(s,1,1000)
  for _,id in ipairs(ids) do assert(A.enter(s,id,1,4,1000)) end
  return s,ids
end
local function begin(s,id,action) return A.begin(s,id,{run=s.run,round=s.round,action=action}) end
local function score(s,id,action,n,hands)
  return A.score(s,id,{run=s.run,round=s.round,action=action,score=n,hands=hands or 3,fingerprint=string.rep('a',64),category='Pair'})
end
test('all mod Lua files parse under actual Balatro LuaJIT',function()
  assert(loadfile('Trinity/duo_qa.lua'))
  for _,f in ipairs({'main.lua','authority.lua','synergy.lua','transactions.lua','storage.lua','scaling.lua','progression.lua','run_progress.lua','flow.lua','recovery.lua','preview.lua','motion.lua','preview_ui.lua','visual.lua','sequence.lua','presentation.lua','tally.lua','lobby_code.lua','messages.lua','content.lua','blinds.lua','skins.lua','session.lua','gameplay.lua','ui_kit.lua','ui.lua','run_setup.lua','qa.lua','net/steam.lua','net/lan.lua','handover.lua','updater.lua','new_run.lua','coop.lua','coop_qa.lua','handshake.lua','coop_runtime.lua','coop_solo.lua','coop_ui.lua','memory.lua','memory_history.lua','memory_qa.lua','memory_runtime.lua','memory_ui.lua','shop_supply_qa.lua','localization/en-us.lua','localization/de.lua','localization/es_419.lua','localization/es_ES.lua','localization/fr.lua','localization/id.lua','localization/it.lua','localization/ja.lua','localization/ko.lua','localization/nl.lua','localization/pl.lua','localization/pt_BR.lua','localization/ru.lua','localization/zh_CN.lua','localization/zh_TW.lua'}) do assert(loadfile('Trinity/'..f)) end
end)
test('2/3/4 personal native hand allowances and shared scores',function()
  for n=2,4 do local s,ids=setup(n)
    for _,id in ipairs(ids) do assert(begin(s,id,'first'));assert(score(s,id,'first',100)) end
    assert(s.total==100*n);for _,id in ipairs(ids) do assert(s.players[id].hands==3) end
  end
end)
test('threshold crossing waits for every accepted in-flight native hand',function()
  local s,ids=setup(3)
  for _,id in ipairs(ids) do assert(begin(s,id,'parallel')) end
  assert(score(s,ids[1],'parallel',1200));assert(s.phase=='BLIND_ACTIVE')
  assert(not begin(s,ids[1],'late'))
  assert(score(s,ids[2],'parallel',500));assert(s.phase=='BLIND_ACTIVE')
  assert(score(s,ids[3],'parallel',50));assert(s.phase=='BLIND_COMPLETE' and s.total==1750)
end)
test('late Blind entry settles a target already cleared by an early native hand',function()
  local s=A.new('run',{'a','b'});A.open(s,1,1000)
  assert(A.enter(s,'a',1,4,1000));assert(begin(s,'a','early'));assert(score(s,'a','early',1200))
  assert(s.phase=='BLIND_ACTIVE');assert(A.enter(s,'b',1,4,1000));assert(s.phase=='BLIND_COMPLETE')
end)
test('duplicate begin and commit do not consume hands or chips twice',function()
  local s,ids=setup(2);local id=ids[1]
  assert(begin(s,id,'one'));assert(begin(s,id,'one'));assert(s.players[id].hands==3)
  assert(score(s,id,'one',300));assert(score(s,id,'one',300));assert(s.total==300)
  assert(not score(s,id,'one',301));assert(s.total==300)
end)
test('reject stale, wrong identity, unaccepted scores, NaN, infinity',function()
  local s,ids=setup(2)
  assert(not score(s,'intruder','a',999999));assert(not score(s,ids[1],'a',200))
  assert(begin(s,ids[1],'a'));assert(not score(s,ids[1],'a',0/0));assert(not score(s,ids[1],'a',math.huge));assert(s.total==0)
  assert(not A.begin(s,ids[2],{run='other',round=1,action='x'}))
end)
test('personal hands cannot be spent from another player allocation',function()
  local s,ids=setup(3)
  for i=1,4 do assert(begin(s,ids[1],'a'..i));assert(score(s,ids[1],'a'..i,1,4-i)) end
  assert(not begin(s,ids[1],'fifth'));assert(s.players[ids[2]].hands==4)
end)
test('no lives/recovery mechanic; exhaustion means shared defeat',function()
  local s,ids=setup(3)
  for _,id in ipairs(ids) do assert(A.exhaust(s,id,1)) end
  assert(s.phase=='DEFEAT' and s.total==0 and s.lives==nil)
end)
test('cancel native hand grant returns exactly its own charge',function()
  local s,ids=setup(2);assert(begin(s,ids[1],'a'));assert(A.cancel(s,ids[1],'a'))
  assert(not A.cancel(s,ids[1],'a'));assert(s.players[ids[1]].hands==4)
end)
test('native large doubles are retained; overflow rejected without a mutation',function()
  local s,ids=setup(2);s.target=1e300
  assert(begin(s,ids[1],'huge'));assert(score(s,ids[1],'huge',1e250));assert(s.total==1e250)
  assert(begin(s,ids[2],'more'));s.total=1.7e308
  assert(not score(s,ids[2],'more',1.7e308));assert(s.total==1.7e308)
end)
assert(loadfile('tests/native/skins.lua'))()(test)
assert(loadfile('tests/native/content.lua'))()(test)
assert(loadfile('tests/native/flow.lua'))()(test)
assert(loadfile('tests/native/preview.lua'))()(test)
assert(loadfile('tests/native/volley.lua'))()(test)
assert(loadfile('tests/native/lobby.lua'))()(test)
assert(loadfile('tests/native/ios_bootstrap.lua'))()(test)
assert(loadfile('tests/native/directory.lua'))()(test)
assert(loadfile('tests/native/progression.lua'))()(test)
assert(loadfile('tests/native/visual.lua'))()(test)
assert(loadfile('tests/native/coop.lua'))()(test)
assert(loadfile('tests/native/handshake.lua'))()(test)
assert(loadfile('tests/native/coop_solo.lua'))()(test)
assert(loadfile('tests/native/memory.lua'))()(test)
assert(loadfile('tests/native/handover.lua'))()(test)
assert(loadfile('tests/native/recovery.lua'))()(test)
assert(loadfile('tests/native/saves.lua'))()(test)
assert(loadfile('tests/native/updater.lua'))()(test)
assert(loadfile('tests/native/lan.lua'))()(test)
print('ALL OK: '..count..' native-mod syntax/ledger/content tests. Not Steam or in-game scoring tests.')
