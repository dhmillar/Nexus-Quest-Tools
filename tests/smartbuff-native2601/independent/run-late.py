from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys,hashlib
base=Path('nqt-recovery130/source/tests/test-combat-debuff-glow.lua').read_text().split('assert(loadfile(path))')[0]
native=Path('nqt-combat-native2600/tests/native.lua').read_text().split('local path = assert(SOURCE)')[0]
native='local partialRecover=false\n'+native
old='function b:AddDispelTypeTexture(t,opts)'
assert old in native
native=native.replace(old,old+'\n            if CASE=="partial-registered-textures" and #entry.registered==2 and not partialRecover then return false end',1)
fresh=Path(__file__).with_name('late-partial.lua').read_text()
src=Path(sys.argv[1]).resolve();print('SOURCE',hashlib.sha256(src.read_bytes()).hexdigest(),flush=True)
for case in ('late-template-first-combat','wrong-native-build','partial-registered-textures'):
 l=LuaRuntime(unpack_returned_tuples=True);l.globals().SOURCE=str(src);l.globals().CASE=case;l.execute(base+native+fresh)
print('RESULT 3 / 3')
