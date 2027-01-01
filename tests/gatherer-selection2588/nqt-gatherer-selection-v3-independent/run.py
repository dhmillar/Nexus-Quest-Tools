from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys,re
fixture=Path('nqt-gatherer-independent-10h/tests/public-fresh14.lua').read_text().split('if scenario=="art-refusal-direct-host-then-alias-missing"')[0]
fixture+=Path('nqt-gatherer-selection-independent/fresh.lua').read_text().split('if scenario=="selection-unlearned-ore-locally-herb-only"')[0]
fresh=Path('nqt-gatherer-selection-v3-independent/fresh.lua').read_text()
cases=re.findall(r'scenario=="([^"]+)"',fresh)
bad=0
for c in cases:
 try:
  lua=LuaRuntime(unpack_returned_tuples=True);lua.globals().arg=lua.table_from({1:sys.argv[1],2:c});lua.execute(fixture+fresh)
 except Exception as e: bad+=1;print('FAIL',c,str(e).splitlines()[0])
print('RESULT',len(cases)-bad,'/',len(cases));sys.exit(bool(bad))
