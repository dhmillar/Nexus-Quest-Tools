"""Actual exported QuestHUD model parity for positive and raid native indexes."""
from lupa.lua51 import LuaRuntime
from pathlib import Path
import sys
base=Path(sys.argv[1]).resolve()
candidate=Path(sys.argv[2]).resolve()
fixture=Path(__file__).with_name("positive-index-parity.lua").resolve()
for scenario in ["positive-parity","raid-parity"]:
    results=[]
    for src in [None,candidate]:
        lua=LuaRuntime(unpack_returned_tuples=True)
        value=lua.eval("assert(loadfile(...))",str(fixture))(str(base),str(src) if src else None,scenario)
        results.append(dict(value.items()))
    assert results[0]==results[1],scenario
    print("PASS exact positive/raid class model parity",scenario,"native journal reads",results[0]["queries"])
