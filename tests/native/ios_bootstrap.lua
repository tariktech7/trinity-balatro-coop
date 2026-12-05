return function(test)
  test('iOS bootstrap upgrades old mods and preserves the user LAN config', function()
    local source=assert(io.open('tools/Embed-IosMods.py','rb')):read('*a')
    local helper=assert(source:match('HELPER = """(.-)"""'), 'HELPER block not found')
    local files, dirs = {}, {}
    local function add(path, data)
      files[path] = data
      local parent = path:match('^(.*)/[^/]+$')
      while parent and parent ~= '' do dirs[parent] = true; parent = parent:match('^(.*)/[^/]+$') end
    end
    local ui_marker='local scale = (G and G.CANV_SCALE) or 1\n'
    add('bootstrap/MODS-COUNT.txt', '4\n')
    add('bootstrap/Trinity/Trinity.json', '{"version":"0.4.19-dev"}\n')
    add('bootstrap/Mods/Trinity/Trinity.json', '{"version":"0.4.19-dev"}\n')
    add('bootstrap/Mods/Trinity/lan.json', '{"enabled":true,"name":"Player"}\n')
    add('bootstrap/Mods/smods/manifest.json', '{}\n')
    add('bootstrap/Mods/smods/src/ui.lua', ui_marker)
    add('Mods/Trinity/Trinity.json', '{"version":"0.4.16-dev"}\n')
    add('Mods/Trinity/lan.json', '{"enabled":true,"name":"Mine"}\n')
    add('Mods/smods/manifest.json', '{}\n')
    add('Mods/smods/src/ui.lua', ui_marker)

    local function children(path)
      local prefix=path..'/'; local found={}
      for name in pairs(files) do
        if name:sub(1,#prefix)==prefix then
          local rest=name:sub(#prefix+1); local child=rest:match('^([^/]+)')
          if child then found[child]=true end
        end
      end
      local list={}; for name in pairs(found) do list[#list+1]=name end; table.sort(list); return list
    end
    local savedLove=love
    love={filesystem={
      getSaveDirectory=function() return '/save/game' end,
      getInfo=function(path, kind)
        if files[path] then return {type='file'} end
        if dirs[path] then return {type='directory'} end
        return nil
      end,
      getDirectoryItems=children,
      read=function(path) return files[path] end,
      write=function(path, data) files[path]=data; return true end,
      createDirectory=function(path) dirs[path]=true; return true end,
      remove=function(path) files[path]=nil; dirs[path]=nil; return true end,
    }}
    local bootstrap=assert(loadstring(helper..'\nreturn trinity_bootstrap_mods'))()
    assert(bootstrap()==true)
    assert(files['Mods/Trinity/Trinity.json']:find('0.4.19-dev',1,true))
    assert(files['Mods/Trinity/lan.json']:find('Mine',1,true))
    assert(files['Mods/smods/src/ui.lua']==ui_marker)
    assert(files['Mods/TRINITY-bootstrap.txt']:find('copied=4',1,true))
    assert(bootstrap()==false)
    files['Mods/Trinity/lan.json']=nil
    assert(bootstrap()==true)
    assert(files['Mods/Trinity/lan.json']:find('"enabled":true',1,true))
    love=savedLove
  end)
end
