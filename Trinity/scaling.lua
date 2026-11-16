-- Applied once to the already computed native Blind target, including stake/Boss.
-- Keep tuning explicit; coefficients are initial calibration, not online balance proof.
local C={party={[2]=2.8,[3]=4.8,[4]=7.0},ante={},hardcore=1.25}
-- Optional per-Ante coefficients: C.ante[8]=1.1. Unspecified Antes use 1.0.
function C.factor(players,ante,mode)
  return assert(C.party[players],'2-4 players required')*(C.ante[ante] or 1)*(mode=='hardcore' and C.hardcore or 1)
end
return C
