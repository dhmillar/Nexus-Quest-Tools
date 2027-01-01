from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys,re,hashlib
home=Path(__file__).resolve().parent
base=home.parents[1]/'gatherer-selection2588/nqt-gatherer-independent-10h/tests/public-fresh07.lua'
candidate=Path(sys.argv[1]).resolve()
s=base.read_text().split('if scenario=="explicit-feed-off-login-existing-plate"')[0]
f=(home/'fresh-direct-v6-final.lua').read_text();cases=sys.argv[2:] or re.findall(r'scenario=="([^"]+)"',f)
bad=0
print('SHA',hashlib.sha256(candidate.read_bytes()).hexdigest(),flush=True)
for c in cases:
 try:
  l=LuaRuntime(unpack_returned_tuples=True);l.globals().arg=l.table_from({1:str(candidate),2:c});l.execute(s+f);print('GREEN',c,flush=True)
 except Exception as e:bad+=1;print('RED',c,str(e).splitlines()[0],flush=True)
print('TOTAL',len(cases)-bad,bad,flush=True)
