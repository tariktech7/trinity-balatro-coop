TRINITY={mod=SMODS.current_mod,version='0.5.12-dev',status='',members={},invites={},in_run=false}
TRINITY.id=TRINITY.mod.id
local T=TRINITY
T.fs=require('SMODS.nativefs')
T.languages={'en-us','de','es_419','es_ES','fr','id','it','ja','ko','nl','pl','pt_BR','ru','zh_CN','zh_TW'}
function T.load(file)
  local chunk,err=SMODS.load_file(file,T.id)
  assert(chunk,'TRINITY load '..file..': '..tostring(err));return chunk()
end
function T.debug(fmt,...) sendInfoMessage(string.format(fmt,...),'TRINITY') end
T.sy=T.load('synergy.lua')
T.X=T.load('transactions.lua')
T.coop=T.load('coop.lua')
T.A=T.load('authority.lua')
T.scaling=T.load('scaling.lua')
T.progression=T.load('progression.lua')
T.flow=T.load('flow.lua')
T.recovery=T.load('recovery.lua')
T.preview=T.load('preview.lua')
T.visual=T.load('visual.lua')
T.sequence=T.load('sequence.lua')
T.lobby_code=T.load('lobby_code.lua')
T.Memory=T.load('memory.lua')
T.translate=T.load('messages.lua')
function T.message(msg) return T.translate(msg,G.localization.misc.dictionary) end
function T.chain_name(name)
  for _,chain in ipairs(T.sy.chains) do
    if name==chain.name then return T.loc('chain_'..chain.key) end
  end
  return name
end
T.elect=T.load('handover.lua')
T.load('net/steam.lua')
T.load('session.lua')
T.updater=T.load('updater.lua')
T.storage=T.load('storage.lua')
T.memory_history=T.load('memory_history.lua')
T.load('run_progress.lua')
T.load('gameplay.lua')
T.load('content.lua')
T.load('blinds.lua')
T.load('skins.lua')
T.load('ui_kit.lua')
T.load('ui.lua')
T.load('new_run.lua')
T.load('run_setup.lua')
T.load('motion.lua')
T.load('preview_ui.lua')
T.load('presentation.lua')
T.load('tally.lua')
T.load('qa.lua')
T.load('coop_solo.lua')
T.load('handshake.lua')
T.load('coop_runtime.lua')
T.load('coop_ui.lua')
T.load('memory_runtime.lua')
T.load('memory_ui.lua')
T.debug('Loaded native mod %s; Steamodded %s',T.version,SMODS.version)
