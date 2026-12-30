-- A whole co-op run with two to four real game processes over the LAN loopback.
-- Every seat plays, buys and opens packs through the native functions, counts its
-- hands again on its own and compares the result with Balatro and the shared ledger.
-- Test help: hand levels rise with the Ante and team Jokers are handed out, so a
-- bot survives to the end. Loopback on one PC, not proof for Steam or balance.
local T=TRINITY
local json=require('json')
local function R()return T.qa.request end
local Q
local function shot(name)
  love.graphics.captureScreenshot(function(data)T.fs.write(R().output..'/'..name..'.png',data:encode('png'):getString())end)
end
local function append(name,value)
  local f=assert(io.open(R().shared..'/'..name..'-'..R().seat..'.jsonl','ab'));f:write(json.encode(value)..'\n');f:close()
end
local function read(name)
  local f=io.open(R().shared..'/'..name,'rb');if not f then return end
  local s=f:read('*a');f:close();return s~=''and s or nil
end
local function problem(kind,detail)
  Q.problems[kind]=(Q.problems[kind]or 0)+1
  if Q.problems[kind]<=5 then
    append('problems',{kind=kind,detail=tostring(detail),ante=G.GAME.round_resets and G.GAME.round_resets.ante,round=G.GAME.round,state=G.STATE,at=G.TIMERS.REAL})
    if Q.problems[kind]==1 then shot('problem-'..kind)end
  end
end
local function near(a,b)return type(a)=='number'and type(b)=='number'and math.abs(a-b)<=math.max(1,math.abs(b)*1e-9)end
local function me()return T.view and T.view.players and T.view.players[T.me]end
local function pure()return R().seat<=2 end

-- Independent count. It knows plain cards only and says nothing about the rest.
local rank_chips={['2']=2,['3']=3,['4']=4,['5']=5,['6']=6,['7']=7,['8']=8,['9']=9,T=10,J=10,Q=10,K=10,A=11}
local rank_order={['2']=2,['3']=3,['4']=4,['5']=5,['6']=6,['7']=7,['8']=8,['9']=9,T=10,J=11,Q=12,K=13,A=14}
local function classify(cards)
  local by,suits,order={},{},{}
  for i,c in ipairs(cards)do
    by[c.rank]=by[c.rank]or {};table.insert(by[c.rank],i);suits[c.suit]=(suits[c.suit]or 0)+1
  end
  for r,list in pairs(by)do order[#order+1]={rank=r,n=#list,list=list}end
  table.sort(order,function(a,b)if a.n~=b.n then return a.n>b.n end;return rank_order[a.rank]>rank_order[b.rank]end)
  local all={};for i=1,#cards do all[i]=i end
  local flush=#cards==5 and next(suits)and suits[cards[1].suit]==5
  local straight=false
  if #cards==5 and #order==5 then
    local v={};for _,o in ipairs(order)do v[#v+1]=rank_order[o.rank]end;table.sort(v)
    straight=v[5]-v[1]==4 or v[5]==14 and v[4]==5
  end
  local function take(n)local out={};for i=1,n do for _,x in ipairs(order[i].list)do out[#out+1]=x end end;return out end
  local a,b=order[1].n,order[2]and order[2].n or 0
  if a==5 then return flush and 'Flush Five'or 'Five of a Kind',all end
  if a==3 and b==2 then return flush and 'Flush House'or 'Full House',all end
  if flush and straight then return 'Straight Flush',all end
  if a==4 then return 'Four of a Kind',take(1)end
  if flush then return 'Flush',all end
  if straight then return 'Straight',all end
  if a==3 then return 'Three of a Kind',take(1)end
  if a==2 and b==2 then return 'Two Pair',take(2)end
  if a==2 then return 'Pair',take(1)end
  return 'High Card',{order[1].list[1]}
end
local function expected(h)
  if h.skip then return nil,h.skip end
  local category,scoring=classify(h.cards)
  local level=h.levels[category];local chips,mult=level.chips,level.mult
  for _,i in ipairs(scoring)do chips=chips+rank_chips[h.cards[i].rank]end
  chips=chips+(h.mods.chips or 0);mult=mult+(h.mods.mult or 0)
  -- The team's Joker multipliers resolve before the first Chain (including House Edge).
  mult=mult*(h.mods.xmult or 1)
  local chain=h.mods.chain or {}
  for i=#chain,1,-1 do
    if chain[i].xmult then mult=mult*chain[i].xmult end
    if chain[i].mult then mult=mult+chain[i].mult end
  end
  return math.floor(chips*mult),category
end
local function capture()
  local h={cards={},levels={},mods=copy_table(T.native_mods or {}),jokers={}}
  local boss=G.GAME.blind and G.GAME.blind.boss and not G.GAME.blind.disabled
  if boss then h.skip='boss '..tostring(G.GAME.blind.config.blind.key)end
  for _,c in ipairs(G.hand.highlighted)do
    local base=c.config.card_key
    h.cards[#h.cards+1]={suit=base:sub(1,1),rank=base:sub(3)}
    if c.config.center.key~='c_base'or c.edition or c.seal or c.debuff or(c.ability.perma_bonus or 0)~=0 then h.skip=h.skip or 'special card'end
  end
  for _,c in ipairs(G.hand.cards)do if not c.highlighted and(c.config.center.key~='c_base'or c.seal)then h.skip=h.skip or 'special card held'end end
  for _,c in ipairs(G.jokers.cards)do
    h.jokers[#h.jokers+1]=c.config.center.key
    if not c.config.center.key:find('^j_trinity_')or c.edition then h.skip=h.skip or 'native Joker'end
  end
  if T.coop_borrowed and #T.coop_borrowed>0 then h.skip=h.skip or 'borrowed Jokers'end
  local slot=T.coop_slot_card and T.coop_slot_card();if slot and slot.edition then h.skip=h.skip or 'team Joker edition'end
  if next(G.GAME.used_vouchers)then h.skip=h.skip or 'voucher'end
  for key,v in pairs(G.GAME.hands)do h.levels[key]={chips=v.chips,mult=v.mult}end
  return h
end

-- Reasonable hands without any knowledge the player would not have.
local function best_hand()
  local cards,forced=G.hand.cards,nil
  for i,c in ipairs(cards)do if c.ability.forced_selection then forced=i end end
  local best,score,kept
  local n=math.min(#cards,9)
  for a=1,n do for b=a+1,n do for c=b+1,n do for d=c+1,n do for e=d+1,n do
    if not forced or forced==a or forced==b or forced==c or forced==d or forced==e then
      local pick={cards[a],cards[b],cards[c],cards[d],cards[e]};local plain,bad={},0
      for i,card in ipairs(pick)do plain[i]={suit=card.config.card_key:sub(1,1),rank=card.config.card_key:sub(3)};if card.debuff then bad=bad+1 end end
      local category,scoring=classify(plain);local level=G.GAME.hands[category]
      local chips=level.chips;for _,i in ipairs(scoring)do if not pick[i].debuff then chips=chips+rank_chips[plain[i].rank]end end
      local value=chips*level.mult*(1-bad*.05)
      if not score or value>score then score=value;best=pick;kept={category=category,scoring=scoring}end
    end
  end end end end end
  return best,kept
end
local function highlight(cards)
  -- Cerulean Bell keeps its forced card selected.
  G.hand:unhighlight_all();local on={};for _,c in ipairs(G.hand.highlighted)do on[c]=true end
  for _,c in ipairs(cards)do if not on[c]then G.hand:add_to_highlighted(c,true)end end
  G.hand:parse_highlighted()
end
local function playable()
  return G.STATE==G.STATES.SELECTING_HAND and not G.CONTROLLER.locked and G.buttons and #G.hand.cards>=5
    and T.view and T.view.phase=='BLIND_ACTIVE'and T.view.round==G.GAME.round and me()and me().entered and not T.view.presentation and not T.pending_action
    and not(T.view.hand_barrier and T.view.hand_barrier.active)and not T.resource_pending()
end
local function usable(func,card,extra)
  local e={config={ref_table=card},UIBox={alignment={offset={}},states={}}}
  for k,v in pairs(extra or {})do e.config[k]=v end
  G.FUNCS[func](e);return e.config.button and e or nil
end
local function run_button(e)G.FUNCS[e.config.button](e)end
local function cash_button()
  for _,box in ipairs(G.I.UIBOX)do local b=box:get_UIE_by_ID('cash_out_button');if b and b.config.button=='cash_out'then return b end end
end
local function find_button(e,action)
  if e.config and e.config.button==action then return e end
  for _,c in pairs(e.children or {})do local found=find_button(c,action);if found then return found end end
end

local function hook()
  if Q.hooked then return end;Q.hooked=true
  local begin=T.native_begin
  T.native_begin=function(...)Q.hand=capture();Q.hand.volley=T.view.volley;return begin and begin(...)end
  local finish=T.native_finish
  T.native_finish=function(...)
    local h,p=Q.hand,T.pending_action;Q.hand=nil
    if h and p then
      local d=p.visual or {};local want,category=expected(h)
      Q.hands=Q.hands+1
      if want then
        Q.counted=Q.counted+1
        if not near(p.score,want)or category~=p.category then
          problem('score',json.encode({got=p.score,want=want,category=p.category,expected=category,hand=h}))
        end
      else Q.skipped[category]=(Q.skipped[category]or 0)+1 end
      if d.chips and d.mult and not near(p.score,math.floor(d.chips*d.mult))then problem('product',json.encode({score=p.score,visual=d}))end
      Q.own=Q.own+p.score
      append('hands',{round=G.GAME.round,volley=h.volley,score=p.score,category=p.category,want=want,skip=h.skip,mods=h.mods,jokers=h.jokers,chips=d.chips,mult=d.mult})
    end
    return finish and finish(...)
  end
  local fail=T.error
  T.error=function(msg,...)Q.notices[tostring(msg)]=(Q.notices[tostring(msg)]or 0)+1;return fail(msg,...)end
end

local base={300,800,2000,5000,11000,20000,35000,50000}
local party={[2]=2.1,[3]=3.3,[4]=4.6}
local new_round
local function check_ledger()
  local v=T.view
  if not v or v.phase=='BLIND_SELECT'or v.round~=G.GAME.round or v.round==0 then return end
  if Q.round~=G.GAME.round then new_round()end
  local hand=v.coop and v.coop.last_hand
  if hand and hand.round==v.round and Q.team_volley~=hand.volley then Q.team_volley=hand.volley;Q.team_hands=Q.team_hands+hand.score end
  -- Balatro sets the reward a moment after the round number and clears it at cash-out.
  if v.phase=='BLIND_ACTIVE'and(G.GAME.blind.dollars or 0)>0 then Q.reward=G.GAME.blind.dollars end
  for _,tag in ipairs(G.GAME.tags or {})do if tag.key=='tag_investment'then Q.invested=G.GAME.round end end
  if v.seq==Q.checked then return end;Q.checked=v.seq
  for _,m in ipairs(me()and me().mail or {})do if m.kind=='money'and m.when=='clear'and m.round==v.round then Q.mails[m.id]=m.amount end end
  local sum=Q.team_hands;for _,p in pairs(v.players)do sum=sum+(p.total or 0)+(p.bonus or 0)end
  if Q.partial~=v.round and not near(v.total,sum)then problem('ledger',v.total..' <> '..sum)end
  if v.total<(Q.last_total or 0)then problem('total-sank',Q.last_total..' -> '..v.total)end
  Q.last_total=v.total
end
local function check_table()
  local v,p=T.view,me()
  if Q.partial~=G.GAME.round and not near(p.total,Q.own)then problem('own-total',p.total..' <> '..Q.own)end
  if G.GAME.chips~=v.total then problem('round-score',G.GAME.chips..' <> '..v.total)end
  -- An extra hand from a team Joker reaches the native table a few frames later.
  if G.GAME.current_round.hands_left==p.hands then Q.hands_off=nil
  else Q.hands_off=(Q.hands_off or 0)+1;if Q.hands_off>120 then problem('hands',G.GAME.current_round.hands_left..' <> '..p.hands)end end
  if G.GAME.blind.chips~=v.target then problem('target',G.GAME.blind.chips..' <> '..v.target)end
  if G.GAME.chips_text and G.GAME.chips_text~=number_format(v.total)then
    Q.stale=(Q.stale or 0)+1;if Q.stale>120 then problem('score-text',G.GAME.chips_text..' <> '..number_format(v.total))end
  else Q.stale=0 end
end
local function close_round()
  local v=T.view;if Q.closed==v.round then return end;Q.closed=v.round
  if v.phase~='DEFEAT'and v.total<v.target and not v.bones_saved then problem('early-win',v.total..' < '..v.target)end
  local objects=0;for _,list in pairs(G.I)do objects=objects+#list end
  local jokers={};for _,c in ipairs(G.jokers.cards)do jokers[#jokers+1]=c.config.center.key end
  append('rounds',{round=v.round,ante=G.GAME.round_resets.ante,blind=G.GAME.blind.config.blind.key,total=v.total,target=v.target,groups=v.volley,phase=v.phase,
    own=Q.own,hands_left=G.GAME.current_round.hands_left,money=G.GAME.dollars,jokers=jokers,chains=v.sy and v.sy.count,
    fps=Q.frames/math.max(.001,Q.seconds),slow=Q.slow,worst=Q.worst,objects=objects,memory=math.floor(collectgarbage('count')/1024),seconds=Q.seconds})
  Q.frames,Q.seconds,Q.slow,Q.worst=0,0,0,0
end
function new_round()
  local g=G.GAME;Q.round=g.round;Q.own=0;Q.last_total=0;Q.team_hands=0;Q.team_volley=nil;Q.checked=nil;Q.discards=0;Q.mails={};Q.reward=g.blind.dollars
  local ante=g.round_resets.ante
  if base[ante]and g.stake==1 then
    local want=base[ante]*party[R().seats]*g.blind.mult*(g.starting_params.ante_scaling or 1)
    if math.abs(g.blind.chips-want)>.01*want or g.blind.chips%1~=0 then problem('blind-size',g.blind.config.blind.key..' '..g.blind.chips..' <> '..want)end
  end
end
-- One more team Joker per Ante and seat, so all twenty meet in one run.
local function stock_up()
  local ante=G.GAME.round_resets.ante;if Q.stocked==ante then return end;Q.stocked=ante
  if ante>1 then for key in pairs(G.GAME.hands)do level_up_hand(nil,key,true,ante>(R().levels_from or 1)and R().levels or 0)end end
  local own={};for _,c in ipairs(G.jokers.cards)do if c.trinity_campaign then own[#own+1]=c end end
  if #own>=2 then own[1]:remove_from_deck();own[1]:remove()end
  local d=T.sy.jokers[((ante-1)*R().seats+R().seat-1)%#T.sy.jokers+1]
  if ante>=(R().jokers_from or 1)and #G.jokers.cards<G.jokers.config.card_limit then
    local c=create_card('Joker',G.jokers,nil,nil,nil,nil,'j_trinity_'..d.key,'campaign');c.trinity_campaign=true;c:add_to_deck();G.jokers:emplace(c)
  end
end

local function shop_step()
  local q=Q;q.shop=q.shop or {round=G.GAME.round,buys=0}
  if q.shop.round~=G.GAME.round then q.shop={round=G.GAME.round,buys=0}end
  local s=q.shop
  if not s.checked then
    s.checked=true
    if q.cash and pure()then
      local mail=0;for _,amount in pairs(q.mails)do mail=mail+amount end
      local g=G.GAME.dollars-q.cash.before
      if g~=q.cash.pay+mail then problem('money','got '..g..', paid '..q.cash.pay..', mail '..mail)end
    end
  end
  -- One seat buys Hieroglyph; every seat has to land in the same Ante.
  if R().glyph==R().seat and G.GAME.round_resets.ante>=2 and not q.glyph then
    q.glyph=SMODS.add_voucher_to_shop('v_hieroglyph',true);if G.GAME.dollars<20 then ease_dollars(20,true)end;return true
  end
  if q.glyph and not q.glyph_done then
    local e=usable('can_redeem',q.glyph);if e then q.glyph_done=true;run_button(e)end;return true
  end
  -- Hieroglyph can lower the Ante again; the purchase stays open for everybody.
  local co=T.view.coop;Q.rich=Q.rich or G.GAME.round>=3
  if co and next(co.votes)and not co.votes[T.me]and(s.shown or 0)<2 then
    s.shown=(s.shown or 0)+1;if s.shown==2 then shot('team-vote')end;return true
  end
  if R().team and Q.rich and co and not s.voted and not co.spent and not co.pending then
    if not s.funded then s.funded=true;if G.GAME.dollars<90 then ease_dollars(90-G.GAME.dollars,true)end
      if T.is_host()then T.authority.coop.offer.key=R().team;T.publish()end;return true end
    if co.offer and co.offer.key==R().team and me().money and me().money>=co.offer.share then
      s.voted=true;s.wait=G.TIMERS.REAL;T.request('coop_vote',{run=T.run_id,round=G.GAME.round,revision=co.revision,action='buy'});return true
    end
    return true
  end
  if s.voted and not co.spent then
    if G.TIMERS.REAL-s.wait>4 then s.voted=nil end;return true
  end
  if s.voted and not s.owned then
    s.owned=true
    if not(co.owned and co.owned.key==R().team)then problem('team-joker','bought '..R().team..', owns '..tostring(co.owned and co.owned.key))end
    shot('team-joker')
  end
  for _,c in ipairs(G.consumeables.cards)do
    if c.ability.set=='Planet'and usable('can_use_consumeable',c)then run_button(usable('can_use_consumeable',c));return true end
  end
  if s.buys<4 then
    for _,c in ipairs(G.shop_jokers and G.shop_jokers.cards or {})do
      local set=c.ability.set;local ok=set=='Planet'and #G.consumeables.cards<G.consumeables.config.card_limit
        or set=='Joker'and not pure()and #G.jokers.cards<G.jokers.config.card_limit
      if ok and not s[c]then local e=usable('can_buy',c,{id='buy'});if e then s[c]=true;s.buys=s.buys+1;q.bought=(q.bought or 0)+1;run_button(e);return true end end
    end
    if not pure()then for _,c in ipairs(G.shop_vouchers and G.shop_vouchers.cards or {})do
      local e=not s[c]and G.GAME.dollars>25 and usable('can_redeem',c);if e then s[c]=true;q.vouchers=(q.vouchers or 0)+1;run_button(e);return true end
    end end
    for _,c in ipairs(G.shop_booster and G.shop_booster.cards or {})do
      local fits=not pure()or c.config.center.kind=='Celestial'
      local e=fits and not s[c]and G.GAME.dollars>12 and usable('can_open',c)
      if e then s[c]=true;s.buys=s.buys+1;q.packs=(q.packs or 0)+1;run_button(e);return true end
    end
  end
  if not s.rerolled and G.GAME.dollars>30 then
    s.rerolled=true;local e={config={},UIBox={}};G.FUNCS.can_reroll(e);if e.config.button then q.rerolls=(q.rerolls or 0)+1;run_button(e);return true end
  end
end
local function pack_step()
  -- A closing pack takes no more clicks; Balatro's Select button does not check it.
  if (G.GAME.STOP_USE or 0)>0 then return end
  for _,c in ipairs(G.pack_cards.cards)do
    local set=c.ability.set
    local e
    if c.ability.consumeable then e=usable('can_use_consumeable',c)
    elseif not pure()and(set=='Joker'or set=='Default'or set=='Enhanced')then e=usable('can_select_card',c)end
    -- Ankh looks usable with full Joker slots, but only answers "No room!".
    if e and(c.qa_tries or 0)<2 then c.qa_tries=(c.qa_tries or 0)+1;run_button(e);return end
  end
  local e={config={}};G.FUNCS.can_skip_booster(e);if e.config.button then run_button(e)end
end

local function finish(result)
  local objects=0;for _,list in pairs(G.I)do objects=objects+#list end
  result.seat=R().seat;result.seats=R().seats;result.round=G.GAME.round;result.ante=G.GAME.round_resets and G.GAME.round_resets.ante
  result.hands=Q.hands;result.counted=Q.counted;result.skipped=Q.skipped;result.problems=Q.problems;result.notices=Q.notices
  result.bought=Q.bought;result.packs=Q.packs;result.vouchers=Q.vouchers;result.rerolls=Q.rerolls;result.skips=Q.skips;result.revotes=Q.revotes;result.objects=objects
  result.seed=G.GAME.pseudorandom and G.GAME.pseudorandom.seed;result.coop_fault=T.coop_fault;result.minutes=(love.timer.getTime()-Q.started)/60
  T.fs.write(R().output..'/campaign.json',json.encode(result));T.qa.step=99
end
-- The real profile hand-over runs without the QA flag, in this isolated folder.
local function transfer()
  local dir=love.filesystem.getSaveDirectory();local name=T.progress_path and T.progress_path:match('[^/]+$')
  local data=name and T.fs.read(dir..'/TrinityQA/'..name)
  if not data then return {missing=true}end
  T.fs.createDirectory(dir..'/Trinity');T.fs.write(dir..'/Trinity/'..name,data)
  local before=G.PROFILES[G.SETTINGS.profile];local wins=before.career_stats.c_wins or 0
  local qa=T.qa;T.qa=nil;T.progress_transferred=nil
  local ok,err=pcall(function()T.transfer_coop_progress();T.progress_transferred=nil;T.transfer_coop_progress()end)
  T.qa=qa
  local p=G.PROFILES[G.SETTINGS.profile];local jokers=0
  for _,u in pairs(p.joker_usage)do if u.wins and u.wins[1]then jokers=jokers+1 end end
  local deck=p.deck_usage.b_red or {}
  return {ok=ok,error=not ok and tostring(err)or nil,wins_before=wins,wins_after=p.career_stats.c_wins,deck_wins=deck.wins and deck.wins[1],joker_stickers=jokers,stake=p.stake}
end

function T.campaign_qa_update(dt)
  local q=T.qa;if q.step==99 then return end
  if not Q then Q={problems={},notices={},hands=0,counted=0,skipped={},own=0,frames=0,seconds=0,slow=0,worst=0,started=love.timer.getTime(),team_hands=0,wait=0};q.clock=0 end
  local real=love.timer.getDelta();Q.frames=Q.frames+1;Q.seconds=Q.seconds+real;Q.worst=math.max(Q.worst,real);if real>.05 then Q.slow=Q.slow+1 end
  q.clock=q.clock+dt;Q.wait=Q.wait-dt
  local v=T.view;local p=v and v.presentation
  local mark=table.concat({q.step,G.STATE,G.GAME and G.GAME.round or 0,G.GAME and tostring(G.GAME.blind_on_deck)or '',v and v.volley or 0,p and p.index or 0,p and p.phase or '',tostring(G.OVERLAY_MENU~=nil),Q.shop and Q.shop.buys or 0,G.GAME and G.GAME.dollars or 0},'|')
  if mark~=Q.mark then Q.mark=mark;q.clock=0 end
  if q.clock>(R().patience or 60)then
    local who={};for id,s in pairs(v and v.players or {})do who[#who+1]={id=id:sub(-1),ready=s.ready,hand=s.hand_ready,pending=s.pending~=nil,entered=s.entered,hands=s.hands}end
    shot('stuck')
    finish({ok=false,reason='stuck',mark=mark,status=tostring(T.status),phase=v and v.phase,players=who,ballots=v and v.ballots,plan=v and v.plan and v.plan.key,choice=T.choice and T.choice.key,
      own_pending=T.pending_action and T.pending_action.stage,resource=T.active()and T.resource_pending(),locked=G.CONTROLLER.locked,locks=G.CONTROLLER.locks,connected=T.connected(),
      coop=v and v.coop and {pending=v.coop.pending,hand=v.coop.hand_pending,action=v.coop.action}})
    return
  end
  if q.step==0 then
    if G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and G.TIMERS.REAL>3 then
      hook()
      -- A killed game comes back through the same button a player would use.
      if R().rejoin then
        local run=assert(read('campaign-run'),'Missing campaign run ID')
        local row
        for _,entry in ipairs(T.storage.list())do if entry.run==run then row=entry;break end end
        assert(row,'No Continue entry for this campaign')
        G.FUNCS.trinity_resume({config={ref_table=row}});q.step=5
      elseif R().seat==1 then T.create();T.settings.mode=R().mode or 'trinity';T.settings.seed=R().run_seed or '';T.menu('lobby');q.step=1 else q.step=2 end
    end
    return
  elseif q.step==1 then
    if T.short_code and not Q.published then Q.published=true;local f=assert(io.open(R().shared..'/code','wb'));f:write(T.short_code);f:close()end
    local ready=#T.ids()==R().seats;for _,m in pairs(T.members)do ready=ready and m.ready and m.connected end
    if ready then
      T.start()
      local f=assert(io.open(R().shared..'/campaign-run','wb'));f:write(assert(T.run_id));f:close()
      q.step=4
    end
    return
  elseif q.step==2 then
    local code=q.clock>.5 and read('code');if code then T.join_code(code);q.step=3 end
    return
  elseif q.step==3 then
    if not T.joining and T.members[T.me]then T.request('ready',{value=true});q.step=4 end
    return
  elseif q.step==5 then
    if T.in_run and v and G.STAGE==G.STAGES.RUN and not T.loading_resume and not T.restarting and T.connected()then
      local g=G.GAME;Q.round=g.round;Q.partial=g.round;Q.mails={};Q.discards=0;Q.reward=g.blind.dollars;Q.stocked=g.round_resets.ante;Q.last_total=v.total
      append('rejoined',{round=g.round,total=v.total,hands=me().hands,seconds=G.TIMERS.REAL});shot('rejoined');q.step=4
    end
    return
  elseif q.step==30 then
    if G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and not G.CONTROLLER.locked and q.clock>3 then
      finish({ok=not next(Q.problems),won=true,progress=transfer()})
    end
    return
  end
  if not T.in_run or not v or G.STAGE~=G.STAGES.RUN then return end
  if T.coop_fault and not Q.fault then Q.fault=true;problem('coop-fault',T.coop_fault)end
  check_ledger()
  if v.phase=='DEFEAT'and v.round==G.GAME.round then close_round();shot('defeat');finish({ok=false,reason='defeat',total=v.total,target=v.target});return end
  if G.OVERLAY_MENU then
    if G.GAME.won and not Q.won then Q.won=true;Q.won_at=G.TIMERS.REAL
    elseif Q.won and not Q.won_shot and G.TIMERS.REAL-Q.won_at>5 then Q.won_shot=true;shot('win')
    elseif Q.won_shot and G.TIMERS.REAL-Q.won_at>6 then
      -- Everyone leaves together; a missing host would pause the others.
      local f=assert(io.open(R().shared..'/won-'..R().seat,'wb'));f:write('1');f:close()
      for seat=1,R().seats do if not read('won-'..seat)then return end end
      if R().seat==1 and G.TIMERS.REAL-Q.won_at<12 then return end
      q.step=30;G.FUNCS.go_to_menu()
    elseif not G.GAME.won and q.clock>3 then G.FUNCS.exit_overlay_menu()end
    return
  end
  -- A right click after Ready clears the selection, exactly as Balatro's controller does it.
  local ready=R().rclick==R().seat and T.pending_action
  if ready and ready.stage=='begin'and Q.rclicked~=ready.id and G.STATE==G.STATES.SELECTING_HAND and not G.CONTROLLER.locked then
    Q.rclicked=ready.id;local before=#G.hand.highlighted;G.CONTROLLER:queue_R_cursor_press(0,0)
    append('rclicks',{boss=G.GAME.blind.config.blind.key,before=before,after=#G.hand.highlighted,cards=#ready.cards,round=G.GAME.round})
  end
  if Q.wait>0 then return end;Q.wait=.45
  if G.STATE==G.STATES.BLIND_SELECT and G.blind_select and not G.booster_pack and not G.CONTROLLER.locked and v.plan and v.plan.key==T.flow.native_key(G.GAME)and not T.resource_pending()then
    stock_up()
    local slot=G.GAME.blind_on_deck
    -- A Boss reroll withdraws all votes. A player sees the open choice and taps again.
    if Q.voted==v.plan.key and not(T.choice and T.choice.key==v.plan.key)and not T.blind_intent and not T.boss_pending and not v.reroll then
      local mine=false;for _,b in ipairs(v.ballots or {})do if b.seat==R().seat then mine=true end end
      Q.open=mine and 0 or(Q.open or 0)+1;if Q.open>6 then Q.open=0;Q.voted=nil;Q.revotes=(Q.revotes or 0)+1 end
    end
    if Q.voted~=v.plan.key then
      Q.voted=v.plan.key
      if v.plan.ante~=G.GAME.round_resets.ante then problem('ante','own '..G.GAME.round_resets.ante..', team '..v.plan.ante)end
      append('plans',{key=v.plan.key,ante=G.GAME.round_resets.ante,team=v.plan.ante,small=get_blind_amount(G.GAME.round_resets.blind_ante),hands=G.GAME.round_resets.hands})
      local skip=R().skips and slot=='Small'and G.GAME.round_resets.ante%3==2
      local opt=G.blind_select_opts[slot:lower()]
      local e=skip and find_button(opt.UIRoot,'skip_blind')or opt:get_UIE_by_ID('select_blind_button')
      if skip then Q.skips=(Q.skips or 0)+1 end
      if e and e.config.button and not e.disable_button then e:click()else problem('blind-button',v.plan.key)end
    end
  elseif G.booster_pack and G.pack_cards and G.pack_cards.cards and #G.pack_cards.cards>0 and not G.CONTROLLER.locked and not T.resource_pending()then
    Q.wait=1.2;pack_step()
  elseif playable()then
    check_table()
    local cards,best=best_hand()
    if not cards then return end
    local weak=best.category=='High Card'or best.category=='Pair'
    if weak and G.GAME.current_round.discards_left>0 and Q.discards<3 and not G.hand.cards[1].ability.forced_selection then
      local keep,drop={},{};for _,i in ipairs(best.scoring)do keep[cards[i]]=true end
      for _,c in ipairs(G.hand.cards)do if not keep[c]and #drop<5 and not c.ability.forced_selection then drop[#drop+1]=c end end
      highlight(drop);local e=G.buttons:get_UIE_by_ID('discard_button');G.FUNCS.can_discard(e)
      if e.config.button then Q.discards=Q.discards+1;Q.wait=1;e.disable_button=nil;e:click();return end
    end
    highlight(cards);local e=G.buttons:get_UIE_by_ID('play_button');G.FUNCS.can_play(e)
    if e.config.button and not e.disable_button then e:click();Q.wait=.8 end
  elseif cash_button()and not G.CONTROLLER.locked then
    if Q.closed~=G.GAME.round then
      close_round()
      Q.cash={before=G.GAME.dollars,pay=G.GAME.current_round.dollars}
      -- Reward, one dollar per hand left and interest, counted here once more.
      local g=G.GAME;local plain=pure()and not next(g.used_vouchers)and #G.hand.cards==0
      for _,c in ipairs(G.playing_cards)do if c.config.center.key=='m_gold'then plain=false end end
      if plain and not v.bones_saved and Q.invested~=g.round then
        local want=(Q.reward or 0)+g.current_round.hands_left+math.min(5,math.floor(math.max(0,g.dollars)/5))
        if Q.cash.pay~=want then problem('payout','pays '..tostring(Q.cash.pay)..', expected '..want)end
      end
      Q.wait=1;return
    end
    G.FUNCS.cash_out(cash_button());Q.wait=1.5
  elseif G.STATE==G.STATES.SHOP and G.shop and G.shop_jokers and not G.CONTROLLER.locked and not G.booster_pack then
    if me().ready or Q.left==G.GAME.round and q.clock<8 then return end
    if q.clock<1.5 and not Q.shop then return end
    if T.resource_pending()then return end
    if shop_step()then Q.wait=1.2;return end
    if v.coop and(v.coop.pending or v.coop.action)then return end
    if R().tags then G.GAME.round_resets.blind_tags.Small=R().tags end
    if R().boss then G.GAME.round_resets.blind_choices.Boss=R().boss end
    Q.left=G.GAME.round;G.FUNCS.toggle_shop();Q.wait=1
  end
end
