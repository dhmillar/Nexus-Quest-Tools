"""Exact public Route.lua taxi gate and pre-existing physical route regression."""
from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
base=Path(sys.argv[1]).resolve()
candidate=Path(sys.argv[2]).resolve()
fixture=Path(__file__).with_name("taxi-pause-fixture.lua").resolve()
for host in ("stock","openmap-own"):
    vm=LuaRuntime(unpack_returned_tuples=True)
    try:vm.eval("assert(loadfile(...))",str(fixture))(str(base),host,False,None,"baseline")
    except Exception as exc:
        assert "baseline changed map 6 -> 96" in str(exc),exc
        print("RED verified",host,str(exc).splitlines()[0])
    else:raise AssertionError("baseline unexpectedly passed")
for case in ("primary","zone","native-events","queued","canvas","uncertain","cold","missed-control","frame-fallback","disabled","diagnostic"):
    for host in ("stock","openmap-own"):
        vm=LuaRuntime(unpack_returned_tuples=True)
        vm.eval("assert(loadfile(...))",str(fixture))(str(base),host,False,str(candidate),case)
for host in ("stock","openmap-own"):
    for case in ("primary","canvas-rectangle","canvas-dimensions","world-reveal","minimap-reveal","terrain-viewport"):
        vm=LuaRuntime(unpack_returned_tuples=True)
        vm.globals().candidateWorldPath=str(candidate/"NQT/WorldRoute.lua")
        vm.globals().baseWorldPath=str(base/"NQT/WorldRoute.lua")
        vm.execute("local native=loadfile;function loadfile(path) if path==candidateWorldPath then path=baseWorldPath end;return native(path) end")
        inherited=base/"tests/route-viewport-fixture.lua"
        vm.eval("assert(loadfile(...))",str(inherited))(str(base),host,case=="terrain-viewport",str(candidate),case)
        print("PASS prior physical route regression",host,case)
print("PASS 2 reproduced reds, 22 taxi cases, 12 prior route regressions")
