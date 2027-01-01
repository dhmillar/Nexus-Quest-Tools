from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
s=(Path(__file__).resolve().parent/'nqt-release2572/source/tests/test-pet-bar.lua').read_text()
s=s[:s.index('assert(loadfile("NQT/PetBar.lua"))')]
s += (Path(__file__).resolve().parent/'nqt-pet-aura-cpu2598/tests/native.lua').read_text()
for src in (sys.argv[1:] or ['nqt-release2598-top10-alloc-hold/source/NQT/PetBar.lua','nqt-pet-aura-cpu2598/NQT/PetBar.lua']):
    print(src,flush=True)
    LuaRuntime().execute(s,src)
