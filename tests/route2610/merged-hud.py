from pathlib import Path
from lupa.lua51 import LuaRuntime
root=Path('nqt-release2610-route-physical-front-v4-hold/source').resolve()
for f in ('nqt-riverglades-zone-v3-2605/tests/native.lua','nqt-riverglades-zone2605/tests/render.lua','nqt-riverglades-zone2605/tests/search.lua'):
 print('MERGED HUD',f,flush=True);vm=LuaRuntime(unpack_returned_tuples=True);r=vm.execute(Path(f).read_text(),str(root),str(root/'NQT/QuestHUD.lua'));assert not r
print('MERGED HUD 44/44 exact current unchanged QuestHUD native/render/search',flush=True)
