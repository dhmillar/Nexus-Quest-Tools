from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
base=Path('nqt-recovery130/source/tests/test-combat-debuff-glow.lua').read_text()
base=base[:base.index('assert(loadfile(path))')]
s=Path('nqt-combat-native2600/tests/native.lua').read_text()
s=s[:s.index('local path = assert(SOURCE)')]
s=base+s+Path('nqt-combat-native2600/tests/native-fresh.lua').read_text()
src=Path('nqt-combat-native2600/NQT/SmartBuff.lua').resolve()
for case in sys.argv[1:] or ['missing-template','cold-slot','filter-refusal','provider-owner','setunit-refusal','target-replacement','native-enable-refusal','native-no-repeated']:
    lua=LuaRuntime()
    lua.globals().SOURCE=str(src)
    lua.globals().CASE=case
    lua.execute(s)
