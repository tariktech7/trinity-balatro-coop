-- Host-owned rules for the duel. The supplied rank function uses Balatro to
-- identify the hand category and returns its ordered poker tiebreak values.
local M={}
local function integer(n,min,max)
  return type(n)=='number' and n%1==0 and n>=min and n<=max
end
function M.valid(rounds,seconds)
  return integer(rounds,1,15) and rounds%2==1 and integer(seconds,5,90)
end
function M.deal(random)
  local cards={}
  for _,suit in ipairs({'C','D','H','S'}) do
    for _,rank in ipairs({'2','3','4','5','6','7','8','9','T','J','Q','K','A'}) do
      cards[#cards+1]=suit..'_'..rank
    end
  end
  local grid,board={},{}
  for i=1,19 do
    local j=random(i,#cards)
    cards[i],cards[j]=cards[j],cards[i]
    if i<=16 then grid[i]=cards[i] else board[i-16]=cards[i] end
  end
  return grid,board
end
function M.compare(a,b)
  for i=1,math.max(#a,#b) do
    local x,y=a[i] or 0,b[i] or 0
    if x~=y then return x>y and 1 or -1 end
  end
  return 0
end
local function prepare(s,now,random)
  s.deal=s.deal+1
  s.grid,s.board=M.deal(random)
  s.picks,s.ready,s.loaded={},{},{}
  s.result,s.winner=nil,nil
  s.phase,s.deadline='prepare',now+30
end
function M.new(run,ids,rounds,seconds,now,random)
  assert(#ids==2 and ids[1]~=ids[2] and M.valid(rounds,seconds))
  local s={run=run,ids=ids,rounds=rounds,seconds=seconds,target=math.floor(rounds/2)+1,
    wins={0,0},round=1,deal=0,seq=1}
  prepare(s,now,random)
  return s
end
function M.action(s,seat,kind,d,now,rank)
  if not integer(seat,1,2) or d.deal~=s.deal then return end
  if kind=='loaded' and s.phase=='prepare' and not s.loaded[seat] then
    s.loaded[seat]=true
    if s.loaded[1] and s.loaded[2] then s.phase,s.deadline='memory',now+s.seconds end
  elseif kind=='pick' and s.phase=='pick' and not s.picks[seat] then
    if not integer(d.a,1,16) or not integer(d.b,1,16) or d.a==d.b then return end
    s.picks[seat]={d.a,d.b}
    if s.picks[1] and s.picks[2] then
      local result,ranks={},{}
      for i,p in ipairs(s.picks) do
        local cards={s.board[1],s.board[2],s.board[3],s.grid[p[1]],s.grid[p[2]]}
        local category,strength=rank(cards)
        result[i]={cards=cards,category=category}
        ranks[i]=strength
      end
      local cmp=M.compare(ranks[1],ranks[2])
      s.winner=cmp==0 and 0 or cmp>0 and 1 or 2
      s.result=result
      s.phase,s.deadline='markers',now+.95
    end
  elseif kind=='ready' and s.phase=='result' and not s.ready[seat] then
    s.ready[seat]=true
    if s.ready[1] and s.ready[2] then s.phase,s.deadline='advance',now+.9 end
  else return end
  s.seq=s.seq+1
  return true
end
function M.tick(s,now,random)
  if not s.deadline or now<s.deadline then return end
  if s.phase=='prepare' then
    s.phase,s.deadline='aborted',nil
  elseif s.phase=='memory' then
    s.phase,s.deadline='pick',nil
  elseif s.phase=='markers' then
    s.phase,s.deadline='reveal',now+1.65
  elseif s.phase=='reveal' then
    if s.winner>0 then s.wins[s.winner]=s.wins[s.winner]+1 end
    if s.winner>0 and s.wins[s.winner]>=s.target then s.champion=s.winner end
    s.phase,s.deadline='result',nil
  elseif s.phase=='advance' then
    if s.champion then s.phase,s.deadline='closed',nil
    else
      if s.winner>0 then s.round=s.round+1 end
      prepare(s,now,random)
    end
  else return end
  s.seq=s.seq+1
  return true
end
function M.view(s,seat,now)
  local phase=s.phase
  local v={run=s.run,seq=s.seq,deal=s.deal,phase=phase,round=s.round,rounds=s.rounds,ids=s.ids,seat=seat,
    wins={s.wins[1],s.wins[2]},ready={s.ready[1]==true,s.ready[2]==true},
    locked={s.picks[1]~=nil,s.picks[2]~=nil},mine=s.picks[seat]}
  if phase=='memory' then v.grid=s.grid;v.remaining=math.max(0,s.deadline-now) end
  if phase=='pick' or phase=='markers' or phase=='reveal' then v.board=s.board end
  if phase=='markers' or phase=='reveal' then v.picks=s.picks end
  if phase=='reveal' then
    v.revealed={}
    for _,p in ipairs(s.picks) do
      for _,index in ipairs(p) do v.revealed[#v.revealed+1]={index=index,key=s.grid[index]} end
    end
  end
  v.champion=s.champion
  if phase=='result' or phase=='advance' then
    v.result,v.winner=s.result,s.winner
  end
  return v
end

-- The evaluator has already found the category. Order equal categories by
-- their repeated ranks first, then kickers, or by descending ranks for flushes.
local categories={'High Card','Pair','Two Pair','Three of a Kind','Straight','Flush',
  'Full House','Four of a Kind','Straight Flush'}
function M.tiebreak(category,cards)
  local category_rank
  for i,name in ipairs(categories) do if name==category then category_rank=i;break end end
  assert(category_rank,'Unsupported Memory Poker category')
  local counts,distinct={},{}
  for _,key in ipairs(cards) do
    local rank=assert(('23456789TJQKA'):find(key:sub(3),1,true))+1
    if not counts[rank] then distinct[#distinct+1]=rank end
    counts[rank]=(counts[rank] or 0)+1
  end
  local order={category_rank}
  if category=='Straight' or category=='Straight Flush' then
    order[2]=counts[14] and counts[5] and counts[2] and 5 or math.max(unpack(distinct))
    return order
  end
  table.sort(distinct,function(a,b)
    return counts[a]==counts[b] and a>b or counts[a]>counts[b]
  end)
  for _,rank in ipairs(distinct) do order[#order+1]=rank end
  return order
end
M.categories=categories
return M
