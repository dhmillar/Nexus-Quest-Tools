from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys,re,hashlib
base=Path('nqt-debuff2568-combat-glow/tests/test-combat-debuff-glow.lua').read_text().split('assert(countHalo()==0,"idle glow")')[0]
base=base.replace('function UnitClass()return "Druid","DRUID" end','classReads,lockReads,clockReads=0,0,0\nfunction UnitClass()classReads=classReads+1;return "Druid","DRUID" end')
base=base.replace('function InCombatLockdown()return combat end','function InCombatLockdown()lockReads=lockReads+1;return combat end')
base=base.replace('function GetTime()return now end','function GetTime()clockReads=clockReads+1;return now end')
fresh=Path(__file__).with_name('fresh.lua').read_text()
cases=re.findall(r'SCENARIO=="([^"]+)"',fresh)
bad=0
print('SOURCE SHA',hashlib.sha256(Path(sys.argv[1]).read_bytes()).hexdigest(),flush=True)
for c in cases:
 try:
  lua=LuaRuntime(unpack_returned_tuples=True);lua.globals().SOURCE=sys.argv[1];lua.globals().SCENARIO=c;lua.globals().EXPECT_OPT='candidate' in sys.argv[2:];lua.execute(base+fresh)
 except Exception as e: bad+=1;print('FAIL',c,str(e).splitlines()[0],flush=True)
print('RESULT',len(cases)-bad,'/',len(cases));sys.exit(bool(bad))
