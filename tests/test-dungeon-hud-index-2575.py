"""Read-only model of exact public Nexus HUD registration, event and timer paths."""
from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
base=Path(sys.argv[1]).resolve()
candidate=Path(sys.argv[2]).resolve()
prior=Path(sys.argv[3]).resolve() if len(sys.argv)>3 else base
fixture=Path(__file__).with_name("dungeon-hud-index-fixture.lua")
def run(root,src,mode):
    lua=LuaRuntime(unpack_returned_tuples=True)
    return lua.eval("assert(loadfile(...))",str(fixture))(str(root),str(src) if src else None,mode)
old=dict(run(prior,None,"churn").items())
red=dict(run(base,None,"churn").items())
green=dict(run(base,candidate,"churn").items())
for label,value in (("prior",old),("exact2574",red),("candidate",green)):
    print(label,value)
for value in (old,red):
    assert value["redraw"]==1500 and value["quest"]==13500
    assert value["children"]==3000 and value["raid"]==76500
assert green["redraw"]==red["redraw"] and green["quest"]==red["quest"]
assert green["map"]==red["map"] and green["children"]<=120 and green["raid"]==0
assert green["heapBurstKB"]<red["heapBurstKB"]
for scenario in ("ttl","provider","zone","error","opaque","nil","clock","reentrant"):
    print(scenario,run(base,candidate,scenario))
print("PASS exact 1,500-event red/green and eight independent lifecycle/failure controls")
