-- In-game updater bridge: command construction, result handling and guards.
return function(test)
  local helper='C:\\Games\\TRINITY-Setup.exe'
  -- The .NET test host has no Balatro json module; flat result objects are enough.
  local function json_decode(text)
    local data={}
    for key,raw in text:gmatch('"([%w_]+)"%s*:%s*([^,}]+)') do
      raw=raw:match('^%s*(.-)%s*$')
      if raw=='true' then data[key]=true
      elseif raw=='false' then data[key]=false
      elseif raw:sub(1,1)=='"' then data[key]=raw:sub(2,-2)
      else data[key]=tonumber(raw) end
    end
    return data
  end
  local function json_encode(value)
    local parts={}
    for key,item in pairs(value) do
      parts[#parts+1]='"'..key..'":'..(type(item)=='string' and ('"'..item..'"') or tostring(item))
    end
    return '{'..table.concat(parts,',')..'}'
  end
  package.loaded.json={decode=json_decode,encode=json_encode}
  local function fixture(os_name)
    local files={['Trinity/updater.json']=json_encode({schema=1,helper=helper,tag='v0.4.14-dev',version='0.4.14-dev'})}
    local commands={}
    local quit=false
    local env={
      TRINITY={loc=function(key,...) local text=key;if select('#',...)>0 then text=text..'('..table.concat({...},',')..')' end;return text end},
      G={TIMERS={REAL=0}},
      love={
        system={getOS=function() return os_name or 'Windows' end},
        filesystem={
          getSaveDirectory=function() return 'C:/save' end,
          read=function(path) return files[path] end,
          remove=function(path) files[path]=nil;return true end,
        },
        event={quit=function() quit=true end},
      },
      io={open=function(path) if path==helper then return {close=function() end} end return nil end},
    }
    local previous_os=os.execute
    os.execute=function(command) commands[#commands+1]=command;return true end
    local previous={TRINITY=TRINITY,G=G,love=love,io=io,os=os}
    for key,value in pairs(env) do _G[key]=value end
    local module=assert(loadfile('Trinity/updater.lua'))()
    module.reset_cache()
    local function restore()
      os.execute=previous_os
      for key,value in pairs(previous) do _G[key]=value end
    end
    return module,files,commands,function() return quit end,restore
  end

  test('the updater launches the installed helper with a JSON result path',function()
    local U,_,commands,_,restore=fixture('Windows')
    assert(U.check())
    assert(#commands==1)
    assert(commands[1]:find('start ""',1,true))
    assert(commands[1]:find('--check-update',1,true))
    assert(commands[1]:find('update%-result%.json'))
    assert(U.state=='checking')
    restore()
  end)

  test('macOS launches the helper in the background',function()
    local U,_,commands,_,restore=fixture('OS X')
    assert(U.check())
    assert(commands[1]:find('&$'))
    assert(not commands[1]:find('start'))
    restore()
  end)

  test('a missing helper reports an unavailable updater',function()
    local U,files,commands,_,restore=fixture()
    files['Trinity/updater.json']=nil;U.reset_cache()
    assert(not U.check())
    assert(U.state=='error' and U.reason=='unavailable')
    assert(#commands==0)
    restore()
  end)

  test('a shell-less environment refuses instead of pretending',function()
    local U,_,_,_,restore=fixture()
    local saved=os.execute;os.execute=nil
    assert(not U.check())
    assert(U.state=='error' and U.reason=='shell')
    os.execute=saved
    restore()
  end)

  test('an available release carries both versions',function()
    local U,files,_,_,restore=fixture()
    assert(U.check())
    files['Trinity/update-result.json']=json_encode({schema=1,ok=true,available=true,release='v0.4.15-dev',installed='v0.4.14-dev'})
    U.update(0)
    assert(U.state=='available' and U.remote_version=='v0.4.15-dev' and U.local_version=='v0.4.14-dev')
    assert(U.status_text():find('update_available',1,true))
    restore()
  end)

  test('an up-to-date release is not offered as an update',function()
    local U,files,_,_,restore=fixture()
    assert(U.check())
    files['Trinity/update-result.json']=json_encode({schema=1,ok=true,available=false,release='v0.4.14-dev',installed='v0.4.14-dev'})
    U.update(0)
    assert(U.state=='current')
    restore()
  end)

  test('a private release without login asks for the browser login',function()
    local U,files,_,_,restore=fixture()
    assert(U.check())
    files['Trinity/update-result.json']=json_encode({schema=1,ok=false,needsLogin=true})
    U.update(0)
    assert(U.state=='login_needed')
    restore()
  end)

  test('the login mode shows the device code and completes',function()
    local U,files,commands,_,restore=fixture()
    assert(U.login())
    assert(commands[1]:find('--login-update',1,true))
    files['Trinity/update-result.json']=json_encode({schema=1,ok=false,state='login',code='ABCD-1234'})
    U.update(0)
    assert(U.state=='login' and U.code=='ABCD-1234')
    files['Trinity/update-result.json']=json_encode({schema=1,ok=true,state='login'})
    U.update(0)
    assert(U.state=='idle' and not U.code)
    restore()
  end)

  test('a helper error is shown verbatim',function()
    local U,files,_,_,restore=fixture()
    assert(U.check())
    files['Trinity/update-result.json']=json_encode({schema=1,ok=false,state='error',error='Checksum mismatch'})
    U.update(0)
    assert(U.state=='error' and U.message=='Checksum mismatch')
    restore()
  end)

  test('installing is refused unless an update is available',function()
    local U,_,_,_,restore=fixture()
    assert(not U.install())
    assert(U.state=='idle')
    restore()
  end)

  test('installing launches the waiting helper and quits the game',function()
    local U,files,commands,quit,restore=fixture()
    assert(U.check())
    files['Trinity/update-result.json']=json_encode({schema=1,ok=true,available=true,release='v0.4.15-dev',installed='v0.4.14-dev'})
    U.update(0)
    assert(U.install())
    local apply
    for _,command in ipairs(commands) do if command:find('--apply-update',1,true) then apply=command end end
    assert(apply and apply:find('--wait%-exit'))
    assert(quit())
    assert(U.state=='installing')
    restore()
  end)

  test('a silent helper times out instead of hanging the menu',function()
    local U,_,_,_,restore=fixture()
    G.TIMERS.REAL=0
    assert(U.check())
    G.TIMERS.REAL=60
    U.update(0)
    assert(U.state=='error' and U.reason=='timeout')
    restore()
  end)
end
