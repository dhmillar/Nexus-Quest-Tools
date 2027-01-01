from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
root,previous,candidate=map(lambda p:str(Path(p).resolve()),sys.argv[1:4])
base=Path(__file__).parent
def execute(f,*args):
 lua=LuaRuntime(unpack_returned_tuples=True)
 return lua.eval("assert(loadfile(...))",str(base/f))(root,previous,candidate,*args)
for f in ['real-desolace-itemization.lua','stale-level-click.lua','stale-level-open.lua','held-progress-popup.lua','partial-roster-popup.lua','scroll-modal-pool.lua','view-lifecycle.lua','popup-resize-layout.lua']:
 execute(f);print('PASS independent',f,flush=True)
f='frozen-chart-identity.lua'
old,new=execute(f,'frozen'),execute(f,'candidate')
assert old==new
print(new)
print('PASS exact frozen .2580 vs candidate all ten ranked chart snapshot/model and visible bars identical')
