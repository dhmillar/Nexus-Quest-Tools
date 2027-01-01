from lupa.lua51 import LuaRuntime
import sys
from pathlib import Path
root='nqt-release2581-final/source'
candidate=sys.argv[1]
fixture=Path('nqt-routing-independent-10h/tests/public-native-fresh16.lua').read_text()
failures=0
for case in sys.argv[2:]:
  for variant in ['stock','openmap-own']:
    if case in ['clone-refused-body-width','two-surface-swap-return','pending-during-clone'] and variant!='stock': continue
    try: LuaRuntime().execute(fixture,root,variant,None,candidate,case)
    except Exception as err:
      failures+=1; print('FAIL',variant,case,str(err),flush=True)
sys.exit(1 if failures else 0)
