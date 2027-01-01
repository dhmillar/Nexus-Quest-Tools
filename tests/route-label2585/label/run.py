from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
bad=0
for case in sys.argv[3:]:
 l=LuaRuntime(unpack_returned_tuples=True)
 try:l.eval("assert(loadfile(...))",str(Path(__file__).with_name("public.lua")))(sys.argv[1],sys.argv[2],case)
 except Exception as e: print("RED",case,e);bad+=1
sys.exit(bool(bad))
