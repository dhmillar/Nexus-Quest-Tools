#!/usr/bin/env python3
from pathlib import Path
from lupa.lua51 import LuaRuntime
import hashlib,sys
base=Path(sys.argv[1] if len(sys.argv)>1 else 'nqt-release2581-final/source')
candidate=Path(sys.argv[2] if len(sys.argv)>2 else 'nqt-filter-xp2581-candidate/source/NQT/QuestHUD.lua')
fixture=Path(__file__).resolve().parent/'test.lua'
digest=hashlib.sha256(candidate.read_bytes()).hexdigest()
assert digest=='0f8096303190409f79f020c434b1ee0f1b6df69354eedc30b3006b4c61565312',digest
print('Exact candidate SHA256',digest)
def run(p,mode):
    lua=LuaRuntime(unpack_returned_tuples=True)
    return lua.eval('assert(loadfile(...))',str(fixture))(str(base),str(p),mode)
for case in ['opaque-invalid','native-event','partial-zero','raw-not-rounded','duplicate-log','filter-native-reads','long-nested','party-only']:
    run(candidate,case)
baseline=run(base/'NQT/QuestHUD.lua','perf')
after=run(candidate,'perf')
assert baseline==after,(baseline,after)
print('PASS baseline and candidate ordinary refresh identical native GetInfo/redraw/reward counts',baseline,after)
print('GREEN 8 fresh actual event/layout cases + native workload parity; synthetic API only; no live-client claims.')
