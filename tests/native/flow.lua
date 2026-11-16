return function(test)
local F=assert(loadfile('Trinity/flow.lua'))()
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
test('English and German menu keys match and public diagnostics retain translated context',function()
  local en=assert(loadfile('Trinity/localization/en-us.lua'))().misc.dictionary
  local de=assert(loadfile('Trinity/localization/de.lua'))().misc.dictionary
  for key in pairs(en) do assert(de[key],key) end;for key in pairs(de) do assert(en[key],key) end
  local translate=assert(loadfile('Trinity/messages.lua'))()
  assert(translate('Lobby full','en-us')=='Lobby full' and translate('Lobby full','de')=='Lobby voll.')
  assert(translate('Co-op checkpoint failed: diagnostic','de')=='Koop-Speicherung fehlgeschlagen: diagnostic')
end)
end
