-- Local native snapshots only. No network object is evaluated as Lua.
local T=TRINITY
local P={}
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
    assert(data and data.version==T.version and data.fingerprint==T.fingerprint(),'incompatible mod or checkpoint version')
  end
  return data
end
function P.path() return love.filesystem.getSaveDirectory()..'/Trinity/checkpoint.jkr' end
function P.load(path,record)
  path=path or P.path();local errors={}
  for _,p in ipairs({path,path..'.bak'}) do
    local ok,v=pcall(read_one,p,record);if ok then return v,p~=path and 'Recovered previous checkpoint' or nil end
    errors[#errors+1]=tostring(v)
  end
  return nil,table.concat(errors,'; ')
end
function P.write(path,data,record)
  if record then data.kind=record.kind;data.owner=record.owner
  else data.version=T.version;data.fingerprint=T.fingerprint() end
  local payload=STR_PACK(data)
  local envelope=STR_PACK({schema=2,payload=payload,checksum=T.digest(payload)})
  assert(#envelope<32*1024*1024,'checkpoint size limit')
  local previous=pcall(read_one,path,record)
  if previous then assert(T.fs.write(path..'.bak.tmp',assert(T.fs.read(path))));replace(path..'.bak.tmp',path..'.bak') end
  assert(T.fs.write(path..'.tmp',envelope));assert(read_one(path..'.tmp',record))
  replace(path..'.tmp',path);return true
end
function T.restore_checkpoint(previous)
  local data,err=P.load(previous and P.path()..'.bak' or nil)
  if not data then return T.error('Checkpoint could not be loaded: '..tostring(err)) end
  if data.phase_unsafe then return T.error('Checkpoint is mid-resolution. Use the previous stable backup.') end
  if not T.STEAMNET.available() or T.STEAMNET.my_id()~=data.me then return T.error('Resume requires the original Steam identity') end
  T.me=data.me;T.host=data.host;T.lobby=data.lobby;T.run_id=data.run;T.options=data.options
  T.restored=data;T.resuming=true;T.members=data.members
  for id,m in pairs(T.members) do m.connected=id==T.me;m.ready=id==T.me;m.seen=0 end
  if T.is_host() then
    T.authority=data.authority;T.view=T.A.view(T.authority);T.settings=data.options
    T.STEAMNET.set_connect('+trinity_join '..T.me..' '..T.lobby)
  else T.joining=true;T.last_join=-10;T.STEAMNET.accept(T.host) end
  T.status=T.message('Recovery lobby: all original players must load matching checkpoints and Ready.')
  if err then T.status=T.message(err)..' '..T.status end
end
return P
