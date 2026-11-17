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

-- Match the generated corner indices to the installed game's ink. Only colours
-- are sampled; no original texture pixels are copied into distributable files.
function T.skin_corner(x,y)
  return x<11 and y<26 or x>=60 and y>=69
end
function T.skin_ink(data,front,scale)
  local counts,best,colour={},0
  for y=0,30*scale-1 do for x=0,11*scale-1 do
    local r,g,b,a=data:getPixel(front.pos.x*71*scale+x,front.pos.y*95*scale+y)
    if a>.9 and math.min(r,g,b)<.75 then
      local key=string.format('%d:%d:%d',math.floor(r*255+.5),math.floor(g*255+.5),math.floor(b*255+.5))
      counts[key]=(counts[key] or 0)+1
      if counts[key]>best then best=counts[key];colour={r,g,b} end
    end
  end end
  return assert(colour,'Original card corner ink not found')
end
function T.match_skin_ink(atlas,palette)
  local original=G.ASSET_ATLAS['cards_'..(palette=='hc' and 2 or 1)]
  if not atlas or not atlas.image_data or not original then return end
  if atlas.trinity_ink_source==original.image then return end
  local path
  for _,v in ipairs(G.asset_atli or {})do if v.name==original.name then path=v.path;break end end
  if not path then return end
  local native=love.image.newImageData(path)
  local scale=native:getWidth()/original.image:getWidth()
  local data=atlas.image_data:clone();local own_scale=data:getWidth()/(71*3)
  atlas.trinity_ink_colours={};atlas.trinity_ink_pixels=0
  for row,d in ipairs(T.anime_skins)do
    local front=G.P_CARDS[({Hearts='H',Spades='S',Diamonds='D',Clubs='C'})[d.suit]..'_2']
    local colour=T.skin_ink(native,front,scale);atlas.trinity_ink_colours[d.suit]=colour
    for col=0,2 do for y=0,95*own_scale-1 do for x=0,71*own_scale-1 do
      if T.skin_corner(math.floor(x/own_scale),math.floor(y/own_scale)) then
        local px,py=col*71*own_scale+x,(row-1)*95*own_scale+y
        local r,g,b,a=data:getPixel(px,py)
        if a>.05 and math.min(r,g,b)<.75 then
          data:setPixel(px,py,colour[1],colour[2],colour[3],a)
          atlas.trinity_ink_pixels=atlas.trinity_ink_pixels+1
        end
      end
    end end end
  end
  atlas.image:replacePixels(data)
  atlas.trinity_corrected_data=data;atlas.trinity_ink_source=original.image
  native:release()
end
local original_front=get_front_spriteinfo
function get_front_spriteinfo(front,...)
  local atlas,pos,args=original_front(front,...)
  if atlas==G.ASSET_ATLAS.trinity_anime_faces then T.match_skin_ink(atlas,'lc')
  elseif atlas==G.ASSET_ATLAS.trinity_anime_faces_hc then T.match_skin_ink(atlas,'hc') end
  return atlas,pos,args
end
