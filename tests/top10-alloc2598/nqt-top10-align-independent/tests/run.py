from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
root,candidate=[str(Path(s).resolve()) for s in sys.argv[1:3]]
t=Path(__file__).parent
for f,scenario in [('held-subtitle.lua',None),('tall-font.lua',None),('fresh-public.lua','mixed'),('fresh-public.lua','hover-cycle'),('fresh-public.lua','stale-press'),('fresh-public.lua','capacity')]:
 l=LuaRuntime(unpack_returned_tuples=True)
 l.eval('assert(loadfile(...))',str(t/f))(root,root,candidate,scenario)
 print('PASS independent',f,scenario or '',flush=True)

def snapshot(mode):
 l=LuaRuntime(unpack_returned_tuples=True)
 return l.eval('assert(loadfile(...))',str(t/'frozen-event-identity.lua'))(root,root,candidate,mode)
assert snapshot('frozen')==snapshot('candidate'), 'exact chart ranking/horizontal axis/metrics differed from official .2581'
print('PASS independent exact frozen chart model/membership/axis labels/lengths after 20 area events, zero rebuild/terrain')
