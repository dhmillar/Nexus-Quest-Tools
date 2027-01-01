from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
base=Path('nqt-recovery130/source/tests/test-combat-debuff-glow.lua').read_text()
base=base[:base.index('assert(loadfile(path))')]
s=base+Path('nqt-combat-native2600/tests/public-target.lua').read_text()
for src in sys.argv[1:] or ['nqt-recovery130/source/NQT/SmartBuff.lua','nqt-combat-native2600/NQT/SmartBuff.lua']:
    lua=LuaRuntime()
    lua.globals().SOURCE=str(Path(src).resolve())
    lua.globals().BASELINE='nqt-recovery130' in src
    print(src,flush=True)
    lua.execute(s)
