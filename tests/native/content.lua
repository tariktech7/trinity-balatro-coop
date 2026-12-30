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
    if ch.xmult or ch.mult then
      local own=grant(s,'p2').chain;assert(not own,'the player who finished the Chain got its bonus')
      local got=grant(s,'p1').chain;assert(#got==1 and got[1].name==ch.name and got[1].xmult==ch.xmult and got[1].mult==ch.mult)
    elseif ch.discard then assert(s.players.p2.mail[1].kind=='discard' and s.players.p2.mail[1].amount==1)
    elseif ch.money then assert(s.players.p1.mail[1].amount==1 and s.players.p2.mail[1].amount==1 and s.players.p1.mail[1].when=='clear')
    elseif ch.reroll then assert(s.players.p1.mail[1].kind=='reroll' and s.players.p2.mail[1].kind=='reroll') end
  end)
end
test('Trinity priority and two-player alternative require distinct categories/participants',function()
  for n=2,4 do
    local s=setup(n);play(s,'p1','High Card');play(s,'p2','Straight');play(s,n==2 and 'p1' or 'p3','Flush')
    assert(s.sy.last_chain=='Trinity' and s.sy.count==1)
    assert(grant(s,'p2').chain[1].xmult==(n==2 and 1.3 or 1.5))
  end
  local s=setup();play(s,'p1','Pair');play(s,'p1','Pair');assert(s.sy.count==0)
end)
test('Chain caps, expiry, no reused hands, Silence and once-per-Ante rerolls',function()
  local s=setup();play(s,'p1','Pair');play(s,'p2','Pair')
  play(s,'p1','Pair');play(s,'p2','Pair');assert(s.sy.count==1)
  local w=setup();S.queue(w,{chain='A',xmult=1.75,exclude='p2'});S.queue(w,{chain='B',xmult=1.5,exclude='p2'})
  local x=1;for _,c in ipairs(grant(w,'p1').chain)do x=x*(c.xmult or 1)end;assert(math.abs(x-2)<1e-9,'Chains together exceed X2')
  local full=setup();for _,name in ipairs({'A','B','C'})do S.queue(full,{chain=name,xmult=1.5,exclude='p2'})end
  assert(#grant(full,'p1').chain==2 and #full.sy.pending==1,'a Chain without room was spent for nothing')
  local t=setup();S.queue(t,{chain='A',xmult=1.5,exclude='p2'});for i=1,4 do play(t,'p2','High Card') end
  assert(not grant(t,'p1').chain,'an expired Chain was paid')
  local u=setup();u.boss='bl_trinity_silence';play(u,'p1','Pair');play(u,'p2','Pair');assert(u.sy.count==0)
  local v=setup();play(v,'p1','Flush');play(v,'p2','Full House');assert(#v.players.p1.mail==1)
  A.open(v,2,100000,1);for id in pairs(v.players) do assert(A.enter(v,id,2,4,100000)) end
  play(v,'p1','Flush');play(v,'p2','Full House');assert(v.sy.count==0)
end)
test('a voucher that lowers the Ante lowers it once for every seat',function()
  for n=2,4 do
    local s=setup(n);local m={ante_vouchers={'v_hieroglyph','v_grabber',7}}
    S.status(s,'p1',m);S.status(s,'p1',m)
    assert(#s.players.p1.mail==0,'the buyer already paid in the own game')
    for i=2,n do
      local mail=s.players['p'..i].mail
      assert(#mail==1 and mail[1].kind=='ante' and mail[1].amount==1 and mail[1].when=='clear','one seat kept its old Ante')
    end
    S.status(s,'p2',{ante_vouchers={'v_hieroglyph'}});assert(#s.players.p1.mail==1 and #s.players.p2.mail==1)
    S.status(s,'p1',{ante_vouchers={'v_hieroglyph','v_petroglyph'}});assert(#s.players.p2.mail==2)
  end
end)
test('a Chain finished in a group reaches the hand that still waits, and a canceled hand returns it',function()
  local s=setup(3);local ids={'p1','p2','p3'}
  for _,id in ipairs(ids)do assert(A.hand_ready(s,id,{run=s.run,round=s.round,action='late'..id,volley=s.volley,plan={}}))end
  local grants=assert(A.release_hands(s))
  local function score(id)assert(A.score(s,id,{run=s.run,round=s.round,action='late'..id,score=100,hands=3,fingerprint=string.rep('b',64),category='Flush'}))end
  score('p1');score('p2');assert(not grants.p3.mods.chain)
  A.late_mods(s,'p3');A.late_mods(s,'p3')
  assert(#grants.p3.mods.chain==1 and grants.p3.mods.chain[1].xmult==1.5,'the waiting hand missed the Chain')
  assert(A.cancel(s,'p3','latep3'));assert(grant(s,'p1').chain[1].xmult==1.5)
end)
test('native modifier reservation cancels without losing or cloning its queued effect',function()
  local s=setup();S.queue(s,{chips=20,target='p1'});local mods=grant(s,'p1');assert(mods.chips==20)
  assert(A.cancel(s,'p1',s.players.p1.pending));assert(grant(s,'p1').chips==20)
end)
-- Team Jokers: one shared group of hands, released together like in a real run.
local function group(s,ids,plans,jokers)
  serial=serial+1
  if jokers then S.metadata(s.players[ids[1]],{jokers=jokers}) end
  for i,id in ipairs(ids) do local plan=plans and plans[i] or {category='Pair',cards=2}
    assert(A.hand_ready(s,id,{run=s.run,round=s.round,action='t'..serial..id,volley=s.volley,plan=plan}))
  end
  return assert(A.release_hands(s))
end
local function finish(s,ids,grants)
  for _,id in ipairs(ids) do assert(A.score(s,id,{run=s.run,round=s.round,action=grants[id].action,score=10,hands=s.players[id].hands,
    fingerprint=string.rep('b',64),category='Pair'})) end
end
local function same(grants,ids,chips,mult,xmult,label)
  for _,id in ipairs(ids) do local m=grants[id].mods
    assert(m.chips==chips and m.mult==mult and math.abs(m.xmult-xmult)<1e-9,label..' '..id..': '..m.chips..'/'..m.mult..'/'..m.xmult)
  end
end
local function plans(n,first,rest) local p={};for i=1,n do p[i]=i==1 and first or rest end;return p end
local pair,flush={category='Pair',cards=2},{category='Flush',cards=5}
for n=2,4 do
  test('every scoring team Joker reaches all '..n..' players alike',function()
    for _,c in ipairs({
      {'maestro',nil,0,5,1},{'team_radio',nil,35,0,1},{'inner_circle',nil,0,0,2},{'golden_thread',nil,0,0,1.2},
      {'mixed_bag',plans(n,flush,pair),60,0,1},{'mixed_bag',plans(n,pair,pair),0,0,1},
      {'flare',plans(n,flush,pair),0,14,1},{'flare',plans(n,pair,pair),0,0,1},
      {'full_force',plans(n,flush,flush),0,0,1.5},{'full_force',plans(n,flush,pair),0,0,1},
      {'copycats',plans(n,pair,pair),0,0,1.75}}) do
      local s,ids=setup(n);same(group(s,ids,c[2],joker(c[1])),ids,c[3],c[4],c[5],c[1])
    end
    local s,ids=setup(n);local p={};for i=1,n do p[i]={category='Kind '..i,cards=5} end
    same(group(s,ids,p,joker('copycats')),ids,0,0,1,'copycats without a match')
  end)
  test('round, boss, last-hand and money Jokers work for all '..n..' players',function()
    local s,ids=setup(n);local g=group(s,ids,nil,joker('kickoff'));same(g,ids,0,15,1,'kickoff');finish(s,ids,g)
    same(group(s,ids),ids,0,0,1,'kickoff second group')
    s,ids=setup(n);s.boss='bl_wall';same(group(s,ids,nil,joker('anchor_chain')),ids,0,0,1.5,'anchor')
    s,ids=setup(n);s.boss='bl_big';same(group(s,ids,nil,joker('anchor_chain')),ids,0,0,1,'anchor off')
    s,ids=setup(n);s.players[ids[n]].hands=1;same(group(s,ids,nil,joker('overtime')),ids,0,0,2,'overtime')
    s,ids=setup(n);for _,id in ipairs(ids) do s.players[id].money=45 end
    same(group(s,ids,nil,joker('jackpot')),ids,0,12,1,'jackpot')
    s,ids=setup(n);S.metadata(s.players.p1,{jokers=joker('third_act')})
    for i=1,3 do g=group(s,ids);same(g,ids,0,0,i==3 and 2 or 1,'third act '..i);finish(s,ids,g) end
  end)
  test('clear, resource and scaling Jokers pay all '..n..' players once',function()
    for _,c in ipairs({{'payday','money',2},{'care_package','reroll',1},{'clean_sweep','money',4}}) do
      local s,ids=setup(n);S.metadata(s.players.p1,{jokers=joker(c[1])});S.clear(s);S.clear(s)
      for _,id in ipairs(ids) do local m=s.players[id].mail;assert(#m==1 and m[1].kind==c[2] and m[1].amount==c[3] and m[1].when=='clear',c[1]) end
    end
    local slow=setup(n);slow.hand_groups=3;S.metadata(slow.players.p1,{jokers=joker('clean_sweep')});S.clear(slow);assert(#slow.players.p1.mail==0)
    for _,c in ipairs({{'reinforcements','hand',5},{'tune_up','discard',4}}) do
      local s,ids=setup(n);S.metadata(s.players.p1,{jokers=joker(c[1])});A.open(s,2,100000,1)
      for _,id in ipairs(ids) do assert(A.enter(s,id,2,4,100000));assert(A.enter(s,id,2,4,100000))
        local m=s.players[id].mail;assert(s.players[id].hands==c[3] and #m==1 and m[1].kind==c[2],c[1]) end
    end
    local s,ids=setup(n);S.metadata(s.players.p1,{jokers={{key='j_trinity_snowball',uid='a'},{key='j_trinity_golden_thread',uid='b'}}})
    S.clear(s);assert(S.team_view(s).gain['p1:a']==2 and not S.team_view(s).gain['p1:b'])
    A.open(s,2,100000,1,'bl_wall');for _,id in ipairs(ids) do assert(A.enter(s,id,2,4,100000)) end
    local g=group(s,ids);same(g,ids,0,2,1.2,'scaling');S.clear(s);assert(math.abs(S.team_view(s).gain['p1:b']-.2)<1e-9)
  end)
end
test('two owners stack their team Jokers and debuffed or sold cards stop at once',function()
  local s,ids=setup(3);S.metadata(s.players.p2,{jokers=joker('maestro')})
  local g=group(s,ids,nil,{{key='j_trinity_maestro',uid='x'},{key='j_trinity_inner_circle',uid='y'}});same(g,ids,0,10,2,'stack')
  assert(#g.p3.mods.sources==3);finish(s,ids,g);S.metadata(s.players.p1,{jokers={}})
  same(group(s,ids),ids,0,5,1,'after sale')
end)
test('Team Clover rolls once per group and about one time in three',function()
  local s=setup(4);local hits=0
  for i=1,900 do
    local a=S.random('run','clover:'..i);assert(a>=0 and a<1 and a==S.random('run','clover:'..i));if a<1/3 then hits=hits+1 end
  end
  assert(hits>240 and hits<360,hits);S.metadata(s.players.p1,{jokers=joker('team_clover')})
  local g=group(s,{'p1','p2','p3','p4'});for _,id in ipairs({'p2','p3','p4'}) do assert(g[id].mods.xmult==g.p1.mods.xmult) end
end)
test('a malformed hand announcement is ignored instead of reaching a team condition',function()
  local s,ids=setup(2);S.metadata(s.players.p1,{jokers=joker('full_force')})
  assert(A.hand_ready(s,'p1',{run=s.run,round=1,action='a',volley=0,plan={category={},cards=99}}))
  assert(A.hand_ready(s,'p2',{run=s.run,round=1,action='b',volley=0,plan='x'}))
  assert(not s.players.p1.plan.category and not s.players.p1.plan.cards);same(assert(A.release_hands(s)),ids,0,0,1,'malformed')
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
test('a player can send every dollar they own but not one more',function()
  local s=setup();s.players.p1.money=137
  assert(not X.offer(s,'p1',{id='over',to='p2',kind='money',amount=138}))
  assert(not X.offer(s,'p1',{id='half',to='p2',kind='money',amount=1.5}) and not X.offer(s,'p1',{id='minus',to='p2',kind='money',amount=-3}))
  local before=s.players.p2.money;local id=assert(X.offer(s,'p1',{id='all',to='p2',kind='money',amount=137}))
  assert(X.resolve(s,'p2',id,true,S.mail));assert(s.players.p1.money==0 and s.players.p2.money==before+137)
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
test('native target reductions settle once and disabled Silence permits Chains',function()
  local s=setup();play(s,'p1','High Card',100);play(s,'p2','High Card',100)
  assert(A.retarget(s,200,true));assert(s.phase=='BLIND_COMPLETE' and s.disabled)
  assert(not A.retarget(s,300,true))
  local t=setup();t.boss='bl_trinity_silence';assert(A.retarget(t,100000,true));play(t,'p1','Pair');play(t,'p2','Pair');assert(t.sy.count==1)
end)
test('team Jokers work in every cooperative mode',function()
  for _,mode in ipairs({'classic','trinity','hardcore','endless','quick'})do
    local s,ids=setup(2);s.options.mode=mode;same(group(s,ids,nil,joker('maestro')),ids,0,5,1,mode)
  end
end)
test('genuine native Mr. Bones permits a shared save at 25 percent, without lives or clear bonuses',function()
  local s=setup();s.target=1000;s.total=250
  S.metadata(s.players.p1,{jokers={{key='j_mr_bones',uid='native'}}})
  assert(A.exhaust(s,'p1',1));assert(A.exhaust(s,'p2',1))
  assert(s.bones_saved and s.phase=='BLIND_COMPLETE' and s.lives==nil and #s.players.p1.mail==0)
end)

test('team Jokers export bounded per-joker amounts matching the unchanged total',function()
  local s,ids=setup(3)
  S.metadata(s.players.p2,{jokers={{key='j_trinity_maestro',uid='m1'},{key='j_trinity_team_radio',uid='r1'}}})
  local g=group(s,ids,plans(3,flush,pair),{{key='j_trinity_snowball',uid='s1'},{key='j_trinity_inner_circle',uid='i1'}})
  s.team={gain={['p1:s1']=6},groups=0}
  local m=S.team_mods(s,ids)
  assert(m.chips==35 and m.mult==11 and m.xmult==2)
  local sc,sm,sx=0,0,1
  for _,src in ipairs(m.sources) do
    assert(src.key and src.owner and src.uid)
    sc=sc+(src.chips or 0);sm=sm+(src.mult or 0);sx=sx*(src.xmult or 1)
  end
  assert(sc==m.chips and sm==m.mult and math.abs(sx-m.xmult)<1e-9,'per-joker amounts diverge from totals')
  local cleaned=S.clean_mods({chips=35,mult=11,xmult=2,
    sources={{owner='p1',uid='s1',key='snowball',mult=6},{owner='p2',uid='bad',key='../../evil',mult=0/0},{owner=123,uid='x'}},
    chain={{name='Double Flush',xmult=1.5,fn=function()end},{name='Bad',xmult=0/0}}})
  assert(#cleaned.sources==1 and cleaned.sources[1].key=='snowball' and cleaned.sources[1].mult==6)
  assert(#cleaned.chain==1 and cleaned.chain[1].name=='Double Flush' and not cleaned.chain[1].fn)
  local bad=S.clean_mods({chips=-5,mult=math.huge,xmult=0.5,sources='nope'})
  assert(bad.chips==0 and bad.mult==0 and bad.xmult==1 and #bad.sources==0)
end)

test('content calculate emits per-joker steps in order with unchanged sums and once-only clear notifications',function()
  local own_m={sort_id=11};local own_x={sort_id=12};local played={sort_id=99}
  local dict={fx_mult='%s Mult',fx_upgrade='Upgraded!',fx_reroll='+%s Reroll',fx_hand='+%s Hand',fx_discard='+%s Discard',coop_entry='Co-op'}
  local evals,banners,money_adds={},{},0
  local env
  local t={me='p1',sy=S,mod={},active=function()return true end,jokers_enabled=function()return true end,
    loc=function(k)return dict[k] or k end,error=function()end,clear_shop_tax=function()end,
    view={round=1,phase='BLIND_COMPLETE',players={p1={mail={}}}}}
  env=setmetatable({TRINITY=t,SMODS={Atlas=function()end,Joker=function()end,find_card=function()return {}end},
    Event=function(e)return e end,
    G={E_MANAGER={add_event=function(_,e)assert(e.func())end},STAGE=1,STAGES={RUN=1},STATE=2,STATES={SHOP=2,BLIND_SELECT=3},CONTROLLER={locked=false},
      GAME={round=1,blind={in_blind=false},current_round={free_rerolls=0}},
      C={CHIPS={},MULT={},MONEY={},GREEN={},BLUE={},RED={},UI={TEXT_LIGHT={}}},
      jokers={cards={own_m,own_x}}},
    localize=function(arg)if type(arg)=='table' and arg.key then return arg.key:gsub('^j_trinity_','') end;return '' end,
    card_eval_status_text=function(c,ev,amt,_,_,extra)evals[#evals+1]={card=c,eval=ev,amt=amt,extra=extra}end,
    attention_text=function(args)banners[#banners+1]=args.text end,
    play_sound=function()end,ease_dollars=function(n)money_adds=money_adds+n end,
    calculate_reroll_cost=function()end},{__index=_G})
  local chunk=assert(loadfile('Trinity/content.lua'));setfenv(chunk,env);chunk()
  -- 1) main_scoring: own Maestro (+5) + mate Team Radio (+35) + legacy remainder (+2 Mult)
  t.native_mods={chips=35,mult=7,xmult=3,
    sources={{owner='p1',uid='11',key='maestro',mult=5},
             {owner='p2',uid='21',key='team_radio',chips=35},
             {owner='p1',uid='12',key='inner_circle',xmult=2},
             {owner='p2',uid='22',key='anchor_chain',xmult=1.5}},
    chain={{name='Double Flush',xmult=1.5}}}
  local main=t.mod.calculate(t.mod,{main_scoring=true,full_hand={played}})
  assert(main.mult==5 and main.message_card==own_m)
  assert(main.extra.chips==35 and main.extra.message_card==played and main.extra.chip_message.message=='trinity_joker:team_radio:chips:+35')
  assert(main.extra.extra.mult==2 and main.extra.extra.message=='trinity_coop_entry')
  assert(t.mod.calculate(t.mod,{main_scoring=true,full_hand={played}})==nil,'main_scoring ran twice')
  -- 2) final_scoring_step: own Inner Circle (X2) + mate Anchor Chain (X1.5) + Chain (X1.5)
  local fin=t.mod.calculate(t.mod,{final_scoring_step=true,full_hand={played}})
  assert(fin.xmult==2 and fin.message_card==own_x)
  assert(fin.extra.xmult==1.5 and fin.extra.message_card==played and fin.extra.xmult_message.message=='trinity_joker:anchor_chain:xmult:X1.5')
  assert(fin.extra.extra.xmult==1.5 and fin.extra.extra.xmult_message.message=='trinity_chain:Double Flush:X1.5')
  assert(t.mod.calculate(t.mod,{final_scoring_step=true,full_hand={played}})==nil,'final_scoring_step ran twice')
  assert(t.joker_effect_text('maestro','mult','+5')=='maestro +5 Mult')
  assert(t.joker_effect_text('team_radio','chips','+35')=='team_radio +35')
  assert(t.joker_effect_text('payday','money','$2')=='payday $2')
  -- 3) S.team_clear mails: growth (owner only), money (owner Joker + mate banner)
  local s=setup(2)
  S.metadata(s.players.p1,{jokers={{key='j_trinity_snowball',uid='11'},{key='j_trinity_payday',uid='12'}}})
  S.metadata(s.players.p2,{jokers={{key='j_trinity_payday',uid='22'}}})
  S.clear(s);S.clear(s)
  local p1_growth,p2_growth=0,0
  for _,m in ipairs(s.players.p1.mail) do if m.kind=='growth' then p1_growth=p1_growth+1;assert(m.joker=='snowball') end end
  for _,m in ipairs(s.players.p2.mail) do if m.kind=='growth' then p2_growth=p2_growth+1 end end
  assert(p1_growth==1 and p2_growth==0,'growth mail must be sent once to owner only')
  t.view.players.p1.mail=s.players.p1.mail
  t.apply_mail();t.apply_mail()
  assert(money_adds==4 and #evals==2 and #banners==1,'money/growth must apply and notify once')
  assert(evals[1].card==own_m and evals[1].extra.message=='Upgraded!')
  assert(evals[2].card==own_x and evals[2].eval=='dollars' and evals[2].amt==2)
  assert(banners[1]=='payday $2')
end)

test('presentation translates joker effect messages and sequence allows safe effect sounds',function()
  local Q=assert(loadfile('Trinity/sequence.lua'))()
  local e=Q.clean_event{kind='status',at=.1,area='play',index=1,eval='extra',
    extra={message='trinity_joker:maestro:mult:+5',mult_mod=5,sound='multhit1',volume=.8}}
  assert(e and e.extra.sound=='multhit1' and e.extra.volume==.8)
  local bad=Q.clean_event{kind='status',at=.1,area='play',index=1,eval='extra',
    extra={message='ok',sound='../../evil',volume=99}}
  assert(bad and not bad.extra.sound and not bad.extra.volume)
  local muted=Q.clean_event{kind='status',at=.1,area='coop',index=1,eval='extra',
    extra={sound='tar1',sound_override='chips2',volume=0,pitch=0}}
  assert(muted.extra.sound=='tar1' and muted.extra.sound_override=='chips2' and muted.extra.volume==0 and not muted.extra.pitch)
end)

test('campaign check applies team Joker X Mult before a flat Chain bonus',function()
  local t={qa={step=0,request={shared='shared',seat=2}},view={volley=1},
    native_mods={mult=5,xmult=2,chain={{name='House Edge',mult=10}}}}
  local card={config={center={key='c_base'},card_key='H_5'},highlighted=true,ability={}}
  local g={STATE=1,STAGE=1,STAGES={MAIN_MENU=1},MAIN_MENU_UI={},TIMERS={REAL=4},
    hand={cards={card},highlighted={card}},jokers={cards={}},
    GAME={round=1,used_vouchers={},hands={['High Card']={chips=5,mult=1}}}}
  local result
  local env=setmetatable({TRINITY=t,G=g,copy_table=function(x)return x end,
    require=function()return {encode=function(data)if data.volley then result=data end;return ''end}end,
    io={open=function()return {close=function()end,write=function()end}end},love={timer={getTime=function()return 4 end,getDelta=function()return .01 end},
    graphics={captureScreenshot=function()end}}},{__index=_G})
  setfenv(assert(loadfile('Trinity/campaign_qa.lua')),env)()
  t.campaign_qa_update(.01);t.native_begin()
  t.pending_action={score=220,category='High Card'};t.native_finish()
  assert(result and result.want==220,'expected (5+5) chips times ((1+5) x 2 + 10) Mult')
end)
end
