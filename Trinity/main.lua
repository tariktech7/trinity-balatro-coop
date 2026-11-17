TRINITY={mod=SMODS.current_mod,version='0.3.0-dev',status='',members={},invites={},in_run=false}
TRINITY.id=TRINITY.mod.id
local T=TRINITY
T.show_mode=T.mod.config and T.mod.config.show_mode or 'full'
if T.show_mode~='full' and T.show_mode~='short' and T.show_mode~='off' then T.show_mode='full' end
T.fs=require('SMODS.nativefs')
function T.load(file)
  local chunk,err=SMODS.load_file(file,T.id)
  assert(chunk,'TRINITY load '..file..': '..tostring(err));return chunk()
end
function T.debug(fmt,...) sendInfoMessage(string.format(fmt,...),'TRINITY') end
T.sy=T.load('synergy.lua')
T.X=T.load('transactions.lua')
T.A=T.load('authority.lua')
T.scaling=T.load('scaling.lua')
T.progression=T.load('progression.lua')
T.flow=T.load('flow.lua')
T.preview=T.load('preview.lua')
T.visual=T.load('visual.lua')
T.lobby_code=T.load('lobby_code.lua')
T.translate=T.load('messages.lua')
function T.message(msg) return T.translate(msg,G.SETTINGS.language) end
T.load('net/steam.lua')
T.load('session.lua')
T.storage=T.load('storage.lua')
T.load('run_progress.lua')
T.load('gameplay.lua')
T.load('content.lua')
T.load('blinds.lua')
T.load('skins.lua')
T.load('ui.lua')
T.load('preview_ui.lua')
T.load('qa.lua')
T.debug('Loaded native mod %s; Steamodded %s',T.version,SMODS.version)
