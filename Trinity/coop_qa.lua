-- Opt-in native, one-process QA. Ledger fixtures are not real Steam peers.
local T=TRINITY
local card
local function save(name,value)T.fs.write(T.qa.request.output..'/'..name,require('json').encode(value))end
local function check(condition,message)assert(condition,message);T.qa.checks=(T.qa.checks or 0)+1 end
local function cash_button()
  for _,box in ipairs(G.I.UIBOX or {})do local b=box:get_UIE_by_ID('cash_out_button');if b and b.config.button=='cash_out'then return b end end
end
local function comparison_hand(case)
  local faces={}
  if case=='wheel_royal'or case=='category_priority'then faces={'H_A','H_2','H_3','H_4','H_5','H_T','H_J','H_Q','H_K','H_9'}
  elseif case=='mono_flush'then for _,r in ipairs({'2','3','4','6','7','8','9','J','Q','K'})do faces[#faces+1]='H_'..r;faces[#faces+1]='H_'..r end
  elseif case=='flush_house'then for _,r in ipairs({'2','4','6','8','T'})do for _=1,4 do faces[#faces+1]='H_'..r end end
  elseif case=='two_ranks'then for _,r in ipairs({'7','Q'})do for _,s in ipairs({'H','D','S','C','H','D','S','C','H','D'})do faces[#faces+1]=s..'_'..r end end
  elseif case=='four_stones'then for _,s in ipairs({'H','D','S','C'})do for _,r in ipairs({'A','K','Q','J'})do faces[#faces+1]=s..'_'..r end end;for _=1,4 do faces[#faces+1]='H_2'end
  elseif case=='all_stones'then for _=1,20 do faces[#faces+1]='H_7'end
  elseif case=='four_fingers_ignored'then faces={'S_2','H_3','D_4','C_5'}
  elseif case=='five_kind'then faces={'S_A','H_A','D_A','C_A','S_A'}
  else
    local suits={'H','D','S','C'};local ranks={'2','3','4','5','6','7','8','9','T','J','Q','K','A'}
    local n=case:match('15')and 15 or case:match('10')and 10 or 20
    for i=1,n do faces[#faces+1]=suits[1+math.floor(T.coop.random(case,'s'..i)*4)]..'_'..ranks[1+math.floor(T.coop.random(case,'r'..i)*13)]end
  end
  local h={round=1,volley=100+T.qa.compare_case,hands={},levels={}}
  if case=='category_priority'then h.levels.Pair={chips=1e6,mult=1e6}end
  for i,front in ipairs(faces)do
    local center=(case=='all_stones'or case=='four_stones'and i>16)and 'm_stone'or nil
    if case:match('wild')then center=i%7==0 and 'm_stone'or i%4==0 and 'm_wild'or i%5==0 and 'm_glass'or i%3==0 and 'm_mult'or nil end
    if case=='lucky20'then center=i%2==0 and 'm_lucky'or 'm_glass'end
    if case=='mono_flush'then center=i%5==0 and 'm_glass'or i%3==0 and 'm_mult'or nil end
    local c=card(front,center,(case:match('wild')or case=='mono_flush')and i%6==0 and 'polychrome'or nil,(case:match('wild')or case=='mono_flush')and i%9==0 and 'Red'or nil)
    if case:match('wild')and i%6==0 then c.debuff=true end
    if case:match('wild')or case=='mono_flush'then c.ability.perma_bonus=i%4*3;c.ability.perma_mult=i%3 end
    local who='local-case-'..math.floor((i-1)/5);h.hands[who]=h.hands[who]or {};h.hands[who][#h.hands[who]+1]=T.coop_snapshot(c);c:remove()
  end
  -- Four selected cards still come from two contributors in this special case.
  if #faces<=5 then local all=h.hands['local-case-0'];h.hands['local-case-1']={table.remove(all)}end
  return h
end
function T.coop_compare_update(dt)
  local q=T.qa;if q.step==99 then return end;q.clock=q.clock+dt
  if q.clock>180 then error('Native comparison timeout at '..q.step)end
  if not q.progress_at or love.timer.getTime()-q.progress_at>1 then q.progress_at=love.timer.getTime();save('compare-progress.json',{step=q.step,case=q.compare_case,results=q.results})end
  if q.step==0 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and G.TIMERS.REAL>3 then
    G.SETTINGS.tutorial_complete=true;G.FUNCS.start_run(nil,{stake=1,seed='COOPPROOF'});q.step=1;q.clock=0
  elseif q.step==1 and G.STATE==G.STATES.BLIND_SELECT and G.blind_select and not G.CONTROLLER.locked then
    G.FUNCS.select_blind({UIBox=G.blind_select_opts.small,config={ref_table=G.P_BLINDS.bl_small}});q.step=2;q.clock=0
  elseif q.step==2 and G.STATE==G.STATES.SELECTING_HAND and not G.CONTROLLER.locked then
    for _,key in ipairs({'j_four_fingers','j_oops'})do local j=create_card('Joker',G.jokers,nil,nil,nil,nil,key,'isolation_qa');j:set_edition(nil,true,true);j:add_to_deck();G.jokers:emplace(j)end
    q.compare_cases={'wheel_royal','category_priority','mono_flush','flush_house','two_ranks','four_stones','all_stones','four_fingers_ignored','five_kind','wild20','wild15','wild10','random20','random15','lucky20'}
    q.compare_case=1;T.me='native-local-fixture';q.step=3;q.clock=0
  elseif q.step==3 then
    local h=comparison_hand(q.compare_cases[q.compare_case]);q.rng=copy_table(G.GAME.pseudorandom);q.prob=copy_table(G.GAME.probabilities);q.deck=#G.playing_cards
    local random,seed=math.random,math.randomseed
    math.random=function()error('Shared worker advanced the native global RNG')end;math.randomseed=math.random
    local ok,err=pcall(function()
      q.fast=T.coop_start_hand_job(h);q.slow=T.coop_start_hand_job(h);q.slow.exhaustive=true
      T.coop_step_hand_job(q.fast,.001);T.coop_step_hand_job(q.slow,.001)
    end)
    math.random=random;math.randomseed=seed;check(ok,tostring(err));q.sort=G.sort_id
    check(T.coop.equal(q.rng,G.GAME.pseudorandom)and T.coop.equal(q.prob,G.GAME.probabilities),'Shared construction changed the original RNG/probabilities')
    q.started=love.timer.getTime();q.step=4;q.clock=0
  elseif q.step==4 then
    if not q.fast.done then T.coop_step_hand_job(q.fast,.002)end
    if not q.slow.done then T.coop_step_hand_job(q.slow,.004)end
    if q.fast.done and q.slow.done then
      local a,b=assert(q.fast.best),assert(q.slow.best);local name=q.compare_cases[q.compare_case]
      check(a.category==b.category and a.score==b.score,'Optimized/native exhaustive mismatch for '..name..': '..a.category..' '..a.score..' / '..b.category..' '..b.score)
      if name=='four_fingers_ignored'then check(a.category=='High Card'and a.score==10,'Four Fingers leaked into the shared evaluation')end
      if name=='wheel_royal'or name=='category_priority'then check(a.category=='Straight Flush'and a.score==1208,'Native royal/wheel selection or category priority failed')end
      check(G.sort_id==q.sort and #G.playing_cards==q.deck and #G.jokers.cards==2,'Reference/optimized evaluation changed gameplay inventory')
      check(T.coop.equal(q.rng,G.GAME.pseudorandom)and T.coop.equal(q.prob,G.GAME.probabilities),'Shared evaluation changed the original RNG/probabilities')
      q.results[#q.results+1]={name=name,category=a.category,score=a.score,optimized_candidates=q.fast.tested,reference_candidates=q.slow.tested,seconds=love.timer.getTime()-q.started}
      for _,w in ipairs({q.fast,q.slow})do for _,c in ipairs(w.cards)do c:remove()end end;q.fast=nil;q.slow=nil
      q.compare_case=q.compare_case+1
      if q.compare_case>#q.compare_cases then q.step=5;q.lucky_trials=0;q.lucky_hits=0
      else q.step=3 end;q.clock=0
    end
  elseif q.step==5 then
    q.lucky_trials=q.lucky_trials+1;local h=comparison_hand('lucky20');h.volley=10000+q.lucky_trials
    local w=T.coop_start_hand_job(h)
    for i,c in ipairs(w.cards)do if c.config.center.key=='m_lucky'and w.values[i].mult>0 then q.lucky_hits=q.lucky_hits+1 end;c:remove()end
    if q.lucky_trials==50 then
      check(q.lucky_hits>=50 and q.lucky_hits<=150,'Isolated native Lucky rolls lost their seed entropy: '..q.lucky_hits)
      check(T.coop.equal(q.rng,G.GAME.pseudorandom)and T.coop.equal(q.prob,G.GAME.probabilities),'Lucky trials changed native RNG/probabilities')
      q.results[#q.results+1]={name='isolated_lucky_probability',samples=500,hits=q.lucky_hits,expected_probability=.2}
      save('native-comparison-suite.json',{ok=true,checks=q.checks,results=q.results,real_peers=0,fixture_only=true});q.step=99;T.me=nil;G.FUNCS.go_to_menu()
    end
  end
end
local function same(a,b,path)
  path=path or 'ability';if type(a)~=type(b)then return false,path end
  if type(a)~='table'then return a==b,path end
  for k,v in pairs(a)do local ok,where=same(v,b[k],path..'.'..tostring(k));if not ok then return false,where end end
  for k in pairs(b)do if a[k]==nil then return false,path..'.'..tostring(k)end end;return true
end
card=function(front,center,edition,seal)
  local c=Card(0,0,G.CARD_W,G.CARD_H,G.P_CARDS[front],G.P_CENTERS[center or 'c_base'],{bypass_discovery_center=true})
  if edition then c:set_edition({[edition]=true},true,true)end;if seal then c:set_seal(seal,true,true)end
  return c
end
local function snapshot(front,center,edition,seal)
  local c=card(front,center,edition,seal);local item=T.coop_snapshot(c);c:remove();return item
end
local function joker_snapshot(key,edition)
  local c=Card(0,0,G.CARD_W,G.CARD_H,nil,G.P_CENTERS[key],{bypass_discovery_center=true})
  if edition then c:set_edition({[edition]=true},true,true)end
  local item=T.coop_snapshot(c);c:remove()
  return item
end
local function make_job(kind)
  local hands={a={},b={}};local fronts=kind=='twenty'and {'H_7','D_7','S_7','C_7','H_7','H_7','D_7','S_7','H_7','H_7','H_A','H_K','H_Q','H_J','H_T','C_2','D_3','S_4','H_5','C_6'}or {'H_2','H_3','H_4','H_5','H_9','H_6','D_7','C_8','S_Q','S_K'}
  if kind=='five'then fronts={'H_7','H_7','H_7','H_7','H_7','D_2','C_3','S_4','D_5','S_9'}end
  for i,front in ipairs(fronts)do local who=kind=='twenty'and string.char(97+math.floor((i-1)/5))or i<=#fronts/2 and 'a'or 'b';hands[who]=hands[who]or {};hands[who][#hands[who]+1]=snapshot(front,kind=='glass'and i==6 and 'm_glass'or nil,nil,kind=='glass'and i==6 and 'Red'or nil)end
  local h={round=G.GAME.round,volley=1,hands=hands,levels={},rows={}}
  local function row(id,seat,items)
    h.rows[id]={seat=seat,jokers=T.coop.handshake_jokers(items),owner={money=seat*10,deck=seat*12,
      size=52,start=52,hands=3,discards=3}}
  end
  if kind=='editions'then
    local hidden=joker_snapshot('j_stuntman');hidden.save.facing='back'
    local debuffed=joker_snapshot('j_stuntman');debuffed.save.debuff=true
    row('a',1,{hidden,joker_snapshot('j_joker','foil'),joker_snapshot('j_stuntman'),
      joker_snapshot('j_even_steven','polychrome'),debuffed})
    row('b',2,{joker_snapshot('j_joker','holo')})
  elseif kind=='growth'then
    row('a',1,{joker_snapshot('j_lusty_joker'),joker_snapshot('j_hanging_chad')})
    row('b',2,{joker_snapshot('j_wee'),joker_snapshot('j_green_joker')})
  elseif kind=='owner'then
    row('a',1,{joker_snapshot('j_bull'),joker_snapshot('j_blue_joker')})
    row('b',2,{joker_snapshot('j_blueprint'),joker_snapshot('j_abstract')})
  elseif kind=='fault'then
    row('a',1,{joker_snapshot('j_misprint','foil')})
    row('b',2,{joker_snapshot('j_joker')})
  elseif kind=='twenty'then
    for i=1,4 do row(string.char(96+i),i,{joker_snapshot('j_banner'),joker_snapshot('j_joker')})end
  end
  local w=T.coop_start_hand_job(h);w.qa_kind=kind;return w
end
function T.coop_qa_update(dt)
  local q=T.qa;if q.step==99 then return end;q.clock=q.clock+dt
  if not q.progress_at or love.timer.getTime()-q.progress_at>1 then q.progress_at=love.timer.getTime();save('coop-progress.json',{step=q.step,case=q.coop_case,job=q.job_index,clock=q.clock,checks=q.checks,results=q.results})end
  if q.clock>90 then error('CO-OP native QA timeout at '..q.step)end
  if q.step==0 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and G.TIMERS.REAL>3 then
    if not q.sized then q.sized=true;assert(love.window.setMode(q.request.width or 1280,q.request.height or 720,{resizable=true}));return end
    G.SETTINGS.tutorial_complete=true
    G.SETTINGS.GRAPHICS.texture_scaling=q.request.texture or 2;G:set_render_settings()
    G.FUNCS.start_run(nil,{stake=1,seed=q.request.seed or 'TEAMJOKER'});q.step=1;q.clock=0
  elseif q.step==1 and G.STATE==G.STATES.BLIND_SELECT and G.blind_select and not G.CONTROLLER.locked then
    G.FUNCS.select_blind({UIBox=G.blind_select_opts.small,config={ref_table=G.P_BLINDS.bl_small}});q.step=2;q.clock=0
  elseif q.step==2 and G.STATE==G.STATES.SELECTING_HAND and not G.CONTROLLER.locked and #G.hand.cards>0 then
    check(not T.active()and not T.coop_slot,'Team Joker slot leaked into ordinary Solo')
    for _,key in ipairs(T.coop.keys)do check(G.P_CENTERS['j_trinity_coop_'..key].in_pool()==false,'Team Joker entered the ordinary card pool')end
    local atlas=G.ASSET_ATLAS.trinity_coop_jokers;T.prepare_coop_atlas(atlas)
    local data=assert(atlas.trinity_native_data,'Native card paper/frame not prepared')
    local scale=data:getHeight()/95;local cols=math.max(1,math.floor(data:getWidth()/(71*scale)+.5))
    check(cols==#T.coop.keys,'Team Joker atlas column count differs from C.keys')
    for col=0,cols-1 do
      local r,g,b,a=data:getPixel((col*71+35)*scale,88*scale)
      check(r==1 and g==1 and b==1 and a==1,'Team Joker paper differs from native pure-white stock')
      local _,_,_,corner=data:getPixel(col*71*scale,0);check(corner==0,'Team Joker frame has opaque square corners')
    end
    T.coop_native_fixture=true;T.me='native-local-fixture'
    T.view={coop={owned={key='handshake',share=50},votes={},picks={}},players={[T.me]={mail={}}}}
    local joker=create_card('Joker',G.jokers,nil,nil,nil,nil,'j_joker','coop_qa');joker:set_edition(nil,true,true);joker:add_to_deck();G.jokers:emplace(joker)
    G.GAME.blind.chips=1e100;G.GAME.current_round.hands_left=99;q.coop_case=1
    q.cases={{name='base',expected=60},{name='foil',edition='foil',expected=310},{name='holo',edition='holo',expected=180},
      {name='polychrome',edition='polychrome',expected=90},{name='mania_two',borrow=2,expected=156},{name='mania_six',borrow=6,expected=348},
      {name='stuntman',key='j_stuntman',borrow=1,expected=1310},{name='borrowed_foil',key='j_stuntman',borrow=1,sourceedition='foil',expected=1560},
      {name='blueprint_order',keys={'j_blueprint','j_joker'},borrow=2,expected=156},{name='brainstorm_first_local',keys={'j_brainstorm'},borrow=1,expected=108}}
    q.step=3;q.clock=0
  elseif q.step==3 and G.STATE==G.STATES.SELECTING_HAND and not G.CONTROLLER.locked then
    local case=q.cases[q.coop_case];T.view.coop.owned={key=case.borrow and 'mania'or 'handshake',edition=case.edition,share=50};T.coop_slot_update()
    local c=G.hand.cards[1];c:set_base(G.P_CARDS.H_7);c:set_ability(G.P_CENTERS.c_base);c:set_edition(nil,true,true);c:set_seal(nil,true,true);c.debuff=false;c.facing='front'
    G.hand:unhighlight_all();G.hand:add_to_highlighted(c)
    local borrowed={};q.sources={};q.source_before={}
    for i=1,case.borrow or 0 do
      local source=create_card('Joker',G.jokers,nil,nil,nil,nil,case.keys and case.keys[i]or case.key or 'j_joker','borrow_fixture')
      source:set_edition(case.sourceedition and {[case.sourceedition]=true}or nil,true,true)
      source.states.visible=false;source:update(0)
      q.sources[i]=source;borrowed[i]=T.coop_snapshot(source);q.source_before[i]=copy_table(source.ability)
      if case.key=='j_stuntman'then case.expected=(12+source.ability.extra.chip_mod+(case.sourceedition=='foil'and 50 or 0))*5 end
    end
    q.limit=G.jokers.config.card_limit;q.hand_limit=G.hand.config.card_limit;q.before=G.GAME.chips;q.last_native_score=nil
    T.coop_begin_native({coop_borrowed=borrowed,coop_mania=case.borrow~=nil})
    check(G.jokers.config.card_limit==q.limit and G.hand.config.card_limit==q.hand_limit,'Borrowed Jokers ran add_to_deck/changed slots')
    G.FUNCS.play_cards_from_highlighted();q.step=4;q.clock=0
  elseif q.step==4 and q.last_native_score and G.STATE==G.STATES.SELECTING_HAND and not G.CONTROLLER.locked then
    local case=q.cases[q.coop_case];local raw=q.last_native_score
    check(raw==case.expected,case.name..' score mismatch: '..tostring(raw)..' expected '..case.expected)
    check(G.GAME.chips-q.before==raw,'Native chip ledger changed')
    T.coop_finish_native();check(#G.jokers.cards==1 and G.jokers.config.card_limit==q.limit,'Temporary Jokers leaked/changed capacity')
    check(G.hand.config.card_limit==q.hand_limit,'Temporary passive removal changed hand capacity')
    for i,c in ipairs(q.sources)do local ok,where=same(c.ability,q.source_before[i]);check(ok,'Source Joker mutated: '..tostring(where));c:remove()end
    q.results[#q.results+1]={name=case.name,native_score=raw,expected=case.expected,slots=G.jokers.config.card_limit,hand_slots=G.hand.config.card_limit}
    q.coop_case=q.coop_case+1
    if q.coop_case<=#q.cases then q.step=3 else q.jobs={'straight','glass','five','editions','growth','owner','fault','twenty'};q.job_index=1;q.step=5 end;q.clock=0
  elseif q.step==5 then
    q.deck_count=#G.playing_cards;q.worker=make_job(q.jobs[q.job_index]);q.native_sort=G.sort_id
    q.job_started=love.timer.getTime();q.job_frames=0;q.max_step=0;q.step=6;q.clock=0
  elseif q.step==6 then
    local game=G.GAME;local dollars=game.dollars;local state=copy_table(game.pseudorandom)
    local original=Card.calculate_joker
    if q.worker.qa_kind=='fault'then
      Card.calculate_joker=function(self,ctx)
        if self.trinity_borrowed and self.config.center.key=='j_misprint' and ctx.joker_main then
          original(self,ctx)
          G.GAME.dollars=-100;G.GAME.pseudorandom.seed='fault'
          G.E_MANAGER:add_event(Event({func=function()error('Escaped a virtual event')end}))
          error('Intentional Handshake QA failure')
        end
        return original(self,ctx)
      end
    end
    local started=love.timer.getTime()
    local ok,done=pcall(T.coop_step_hand_job,q.worker)
    Card.calculate_joker=original
    assert(ok,done)
    q.max_step=math.max(q.max_step,love.timer.getTime()-started);q.job_frames=q.job_frames+1
    check(G.GAME==game and game.dollars==dollars and T.coop.equal(state,game.pseudorandom),'Handshake changed real game or RNG')
    if done then
      local w=q.worker;local result=assert(w.best,'No shared native hand');local level=G.GAME.hands['Straight Flush']
      if w.qa_kind=='straight'then check(result.category=='Straight Flush'and result.score==(level.chips+20)*level.mult,'Best shared straight flush mismatch')end
      if w.qa_kind=='glass'then check(result.category=='Straight Flush'and result.score==(level.chips+26)*level.mult*4,'Glass/red-seal scoring mismatch')end
      if w.qa_kind=='five'or w.qa_kind=='twenty'then check(result.category=='Flush Five','Multi-deck best hand is not native Flush Five')end
      if w.qa_kind=='editions'then
        local rows=result.jokers
        check(#rows==3 and rows[1].key=='j_joker' and rows[2].key=='j_even_steven' and rows[3].seat==2,'Unexpected Joker order')
        check(rows[1].add_chips==50 and rows[2].add_mult==12 and rows[2].xmult==1.5 and rows[3].add_mult==14,'Wrong native edition or per-card effects')
        check(result.score==(level.chips+20+50)*((level.mult+12+4)*1.5+14),'Shared edition score mismatch')
      elseif w.qa_kind=='growth'then
        check(result.score==(level.chips+20+4+24)*(level.mult+21+1),'Suit, retrigger or virtual growth mismatch')
        check(w.jokers[3].joker.values.extra.chips==0 and w.jokers[4].joker.values.mult==0,'Virtual growth escaped into the input')
      elseif w.qa_kind=='owner'then
        check(result.score==(level.chips+20+20+24)*(level.mult+24),'Bull, Blue Joker, Blueprint or Abstract used the wrong context')
      elseif w.qa_kind=='fault'then
        check(#result.jokers==1 and result.score==(level.chips+20)*(level.mult+4),'Broken Joker leaked its edition or blocked the next Joker')
      elseif w.qa_kind=='twenty'then
        check(w.pruned and w.tested<15504,'Native candidate pruning did not reduce the 20-card job')
        local base=G.GAME.hands['Flush Five']
        check(#result.jokers==8 and result.score==(base.chips+35+360)*(base.mult+16),'Eight-Joker score mismatch')
      end
      for _,c in ipairs(w.cards)do c:remove()end
      -- Snapshot production makes native factory cards; the worker itself never registers deck cards.
      check(#G.playing_cards==q.deck_count,'Shared evaluation mutated the actual deck')
      check(G.sort_id==q.native_sort,'Shared evaluation changed native card ordering')
      q.results[#q.results+1]={name='handshake_'..w.qa_kind,score=result.score,category=result.category,candidates=w.tested,frames=q.job_frames,max_step_ms=q.max_step*1000,seconds=love.timer.getTime()-q.job_started}
      q.job_index=q.job_index+1;q.worker=nil
      if q.job_index<=#q.jobs then q.step=5 else
        q.saved_view=T.view
        T.presentation_fixture=true
        T.view={show={round=result.round,volley=result.volley,before=0,participants={1,2,3,4},
          results={{score=10},{score=20},{score=30},{score=40}}},total=result.score+100,
          players=q.saved_view.players,coop={last_hand=result,owned={key='handshake',share=50},votes={},picks={}}}
        local model=T.sequence.tally(T.view,result.round,result.volley)
        T.view.presentation={round=result.round,volley=result.volley,index=5,phase='summary',summary_seconds=model.seconds}
        q.step=19
      end
      q.clock=0
    end
  elseif q.step==19 and T.tally_model()then
    local model=T.tally_model()
    local age=G.TIMERS.REAL-T.native_display.at
    if age>T.sequence.deal_seconds+#model.hand.steps*T.sequence.count_step+.5 then
      local visible=false
      for _,box in ipairs(G.I.UIBOX)do
        if box:get_UIE_by_ID('trinity_handshake_breakdown')then visible=true;break end
      end
      check(visible and model.joker_seconds<3,'Missing or slow eight-Joker breakdown')
      love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/native-handshake-jokers.png',data:encode('png'):getString())end)
      q.step=20
    end
  elseif q.step==20 and G.TIMERS.REAL-T.native_display.at>T.tally_model().count_seconds then
    T.presentation_remove();T.presentation_fixture=nil;T.view=q.saved_view
    check(not T.tally_area,'Shared cards remained on the table')
    q.step=7;q.clock=0
  elseif q.step==7 and G.STATE==G.STATES.SELECTING_HAND and not G.CONTROLLER.locked then
    q.hologram=create_card('Joker',G.jokers,nil,nil,nil,nil,'j_hologram','exchange_qa');q.hologram:set_edition(nil,true,true);q.hologram:add_to_deck();G.jokers:emplace(q.hologram);q.holo_before=q.hologram.ability.x_mult
    local outgoing=G.hand.cards[1];local outgoing_item=T.coop_snapshot(outgoing)
    local incoming=snapshot('S_9','m_glass','polychrome','Red');incoming.save.ability.perma_bonus=12
    T.view.coop.owned={key='trader',share=50};T.view.coop.revealed=true
    local entry={id='native-exchange-once',kind='coop_swap',swap={out=outgoing_item,incoming=incoming}}
    T.view.players[T.me].mail={entry};local hand_count,deck_count=#G.hand.cards,#G.playing_cards
    T.apply_mail();T.apply_mail()
    check(q.hologram.ability.x_mult==q.holo_before+q.hologram.ability.extra,'Native Hologram did not process exactly one received playing card')
    check(#G.hand.cards==hand_count and #G.playing_cards==deck_count,'Native exchange duplicated/lost a playing card')
    local found;for _,c in ipairs(G.hand.cards)do if c.ability.trinity_coop_uid==incoming.uid then found=c end end
    check(found and found.config.card_key=='S_9'and found.config.center.key=='m_glass'and found.edition.polychrome and found.seal=='Red'and found.ability.perma_bonus==12,'Native exchange lost card identity/bonuses')
    check(G.GAME.trinity_mail[entry.id],'Native exchange receipt missing')
    local open=T.preview.capture(G,100,0);local visible=false
    for _,d in ipairs(open.hand)do if d.id==found.sort_id and d.front=='S_9'then visible=true end end;check(visible,'Trader preview did not reveal the native card')
    for _,d in ipairs(T.preview.clean(open).hand)do check(d.front==nil and d.center==nil,'Non-Trader preview leaked a hand identity')end
    found.facing='back';local hidden=T.preview.capture(G,101,0)
    for _,d in ipairs(hidden.hand)do if d.id==found.sort_id then check(d.front==nil and d.center==nil,'Trader revealed a boss-concealed card')end end;found.facing='front'
    T.view.players[T.me].mail={};q.step=10;q.clock=0;q.gallery=1
    G.GAME.blind.chips=1;G.STATE=G.STATES.NEW_ROUND;G.STATE_COMPLETE=false
  elseif q.step==10 and G.round_eval and cash_button()then
    G.FUNCS.cash_out(cash_button());q.step=11;q.clock=0
  elseif q.step==11 and G.STATE==G.STATES.SHOP and G.shop and not G.CONTROLLER.locked and q.clock>1 then
    local s=T.A.new('native-ledger-fixture',{T.me,'native-remote-fixture'});T.A.open(s,G.GAME.round,1000);s.phase='SHOPS'
    for _,p in pairs(s.players)do p.in_shop=true;p.coop_safe=true;p.money=100 end;s.coop.offer={key='handshake',share=50};G.GAME.dollars=100
    q.ledger=s;T.members={[T.me]={name='Native local fixture',connected=true},['native-remote-fixture']={name='Ledger fixture (not a peer)',connected=true}}
    T.view=T.A.view(s,T.me);T.coop_slot_update();T.coop_menu();q.step=12;q.clock=0
  elseif q.step==12 and q.clock>.5 then
    love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/native-shop-offer.png',data:encode('png'):getString())end)
    q.step=13;q.clock=0
  elseif q.step==13 and q.clock>.5 then
    G.FUNCS.exit_overlay_menu();T.coop_menu_open=false
    q.campfire=create_card('Joker',G.jokers,nil,nil,nil,nil,'j_campfire','sell_qa');q.campfire:set_edition(nil,true,true);q.campfire:add_to_deck();G.jokers:emplace(q.campfire);q.campfire_before=q.campfire.ability.x_mult
    local s=q.ledger;local remote='native-remote-fixture'
    for _,id in ipairs({T.me,remote})do assert(T.coop.vote(s,id,{round=s.round,revision=s.coop.revision,action='buy'},true,T.sy.mail))end
    T.view=T.A.view(s,T.me);G.GAME.dollars=100
    local active=T.active;T.active=function()return true end
    local ok,err=pcall(function()T.apply_mail();T.apply_mail()end);T.active=active;assert(ok,err)
    check(G.GAME.dollars==50,'Shared purchase did not debit the native wallet once')
    for id,mail in pairs(copy_table(s.coop.pending.waiting))do T.coop.metadata(s,id,{coop_shop=true,ack_mail={mail}})end
    for _,id in ipairs({T.me,remote})do assert(T.coop.vote(s,id,{round=s.round,revision=s.coop.revision,action='sell'},true,T.sy.mail))end
    T.view=T.A.view(s,T.me);T.coop_slot_update();T.active=function()return true end
    ok,err=pcall(function()T.apply_mail();T.apply_mail()end);T.active=active;assert(ok,err)
    check(G.GAME.dollars==75 and s.coop.spent and not s.coop.owned,'Shared sale refund or irreversible purchase flag failed')
    check(q.campfire.ability.x_mult==q.campfire_before+q.campfire.ability.extra,'Native Campfire did not process exactly one shared sale')
    q.results[#q.results+1]={name='native_wallet_buy_sell',start=100,after_buy=50,after_sell=75,duplicate_delivery_safe=true}
    T.view.coop.pending=false;T.view.players[T.me].mail={};q.step=8;q.clock=0
  elseif q.step==8 and q.clock>.4 then
    local names=T.coop.keys;local name=names[q.gallery];T.view.coop.owned={key=name,share=50};T.coop_slot_update()
    local area=assert(T.coop_slot_area(),'Dedicated Joker slot missing')
    check(#area.cards==1 and area.T.x+area.T.w<G.ROOM.T.w,'Dedicated Joker slot out of bounds')
    q.gallery_name=name;q.step=14;q.clock=0
  elseif q.step==14 and q.clock>.5 then
    local name=q.gallery_name;local c=assert(T.coop_slot_card(),'Team Joker sprite is missing');local area=assert(T.coop_slot_area())
    check(c.states.visible and c.children.center.VT.w>0 and c.VT.x>=area.T.x-.2,'Team Joker sprite is not visible in its native slot')
    love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/native-'..name..'.png',data:encode('png'):getString())end)
    q.gallery=q.gallery+1;q.clock=0;q.step=8
    if q.gallery>#T.coop.keys then q.step=15;q.layout_index=1;q.clock=0 end
  elseif q.step==15 then
    for i=#G.jokers.cards,1,-1 do local c=G.jokers.cards[i];c:remove_from_deck();c:remove()end
    local count=({1,5,8,12})[q.layout_index]
    for _=1,count do local c=Card(0,0,G.CARD_W,G.CARD_H,nil,G.P_CENTERS.j_joker,{bypass_discovery_center=true});G.jokers:emplace(c)end
    q.layout_count=count;q.step=16;q.clock=0
  elseif q.step==16 and q.clock>.7 then
    local c=assert(T.coop_slot_card(),'Team Joker sprite is missing');local area=assert(T.coop_slot_area());local normal=assert(G.jokers.cards[1]);local count=q.layout_count
    check(math.abs(c.T.w/c.T.h-normal.T.w/normal.T.h)<.001 and c.T.w<normal.T.w,'Team Joker lost the native aspect ratio')
    check(G.jokers.config.card_limit==5 and G.jokers.config.card_count==count,'Team Joker consumed a normal slot or changed its counter')
    check(c.T.y>=G.jokers.T.y+G.jokers.T.h and c.T.x+c.T.w<=G.ROOM_ATTACH.T.w and c.T.y+c.T.h<=G.deck.T.y,'Team Joker is not in its separate place')
    check(not area.children.area_uibox and T.coop_label.config.major==c,'Separate Team UI box or incorrectly anchored COOP label')
    love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/native-row-'..count..'.png',data:encode('png'):getString())end)
    q.layout_index=q.layout_index+1
    if q.layout_index<=4 then q.step=15 else
      q.step=17
    end;q.clock=0
  elseif q.step==17 then
    for i=#G.jokers.cards,1,-1 do local c=G.jokers.cards[i];c:remove_from_deck();c:remove()end
    local c=Card(0,0,G.CARD_W,G.CARD_H,nil,G.P_CENTERS.j_joker,{bypass_discovery_center=true});c:set_edition({polychrome=true},true,true);G.jokers:emplace(c)
    T.view.coop.owned={key='mania',share=75,edition='polychrome'};T.coop_slot_update();q.step=18;q.clock=0
  elseif q.step==18 and q.clock>.7 then
    local c=assert(T.coop_slot_card(),'Team Joker sprite is missing')
    check(c.edition.polychrome and G.jokers.cards[1].edition.polychrome,'Native edition comparison is not like-for-like')
    love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/native-edition-comparison.png',data:encode('png'):getString())end)
    q.step=9;q.frames=0;q.objects=#G.I.MOVEABLE;q.clock=0
  elseif q.step==9 then
    q.frames=q.frames+1
    if q.frames>=600 then
      check(#G.I.MOVEABLE<=q.objects+2,'Native object count grows every frame')
      save('coop-native-suite.json',{ok=true,checks=q.checks,results=q.results,width=love.graphics.getWidth(),height=love.graphics.getHeight(),texture=G.SETTINGS.GRAPHICS.texture_scaling,object_start=q.objects,object_end=#G.I.MOVEABLE,frames=q.frames,real_peers=0,fixture_only=true})
      q.step=99;T.coop_native_fixture=nil;T.coop_remove();T.view=nil;T.me=nil;T.members={};G.FUNCS.go_to_menu()
    end
  end
end
