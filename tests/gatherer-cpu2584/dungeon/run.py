import sys
from pathlib import Path
from lupa.lua51 import LuaRuntime
failed=0
for case in sys.argv[4:]:
 l=LuaRuntime(unpack_returned_tuples=True)
 try:l.eval("assert(loadfile(...))",str(Path(__file__).with_name("public.lua")))(*sys.argv[1:4],case)
 except Exception as e:print("RED",case,e);failed+=1
sys.exit(bool(failed))
