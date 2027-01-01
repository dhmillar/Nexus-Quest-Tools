from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
root=Path(sys.argv[1]).resolve(); candidate=Path(sys.argv[2]).resolve()
for f in sys.argv[3:] or ['test-combat-xp.lua']:
 lua=LuaRuntime(unpack_returned_tuples=True)
 lua.eval("assert(loadfile(...))",str(Path(__file__).with_name(f)))(str(root),str(candidate))
