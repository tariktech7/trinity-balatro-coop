-- Genuine local menu/run/shop regression. No Steam lobby or artificial peers.
local T=TRINITY
local function check(ok,message)assert(ok,message);T.qa.checks=(T.qa.checks or 0)+1 end
local function write(name,value)T.fs.write(T.qa.request.output..'/'..name,require('json').encode(value))end
local function cash_button()
  for _,box in ipairs(G.I.UIBOX)do local b=box:get_UIE_by_ID('cash_out_button');if b and b.config.button=='cash_out'then return b end end
end
local function pool_audit()
  local active,solo,options,used=T.active,T.solo_content,T.options,G.GAME.used_jokers
  local results={}
  local ok,err=pcall(function()
    G.GAME.used_jokers={};T.solo_content=false
    for _,mode in ipairs({'classic','trinity','hardcore','endless','quick','ordinary_solo'})do
      T.active=function()return mode~='ordinary_solo'end;T.options={mode=mode}
      local found={};local teams=0
      for _,rarity in ipairs({'Common','Uncommon','Rare','Legendary'})do
        local pool=get_current_pool('Joker',rarity,rarity=='Legendary')
        for _,key in ipairs(pool)do if key:match('^j_trinity_coop_')then teams=teams+1 elseif key:match('^j_trinity_')then found[key]=true end end
      end
      local count=0;for _ in pairs(found)do count=count+1 end
      check(count==(mode=='ordinary_solo'and 0 or #T.catalog),'Native Joker pool has '..count..' Trinity entries in '..mode)
      check(teams==0,'Dedicated team Jokers entered normal native shop pools')
      results[#results+1]={mode=mode,trinity_jokers=count,dedicated_jokers_in_normal_pool=teams}
    end
  end)
  T.active=active;T.solo_content=solo;T.options=options;G.GAME.used_jokers=used;assert(ok,err)
  return results
end
function T.shop_supply_qa_update(dt)
  local q=T.qa;if q.step==99 then return end;q.clock=q.clock+dt
  if q.clock>90 then error('Shop supply QA timeout at '..q.step)end
  if not q.progress_at or love.timer.getTime()-q.progress_at>1 then q.progress_at=love.timer.getTime();write('progress.json',{step=q.step,checks=q.checks})end
  if q.step==0 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and G.TIMERS.REAL>3 then
    G.SETTINGS.GAMESPEED=8;G.SETTINGS.tutorial_complete=true;T.test_joker=1;G.FUNCS.trinity_solo_content();q.step=1;q.clock=0
  elseif q.step==1 and G.STATE==G.STATES.BLIND_SELECT and G.blind_select and not G.CONTROLLER.locked then
    local slot=G.GAME.blind_on_deck;G.FUNCS.select_blind({UIBox=G.blind_select_opts[slot:lower()],config={ref_table=G.P_BLINDS[G.GAME.round_resets.blind_choices[slot]]}});q.step=2;q.clock=0
  elseif q.step==2 and G.STATE==G.STATES.SELECTING_HAND and #G.hand.cards>0 and not G.CONTROLLER.locked then
    check(G.GAME.trinity_solo_test and T.solo_content and not T.host and not T.in_run,'Menu path did not start the real isolated content test')
    G.GAME.blind.chips=1;G.hand:unhighlight_all();G.hand:add_to_highlighted(G.hand.cards[1]);G.FUNCS.play_cards_from_highlighted();q.step=3;q.clock=0
  elseif q.step==3 and cash_button()then
    G.FUNCS.cash_out(cash_button());q.step=4;q.clock=0
  elseif q.step==4 and G.STATE==G.STATES.SHOP and G.shop and not G.CONTROLLER.locked and q.clock>2 then
    T.coop_slot_update();local s=assert(T.coop_solo_state());local co=T.coop_view().coop
    local area=assert(T.coop_slot_area(),'Guaranteed team offer has no team area')
    check(co.offer and not co.spent and #area.cards==1,'Guaranteed team offer missing from real local test shop')
    check(G.jokers.config.card_limit==5 and #G.jokers.cards==1,'Team offer consumed a normal owned Joker slot')
    check(#G.shop_jokers.cards==G.shop_jokers.config.card_limit,'Team offer replaced a normal native shop item: '..#G.shop_jokers.cards..' / '..tostring(G.shop_jokers.config.card_limit))
    if not q.first_offer then
      q.pools=pool_audit();q.first_offer=copy_table(co.offer);q.first_draw=s.coop.draw;q.normal_items=#G.shop_jokers.cards
      G.GAME.dollars=1000;G.FUNCS.reroll_shop();q.step=5;q.clock=0
    else
      check(s.coop.draw==q.first_draw and T.coop.equal(co.offer,q.first_offer),'New shop replaced the persistent team offer')
      G.GAME.dollars=co.offer.share-1;G.FUNCS.trinity_coop_buy();check(not s.coop.spent and s.coop.offer,'Unaffordable purchase succeeded')
      G.FUNCS.exit_overlay_menu();G.GAME.dollars=1000;q.step=6;q.clock=0
    end
  elseif q.step==5 and q.clock>1 and not G.CONTROLLER.locked then
    local s=T.coop_solo_state();check(s.coop.draw==q.first_draw and T.coop.equal(s.coop.offer,q.first_offer),'Normal reroll changed team offer')
    check(#G.shop_jokers.cards==q.normal_items,'Team offer reduced native shop capacity after reroll')
    love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/solo-guaranteed-offer.png',data:encode('png'):getString())end)
    G.FUNCS.toggle_shop();q.step=1;q.clock=0
  elseif q.step==6 and q.clock>.5 and not G.CONTROLLER.locked then
    G.FUNCS.trinity_coop_reroll();local s=T.coop_solo_state()
    check(G.GAME.dollars==900 and s.coop.draw==q.first_draw+1 and s.coop.offer.key~=q.first_offer.key,'Paid team reroll: money='..G.GAME.dollars..' draw='..s.coop.draw..' status='..tostring(T.status))
    G.FUNCS.exit_overlay_menu();local share=s.coop.offer.share;G.FUNCS.trinity_coop_buy()
    check(s.coop.spent and s.coop.owned and not s.coop.offer and G.GAME.dollars==900-share,'Native team purchase/wallet failed')
    check(#G.jokers.cards==1 and G.jokers.config.card_limit==5 and #G.shop_jokers.cards==q.normal_items,'Purchase consumed a normal slot')
    G.FUNCS.exit_overlay_menu();G.FUNCS.trinity_coop_sell()
    check(not s.coop.owned and s.coop.spent and not s.coop.offer and G.GAME.dollars==900-share+math.floor(share/2),'Native sale/reset rule failed')
    G.FUNCS.exit_overlay_menu();G.FUNCS.trinity_coop_buy();check(not s.coop.owned and not s.coop.offer,'Sale restored a forbidden replacement offer')
    G.FUNCS.exit_overlay_menu();check(not T.host and not T.in_run and not next(T.members),'Local test created session members')
    local checkpoint=copy_table(G.GAME.trinity_solo_coop);G.GAME.trinity_solo_coop=checkpoint;T.solo_coop_view=nil
    check(T.coop_view().coop.spent and not T.coop_view().coop.offer,'Saved local run lost its purchase limit')
    G.FUNCS.go_to_menu();q.step=7;q.clock=0
  elseif q.step==7 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and q.clock>.5 then
    T.solo_content=true;G.FUNCS.start_run(nil,{stake=1,seed='ORDINARY'});q.step=8;q.clock=0
  elseif q.step==8 and G.STATE==G.STATES.BLIND_SELECT and G.blind_select and q.clock>.5 then
    check(not T.solo_content and not G.GAME.trinity_solo_test and not T.coop_solo_state()and not T.coop_slot,'Ordinary Solo inherited content-test cards/offers')
    write('shop-supply-native.json',{ok=true,checks=q.checks,pools=q.pools,shops=2,normal_shop_items=q.normal_items,normal_joker_capacity=5,local_players=1,real_peers=0,local_test=true})
    q.step=99;G.FUNCS.go_to_menu()
  end
end
