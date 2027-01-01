"""Actual public route refresh integration; each attempt forces a verified native fault."""
import pathlib,sys
from lupa.lua51 import LuaRuntime
root=pathlib.Path(sys.argv[1] if len(sys.argv)>1 else ".").resolve()
candidate=pathlib.Path(sys.argv[2]).resolve() if len(sys.argv)>2 else root
fixture=pathlib.Path(__file__).with_name("route-viewport-fixture.lua")
for attack in ("primary","canvas-rectangle","canvas-dimensions","world-reveal","minimap-reveal","terrain-viewport"):
    for surface in ("stock","openmap-own"):
        vm=LuaRuntime(unpack_returned_tuples=True)
        vm.eval("assert(loadfile(...))",str(fixture))(str(root),surface,attack=="terrain-viewport",str(candidate),attack)
        print("PASS",attack,surface)
