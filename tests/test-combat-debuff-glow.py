import sys
from pathlib import Path
from lupa.lua51 import LuaRuntime
lua=LuaRuntime()
lua.globals().SOURCE=str(Path(sys.argv[1]).resolve())
lua.globals().ALLOW_COLD="--allow-cold" in sys.argv
lua.execute(Path(__file__).with_name('test-combat-debuff-glow.lua').read_text())
