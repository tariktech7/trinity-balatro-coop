-- Native Balatro score ledger. This module never evaluates poker cards or Jokers.
local A={}
local Sy=TRINITY and TRINITY.sy or assert(loadfile('Trinity/synergy.lua'))()
function A.finite(n) return type(n)=='number' and n==n and n>=0 and n<math.huge end
local function int(n) return A.finite(n) and n%1==0 end
local function check(ok,msg) if not ok then return nil,msg end return true end
local settle
local Coop=TRINITY and TRINITY.coop or assert(loadfile('Trinity/coop.lua'))()
function A.new(run,ids,options)
  assert(type(run)=='string' and #run<=96 and #ids>=2 and #ids<=4)
  local s={run=run,seq=0,phase='BLIND_SELECT',round=0,target=0,total=0,players={},receipts={},options=options or {mode='classic'}}
  for _,id in ipairs(ids) do assert(type(id)=='string' and not s.players[id]);s.players[id]={hands=0,total=0,ready=false,played=0} end
  Coop.new(s);return s
end
function A.open(s,round,target,ante,boss)
  assert(int(round) and round>s.round and A.finite(target) and target>0)
  s.round=round;s.target=target;s.total=0;s.phase='BLIND_ACTIVE';s.receipts={}
  s.volley=0;s.hand_groups=0;s.show=nil;s.transfer_feedback=nil
  s.choice=nil;s.votes={};s.reroll=nil
  s.boss=boss;Sy.open(s,ante or 1);Coop.open(s)
  s.disabled=false;s.bones_saved=false
  for _,p in pairs(s.players) do p.hands=0;p.entered=false;p.pending=nil;p.hand_ready=nil;p.total=0;p.bonus=0;p.played=0;p.ready=false;p.last=nil;p.plan=nil end
  s.seq=s.seq+1
end
function A.retarget(s,target,disabled)
  if not A.finite(target) or target<=0 or target>s.target then return nil,'invalid native target change' end
  s.target=target;s.disabled=s.disabled or disabled==true;s.seq=s.seq+1;settle(s)
  if s.phase=='BLIND_COMPLETE' and s.total>=s.target then Sy.clear(s) end;return true
end
function A.enter(s,id,round,hands,target)
  local p=s.players[id]
  if not p or round~=s.round or s.phase~='BLIND_ACTIVE' then return nil,'wrong Blind/member' end
  if not int(hands) or hands>100 or not A.finite(target) or target~=s.target then return nil,'incompatible native Blind' end
  if p.entered then return true end
  p.entered=true;p.hands=hands;Sy.team_enter(s,id);Coop.enter(s,id,p.hands);s.seq=s.seq+1;settle(s);return true
end
settle=function(s)
  if Coop.hand_pending(s)then return end
  local pending,all,remaining=false,true,0
  for _,p in pairs(s.players) do
    if p.pending then pending=true end
    if not p.entered then all=false end
    remaining=remaining+p.hands
  end
  if not pending and all then
    if s.total>=s.target then s.phase='BLIND_COMPLETE'
    elseif remaining==0 then
      local bones=false
      if s.total>=s.target*.25 then
        for _,p in pairs(s.players) do for _,j in ipairs(p.jokers or {}) do if j.key=='j_mr_bones' then bones=true end end end
      end
      if bones then s.bones_saved=true;s.phase='BLIND_COMPLETE' else s.phase='DEFEAT' end
    end
  end
  s.best_team_total=math.max(s.best_team_total or 0,s.total)
  if s.phase=='BLIND_COMPLETE' and s.recorded_round~=s.round then
    s.recorded_round=s.round;s.clears=(s.clears or 0)+1
  end
end
function A.begin(s,id,m)
  local p=s.players[id]
  if not p or m.run~=s.run or m.round~=s.round or type(m.action)~='string' or #m.action>96 then return nil,'stale/invalid hand' end
  if p.pending==m.action then return true end
  if s.receipts[id..':'..m.action] then return nil,'already committed' end
  if s.phase~='BLIND_ACTIVE' or s.total>=s.target then return nil,'Blind closed' end
  if not p.entered or p.pending or p.hands<1 then return nil,'no available personal hand' end
  if p.offering then return nil,'resolve or cancel your transfer first' end
  p.hands=p.hands-1;p.pending=m.action
  p.mods,p.reserved_buffs=Sy.consume_native(s,id)
  s.seq=s.seq+1;return true
end
-- A Chain finished earlier in the same group still reaches a hand that waits.
function A.late_mods(s,id)
  local p=s.players[id];if not p or not p.pending or not p.mods then return end
  local room=Sy.chain_cap;for _,c in ipairs(p.mods.chain or {})do room=room/(c.xmult or 1)end
  local more,reserved=Sy.consume_native(s,id,room)
  p.mods.chips=p.mods.chips+more.chips;p.mods.mult=p.mods.mult+more.mult
  for _,c in ipairs(more.chain or {})do p.mods.chain=p.mods.chain or {};p.mods.chain[#p.mods.chain+1]=c end
  p.reserved_buffs=p.reserved_buffs or {}
  for _,b in ipairs(reserved)do p.reserved_buffs[#p.reserved_buffs+1]=b end
end
-- Readiness never spends a hand or reveals cards. Reserve the whole volley together.
function A.hand_ready(s,id,m)
  local p=s.players[id]
  if not p or m.run~=s.run or m.round~=s.round or type(m.action)~='string' or #m.action<1 or #m.action>96 then return nil,'stale/invalid hand' end
  if Coop.pending(s)then return nil,'Finish the team transaction first' end
  if p.pending==m.action then return true end
  if m.volley~=(s.volley or 0) or s.receipts[id..':'..m.action] then return nil,'Hand group changed; select and ready again' end
  if s.phase~='BLIND_ACTIVE' or s.total>=s.target or not p.entered or p.pending or p.hands<1 or p.offering then return nil,'No available hand or transfer unresolved' end
  if p.hand_ready and p.hand_ready~=m.action then return nil,'Withdraw ready before changing your hand' end
  -- The hand type the player's own game shows for the locked selection. The host
  -- only compares names; it never evaluates cards.
  local plan=type(m.plan)=='table' and m.plan or {}
  p.plan={category=type(plan.category)=='string' and #plan.category<=64 and plan.category or nil,cards=int(plan.cards) and plan.cards<=5 and plan.cards or nil}
  p.hand_ready=m.action;s.seq=s.seq+1;return true
end
function A.hand_unready(s,id,m)
  local p=s.players[id]
  if not p or m.run~=s.run or m.round~=s.round then return nil,'stale hand readiness' end
  if p.pending==m.action then return nil,'Hand group already released' end
  if p.hand_ready and p.hand_ready~=m.action then return nil,'different ready action' end
  p.hand_ready=nil;p.plan=nil;s.seq=s.seq+1;return true
end
function A.hand_barrier(s)
  local b={ready=0,required=0,active=false,entered=true}
  for _,p in pairs(s.players) do
    if not p.entered then b.entered=false end
    if p.pending then b.active=true end
    if p.entered and (p.hands or 0)>0 then b.required=b.required+1;if p.hand_ready then b.ready=b.ready+1 end end
  end
  return b
end
function A.release_hands(s)
  local b=A.hand_barrier(s)
  if s.phase~='BLIND_ACTIVE' or s.total>=s.target or b.active or not b.entered or b.required==0 or b.ready~=b.required then return end
  for _,p in pairs(s.players) do if p.offering then return end end
  local ids={};for id,p in pairs(s.players) do if p.hand_ready then ids[#ids+1]=id end end;table.sort(ids)
  local all_ids={};for id in pairs(s.players)do all_ids[#all_ids+1]=id end;table.sort(all_ids)
  s.show={round=s.round,volley=(s.volley or 0)+1,before=s.total,participants={},results={}}
  for seat,id in ipairs(all_ids)do if s.players[id].hand_ready then s.show.participants[#s.show.participants+1]=seat end end
  local grants={}
  s.hand_groups=(s.hand_groups or 0)+1
  for _,id in ipairs(ids) do
    local p=s.players[id];local action=p.hand_ready
    assert(A.begin(s,id,{run=s.run,round=s.round,action=action}))
    p.hand_ready=nil;grants[id]={action=action,round=s.round,mods=p.mods,volley=(s.volley or 0)+1}
  end
  local team=Sy.team_mods(s,ids)
  for _,id in ipairs(ids) do
    local mods=s.players[id].mods
    mods.chips=mods.chips+team.chips;mods.mult=mods.mult+team.mult;mods.xmult=team.xmult;mods.sources=team.sources
  end
  s.volley=(s.volley or 0)+1;Coop.prepare(s,grants);s.seq=s.seq+1;return grants
end
function A.reset_hand_ready(s)
  if s.coop and(next(s.coop.votes)or next(s.coop.picks))then Coop.cancel_votes(s)end
  local changed=false
  for _,p in pairs(s.players) do if p.hand_ready then p.hand_ready=nil;changed=true end end
  if changed then s.volley=(s.volley or 0)+1;s.seq=s.seq+1 end
end
function A.score(s,id,m)
  local p=s.players[id];local key=id..':'..tostring(m.action)
  if not p or m.run~=s.run or m.round~=s.round then return nil,'stale hand score' end
  if s.receipts[key] then return check(s.receipts[key].score==m.score,'score replay mismatch') end
  if s.phase~='BLIND_ACTIVE' or p.pending~=m.action then return nil,'no accepted native hand' end
  if not A.finite(m.score) or not int(m.hands) or m.hands>100 or type(m.fingerprint)~='string' or #m.fingerprint~=64 then return nil,'invalid native result' end
  if not A.finite(s.total+m.score) then return nil,'native score overflow' end
  if type(m.category)~='string' then return nil,'missing native hand category' end
  -- Vanilla Jokers may legally grant/remove hands; report comes from the native context.
  -- Remote scoring is trusted among friends, not recomputed/anti-cheat verified here.
  Sy.metadata(p,m.metadata)
  p.hands=m.hands;p.total=p.total+m.score;p.played=p.played+1;p.pending=nil;p.last=m.action;p.category=m.category
  Coop.result(s,id,m)
  local bonus=Sy.after_score(s,id,m)
  bonus=math.min(bonus,math.max(0,1.7976931348623157e308-(s.total+m.score)))
  p.reserved_buffs=nil
  p.bonus=(p.bonus or 0)+bonus
  s.total=s.total+m.score+bonus;s.receipts[key]={score=m.score,bonus=bonus};s.seq=s.seq+1
  if s.show and s.show.round==s.round then
    local ids={};for who in pairs(s.players)do ids[#ids+1]=who end;table.sort(ids)
    for seat,who in ipairs(ids)do if who==id then
      local detail=type(m.visual)=='table' and m.visual or {}
      s.show.results[seat]={score=m.score,bonus=bonus,category=#m.category<=64 and m.category or '?',
        chips=A.finite(detail.chips) and detail.chips or nil,mult=A.finite(detail.mult) and detail.mult or nil}
    end end
  end
  settle(s);if s.phase=='BLIND_COMPLETE' and s.total>=s.target then Sy.clear(s) end;return true
end
function A.cancel(s,id,action)
  local p=s.players[id]
  if not p or p.pending~=action then return nil,'no reservation' end
  for _,b in ipairs(p.reserved_buffs or {}) do s.sy.pending[#s.sy.pending+1]=b end
  p.reserved_buffs=nil;p.mods=nil
  p.pending=nil;p.hands=p.hands+1;Coop.cancel_hand(s,id);s.seq=s.seq+1;settle(s);return true
end
function A.exhaust(s,id,round)
  local p=s.players[id]
  if not p or round~=s.round or p.pending or p.hand_ready or not p.entered or s.phase~='BLIND_ACTIVE' then return nil,'cannot exhaust' end
  p.hands=0;s.seq=s.seq+1;settle(s);return true
end
function A.view(s,viewer)
  local v={run=s.run,seq=s.seq,phase=s.phase,round=s.round,cleared_round=s.recorded_round,target=s.target,total=s.total,players={},
    volley=s.volley or 0,hand_barrier=A.hand_barrier(s),ante=s.ante,plan=s.plan,reroll=s.reroll,clears=s.clears,best_team_total=s.best_team_total,options=s.options,disabled=s.disabled,bones_saved=s.bones_saved,team=Sy.team_view(s),offers=TRINITY and TRINITY.X and TRINITY.X.view(s),sy=s.sy and {count=s.sy.count,history=s.sy.history,last_chain=s.sy.last_chain,last_chain_volley=s.sy.last_chain_volley,categories=s.sy.categories},boss=s.boss}
  for id,p in pairs(s.players) do
    v.players[id]={hands=p.hands,total=p.total,played=p.played,entered=p.entered,
      pending=p.pending,hand_ready=p.hand_ready~=nil,last=p.last,category=p.category,ready=p.ready,mail=(not viewer or viewer==id) and p.mail or nil,money=p.money,discards=p.discards,bonus=p.bonus,offering=p.offering}
  end
  if s.presentation_state then v.presentation={};for k,value in pairs(s.presentation_state)do v.presentation[k]=value end end
  v.coop=Coop.view(s,viewer)
  if s.show then
    v.show={round=s.show.round,volley=s.show.volley,before=s.show.before,participants={},results={}}
    for i,seat in ipairs(s.show.participants)do v.show.participants[i]=seat end
    for seat,result in pairs(s.show.results)do
      local r={};for k,value in pairs(result)do r[k]=value end;v.show.results['s'..seat]=r
    end
  end
  v.ballots={}
  if s.phase=='BLIND_SELECT' and s.plan then
    local ids={};for id in pairs(s.players)do ids[#ids+1]=id end;table.sort(ids)
    for seat,id in ipairs(ids)do
      local action=s.votes and s.votes[id]
      -- The shared plan key carries the slot, so an action is enough here.
      if action=='select' or action=='skip' then v.ballots[#v.ballots+1]={seat=seat,action=action} end
    end
    v.ballot_key=s.plan.key;v.ballot_signature=s.plan.signature
  end
  if s.transfer_feedback then
    v.transfer_feedback={};for k,value in pairs(s.transfer_feedback)do v.transfer_feedback[k]=value end
  end
  return v
end
function A.finish_team_hand(s,result)
  local ok,err=Coop.finish_hand(s,result);if not ok then return nil,err end
  settle(s);if s.phase=='BLIND_COMPLETE'and s.total>=s.target then Sy.clear(s)end;return true
end
function A.transfer_feedback(s,offer,actor)
  if not offer then return end
  local ids={};for id in pairs(s.players)do ids[#ids+1]=id end;table.sort(ids)
  local f={round=s.round,seq=s.seq,phase=s.phase,state=offer.state}
  for seat,id in ipairs(ids)do if id==offer.from then f.from=seat end;if id==offer.to then f.to=seat end end
  if f.state=='canceled' then f.state=actor==offer.to and 'declined' or 'canceled' end
  s.transfer_feedback=f
end
return A
