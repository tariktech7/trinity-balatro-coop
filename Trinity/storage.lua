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
  return love.filesystem.getSaveDirectory()..((T.qa or T.solo_content) and '/TrinityQA' or '/Trinity')..'/checkpoint.jkr'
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
local function usable(data)
  local native=data.native
  if type(data.run)~='string' or type(data.view)~='table' or type(data.members)~='table' or type(native)~='table'
    or not T.recovery.native_position(native,G.STATES) then return nil,'invalid checkpoint/checksum' end
  local missing=missing_content(native)
  if missing then return nil,'Mod content is missing: '..tostring(missing) end
  return true
end
local function each_copy(visit)
  for _,path in ipairs({P.path(),P.path()..'.bak'}) do
    local ok,data,id=pcall(read_one,path)
    if ok and data.me==T.me and usable(data) then local found=visit(data,id);if found then return found end end
  end
end
-- What this game could resume from. The host compares it with its own ledger.
function P.copies()
  local list={}
  each_copy(function(data,id)
    local at=T.recovery.native_position(data.native,G.STATES)
    list[#list+1]={id=id,run=data.run,round=at.round,stage=at.stage,slot=at.slot,hands=at.hands}
  end)
  return list
end
function P.copy(id) return each_copy(function(data,own) return own==id and data end) end
function P.write(path,data,record)
  if record then data.kind=record.kind;data.owner=record.owner
  else data.version=T.version;data.fingerprint=T.fingerprint();data.format=P.format end
  local payload=STR_PACK(data)
  local envelope=STR_PACK({schema=2,payload=payload,checksum=T.digest(payload)})
  assert(#envelope<32*1024*1024,'checkpoint size limit')
  local previous,old=pcall(read_one,path,record)
  -- Saves of the same moment replace each other, so the backup stays one real
  -- step behind and a teammate whose game stopped earlier still finds a match.
  if previous and not(place(data) and place(data)==place(old)) then assert(T.fs.write(path..'.bak.tmp',assert(T.fs.read(path))));replace(path..'.bak.tmp',path..'.bak') end
  assert(T.fs.write(path..'.tmp',envelope));assert(read_one(path..'.tmp',record))
  replace(path..'.tmp',path);return true
end
function T.restore_checkpoint(previous)
  if T.lobby or T.in_run then return T.error('Leave the current lobby before joining another') end
  if not T.STEAMNET.available() then return T.error('Steam networking unavailable. Launch Balatro through logged-in Steam.') end
  local data,err=P.load(previous and P.path()..'.bak' or nil)
  if not data then return T.error('Checkpoint could not be loaded: '..tostring(err)) end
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
    T.short_code=T.saved_code;T.joining=true;T.last_join=-10;T.STEAMNET.accept(T.host)
    T.status=T.message('Waiting for the host to resume the run. Joining happens automatically.')
  end
  if err then T.status=T.message(err)..' '..T.status end
end
return P
