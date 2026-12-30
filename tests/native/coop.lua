return function(test)
test('new shared Joker modules parse',function()
  for _,file in ipairs({'coop.lua','coop_runtime.lua','handshake.lua','coop_ui.lua'})do assert(loadfile('Trinity/'..file))end
end)
local function runtime_fixture(initial_metadata)
  local stub=function()end
  local G={jokers={cards={}},hand={cards={}},play={cards={}},consumeables={cards={}},
    FUNCS={},UIDEF={use_and_sell_buttons=stub},STATE=0,STATES={SHOP=1},GAME={},sort_id=0,
    CARD_W=1,CARD_H=1,P_CENTERS={},P_CARDS={},C={CLEAR={},GREEN={},MONEY={}},I={MOVEABLE={}},
    TIMERS={REAL=0}}
  local t={coop={keys={}},me='a',active=function()return true end,
    coop_view=function()return {coop={}} end,metadata=function()return initial_metadata or {}end,
    resource_pending=function()return false end,apply_mail=stub,leave=stub,
    coop_solo_state=function()return false end,error=stub}
  local SMODS={get_card_areas=function(kind)return {} end,Atlas=stub,Joker=stub,
    calculate_context=stub,always_scores=function()return false end}
  local env=setmetatable({TRINITY=t,G=G,SMODS=SMODS,Card={},CardArea={},UIBox=stub,UIBox_button=stub,
    love={math={newRandomGenerator=function()return {} end},timer={getTime=function()return 0 end}},
    localize=function()return '' end,attention_text=stub,playing_card_joker_effects=stub,
    evaluate_poker_hand=stub,get_X_same=stub,copy_table=function(v)return v end,
    pseudoseed=stub,require=function(name)return require(name)end},{__index=_G})
  local chunk=assert(loadfile('Trinity/coop_runtime.lua'));setfenv(chunk,env);chunk()
  return t,G,SMODS,env
end

test('the price tag of the team Joker goes once it is bought',function()
  local t,G,_,env=runtime_fixture()
  local stub=function()end
  local tags={}
  env.UIBox=function(def)
    local box={config=def.config,text=def.definition.nodes[1].nodes[1].config.text}
    function box:remove()self.REMOVED=true end
    tags[#tags+1]=box;return box
  end
  env.darken=function(c)return c end;env.lighten=env.darken;env.play_sound=stub
  setmetatable(env.CardArea,{__call=function()
    local area={cards={},T={},ARGS={}}
    function area:emplace(c)self.cards[#self.cards+1]=c end
    return area
  end})
  setmetatable(env.Card,{__call=function()
    return {ID=1,T={},states={drag={}},children={},start_materialize=stub,juice_up=stub}
  end})
  G.UIT={ROOT=1,R=2,T=3};G.C.BLACK={};G.C.WHITE={};G.STATE=G.STATES.SHOP
  t.prepare_coop_atlas=stub;t.coop_ids=function()return {'a','b'}end;t.loc=function(key)return key end
  local coop={offer={key='handshake',share=50}}
  t.coop_view=function()return {coop=coop}end
  t.coop_slot_update()
  local price;for _,box in ipairs(tags)do if box.text=='$50'then price=box end end
  assert(price and not price.REMOVED,'the offer shows no price')
  coop.owned=coop.offer;coop.offer=nil
  t.coop_slot_update()
  assert(price.REMOVED,'the price still hangs on the bought team Joker')
  local label=tags[#tags]
  assert(label.text=='coop_entry'and not label.REMOVED,'the bought team Joker has no Co-op label')
end)

test('Joker lookups ignore a coop slot whose CardArea was already cleared',function()
  local t,G,SMODS=runtime_fixture()
  t.coop_slot={cards=nil,REMOVED=true}
  assert(t.coop_slot_area()==nil and t.coop_slot_card()==nil,'the cleared slot still answered accessors')
  assert(#SMODS.get_card_areas('jokers')==0,'a cleared coop slot was still offered to Joker lookups')
  t.coop_slot={cards={{}}};t.coop_evaluating=nil
  assert(t.coop_slot_area()==t.coop_slot and t.coop_slot_card()==t.coop_slot.cards[1],'the live slot did not answer accessors')
  local out=SMODS.get_card_areas('jokers')
  assert(#out==1 and out[1]==t.coop_slot,'a live coop slot disappeared from Joker lookups')
  t.coop_evaluating=true
  assert(#SMODS.get_card_areas('jokers')==0,'the coop slot leaked into its own evaluation')
  t.coop_evaluating=nil;t.active=function()return false end
  assert(#SMODS.get_card_areas('jokers')==0,'the coop slot appeared outside a co-op view')
end)

test('no non-owner module reads the team slot card list directly',function()
  for _,name in ipairs({'Trinity/coop_qa.lua','Trinity/shop_supply_qa.lua','Trinity/coop_solo.lua',
    'Trinity/presentation.lua','Trinity/gameplay.lua'})do
    local f=assert(io.open(name,'r'));local body=f:read('*a');f:close()
    assert(not body:find('coop_slot.cards',1,true),name..' reads coop_slot.cards directly; use coop_slot_card/coop_slot_area')
  end
end)

test('removing the team slot cannot recurse into its cleared area',function()
  local t,G,SMODS=runtime_fixture()
  local area={cards={{ability={},config={center={key='j_trinity_coop_handshake'}},remove=function()end}}}
  area.remove=function(self)
    self.REMOVED=true;self.cards=nil
    assert(#SMODS.get_card_areas('jokers')==0,'the slot was offered back during its own removal')
  end
  t.coop_slot=area
  t.coop_remove()
  assert(t.coop_slot==nil and area.REMOVED,'the team slot was not detached before removal')
end)

local C=assert(loadfile('Trinity/coop.lua'))()
local A=assert(loadfile('Trinity/authority.lua'))()
local Sy=assert(loadfile('Trinity/synergy.lua'))()
local function setup(n,key)
  local ids={};for i=1,n do ids[i]='seat'..i end
  local s=A.new('coop-fixture',ids);A.open(s,1,1e6);s.phase='SHOPS'
  for _,p in pairs(s.players)do p.in_shop=true;p.coop_safe=true;p.money=1000 end
  s.coop.offer={key=key or 'handshake',share=50};return s,ids
end
local function vote(s,id,action)return C.vote(s,id,{round=s.round,revision=s.coop.revision,action=action},true,Sy.mail)end
local function ack(s)
  local p=s.coop.pending;if not p then return end
  local waiting={};for id,key in pairs(p.waiting)do waiting[id]=key end
  for id,key in pairs(waiting)do C.metadata(s,id,{coop_shop=true,ack_mail={key}})end
end
local function card(uid,key)return {uid=uid,save={save_fields={center='c_base',card=key or 'H_7'},ability={extra=0},base={nominal=7}}}end
local function pick(s,id,to,own)
  return C.pick(s,id,{round=s.round,revision=s.coop.revision,to=to,uid=own,expected=s.players[to].coop_hand[1].uid},true,Sy.mail)
end
test('shared purchase requires every seat and debits equal shares for 2/3/4',function()
  for n=2,4 do local s,ids=setup(n)
    for i,id in ipairs(ids)do assert(vote(s,id,'buy'));if i<n then assert(not s.coop.spent and s.players[id].money==1000)end end
    assert(s.coop.spent and s.coop.owned.key=='handshake')
    for _,p in pairs(s.players)do assert(p.money==950 and #p.mail==1 and p.mail[1].amount==-50)end
    assert(C.pending(s));ack(s);assert(not C.pending(s))
  end
end)
test('rich teammate cannot cover a missing or indebted share',function()
  local s,ids=setup(2);s.players[ids[2]].money=49;assert(vote(s,ids[1],'buy'));assert(not vote(s,ids[2],'buy'))
  assert(not s.coop.spent and s.players[ids[1]].money==1000)
  s.players[ids[2]].money=-5;assert(not vote(s,ids[2],'buy'))
end)
test('sell once refunds equally and never restores the run purchase',function()
  local s,ids=setup(3);for _,id in ipairs(ids)do assert(vote(s,id,'buy'))end;ack(s)
  for _,id in ipairs(ids)do assert(vote(s,id,'sell'))end;ack(s)
  assert(s.coop.spent and not s.coop.owned and not s.coop.offer)
  for _,id in ipairs(ids)do assert(s.players[id].money==975);assert(not vote(s,id,'buy'))end
end)
test('reroll is more expensive than every edition and never repeats the same Joker',function()
  local s,ids=setup(2);local before=s.coop.offer.key
  for _,id in ipairs(ids)do assert(vote(s,id,'reroll'))end
  assert(s.coop.offer.key~=before and not s.coop.spent and s.players[ids[1]].money==900)
  assert(C.view(s,ids[1]).reroll==150 and C.view(s,ids[1]).reroll>s.coop.offer.share)
end)
test('stale purchase packets and duplicate acknowledgements cannot double debit',function()
  local s,ids=setup(2);local rev=s.coop.revision;for _,id in ipairs(ids)do assert(vote(s,id,'buy'))end
  assert(not C.vote(s,ids[1],{round=1,revision=rev,action='buy'},true,Sy.mail));assert(s.players[ids[1]].money==950)
  local a=s.coop.pending.waiting[ids[1]];C.metadata(s,ids[1],{ack_mail={a}});C.metadata(s,ids[1],{ack_mail={a}})
  assert(s.coop.pending and s.coop.pending.waiting[ids[2]])
end)
test('disconnect cancels only uncommitted consent and retains committed delivery',function()
  local s,ids=setup(2);assert(vote(s,ids[1],'buy'));C.cancel_votes(s);assert(not s.coop.spent and not C.pending(s))
  for _,id in ipairs(ids)do assert(vote(s,id,'buy'))end;C.cancel_votes(s);assert(s.coop.pending and s.coop.spent)
end)
test('wrong phase and disconnected clients cannot purchase or reroll',function()
  local s,ids=setup(2);s.phase='BLIND_ACTIVE';assert(not vote(s,ids[1],'buy'))
  s.phase='SHOPS';assert(not C.vote(s,ids[1],{round=1,revision=1,action='buy'},false,Sy.mail))
end)
test('malformed snapshots and executable values are rejected',function()
  local c=card('a');c.save.fn=function()end;assert(not C.clean_card(c,false))
  c=card('a','Q_INVALID');assert(not C.clean_card(c,false))
  c=card('a');c.save.save_fields.center='j_trinity_coop_mania';assert(not C.clean_card(c,true))
end)
test('Trader activation and three mutually agreed swaps use one team budget',function()
  local s,ids=setup(2,'trader');s.phase='BLIND_ACTIVE';s.coop.owned={key='trader',share=50};s.coop.spent=true
  assert(C.activate(s,ids[1],{round=1},true))
  for i=1,3 do
    for j,id in ipairs(ids)do C.metadata(s,id,{coop_hand={card(id..i,j==1 and 'H_7'or 'S_9')}})end
    assert(pick(s,ids[1],ids[2],ids[1]..i));assert(s.coop.swaps==i-1)
    assert(pick(s,ids[2],ids[1],ids[2]..i));assert(s.coop.swaps==i)
    for j=1,2 do local mail=s.players[ids[j]].mail;assert(mail[#mail].swap.with==ids[3-j],'the swap does not name its partner')end;ack(s)
  end
  assert(not C.pick(s,ids[1],{round=1,to=ids[2],uid='missing'},true,Sy.mail))
end)
test('swaps are blocked during native scoring or confirmed Play',function()
  local s,ids=setup(2);s.phase='BLIND_ACTIVE';s.coop.owned={key='trader'};s.coop.revealed=1
  s.players[ids[1]].coop_hand={card('mine')};s.players[ids[2]].hand_ready='ready'
  assert(not C.pick(s,ids[1],{round=1,to=ids[2],uid='mine'},true,Sy.mail))
end)
test('native mania schedule is deterministic, later weighted, and may never activate',function()
  local counts={0,0,0,0,0}
  for i=1,10000 do local s={run='random-'..i,round=1,coop={owned={key='mania'},mania={targets={},used={}}}}
    C.enter(s,'a',4);local target=s.coop.mania.targets.a;counts[target+1]=counts[target+1]+1
    C.enter(s,'a',99);assert(s.coop.mania.targets.a==target)
  end
  assert(counts[1]>2000 and counts[1]<3000 and counts[5]>counts[4]and counts[4]>counts[3]and counts[3]>counts[2])
end)
test('mania borrows all from one partner, three each at 3 seats, two each at 4',function()
  for n=2,4 do local s,ids=setup(n);s.phase='BLIND_ACTIVE';s.coop.owned={key='mania'};s.coop.mania.targets[ids[1]]=1
    for _,p in pairs(s.players)do p.played=0;p.coop_jokers={}
      for i=1,5 do p.coop_jokers[i]={uid='joker-'..i,save={save_fields={center='j_joker'},ability={extra=4}}}end
    end
    local g={[ids[1]]={}};C.prepare(s,g);assert(#g[ids[1]].coop_borrowed==(n==2 and 5 or 6))
    g[ids[1]].coop_borrowed[1].save.ability.extra=99;assert(s.players[ids[2]].coop_jokers[1].save.ability.extra==4)
  end
end)
test('mania preserves partner Joker order even when selecting a random subset',function()
  for n=2,4 do local s,ids=setup(n);s.coop.owned={key='mania'};s.coop.mania.targets[ids[1]]=1
    for _,id in ipairs(ids)do s.players[id].coop_jokers={};for i=1,5 do s.players[id].coop_jokers[i]={uid=id..':'..i,save={save_fields={center='j_joker'},ability={extra=4}}}end end
    local grants={[ids[1]]={}};C.prepare(s,grants);local previous={}
    for _,item in ipairs(grants[ids[1]].coop_borrowed)do local owner,index=item.uid:match('^(seat%d+):(%d+)$');index=tonumber(index);assert(index>(previous[owner]or 0));previous[owner]=index end
    if n==2 then for i,item in ipairs(grants[ids[1]].coop_borrowed)do assert(item.uid==ids[2]..':'..i)end end
  end
end)

test('mania targets stay private and activation cannot repeat in the Blind',function()
  local s,ids=setup(2);s.coop.owned={key='mania'};s.coop.mania.targets[ids[1]]=1
  assert(not C.view(s,ids[1]).targets and not C.view(s,ids[2]).mania)
  s.players[ids[1]].played=1;C.result(s,ids[1],{});assert(s.coop.mania.used[ids[1]])
  local g={[ids[1]]={}};C.prepare(s,g);assert(not g[ids[1]].coop_mania)
end)
test('shared hand settles before defeat and its bonus commits exactly once',function()
  local s,ids=setup(2);s.phase='BLIND_ACTIVE';s.target=100;s.coop.owned={key='handshake'}
  for _,id in ipairs(ids)do s.players[id].hands=1;s.players[id].entered=true;assert(A.hand_ready(s,id,{run=s.run,round=1,volley=0,action=id}))end
  assert(A.release_hands(s));assert(s.coop.handshake)
  for _,id in ipairs(ids)do assert(A.score(s,id,{run=s.run,round=1,action=id,score=1,hands=0,fingerprint=string.rep('a',64),category='High Card',coop_cards={card(id)},coop_levels={Pair={chips=10,mult=2}}}))end
  assert(s.phase=='BLIND_ACTIVE'and not next(s.coop.handshake.waiting))
  assert(A.finish_team_hand(s,{score=200,category='Pair'}));assert(s.total>=202 and s.phase=='BLIND_COMPLETE')
  local total=s.total;assert(not A.finish_team_hand(s,{score=200}));assert(s.total==total)
end)
test('new Blind resets trade/mania budgets but never the run purchase',function()
  local s,ids=setup(2);s.coop.spent=true;s.coop.owned={key='trader'};s.coop.swaps=3;s.coop.revealed=1
  A.open(s,2,2000);assert(s.coop.spent and s.coop.owned.key=='trader'and s.coop.swaps==0 and not s.coop.revealed)
end)
test('withdrawal invalidates stale consent instead of replaying an old purchase',function()
  local s,ids=setup(2);local revision=s.coop.revision;assert(vote(s,ids[1],'buy'));assert(vote(s,ids[1],'cancel'))
  assert(s.coop.revision>revision and not next(s.coop.votes))
  assert(not C.vote(s,ids[1],{round=1,revision=revision,action='buy'},true,Sy.mail));assert(not s.coop.spent)
end)
test('exchange binds both exact cards and hides private snapshots from public views',function()
  local s,ids=setup(2);s.phase='BLIND_ACTIVE';s.coop.owned={key='trader'};assert(C.activate(s,ids[1],{round=1},true))
  C.metadata(s,ids[1],{coop_hand={{uid='mine'}}});C.metadata(s,ids[2],{coop_hand={{uid='nine'},{uid='two'}}})
  local rev=s.coop.revision
  assert(C.pick(s,ids[1],{round=1,revision=rev,to=ids[2],uid='mine',expected='nine',card=card('mine')},true,Sy.mail))
  assert(C.view(s,ids[2]).picks[ids[1]].card==nil)
  assert(not C.pick(s,ids[2],{round=1,revision=rev,to=ids[1],uid='two',expected='mine',card=card('two')},true,Sy.mail))
  assert(s.coop.swaps==0 and not next(s.coop.picks)and s.coop.revision>rev)
end)
test('readiness prepares a private shared job without awarding unplayed cards',function()
  local s,ids=setup(2);s.phase='BLIND_ACTIVE';s.coop.owned={key='handshake'}
  for _,id in ipairs(ids)do
    s.players[id].hands=4;s.players[id].entered=true
    local m={run=s.run,round=1,volley=0,action=id,coop_cards={card(id)},coop_levels={Pair={chips=10,mult=2}}}
    assert(A.hand_ready(s,id,m));C.ready_selection(s,id,m)
  end
  assert(A.release_hands(s));local h=s.coop.handshake
  assert(h.prepared and next(h.waiting)and s.total==0 and not C.view(s,ids[1]).hands)
  local rev=h.revision;C.result(s,ids[1],{coop_cards={card(ids[1])},coop_levels={Pair={chips=10,mult=2}}})
  assert(h.revision==rev and s.total==0)
  C.cancel_hand(s,ids[2]);assert(h.revision>rev and #h.hands[ids[2]]==0)
end)
local function joker(key,uid,edition)
  return {uid=uid,save={save_fields={center=key},facing='front',ability={set='Joker',mult=4},edition=edition}}
end
test('Handshake metadata excludes hidden identities, private hands and invalid abilities',function()
  local t,g=runtime_fixture({jokers={{key='j_hidden',uid='1'},{key='j_bull',uid='2'}}})
  t.coop.copy=C.copy
  t.coop_view=function()return {coop={owned={key='handshake'}}}end
  g.CONTROLLER={};g.GAME.current_round={};g.deck={cards={{},{}}};g.playing_cards={{},{},{}}
  local function card(id,key)
    return {facing='front',config={center={key=key}},sort_id=id,ability={set='Joker'},
      save=function()error('save hook should not run')end}
  end
  g.jokers.cards={card(1,'j_hidden'),card(2,'j_bull'),card(3,'j_trinity_jackpot'),card(4,'j_bad')}
  g.jokers.cards[1].facing='back'
  g.jokers.cards[4].ability.extra=function()end
  local m=t.metadata()
  assert(#m.jokers==1 and m.jokers[1].key=='j_bull')
  assert(#m.coop_jokers==1 and C.handshake_jokers(m.coop_jokers)[1].key=='j_bull')
  assert(m.coop_size==3 and m.coop_deck==2 and not m.coop_hand)
end)
test('Handshake takes the outside eligible Jokers once, in row order',function()
  local left= joker('j_joker','left',{foil=true,chips=1e9})
  local right=joker('j_bull','right',{polychrome=true})
  local hidden=joker('j_hidden','back');hidden.save.facing='back'
  local debuffed=joker('j_disabled','debuff');debuffed.save.debuff=true
  local team=joker('j_trinity_jackpot','team')
  local row={hidden,debuffed,left,joker('j_half','middle'),right,team,hidden}
  local choice=C.handshake_jokers(row)
  assert(#choice==2 and choice[1].key=='j_joker' and choice[2].key=='j_bull')
  assert(choice[1].edition=='foil' and choice[2].edition=='polychrome' and not choice[1].save)
  row[3],row[4]=row[4],row[3]
  assert(C.handshake_jokers(row)[1].key=='j_half')
  assert(#C.handshake_jokers({hidden,left,left,debuffed})==1)
  assert(#C.handshake_jokers({hidden,team,debuffed})==0)
  local bad=joker('j_joker','bad');bad.save.ability.extra=function()error('network function')end
  assert(#C.handshake_jokers({bad})==0)
  bad.save.ability.extra=math.huge;assert(#C.handshake_jokers({bad})==0)
  bad.save.ability.extra=0;bad.save.ability.mult=1e30;assert(#C.handshake_jokers({bad})==0)
  local huge={};for i=1,33 do huge[i]=left end;assert(#C.handshake_jokers(huge)==0)
end)
test('Handshake freezes private owner data at lock, discards canceled rows and survives retries',function()
  local s,ids=setup(4);s.phase='BLIND_ACTIVE';s.coop.owned={key='handshake'}
  for i,id in ipairs(ids)do
    local p=s.players[id];p.entered=true;p.hands=4
    local row={joker('j_joker','left'),joker('j_bull','right')}
    local m={run=s.run,round=1,volley=0,action=id,coop_cards={card(id)},metadata={
      coop_jokers=row,coop_deck=i*10,coop_size=52,coop_start=52,money=i*5,discards=2}}
    assert(A.hand_ready(s,id,m));C.ready_selection(s,id,m)
    row[1].save.ability.mult=999;m.metadata.money=1000;C.ready_selection(s,id,m)
  end
  assert(A.release_hands(s))
  local h=s.coop.handshake
  for i,id in ipairs(ids)do
    local row=h.rows[id]
    assert(row.seat==i and row.owner.money==i*5 and row.owner.deck==i*10 and row.jokers[1].values.mult==4)
  end
  assert(not C.view(s,ids[2]).rows and not A.view(s,ids[2]).players[ids[1]].coop_selection)
  C.cancel_hand(s,ids[2]);assert(not h.rows[ids[2]])
  C.result(s,ids[1],{coop_cards={card(ids[1])}})
  assert(#h.rows[ids[1]].jokers==2 and h.rows[ids[1]].owner.money==5)
end)
test('edition frequency stays rare and all four offers remain represented',function()
  local special=0;local types={handshake=0,trader=0,mania=0,all_hands=0}
  for i=1,10000 do local s={run='offer-statistic-'..i};C.new(s);types[s.coop.offer.key]=types[s.coop.offer.key]+1;if s.coop.offer.edition then special=special+1 end end
  assert(special>100 and special<280,'Unexpected edition count: '..special)
  for _,n in pairs(types)do assert(n>1900 and n<3100,'Unexpected offer count: '..n)end
end)

test('native resource animations block unanimous purchase and exchange commits',function()
  local s,ids=setup(2);s.players[ids[1]].coop_safe=false
  assert(not vote(s,ids[1],'buy')and not s.coop.spent)
  s.phase='BLIND_ACTIVE';s.coop.owned={key='trader'};s.coop.revealed=1
  for _,id in ipairs(ids)do s.players[id].coop_hand={card(id)}end
  assert(not pick(s,ids[1],ids[2],ids[1])and s.coop.swaps==0)
end)

test('status refresh cannot replace an already confirmed private exchange snapshot',function()
  local s,ids=setup(2);s.phase='BLIND_ACTIVE';s.coop.owned={key='trader'};s.coop.revealed=1
  for _,id in ipairs(ids)do C.metadata(s,id,{coop_hand={card(id)}})end
  assert(pick(s,ids[1],ids[2],ids[1]))
  C.metadata(s,ids[1],{coop_hand={{uid=ids[1]}}})
  assert(pick(s,ids[2],ids[1],ids[2])and s.coop.swaps==1)
  assert(s.players[ids[2]].mail[1].swap.incoming.save.save_fields.card=='H_7')
end)
test('a team purchase completes once a teammate\'s menu animation ends',function()
  for n=2,4 do
    local s,ids=setup(n);s.phase='SHOPS'
    for _,id in ipairs(ids)do s.players[id].money=100;s.players[id].in_shop=true;s.players[id].coop_safe=true end
    local share=s.coop.offer.share
    for i=1,n-1 do assert(vote(s,ids[i],'buy'))end
    C.metadata(s,ids[1],{coop_shop=true,coop_safe=false},Sy.mail)
    assert(vote(s,ids[n],'buy'),'the last approval was refused')
    assert(not s.coop.owned and not s.coop.pending and s.coop.votes[ids[n]],'bought during an animation')
    C.metadata(s,ids[1],{coop_shop=true,coop_safe=true},Sy.mail)
    assert(s.coop.owned and s.coop.pending and not next(s.coop.votes),'unanimous purchase stayed stuck')
    for _,id in ipairs(ids)do assert(s.players[id].money==100-share,'charged twice or not at all')end
    C.metadata(s,ids[1],{coop_shop=true,coop_safe=true},Sy.mail);assert(s.players[ids[1]].money==100-share)
  end
end)
test('New Run needs every connected seat and one refusal keeps the run',function()
  local started,native,menus,funcs=0,0,0,{}
  local t={kit={},in_run=true,me='a',run_id='old',authority={},members={a={connected=true},b={connected=true},c={connected=true}},
    active=function()return true end,is_host=function()return true end,restart_run=function()started=started+1;return true end}
  local names={'setup_run','notify_then_setup_run','start_setup_run'}
  for _,k in ipairs(names)do funcs[k]=function()native=native+1 end end
  local env=setmetatable({TRINITY=t,G={FUNCS=funcs,STATES={GAME_OVER=4},STATE=1,CONTROLLER={}}},{__index=_G})
  setfenv(assert(loadfile('Trinity/new_run.lua')),env)()
  assert(t.new_run_vote('a',true)and t.new_run_vote('b',true)and started==0)
  assert(t.new_run_vote('c',false)and not t.new_run_votes and started==0,'a refusal did not withdraw the proposal')
  t.new_run_vote('a',true);t.new_run_vote('b',true);t.members.b.connected=false
  t.new_run_vote('c',true);assert(started==0,'restarted without a disconnected seat')
  assert(not t.new_run_vote('stranger',true))
  t.members.b.connected=true;t.new_run_update();assert(started==1,'a reconnect did not complete the vote')
  t.new_run_menu=function()menus=menus+1 end
  for _,k in ipairs(names)do funcs[k]({config={}})end
  assert(native==0 and menus==3,'co-op opened the solo run setup')
  t.active=function()return false end
  for _,k in ipairs(names)do funcs[k]({config={}})end;assert(native==3)
end)

local function all_hands_runtime(hands,view_ref)
  local stub=function()end
  local sent={}
  local notices={}
  local G={jokers={cards={}},hand={cards={}},play={cards={}},consumeables={cards={}},
    FUNCS={},UIDEF={use_and_sell_buttons=stub},STATE=1,STATES={SHOP=1,SELECTING_HAND=2},
    GAME={hands=hands,round=1},sort_id=0,CARD_W=1,CARD_H=1,P_CENTERS={},P_CARDS={},
    C={CLEAR={},GREEN={},MONEY={},BLUE={},UI={TEXT_LIGHT={}}},I={MOVEABLE={}},TIMERS={REAL=0},
    CONTROLLER={locked=false},handlist={'Flush','Pair'}}
  local SMODS={get_card_areas=function()return {}end,Atlas=stub,
    Joker=function(center)G.P_CENTERS['j_trinity_'..center.key]=center end,
    calculate_context=stub,always_scores=function()return false end,
    upgrade_poker_hands=function(args)
      local list=type(args.hands)=='table'and args.hands or {args.hands}
      for _,h in ipairs(list)do
        local hand=G.GAME.hands[h]
        local amt=args.level_up or 1
        hand.chips=args.func(hand.chips,h,'chips',amt)
        hand.mult=args.func(hand.mult,h,'mult',amt)
        hand.level=hand.level+amt
      end
    end}
  local t={coop=C,me='seat1',active=function()return true end,connected=function()return true end,
    run_id='run-ah',coop_view=function()return view_ref.v end,
    metadata=function()return {}end,resource_pending=function()return false end,
    leave=stub,coop_solo_state=function()return false end,error=stub,
    request=function(kind,data)sent[#sent+1]={kind=kind,data=data}end,
    apply_mail=function()
      -- Mirror content.lua: inner apply_mail marks every mail id as processed.
      local p=view_ref.v and view_ref.v.players and view_ref.v.players['seat1']
      G.GAME.trinity_mail=G.GAME.trinity_mail or {}
      for _,m in ipairs(p and p.mail or {})do G.GAME.trinity_mail[m.id]=true end
    end,
    loc=function(k,...)return string.format(k=='coop_level_up'and '%s +%d'or k,...)end}
  local env=setmetatable({TRINITY=t,G=G,SMODS=SMODS,Card={},CardArea={},UIBox=stub,UIBox_button=stub,
    love={math={newRandomGenerator=function()return {}end},timer={getTime=function()return 0 end}},
    localize=function(k)return tostring(k)end,
    card_eval_status_text=function(_,_,_,_,_,cfg)notices[#notices+1]=cfg.message end,
    attention_text=function(cfg)notices[#notices+1]=cfg.text end,
    playing_card_joker_effects=stub,evaluate_poker_hand=stub,get_X_same=stub,
    copy_table=function(v)return v end,pseudoseed=stub,require=function(name)return require(name)end},{__index=_G})
  env.level_up_hand=function(_,hand,_,amt)
    SMODS.upgrade_poker_hands{hands=hand,level_up=amt or 1,func=function(base,h,p,n)return base+G.GAME.hands[h]['l_'..p]*n end}
  end
  local chunk=assert(loadfile('Trinity/coop_runtime.lua'));setfenv(chunk,env);chunk()
  return t,G,SMODS,env,sent,notices
end

test('team Joker tooltips use the shared All Hands In level through preview facts',function()
  local P=assert(loadfile('Trinity/preview.lua'))()
  local co={owned={key='all_hands'},all_hands_levels={Flush=14}}
  local t,G=all_hands_runtime({Flush={level=3}},{v={coop=co}})
  local f={seq=1,round=1,phase='play',hand={},play={},jokers={}}
  for i,key in ipairs(t.coop.keys)do
    local id='j_trinity_coop_'..key
    local center=assert(G.P_CENTERS[id])
    f.jokers[i]={key=id,vars=P.facts({config={center=center},facing='front'})}
  end
  local jokers=assert(P.clean(f)).jokers
  assert(#jokers==4)
  for _,j in ipairs(jokers)do
    if j.key=='j_trinity_coop_all_hands' then assert(j.vars[1]==14)
    else assert(not j.vars)end
  end
end)

test('all_hands rules 1-5: sum, propagation, Arm, buy/sell, voting and price',function()
  local s,ids=setup(3,'all_hands')
  -- Rule 5: same $50 price and unanimous vote
  C.metadata(s,ids[1],{coop_shop=true,coop_own_levels={Flush=3,Pair=1}})
  C.metadata(s,ids[2],{coop_shop=true,coop_own_levels={Flush=7,Pair=2}})
  C.metadata(s,ids[3],{coop_shop=true,coop_own_levels={Flush=2,Pair=4}})
  for i,id in ipairs(ids)do assert(vote(s,id,'buy'));if i<3 then assert(not s.coop.owned)end end
  ack(s)
  assert(s.coop.owned.key=='all_hands' and s.players[ids[1]].money==950)
  -- Rule 4: purchase does not change own levels
  assert(s.players[ids[1]].own_levels.Flush==3 and s.players[ids[2]].own_levels.Flush==7 and s.players[ids[3]].own_levels.Flush==2)
  -- Rule 1: every seat sees sum 3+7+2=12 and Pair 1+2+4=7
  local v1=C.view(s,ids[1])
  assert(v1.all_hands_levels.Flush==12 and v1.all_hands_levels.Pair==7)
  -- Rule 2: Planet on seat 1 (+1) raises every other seat by +1 -> sum rises by +3 (12 -> 15)
  assert(C.level_events(s,ids[1],{{seq=1,hand='Flush',delta=1}},Sy.mail))
  assert(s.players[ids[1]].own_levels.Flush==4 and s.players[ids[2]].own_levels.Flush==8 and s.players[ids[3]].own_levels.Flush==3)
  assert(C.view(s,ids[1]).all_hands_levels.Flush==15)
  assert(#s.players[ids[1]].mail==1) -- only the buy mail, no echo to sender
  assert(s.players[ids[2]].mail[#s.players[ids[2]].mail].kind=='coop_level' and s.players[ids[2]].mail[#s.players[ids[2]].mail].amount==1)
  assert(s.players[ids[3]].mail[#s.players[ids[3]].mail].kind=='coop_level' and s.players[ids[3]].mail[#s.players[ids[3]].mail].hand=='Flush')
  -- Duplicate event seq does nothing
  assert(C.level_events(s,ids[1],{{seq=1,hand='Flush',delta=1}},Sy.mail))
  assert(C.view(s,ids[1]).all_hands_levels.Flush==15)
  -- Rule 3: The Arm (-1) lowers only affected seat, no mail to teammates
  local m1_before,m3_before=#s.players[ids[1]].mail,#s.players[ids[3]].mail
  assert(C.level_events(s,ids[2],{{seq=1,hand='Flush',delta=-1}},Sy.mail))
  assert(s.players[ids[2]].own_levels.Flush==7 and s.players[ids[1]].own_levels.Flush==4 and s.players[ids[3]].own_levels.Flush==3)
  assert(C.view(s,ids[1]).all_hands_levels.Flush==14)
  assert(#s.players[ids[1]].mail==m1_before and #s.players[ids[3]].mail==m3_before)
  -- Rule 4: stale metadata cannot lower host sum while unacked mail is pending
  C.metadata(s,ids[2],{coop_shop=true,coop_own_levels={Flush=7}})
  assert(C.view(s,ids[1]).all_hands_levels.Flush==14)
  -- Rule 4: selling ends sum immediately; own levels keep propagated gains
  for _,id in ipairs(ids)do assert(vote(s,id,'sell'))end;ack(s)
  assert(not s.coop.owned and not C.view(s,ids[1]).all_hands_levels)
  assert(s.players[ids[1]].own_levels.Flush==4 and s.players[ids[2]].own_levels.Flush==7 and s.players[ids[3]].own_levels.Flush==3)
end)

test('all_hands validates level payloads and rejects invalid/oversized data',function()
  local s,ids=setup(2,'all_hands');s.coop.owned={key='all_hands',share=50}
  C.metadata(s,ids[1],{coop_own_levels={Flush=2,Bad=-1,Nan=0/0,Big=10001,Frac=1.5,['ctrl\nname']=3}})
  assert(s.players[ids[1]].own_levels.Flush==2 and not s.players[ids[1]].own_levels.Bad and not s.players[ids[1]].own_levels.Big)
  assert(not s.players[ids[1]].own_levels.Nan and not s.players[ids[1]].own_levels.Frac and not s.players[ids[1]].own_levels['ctrl\nname'])
  assert(not C.level_events(s,ids[1],{{seq=0,hand='Flush',delta=1},{seq=1,hand='Flush',delta=0},{seq=2,hand='Flush',delta=5000}},Sy.mail))
  assert((s.players[ids[1]].level_seq or 0)==0 and s.players[ids[1]].own_levels.Flush==2)
end)

test('all_hands runtime: formula, no loop, mid-scoring freeze, save/load, reconnect mail',function()
  local s,ids=setup(2,'all_hands');s.coop.owned={key='all_hands',share=50};s.coop.spent=true
  C.metadata(s,ids[1],{coop_own_levels={Flush=3}})
  C.metadata(s,ids[2],{coop_shop=true,coop_own_levels={Flush=7}})
  local hands={Flush={level=3,s_chips=35,l_chips=15,chips=65,s_mult=4,l_mult=2,mult=8}}
  local view_ref={v=A.view(s,ids[1])}
  local t,G,SMODS,env,sent,notices=all_hands_runtime(hands,view_ref)
  -- Upgrading before all_hands is bought must initialize own levels BEFORE the jump
  -- (regression from real 2-player QA where before.own doubled the initial boost).
  local pre_view=view_ref.v;view_ref.v={coop={}}
  env.level_up_hand(nil,'Flush',true,2)
  assert(G.GAME.hands.Flush.level==5 and G.GAME.trinity_own_levels.Flush==5,'own level double-counted pre-buy boost: '..tostring(G.GAME.trinity_own_levels.Flush))
  G.GAME.hands.Flush.level=3;G.GAME.hands.Flush.chips=65;G.GAME.hands.Flush.mult=8;G.GAME.trinity_own_levels.Flush=3
  view_ref.v=pre_view
  t.view=view_ref.v
  t.all_hands_sync()
  -- Native formula for level 10 (3+7): chips=35+15*9=170, mult=4+2*9=22
  assert(G.GAME.hands.Flush.level==10 and G.GAME.hands.Flush.chips==170 and G.GAME.hands.Flush.mult==22)
  assert(G.GAME.trinity_own_levels.Flush==3,'own level was polluted by the sum')
  -- Metadata always reports own level, never the sum
  assert(t.metadata().coop_own_levels.Flush==3)
  -- Mid-scoring freeze ignores remote level jump
  t.local_scoring=true
  view_ref.v.coop.all_hands_levels.Flush=15
  t.all_hands_sync()
  assert(G.GAME.hands.Flush.level==10,'hand level changed mid-scoring')
  t.local_scoring=false
  t.all_hands_sync()
  assert(G.GAME.hands.Flush.level==15)
  -- Local level-up updates own level and emits exactly one coop_level event
  env.level_up_hand(nil,'Flush',false,1)
  assert(G.GAME.trinity_own_levels.Flush==4 and #sent==1 and sent[1].kind=='coop_level' and sent[1].data.events[1].delta==1)
  -- Receive propagated mail from teammate (simulates reconnect too): applies once, NO re-broadcast
  local mail_id='run-ah:99'
  view_ref.v.players[ids[1]].mail={{id=mail_id,kind='coop_level',amount=1,hand='Flush',joker='coop_all_hands'}}
  view_ref.v.coop.all_hands_levels.Flush=17
  t.apply_mail();t.apply_mail()
  assert(G.GAME.trinity_own_levels.Flush==5,'mail did not apply once (got '..tostring(G.GAME.trinity_own_levels.Flush)..')')
  assert(#sent==1,'propagated mail re-triggered broadcast')
  assert(#notices==1 and notices[1]=='Flush +1','expected Flush +1 notice once')
  -- Save/load restore writes own level (5), never the effective sum (17)
  assert(t.all_hands_restore_own())
  assert(G.GAME.hands.Flush.level==5 and G.GAME.hands.Flush.chips==35+15*4 and G.GAME.hands.Flush.mult==4+2*4)
  -- Sell restores own level with propagated gains kept
  view_ref.v.coop.owned=nil;view_ref.v.coop.all_hands_levels=nil
  t.all_hands_sync()
  assert(G.GAME.hands.Flush.level==5 and not G.GAME.trinity_all_hands_applied)
end)

test('all_hands: own levels stop at 1, saves keep the sum on screen, a rejoin continues the numbering',function()
  local s,ids=setup(2,'all_hands');s.coop.owned={key='all_hands',share=50}
  C.metadata(s,ids[1],{coop_own_levels={Flush=1}});C.metadata(s,ids[2],{coop_own_levels={Flush=5}})
  assert(C.level_events(s,ids[1],{{seq=1,hand='Flush',delta=-1}},Sy.mail))
  assert(s.players[ids[1]].own_levels.Flush==1 and C.sum_levels(s).Flush==6,'The Arm took a level below 1')
  s.players[ids[1]].level_seq=9
  local view_ref={v=A.view(s,ids[1])}
  local t,G,_,env,sent=all_hands_runtime({Flush={level=1,s_chips=35,l_chips=15,chips=35,s_mult=4,l_mult=2,mult=4}},view_ref)
  t.view=view_ref.v;t.all_hands_sync();assert(G.GAME.hands.Flush.level==6)
  env.level_up_hand(nil,'Flush',true,-1)
  assert(G.GAME.trinity_own_levels.Flush==1 and #sent==0,'a level that was not lost was reported')
  t.all_hands_sync();assert(G.GAME.hands.Flush.level==6)
  env.level_up_hand(nil,'Flush',true,1)
  assert(sent[1].data.events[1].seq==10,'the host would drop this level as already known')
  t.local_scoring=true
  local saved;t.all_hands_saving(function()saved=G.GAME.hands.Flush.level end)
  assert(saved==2 and G.GAME.hands.Flush.level==7 and G.GAME.hands.Flush.chips==125 and G.GAME.trinity_all_hands_applied)
  assert(not pcall(t.all_hands_saving,function()error('disk')end) and G.GAME.hands.Flush.level==7)
  t.local_scoring=false;t.active=function()return false end
  G.GAME.trinity_own_levels=nil;env.level_up_hand(nil,'Flush',true,1)
  assert(G.GAME.trinity_own_levels==nil,'a solo run received co-op data')
end)

test('prepare_coop_atlas handles 4-column 1x and 2x atlases dynamically',function()
  local t,G,_,env=all_hands_runtime({Flush={level=1,s_chips=35,l_chips=15,chips=35,s_mult=4,l_mult=2,mult=4}},{v={coop={}}})
  local function mock_image(w,h)
    local img={w=w,h=h,pixels={}}
    function img:getWidth()return self.w end
    function img:getHeight()return self.h end
    function img:getPixel(x,y)
      if x==0 and y==0 then return 1,1,1,0 end
      return .96,.96,.96,1
    end
    function img:setPixel(x,y,r,g,b,a)self.pixels[x..':'..y]={r,g,b,a}end
    function img:clone()return mock_image(self.w,self.h)end
    function img:release()end
    return img
  end
  G.ASSET_ATLAS={Joker={name='Joker'}}
  G.asset_atli={{name='Joker',path='native.png'}}
  env.love.image={newImageData=function()return mock_image(710,95)end}
  for _,scale in ipairs({1,2})do
    local atlas={image_data=mock_image(284*scale,95*scale),image={replacePixels=function()end}}
    t.prepare_coop_atlas(atlas)
    -- 4th column (col=3) middle bottom pixel must be turned pure white (1,1,1,1)
    local px=atlas.trinity_native_data.pixels[(3*71*scale+35*scale)..':'..(88*scale)]
    assert(px and px[1]==1 and px[2]==1 and px[3]==1 and px[4]==1,'4th column was not prepared at scale '..scale)
  end
end)

test('all_hands does not break handshake metadata or level sets',function()
  local s,ids=setup(2,'handshake');s.phase='BLIND_ACTIVE';s.coop.owned={key='handshake'}
  C.metadata(s,ids[1],{coop_own_levels={Flush=3}})
  C.metadata(s,ids[2],{coop_shop=true,coop_own_levels={Flush=7}})
  assert(not C.view(s,ids[1]).all_hands_levels)
  assert(s.players[ids[1]].own_levels.Flush==3 and s.players[ids[2]].own_levels.Flush==7)
end)
end
