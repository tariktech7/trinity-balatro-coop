return function(test)
local P=assert(loadfile('Trinity/progression.lua'))()
test('co-op ladder unlocks each next colour per deck, capped at Gold',function()
  local p=P.new();local profile={deck_usage={}}
  for stake=1,8 do
    assert(P.limit(p,'b_red',profile)==stake)
    assert(P.record(p,{mode='classic',deck='b_red',stake=stake,seed=''},'win'..stake))
    assert(P.limit(p,'b_blue',profile)==1)
  end
  assert(P.limit(p,'b_red',profile)==8 and P.valid(p))
end)
test('native solo unlocks are read without mutating them; co-op wins fill lower stakes',function()
  local p=P.new();local native={deck_usage={b_blue={wins={[3]=2}}}}
  assert(P.limit(p,'b_blue',native)==4 and P.limit(p,'b_red',native)==1)
  assert(P.record(p,{mode='trinity',deck='b_red',stake=6},'guest-on-host-deck'))
  assert(p.decks.b_red[1]==1 and p.decks.b_red[5]==1 and P.limit(p,'b_red',native)==7)
  assert(native.deck_usage.b_red==nil and native.deck_usage.b_blue.wins[3]==2 and native.deck_usage.b_blue.wins[2]==nil)
end)
test('seeded, Quick and malformed wins cannot advance; recovery replay is idempotent',function()
  local p=P.new()
  for _,o in ipairs({{mode='quick',deck='b_red',stake=1},{mode='classic',deck='b_red',stake=1,seed='REPEAT'},
    {mode='classic',deck='b_red',stake=9},{mode='classic',deck='b_red',stake=1.5}}) do assert(not P.record(p,o,'invalid')) end
  for _,mode in ipairs({'classic','trinity','hardcore','endless'}) do assert(P.record(p,{mode=mode,deck='b_red',stake=1},mode)) end
  assert(not P.record(p,{mode='classic',deck='b_red',stake=1},'classic') and p.decks.b_red[1]==4)
end)
test('native deck win, stake and discovery unlock conditions work in co-op',function()
  local p=P.new();local native={deck_usage={}}
  local magic={unlock_condition={type='win_deck',deck='b_red'}}
  local plasma={unlock_condition={type='win_stake',stake=5}}
  assert(not P.deck_available(p,magic,native))
  P.record(p,{mode='classic',deck='b_red',stake=5},'win')
  assert(P.deck_available(p,magic,native) and P.deck_available(p,plasma,native))
  assert(not P.deck_available(p,{mod={},unlocked=true},native))
  local blue={unlock_condition={type='discover_amount',amount=2}}
  local centers={j_one={set='Joker',discovered=true},c_one={set='Tarot',consumeable=true},j_mod={set='Joker',discovered=true,mod={}}}
  assert(not P.deck_available(p,blue,native,centers));p.discoveries.c_one=true
  assert(P.deck_available(p,blue,native,centers))
end)
test('a rated win reaches the normal profile exactly once, earlier wins are filled in',function()
  local centers={b_red={order=1},b_blue={order=2},j_joker={order=1},j_trinity_maestro={order=2,mod={}}}
  local p=P.new();p.decks.b_blue={[1]=2}
  assert(P.record(p,{mode='classic',deck='b_red',stake=3},'run',{'j_joker','j_trinity_maestro','j_gone'}) and P.valid(p))
  local native={deck_usage={},joker_usage={},career_stats={c_wins=4},stake=1};local pending=p.pending
  assert(P.transfer(p,native,centers) and not p.pending and P.valid(p))
  local red=native.deck_usage.b_red.wins;assert(red[1]==1 and red[2]==1 and red[3]==1 and native.deck_usage.b_blue.wins[1]==2)
  assert(native.joker_usage.j_joker.wins[3]==1 and not native.joker_usage.j_trinity_maestro and native.career_stats.c_wins==5 and native.stake==4)
  p.pending=pending;P.transfer(p,native,centers);assert(red[3]==1 and native.career_stats.c_wins==5,'crash replay counted twice')
  assert(not P.transfer(p,native,centers))
  p.pending={{run='x',deck='b_red',stake=9,jokers={}}};assert(not P.valid(p))
end)
test('buttons answered by co-op stay clickable and Play toggles into Withdraw',function()
  local requests={}
  local t={in_run=true,host='host',me='me',action_serial=0,members={me={}},connected=function()return true end,resource_pending=function()return false end,
    request=function(kind)requests[#requests+1]=kind end,loc=function(k)return k end,message=function(m)return m end,is_host=function()return false end,error=function(m)error(m)end,
    flow=assert(loadfile('Trinity/flow.lua'))(),recovery=assert(loadfile('Trinity/recovery.lua'))(),view={phase='BLIND_ACTIVE',volley=0,hand_barrier={active=false},players={me={}}}}
  local env=setmetatable({TRINITY=t,Game={},Card={},CardArea={},Blind={},localize=function()return 'Play Hand' end},{__index=_G})
  env.require=function(name)if name=='json'then return {}else return require(name)end end
  local hand={};local card={sort_id=7,area=hand};hand.highlighted={card}
  env.G={STAGE=1,STAGES={RUN=1},STATE=5,STATES={SELECTING_HAND=5,BLIND_SELECT=3},TIMERS={REAL=10},hand=hand,C={ORANGE='o',UI={BACKGROUND_INACTIVE='i'}},
    CONTROLLER={locked=false},GAME={round=1,current_round={hands_left=4}},FUNCS={play_cards_from_highlighted=function()end,discard_cards_from_highlighted=function()end,
    can_play=function(e)e.config.button='play_cards_from_highlighted'end,can_discard=function(e)e.config.button='d'end,select_blind=function()end,skip_blind=function()end,
    get_poker_hand_info=function()return 'High Card' end}}
  setfenv(assert(loadfile('Trinity/gameplay.lua')),env)()
  local label={config={text='Play Hand'}};local e={config={},children={{children={label}}}}
  local F=env.G.FUNCS
  t.view.players.me.entered=true;t.view.players.peer={entered=false};t.view.hand_barrier.entered=false
  for i=1,3 do
    F.can_play(e);assert(e.config.button=='play_cards_from_highlighted','a late teammate must not disable Play')
    e.disable_button=true;F.play_cards_from_highlighted(e);assert(not e.disable_button and t.pending_action.plan.category=='High Card')
    F.can_play(e);assert(e.config.button=='trinity_unready_hand' and t.play_label.text=='hand_unready')
    e.disable_button=true;F.trinity_unready_hand(e);assert(not e.disable_button and not t.pending_action.withdraw,'double click undid the ready')
    local d={config={},disable_button=true};F.can_discard(d);assert(d.config.button==nil);F.discard_cards_from_highlighted(d);assert(not d.disable_button)
    env.G.TIMERS.REAL=env.G.TIMERS.REAL+1;F.trinity_unready_hand(e);assert(t.pending_action.withdraw)
    t.pending_action=nil
  end
  t.pending_action={stage='begin'};t.view.hand_barrier.active=true;F.can_play(e);assert(e.config.button==nil,'Withdraw offered after release')
  t.pending_action=nil;env.G.STATE=3
  env.G.GAME.blind_on_deck='Small';env.G.GAME.round_resets={blind_choices={Small='a',Big='b',Boss='c'},blind_tags={}}
  t.view.plan={key='1:Small',signature='s'}
  for _,name in ipairs({'select_blind','skip_blind','select_blind'})do local b={disable_button=true};F[name](b);assert(not b.disable_button)end
  assert(#requests==3 and t.blind_intent.action=='select')
  -- An older ballot of the own seat must not swallow the changed choice.
  t.visual={seats=function()return {'me'}end};t.view.ballot_key='1:Small';t.view.ballot_signature='s'
  t.view.ballots={{seat=1,action='skip'}};t.update_blind_intent();assert(t.blind_intent)
  t.view.ballots={{seat=1,action='select'}};t.update_blind_intent();assert(not t.blind_intent)
  -- Four Boss Tags reroll one after another. A tap made meanwhile is sent afterwards.
  local before=#requests;t.view.reroll={owner='mate'};t.view.ballots={}
  F.select_blind({});t.update_blind_intent();env.G.TIMERS.REAL=env.G.TIMERS.REAL+9;t.update_blind_intent()
  assert(t.blind_intent and #requests==before,'a tap during a Boss reroll was lost')
  t.view.reroll=nil;t.view.plan={key='1:Small',signature='s2'};t.view.ballot_signature='s2';t.update_blind_intent()
  assert(#requests==before+1 and requests[#requests]=='choice'and t.blind_choice_status:find('registered',1,true))
  t.view.ballots={{seat=1,action='select'}};t.update_blind_intent();assert(not t.blind_intent and t.blind_choice_status)
  -- The next reroll withdraws every vote, so the panel must ask again.
  -- A guest still holds the decision of the previous Blind at that point.
  t.choice={key='0:Boss'}
  t.view.ballots={};t.update_blind_intent();assert(not t.blind_choice_status,'the panel still says registered')
end)
test('progress validation rejects corrupted and nonfinite wins',function()
  local p=P.new();assert(P.valid(p));p.decks.b_red={[1]=math.huge};assert(not P.valid(p))
  p.decks.b_red={[1]=0/0};assert(not P.valid(p));p.decks={};p.runs.x=12;assert(not P.valid(p))
end)
test('only a canonical completed Ante-eight Boss records local co-op progress',function()
  local oldT,oldG,oldLove,oldDiscover=TRINITY,G,love,discover_card
  local writes=0;local active=true
  local t={progression=P,STEAMNET={my_id=function()return 'local' end},digest=function()return 'digest' end,
    fs={createDirectory=function()return true end,getInfo=function()return nil end},
    storage={load=function()return nil end,write=function()writes=writes+1;return true end},
    options={mode='classic',deck='b_red',stake=1,seed=''},run_id='won',active=function()return active end,error=function(e)error(e)end}
  TRINITY=t;G={SETTINGS={profile=1},PROFILES={{deck_usage={}}},GAME={round=24,blind_on_deck='Boss',round_resets={ante=8}}}
  love={filesystem={getSaveDirectory=function()return 'fixture' end}};discover_card=function()end
  assert(loadfile('Trinity/run_progress.lua'))()
  t.view={round=24,ante=8,phase='BLIND_ACTIVE'};t.record_coop_win();assert(writes==0)
  t.view.phase='DEFEAT';t.record_coop_win();assert(writes==0)
  t.view.phase='BLIND_COMPLETE';G.GAME.blind_on_deck='Small';t.record_coop_win();assert(writes==0)
  G.GAME.blind_on_deck='Boss';G.GAME.round_resets.ante=7;t.record_coop_win();assert(writes==0)
  G.GAME.round_resets.ante=8;active=false;t.record_coop_win();assert(writes==0)
  active=true;t.record_coop_win();t.record_coop_win();assert(writes==1 and t.coop_stake_limit('b_red')==2)
  t.run_id='shop-race';t.view.phase='SHOPS';t.view.cleared_round=24;t.record_coop_win();assert(writes==2)
  t.run_id='stale-round';t.view.round=25;G.GAME.round=25;t.record_coop_win();assert(writes==2)
  assert(G.PROFILES[1].deck_usage.b_red==nil)
  TRINITY=oldT;G=oldG;love=oldLove;discover_card=oldDiscover
end)
test('a rated co-op win and its unlocks reach the Solo profile in a form Solo can read',function()
  local names={'TRINITY','G','love','discover_card','unlock_card','convert_save_data','check_for_unlock','set_challenge_unlock','set_discover_tallies','set_profile_progress'}
  local saved={};for _,k in ipairs(names)do saved[k]=_G[k]end
  local nothing=function()end
  local active,converted=true,0
  local t={progression=P,STEAMNET={my_id=function()return 'local' end},digest=function()return 'digest' end,
    fs={createDirectory=function()return true end,getInfo=function()return nil end},
    storage={load=function()return nil end,write=function()return true end},
    options={mode='classic',deck='b_blue',stake=1,seed=''},run_id='won',in_run=true,active=function()return active end,error=function(e)error(e)end}
  TRINITY=t
  G={SETTINGS={profile=1},PROFILES={{deck_usage={},joker_usage={}}},GAME={round=24,blind_on_deck='Boss',round_resets={ante=8}},STAGE=1,STAGES={MAIN_MENU=1},
    MAIN_MENU_UI={},P_BLINDS={},P_TAGS={},P_CENTERS={b_blue={key='b_blue',order=2,unlocked=true},j_locked={key='j_locked',unlocked=false},j_mod={key='j_mod',unlocked=false,mod={}}},
    FILE_HANDLER={},save_progress=nothing,save_settings=nothing}
  love={filesystem={getSaveDirectory=function()return 'fixture' end}};discover_card=nothing
  -- Balatro ignores unlocks while a seeded run is active.
  unlock_card=function(c)if not active then c.unlocked=true end end
  convert_save_data=function(profile)converted=converted+1;for _,v in pairs(profile.deck_usage)do v.wins_by_key={stake_white=v.wins[1]}end end
  check_for_unlock,set_challenge_unlock,set_discover_tallies,set_profile_progress=nothing,nothing,nothing,nothing
  assert(loadfile('Trinity/run_progress.lua'))()
  t.view={round=24,ante=8,phase='BLIND_COMPLETE'};t.record_coop_win()
  unlock_card(G.P_CENTERS.j_locked);unlock_card(G.P_CENTERS.j_mod)
  assert(not G.P_CENTERS.j_locked.unlocked and t.progress.unlocks.j_locked and not t.progress.unlocks.j_mod)
  assert(P.valid(t.progress))
  t.transfer_coop_progress();assert(converted==0,'transferred into the scratch profile of a run')
  active=false;t.in_run=false;t.transfer_coop_progress()
  assert(G.PROFILES[1].deck_usage.b_blue.wins_by_key.stake_white==1,'the New Run screen cannot see the win')
  assert(G.P_CENTERS.j_locked.unlocked and not G.P_CENTERS.j_mod.unlocked)
  t.options.seed='CUSTOM';active=true;G.P_CENTERS.j_other={key='j_other',unlocked=false};unlock_card(G.P_CENTERS.j_other)
  assert(not t.progress.unlocks.j_other,'an unrated run unlocked a card')
  for _,k in ipairs(names)do _G[k]=saved[k]end
end)
test('canonical clear receipt survives shop readiness but not the next Blind',function()
  local A=assert(loadfile('Trinity/authority.lua'))();local s=A.new('run',{'one','two'})
  A.open(s,24,100,8,'bl_final_bell');A.enter(s,'one',24,4,100);A.enter(s,'two',24,4,100)
  assert(A.begin(s,'one',{run='run',round=24,action='finish'}))
  assert(A.score(s,'one',{run='run',round=24,action='finish',score=100,hands=3,fingerprint=string.rep('a',64),category='Pair'}))
  s.phase='SHOPS';assert(A.view(s).cleared_round==24)
  A.open(s,25,1000,9,'bl_small');assert(A.view(s).cleared_round~=25)
end)
test('shop exit schedules native removal once across delayed frames and button reentry',function()
  local env=setmetatable({},{__index=_G});local queue={};local exits=0
  local t={in_run=true,host='host',me='self',shop_go=1,view={players={self={ready=true}}},
    connected=function()return true end,resource_pending=function()return false end,request=function()end}
  env.TRINITY=t;env.require=function()return {}end
  env.G={STAGE=1,STAGES={RUN=1},STATE=2,STATES={SHOP=2,BLIND_SELECT=3},GAME={round=1},CONTROLLER={locked=false},
    shop={},SHOP_SIGN={},FUNCS={toggle_shop=function()
      exits=exits+1
      queue[#queue+1]=function()assert(env.G.shop and env.G.SHOP_SIGN);env.G.shop.moving=true end
      queue[#queue+1]=function()assert(env.G.shop and env.G.SHOP_SIGN);env.G.shop=nil;env.G.SHOP_SIGN=nil;env.G.STATE=3 end
    end}}
  env.Game={};env.Card={};env.CardArea={};env.Blind={}
  setfenv(assert(loadfile('Trinity/gameplay.lua')),env)()
  for _=1,100 do t.update_shop_exit();env.G.FUNCS.toggle_shop()end
  assert(exits==1 and #queue==2 and t.leaving_shop)
  for _,event in ipairs(queue)do event()end
  t.update_shop_exit();assert(not t.leaving_shop and exits==1)
  env.G.STATE=2;env.G.GAME.round=2;env.G.shop={};env.G.SHOP_SIGN={}
  t.update_shop_exit();assert(exits==1)
  t.shop_go=2;env.G.CONTROLLER.locked=true;t.update_shop_exit();assert(exits==1)
  env.G.CONTROLLER.locked=false;t.update_shop_exit();assert(exits==2)
  t.in_run=false;env.G.FUNCS.toggle_shop();assert(exits==3,'Solo still delegates directly')
end)
test('gameplay hook scales preview and native Blind once and leaves Solo unchanged',function()
  local env=setmetatable({},{__index=_G});local t={in_run=true,host='host',members={},options={mode='classic'},
    scaling=assert(loadfile('Trinity/scaling.lua'))(),is_host=function()return false end}
  env.TRINITY=t;env.require=function(name)if name=='json' then return {} end;return require(name)end
  env.G={STAGE=1,STAGES={RUN=1},FUNCS={},GAME={round=1,round_resets={ante=1},starting_params={ante_scaling=1}}}
  env.Game={};env.Card={};env.CardArea={};env.Blind={}
  env.get_blind_amount=function(ante)return ({300,800,2000,5000,11000,20000,35000,50000})[ante]end
  local native=env.get_blind_amount
  env.Blind.set_blind=function(self)
    self.chips=env.get_blind_amount(env.G.GAME.round_resets.ante)*self.mult*env.G.GAME.starting_params.ante_scaling
  end
  setfenv(assert(loadfile('Trinity/gameplay.lua')),env)()
  t.flow=assert(loadfile('Trinity/flow.lua'))();t.recovery=assert(loadfile('Trinity/recovery.lua'))();t.view={plan={ante=1,key='0:Small'}}
  t.update_blind_plan()
  for n=2,4 do
    t.members={};for i=1,n do t.members[tostring(i)]={connected=i~=n} end
    for _,ante in ipairs({1,4,8}) do for _,boss in ipairs({1,2,4,6}) do for _,deck in ipairs({1,2}) do
      env.G.GAME.round_resets.ante=ante;env.G.GAME.starting_params.ante_scaling=deck
      local expected=t.scaling.amount(native(ante),n,ante,'classic')
      assert(env.get_blind_amount(ante)==expected)
      local blind={mult=boss};env.Blind.set_blind(blind,{key='fixture'},false)
      assert(blind.chips==expected*boss*deck and t.native_target==blind.chips)
    end end end
  end
  t.in_run=false;assert(env.get_blind_amount(8)==native(8))
end)
test('every seat count shows whole targets that match the scaling factor',function()
  local C=assert(loadfile('Trinity/scaling.lua'))()
  assert(C.amount(800,4,2,'classic')*1.5==5520,'four players saw 5518.5 in Ante 2')
  for n=2,4 do for _,mode in ipairs({'classic','hardcore'})do for _,native in ipairs({300,800,900,2000,2600,5000,8000,11000,20000,35000,50000,110000})do
    local amount=C.amount(native,n,1,mode)
    assert(amount%2==0 and math.abs(amount-native*C.factor(n,1,mode))<=1.001)
  end end end
end)
test('exhausted native clients resume deferred round exit once after the shared summary',function()
  local t={in_run=true,host='host',connected=function()return true end,view={round=1,total=50,phase='BLIND_COMPLETE',presentation={phase='summary'}}}
  local env=setmetatable({TRINITY=t,Game={},Card={},CardArea={},Blind={}}, {__index=_G})
  env.G={STAGE=1,STAGES={RUN=1},STATE=9,STATE_COMPLETE=true,STATES={NEW_ROUND=9},FUNCS={},GAME={round=1,chips=0},CONTROLLER={locked=false}}
  env.require=function(name)if name=='json'then return {}else return require(name)end end
  setfenv(assert(loadfile('Trinity/gameplay.lua')),env)()
  t.resume_round_exit();assert(env.G.STATE_COMPLETE)
  t.view.presentation=nil;t.resume_round_exit();assert(not env.G.STATE_COMPLETE and env.G.GAME.chips==50)
  for i=1,100 do env.G.STATE_COMPLETE=true;t.resume_round_exit();assert(env.G.STATE_COMPLETE)end
  env.G.GAME.round=2;t.view.round=2;t.view.phase='BLIND_ACTIVE';t.resume_round_exit();assert(env.G.STATE_COMPLETE)
  t.view.phase='DEFEAT';t.resume_round_exit();assert(not env.G.STATE_COMPLETE)
end)

test('native refill waits for the shared summary and skips draws after a clear',function()
  local t={in_run=true,host='host',view={round=1,total=50,phase='BLIND_ACTIVE',presentation={phase='summary'}}}
  local draws=0
  local env=setmetatable({TRINITY=t,Game={update_draw_to_hand=function()draws=draws+1 end},Card={},CardArea={},Blind={}}, {__index=_G})
  env.G={STAGE=1,STAGES={RUN=1},STATE=8,STATES={DRAW_TO_HAND=8,NEW_ROUND=9},FUNCS={},GAME={round=1,chips=0}}
  env.require=function()return {}end
  setfenv(assert(loadfile('Trinity/gameplay.lua')),env)()
  env.Game:update_draw_to_hand(0);assert(draws==0)
  t.view.presentation=nil;t.pending_action={stage='score'}
  env.Game:update_draw_to_hand(0);assert(draws==0)
  t.pending_action=nil;env.Game:update_draw_to_hand(0);assert(draws==1)
  t.view.phase='BLIND_COMPLETE';env.Game:update_draw_to_hand(0)
  assert(draws==1 and env.G.STATE==9 and env.G.GAME.chips==50)
end)

test('a cleared selection comes back complete although Cerulean Bell keeps one card',function()
  local t={in_run=true,host='host',me='p1',options={}}
  local area={}
  local env=setmetatable({TRINITY=t,Game={},Card={},CardArea=area,Blind={}}, {__index=_G})
  -- Balatro's own rules: a forced card stays selected and nothing checks for doubles.
  function area:unhighlight_all()
    for i=#self.highlighted,1,-1 do if not self.highlighted[i].forced then table.remove(self.highlighted,i)end end
  end
  function area:add_to_highlighted(c)self.highlighted[#self.highlighted+1]=c end
  env.G={STAGE=1,STAGES={RUN=1},STATE=1,STATES={},GAME={round=3},FUNCS={}}
  env.require=function()return {}end
  setfenv(assert(loadfile('Trinity/gameplay.lua')),env)()
  local cards={};for i=1,8 do cards[i]={sort_id=i,forced=i==2}end
  env.G.hand=setmetatable({cards=cards,highlighted={cards[2]}},{__index=area})
  local function picked()
    local seen,n={},0;for _,c in ipairs(env.G.hand.highlighted)do assert(not seen[c.sort_id],'a card was picked twice');seen[c.sort_id]=true;n=n+1 end
    return n,seen
  end
  local ok=t.select_reserved({1,2,5});local n,seen=picked()
  assert(ok and n==3 and seen[1]and seen[2]and seen[5],'the reserved hand was thrown away')
  assert(t.select_reserved({1,2,5})and picked()==3)
  env.G.hand.highlighted={};cards[2].forced=nil
  assert(t.select_reserved({1,2,5})and picked()==3)
  assert(not t.select_reserved({1,99}),'a card that is gone has to be reported')
end)
test('a pack still closes when a teammate drops out while its card is taken',function()
  local online=true
  local t={in_run=true,host='host',me='p1',options={},connected=function()return online end,resource_pending=function()return false end}
  local env=setmetatable({TRINITY=t,Game={},Card={},CardArea={},Blind={}}, {__index=_G})
  local closed,skipped=0,0
  env.G={STAGE=1,STAGES={RUN=1},STATE=1,STATES={SHOP=2},GAME={round=3},FUNCS={end_consumeable=function()closed=closed+1 end}}
  env.G.FUNCS.skip_booster=function(e)skipped=skipped+1;env.G.FUNCS.end_consumeable(e)end
  env.require=function()return {}end
  setfenv(assert(loadfile('Trinity/gameplay.lua')),env)()
  -- Balatro closes the pack once, by itself, after the taken card has played out.
  online=false;env.G.FUNCS.end_consumeable(nil,1)
  assert(closed==1,'the pack stayed off screen for good')
  env.G.FUNCS.skip_booster({});assert(skipped==0 and closed==1,'Skip has to wait for the missing player')
  online=true;env.G.FUNCS.skip_booster({});assert(skipped==1 and closed==2)
end)

test('shop rolls isolate player streams by default and share them with the host setting',function()
  local t={in_run=true,host='host',me='p1',options={}}
  local env=setmetatable({TRINITY=t,Game={},Card={},CardArea={},Blind={}}, {__index=_G})
  env.G={STAGE=1,STAGES={RUN=1},FUNCS={},shop_jokers={},GAME={round=3}}
  env.require=function()return {}end
  env.pseudoseed=function(key)return key end
  env.create_card_for_shop=function()return env.pseudoseed('native_stock')end
  env.get_pack=function()return env.pseudoseed('native_pack')end
  env.SMODS={get_next_vouchers=function()return env.pseudoseed('native_voucher')end}
  setfenv(assert(loadfile('Trinity/gameplay.lua')),env)()
  local function stock()return env.create_card_for_shop(env.G.shop_jokers)end
  local first=stock();t.me='p2';assert(stock()~=first)
  t.options.shop_mode='shared';local shared=stock();t.me='p1';assert(stock()==shared)
  assert(env.get_pack('shop_pack'):find('shared',1,true))
  assert(env.SMODS.get_next_vouchers():find('shared',1,true))
  assert(env.get_pack('tag_pack')=='native_pack' and env.pseudoseed('deck')=='deck')
  t.in_run=false;assert(stock()=='native_stock')
end)

end
