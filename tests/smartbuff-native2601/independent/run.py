from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys,hashlib
base=Path('nqt-recovery130/source/tests/test-combat-debuff-glow.lua').read_text().split('assert(loadfile(path))')[0]
native=Path('nqt-combat-native2600/tests/native.lua').read_text().split('local path = assert(SOURCE)')[0]
fresh=Path(__file__).with_name('fresh.lua').read_text()
src=Path(sys.argv[1]).resolve()
cases=['first-entry-already-current-target','opaque-target-existence-then-faction','opaque-target-death-then-flags','ordinary-owner-absent-and-restored','spell-learned-notification-recovery','host-hide-refused-container-disable','container-disable-refused-host-hide','master-toggle-in-combat']
print('SOURCE',hashlib.sha256(src.read_bytes()).hexdigest(),flush=True)
bad=0
for case in sys.argv[2:] or cases:
 l=LuaRuntime(unpack_returned_tuples=True);l.globals().SOURCE=str(src);l.globals().CASE=case
 try:l.execute(base+native+fresh)
 except Exception as e:bad+=1;print('RED',case,str(e),flush=True)
print('RESULT',len(sys.argv[2:] or cases)-bad,'/',len(sys.argv[2:] or cases),flush=True)
sys.exit(bool(bad))
