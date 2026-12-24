-- Deck and stake for the team are chosen on the game's own New Run screen: the
-- same cards, descriptions, stake chips, win stickers and locks as in Solo.
-- Only its last button differs. It hands the choice to the lobby.
local T=TRINITY
local setup
local function profile() return G.PROFILES[G.SETTINGS.profile] end
local function vanilla(pool)
  local list={}
  for _,center in ipairs(pool) do if not center.mod then list[#list+1]=center end end
  return list
end
local function stake_index(key)
  for i=1,8 do if G.P_CENTER_POOLS.Stake[i].key==key then return i end end
  return 1
end
local function close()
  local s=setup;setup=nil
  if not s then return end
  if s.new then
    local I=SMODS.RunSelect.Internals
    I.pages=s.pages;I.current_page=1
    SMODS.RunSelect.Pages.deck_choice.pool,SMODS.RunSelect.Pages.stake_choice.pool=s.decks,s.stakes
  else
    local memory=profile().MEMORY;memory.deck,memory.stake=s.deck,s.stake
    G.run_setup_seed=nil;G.setup_seed=''
  end
end
local function apply(deck,stake,seed)
  if SMODS.RunSelect then SMODS.RunSelect.Functions.clean_up() end
  close()
  if T.can_edit_run() then
    local choice={mode='classic',deck=deck,stake=1}
    local ok,err=T.validate_run_settings(choice)
    if ok then
      T.settings.deck=deck;T.settings.stake=math.max(1,math.min(stake,T.coop_stake_limit(deck)));T.settings.seed=seed or ''
      T.publish()
    else T.status=T.message(err) end
  end
  T.menu('lobby')
end
-- Everything the native screen calls "Play" reads as "Apply" for this visit.
local function relabel(key,fn,...)
  local words=G.localization.misc.dictionary
  local before=words[key];words[key]=T.loc('setup_apply')
  local result={pcall(fn,...)}
  words[key]=before
  if not result[1] then error(result[2],0) end
  return result[2]
end
local function use_new_screen()
  return SMODS.RunSelect and G.UIDEF.run_select_galdur
    and not (SMODS.config.vanilla_run_select and #SMODS.RunSelect.Internals.pages==2)
end
function T.run_setup_menu()
  if not T.can_edit_run() then return end
  close()
  local s=T.settings
  local stake=math.max(1,math.min(s.stake or 1,T.coop_stake_limit(s.deck)))
  local memory=profile()
  local body
  if use_new_screen() then
    local pages=SMODS.RunSelect.Pages
    setup={new=true,pages=SMODS.RunSelect.Internals.pages,decks=pages.deck_choice.pool,stakes=pages.stake_choice.pool}
    SMODS.RunSelect.Internals.pages={'deck_choice','stake_choice'}
    pages.deck_choice.pool=vanilla(G.P_CENTER_POOLS.Back)
    local stakes={};for i=1,8 do stakes[i]=G.P_CENTER_POOLS.Stake[i] end
    pages.stake_choice.pool=stakes
    -- The screen opens on the last Solo choice; show the lobby's instead.
    local solo=memory.last_choices
    memory.last_choices={deck_choice=s.deck,stake_choice=G.P_CENTER_POOLS.Stake[stake].key}
    local ok,result=pcall(G.UIDEF.run_select_galdur,'New Run')
    memory.last_choices=solo
    if not ok then close();error(result,0) end
    body=result
  else
    setup={deck=memory.MEMORY.deck,stake=memory.MEMORY.stake}
    memory.MEMORY.deck=G.P_CENTERS[s.deck].name;memory.MEMORY.stake=stake
    G.run_setup_seed=nil
    local ok,result=pcall(relabel,'b_play_cap',G.UIDEF.run_setup_option,'New Run')
    if not ok then close();error(result,0) end
    body=result
  end
  T.menu_overlay({definition=create_UIBox_generic_options({back_func='trinity_setup_back',contents={
    {n=G.UIT.R,config={align='cm',padding=0,draw_layer=1},nodes={
      {n=G.UIT.O,config={id='trinity_run_setup',object=UIBox{definition=body,config={offset={x=0,y=0}}}}}}}}})})
  setup.box=G.OVERLAY_MENU
end
G.FUNCS.trinity_settings=function() T.status='';T.run_setup_menu() end
G.FUNCS.trinity_setup_back=function()
  if SMODS.RunSelect then SMODS.RunSelect.Functions.clean_up() end
  close();T.menu('lobby')
end
-- Escape or another menu ends the visit without a choice.
function T.run_setup_update()
  if setup and setup.box and G.OVERLAY_MENU~=setup.box then close() end
end
function T.run_setup_open() return setup~=nil end
if SMODS.RunSelect then
  local F=SMODS.RunSelect.Functions
  local start=F.start_run
  function F.start_run(...)
    if not setup then return start(...) end
    local c=SMODS.RunSelect.Setup.choices
    return apply(c.deck_choice or 'b_red',stake_index(c.stake_choice),c.enable_seed and c.seed or '')
  end
  local nav=F.nav_bar
  function F.nav_bar(...)
    if not setup then return nav(...) end
    local choices=SMODS.RunSelect.Setup.choices
    choices.seed=T.settings.seed or '';choices.enable_seed=choices.seed~='' or nil
    SMODS.RunSelect.Colours.seed_input=choices.enable_seed and HEX('3FC7EB') or copy_table(G.C.UI.TEXT_INACTIVE)
    local bar=nav(...)
    bar.nodes[#bar.nodes]=nil -- "Last run" would start a Solo run
    return bar
  end
  local update=F.update_nav_bar
  function F.update_nav_bar(...)
    if not setup then return update(...) end
    return relabel('run_select_play',update,...)
  end
  local can_change=G.FUNCS.run_select_can_change_page
  G.FUNCS.run_select_can_change_page=function(...)
    if not setup then return can_change(...) end
    return relabel('run_select_play',can_change,...)
  end
end
local start_setup=G.FUNCS.start_setup_run
G.FUNCS.start_setup_run=function(...)
  if not setup or setup.new then return start_setup(...) end
  local memory=profile().MEMORY
  return apply(get_deck_from_name(memory.deck).key,memory.stake or 1,G.run_setup_seed and G.setup_seed or '')
end
