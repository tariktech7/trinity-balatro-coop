-- Cosmetic native DeckSkin choices. Numbers and Aces deliberately use the
-- framework's original atlas fallback, just like vanilla collaboration skins.
local T=TRINITY
T.anime_skins={}
for _,scale in ipairs({'1x','2x'}) do
  for _,file in ipairs({'anime_faces.png','anime_faces_hc.png'}) do
    if not T.fs.getInfo(T.mod.path..'assets/'..scale..'/'..file) then return end
  end
end
T.anime_skins={
  {suit='Hearts',key='anime_dragonball',name='Dragon Ball',characters={'Vegeta','Bulma','Son Goku'}},
  {suit='Spades',key='anime_onepiece',name='One Piece',characters={'Zoro','Nami','Ruffy / Luffy'}},
  {suit='Diamonds',key='anime_naruto',name='Naruto',characters={'Sasuke','Sakura','Naruto'}},
  {suit='Clubs',key='anime_bluelock',name='Blue Lock',characters={'Bachira','Chigiri','Isagi'}}
}
local skin_names={
  anime_bluelock={default="Blue Lock",["ja"]="ブルーロック",["ko"]="블루 록",["ru"]="Синяя тюрьма",["zh_CN"]="蓝色监狱",["zh_TW"]="藍色監獄"},
  anime_dragonball={default="Dragon Ball",["ja"]="ドラゴンボール",["ko"]="드래곤볼",["ru"]="Драконий жемчуг",["zh_CN"]="龙珠",["zh_TW"]="七龍珠"},
  anime_naruto={default="Naruto",["ja"]="NARUTO",["ko"]="나루토",["ru"]="Наруто",["zh_CN"]="火影忍者",["zh_TW"]="火影忍者"},
  anime_onepiece={default="One Piece",["ja"]="ONE PIECE",["ko"]="원피스",["ru"]="Ван-Пис",["zh_CN"]="航海王",["zh_TW"]="航海王"},
}
SMODS.Atlas{key='anime_faces',path='anime_faces.png',px=71,py=95}
SMODS.Atlas{key='anime_faces_hc',path='anime_faces_hc.png',px=71,py=95}
for row,d in ipairs(T.anime_skins) do
  local pos={Jack={pos={x=0,y=row-1}},Queen={pos={x=1,y=row-1}},King={pos={x=2,y=row-1}}}
  SMODS.DeckSkin{key=d.key,suit=d.suit,loc_txt=skin_names[d.key],palettes={
    {key='lc',ranks={'Jack','Queen','King'},display_ranks={'King','Queen','Jack'},atlas='trinity_anime_faces',pos_style=pos},
    {key='hc',ranks={'Jack','Queen','King'},display_ranks={'King','Queen','Jack'},atlas='trinity_anime_faces_hc',pos_style=pos,hc_default=true}
  }}
end

-- Match the generated corner indices to the installed game's ink. Only colours
-- are sampled; no original texture pixels are copied into distributable files.
function T.skin_corner(x,y)
  return x<11 and y<26 or x>=62 and y>=69
end
-- The generated sheet includes opaque paper. Native collab fronts contain only
-- ink/art: the Card's center supplies the paper AND its enhancement underneath.
-- Clear edge-connected paper per cell, retaining enclosed white art highlights.
-- Work on our runtime clone only; never alter another skin or the source PNGs.
function T.clear_skin_paper(data)
  local scale=data:getWidth()/(71*3)
  local w,h=71*scale,95*scale
  local cleared=0
  for row=0,3 do for col=0,2 do
    local seen,queue={},{}
    local function visit(x,y)
      if x<0 or x>=w or y<0 or y>=h then return end
      local index=y*w+x
      if seen[index] then return end
      seen[index]=true
      local r,g,b,a=data:getPixel(col*w+x,row*h+y)
      if a>0 and math.min(r,g,b)>=.9 and math.max(r,g,b)-math.min(r,g,b)<=.08 then
        data:setPixel(col*w+x,row*h+y,r,g,b,0)
        cleared=cleared+1;queue[#queue+1]={x,y}
      end
    end
    -- Include the margins inside the generated outline, not just the outermost
    -- row. Portrait frames/coloured ink bound the flood and protect white detail.
    for y=0,h-1 do for x=0,w-1 do
      if x<11*scale or x>=62*scale or y<8*scale or y>=87*scale then visit(x,y) end
    end end
    local i=1
    while i<=#queue do
      local p=queue[i];i=i+1
      visit(p[1]-1,p[2]);visit(p[1]+1,p[2]);visit(p[1],p[2]-1);visit(p[1],p[2]+1)
    end
  end end
  return cleared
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
  atlas.trinity_paper_pixels=T.clear_skin_paper(data)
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
  if atlas.trinity_corrected_data then atlas.trinity_corrected_data:release() end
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
