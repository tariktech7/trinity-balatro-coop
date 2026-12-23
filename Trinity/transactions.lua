-- Escrow/consent ledger; native wallets/cards change only through once-only mail.
local X={}
local function has(p,key)
  for _,j in ipairs(p.jokers or {}) do if j.key=='j_trinity_'..key then return j.uid end end
end
local function find(items,uid)
  for _,item in ipairs(items or {}) do if item.uid==uid then return item end end
end
function X.offer(s,from,m)
  local p,q=s.players[from],s.players[m.to]
  if not p or not q or from==m.to or type(m.id)~='string' or #m.id>80 or #m.id<1 then return nil,'invalid transfer' end
  s.offers=s.offers or {};local id=from..':'..m.id
  local sig=table.concat({tostring(m.to),tostring(m.kind),tostring(m.amount),tostring(m.uid)},'|')
  if s.offers[id] then if s.offers[id].signature~=sig then return nil,'transfer id collision' end;return id end
  if p.pending or p.hand_ready or q.hand_ready or p.offering or (s.phase~='BLIND_ACTIVE' and s.phase~='SHOPS' and s.phase~='BLIND_COMPLETE') then return nil,'unsafe transfer boundary' end
  local amount,item,source
  if m.kind=='hand' then
    if s.options.mode=='hardcore' or s.phase~='BLIND_ACTIVE' or p.hands<1 then return nil,'hand gifting unavailable' end
    amount=1
  elseif m.kind=='money' or m.kind=='sponsor' then
    amount=m.kind=='sponsor' and 2 or m.amount
    if type(amount)~='number' or amount%1~=0 or amount<1 or amount>5 or (p.money or 0)<amount then return nil,'insufficient actual money' end
    if m.kind=='sponsor' then
      source=has(p,'sponsor')
      if s.phase=='BLIND_ACTIVE' or not source or s.sy.used['sponsor_'..source] then return nil,'Sponsor unavailable' end
    end
  elseif m.kind=='consumable' or m.kind=='delivery' then
    item=find(m.kind=='delivery' and p.pack_items or p.items,m.uid)
    if not item or (q.free_slots or 0)<1 and not (item.edition and item.edition.negative) then return nil,'missing card or full recipient slots' end
    if m.kind=='delivery' then
      source=has(p,'lucky_delivery')
      if not source or s.sy_ante.used['delivery_'..source] or not p.pack_items[1] or p.pack_items[1].uid~=m.uid then return nil,'Lucky Delivery unavailable' end
    end
  else return nil,'unknown transfer kind' end
  s.offers[id]={id=id,from=from,to=m.to,kind=m.kind,amount=amount,item=item,source=source,state='offered',round=s.round,signature=sig}
  p.offering=id;p.ready=false;q.ready=false;s.seq=s.seq+1;return id
end
function X.resolve(s,actor,id,accept,mail)
  local o=s.offers and s.offers[id]
  if not o then return nil,'missing offer' end
  if actor~=o.to and not (actor==o.from and not accept) then return nil,'not a transfer participant' end
  if o.state~='offered' then return true end
  local p,q=s.players[o.from],s.players[o.to]
  if p.pending or q.pending or p.hand_ready or q.hand_ready then return nil,'player is scoring or ready' end
  if not accept then o.state='canceled';p.offering=nil;s.seq=s.seq+1;return true end
  if o.round~=s.round then return nil,'stale transfer' end
  if o.kind=='hand' then
    if s.phase~='BLIND_ACTIVE' or p.hands<1 then return nil,'no transferable hand' end
    p.hands=p.hands-1;q.hands=q.hands+1
    mail(s,o.from,'hand',-1,id);mail(s,o.to,'hand',1,id)
  elseif o.kind=='money' or o.kind=='sponsor' then
    if (p.money or 0)<o.amount then return nil,'funds no longer available' end
    if o.kind=='sponsor' and (not has(p,'sponsor') or s.sy.used['sponsor_'..o.source]) then return nil,'Sponsor expired' end
    p.money=p.money-o.amount;q.money=(q.money or 0)+o.amount
    mail(s,o.from,'money',-o.amount,id);mail(s,o.to,'money',o.amount,id)
    if o.kind=='sponsor' then
      s.sy.used['sponsor_'..o.source]=true;p.money=p.money+1;mail(s,o.from,'money',1,id)
    end
  else
    local items=o.kind=='delivery' and p.pack_items or p.items
    local found=find(items,o.item.uid)
    if not found or (q.free_slots or 0)<1 and not (o.item.edition and o.item.edition.negative) then return nil,'card or slot changed' end
    if o.kind=='delivery' then
      if not has(p,'lucky_delivery') or s.sy_ante.used['delivery_'..o.source] then return nil,'Delivery expired' end
      s.sy_ante.used['delivery_'..o.source]=true
    end
    for i,v in ipairs(items) do if v.uid==o.item.uid then table.remove(items,i);break end end
    q.free_slots=q.free_slots-((o.item.edition and o.item.edition.negative) and 0 or 1)
    local debit=mail(s,o.from,'remove_card',0,id);debit.card=o.item;debit.with=o.to;debit.pack=o.kind=='delivery'
    local credit=mail(s,o.to,'receive_card',0,id);credit.card=o.item;credit.with=o.from
  end
  o.state='accepted';p.offering=nil;s.seq=s.seq+1;return true
end
function X.view(s)
  local list={};for id,o in pairs(s.offers or {}) do if o.state=='offered' then list[id]=o end end;return list
end
return X
