local T=TRINITY
local function history() local v=T.hand_context or T.view;return v and v.sy and v.sy.history or {} end
local function enabled() return T.content_enabled() end
local suits={'Spades','Hearts','Clubs','Diamonds'}
function T.croupier_suit()
  local v=T.hand_context or T.view;local n=0
  if not v then n=G.GAME.current_round.hands_played or 0 end
  for _,p in pairs(v and v.players or {}) do n=n+(p.played or 0) end
  return suits[math.floor(n/2)%4+1]
end
local defs={
 {key='chorus',name='The Chorus',de='Der Chor',text={'Repeated teammate hand types','reduce next matching base Mult by 20%'},detext={'Wiederholte Team-Handarten:','naechster gleicher Basis-Mult -20%'},colour=HEX('8066AA'),
   modify_hand=function(self,cards,hands,name,mult,chips)
     local h=history();local a,b=h[#h-1],h[#h]
     if a and b and a.player~=b.player and a.category==b.category and b.category==name then return mult*.8,chips,true end
     return mult,chips,false
   end},
 {key='divider',name='The Divider',de='Der Teiler',text={'First scored hand per player','has 20% less base Mult'},detext={'Erste gewertete Hand je Spieler:','20% weniger Basis-Mult'},colour=HEX('AA6655'),
   modify_hand=function(self,cards,hands,name,mult,chips)
     local v=T.hand_context or T.view;local p=v and v.players[T.me]
     if p and p.played==0 or not p and G.GAME.current_round.hands_played<=1 then return mult*.8,chips,true end
     return mult,chips,false
   end},
 {key='relay',name='The Relay',de='Das Relais',text={'After another player scores,','your hand gains 10% base Mult'},detext={'Nach einem anderen Spieler:','deine Hand +10% Basis-Mult'},colour=HEX('557799'),
   modify_hand=function(self,cards,hands,name,mult,chips)
     local h=history();local last=h[#h]
     if last and last.player~=T.me then return mult*1.1,chips,true end
     return mult,chips,false
   end},
 {key='taxman',name='The Taxman',de='Der Steuereintreiber',text={'After this Blind, your first','shop purchase costs $2 extra'},detext={'Nach dieser Blind kostet dein','erster Shop-Kauf $2 zusaetzlich'},colour=HEX('AA9955'),
   defeat=function() G.GAME.trinity_shop_tax=true end},
 {key='silence',name='The Silence',de='Die Stille',text={'Team Chains cannot trigger','during this Blind'},detext={'Waehrend dieser Blind','loesen Team-Chains nicht aus'},colour=HEX('666677')},
 {key='croupier',name='The Croupier',de='Der Croupier',text={'#1# cards are debuffed','Suit rotates every 2 team hands'},detext={'#1#-Karten sind entkraeftet','Farbe wechselt alle 2 Teamhaende'},colour=HEX('558866'),
   recalc_debuff=function(self,card) return card.ability.set~='Joker' and card:is_suit(T.croupier_suit(),true) end,
   loc_vars=function() return {vars={localize(T.croupier_suit(),'suits_plural')}} end,
   collection_loc_vars=function() return {vars={localize('Spades','suits_plural')}} end}
}
T.blind_catalog=defs
for i,d in ipairs(defs) do
  SMODS.Blind({key=d.key,boss={min=1,max=10},mult=2,dollars=5,boss_colour=d.colour,
    atlas='blind_chips',prefix_config={atlas=false},pos={x=0,y=i+1},discovered=true,
    in_pool=enabled,loc_txt={['en-us']={name=d.name,text=d.text},de={name=d.de,text=d.detext}},
    modify_hand=d.modify_hand,defeat=d.defeat,recalc_debuff=d.recalc_debuff,loc_vars=d.loc_vars,collection_loc_vars=d.collection_loc_vars})
end
local set_cost=Card.set_cost
function Card:set_cost(...)
  set_cost(self,...)
  self.trinity_tax=nil
  if T.content_enabled() and G.GAME.trinity_shop_tax and
    (self.area==G.shop_jokers or self.area==G.shop_booster or self.area==G.shop_vouchers) then
    self.cost=self.cost+2;self.trinity_tax=true
  end
end
function T.clear_shop_tax(card)
  if not card or not card.trinity_tax then return end
  G.GAME.trinity_shop_tax=nil
  for _,area in ipairs({G.shop_jokers,G.shop_booster,G.shop_vouchers}) do
    for _,c in ipairs(area and area.cards or {}) do c:set_cost() end
  end
end
