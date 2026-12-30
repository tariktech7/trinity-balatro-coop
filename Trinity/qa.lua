-- Opt-in QA drives the actual Balatro game; never creates simulated peers.
local T=TRINITY
local json=require('json')
local file=T.mod.path..'qa.request'
local raw=T.fs.read(file)
if raw then
  local ok,v=pcall(json.decode,raw)
  if ok and type(v)=='table' and type(v.output)=='string' then
    T.qa={request=v,step=0,clock=0,case=tonumber(v.start_case) or 1,results={}}
    if type(v.cases)=='table' then T.qa.case=v.cases[1]
    elseif T.qa.case>1 then
      local previous=T.fs.read(v.output..'/native-scoring-suite.json')
      T.qa.results=previous and json.decode(previous) or {}
      assert(#T.qa.results==T.qa.case-1,'QA resume must follow actual completed cases')
    end
  end
end
if T.qa and T.qa.request.window then function unlock_notify()end end
local function write(name,value)
  T.fs.write(T.qa.request.output..'/'..name,json.encode(value))
end
-- Detached native Card objects in a menu; no run, scoring, peers or save loading.
function T.skin_qa_update(dt)
  local q=T.qa;q.clock=q.clock+dt
  if q.step==99 then return end
  if q.clock>45 then error('Skin QA timeout') end
  if q.step==0 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and G.TIMERS.REAL>3 then
    q.skin_case=(q.skin_case or 0)+1
    local scale=q.skin_case<=2 and 1 or 2
    local pal=q.skin_case%2==1 and 'lc' or 'hc'
    G.SETTINGS.GRAPHICS.texture_scaling=scale;G:set_render_settings()
    local key=pal=='lc' and 'trinity_anime_faces' or 'trinity_anime_faces_hc'
    SMODS.Atlases[key]:inject();local atlas=G.ASSET_ATLAS[key];T.match_skin_ink(atlas,pal)
    assert(atlas.trinity_paper_pixels>0,'Paper not cleared')
    local r,g,b,a=atlas.trinity_corrected_data:getPixel(5*scale,30*scale)
    assert(a==0,'Paper still covers native enhancement')
    q.skin_record={scale=scale,palette=pal,paper_pixels=atlas.trinity_paper_pixels,cards=0}
    local rows={}
    local enhancements={'c_base','m_bonus','m_mult','m_wild','m_glass','m_steel','m_stone','m_gold','m_lucky'}
    local suits={'Hearts','Spades','Diamonds','Clubs','Spades'}
    for row,suit in ipairs(suits)do
      local skin=row==5 and 'collab_TW' or 'trinity_'..T.anime_skins[row].key
      -- Locate the installed native Witcher registration rather than assuming its key.
      if row==5 then
        for k,d in pairs(SMODS.DeckSkins)do
          if d.suit==suit and d.palettes and d.palettes[1].atlas and d.palettes[1].atlas:find('collab_TW')then skin=k;break end
        end
      end
      G.SETTINGS.CUSTOM_DECK.Collabs[suit]=skin;G.SETTINGS.colour_palettes[suit]=pal
      local area=CardArea(0,0,9.5,1.25,{card_limit=9,type='title_2',highlight_limit=0})
      for i,center in ipairs(enhancements)do
        local front=G.P_CARDS[({Hearts='H',Spades='S',Diamonds='D',Clubs='C'})[suit]..'_K']
        local c=Card(0,0,G.CARD_W*.6,G.CARD_H*.6,front,G.P_CENTERS.c_base,{bypass_discovery_center=true})
        local old_front=c.children.front.atlas
        c:set_ability(G.P_CENTERS[center]);assert(c.config.center.key==center)
        assert(c.children.front.atlas==old_front,'Enhancement changed skin front')
        if row<5 then assert(old_front==atlas,'Anime skin lost')
        else assert(old_front.name:find('collab_TW'),'Witcher reference not selected')end
        assert(c.children.center.atlas==G.ASSET_ATLAS.centers,'Native center replaced')
        area:emplace(c);q.skin_record.cards=q.skin_record.cards+1
      end
      rows[#rows+1]={n=G.UIT.R,config={align='cm'},nodes={{n=G.UIT.O,config={object=area}}}}
    end
    -- Restore the anime spade choice after constructing the reference row.
    G.SETTINGS.CUSTOM_DECK.Collabs.Spades='trinity_anime_onepiece'
    G.FUNCS.overlay_menu({definition=create_UIBox_generic_options({back_func='options',contents=rows})})
    q.step=1;q.clock=0
  elseif q.step==1 and q.clock>1 then
    local stem='native-skins-'..q.skin_record.scale..'x-'..q.skin_record.palette
    love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/'..stem..'.png',data:encode('png'):getString())end)
    q.results[#q.results+1]=q.skin_record;write('native-skins.json',q.results)
    q.step=2;q.clock=0
  elseif q.step==2 and q.clock>.3 then
    G.FUNCS.exit_overlay_menu()
    if q.skin_case==4 then q.step=99 else q.step=0 end
    q.clock=0
  end
end
function T.repair_qa_update(dt)
  local q=T.qa;q.clock=q.clock+dt
  if q.clock>45 and q.step<99 then error('Repair QA timeout at '..q.step) end
  if q.step==0 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and G.TIMERS.REAL>3 then
    local results={}
    for _,scale in ipairs({1,2})do
      G.SETTINGS.GRAPHICS.texture_scaling=scale;G:set_render_settings()
      for _,pal in ipairs({'lc','hc'})do
        local key=pal=='lc' and 'trinity_anime_faces' or 'trinity_anime_faces_hc'
        SMODS.Atlases[key]:inject();local atlas=G.ASSET_ATLAS[key]
        T.match_skin_ink(atlas,pal)
        local corrected=assert(atlas.trinity_corrected_data)
        local changed,kept=0,0
        for row,d in ipairs(T.anime_skins)do
          local colour=atlas.trinity_ink_colours[d.suit]
          for col=0,2 do for y=0,95*scale-1 do for x=0,71*scale-1 do
            local px,py=col*71*scale+x,(row-1)*95*scale+y
            local r,g,b,a=atlas.image_data:getPixel(px,py)
            local cr,cg,cb,ca=corrected:getPixel(px,py)
            if T.skin_corner(math.floor(x/scale),math.floor(y/scale)) and a>.05 and math.min(r,g,b)<.75 then
              assert(math.abs(cr-colour[1])<.001 and math.abs(cg-colour[2])<.001 and math.abs(cb-colour[3])<.001 and ca==a,'Corner palette mismatch')
              changed=changed+1
            else
              assert(cr==r and cg==g and cb==b and (ca==a or ca==0 and math.min(r,g,b)>=.9 and math.max(r,g,b)-math.min(r,g,b)<=.08),'Non-paper illustration changed')
              kept=kept+1
            end
          end end end
        end
        assert(changed>0);results[#results+1]={scale=scale,palette=pal,matched_pixels=changed,preserved_pixels=kept,colours=atlas.trinity_ink_colours}
      end
    end
    write('native-palette-repair.json',results)
    G.SETTINGS.CUSTOM_DECK.Collabs.Diamonds='trinity_anime_naruto';G.SETTINGS.colour_palettes.Diamonds='lc'
    G.FUNCS.overlay_menu({definition=create_UIBox_generic_options({back_func='options',contents={{n=G.UIT.R,config={align='cm'},nodes={G.UIDEF.custom_deck_tab('Diamonds')}}}})})
    q.step=1;q.clock=0
  elseif q.step==1 and q.clock>1 then
    love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/native-diamonds-corrected.png',data:encode('png'):getString())end)
    q.step=11;q.clock=0
  elseif q.step==11 and q.clock>.3 then
    G.FUNCS.exit_overlay_menu();G.SETTINGS.tutorial_complete=true
    G.FUNCS.start_run(nil,{stake=1,seed='SHOPFIXQ'});q.step=2;q.clock=0
  elseif q.step==2 and G.STATE==G.STATES.BLIND_SELECT and G.blind_select and not G.CONTROLLER.locked then
    G.blind_select:remove();G.blind_select=nil
    if G.blind_prompt_box then G.blind_prompt_box:remove();G.blind_prompt_box=nil end
    G.STATE=G.STATES.SHOP;G.STATE_COMPLETE=false;q.step=3;q.clock=0
  elseif q.step==3 and G.shop and G.SHOP_SIGN and not G.CONTROLLER.locked and q.clock>2 then
    local c=create_card('Joker',G.jokers,nil,nil,nil,nil,'j_joker','shop_repair_qa');c:add_to_deck();G.jokers:emplace(c)
    local native=c.calculate_joker;q.shop_endings=0
    c.calculate_joker=function(self,context,...)
      if context.ending_shop then q.shop_endings=q.shop_endings+1 end
      return native(self,context,...)
    end
    q.old_connected=T.connected;q.old_pending=T.resource_pending
    -- Detached transition condition only; no lobby/member/peer is created.
    T.connected=function()return true end;T.resource_pending=function()return false end
    T.shop_go=G.GAME.round;q.frames=0;q.step=4;q.clock=0
  elseif q.step==4 then
    q.frames=q.frames+1;T.update_shop_exit()
    if G.STATE==G.STATES.BLIND_SELECT and not G.shop and not G.SHOP_SIGN then
      assert(q.shop_endings==1 and q.frames>1,'Native shop exit repeated or transition not exercised')
      T.connected=q.old_connected;T.resource_pending=q.old_pending;T.shop_go=nil
      write('native-shop-exit-repair.json',{ending_shop_calls=q.shop_endings,frames=q.frames,shop_removed=true,native_blind_select=true,session_members=0,multiplayer_verified=false})
      q.step=99
    end
  end
end
function T.qa_update(dt)
  local q=T.qa;if not q then return end
  if q.request.window and not q.windowed then
    -- A small window at native 4x speed: parallel, short local runs.
    q.windowed=true;love.window.setMode(q.request.width or 1280,q.request.height or 720,{resizable=true})
    love.resize(love.graphics.getWidth(),love.graphics.getHeight())
  end
  if q.request.speed then G.SETTINGS.GAMESPEED=q.request.speed end
  if q.request.window then
    -- A fresh isolated profile would stop at the tutorial and unlock pop-ups.
    G.SETTINGS.tutorial_complete=true;G.SETTINGS.tutorial_progress=nil
  end
  if q.request.test=='localization_art' then
    local ok,err=xpcall(function()T.localization_art_qa_update(dt)end,debug.traceback)
    if not ok then write('native-localization-failure.json',{reason=err,step=q.step});q.step=99 end
    return
  end
  if q.request.test=='menu_cleanup' then return T.menu_cleanup_qa_update(dt) end
  if q.request.test=='memory_suite' then
    if not T.memory_qa_update then T.load('memory_qa.lua') end
    return T.memory_qa_update(dt)
  end
  if q.request.test=='duo_suite'then
    if not T.duo_qa_update then T.load('duo_qa.lua')end
    local ok,err=xpcall(function()T.duo_qa_update(dt)end,debug.traceback)
    if not ok then write('duo-failure.json',{reason=tostring(err),step=q.step});q.step=99 end
    return
  end
  if q.request.test=='campaign_suite'then
    if not T.campaign_qa_update then T.load('campaign_qa.lua')end
    local ok,err=xpcall(function()T.campaign_qa_update(dt)end,debug.traceback)
    if not ok then write('campaign-failure.json',{reason=tostring(err),step=q.step,state=G.STATE,round=G.GAME and G.GAME.round});q.step=99 end
    return
  end
  if q.request.test=='shop_supply_suite'then
    if not T.shop_supply_qa_update then T.load('shop_supply_qa.lua')end
    local ok,err=xpcall(function()T.shop_supply_qa_update(dt)end,debug.traceback)
    if not ok then write('shop-supply-failure.json',{reason=tostring(err),step=q.step});q.step=99 end
    return
  end
  if q.request.test=='coop_suite'or q.request.test=='coop_compare_suite'then
    if not T.coop_qa_update then T.load('coop_qa.lua')end
    local ok,err=xpcall(function()if q.request.test=='coop_compare_suite'then T.coop_compare_update(dt)else T.coop_qa_update(dt)end end,debug.traceback)
    if not ok then T.coop_remove();write('coop-failure.json',{reason=tostring(err),step=q.step,case=q.coop_case});q.step=99 end
    return
  end
  if q.request.test=='unit_suite' then
    if q.step==0 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and G.TIMERS.REAL>3 then
      q.step=99
      local cwd=T.fs.getWorkingDirectory();T.fs.setWorkingDirectory(q.request.root)
      local output={};local environment=setmetatable({jit={off=function()end},TRINITY=false,G={},Game={},Card={},CardArea={}}, {__index=_G})
      environment._G=environment;environment.print=function(value)output[#output+1]=tostring(value)end
      environment.loadfile=function(path)local chunk,err=loadfile(path);if chunk then setfenv(chunk,environment)end;return chunk,err end
      local ok,err=pcall(function()assert(environment.loadfile('tests/native/run.lua'))()end)
      T.fs.setWorkingDirectory(cwd)
      write('native-unit-suite.json',{ok=ok,error=not ok and tostring(err)or nil,output=output})
    end
    return
  end
  if q.request.test=='skin_suite' then
    local ok,err=pcall(T.skin_qa_update,dt)
    if not ok then write('skin-failure.json',{reason=tostring(err)});q.step=99 end
    return
  end
  if q.request.test=='run_suite' then return T.run_qa_update(dt) end
  if q.request.test=='preview_suite' then return T.preview_qa_update(dt) end
  if q.request.test=='menu_suite' then return T.menu_qa_update(dt) end
  if q.request.test=='repair_suite' then return T.repair_qa_update(dt) end
  if q.request.test=='visual_suite' then
    local ok,err=pcall(T.visual_qa_update,dt)
    if not ok then
      write('sequence-failure.json',{reason=tostring(err),step=q.step});q.step=99
    end
    return
  end
  if q.request.test=='menu_feedback_suite' then
    local ok,err=pcall(T.menu_feedback_qa_update,dt)
    if not ok then
      if q.clipboard then love.system.setClipboardText(q.clipboard) end
      write('menu-feedback-failure.json',{reason=tostring(err)});q.step=99
    end
    return
  end
  q.clock=q.clock+dt
  if q.clock>90 and q.step<99 then write('failure.json',{reason='QA timeout',step=q.step});q.step=99;return end
  if q.step==0 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and G.TIMERS.REAL>3 then
    if q.request.language and not q.language_changed and G.SETTINGS.language~=q.request.language and G.LANGUAGES[q.request.language] then
      q.language_changed=true;G.FUNCS.change_lang({config={ref_table=G.LANGUAGES[q.request.language]}});q.clock=0;return
    end
    q.step=1;T.menu()
    write('loaded.json',{version=T.version,smods=SMODS.version,game=G.VERSION,language=G.SETTINGS.language,steam=T.STEAMNET.available(),native_menu=true})
    love.graphics.captureScreenshot(function(data)
      T.fs.write(q.request.output..'/native-menu.png',data:encode('png'):getString())
    end)
    q.clock=0
  elseif q.step==1 and q.clock>2 then
    G.FUNCS.exit_overlay_menu();q.step=2
    if q.request.test=='solo' or q.request.test=='scoring_suite' or q.request.test=='content_suite' or q.request.test=='boss_suite' or q.request.test=='vanilla_boss_suite' then
      G.SETTINGS.tutorial_complete=true
      G.FUNCS.start_run(nil,{stake=1,seed='TRINITYQA'})
    elseif q.request.test=='lobby' then
      T.create();T.menu('lobby')
      write('native-lobby.json',{steam=T.STEAMNET.available(),created=T.lobby~=nil,
        local_members=#T.ids(),host=T.is_host(),fingerprint_length=#T.fingerprint(),multiplayer_verified=false})
      love.graphics.captureScreenshot(function(data) T.fs.write(q.request.output..'/native-lobby.png',data:encode('png'):getString()) end)
      q.step=99;q.clock=0
    elseif q.request.test=='ui_suite' then
      T.rules_menu();q.step=11;q.clock=0
    else q.step=99 end
  elseif q.step==11 and q.clock>2 then
    love.graphics.captureScreenshot(function(data) T.fs.write(q.request.output..'/native-rules.png',data:encode('png'):getString()) end)
    q.step=111;q.clock=0
  elseif q.step==111 and q.clock>.3 then
    for i=1,16 do G.FUNCS.trinity_rule_next() end
    T.create();T.run_setup_menu();q.step=12;q.clock=0
  elseif q.step==12 and q.clock>2 then
    love.graphics.captureScreenshot(function(data) T.fs.write(q.request.output..'/native-settings.png',data:encode('png'):getString()) end)
    q.step=121;q.clock=0
  elseif q.step==121 and q.clock>.3 then
    T.leave();T.test_joker=1;T.test_blind=2
    G.FUNCS.trinity_solo_content();q.step=2;q.clock=0
  elseif q.step==2 and G.STATE==G.STATES.BLIND_SELECT and G.blind_select and not G.CONTROLLER.locked then
    local key=G.GAME.round_resets.blind_choices.Small
    if q.request.test=='ui_suite' then
      -- Local UI fixture: canonical choice data, no peers or network session.
      local r=G.GAME.round_resets
      T.view={plan={key=tostring(G.GAME.round)..':'..G.GAME.blind_on_deck,ante=r.ante,
        choices=copy_table(r.blind_choices),tags=copy_table(r.blind_tags),signature='native-ui-fixture'}}
      -- Identity before/after proves the cards were not rebuilt: a replacement
      -- would swap the object (the blank, unclickable panes from 0.4.23).
      local before={small=G.blind_select_opts.small,big=G.blind_select_opts.big,boss=G.blind_select_opts.boss}
      T.view.plan.tags.Small='tag_double';T.update_blind_plan()
      assert(r.blind_tags.Small=='tag_double','shared plan sync failed')
      assert(G.blind_select_opts.small==before.small and G.blind_select_opts.big==before.big
        and G.blind_select_opts.boss==before.boss,'shared plan rebuilt a native Blind card')
      local cards={}
      for _,slot in ipairs({'small','big','boss'})do
        local o=G.blind_select_opts[slot]
        if o and o.VT then cards[slot]={x=o.VT.x,y=o.VT.y,w=o.VT.w,h=o.VT.h} end
      end
      local panel=T.preview_box and T.preview_box.VT
      love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/native-blind-screen.png',data:encode('png'):getString())end)
      T.view=nil;write('native-plan-ui.json',{plan_synced=true,native_cards_kept=true,
        panel=panel and {x=panel.x,y=panel.y,w=panel.w,h=panel.h} or nil,cards=cards,simulated_peers=false})
    end
    if q.request.test=='boss_suite' then
      key='bl_trinity_'..T.blind_catalog[q.case].key
      T.solo_content=true;T.me='qa_local';T.options={mode='trinity'}
      T.view={target=100000,players={qa_local={played=0},fixture_peer={played=0}},sy={history={
        {player='qa_local',category='Pair'},{player='fixture_peer',category='Pair'}},categories={}}}
    end
    if q.request.test=='vanilla_boss_suite' then
      q.vanilla=q.vanilla or {}
      if #q.vanilla==0 then for k,v in pairs(G.P_BLINDS) do if v.boss and not k:match('^bl_trinity_') then q.vanilla[#q.vanilla+1]=k end end;table.sort(q.vanilla) end
      key=q.vanilla[q.case]
    end
    G.FUNCS.select_blind({UIBox=G.blind_select_opts.small,config={ref_table=G.P_BLINDS[key]}});q.step=3
  elseif q.step==3 and G.STATE==G.STATES.SELECTING_HAND and #G.hand.cards>0 and not G.CONTROLLER.locked then
    q.native_target=G.GAME.blind.chips
    G.GAME.blind.chips=1e100;G.GAME.blind.chip_text=number_format(1e100)
    local c=G.hand.cards[1]
    if q.request.test=='ui_suite' then
      assert(T.solo_content and not T.host and not T.in_run,'solo test must not create peers')
      assert(#SMODS.find_card('j_trinity_maestro')==1,'chosen native Joker missing')
      assert(G.GAME.round_resets.blind_choices.Boss=='bl_trinity_divider','selected test Boss missing')
      assert(G.GAME.trinity_solo_test and G.GAME.seeded,'native test run flags missing')
      c:set_base(G.P_CARDS.S_3);G.hand.cards[2]:set_base(G.P_CARDS.H_3)
      q.expected=112;q.joker='solo_content_menu'
      write('native-solo-menu.json',{chosen_joker=true,chosen_boss=true,native_seeded_run=true,simulated_peers=false})
    elseif q.request.test=='vanilla_boss_suite' then
      q.joker=q.vanilla[q.case];q.selected={}
      for _,card in ipairs(G.hand.cards) do if card.ability.forced_selection then q.selected[1]=card end end
      q.selected[1]=q.selected[1] or c
      for _,card in ipairs(G.hand.cards) do if card~=q.selected[1] and #q.selected<5 then q.selected[#q.selected+1]=card end end
      for i,front in ipairs({'S_3','H_3','C_5','D_7','S_9'}) do q.selected[i]:set_base(G.P_CARDS[front]);G.GAME.blind:debuff_card(q.selected[i]) end
      q.expected=q.joker=='bl_flint' and 11 or q.joker=='bl_final_leaf' and 20 or (q.joker=='bl_goad' or q.joker=='bl_head') and 26 or 32
      if q.joker=='bl_ox' then
        q.selected[2]:set_base(G.P_CARDS.H_4);q.expected=14
      elseif q.joker=='bl_arm' then level_up_hand(nil,'Pair',true,1) end
      if q.joker=='bl_water' then assert(G.GAME.current_round.discards_left==0,'Water must remove personal discards') end
      if q.joker=='bl_needle' then assert(G.GAME.current_round.hands_left==1,'Needle must allow one native hand per player') end
    elseif q.request.test=='boss_suite' then
      c:set_base(G.P_CARDS.S_3);G.hand.cards[2]:set_base(G.P_CARDS.H_3)
      G.GAME.blind:debuff_card(c);G.GAME.blind:debuff_card(G.hand.cards[2])
      q.expected=({25,25,35,32,32,26})[q.case];q.joker='blind_'..T.blind_catalog[q.case].key
      if q.case==4 then
        local saved=G.shop_jokers
        local area=CardArea(0,0,G.CARD_W*2,G.CARD_H,{card_limit=2,type='shop'});G.shop_jokers=area
        local item=create_card('Joker',area,nil,nil,nil,nil,'j_joker','qa_tax');area:emplace(item)
        G.GAME.trinity_shop_tax=nil;item:set_cost();local base=item.cost
        G.P_BLINDS.bl_trinity_taxman:defeat();item:set_cost();assert(item.cost==base+2,'Taxman cost must be visible before purchase')
        T.clear_shop_tax(item);assert(item.cost==base,'Taxman must charge only first purchase')
        write('taxman.json',{native_base=base,taxed=base+2,cleared=item.cost})
        area:remove();G.shop_jokers=saved
      end
    elseif q.request.test=='content_suite' then
      -- Synthetic teammate HISTORY is a test fixture, never a connected player.
      -- Every card and scored hand below is an actual native Balatro object.
      T.solo_content=true;T.me='qa_local';T.options={mode='trinity'}
      local d=T.sy.jokers[q.case];assert(d,'missing content case')
      c:set_base(G.P_CARDS.S_3);G.hand.cards[2]:set_base(G.P_CARDS.H_3)
      -- Blueprint and Brainstorm must not double a team effect.
      for _,key in ipairs({'j_trinity_'..d.key,'j_blueprint','j_brainstorm'}) do
        local j=create_card('Joker',G.jokers,nil,nil,nil,nil,key,'trinityqa');j:set_edition(nil,true,true);j:add_to_deck();G.jokers:emplace(j)
      end
      q.team_state=q.team_state or T.solo_team_state
      T.solo_team_state=function()
        local s=q.team_state();local own=s.players.qa_local
        own.plan={category='Flush',cards=5};own.money=45;own.hands=0
        s.players.fixture_peer={plan={category=d.key=='mixed_bag' and 'Pair' or 'Flush',cards=5},money=45,hands=2,jokers={}}
        s.boss='bl_wall';s.hand_groups=1;s.team.groups=2
        for _,j in ipairs(own.jokers) do s.team.gain['qa_local:'..j.uid]=d.step and 2*d.step or nil end
        local mods=T.sy.team_mods(copy_table(s),{'fixture_peer','qa_local'})
        q.expected=math.floor((16+mods.chips)*(2+mods.mult)*mods.xmult)
        return s
      end
      q.joker=d.key    elseif q.case==2 then
      c:set_ability(G.P_CENTERS.m_stone)
      G.hand.cards[2]:set_ability(G.P_CENTERS.m_steel)
      level_up_hand(nil,'High Card',true,2)
    elseif q.case==3 then
      c:set_base(G.P_CARDS.S_3);c:set_seal('Red',true)
      for _,key in ipairs({'j_joker','j_blueprint','j_brainstorm','j_hack'}) do
        local j=create_card('Joker',G.jokers,nil,nil,nil,nil,key,'trinityqa');j:add_to_deck();G.jokers:emplace(j)
      end
    elseif q.case==4 then
      c:set_base(G.P_CARDS.S_A);c:set_ability(G.P_CENTERS.m_bonus)
      local j=create_card('Joker',G.jokers,nil,nil,nil,nil,'j_joker','trinityqa');j:add_to_deck();G.jokers:emplace(j);j:set_edition({polychrome=true},true)
    end
    q.clock=0;q.step=31
  elseif q.step==31 and q.clock>1 and G.STATE==G.STATES.SELECTING_HAND and not G.CONTROLLER.locked then
    q.before=G.GAME.chips
    q.last_native_score=nil
    if q.request.test=='vanilla_boss_suite' then for _,card in ipairs(q.selected) do
      local selected=false;for _,c in ipairs(G.hand.highlighted) do if c==card then selected=true end end
      if not selected then G.hand:add_to_highlighted(card) end
    end
    else
      G.hand:add_to_highlighted(G.hand.cards[1])
      if q.request.test=='content_suite' or q.request.test=='boss_suite' or q.request.test=='ui_suite' then G.hand:add_to_highlighted(G.hand.cards[2]) end
    end
    G.FUNCS.play_cards_from_highlighted();q.step=4
  elseif q.step==4 and q.last_native_score and (G.STATE==G.STATES.SELECTING_HAND or G.STATE==G.STATES.ROUND_EVAL or G.STATE==G.STATES.GAME_OVER) and not G.CONTROLLER.locked then
    write('solo-score.json',{native=q.last_native_score,delta=G.GAME.chips-q.before,coop_active=T.active(),hands=G.GAME.current_round.hands_left})
    assert(q.last_native_score==G.GAME.chips-q.before,'native score capture mismatch')
    if q.expected then assert(q.last_native_score==q.expected,'native '..q.joker..': '..q.last_native_score..' expected '..q.expected) end
    if q.joker=='bl_arm' then assert(G.GAME.hands.Pair.level==1,'Arm must lower the owner hand level') end
    if q.joker=='bl_tooth' then assert(G.GAME.dollars==-1,'Tooth must charge only the five played native cards') end
    if q.joker=='bl_ox' then assert(G.GAME.dollars==0,'Ox must affect the responsible native wallet') end
    q.results[#q.results+1]={case=q.case,joker=q.joker,native=q.last_native_score,delta=G.GAME.chips-q.before,expected=q.expected,native_target=q.native_target}
    write('native-scoring-suite.json',q.results)
    love.graphics.captureScreenshot(function(data) T.fs.write(q.request.output..'/native-hand.png',data:encode('png'):getString()) end)
    q.step=5;q.clock=0
  elseif q.step==5 and q.clock>1 then
    if q.request.test=='ui_suite' and not q.tooltip_done then
      q.tooltip_done=true
      local card=SMODS.find_card('j_trinity_maestro')[1]
      assert(card,'Native tooltip Joker missing');card:hover()
      love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/native-joker-tooltip.png',data:encode('png'):getString())end)
      q.clock=0;return
    end
    if (q.request.test=='scoring_suite' and q.case<4) or (q.request.test=='content_suite' and q.case<(q.request.cases and q.request.cases[2] or #T.catalog)) or (q.request.test=='boss_suite' and q.case<#T.blind_catalog) or (q.request.test=='vanilla_boss_suite' and q.case<#q.vanilla) then
      q.repeated=false
      q.case=q.case+1;q.step=2;G.FUNCS.start_run(nil,{stake=1,seed='TRINITYQA'})
    else
      local original_profile=G.SETTINGS.profile
      local guard='TrinityGuard-'..tostring(os.time());love.filesystem.createDirectory(guard)
      assert(love.filesystem.write(guard..'/save.jkr','protected native save'))
      G.SETTINGS.profile=guard
      local qa=T.qa;T.qa=nil;local in_run,solo_content=T.in_run,T.solo_content;T.solo_content=false
      T.in_run=true;remove_save();assert(love.filesystem.read(guard..'/save.jkr')=='protected native save')
      T.in_run=false;T.solo_start=true;remove_save();assert(love.filesystem.read(guard..'/save.jkr')=='protected native save')
      T.solo_start=nil;T.in_run=in_run;T.solo_content=solo_content;T.qa=qa;G.SETTINGS.profile=original_profile
      write('save-guards.json',{coop_handoff=true,solo_content_handoff=true,qa_not_masking_guard=true})
      local storage_path=q.request.output..'/checksum-'..string.char(195,164)..'.jkr'
      T.storage.write(storage_path,{marker=1});T.storage.write(storage_path,{marker=2})
      assert(T.fs.write(storage_path,'corrupt checkpoint'))
      local recovered,note=T.storage.load(storage_path)
      assert(recovered and recovered.marker==1 and note,'checksum recovery failed')
      write('storage.json',{unicode_path=true,backup_recovered=true,schema=2})
      q.original_profile=G.SETTINGS.profile
      q.test_profile='TrinityQA-'..tostring(os.time())
      assert(not G.PROFILES[q.test_profile],'test profile collision')
      G.PROFILES[q.test_profile]=copy_table(G.PROFILES[q.original_profile])
      G.SETTINGS.profile=q.test_profile
      q.verify_native_save=true;save_run();q.verify_native_save=false
      G.FILE_HANDLER.force=true;q.step=51;q.clock=0
    end
  elseif q.step==51 and love.filesystem.getInfo(q.test_profile..'/save.jkr') then
    local saved=STR_UNPACK(get_compressed(q.test_profile..'/save.jkr'))
    assert(saved and saved.GAME and saved.cardAreas and saved.VERSION==G.VERSION,'invalid native Solo checkpoint')
    assert(saved.GAME.seeded and saved.GAME.current_round.hands_left==G.GAME.current_round.hands_left,'native save differs from game')
    write('native-solo-save.json',{valid=true,version=saved.VERSION,hands=saved.GAME.current_round.hands_left,isolated_profile=true})
    G.SETTINGS.profile=q.original_profile;G.PROFILES[q.test_profile]=nil
    q.step=6;G.FUNCS.go_to_menu()
  elseif q.step==6 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI then
    T.create();T.menu('lobby');q.step=99;q.clock=0
    write('native-lobby.json',{steam=T.STEAMNET.available(),created=T.lobby~=nil,
      local_members=#T.ids(),host=T.is_host(),multiplayer_verified=false})
    love.graphics.captureScreenshot(function(data) T.fs.write(q.request.output..'/native-lobby.png',data:encode('png'):getString()) end)
  elseif q.step==99 and q.clock>2 and not q.capture_complete and G.OVERLAY_MENU then
    q.capture_complete=true
    love.graphics.captureScreenshot(function(data) T.fs.write(q.request.output..'/native-lobby-settled.png',data:encode('png'):getString()) end)
  end
end

function T.menu_cleanup_qa_update(dt)
  local q=T.qa
  if q.step==99 then return end
  q.clock=q.clock+dt
  if q.clock>40 then error('Menu cleanup QA timeout at '..q.step) end
  local function capture(name)
    love.graphics.captureScreenshot(function(data)
      assert(T.fs.write(q.request.output..'/'..name..'.png',data:encode('png'):getString()))
    end)
  end
  local function enter(n)
    q.step=n
    q.clock=0
  end
  local function has(button)
    for _,name in ipairs(T.menu_buttons) do if name==button then return true end end
    return false
  end
  if q.step==0 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and G.TIMERS.REAL>7 then
    if not q.language and G.SETTINGS.language~='de' then
      q.language=true;G.FUNCS.change_lang({config={ref_table=G.LANGUAGES.de}});q.clock=0;return
    end
    if q.language and q.clock<4 then return end
    if not q.sized then
      q.sized=true
      assert(love.window.setMode(1280,720,{resizable=true}))
      love.resize(love.graphics.getDimensions())
      q.clock=0
      return
    end
    if q.clock<2 then return end
    T.mod.config=T.mod.config or {}
    T.mod.config.expert_menu=false
    G.FUNCS.trinity_open_coop()
    assert(T.menu_page=='host' and has('trinity_host_menu') and has('trinity_join_menu') and has('trinity_update_menu'))
    assert(has('trinity_create') and has('trinity_expert_menu') and not has('trinity_content_menu'))
    enter(1)
  elseif q.step==1 and q.clock>1 then
    capture('01-host')
    enter(11)
  elseif q.step==11 and q.clock>.2 then
    G.FUNCS.trinity_join_menu()
    assert(has('trinity_paste_code') and has('trinity_join_code'))
    enter(2)
  elseif q.step==2 and q.clock>1 then
    capture('02-join')
    enter(21)
  elseif q.step==21 and q.clock>.2 then
    G.FUNCS.trinity_host_menu()
    G.FUNCS.trinity_expert_menu()
    assert(not has('trinity_content_menu'))
    G.FUNCS.trinity_expert_toggle()
    assert(has('trinity_content_menu'))
    enter(3)
  elseif q.step==3 and q.clock>1 then
    capture('03-expert')
    enter(31)
  elseif q.step==31 and q.clock>.2 then
    G.FUNCS.trinity_expert_toggle()
    G.FUNCS.trinity_host_menu()
    G.FUNCS.trinity_create()
    assert(T.is_host() and #T.ids()==1)
    assert(has('trinity_mode') and has('trinity_invite_menu') and has('trinity_rules') and not has('trinity_code_menu'))
    enter(4)
  elseif q.step==4 and q.clock>1 and T.short_code then
    capture('04-lobby')
    enter(41)
  elseif q.step==41 and q.clock>.2 then
    G.FUNCS.trinity_invite_menu()
    assert(has('trinity_copy_code') and has('trinity_invite'))
    enter(5)
  elseif q.step==5 and q.clock>1 then
    capture('05-invite')
    enter(51)
  elseif q.step==51 and q.clock>.2 then
    G.FUNCS.trinity_lobby_menu()
    G.FUNCS.trinity_rules()
    G.FUNCS.trinity_settings()
    assert(T.run_setup_open() and G.OVERLAY_MENU:get_UIE_by_ID('trinity_run_setup'))
    q.solo_choice=json.encode(G.PROFILES[G.SETTINGS.profile].last_choices or {})
    enter(6)
  elseif q.step==6 and q.clock>1 then
    capture('06-deck-and-stake')
    enter(61)
  elseif q.step==61 and q.clock>.2 then
    local F,S=SMODS.RunSelect.Functions,SMODS.RunSelect.Setup
    SMODS.RunSelect.Pages.deck_choice:handle_choice({config={center=G.P_CENTERS.b_blue}})
    F.change_page(assert(G.OVERLAY_MENU:get_UIE_by_ID('next_selection')))
    enter(62)
  elseif q.step==62 and q.clock>1.5 then
    capture('06b-stake')
    enter(63)
  elseif q.step==63 and q.clock>.2 then
    assert(SMODS.RunSelect.Internals.next_button_text==T.loc('setup_apply'),'the last button still starts a Solo run')
    G.FUNCS.run_select_start_run()
    assert(T.menu_page=='lobby' and T.lobby and not T.run_setup_open(),'the choice did not return to the lobby')
    assert(T.settings.deck=='b_blue' and T.settings.stake==1,'the chosen deck was not applied')
    assert(q.solo_choice==json.encode(G.PROFILES[G.SETTINGS.profile].last_choices or {}),'the Solo choice was changed')
    assert(#SMODS.RunSelect.Pages.deck_choice.pool==#G.P_CENTER_POOLS.Back,'the Solo deck pool was not restored')
    enter(64)
  elseif q.step==64 and q.clock>1 then
    capture('06c-lobby-chosen')
    enter(65)
  elseif q.step==65 and q.clock>.2 then
    -- Escape ends the visit too, without a choice.
    G.FUNCS.trinity_settings();G.FUNCS.exit_overlay_menu();T.run_setup_update()
    assert(not T.run_setup_open() and T.settings.deck=='b_blue')
    -- The classic New Run screen, for players who prefer it.
    local config=SMODS.config.vanilla_run_select
    SMODS.config.vanilla_run_select=true
    q.solo_memory=json.encode(G.PROFILES[G.SETTINGS.profile].MEMORY)
    G.FUNCS.trinity_settings();SMODS.config.vanilla_run_select=config
    enter(66)
  elseif q.step==66 and q.clock>1 then
    capture('06d-classic-screen')
    enter(67)
  elseif q.step==67 and q.clock>.2 then
    for i,c in ipairs(G.P_CENTER_POOLS.Back) do if c.key=='b_yellow' then G.FUNCS.change_viewed_back({to_key=i,to_val=c.name}) end end
    G.FUNCS.start_setup_run()
    assert(T.settings.deck=='b_blue' and T.menu_page=='lobby' and T.status~='','a locked deck reached the lobby')
    local config=SMODS.config.vanilla_run_select
    SMODS.config.vanilla_run_select=true;G.FUNCS.trinity_settings();SMODS.config.vanilla_run_select=config
    for i,c in ipairs(G.P_CENTER_POOLS.Back) do if c.key=='b_red' then G.FUNCS.change_viewed_back({to_key=i,to_val=c.name}) end end
    G.FUNCS.start_setup_run()
    assert(T.settings.deck=='b_red' and T.status=='','classic screen did not apply its deck')
    assert(q.solo_memory==json.encode(G.PROFILES[G.SETTINGS.profile].MEMORY),'the Solo memory was changed')
    T.mod.config.expert_menu=true
    G.FUNCS.trinity_rules()
    assert(G.OVERLAY_MENU:get_UIE_by_ID('trinity_advanced_settings'))
    G.FUNCS.trinity_advanced_settings()
    enter(7)
  elseif q.step==7 and q.clock>1 then
    capture('07-advanced-settings')
    enter(71)
  elseif q.step==71 and q.clock>.2 then
    T.mod.config.expert_menu=false
    G.FUNCS.trinity_lobby_menu()
    G.FUNCS.trinity_mode()
    enter(72)
  elseif q.step==72 and q.clock>1 then
    capture('07b-modes')
    enter(73)
  elseif q.step==73 and q.clock>.2 then
    G.FUNCS.trinity_lobby_menu();G.FUNCS.trinity_rules()
    enter(74)
  elseif q.step==74 and q.clock>1 then
    capture('07c-rules')
    enter(75)
  elseif q.step==75 and q.clock>.2 then
    G.FUNCS.trinity_run_details()
    enter(76)
  elseif q.step==76 and q.clock>1 then
    capture('07d-progress')
    enter(77)
  elseif q.step==77 and q.clock>.2 then
    G.FUNCS.trinity_lobby_menu();G.FUNCS.trinity_mode()
    G.FUNCS.trinity_mode_select_memory()
    G.FUNCS.trinity_rules()
    assert(G.OVERLAY_MENU:get_UIE_by_ID('memory_rounds_cycle'))
    enter(8)
  elseif q.step==8 and q.clock>1 then
    capture('08-memory-rules')
    enter(81)
  elseif q.step==81 and q.clock>.2 then
    assert(G.OVERLAY_MENU:get_UIE_by_ID('trinity_mode_guide'))
    G.FUNCS.trinity_mode_guide()
    enter(9)
  elseif q.step==9 and q.clock>1 then
    capture('09-memory-guide')
    enter(91)
  elseif q.step==91 and q.clock>.2 then
    G.FUNCS.trinity_rules()
    assert(G.OVERLAY_MENU:get_UIE_by_ID('memory_rounds_cycle'))
    T.leave()
    T.menu('root')
    write('menu-cleanup.json',{host=true,join=true,expert=true,invite=true,deck_stake=true,
      advanced=true,memory_rules=true,width=love.graphics.getWidth(),height=love.graphics.getHeight(),peers=0})
    enter(99)
  end
end

function T.menu_qa_update(dt)
  local q=T.qa;q.clock=q.clock+dt
  if q.clock>60 and q.step<99 then error('Menu QA timed out at '..q.step) end
  local function capture(name)
    love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/'..name..'.png',data:encode('png'):getString())end)
  end
  if q.step==0 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and G.TIMERS.REAL>3 then
    if q.request.language and not q.language_changed and G.SETTINGS.language~=q.request.language then
      q.language_changed=true;G.FUNCS.change_lang({config={ref_table=G.LANGUAGES[q.request.language]}});q.clock=0;return
    end
    if q.request.width and not q.sized then q.sized=true;assert(love.window.setMode(q.request.width,q.request.height,{resizable=true}));q.clock=0;return end
    G.FUNCS.trinity_open_coop()
    assert(T.menu_page=='host' and T.menu_buttons[1]=='trinity_host_menu' and T.menu_buttons[2]=='trinity_join_menu' and T.menu_buttons[#T.menu_buttons]=='trinity_update_menu','Co-op opens on Host with Join and Update in reach')
    q.step=1;q.clock=0
  elseif q.step==1 and q.clock>1 then
    capture('menu-root');q.step=11;q.clock=0
  elseif q.step==11 and q.clock>.1 then
    G.FUNCS.trinity_host_menu();assert(T.menu_page=='host');q.step=2;q.clock=0
  elseif q.step==2 and q.clock>1 then
    capture('menu-host');q.step=21;q.clock=0
  elseif q.step==21 and q.clock>.1 then
    G.FUNCS.trinity_join_menu();assert(T.menu_page=='join' and T.join_input);q.step=3;q.clock=0
  elseif q.step==3 and q.clock>1 then
    capture('menu-join');q.step=31;q.clock=0
  elseif q.step==31 and q.clock>.1 then
    local clipboard=love.system.getClipboardText()
    local is_down=love.keyboard.isDown
    local ok,err=pcall(function()
      love.system.setClipboardText(' z7-j9-tt ')
      love.keyboard.isDown=function(key,...)return key=='lctrl' or is_down(key,...)end
      love.keypressed('v')
      assert(T.join_input.code=='Z7J9TT','Ctrl+V did not paste the normalized lobby code')
    end)
    love.keyboard.isDown=is_down
    love.system.setClipboardText(clipboard)
    assert(ok,err)
    G.FUNCS.trinity_friends_menu()
    assert(T.menu_page=='friends')
    q.step=32;q.clock=0
  elseif q.step==32 and q.clock>.4 then
    capture('menu-steam-friends')
    q.step=33;q.clock=0
  elseif q.step==33 and q.clock>.1 then
    T.test_joker=8;G.FUNCS.trinity_content_menu();G.FUNCS.trinity_joker_help();q.step=4;q.clock=0
  elseif q.step==4 and q.clock>1 then
    capture('menu-joker-help');q.step=41;q.clock=0
  elseif q.step==41 and q.clock>.1 then
    G.FUNCS.trinity_create();assert(T.is_host() and #T.ids()==1 and T.menu_page=='lobby');q.step=5;q.clock=0
  elseif q.step==5 and q.clock>1 and T.short_code then
    capture('menu-lobby');q.step=51;q.clock=0
  elseif q.step==51 and q.clock>.1 then
    local code=assert(T.short_code);assert(#code==6 and T.lobby_code.normalize(code)==code)
    assert(T.registered_session_request,'Steam session-request callback must be registered')
    T.join_code(code);assert(not T.joining,'own code must not join itself')
    q.code_checked=false;q.find_attempts=0;q.step=52;q.clock=0
  elseif q.step==52 and q.clock>.8 and not q.find_waiting then
    q.find_waiting=true;q.find_attempts=q.find_attempts+1
    T.STEAMNET.directory_find(T.short_code,function(info,err)
      q.find_waiting=false;q.clock=0
      if info then
        assert(info.host==T.host and info.token==T.lobby and info.fingerprint==T.fingerprint(),'Steam directory resolved wrong lobby')
        q.code_checked=true;T.leave();T.menu('root');q.step=61
      elseif q.find_attempts>=5 then error('Real Steam short-code lookup failed: '..tostring(err)) end
    end)
  elseif q.step==61 and q.clock>2 then
    capture('menu-root');q.step=99;q.clock=0
    T.fs.write(q.request.output..'/menu-suite.json',json.encode({host_join_tabs=true,join_input=true,short_code_length=6,steam_directory_lookup=q.code_checked,
      session_callback_registered=true,ctrl_v=true,steam_friends_menu=true,joker_descriptions=#T.catalog,real_lobby_members=1,multiplayer_verified=false,
      width=love.graphics.getWidth(),height=love.graphics.getHeight(),language=G.SETTINGS.language}))
  end
end

-- Native setup/skin fixtures, not a multiplayer session or a played campaign.
function T.run_qa_update(dt)
  local q=T.qa;q.clock=q.clock+dt
  if q.clock>90 and q.step<99 then error('Run QA timeout at '..q.step) end
  local function capture(name)
    love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/'..name..'.png',data:encode('png'):getString())end)
  end
  local function launch()
    local c=q.cases[q.case]
    G.GAME.viewed_back=Back(G.P_CENTERS[c.deck]);G.FUNCS.start_run(nil,{stake=c.stake,seed='TRINITYQA'})
    q.step=5;q.clock=0
  end
  if q.step==0 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and G.TIMERS.REAL>3 then
    if q.request.language and not q.language_changed and G.SETTINGS.language~=q.request.language then
      q.language_changed=true;G.FUNCS.change_lang({config={ref_table=G.LANGUAGES[q.request.language]}});q.clock=0;return
    end
    if q.language_changed and q.clock<4 then return end
    if q.request.width and not q.sized then q.sized=true;assert(love.window.setMode(q.request.width,q.request.height,{resizable=true}));q.clock=0;return end
    T.create();T.coop_progress()
    -- Detached QA-only progress in TrinityQA; never awards an actual account win.
    T.progress=T.progression.new();T.progression.record(T.progress,{mode='classic',deck='b_red',stake=7},'qa-ui-only')
    T.settings={mode='classic',deck='b_red',stake=8,seed=''};T.menu('lobby');q.step=1;q.clock=0
  elseif q.step==1 and q.clock>1 then capture('run-settings');q.step=11;q.clock=0
  elseif q.step==11 and q.clock>.2 then G.FUNCS.trinity_run_details();q.step=2;q.clock=0
  elseif q.step==2 and q.clock>1 then capture('run-rules-gold');q.step=21;q.clock=0
  elseif q.step==21 and q.clock>.2 then
    local checks=0
    for row,d in ipairs(T.anime_skins) do
      G.SETTINGS.CUSTOM_DECK.Collabs[d.suit]='trinity_'..d.key
      for _,pal in ipairs({'lc','hc'}) do
        G.SETTINGS.colour_palettes[d.suit]=pal
        for _,front in pairs(G.P_CARDS) do if front.suit==d.suit then
          local atlas,pos=get_front_spriteinfo(front)
          if front.value=='Jack' or front.value=='Queen' or front.value=='King' then
            local x=({Jack=0,Queen=1,King=2})[front.value]
            assert(atlas==G.ASSET_ATLAS[pal=='lc' and 'trinity_anime_faces' or 'trinity_anime_faces_hc'] and pos.x==x and pos.y==row-1,'anime face atlas mismatch')
          else assert(atlas==G.ASSET_ATLAS['cards_'..(pal=='hc' and 2 or 1)],'numeric/Ace card changed') end
          checks=checks+1
        end end
      end
      G.SETTINGS.colour_palettes[d.suit]='lc'
    end
    assert(checks==104,'all 52 cards in both palettes required');q.skin_checks=checks
    G.FUNCS.overlay_menu({definition=create_UIBox_generic_options({back_func='trinity_settings',contents={{n=G.UIT.R,config={align='cm'},nodes={G.UIDEF.custom_deck_tab('Hearts')}}}})})
    q.step=3;q.clock=0
  elseif q.step==3 and q.clock>1 then capture('anime-native-hearts');q.step=31;q.clock=0
  elseif q.step==31 and q.clock>.2 then
    G.FUNCS.overlay_menu({definition=create_UIBox_generic_options({back_func='trinity_settings',contents={{n=G.UIT.R,config={align='cm'},nodes={G.UIDEF.custom_deck_tab('Spades')}}}})})
    q.step=4;q.clock=0
  elseif q.step==4 and q.clock>1 then capture('anime-native-spades');q.step=41;q.clock=0
  elseif q.step==41 and q.clock>.2 then
    T.leave();G.FUNCS.exit_overlay_menu();q.cases={}
    if q.request.ui_only then write('run-ui-suite.json',{skin_front_checks=q.skin_checks,menus=true,fixture_only=true});q.step=99;return end
    for i=1,8 do q.cases[#q.cases+1]={deck='b_red',stake=i} end
    for _,c in ipairs(G.P_CENTER_POOLS.Back) do if not c.mod and c.key~='b_red' then q.cases[#q.cases+1]={deck=c.key,stake=1} end end
    assert(#q.cases==22,'15 vanilla decks and eight stakes expected');q.case=1;q.results={};launch()
  elseif q.step==5 and G.STATE==G.STATES.BLIND_SELECT and G.blind_select and not G.CONTROLLER.locked then
    local c=q.cases[q.case];local m=G.GAME.modifiers
    assert(G.GAME.selected_back.effect.center.key==c.deck and G.GAME.stake==c.stake,'native setup mismatch')
    assert((m.no_blind_reward and m.no_blind_reward.Small or false)==(c.stake>=2),'Red Stake reward')
    assert((m.scaling or 1)==(c.stake>=6 and 3 or c.stake>=3 and 2 or 1),'Green/Purple native curve')
    assert((m.enable_eternals_in_shop or false)==(c.stake>=4),'Black eternal')
    assert((m.enable_perishables_in_shop or false)==(c.stake>=7),'Orange perishable')
    assert((m.enable_rentals_in_shop or false)==(c.stake>=8),'Gold rental')
    local discards=3+(c.deck=='b_red' and 1 or 0)-(c.stake>=5 and 1 or 0)
    assert(G.GAME.starting_params.discards==discards,'native deck/Blue discard budget')
    local native={}
    for _,ante in ipairs({1,2,4,8,10}) do
      local base=get_blind_amount(ante);assert(base>0)
      native[tostring(ante)]=base
      for n=2,4 do
        local factor=T.scaling.factor(n,ante,'classic')
        assert(math.abs(factor/n-(1+.05*(n-1)))<1e-10)
      end
    end
    q.current={deck=c.deck,stake=c.stake,native_amounts=native,scaling=m.scaling,discards=discards,
      cards=#G.playing_cards,ante_scaling=G.GAME.starting_params.ante_scaling}
    G.FUNCS.select_blind({UIBox=G.blind_select_opts.small,config={ref_table=G.P_BLINDS[G.GAME.round_resets.blind_choices.Small]}})
    q.step=6;q.clock=0
  elseif q.step==6 and G.STATE==G.STATES.SELECTING_HAND and #G.hand.cards>0 and not G.CONTROLLER.locked then
    local c=q.current
    assert(G.GAME.blind.chips==get_blind_amount(1)*G.GAME.blind.mult*G.GAME.starting_params.ante_scaling,'native target mismatch')
    if c.deck=='b_plasma' then assert(c.ante_scaling==2,'Plasma multiplier') end
    if c.deck=='b_black' then assert(G.GAME.round_resets.hands==3,'Black Deck hands') end
    if c.deck=='b_blue' then assert(G.GAME.round_resets.hands==5,'Blue Deck hands') end
    if c.deck=='b_abandoned' then assert(#G.playing_cards==40,'Abandoned Deck composition') end
    c.native_target=G.GAME.blind.chips;q.results[#q.results+1]=c
    write('native-run-cases.json',q.results)
    if q.case<#q.cases then q.case=q.case+1;launch()
    else
      local path=q.request.output..'/progress-check.jkr';local rec={kind='coop_progress_v1',owner='qa-isolated'}
      T.storage.write(path,{marker=1},rec);T.storage.write(path,{marker=2},rec)
      T.fs.write(path,'damaged')
      local saved,note=T.storage.load(path,rec);assert(saved and saved.marker==1 and note)
      assert(not T.storage.load(path,{kind=rec.kind,owner='other'}),'progress account isolation')
      write('run-suite.json',{native_run_cases=#q.results,skin_front_checks=q.skin_checks,progress_backup=true,progress_identity=true,
        fixture_only=true,multiplayer_verified=false,solo_profiles_isolated=true})
      q.step=99;G.FUNCS.go_to_menu()
    end
  end
end

-- Main-menu regression only: no checkpoint is loaded and no lobby/run is made.
function T.menu_feedback_qa_update(dt)
  local q=T.qa
  if q.step==99 then return end
  q.clock=q.clock+dt
  if q.clock>30 then error('Menu feedback QA timeout') end
  if q.step==0 and G.STAGE==G.STAGES.MAIN_MENU and G.MAIN_MENU_UI and G.TIMERS.REAL>3 then
    if q.request.width and not q.sized then
      q.sized=true;assert(love.window.setMode(q.request.width,q.request.height,{resizable=true}));q.clock=0;return
    end
    q.clipboard=love.system.getClipboardText()
    G.FUNCS.trinity_open_coop();G.FUNCS.trinity_join_menu();q.step=1;q.clock=0
  elseif q.step==1 and q.clock>.8 then
    local jiggle=G.ROOM.jiggle
    T.status='previous fixture error';love.system.setClipboardText('z7-j9-tt')
    G.FUNCS.trinity_paste_code()
    assert(T.join_input.code=='Z7J9TT' and T.status=='','Paste retained old error')
    assert(G.ROOM.jiggle==jiggle,'Paste jiggles room')
    assert(math.abs(G.OVERLAY_MENU.VT.y-G.OVERLAY_MENU.T.y)<.001,'Paste restarted slide')
    love.system.setClipboardText('?');G.FUNCS.trinity_paste_code()
    assert(T.status~='','Invalid code did not show error')
    assert(math.abs(G.OVERLAY_MENU.VT.y-G.OVERLAY_MENU.T.y)<.001,'Error restarted slide')
    q.step=2;q.clock=0
  elseif q.step==2 and q.clock>.5 then
    assert(T.status~='','Passive refresh erased error')
    G.FUNCS.trinity_recovery_menu();assert(T.status=='','Navigation retained error')
    T.error('Fixture: checkpoint could not be loaded');T.menu('recovery')
    assert(T.status~='','Recovery failure disappeared')
    q.step=3;q.clock=0
  elseif q.step==3 and q.clock>.5 then
    G.FUNCS.trinity_join_menu();assert(T.status=='','Recovery error followed back')
    G.FUNCS.trinity_recovery_menu();assert(T.status=='','Old error returned on reentry')
    G.FUNCS.trinity_join_menu();T.status='closed-page error'
    G.FUNCS.exit_overlay_menu();G.FUNCS.trinity_open_coop();assert(T.status=='','Reopen retained error')
    G.FUNCS.trinity_join_menu()
    love.graphics.captureScreenshot(function(data)T.fs.write(q.request.output..'/menu-feedback.png',data:encode('png'):getString())end)
    write('menu-feedback.json',{paste_code=true,invalid_code_error=true,navigation_clears=true,
      recovery_back_clears=true,reopen_clears=true,stationary_refresh=true,room_jiggle_unchanged=true,
      width=love.graphics.getWidth(),height=love.graphics.getHeight(),run_started=false,peers=0})
    love.system.setClipboardText(q.clipboard);G.FUNCS.exit_overlay_menu();T.status='';q.step=99
  end
end


-- Checks the real language switch, native objects, atlas slices and edition shaders.
function T.localization_art_qa_update(dt)
  local q=T.qa
  if q.step==99 then return end
  q.clock=q.clock+dt
  if q.clock>30 then error('Localization QA timed out at '..q.step) end
  if G.STAGE~=G.STAGES.MAIN_MENU or not G.MAIN_MENU_UI then return end
  local function next_step(step) q.step=step;q.clock=0 end
  local function capture(stem)
    love.graphics.captureScreenshot(function(data)
      assert(T.fs.write(q.request.output..'/'..stem..'.png',data:encode('png'):getString()))
    end)
  end
  if q.step==0 and G.TIMERS.REAL>6 then
    assert(love.window.setMode(1280,720,{resizable=true}))
    love.resize(love.graphics.getDimensions())
    q.locale_index=1
    q.base_fingerprint=T.fingerprint()
    next_step(1)
  elseif q.step==1 and q.clock>.2 then
    local language=T.languages[q.locale_index]
    G.FUNCS.change_lang({config={ref_table=assert(G.LANGUAGES[language])}})
    next_step(2)
  elseif q.step==2 and q.clock>1.9 then
    local language=T.languages[q.locale_index]
    assert(G.SETTINGS.language==language,'Language did not switch to '..language)
    assert(T.fingerprint()==q.base_fingerprint,'Fingerprint depends on the game language')
    local expected=T.load('localization/'..language..'.lua')
    for key,expect in pairs(expected.misc.dictionary) do
      assert(G.localization.misc.dictionary[key]==expect,'Missing UI text: '..language..' / '..key)
    end
    for set,objects in pairs(expected.descriptions) do
      for key,expected_desc in pairs(objects) do
        local desc=G.localization.descriptions[set][key]
        assert(desc and desc.name==expected_desc.name and #desc.text==#expected_desc.text,key)
        for i,line in ipairs(expected_desc.text)do assert(desc.text[i]==line,key..' / '..i)end
      end
    end
    for _,skin in ipairs(T.anime_skins) do
      assert(G.localization.misc.collabs[skin.suit]['trinity_'..skin.key]==T.loc('skin_'..skin.key),skin.key)
    end
    G.FUNCS.trinity_joker_help()
    q.results[#q.results+1]=language
    write('native-localization-progress.json',q.results)
    next_step(3)
  elseif q.step==3 and q.clock>.42 then
    capture('locale-'..T.languages[q.locale_index])
    q.locale_index=q.locale_index+1
    if q.locale_index<=#T.languages then next_step(1) else next_step(4) end
  elseif q.step==4 and q.clock>.3 then
    local rows={}
    local cols=6
    local scale=q.art_scale or 1
    G.SETTINGS.GRAPHICS.texture_scaling=scale
    G:set_render_settings()
    SMODS.Atlases.trinity_regular_jokers:inject()
    local expected=assert(G.ASSET_ATLAS.trinity_regular_jokers)
    assert(expected.image:getPixelWidth()==426*scale and expected.image:getPixelHeight()==380*scale,'Atlas dimensions')
    local editions={'foil','holo','polychrome','negative'}
    local function add_row(defs,edition_preview)
      local area=CardArea(0,0,10.5,1.6,{card_limit=cols,type='title_2',highlight_limit=0})
      for i,d in ipairs(defs) do
        local key='j_trinity_'..d[1]
        local center=assert(G.P_CENTERS[key])
        local card=Card(0,0,G.CARD_W*.70,G.CARD_H*.70,nil,center,{bypass_discovery_center=true})
        assert(center.atlas==expected.key and card.children.center.atlas==expected,key)
        local edition=edition_preview and editions[i-1]
        if edition then
          card:set_edition({[edition]=true},true,true)
          assert(card.edition and card.edition[edition],edition)
        end
        area:emplace(card)
      end
      rows[#rows+1]={n=G.UIT.R,config={align='cm'},nodes={{n=G.UIT.O,config={object=area}}}}
    end
    for offset=0,3 do
      local defs={}
      for i=1,cols do defs[i]=T.catalog[offset*cols+i] end
      add_row(defs,false)
    end
    if scale==2 then
      add_row({T.catalog[1],T.catalog[2],T.catalog[4],T.catalog[14],T.catalog[20]},true)
    end
    love.mouse.setPosition(25,25)
    T.menu_overlay({definition=create_UIBox_generic_options({back_func='exit_overlay_menu',contents=rows})})
    next_step(5)
  elseif q.step==5 and q.clock>1 then
    capture('native-jokers-'..(q.art_scale or 1)..'x')
    if not q.art_scale then q.art_scale=2;next_step(4) else
      write('native-localization-art.json',{languages=q.results,atlas_cells=#T.catalog,texture_scales={1,2},
        editions={'foil','holo','polychrome','negative'},peers=0})
      next_step(99)
    end
  end
end
