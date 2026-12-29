-- Local native snapshots only. No network object is evaluated as Lua.
local T=TRINITY
local P={}
-- Raise this only when an older checkpoint can no longer be read, and convert
-- the old layout in read_one instead of dropping the run.
P.format=1
local function replace(from,to)
  if love.system.getOS()=='Windows' then
    local ffi=require('ffi')
    ffi.cdef[[int MultiByteToWideChar(unsigned int,unsigned long,const char*,int,unsigned short*,int);
      int MoveFileExW(const unsigned short*,const unsigned short*,unsigned long);]]
    local function wide(s)
      local n=ffi.C.MultiByteToWideChar(65001,8,s,-1,nil,0);assert(n>0,'invalid UTF-8 filename')
      local w=ffi.new('unsigned short[?]',n);assert(ffi.C.MultiByteToWideChar(65001,8,s,-1,w,n)>0);return w
    end
    assert(ffi.C.MoveFileExW(wide(from),wide(to),9)~=0,'atomic checkpoint replacement failed')
  else assert(os.rename(from,to)) end
end
local function read_one(path,record)
  local text=assert(T.fs.read(path));assert(#text<32*1024*1024,'checkpoint size limit')
  local e=STR_UNPACK(text)
  assert(e and e.schema==2 and type(e.payload)=='string' and T.digest(e.payload)==e.checksum,'invalid checkpoint/checksum')
  local data=STR_UNPACK(e.payload)
  if record then
    assert(data and data.kind==record.kind and data.owner==record.owner,'incompatible progress record')
  else
    -- The run itself is Balatro's own save plus plain Trinity tables, so a mod
    -- update keeps it. Only a layout this build does not know yet is refused.
    assert(type(data)=='table' and (data.format or 1)<=P.format,'Saved by a newer Trinity version')
  end
  return data,e.checksum
end
function P.path()
  return love.filesystem.getSaveDirectory()..((T.qa or T.solo_content or T.solo_start) and '/TrinityQA' or '/Trinity')..'/checkpoint.jkr'
end
function P.load(path,record)
  path=path or P.path();local errors={}
  for _,p in ipairs({path,path..'.bak'}) do
    local ok,v=pcall(read_one,p,record);if ok then return v,p~=path and 'Recovered previous checkpoint' or nil end
    errors[#errors+1]=tostring(v)
  end
  return nil,table.concat(errors,'; ')
end
local function place(data)
  local at=data.native and data.run and T.recovery.native_position(data.native,G.STATES)
  return at and table.concat({data.run,at.round,at.stage,tostring(at.slot),tostring(at.hands)},'|')
end
-- Mods can be removed between two sessions; loading their cards would crash.
local function missing_content(native)
  for _,area in pairs(native.cardAreas or {}) do for _,card in pairs(type(area)=='table' and area.cards or {}) do
    local key=type(card)=='table' and card.save_fields and card.save_fields.center
    if key and not G.P_CENTERS[key] then return key end
  end end
end
-- An intact envelope alone does not make an incomplete run a usable backup.
local function complete(data)
  if type(data.run)~='string' or #data.run==0 or #data.run>64 or type(data.lobby)~='string'
    or type(data.view)~='table' or type(data.members)~='table' or not data.members[data.host]
    or not data.members[data.me] or not T.recovery.native_position(data.native,G.STATES) then return false end
  for _,member in pairs(data.members) do if type(member)~='table' then return false end end
  return data.me~=data.host or type(data.authority)=='table' and type(data.authority.players)=='table'
end
local function usable(data)
  if not complete(data) then return nil,'invalid checkpoint/checksum' end
  local missing=missing_content(data.native)
  if missing then return nil,'Mod content is missing: '..tostring(missing) end
  return true
end
-- Length prefixes make the key independent of seat order, even for LAN IDs.
-- The account prefix also scopes unreadable files whose owner cannot be decoded.
local function directory()return P.path():match('^(.*)/')end
local function prefix(me)return 'run-'..T.digest(me):sub(1,24)..'-' end
function P.group_path(me,members)
  if type(members)~='table' then return end
  local ids,seen={},{}
  for k,v in pairs(members) do
    local id=type(k)=='number' and v or k
    if type(id)~='string' or #id<1 or #id>128 or seen[id] or #ids>=4 then return end
    seen[id]=true;ids[#ids+1]=#id..':'..id
  end
  if #ids<2 or not seen[me] then return end
  table.sort(ids)
  return directory()..'/'..prefix(me)..T.digest(table.concat(ids))..'.jkr'
end
local function group(data)
  if type(data.members)=='table' and data.members[data.host] then return P.group_path(data.me,data.members) end
end

-- Cache only display fields, never native tables. A cold cache reconstructs
-- itself one file at a time. Our writes invalidate it even on coarse clocks.
local cache={}
local function describe(path,info)
  local data,id=read_one(path)
  local key=assert(group(data))
  assert(complete(data))
  local game=data.native.GAME
  local deck=data.native.BACK and data.native.BACK.key or data.options and data.options.deck
  local saved=tonumber(data.saved_at) or info.modtime or 0
  if not (saved>=0 and saved<=32503680000) then saved=0 end
  local names={}
  for who,m in pairs(data.members) do
    if who~=data.me then names[#names+1]=tostring(m.name or '?') end
  end
  table.sort(names)
  return {path=path,key=key,owner=data.me,run=data.run,id=id,names=names,round=game.round,
    deck=type(deck)=='string' and deck or nil,
    stake=tonumber(game.stake) or 1,ante=game.round_resets and tonumber(game.round_resets.ante),
    time=saved}
end
local function summary(path)
  local info=T.fs.getInfo(path)
  if not info then cache[path]=nil;return end
  local entry=cache[path]
  if not entry or entry.size~=info.size or entry.modified~=info.modtime then
    local ok,value=pcall(describe,path,info)
    entry=ok and value or {path=path,time=info.modtime or 0,unreadable=true}
    entry.size=info.size;entry.modified=info.modtime;cache[path]=entry
  end
  return entry
end
-- Before the first grouped save, the old files are read in place. A backup
-- may even be the last remaining snapshot of a different group or account.
local function legacy(key)
  local a,b=summary(P.path()),summary(P.path()..'.bak')
  if a and a.key==key then return a,b and b.key==key and b.run==a.run and b or nil end
  if b and b.key==key then return b end
end
function P.list()
  local me=T.STEAMNET.my_id()
  local list,groups={},{}
  if not me then return list end
  local start=prefix(me)
  for _,file in ipairs(T.fs.getDirectoryItems(directory()) or {}) do
    local base=file:gsub('%.bak$','')
    local hash=base:sub(#start+1):match('^(%x+)%.jkr$')
    if base:sub(1,#start)==start and hash and #hash==64 then groups[directory()..'/'..base]=true end
  end
  local old,prior=summary(P.path()),summary(P.path()..'.bak')
  if old and old.owner==me then groups[old.key]=true end
  if prior and prior.owner==me then groups[prior.key]=true end
  if old and old.unreadable and (not prior or prior.unreadable) then list[#list+1]=old
  elseif not old and prior and prior.unreadable then list[#list+1]=prior end
  for key in pairs(groups) do
    local a,b=summary(key),summary(key..'.bak')
    if not a and not b then
      if old and old.unreadable and prior and prior.key==key then a,b=old,prior
      else a,b=legacy(key) end
    end
    if not a then a,b=b,nil end
    if a then
      local item={}
      for k,v in pairs(a) do item[k]=v end
      if a.key~=key then
        item={unreadable=true,path=a.path,time=a.time,modified=a.modified}
        if not b or b.key~=key then b=legacy(key) end
      end
      if b and b.key==key and (item.unreadable or b.run==a.run) then item.previous=b end
      list[#list+1]=item
    end
  end
  table.sort(list,function(a,b)
    if a.time~=b.time then return a.time>b.time end
    if a.modified~=b.modified then return (a.modified or 0)>(b.modified or 0) end
    return a.path<b.path
  end)
  return list
end

-- Derive the path locally. Neither a peer nor a cached display row supplies
-- the contents of a checkpoint. Only two positions can match one query.
local function each_copy(run,ids,visit)
  local key=P.group_path(T.me,ids)
  if not key or type(run)~='string' then return end
  local found_group=false
  local function check(first,second)
    for _,path in ipairs({first,second}) do
      local ok,data,id=pcall(read_one,path)
      if ok and data.me==T.me and group(data)==key and complete(data) then
        found_group=true
        if data.run~=run then return end
        if (not T.host or data.host==T.host) and usable(data) then
          local found=visit(data,id);if found then return found end
        end
      end
    end
  end
  if T.fs.getInfo(key) or T.fs.getInfo(key..'.bak') then
    local result=check(key,key..'.bak')
    if found_group then return result end
  end
  local a,b=legacy(key)
  if a then return check(a.path,b and b.path) end
end
function P.copies(run,ids,only)
  local list={}
  each_copy(run,ids,function(data,id)
    if not only or only==id then
      local at=T.recovery.native_position(data.native,G.STATES)
      at.id=id;at.run=data.run
      if T.recovery.valid_copy(at,run) then list[#list+1]=at end
    end
  end)
  return list
end
function P.copy(id,run,ids)
  return each_copy(run,ids,function(data,own) return own==id and data end)
end

local function stage(path,bytes,record,expected)
  assert(T.fs.write(path..'.tmp',bytes))
  local _,id=read_one(path..'.tmp',record)
  assert(id==expected,'checkpoint changed during write')
end
local function publish(path)
  replace(path..'.tmp',path);cache[path]=nil
end
local function pack(data,record)
  if record then data.kind=record.kind;data.owner=record.owner
  else data.version=T.version;data.fingerprint=T.fingerprint();data.format=P.format end
  local payload=STR_PACK(data)
  local id=T.digest(payload)
  local envelope=STR_PACK({schema=2,payload=payload,checksum=id})
  assert(#envelope<32*1024*1024,'checkpoint size limit')
  return envelope,id
end
-- Progress, Memory and standalone QA records keep their original paths.
function P.write(path,data,record)
  local envelope,id=pack(data,record)
  local previous,old=pcall(read_one,path,record)
  if previous and not(place(data) and place(data)==place(old)) then
    assert(T.fs.write(path..'.bak.tmp',assert(T.fs.read(path))));publish(path..'.bak')
  end
  stage(path,envelope,record,id);publish(path);return true
end
local function previous_copy(path,data)
  if T.fs.getInfo(path) then
    local ok,old,id=pcall(read_one,path)
    if not ok then
      -- A damaged primary never replaces a good backup.
      if tostring(old):find('Saved by a newer Trinity version',1,true) then error(old) end
      return
    end
    assert(group(old)==path and old.me==data.me,'wrong checkpoint group')
    if complete(old) and place(data)~=place(old) then return path,id end
  elseif not T.fs.getInfo(path..'.bak') then
    -- First write after an upgrade. Never change either legacy file.
    local a,b=legacy(path)
    if a then
      local old,id=read_one(a.path)
      assert(group(old)==path and old.me==data.me and id==a.id,'wrong checkpoint group')
      if place(data)~=place(old) then return a.path,id end
      if b then return b.path,b.id end
    end
  end
end
function P.save_checkpoint(data)
  local path=assert(group(data),'invalid checkpoint group')
  assert(complete(data),'invalid checkpoint position')
  -- A transient, incomplete lobby must never replace a smaller team's run.
  local players=data.authority and data.authority.players or data.view.players
  assert(not players or P.group_path(data.me,players)==path,'incomplete checkpoint group')
  T.fs.createDirectory(directory())
  data.saved_at=os.time()
  local envelope,id=pack(data)
  local previous,old_id=previous_copy(path,data)
  -- Validate both temp files before touching either live copy. Publish the
  -- primary first so a failed replacement leaves both old positions intact.
  stage(path,envelope,nil,id)
  if previous then stage(path..'.bak',assert(T.fs.read(previous)),nil,old_id) end
  publish(path)
  if previous then publish(path..'.bak') end
  return true
end
function T.restore_checkpoint(entry,previous)
  if T.lobby or T.in_run then return T.error('Leave the current lobby before joining another') end
  if not T.STEAMNET.available() then return T.error('Steam networking unavailable. Launch Balatro through logged-in Steam.') end
  if previous and entry then entry=entry.previous end
  if not entry or entry.unreadable then return T.error('Matching local checkpoint missing') end
  local loaded,data,id=pcall(read_one,entry.path)
  if not loaded or id~=entry.id or data.run~=entry.run or group(data)~=entry.key then
    cache[entry.path]=nil
    return T.error('Matching local checkpoint missing')
  end
  local ok,reason=usable(data)
  if not ok then return T.error('Checkpoint could not be loaded: '..reason) end
  if T.STEAMNET.my_id()~=data.me then return T.error('Resume requires the same player identity') end
  -- A local network finds the host by its code, which old checkpoints do not hold.
  if data.host~=data.me and not data.code and T.STEAMNET.kind=='lan' then return T.error('Enter the six-character lobby code') end
  T.me=data.me;T.host=data.host;T.lobby=data.lobby;T.options=data.options;T.settings=data.options
  T.restored=data;T.members=data.members;T.saved_code=data.code and T.lobby_code.normalize(data.code) or nil
  T.previews={};T.preview_epochs={};T.preview_serial=0;T.preview_sent_at=nil
  T.pending_connections={};T.join_by_code=false
  for id,m in pairs(T.members) do m.connected=id==T.me;m.ready=id==T.me;m.seen=0;m.copy=nil end
  if T.is_host() then
    T.run_id=data.run;T.resuming=true;T.authority=data.authority;T.view=T.A.view(T.authority)
    T.shop_go=T.recovery.passed_shop(T.authority)
    -- The same way in as for a new lobby: code, list, invite and friend request.
    T.code_join_enabled=true;T.code_pending=2
    T.STEAMNET.set_connect('+trinity_join '..T.me..' '..T.lobby)
    T.status=T.message('Recovery lobby: teammates join with the code, an invite or Resume. Their saved run is found automatically.')
  else
    T.resume_run=data.run;T.resume_only=previous and id or nil;T.copies=nil
    T.short_code=T.saved_code;T.joining=true;T.last_join=-10;T.STEAMNET.accept(T.host)
    T.status=T.message('Waiting for the host to resume the run. Joining happens automatically.')
  end
end
return P
