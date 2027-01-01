from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
bad=0
for case in sys.argv[2:]:
 lua=LuaRuntime(unpack_returned_tuples=True)
 lua.globals().arg=lua.table_from([sys.argv[1],case])
 try: lua.execute(Path(__file__).with_name("test.lua").read_text())
 except Exception as e: print("RED",case,e);bad+=1
sys.exit(bool(bad))
