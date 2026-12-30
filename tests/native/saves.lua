return function(test)
-- A virtual disk with the same rename boundary as nativefs. Tokens stand for
-- packed tables so no fixture ever executes serialized Lua or writes a save.
local function fixture(name,check)
  test('group saves: '..name,function()
    local env=setmetatable({},{__index=_G})
    local disk,packed,clock,reads={}, {},1000,0
    local fs={}
    function fs.write(path,bytes)clock=clock+1;disk[path]={text=bytes,size=#bytes,modtime=clock};return true end
    function fs.read(path)reads=reads+1;return disk[path] and disk[path].text end
    function fs.getInfo(path)return disk[path] end
    function fs.createDirectory()return true end
    function fs.getDirectoryItems(dir)
      local names={}
      for path in pairs(disk)do if path:sub(1,#dir+1)==dir..'/' then names[#names+1]=path:sub(#dir+2) end end
      return names
    end
    env.os={time=function()return clock end,rename=function(a,b)disk[b]=assert(disk[a]);disk[a]=nil;return true end}
    env.love={system={getOS=function()return 'test'end},filesystem={getSaveDirectory=function()return 'test'end}}
    env.STR_PACK=function(value)packed[#packed+1]=value;return '#'..#packed end
    env.STR_UNPACK=function(text)return packed[tonumber(text:sub(2))] end
    local function digest(s)
      local v=0;for i=1,#s do v=(v*131+s:byte(i))%2147483647 end
      return ('%08x'):format(v):rep(8)
    end
    local t={fs=fs,me='me',digest=digest,fingerprint=function()return 'x'end,recovery=dofile('Trinity/recovery.lua'),
      message=function(s)return s end,error=function(s)error(s)end,is_host=function()return false end}
    t.STEAMNET={available=function()return true end,my_id=function()return t.me end,accept=function()end}
    env.TRINITY=t;env.G={STATES={SELECTING_HAND=1},P_CENTERS={b_red={}}}
    local function load()return setfenv(assert(loadfile('Trinity/storage.lua')),env)()end
    local function snap(ids,run,round,host)
      local members={};for _,id in ipairs(ids)do members[id]={name=id..' name'} end
      host=host or ids[1]
      return {members=members,run=run,me=t.me,lobby='token',host=host,view={},options={},authority=host==t.me and {players=members} or nil,
        native={STATE=1,BACK={key='b_red'},GAME={stake=2,round=round or 1,round_resets={ante=3},current_round={hands_left=3}}}}
    end
    check(load(),snap,t,disk,load,function()return reads end,env)
  end)
end
fixture('four groups, host and seat order, new run and accounts',function(p,snap,t,disk)
  local groups={{'me','Bugra'},{'me','Bugra','Mika'},{'me','Mika'},{'me','Billy'}}
  for i,ids in ipairs(groups)do assert(p.save_checkpoint(snap(ids,'r'..i))) end
  local list=p.list();assert(#list==4 and list[1].run=='r4' and list[4].run=='r1')
  local path=p.group_path('me',groups[2])
  assert(not path:find('Bugra') and path==p.group_path('me',{'Mika','Bugra','me'}))
  assert(p.save_checkpoint(snap({'Mika','me','Bugra'},'other')))
  assert(#p.list()==4 and p.list()[1].run=='other' and #p.copies('r2',groups[2])==0)
  t.me='Bugra';assert(#p.list()==0);assert(p.save_checkpoint(snap(groups[2],'second')))
  assert(#p.list()==1 and p.list()[1].run=='second' and disk[path])
  t.me='me';assert(#p.list()==4 and p.list()[1].run=='other')
end)
fixture('legacy pair resumes once and survives the first grouped write',function(p,snap,t,disk)
  local ids={'g','me'};local old=p.path()
  p.write(old,snap(ids,'r'));p.write(old,snap(ids,'r',2))
  local a,b=disk[old],disk[old..'.bak']
  local list=p.list();assert(#list==1 and list[1].previous and list[1].round==2)
  t.restore_checkpoint(list[1],true);assert(t.restored.native.GAME.round==1)
  assert(p.save_checkpoint(snap(ids,'r',2)))
  assert(#p.list()==1 and #p.copies('r',ids)==2 and disk[old]==a and disk[old..'.bak']==b)
  assert(p.save_checkpoint(snap(ids,'r',3)));assert(p.copies('r',ids)[2].round==2)
end)
fixture('legacy backup can be a different group',function(p,snap)
  p.write(p.path(),snap({'a','me'},'a'));p.write(p.path(),snap({'b','me'},'b'))
  assert(#p.list()==2 and #p.copies('a',{'a','me'})==1)
end)
fixture('unreadable group and missing overview do not hide other saves',function(p,snap,t,disk,load,reads)
  local ids={'a','me'};p.save_checkpoint(snap(ids,'a'));p.save_checkpoint(snap({'b','me'},'b'))
  p=load();local list=p.list();assert(#list==2 and list[1].deck=='b_red' and list[1].stake==2 and list[1].ante==3)
  local n=reads();p.list();assert(reads()==n,'unpacked unchanged checkpoints again')
  t.fs.write(p.group_path(t.me,ids),'broken')
  list=p.list();assert(#list==2 and list[1].unreadable and list[2].run=='b')
  assert(#p.copies('a',ids)==0)
end)
fixture('a damaged legacy primary exposes one recovery row and its verified backup',function(p,snap,t,disk)
  local ids={'g','me'}
  p.write(p.path(),snap(ids,'r'));p.write(p.path(),snap(ids,'r',2))
  t.fs.write(p.path(),'bad')
  local list=p.list()
  assert(#list==1 and list[1].unreadable and list[1].previous.run=='r')
  t.restore_checkpoint(list[1],true);assert(t.restored.native.GAME.round==1)
end)
fixture('unreadable grouped files cannot shadow a surviving legacy copy',function(p,snap,t)
  local ids={'g','me'}
  p.write(p.path(),snap(ids,'r'))
  local key=p.group_path(t.me,ids)
  t.fs.write(key,'broken');t.fs.write(key..'.bak','broken')
  local list=p.list()
  assert(#list==1 and list[1].unreadable and list[1].previous.run=='r')
  assert(#p.copies('r',ids)==1)
end)
fixture('a partial member list cannot overwrite a smaller group',function(p,snap,t,disk)
  local ids={'g','me'}
  p.save_checkpoint(snap(ids,'pair'))
  local path=p.group_path(t.me,ids);local before=disk[path]
  local data=snap(ids,'team');data.view.players={g={},me={},third={}}
  assert(not pcall(p.save_checkpoint,data) and disk[path]==before)
end)
fixture('failed writes preserve the last two readable positions',function(p,snap,t,disk,load,reads,env)
  local ids={'g','me'}
  p.save_checkpoint(snap(ids,'r'));p.save_checkpoint(snap(ids,'r',2))
  local path=p.group_path(t.me,ids)
  local a,b=disk[path],disk[path..'.bak']
  local write=t.fs.write
  t.fs.write=function(file,bytes)return write(file,file==path..'.tmp' and 'broken' or bytes)end
  assert(not pcall(p.save_checkpoint,snap(ids,'r',3)))
  assert(disk[path]==a and disk[path..'.bak']==b)
  t.fs.write=write
  local rename=env.os.rename
  env.os.rename=function(from,to)if to==path then error('rename failed') end;return rename(from,to)end
  assert(not pcall(p.save_checkpoint,snap(ids,'r',3)))
  assert(disk[path]==a and disk[path..'.bak']==b and p.list()[1].round==2)
  env.os.rename=rename
  assert(p.save_checkpoint(snap(ids,'r',3)) and p.list()[1].previous.round==2)
end)
fixture('an incomplete snapshot cannot displace the good backup',function(p,snap,t,disk)
  local ids={'g','me'};local key=p.group_path(t.me,ids)
  p.save_checkpoint(snap(ids,'r'))
  local broken=snap(ids,'r',2);broken.view=nil
  p.write(key,broken)
  local backup=disk[key..'.bak']
  assert(p.list()[1].unreadable and p.list()[1].previous.round==1)
  p.save_checkpoint(snap(ids,'r',3))
  assert(disk[key..'.bak']==backup and p.list()[1].previous.round==1)
end)
fixture('wrong group in a file and stale UI rows cannot be loaded or overwritten',function(p,snap,t,disk)
  local ids={'g','me'};local key=p.group_path('me',ids)
  p.save_checkpoint(snap(ids,'r'));local entry=p.list()[1]
  p.save_checkpoint(snap(ids,'new'))
  assert(not pcall(t.restore_checkpoint,entry) and not t.lobby)
  p.write(key,snap({'b','me'},'foreign'))
  local misplaced=disk[key]
  assert(p.list()[1].unreadable and #p.copies('foreign',ids)==0)
  assert(not pcall(p.save_checkpoint,snap(ids,'r',2)) and disk[key]==misplaced)
end)
fixture('only the requested pair is read and offered among 30 groups',function(p,snap,t,disk,load,reads)
  for i=1,30 do p.save_checkpoint(snap({'g'..i,'me'},'r'..i)) end
  local ids={'me','g7'};p.save_checkpoint(snap(ids,'r7',2,'g7'))
  p=load();t.host='g7';local n=reads();local copies=p.copies('r7',ids)
  assert(#copies==2 and reads()-n<=2 and copies[2].round==1)
  assert(p.copy(copies[1].id,'r7',ids).run=='r7')
  assert(not p.copy(copies[1].id,'r8',ids) and #p.copies('r8',ids)==0)
  local list=p.list();assert(#list==30)
  t.fs.write(p.group_path(t.me,ids),'bad');assert(not p.copy(copies[1].id,'r7',ids))
  assert(p.list()[1].unreadable and p.list()[1].previous)
end)
fixture('campaign rejoin passes the matching Continue row even with a newer group',function(p,snap,t,disk,load,reads,env)
  t.storage=p;t.qa={step=1,request={shared='shared',seats=2,seat=1}}
  env.G.STATE=1;env.G.STAGE=2;env.G.STAGES={MAIN_MENU=2};env.G.MAIN_MENU_UI={}
  env.G.TIMERS={REAL=4};env.G.FUNCS={};env.love.timer={getTime=function()return 4 end,getDelta=function()return .01 end}
  env.require=function(key)assert(key=='json');return {}end
  local shared={}
  env.io={open=function(path)return {close=function()end,read=function()return shared[path]end,
    write=function(_,bytes)shared[path]=bytes end}end}
  t.ids=function()return {'g','me'}end;t.members={};t.start=function()t.run_id='campaign' end
  local function boot()setfenv(assert(loadfile('Trinity/campaign_qa.lua')),env)()end
  boot();t.campaign_qa_update(.01)
  p.save_checkpoint(snap({'g','me'},t.run_id));p.save_checkpoint(snap({'b','me'},'newer'))
  assert(p.list()[1].run=='newer')
  t.run_id=nil;t.qa={step=0,request={shared='shared',seats=2,seat=2,rejoin=true}}
  env.G.FUNCS.trinity_resume=function(e)t.restore_checkpoint(e and e.config.ref_table,false)end
  boot();t.campaign_qa_update(.01)
  assert(t.resume_run=='campaign' and t.joining and t.host=='g')
end)
end
