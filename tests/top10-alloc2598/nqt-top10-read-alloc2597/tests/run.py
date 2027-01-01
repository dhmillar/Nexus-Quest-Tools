from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
root=Path('nqt-release2597-questhud-structural-hold/source').resolve()
base=Path('nqt-top10-independent/held-progress-events.lua').read_text().split('progress[47][1].numFulfilled=5')[0]
# Retain actual public InitLevelGuide fixture and native event registration.
base=base.replace('local function observe(e,id)w.scripts.OnEvent(w,e,id)end','local function observe(e,id)assert(w.events[e], "unregistered "..e);w.scripts.OnEvent(w,e,id)end')
fresh=Path('nqt-top10-read-alloc2597/tests/fresh.lua').read_text()
def run(path,case):
 lua=LuaRuntime(unpack_returned_tuples=True);lua.globals().CASE=case
 result=lua.execute(base+fresh,str(root),str(Path(path).resolve()))
 return dict(result.items())
for c in sys.argv[1:] or ['unchanged-native-item-events','unchanged-real-log-events','ordinary-current-item-progress','ordinary-current-ready-progress','native-field-opaque-recovery','same-zone-change-no-combat-census','closed-guide-item-no-combat-census']:
 old=run(root,c);new=run('nqt-top10-read-alloc2597',c)
 assert all(old[k]==new[k] for k in old if k not in ('heapBurstKB','retainedKB','wallSeconds')),(c,old,new)
 print(c,'baseline',old,'candidate',new,flush=True)
