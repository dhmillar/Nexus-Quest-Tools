#!/usr/bin/env python3
from pathlib import Path
import sys
from lupa.lua51 import LuaRuntime
base=Path(sys.argv[1] if len(sys.argv)>1 else "nqt-release2581-final/source")
candidate=Path(sys.argv[2] if len(sys.argv)>2 else "nqt-innervate2582")
tests=Path(__file__).resolve().parent
def run(script,*args):
    lua=LuaRuntime(unpack_returned_tuples=True)
    return lua.eval("assert(loadfile(...))",str(tests/script))(*args)
red=run("native.lua",str(base),"baseline");assert red.startswith("RED");print(red)
families={
"initial actual public bootstrap and setup": "primary bootstrap settings",
"1 native right/left/keybind and tooltips": "keyboard right-release-only precreated-tooltip new-stock-button-tooltip quick-keybind quick-keybind-opaque occupied-right-click unrelated-action",
"2 actual target roster and exact identity": "raid-reorder departed departed-combat stale-selection clear ambiguous-roster secret-roster unresolved-name secret-realm disconnect disconnect-combat unrelated-disconnect stale-preference",
"3 combat and native transaction scope": "combat-selection menu-macro-replaced menu-character-replaced macro-reentrant-combat",
"4 macro ownership, bank and rename": "same-name both-names full-bank manual-edit manual-retarget duplicate-macro-label renamed-owned",
"5 native spell, class and cursor restrictions": "not-learned wrong-class cursor secret-cursor",
}
n=0
for family,cases in families.items():
    print(family)
    for s in cases.split():
        result=run("native.lua",str(candidate),s);assert result=="PASS "+s;print(result);n+=1
for geom in [(1920,1080,806,592),(1366,768,806,340),(1280,720,806,592)]:
    run("settings.lua",str(candidate/"NQT/Options.lua"),str(base/"NQT/Gatherer.lua"),*geom,True,None,False);n+=1
print("GREEN",n,"offline checks after baseline red; actual addon Lua with synthetic native API, no real cast/client.")
