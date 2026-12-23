-- Display-only card flights between a teammate's panel and the native areas.
-- Ledger, deck and inventories always change at once; only copies travel.
local T=TRINITY
local M={flight=.5}
T.motion=M
-- A flight starts or ends at that teammate's preview, else at the panel, else
-- just past the right edge of the room.
function M.anchor(who)
  local canvas=T.preview_canvases and T.preview_canvases[who]
  local box=canvas and not canvas.REMOVED and canvas or T.preview_box
  if box and not box.REMOVED and box.VT then
    return box.VT.x+box.VT.w/2-G.CARD_W/2,box.VT.y+box.VT.h/2-G.CARD_H/2
  end
  return G.ROOM.T.w+1,G.ROOM.T.h*.35
end
-- Card identities start with the seat that created them.
function M.owner(uid)return type(uid)=='string'and uid:match('^(.*):%d+:%d+$')or nil end
function M.passive(card)
  for _,state in ipairs({'click','drag','hover','collide'})do card.states[state].can=false end
  card.no_ui=true;card.trinity_display_only=true
end
-- Place a real card at the teammate's panel; its native area then pulls it in.
function M.arrive(card,who)
  local x,y=M.anchor(who)
  card.T.x,card.T.y=x,y;card.VT.x,card.VT.y=x,y;card.VT.scale=.45
  play_sound('card1',.9,.6)
end
local function discard(copy)
  if copy.REMOVED or copy.removed then return end
  local key=copy.config.center.key
  local used=G.GAME and G.GAME.used_jokers;local before=used and used[key]
  copy:remove()
  if used then used[key]=before end
end
-- Call before removing the real card. The copy never enters an area or a deck.
function M.depart(card,who)
  local used=G.GAME.used_jokers;local key=card.config.center.key;local before=used and used[key]
  local sort=G.sort_id
  local front=card.config.card and card.config.card.suit and card.config.card or nil
  local copy=Card(card.T.x,card.T.y,card.T.w,card.T.h,front,card.config.center,{bypass_discovery_center=true,bypass_discovery_ui=true})
  G.sort_id=sort;copy.sort_id=-copy.ID
  if used then used[key]=before end
  copy.edition=card.edition;copy.seal=card.seal;copy.debuff=card.debuff
  copy.facing=card.facing;copy.sprite_facing=card.sprite_facing
  for _,field in ipairs({'x','y','r','scale'})do copy.VT[field]=card.VT[field]end
  M.passive(copy)
  copy.T.x,copy.T.y=M.anchor(who);copy.T.r=0;copy.T.scale=.45
  play_sound('card1',1.1,.6)
  G.E_MANAGER:add_event(Event({trigger='after',delay=M.flight,timer='REAL',blockable=false,blocking=false,
    func=function()discard(copy);return true end}))
  return copy
end
return M
