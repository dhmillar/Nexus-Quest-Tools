from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
root,previous,candidate=[str(Path(p).resolve()) for p in sys.argv[1:4]]
for f in sys.argv[4:]:
 lua=LuaRuntime(unpack_returned_tuples=True)
 lua.eval("assert(loadfile(...))",str(Path(__file__).with_name(f)))(root,previous,candidate)
