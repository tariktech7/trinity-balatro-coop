-- Cosmetic native DeckSkin choices. Numbers and Aces deliberately use the
-- framework's original atlas fallback, just like vanilla collaboration skins.
local T=TRINITY
T.anime_skins={
  {suit='Hearts',key='anime_dragonball',name='Dragon Ball',characters={'Vegeta','Bulma','Son Goku'}},
  {suit='Spades',key='anime_onepiece',name='One Piece',characters={'Zoro','Nami','Ruffy / Luffy'}},
  {suit='Diamonds',key='anime_naruto',name='Naruto',characters={'Sasuke','Sakura','Naruto'}},
  {suit='Clubs',key='anime_bluelock',name='Blue Lock',characters={'Bachira','Chigiri','Isagi'}}
}
SMODS.Atlas{key='anime_faces',path='anime_faces.png',px=71,py=95}
SMODS.Atlas{key='anime_faces_hc',path='anime_faces_hc.png',px=71,py=95}
for row,d in ipairs(T.anime_skins) do
  local pos={Jack={pos={x=0,y=row-1}},Queen={pos={x=1,y=row-1}},King={pos={x=2,y=row-1}}}
  SMODS.DeckSkin{key=d.key,suit=d.suit,loc_txt={['en-us']=d.name,de=d.name},palettes={
    {key='lc',ranks={'Jack','Queen','King'},display_ranks={'King','Queen','Jack'},atlas='trinity_anime_faces',pos_style=pos},
    {key='hc',ranks={'Jack','Queen','King'},display_ranks={'King','Queen','Jack'},atlas='trinity_anime_faces_hc',pos_style=pos,hc_default=true}
  }}
end
