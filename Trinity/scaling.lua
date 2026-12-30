-- Personal hands, shops and income scale linearly with seats. Add only 5% per
-- additional seat for shared build coverage/transfers; native stake/Ante growth
-- already supplies the difficulty curve. Human multiplayer calibration is pending.
local C={party={[2]=2.1,[3]=3.3,[4]=4.6},hardcore=1.25}
function C.factor(players,ante,mode)
  return assert(C.party[players],'2-4 players required')*(mode=='hardcore' and C.hardcore or 1)
end
-- 800*4.6 is 3679.999... in floating point, and a Big Blind multiplies by 1.5.
-- The nearest even number keeps every shown and compared target whole.
function C.amount(native,players,ante,mode)
  return 2*math.floor(native*C.factor(players,ante,mode)/2+.5)
end
return C
