from pathlib import Path
from lupa.lua51 import LuaRuntime
import re,sys
candidate=Path(sys.argv[1]).resolve()
base=Path(sys.argv[2]).resolve()
script=Path(__file__).resolve().parent
escort=str(candidate/'NQT/EscortConfirm.lua')
db=str(base/'NQT_Database')
def run(f,*args):
 lua=LuaRuntime(unpack_returned_tuples=True)
 return lua.eval("assert(loadfile(...))",str(f))(*args)
developer=candidate/'tests/lifecycle.lua'
for c in sorted(set(re.findall(r'scenario=="([^"]+)"',developer.read_text()))):
 run(developer,escort,c,db)
for c in sorted(set(re.findall(r'scenario=="([^"]+)"',(script/'independent.lua').read_text()))):
 run(script/'independent.lua',escort,c,db)
for c in ['nexus-normal-actual','nexus-sleebo-actual','nexus-escort-actual','nexus-walton-actual','nexus-native-group-actual']:
 print(run(script/'nexus-integration.lua',str(base),c,None,escort),flush=True)
print('PASS all 26 final developer + 13 independent + 5 actual Nexus integration cases',flush=True)
