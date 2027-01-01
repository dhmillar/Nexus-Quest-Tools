from pathlib import Path
from lupa.lua51 import LuaRuntime
import math
root='nqt-release2595-sweep106-hold/source'
old='nqt-routing-10h/sweep106';new='nqt-routing-10h/sweep112'
cases=[
('nqt-routing-independent-10h/tests/public-real-pin105.lua','pin101-fresh105-boundary'),
('nqt-routing-independent-10h/tests/public-real-pin105.lua','pin101-fresh105-camera'),
('nqt-routing-independent-10h/tests/public-real-pin105.lua','pin101-fresh105-close-reopen'),
('nqt-routing-independent-10h/tests/public-real-pin105.lua','pin101-fresh105-repin'),
('nqt-routing-independent-10h/tests/public-real-pin105.lua','pin101-fresh105-taxi'),
('nqt-routing-independent-10h/tests/public-real-pin107.lua','receipt106-fresh107-hit-double-repin'),
('nqt-routing-independent-10h/tests/public-real-pin107.lua','receipt106-fresh107-scoped-same-repin'),
('nqt-routing-10h/tests/physical-sweep107-repeat-native.lua','pin107-repeat-ordinary'),
]
begin=r'''
parityBase={}
for k,v in pairs(reads)do parityBase[k]=v end
parityBase.draw=drawWrites;parityBase.hide=hidden;parityBase.reqWalk=reqWalk;parityBase.reqReplan=reqReplan;parityBase.alloc=questAlloc()
paritySecret=0;parityOldSecret=issecretvalue
issecretvalue=function(v)paritySecret=paritySecret+1;return parityOldSecret(v)end
paritySteps=0;debug.sethook(function()paritySteps=paritySteps+100 end,"",100)
'''
end=r'''
debug.sethook()
local out={}
for k,v in pairs(reads) do out[#out+1]=k.."="..(v-(parityBase[k] or 0)) end
out[#out+1]="draw="..(drawWrites-parityBase.draw);out[#out+1]="hide="..(hidden-parityBase.hide)
out[#out+1]="reqWalk="..(reqWalk-parityBase.reqWalk);out[#out+1]="replan="..(reqReplan-parityBase.reqReplan);out[#out+1]="alloc="..(questAlloc()-parityBase.alloc)
out[#out+1]="secret="..paritySecret
table.sort(out)
local g={}
for _,l in ipairs(lines)do
 if l.line and not l.nqtHerbThickness and l.parent and l:IsVisible() and l:GetEffectiveAlpha()>0 and l.start and l.finish then
  local host=l.parent.parent==Minimap and "mini" or l.parent.parent==activeCanvas and "world" or "other"
  local _,p,a,b=l:GetStartPoint();local _,q,c,d=l:GetEndPoint()
  g[#g+1]=string.format("%s:%.12f:%.12f:%.12f:%.12f:%.12f",host,a,b,c,d,l:GetThickness())
 end
end
table.sort(g)
return table.concat(out,","),table.concat(g,"|"),paritySteps
'''
def run(file,case,var,cand):
 s=Path(file).read_text()
 marker='if attack:find("^selected101%-") then'
 assert marker in s
 s=s.replace(marker,begin+marker,1)+end
 return LuaRuntime(unpack_returned_tuples=True).execute(s,root,var,True,cand,case)
n=bad=0
for file,case in cases:
 for v in ('stock','openmap-own'):
  try:
   a,g,steps=run(file,case,v,old);b,h,newSteps=run(file,case,v,new)
   assert a==b,(a,b)
   assert g==h, 'actual native endpoints/geometry mismatch'
   print('GREEN',case,v,'VM steps',steps,newSteps,'gain',round((steps-newSteps)*100/steps,3),'native',a,flush=True);n+=1
  except Exception as e: print('RED',case,v,e,flush=True);bad+=1
print('TOTAL',n,bad,flush=True)
