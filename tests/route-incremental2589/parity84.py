from pathlib import Path
from lupa.lua51 import LuaRuntime
import hashlib,sys
fixture=Path('nqt-routing-independent-10h/tests/public-real-private84.lua').read_text()
# Observation only: replace first 9-pulse strict mini assertion with recorded
# physical counts. Keep original setup, native callbacks, terminal assertions.
old='for i=1,9 do advance(.12);assert(seen(Minimap)>0)end'
new='''local parityMiniBlank,parityWorldBlank,parityDualBlank=0,0,0
 for i=1,9 do advance(.12);local m,w=seen(Minimap),seen(activeCanvas);if m==0 then parityMiniBlank=parityMiniBlank+1 end;if w==0 then parityWorldBlank=parityWorldBlank+1 end;if m==0 and w==0 then parityDualBlank=parityDualBlank+1 end;print("PARITY PULSE",i,m,w,AT.GetQuestRouteStatus(),AT.GetQuestNavigationID())end
 print("PARITY BLANK",parityMiniBlank,parityWorldBlank,parityDualBlank)'''
assert fixture.count(old)==1
p=fixture.replace(old,new,1)
old2='assert(hit>0,"actual native hidden suffix callback not reached");assert(foreignWrites==0 and stale==0)'
new2='print("PARITY CALLBACK",hit,foreignWrites,stale);assert(hit>0 and foreignWrites==0)'
assert p.count(old2)==1;p=p.replace(old2,new2,1)
# Observe any pre-existing stale-visible boundary count as well; do not
# suppress the terminal paired-route and selected-owner checks.
old3='assert(stale==0 and foreignWrites==0)\nelseif attack:find("^fresh83%-")'
new3='print("PARITY END",stale,foreignWrites);assert(foreignWrites==0)\nelseif attack:find("^fresh83%-")'
assert p.count(old3)==1;p=p.replace(old3,new3,1)
for label,root,rd,wd in [
 ('installed',Path('nqt-release2588-gatherer5-hold/source'), 'bb00b59dfe3f31e4efc528d4586c806bec12f5a0f9a443bb3585c75fc98238af','8fe69264b4a3af998e6c741418ce95c4a35b18f5f4b64fa524852c1ee3a19573'),
 ('candidate',Path(sys.argv[1]),'37773357cd4c74544fa577a3e3c10e3800920ae64dbd52fbe2ba45b3142a7d85','23ca44222257375f108d01e377ce41cc9f8a74344f65a21c50980b7603edd8f0')]:
 print('PARITY SOURCE',label,rd,wd,flush=True)
 for f,d in [('Route.lua',rd),('WorldRoute.lua',wd)]:assert hashlib.sha256((root/'NQT'/f).read_bytes()).hexdigest()==d
 l=LuaRuntime(unpack_returned_tuples=True)
 try:l.execute(fixture,str(root),'stock',True,str(root),'fresh84-suffix-select-other-owner')
 except Exception as e:assert label=='installed' and ':499: assertion failed!' in str(e),e;print('STRICT EXPECTED RED',label,str(e).splitlines()[0],flush=True)
 else:assert label=='candidate';print('STRICT GREEN',label,flush=True)
 l=LuaRuntime(unpack_returned_tuples=True);l.execute(p,str(root),'stock',True,str(root),'fresh84-suffix-select-other-owner');print('PARITY RECOVERED',label,flush=True)
