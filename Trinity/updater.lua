local T=TRINITY
local json=require('json')
-- In-game update check. The mod never talks to GitHub itself: the installed Setup
-- owns login, checksums, backups and the atomic replace, and writes one JSON
-- result into Balatro's save directory. Public releases need no login; the helper
-- tries anonymous access first and only falls back to the stored GitHub login.
local U={state='idle',message='',started=0,code=nil}
T.updater=U

local function now() return (G and G.TIMERS and G.TIMERS.REAL) or os.time() end
local function platform()
  if love and love.system and love.system.getOS then return love.system.getOS() end
  return jit and jit.os or 'Unknown'
end
function U.quote(value) return '"'..tostring(value):gsub('"','')..'"' end
function U.shell()
  return type(os)=='table' and type(os.execute)=='function'
end
function U.save_directory()
  if love and love.filesystem and love.filesystem.getSaveDirectory then return love.filesystem.getSaveDirectory() end
  return nil
end
function U.result_path()
  local dir=U.save_directory()
  return dir and (dir..'/Trinity/update-result.json') or nil
end
function U.exists(path)
  if not path then return false end
  local file=io and io.open and io.open(path,'rb')
  if file then file:close();return true end
  return false
end
-- Returns the helper description written by the installer, or nil when the mod
-- was copied by hand and no updater is available.
function U.info()
  if U.cached then return U.cached end
  -- Retry a missing helper every couple of seconds instead of caching the miss
  -- for the whole session; a re-run setup must be picked up without a restart.
  if U.cached==false and math.abs(now()-(U.info_at or 0))<2 then return nil end
  U.info_at=now();U.cached=false
  local text=love and love.filesystem and love.filesystem.read and love.filesystem.read('Trinity/updater.json')
  if not text then return nil end
  local ok,data=pcall(json.decode,text)
  if not ok or type(data)~='table' then return nil end
  if type(data.helper)~='string' or data.helper=='' then return nil end
  if not U.exists(data.helper) then return nil end
  U.cached=data
  return data
end
function U.reset_cache() U.cached=nil end
function U.command(mode,extra)
  local info=U.info()
  if not info then return nil,'unavailable' end
  if not U.shell() then return nil,'shell' end
  local path=U.result_path()
  if not path then return nil,'unavailable' end
  local args=' '..mode..' '..U.quote(path)
  if extra and extra~='' then args=args..' '..extra end
  if platform()=='OS X' then
    return U.quote(info.helper)..args..' >/dev/null 2>&1 &'
  end
  return 'start "" '..U.quote(info.helper)..args
end
function U.launch(mode,extra)
  local command,reason=U.command(mode,extra)
  if not command then return nil,reason end
  local ok=os.execute(command)
  return ok and true or false
end
function U.clear_result()
  if love and love.filesystem and love.filesystem.remove then
    pcall(love.filesystem.remove,'Trinity/update-result.json')
  end
end
function U.check()
  U.message='';U.code=nil;U.polled=nil;U.clear_result()
  local ok,reason=U.launch('--check-update')
  U.state=ok and 'checking' or 'error'
  U.reason=reason
  U.started=now()
  return ok
end
function U.login()
  U.clear_result();U.code=nil;U.polled=nil
  local ok,reason=U.launch('--login-update')
  U.state=ok and 'login' or 'error'
  U.reason=reason
  U.started=now()
  return ok
end
-- The helper waits for Balatro to exit, installs, then restarts the game through
-- Steam. The mod quits immediately so the files are not in use.
function U.install()
  if U.state~='available' then return false end
  U.polled=nil
  local ok,reason=U.launch('--apply-update','--wait-exit')
  U.state=ok and 'installing' or 'error'
  U.reason=reason
  U.started=now()
  if ok and love and love.event and love.event.quit then love.event.quit() end
  return ok
end
local function version_numbers(text)
  local base=tostring(text or ''):gsub('^v','')
  base=base:match('^([^-+]*)') or base
  local out={}
  for part in base:gmatch('%d+') do out[#out+1]=tonumber(part) end
  return out
end
-- A release older than the running build must never be offered as an update.
local function newer_than_local(release)
  local left=version_numbers(release)
  local right=version_numbers(TRINITY and TRINITY.version)
  if #right==0 then return true end
  for i=1,3 do
    local a,b=left[i] or 0,right[i] or 0
    if a~=b then return a>b end
  end
  return false
end
local function apply(data)
  if type(data)~='table' then return end
  if data.code then U.code=tostring(data.code);U.state='login' end
  if data.needsLogin then U.state='login_needed';return end
  if data.state=='running' then
    -- Progress from a check or login must not be labelled as an installation.
    U.message=data.message or ''
    if U.state~='checking' and U.state~='login' and U.state~='installing' then U.state='installing' end
    return
  end
  if data.error or data.state=='error' then U.state='error';U.message=tostring(data.error or '');return end
  if data.ok==true then
    if data.available~=nil then
      U.remote_version=data.release
      U.local_version=data.installed or (TRINITY and TRINITY.version)
      if data.available and data.release and not newer_than_local(data.release) then
        U.state='current';U.local_version=TRINITY and TRINITY.version or U.local_version
      else
        U.state=data.available and 'available' or 'current'
      end
    else
      -- A completed login or install returns ok; offer a fresh check.
      U.state='idle';U.code=nil
    end
  end
end
function U.update(dt)
  if U.state~='checking' and U.state~='login' and U.state~='installing' then return end
  -- A check is quick, but the browser login needs room for the user.
  local limit=(U.state=='login' or U.state=='installing') and 960 or 45
  if now()-U.started>limit then
    U.state='error';U.reason='timeout';return
  end
  -- The helper writes a few kilobytes; four reads a second are plenty.
  if U.polled and math.abs(now()-U.polled)<0.25 then return end
  U.polled=now()
  local text=love and love.filesystem and love.filesystem.read and love.filesystem.read('Trinity/update-result.json')
  if not text then return end
  local ok,data=pcall(json.decode,text)
  if not ok then return end
  apply(data)
end
function U.signature()
  return tostring(U.state)..':'..tostring(U.message)..':'..tostring(U.code)
    ..':'..tostring(U.remote_version)..':'..tostring(U.local_version)..':'..tostring(U.reason)
end
function U.status_text()
  local state=U.state
  if state=='checking' then return T.loc('update_checking') end
  if state=='current' then return T.loc('update_current',U.local_version or '') end
  if state=='available' then return T.loc('update_available',U.remote_version or '') end
  if state=='login_needed' then return T.loc('update_login_needed') end
  if state=='login' then
    if U.code then return T.loc('update_login_code',U.code) end
    return T.loc('update_login_wait')
  end
  if state=='installing' then return T.loc('update_installing') end
  if state=='error' then
    if U.reason=='unavailable' then return T.loc('update_unavailable') end
    if U.reason=='shell' then return T.loc('update_no_shell') end
    if U.reason=='timeout' then return T.loc('update_timeout') end
    return U.message~='' and U.message or T.loc('update_error')
  end
  return T.loc('update_idle')
end
-- A helper that failed after the game quit wrote its error before relaunching.
-- Show it once on the next start instead of silently keeping the old version.
function U.resume()
  local text=love and love.filesystem and love.filesystem.read and love.filesystem.read('Trinity/update-result.json')
  if not text then return end
  local ok,data=pcall(json.decode,text)
  if ok and type(data)=='table' and (data.error or data.state=='error') then
    U.state='error';U.message=tostring(data.error or '')
  end
  U.clear_result()
end
U.resume()
return U
