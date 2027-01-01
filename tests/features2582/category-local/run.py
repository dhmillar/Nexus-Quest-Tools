from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
root,candidate=map(lambda p:str(Path(p).resolve()),sys.argv[1:3])
for case in sys.argv[3:] or ['initial','collapse','allzones','search','recent','geometry']:
 lua=LuaRuntime(unpack_returned_tuples=True)
 lua.eval('assert(loadfile(...))',str(Path(__file__).with_name('test-filter-xp.lua')))(root,candidate,case)
