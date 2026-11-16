local C={alphabet='0123456789ABCDEFGHJKMNPQRSTVWXYZ'}
function C.normalize(code)
  if type(code)~='string' or #code>32 then return nil,'Invalid lobby code' end
  code=code:upper():gsub('%s',''):gsub('%-',''):gsub('O','0'):gsub('[IL]','1')
  if #code~=6 then return nil,'Enter the six-character lobby code' end
  for c in code:gmatch('.') do if not C.alphabet:find(c,1,true) then return nil,'Invalid lobby code' end end
  return code
end
function C.generate(entropy)
  assert(type(entropy)=='string' and #entropy>=12 and entropy:match('^%x+$'))
  local out={}
  for i=1,6 do local n=tonumber(entropy:sub(i*2-1,i*2),16)%32;out[i]=C.alphabet:sub(n+1,n+1) end
  return table.concat(out)
end
return C
