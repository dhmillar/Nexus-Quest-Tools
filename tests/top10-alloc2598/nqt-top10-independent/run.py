from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
root,candidate=map(lambda p:str(Path(p).resolve()),sys.argv[1:3])
cases=sys.argv[3:] or [
 'frozen-baseline.lua','party-level-event.lua','held-progress-events.lua','noncombat-typed-monster.lua',
 'exact-group-rate.lua','gray-zero-group.lua','bag-event.lua','alternate-exact-loot-source.lua',
 'roster-terrain.lua','eligibility-matrix.lua','ready-revoke.lua','chart-resize-axis.lua']
for f in cases:
 lua=LuaRuntime(unpack_returned_tuples=True)
 lua.eval("assert(loadfile(...))",str(Path(__file__).with_name(f)))(root,candidate)
 print("PASS independent",f,flush=True)
