from pathlib import Path
from lupa.lua51 import LuaRuntime
import re,sys,json
root=Path(sys.argv[2]).resolve().parents[1]
base=(Path(__file__).resolve().parent/'nqt-dungeon-hud-index2575/tests/dungeon-hud-index-fixture.lua').read_text().split('if mode=="churn" then')[0]
# Exact signed existing fallback names, modeled native continent zone list.
source=(root/'NQT/LevelGuide.lua').read_text().split('local classicZones={',1)[1].split('}',1)[0]
block=(root/'NQT/LevelGuide.lua').read_text().split('local classicZones={',1)[1].split('local instanceDefs=',1)[0]
rows=[(int(mid),name) for mid,name in re.findall(r'\{\d+,(\d+),\d+,\d+,"([^"]+)"\}',block) if int(mid) in range(1416,1438)]
zone_rows='{'+','.join('{mapID='+str(mid)+',mapType=3,name='+json.dumps(name)+',parentMapID=1415}' for mid,name in rows)+'}'
insert=(Path(__file__).resolve().parent/'nqt-questhud-structural2596/tests/native-setup.lua').read_text().replace('ZONE_ROWS_HERE',zone_rows)
base=base.replace('assert(loadfile(root.."/NQT/DungeonCatalog.lua"))',insert+'\nassert(loadfile(root.."/NQT/DungeonCatalog.lua"))',1)
fresh=(Path(__file__).resolve().parent/'nqt-questhud-structural2596-independent/fresh.lua').read_text()
def convert(v):
 if hasattr(v,'items'):return {str(k):convert(x) for k,x in v.items()}
 return v
for case in sys.argv[3:] or ['churn','collapsed-churn','memberships','ambiguity','current-override','cache-isolation','native-quest-order','provider-zone-change']:
 results=[]
 for p in sys.argv[1:3]:
  lua=LuaRuntime(unpack_returned_tuples=True)
  results.append(convert(lua.execute(base+fresh.replace('return progress()', 'return {progress=progress(), native=snapshot(), objective=objectiveCount}'),str(root),p,case)))
 if 'churn' in case:
  print(case,'baseline',results[0],'candidate',results[1])
  assert all(results[0][k]==results[1][k] for k in ('map','quest','objective','children','redraw','raid','frames'))
 else:
  assert results[0]==results[1],(case,results)
  print(case,'PASS exact native model parity',results[1])
