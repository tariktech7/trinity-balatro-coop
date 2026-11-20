return function(test)
  test('without the optional anime sheets no anime atlas or deck skin is registered',function()
    local front=function()end
    local unexpected=function()error('unexpected skin registration')end
    local env=setmetatable({TRINITY={mod={path='Trinity/'},fs={getInfo=function(path)return not path:find('2x',1,true) end}},
      SMODS={Atlas=unexpected,DeckSkin=unexpected},get_front_spriteinfo=front},{__index=_G})
    setfenv(assert(loadfile('Trinity/skins.lua')),env)()
    assert(#env.TRINITY.anime_skins==0 and env.get_front_spriteinfo==front)
  end)
  test('anime paper exposes native centers and retains enclosed white art at 1x/2x',function()
    local env=setmetatable({TRINITY={mod={path='Trinity/'},fs={getInfo=function()return true end}},SMODS={Atlas=function()end,DeckSkin=function()end},get_front_spriteinfo=function()end},{__index=_G})
    local chunk=assert(loadfile('Trinity/skins.lua'));setfenv(chunk,env);chunk()
    for _,scale in ipairs({1,2})do
      local pixels={};local w,h=213*scale,380*scale
      local data={getWidth=function()return w end}
      function data:getPixel(x,y)
        local p=pixels[y*w+x];if p then return unpack(p) end
        return .99,.98,.97,1
      end
      function data:setPixel(x,y,...)pixels[y*w+x]={...}end
      -- An enclosed white highlight, bounded by dark character ink.
      for y=39*scale,43*scale do for x=29*scale,33*scale do
        if y==39*scale or y==43*scale or x==29*scale or x==33*scale then data:setPixel(x,y,.1,.2,.3,1)end
      end end
      data:setPixel(5*scale,5*scale,.9,.2,.1,1)
      local cleared=env.TRINITY.clear_skin_paper(data);assert(cleared>0)
      local _,_,_,a=data:getPixel(35*scale,2*scale);assert(a==0,'opaque outer paper')
      local _,_,_,inside=data:getPixel(31*scale,41*scale);assert(inside==1,'white art erased')
      local r,g,b,ink=data:getPixel(5*scale,5*scale);assert(r==.9 and g==.2 and b==.1 and ink==1,'suit ink changed')
      assert(env.TRINITY.clear_skin_paper(data)==0,'not idempotent')
      local _,_,_,last=data:getPixel(w-1,h-1);assert(last==0,'last cell paper retained')
    end
  end)
end
