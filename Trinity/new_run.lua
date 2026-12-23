-- "New Run" inside co-op is a team decision: everyone agrees, then the host
-- starts a fresh run for the same lobby. Nobody leaves and nobody is removed.
local T=TRINITY
local menu_box,prompted,menu_votes
local function text(s,scale,colour)return {n=G.UIT.T,config={text=tostring(s),scale=scale or .3,colour=colour or G.C.WHITE,shadow=true}}end
local function row(nodes)return {n=G.UIT.R,config={align='cm',padding=.07},nodes=nodes}end
local function button(fn,label,colour)return UIBox_button{button=fn,label={label},minw=5,minh=.6,scale=.4,colour=colour}end
local function over()return G.STATE==G.STATES.GAME_OVER end
local function unanimous()
  if not T.new_run_votes then return false end
  for id,m in pairs(T.members)do if not T.new_run_votes[id]or not m.connected then return false end end
  return true
end
-- Host only. Answers the public votes; a refusal withdraws the whole proposal.
function T.new_run_vote(from,value)
  if not T.is_host()or not T.in_run or not T.authority or not T.members[from]then return nil,'All players must be ready and connected'end
  if value~=true then T.new_run_votes=nil;return true end
  T.new_run_votes=T.new_run_votes or {};T.new_run_votes[from]=true
  if unanimous()then return T.restart_run()end
  return true
end
local function signature()
  local parts={tostring(over())}
  for _,id in ipairs(T.ids())do parts[#parts+1]=id..tostring(T.new_run_votes and T.new_run_votes[id])..tostring(T.members[id].connected)end
  return table.concat(parts,'|')
end
function T.new_run_menu()
  if not T.active()then return end
  local votes=T.new_run_votes or {}
  local nodes={row({text(T.loc('new_run_title'),.5,G.C.GREEN)})}
  for _,line in ipairs(T.ui_lines(T.loc('new_run_help'),52))do nodes[#nodes+1]=row({text(line,.32)})end
  for _,id in ipairs(T.ids())do
    nodes[#nodes+1]=row({text(tostring(T.members[id].name or '?')..' - '..T.loc(votes[id]and 'vote_accepted'or 'vote_queued'),.32,votes[id]and G.C.GREEN or G.C.UI.TEXT_INACTIVE)})
  end
  if not votes[T.me]then nodes[#nodes+1]=button('trinity_new_run_yes',T.loc('new_run_yes'),G.C.GREEN)end
  if next(votes)then nodes[#nodes+1]=button('trinity_new_run_no',T.loc('new_run_no'),G.C.RED)end
  -- After a defeat there is no table to go back to.
  if over()then nodes[#nodes+1]=button('go_to_menu',localize('b_main_menu'),G.C.ORANGE)end
  G.SETTINGS.paused=true
  T.menu_overlay{definition=create_UIBox_generic_options{no_back=over(),no_esc=over(),back_func='exit_overlay_menu',contents=nodes}}
  if over()then G.OVERLAY_MENU.config.no_esc=true end
  menu_box=G.OVERLAY_MENU;menu_votes=next(votes)~=nil;T.new_run_signature=signature()
end
function G.FUNCS.trinity_new_run_yes()T.request('new_run',{run=T.run_id,value=true});T.new_run_menu()end
function G.FUNCS.trinity_new_run_no()T.request('new_run',{run=T.run_id,value=false});if over()then T.new_run_menu()else G.FUNCS.exit_overlay_menu()end end
-- Every native way to a new run: pause menu, win and defeat screen, held key.
for _,name in ipairs({'setup_run','notify_then_setup_run','start_setup_run'})do
  local original=G.FUNCS[name]
  G.FUNCS[name]=function(e,...)
    if not T.active()then return original(e,...)end
    if T.rearm_button then T.rearm_button(e)end
    return T.new_run_menu()
  end
end
function T.new_run_update()
  if not T.active()or T.restarting then prompted=nil;menu_box=nil;return end
  -- A seat that reconnects completes a vote that was already unanimous.
  if T.is_host()and not T.pending_run and unanimous()then T.restart_run()end
  local open=menu_box and G.OVERLAY_MENU==menu_box
  if open then
    -- Somebody refused: the question is settled, so the table comes back.
    if menu_votes and not(T.new_run_votes and next(T.new_run_votes))and not over()then
      menu_box=nil;prompted=nil;G.FUNCS.exit_overlay_menu();return
    end
    if T.new_run_signature~=signature()then T.new_run_menu()end
    return
  end
  if not T.new_run_votes or not next(T.new_run_votes)then prompted=nil;return end
  -- Ask each teammate once; whoever closes the question can reopen it with New Run.
  if prompted or T.new_run_votes[T.me]or T.local_scoring or G.CONTROLLER.locked then return end
  if G.OVERLAY_MENU and not over()then return end
  prompted=true;T.new_run_menu()
end
