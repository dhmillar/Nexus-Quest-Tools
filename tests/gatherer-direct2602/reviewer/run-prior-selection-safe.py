from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys,re,hashlib
root=Path(__file__).resolve().parents[2];candidate=Path(sys.argv[1]).resolve()
base=(root/'gatherer-selection2588/nqt-gatherer-independent-10h/tests/public-fresh14.lua').read_text().split('if scenario=="art-refusal-direct-host-then-alias-missing"')[0]
first=(root/'gatherer-selection2588/nqt-gatherer-selection-independent/fresh.lua').read_text().split('if scenario=="selection-unlearned-ore-locally-herb-only"')[0]
dirs=[('selection',root/'gatherer-selection2588/nqt-gatherer-selection-independent')]
dirs.extend((f'v{i}',root/('gatherer-selection2588' if i<=5 else 'gatherer-census2594')/f'nqt-gatherer-selection-v{i}-independent') for i in range(2,10))
good=bad=0
print('SHA',hashlib.sha256(candidate.read_bytes()).hexdigest(),flush=True)
for group,path in dirs:
 f=(path/'fresh.lua').read_text()
 if group=='v2':
  old='local old=C_NamePlate;C_NamePlate={GetNamePlateForUnit=old.GetNamePlateForUnit,GetNamePlates=old.GetNamePlates}\n lose(w)'
  new='local old=C_NamePlate;C_NamePlate={GetNamePlateForUnit=old.GetNamePlateForUnit,GetNamePlates=old.GetNamePlates}\n direct2=false;aliasObject=nil;wait(w,4);bothBlank()\n direct2=true;aliasObject=true;wait(w,4);print("FRESHPROVIDER",visibleOn(p1),visibleOn(p2));second();direct2=false;aliasObject=nil;wait(w,4);print("FRESHLOST",visibleOn(p1),visibleOn(p2));bothBlank();compare2=true;wait(w,4);second()'
  assert old in f;f=f.replace(old,new,1)
 cases=re.findall(r'scenario=="([^"]+)"',f)
 for c in cases:
  try:
   l=LuaRuntime(unpack_returned_tuples=True);l.globals().arg=l.table_from({1:str(candidate),2:c});l.execute(base+(first if group in ('v2','v3') else '')+f);good+=1;print('GREEN',group,c,flush=True)
  except Exception as e:bad+=1;print('RED',group,c,str(e).splitlines()[0],flush=True)
print('TOTAL',good,bad,flush=True)
