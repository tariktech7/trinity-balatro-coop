return function(test)
local V=assert(loadfile('Trinity/visual.lua'))()
local P=assert(loadfile('Trinity/preview.lua'))()
local function view()
  return {run='fixture',total=350,hand_barrier={active=true},show={round=1,volley=1,before=100,
    participants={1,2},results={s1={score=80,bonus=0,category='Pair'},s2={score=120,bonus=50,category='Flush'}}}}
end
test('visual sequence has identical stable seats for 2/3/4 viewers without player identifiers',function()
  for n=2,4 do
    local players={};for i=n,1,-1 do players['player'..i]={}end
    local ids=V.seats(players);for i=1,n do assert(ids[i]=='player'..i)end
    local v=view();local a,b={},{}
    for _,at in ipairs({0,.5,1.2,2.4})do
      local x=V.update(a,v,at,'full');local y=V.update(b,v,at,'full')
      assert(x.step==y.step and x.seat==y.seat and x.score==y.score)
    end
  end
end)
test('visual partials use accepted raw contributions and final authority value exactly once',function()
  local c={};local v=view();local original=v.total
  V.update(c,v,0,'full')
  local first=V.update(c,v,1.099,'full');assert(first.score>=100 and first.score<=180)
  local second=V.update(c,v,2.199,'full');assert(second.score>=180 and second.score<=300)
  local all=V.update(c,v,10,'full');assert(all.all and all.score==350 and v.total==original)
  v.hand_barrier.active=false;local stage,total=V.update(c,v,11,'full');assert(not stage and total==350)
end)
test('skip, off, missing results and barrier completion never change input or ledger state',function()
  local c={};local v=view();v.show.results={}
  local stage=V.update(c,v,0,'full');assert(stage.score==100)
  assert(not V.update(c,v,1,'full',true));assert(not V.update(c,v,2,'full'))
  local off,total=V.update({},v,0,'off');assert(not off and total==350)
  assert(v.show.before==100 and v.total==350 and v.hand_barrier.active)
end)
test('visual snapshots reject invalid seats, payloads and nonfinite score data',function()
  local v=view();v.show.participants={1,1};assert(not V.clean_show(v.show))
  v=view();v.show.results.s1.score=0/0;assert(not V.clean_show(v.show))
  v=view();v.show.results.s1.private='secret';local clean=V.clean_show(v.show);assert(not clean.results.s1.private)
end)
test('Joker previews validate keys, editions and bounds while concealing hidden centers',function()
  local f={seq=1,round=1,volley=1,phase='play',hand={},play={},jokers={{key='j_joker',edition='foil',debuff=true,private='secret'}}}
  local clean=assert(P.clean(f));assert(clean.jokers[1].key=='j_joker' and clean.jokers[1].debuff and not clean.jokers[1].private)
  f.jokers[1].edition='fake';assert(not P.clean(f));f.jokers[1].edition=nil;f.jokers[1].key='../../bad';assert(not P.clean(f))
  f.jokers={{}};assert(P.clean(f).jokers[1].key==nil)
  for i=1,33 do f.jokers[i]={key='j_joker'}end;assert(not P.clean(f))
end)
test('authority exports immutable accepted raw scores and native chips/mult without score recomputation',function()
  local A=assert(loadfile('Trinity/authority.lua'))();local s=A.new('run',{'b','a'})
  A.open(s,1,10000);A.enter(s,'a',1,4,10000);A.enter(s,'b',1,4,10000)
  for _,id in ipairs({'a','b'})do assert(A.hand_ready(s,id,{run='run',round=1,action='x',volley=0}))end
  assert(A.release_hands(s));assert(s.show.before==0 and #s.show.participants==2)
  local score=123.25
  assert(A.score(s,'b',{run='run',round=1,action='x',score=score,hands=3,fingerprint=string.rep('a',64),category='Pair',visual={chips=99,mult=7}}))
  local v=A.view(s);assert(v.show.results.s2.score==score and v.total==score and v.show.results.s2.chips==99)
  v.show.results.s2.score=999;assert(s.show.results[2].score==score)
end)
end
