return function(test)
local S=assert(loadfile('Trinity/synergy.lua'))()
local A=assert(loadfile('Trinity/authority.lua'))()
local X=assert(loadfile('Trinity/transactions.lua'))()
local function setup(n)
  local ids={};for i=1,n or 2 do ids[i]='p'..i end
  local s=A.new('unit-native-results',ids,{mode='trinity'});A.open(s,1,100000,1)
  for _,id in ipairs(ids) do assert(A.enter(s,id,1,4,100000));S.metadata(s.players[id],{money=10,discards=3,jokers={},items={},free_slots=2}) end
  s.sy.used.collaboration=true;return s,ids
end
local serial=0
local function play(s,id,cat,raw,jokers)
  serial=serial+1;local action='c'..serial
  if jokers then S.metadata(s.players[id],{jokers=jokers}) end
  assert(A.begin(s,id,{run=s.run,round=s.round,action=action}))
  assert(A.score(s,id,{run=s.run,round=s.round,action=action,score=raw or 100,hands=4,
    fingerprint=string.rep('b',64),category=cat}))
  return s.receipts[id..':'..action]
end
local function joker(k) return {{key='j_trinity_'..k,uid=k}} end
local function grant(s,id)
  serial=serial+1;assert(A.begin(s,id,{run=s.run,round=s.round,action='g'..serial}));return s.players[id].mods
end
for i=1,15 do local ch=S.chains[i]
  test('Chain '..ch.name..' has its real bounded reward and consumes history',function()
    local s=setup();play(s,'p1',ch.a);play(s,'p2',ch.b)
    assert(s.sy.last_chain==ch.name and s.sy.count==1)
    assert(s.sy.history[1].used and s.sy.history[2].used)
    if ch.pct or ch.fixed then
      local r=play(s,'p1','High Card');assert(r.bonus==(ch.fixed or math.floor(100*ch.pct)))
    elseif ch.discard then assert(s.players.p2.mail[1].kind=='discard' and s.players.p2.mail[1].amount==1)
    elseif ch.money then assert(s.players.p1.mail[1].amount==1 and s.players.p2.mail[1].amount==1 and s.players.p1.mail[1].when=='clear')
    elseif ch.reroll then assert(s.players.p1.mail[1].kind=='reroll' and s.players.p2.mail[1].kind=='reroll') end
  end)
end
test('Trinity priority and two-player alternative require distinct categories/participants',function()
  for n=2,4 do
    local s=setup(n);play(s,'p1','High Card');play(s,'p2','Straight');play(s,n==2 and 'p1' or 'p3','Flush')
    assert(s.sy.last_chain=='Trinity' and s.sy.count==1)
    local r=play(s,'p2','High Card');assert(r.bonus==(n==2 and 12 or 20))
  end
  local s=setup();play(s,'p1','Pair');play(s,'p1','Pair');assert(s.sy.count==0)
end)
test('Chain caps, expiry, no reused hands, Silence and once-per-Ante rerolls',function()
  local s=setup();play(s,'p1','Pair');play(s,'p2','Pair')
  play(s,'p1','Pair');play(s,'p2','Pair');assert(s.sy.count==1)
  S.queue(s,{pct=1,target='p1'});local r=play(s,'p1','High Card',100);assert(r.bonus==35)
  S.queue(s,{pct=.25,target='p1'});s.target=s.total+10;local cap=play(s,'p1','High Card',100);assert(cap.bonus<=2)
  local t=setup();S.queue(t,{pct=.1,target='p1'});for i=1,4 do play(t,'p2','High Card') end
  assert(play(t,'p1','High Card').bonus==0)
  local u=setup();u.boss='bl_trinity_silence';play(u,'p1','Pair');play(u,'p2','Pair');assert(u.sy.count==0)
  local v=setup();play(v,'p1','Flush');play(v,'p2','Full House');assert(#v.players.p1.mail==1)
  A.open(v,2,100000,1);for id in pairs(v.players) do assert(A.enter(v,id,2,4,100000)) end
  play(v,'p1','Flush');play(v,'p2','Full House');assert(v.sy.count==0)
end)
test('native modifier reservation cancels without losing or cloning its queued effect',function()
  local s=setup();S.queue(s,{chips=20,target='p1'});local mods=grant(s,'p1');assert(mods.chips==20)
  assert(A.cancel(s,'p1',s.players.p1.pending));assert(grant(s,'p1').chips==20)
end)
for _,case in ipairs({{'relay_station','Pair','Pair','mult',15},{'high_card_courier','High Card','Pair','chips',25}}) do
  test('owned Joker '..case[1]..' queues a native teammate modifier',function()
    local s=setup();play(s,'p1',case[2],100,joker(case[1]));assert(grant(s,'p2')[case[4]]==case[5])
    local no=setup();play(no,'p1',case[2]);assert(grant(no,'p2')[case[4]]==0)
  end)
end
test('Conductor, Echo Pair and Sidekick use actual inventory and the correct next recipient',function()
  local s=setup();play(s,'p1','High Card',100,joker('conductor'));play(s,'p2','Pair',200)
  assert(grant(s,'p1').chips==20)
  local e=setup();play(e,'p1','Pair');play(e,'p2','Pair',100,joker('echo_pair'));assert(grant(e,'p2').chips==30)
  local k=setup();play(k,'p1','High Card',50);play(k,'p2','Pair',100,joker('sidekick'));assert(grant(k,'p1').chips==30)
end)
test('Shared Spark, Flush Signal and Red Thread add capped labeled Co-op Chips',function()
  local s=setup();play(s,'p1','Pair',100,joker('shared_spark'));play(s,'p2','Pair')
  assert(play(s,'p1','High Card').bonus==20)
  local f=setup();play(f,'p1','Flush',100,joker('flush_signal'));assert(play(f,'p2','High Card').bonus==10)
  local r=setup();play(r,'p1','High Card',100,joker('red_thread'));play(r,'p2','Pair');assert(play(r,'p1','High Card').bonus==10)
end)
test('Chain Weaver, Accountant and Four-Leaf Pact use once-only clear payouts',function()
  local s=setup();play(s,'p1','Pair',100,joker('chain_weaver'));play(s,'p2','Pair');assert(s.players.p1.mail[1].amount==2)
  local a=setup();play(a,'p1','High Card',100,joker('accountant'));a.target=201;play(a,'p2','High Card',101)
  assert(a.phase=='BLIND_COMPLETE' and a.players.p1.mail[1].amount==2);S.clear(a);assert(#a.players.p1.mail==1)
  local f=setup();play(f,'p1','Four of a Kind',100,joker('four_leaf_pact'));play(f,'p2','Four of a Kind')
  assert(f.players.p1.mail[1].amount==3 and f.players.p2.mail[1].amount==3)
end)
test('Mechanic, Cleanup Crew and Low Roller arm only after qualifying native events',function()
  local s=setup();play(s,'p1','Straight',100,joker('mechanic'));play(s,'p2','High Card');assert(s.players.p2.mail[1].kind=='discard')
  local c=setup();S.metadata(c.players.p1,{jokers=joker('cleanup_crew')});S.status(c,'p2',{discards=0});assert(grant(c,'p1').chips==30)
  local l=setup();play(l,'p1','Pair',100,joker('low_roller'));assert(l.players.p1.signals.low_roller)
  local h=setup();play(h,'p1','Pair',20000,joker('low_roller'));assert(not h.players.p1.signals.low_roller)
end)
test('accepted hand/cash/card transfers conserve resources and are replay safe',function()
  local s=setup();local id=assert(X.offer(s,'p1',{id='h',to='p2',kind='hand'}));assert(s.players.p1.hands==4)
  assert(X.resolve(s,'p2',id,true,S.mail));assert(s.players.p1.hands==3 and s.players.p2.hands==5)
  assert(X.resolve(s,'p2',id,true,S.mail));assert(s.players.p2.hands==5)
  local m=assert(X.offer(s,'p1',{id='m',to='p2',kind='money',amount=5}));assert(X.resolve(s,'p2',m,true,S.mail))
  assert(s.players.p1.money==5 and s.players.p2.money==15)
  S.metadata(s.players.p1,{items={{uid='owned',key='c_fool',set='Tarot'}}})
  local c=assert(X.offer(s,'p1',{id='c',to='p2',kind='consumable',uid='owned'}));assert(X.resolve(s,'p2',c,true,S.mail))
  assert(#s.players.p1.items==0 and s.players.p2.free_slots==1)
  assert(not X.offer(s,'p1',{id='c',to='p2',kind='consumable',uid='other'}))
end)
test('transfers reject theft, full slots, low funds and cancel without cost',function()
  local s=setup();assert(not X.offer(s,'p1',{id='a',to='p2',kind='money',amount=99}))
  assert(not X.offer(s,'p1',{id='b',to='p1',kind='hand'}))
  local id=assert(X.offer(s,'p1',{id='ok',to='p2',kind='hand'}))
  assert(not X.resolve(s,'intruder',id,true,S.mail));assert(X.resolve(s,'p1',id,false,S.mail));assert(s.players.p1.hands==4)
end)
test('Negative consumables retain editions and fit a full native recipient inventory',function()
  local s=setup();s.players.p2.free_slots=0
  S.metadata(s.players.p1,{items={{uid='normal',key='c_fool',set='Tarot'},{uid='negative',key='c_fool',set='Tarot',edition={negative=true}}}})
  assert(not X.offer(s,'p1',{id='normal',to='p2',kind='consumable',uid='normal'}))
  local id=assert(X.offer(s,'p1',{id='negative',to='p2',kind='consumable',uid='negative'}))
  assert(X.resolve(s,'p2',id,true,S.mail));assert(s.players.p2.free_slots==0)
  assert(s.players.p2.mail[1].card.edition.negative and #s.players.p1.items==1)
end)
test('seat scaling preserves native Ante growth and composes once with Hardcore',function()
  local C=assert(loadfile('Trinity/scaling.lua'))()
  assert(C.factor(2,1,'classic')==2.1 and C.factor(3,1,'trinity')==3.3 and C.factor(4,1,'hardcore')==4.6*1.25)
  for n=2,4 do
    assert(C.factor(n,1,'classic')==C.factor(n,16,'classic'))
    assert(math.abs(C.factor(n,1,'classic')/n-(1+.05*(n-1)))<1e-12)
  end
end)
test('Sponsor and Lucky Delivery require owned non-debuffed sources and apply only once',function()
  local s=setup();s.phase='SHOPS';S.metadata(s.players.p1,{jokers=joker('sponsor')})
  local id=assert(X.offer(s,'p1',{id='s',to='p2',kind='sponsor'}));assert(X.resolve(s,'p2',id,true,S.mail))
  assert(s.players.p1.money==9 and s.players.p2.money==12)
  assert(not X.offer(s,'p1',{id='s2',to='p2',kind='sponsor'}))
  S.metadata(s.players.p1,{jokers=joker('lucky_delivery'),pack_items={{key='c_fool',set='Tarot',uid='pack'}}})
  local gift=assert(X.offer(s,'p1',{id='d',to='p2',kind='delivery',uid='pack'}));assert(X.resolve(s,'p2',gift,true,S.mail))
  assert(#s.players.p1.pack_items==0 and s.players.p2.free_slots==1)
end)
test('native target reductions settle once and disabled Silence permits Chains',function()
  local s=setup();play(s,'p1','High Card',100);play(s,'p2','High Card',100)
  assert(A.retarget(s,200,true));assert(s.phase=='BLIND_COMPLETE' and s.disabled)
  assert(not A.retarget(s,300,true))
  local t=setup();t.boss='bl_trinity_silence';assert(A.retarget(t,100000,true));play(t,'p1','Pair');play(t,'p2','Pair');assert(t.sy.count==1)
end)
test('owned Trinity Joker rewards work in every cooperative mode',function()
  for _,mode in ipairs({'classic','trinity','hardcore','endless','quick'})do
    local s=setup();s.options.mode=mode;S.metadata(s.players.p1,{jokers=joker('relay_station')})
    play(s,'p1','High Card',100);assert(grant(s,'p2').mult==15,'Relay disabled in '..mode)
    local t=setup();t.options.mode=mode;S.metadata(t.players.p1,{jokers=joker('accountant')})
    t.players.p1.played=1;t.players.p2.played=1;S.clear(t);assert(#t.players.p1.mail==1,'Accountant disabled in '..mode)
    local u=setup();u.options.mode=mode;S.metadata(u.players.p1,{discards=1});S.metadata(u.players.p2,{jokers=joker('cleanup_crew')})
    S.status(u,'p1',{discards=0});assert(#u.sy.pending==1,'Cleanup Crew disabled in '..mode)
  end
end)

test('genuine native Mr. Bones permits a shared save at 25 percent, without lives or clear bonuses',function()
  local s=setup();s.target=1000;s.total=250
  S.metadata(s.players.p1,{jokers={{key='j_mr_bones',uid='native'}}})
  assert(A.exhaust(s,'p1',1));assert(A.exhaust(s,'p2',1))
  assert(s.bones_saved and s.phase=='BLIND_COMPLETE' and s.lives==nil and #s.players.p1.mail==0)
end)
end
