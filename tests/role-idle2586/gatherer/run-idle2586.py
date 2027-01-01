from lupa.lua51 import LuaRuntime
import sys
from pathlib import Path
fixture=Path(__file__).with_name('public-idle2586.lua').read_text()
bad=0
for case in sys.argv[2:]:
    try:
        lua=LuaRuntime(unpack_returned_tuples=True)
        lua.globals().arg=lua.table_from({1:sys.argv[1],2:case})
        lua.execute(fixture)
    except Exception as err:
        bad+=1;print("FAIL",case,str(err),flush=True)
sys.exit(bool(bad))
