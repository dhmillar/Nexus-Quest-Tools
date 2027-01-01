from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys,hashlib
base=(Path(__file__).resolve().parent/'nqt-release2572/source/tests/test-pet-bar.lua').read_text().split('assert(loadfile("NQT/PetBar.lua"))')[0]
base+=(Path(__file__).resolve().parent/'nqt-pet-aura-cpu2598/tests/native.lua').read_text().split('-- Real ordinary aura stream')[0]
fresh=(Path(__file__).resolve().parent/'nqt-pet-aura-cpu2598-independent/fresh.lua').read_text()
cases=['named-only-active-and-unlisted','named-configured-empty-delayed-add','named-health-hidden-recovery','own-native-recycle-with-empty-names','actual-roster-two-named','native-aura-reader-error-recovery','disabled-during-active-pet-aura','named-census-unavailable-keeps-exact-owner']
def convert(t):
 if hasattr(t,'items'):return {k:convert(v) for k,v in t.items()}
 return t
print('SOURCE',hashlib.sha256(Path(sys.argv[2]).read_bytes()).hexdigest(),flush=True)
for c in sys.argv[3:] or cases:
 results=[]
 for path in sys.argv[1:3]:
  l=LuaRuntime(unpack_returned_tuples=True);l.globals().CASE=c
  results.append(convert(l.execute(base+fresh,path)))
 a,b=results
 for k in a:
  assert all(a[k][field]==b[k][field] for field in a[k] if field!='guid'),(c,a,b)
  assert b[k]['guid']<=a[k]['guid'],(c,a,b)
 print('PASS',c,results,flush=True)
