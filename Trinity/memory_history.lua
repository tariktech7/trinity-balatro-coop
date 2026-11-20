-- Local completed-duel journal, scoped to the two Steam accounts.
local T=TRINITY
local H={}
local cache
local function journal(own,opponent)
  local dir=love.filesystem.getSaveDirectory()..(T.qa and '/TrinityQA' or '/Trinity')
  local owner=own..':'..opponent
  local path=dir..'/memory-'..T.digest(owner):sub(1,24)..'.jkr'
  if cache and cache.path==path then return cache end
  local record={kind='memory_history_v1',owner=owner}
  local matches={}
  if T.fs.getInfo(path) or T.fs.getInfo(path..'.bak') then
    local data=assert(T.storage.load(path,record))
    assert(type(data.matches)=='table','invalid duel journal')
    matches=data.matches
  end
  local wins,losses=0,0
  for run,result in pairs(matches) do
    assert(type(run)=='string' and (result==1 or result==2),'invalid duel result')
    if result==1 then wins=wins+1 else losses=losses+1 end
  end
  cache={path=path,dir=dir,record=record,matches=matches,wins=wins,losses=losses}
  return cache
end

local function match_result(v)
  if v.phase~='result' and v.phase~='advance' and v.phase~='closed' and v.phase~='aborted' then return end
  local champion=v.champion
  if champion~=1 and champion~=2 then return end
  if not T.Memory.valid(v.rounds,25) or type(v.wins)~='table' then return end
  local target=(v.rounds+1)/2
  local other=v.wins[3-champion]
  if v.wins[champion]~=target or type(other)~='number' or other%1~=0 or other<0 or other>=target then return end
  return champion==v.seat and 1 or 2
end

function H.update(v)
  local j=journal(v.ids[v.seat],v.ids[3-v.seat])
  local result=match_result(v)
  if result and not j.matches[v.run] then
    assert(T.fs.createDirectory(j.dir))
    j.matches[v.run]=result
    local ok,saved=pcall(T.storage.write,j.path,{matches=j.matches},j.record)
    if not ok or not saved then
      j.matches[v.run]=nil
      error(ok and 'could not save duel journal' or saved)
    end
    if result==1 then j.wins=j.wins+1 else j.losses=j.losses+1 end
  end
  return {wins=j.wins,losses=j.losses}
end
return H
