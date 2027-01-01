from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
root=Path(sys.argv[1]).resolve()
fixture=Path(__file__).with_name('test-route-native-lod.lua')
cases=sys.argv[2:] or ["terrain-viewport","terrain-cold-combat","terrain-cold-taxi","terrain-cold-instance","terrain-cold-refusal","terrain-owner-change"]
for attack in cases:
 for surface in ('stock','openmap-own'):
  lua=LuaRuntime(unpack_returned_tuples=True)
  lua.eval("assert(loadfile(...))",str(fixture))(str(root),surface,True,str(root),attack)
  print("PASS",attack,surface,flush=True)
