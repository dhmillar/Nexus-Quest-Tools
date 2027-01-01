#!/usr/bin/env python3
"""Actual changed addon Lua entrypoints exercised against synthetic native APIs (never WoW)."""
from pathlib import Path
import sys
from lupa.lua51 import LuaRuntime
baseline=Path(sys.argv[1] if len(sys.argv)>1 else "nqt-release2579-split/source")
candidate=Path(sys.argv[2] if len(sys.argv)>2 else "nqt-shared-quests2580")
tests=Path(__file__).resolve().parent
def run(script,*args):
    lua=LuaRuntime(unpack_returned_tuples=True)
    return lua.eval("assert(loadfile(...))",str(tests/script))(*args)
native="nexus-shared-native-fixture.lua"
red=run(native,str(baseline),"baseline",None)
assert red.startswith("RED:")
print(red)
def scenario(s,packet=None):
    result=run(native,str(candidate),s,packet)
    assert isinstance(result,str)
    print(result)
    return result
packet=scenario("sender")
assert packet.startswith("O:")
scenario("primary",packet)
families={
 "positive lifecycle": "off primary native-first multiple cold-ui settings-on",
 "1 remote identity and exact recipient": "message-only native-only wrong-quest wrong-guid wrong-sender wrong-channel wrong-prefix wrong-recipient",
 "2 native invitation permission and exception gates": "npc wrong-native-actor native-player-unknown group-start item-offer item-interleave opaque-item-interleave item-interleave-replay item-then-new-intent pvp escort unclassified full-log protected forbidden native-block native-auto-frame native-auto-frame-opaque native-fade native-fade-long native-fade-permanent native-disabled",
 "3 short-lived lifecycle and replay": "combat combat-transition off-transition roster-replaced cancel stale old-native closed intent-replay cancel-roster-replay cancel-toggle-replay cancel-loading-replay accepted-roster-replay temporary-no-roster-replay fresh-after-cancel replay-saturation",
 "4 restricted or replaced native providers and timer": "secret opaque-id changed-id changed-actor changed-accept reentrant-actor unavailable-timer immediate-timer",
 "5 user sender native refusal and restriction": "sender-cancel sender-restriction",
}
count=2
for name,scenarios in families.items():
    print(name)
    for s in scenarios.split():scenario(s);count+=1
for label in ("bulk","menu","blocked"):
    run("nexus-shared-sender-ui.lua",str(baseline),str(candidate),label);count+=1
for geom in [(1920,1080,806,592),(1366,768,806,340),(1280,720,806,592)]:
    run("nexus-shared-settings.lua",str(candidate/"NQT/Options.lua"),str(baseline/"NQT/Gatherer.lua"),*geom,True,None,False);count+=1
print("GREEN",count,"positive/adversarial checks after baseline red; synthetic native adapter only")
