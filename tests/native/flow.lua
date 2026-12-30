return function(test)
local F=assert(loadfile('Trinity/flow.lua'))()
test('native Blind key waits for initial UI data and preserves the actual recovered slot',function()
  assert(not F.native_key(nil));assert(not F.native_key({round=0,round_resets={}}))
  local g={round=0,blind_on_deck='Small',round_resets={blind_choices={Small='bl_small'},blind_tags={}}}
  assert(not F.native_key(g))
  g.round_resets.blind_choices.Big='bl_big';g.round_resets.blind_choices.Boss='bl_wall'
  assert(F.native_key(g)=='0:Small');g.blind_on_deck='Boss';assert(F.native_key(g)=='0:Boss')
  g.blind_on_deck='invalid';assert(not F.native_key(g))
end)
test('a slow seat keeps the shared Blind decision after the host has moved on',function()
  local c={key='0:Small',action='select'}
  assert(F.next_choice(nil,c,nil)==c)
  assert(F.next_choice(c,nil,{phase='BLIND_ACTIVE',plan={key='0:Small'}})==c,'host entered first')
  assert(F.next_choice(c,nil,{phase='BLIND_SELECT',plan={key='0:Big'}})==c,'host skipped first')
  assert(F.next_choice(c,nil,{phase='BLIND_SELECT',plan={key='0:Small'}})==nil,'a Boss reroll reopens the vote')
  local later={key='0:Big'};assert(F.next_choice(c,later,{phase='BLIND_SELECT',plan={key='0:Big'}})==later)
  assert(F.next_choice(c,nil,nil)==nil)
end)
test('host status publish during native start broadcasts without capturing an unfinished Blind',function()
  local oldT,oldG,preload,loaded=TRINITY,G,package.preload.json,package.loaded.json
  package.preload.json=function()return {}end;package.loaded.json=nil
  local sends=0
  local t={me='host',host='host',lobby='token',members={host={},guest={}},in_run=true,active=function()return true end,
    flow=F,authority={seq=0,phase='BLIND_SELECT',players={host={},guest={}}},
    A={view=function(s)return {seq=s.seq}end},STEAMNET={send=function()sends=sends+1 end}}
  TRINITY=t;G={STATE=1,STATES={BLIND_SELECT=1},TIMERS={REAL=0},GAME={round=0,round_resets={ante=1,
    blind_choices={Small='bl_small',Big='bl_big',Boss='bl_wall'},blind_tags={Small='tag_double',Big='tag_boss'}}}}
  assert(loadfile('Trinity/session.lua'))()
  t.publish();assert(sends==1 and t.authority.plan==nil)
  G.GAME.blind_on_deck='Small';t.publish();assert(sends==2 and t.authority.plan.key=='0:Small')
  G.GAME.blind_on_deck=nil;t.publish();assert(sends==3 and t.authority.plan.key=='0:Small')
  TRINITY=oldT;G=oldG;package.preload.json=preload;package.loaded.json=loaded
end)
test('Next Round names an open team decision instead of doing nothing',function()
  local oldT,oldG,preload,loaded=TRINITY,G,package.preload.json,package.loaded.json
  package.preload.json=function()return {}end;package.loaded.json=nil
  local sent={}
  local t={me='host',host='host',lobby='token',run_id='run',members={host={connected=true},guest={connected=true}},in_run=true,
    active=function()return true end,flow=F,sy={status=function()end},coop={pending=function()return true end},message=function(m)return m end,
    authority={run='run',round=3,seq=0,phase='SHOPS',players={host={},guest={}}},debug=function()end,
    A={view=function(s)return {seq=s.seq}end},STEAMNET={send=function(id,p)sent[#sent+1]={id=id,kind=p.kind,data=p.data}end}}
  TRINITY=t;G={STATE=2,STATES={BLIND_SELECT=1},TIMERS={REAL=0},GAME={round=3}}
  assert(loadfile('Trinity/session.lua'))()
  t.handle('guest',{protocol=1,kind='shop_ready',lobby='token',run='run',data={run='run',round=3,value=true}})
  local told;for _,p in ipairs(sent)do if p.id=='guest'and p.kind=='error'then told=p.data.reason end end
  local ready=t.authority.players.guest.ready
  TRINITY=oldT;G=oldG;package.preload.json=preload;package.loaded.json=loaded
  assert(not ready and told=='Finish the team transaction first','the click was swallowed')
end)
test('an accepted hand survives a teammate who drops out before its turn',function()
  local oldT,oldG,preload,loaded=TRINITY,G,package.preload.json,package.loaded.json
  package.preload.json=function()return {}end;package.loaded.json=nil
  local sent={}
  local players={host={},guest={pending='hand-1'},mate={}}
  local t={me='host',host='host',lobby='token',run_id='run',in_run=true,active=function()return true end,flow=F,message=function(m)return m end,
    members={host={connected=true},guest={connected=true},mate={connected=false}},debug=function()end,
    authority={run='run',round=3,seq=0,phase='BLIND_ACTIVE',players=players},
    A={view=function(s)return {seq=s.seq}end},STEAMNET={send=function(id,p)sent[#sent+1]={id=id,kind=p.kind,data=p.data}end}}
  TRINITY=t;G={STATE=2,STATES={BLIND_SELECT=1},TIMERS={REAL=0},GAME={round=3}}
  assert(loadfile('Trinity/session.lua'))()
  -- A waiting seat repeats its request every second, also while somebody is away.
  local function rejected(action)
    sent={};t.handle('guest',{protocol=1,kind='begin',lobby='token',run='run',data={run='run',round=3,action=action}})
    for _,p in ipairs(sent)do if p.id=='guest'and p.kind=='reject'then return true end end
    return false
  end
  local released=rejected('hand-1')
  players.guest={hand_ready='hand-1'};local locked=rejected('hand-1')
  players.guest={};local new=rejected('hand-2')
  players.host.pending='own';t.pending_action={id='own',stage='begin'}
  t.handle('host',{protocol=1,kind='begin',lobby='token',run='run',data={run='run',round=3,action='own'}})
  local own=t.pending_action
  TRINITY=oldT;G=oldG;package.preload.json=preload;package.loaded.json=loaded
  assert(not released and not locked and own,'the host threw away a hand it still waits for')
  assert(new,'a new hand has to wait for the missing player')
end)
local function setup()
  local s={players={a={},b={},c={}},seq=0,phase='BLIND_SELECT'}
  assert(F.capture(s,'3:Boss',2,{Small='bl_small',Big='bl_big',Boss='bl_wall'},{Small='tag_double',Big='tag_boss'}))
  return s
end
local function vote(s,id,action) return F.vote(s,id,{key=s.plan.key,signature=s.plan.signature,action=action or 'select'}) end
test('shared native Boss/tag choices require matching unanimous confirmations',function()
  local s=setup();assert(vote(s,'a'));assert(vote(s,'b'));assert(not s.choice);assert(vote(s,'c'))
  assert(s.choice.blind=='bl_wall' and s.choice.on_deck=='Boss')
  assert(not F.vote(s,'intruder',{key=s.plan.key,signature=s.plan.signature,action='select'}))
  assert(not vote(s,'a','skip'))
end)
test('everyone can change the Blind vote until it is unanimous',function()
  local s=setup();assert(F.capture(s,'3:Small',2,{Small='bl_small',Big='bl_big',Boss='bl_wall'},{}))
  assert(vote(s,'a','skip'));assert(vote(s,'b'));assert(vote(s,'c'));assert(not s.choice)
  assert(vote(s,'a'));assert(s.choice and s.choice.action=='select')
end)
test('native Boss reroll reservation blocks competing selection and rerolls',function()
  local s=setup();local m={key=s.plan.key,id='r1'}
  assert(F.reserve(s,'a',m));assert(F.reserve(s,'a',m))
  assert(not vote(s,'b'));assert(not F.reserve(s,'b',{key=s.plan.key,id='r2'}))
  assert(not F.capture(s,'3:Boss',2,{Small='bl_small',Big='bl_big',Boss='bl_eye'},{}))
  assert(s.plan.choices.Boss=='bl_wall')
  assert(not F.commit(s,'b',{key=s.plan.key,id='r1',boss='bl_eye'},true))
  assert(not F.commit(s,'a',{key=s.plan.key,id='r1',boss='bl_eye'},false))
end)
test('native Boss reroll commits once, invalidates votes and rejects stale confirmation',function()
  local s=setup();local signature=s.plan.signature;assert(vote(s,'b'))
  assert(F.reserve(s,'a',{key=s.plan.key,id='r1'}))
  local m={key=s.plan.key,id='r1',boss='bl_eye'}
  assert(F.commit(s,'a',m,true)=='bl_eye');assert(not s.reroll and s.plan.choices.Boss=='bl_eye' and not s.choice)
  assert(not F.vote(s,'b',{key=s.plan.key,signature=signature,action='select'}))
  local seq=s.seq;assert(F.commit(s,'a',m,true)=='bl_eye' and s.seq==seq)
  assert(F.reserve(s,'a',{key=s.plan.key,id='r1'})=='bl_eye')
  assert(vote(s,'a'));assert(vote(s,'b'));assert(vote(s,'c'));assert(s.choice.blind=='bl_eye')
  assert(not F.reserve(s,'b',{key=s.plan.key,id='after-consensus'}))
end)
test('native tag change resets votes without granting any duplicate skip reward',function()
  local s=setup();assert(vote(s,'a'))
  assert(F.capture(s,'3:Small',2,{Small='bl_small',Big='bl_big',Boss='bl_wall'},{Small='tag_rare',Big='tag_boss'}))
  assert(next(s.votes)==nil and not s.choice)
  assert(vote(s,'a','skip'));assert(vote(s,'b','skip'));assert(vote(s,'c','skip'))
  assert(s.choice.tag=='tag_rare' and s.choice.action=='skip')
end)
test('All native locales cover menus, formatted strings and the complete mod card catalog',function()
  local locales={'de','es_419','es_ES','fr','id','it','ja','ko','nl','pl','pt_BR','ru','zh_CN','zh_TW'}
  local function read(id) return assert(loadfile('Trinity/localization/'..id..'.lua'))() end
  local en=read('en-us')
  local function tokens(s)
    local result={}
    for specifier in s:gmatch('%%[ds]') do result[#result+1]=specifier end
    table.sort(result)
    return table.concat(result)
  end
  local function count(t) local n=0;for _ in pairs(t) do n=n+1 end;return n end
  assert(count(en.descriptions.Joker)==24 and count(en.descriptions.Blind)==6)
  for _,id in ipairs(locales) do
    local locale=read(id)
    local function check(key) return id..' / '..key end
    for key,value in pairs(en.misc.dictionary) do
      local s=locale.misc.dictionary[key]
      assert(s and s~='' and tokens(s)==tokens(value),check(key))
    end
    assert(count(en.misc.dictionary)==count(locale.misc.dictionary),id)
    for set,objects in pairs(en.descriptions) do
      assert(count(objects)==count(locale.descriptions[set]),id..' / '..set)
      for key in pairs(objects) do
        local desc=locale.descriptions[set][key]
        assert(desc and desc.name~='' and #desc.text>0,check(key))
        local text=table.concat(desc.text)
        if key=='bl_trinity_croupier' then assert(text:find('#1#',1,true),check(key)) end
      end
    end
  end
  local de=read('de').misc.dictionary
  local ja=read('ja').misc.dictionary
  local translate=assert(loadfile('Trinity/messages.lua'))()
  assert(translate('Lobby full',en.misc.dictionary)=='Lobby full' and translate('Lobby full',de)=='Lobby voll.')
  assert(translate('Lobby full',ja)~='Lobby full')
  assert(translate('Co-op checkpoint failed: diagnostic',de)=='Koop-Speicherung fehlgeschlagen: diagnostic')
end)
end
