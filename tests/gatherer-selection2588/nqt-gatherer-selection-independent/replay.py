from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
root=Path('nqt-gatherer-independent-10h')
mapping={'prior':'public','v3-fresh':'public-fresh03','v5-fresh':'public-fresh05','v6-fresh':'public-fresh06','v7-fresh':'public-fresh07','fresh08':'public-fresh08','fresh09':'public-fresh09','fresh10':'public-fresh10','fresh11':'public-fresh11','fresh12':'public-fresh12','v13-fresh':'public-fresh13','fresh14':'public-fresh14','fresh':'public-idle2586'}
total=bad=0
for suffix,n in mapping.items():
 fixture=(root/'tests'/f'{n}.lua').read_text()
 cases=[s.split('\t')[1] for s in (root/'audits'/f'idle2586-{suffix}.log').read_text().splitlines() if s.startswith('PASS')]
 for c in cases:
  total+=1
  try:
   lua=LuaRuntime(unpack_returned_tuples=True);lua.globals().arg=lua.table_from({1:sys.argv[1],2:c});lua.execute(fixture)
  except Exception as e: bad+=1;print('FAIL',c,e)
print('RESULT',total-bad,'/',total);sys.exit(bool(bad))
