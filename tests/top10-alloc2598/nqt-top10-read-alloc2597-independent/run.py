from pathlib import Path
from lupa.lua51 import LuaRuntime
import hashlib,sys
root=Path(sys.argv[1]).resolve()
cand=Path(sys.argv[2]).resolve()
base=Path('nqt-top10-independent/held-progress-events.lua').read_text().split('progress[47][1].numFulfilled=5')[0]
fresh=Path(__file__).with_name('fresh.lua').read_text()
cases=['native-member-error-and-recovery','native-whole-row-opaque','native-list-opaque','native-objective-label-without-entity','native-objective-add-remove','native-quest-turnin-removal','native-key-alias-conflict','native-required-finished-mismatch']
print('SOURCE',hashlib.sha256((cand/'NQT/LevelGuideKillXP.lua').read_bytes()).hexdigest(),flush=True)
for c in sys.argv[3:] or cases:
 results=[]
 for p in (root,cand):
  lua=LuaRuntime(unpack_returned_tuples=True);lua.globals().CASE=c
  results.append(dict(lua.execute(base+fresh,str(root),str(p)).items()))
 assert results[0]==results[1],(c,results)
 print('PASS',c,results[1],flush=True)
