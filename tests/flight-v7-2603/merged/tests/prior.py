from pathlib import Path
from concurrent.futures import ProcessPoolExecutor
from lupa.lua51 import LuaRuntime
import re,sys,collections,hashlib
home=Path(__file__).resolve().parents[1]
root=Path(__import__("os").environ["NQT_FLIGHT_TEST_ROOT"]).resolve()
candidate=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else home/'NQT/FlightCountdown.lua'
fixture=(Path(__import__("os").environ["NQT_FLIGHT_NATIVE_FIXTURE"]).resolve()).read_text()
needle='assert(loadfile(ROOT.."/NQT/FlightCountdown.lua"))("NQT",A)'
assert fixture.count(needle)==1
fixture=fixture.replace(needle,'assert(loadfile(candidate or ROOT.."/NQT/FlightCountdown.lua"))("NQT",A)')
def run(mode,route=None):
 vm=LuaRuntime(unpack_returned_tuples=True)
 return vm.execute(fixture,str(root),mode,vm.table_from(route) if route else None,str(candidate))
def booking(item):
 side,a,b,seconds,origin,dest=item
 actual=run("modernOnly",{"side":side,"from":a,"to":b,"fromName":origin,"toName":dest})
 assert "Flying to "+dest in actual,(item,actual)
 if seconds=="false":
  assert "TBD · recording flight" in actual and f"71619:{side}:0:endpoint:{a}>{b}=80.2" in actual,(item,actual)
  return "TBD"
 assert f"~{int(seconds)//60}:{int(seconds)%60:02}" in actual and actual.endswith("/ saved "),(item,actual)
 return "known"
if __name__=='__main__':
 print("SOURCE",hashlib.sha256(candidate.read_bytes()).hexdigest(),flush=True)
 modes={
  "modernOnlyMultiMissing":("~7:56","/ saved "),
  "modernOnlyMultiMissingCountdown":("~7:46","/ saved "),
  "modernOnlyMultiZeroRedundant":("~7:56","/ saved "),
  "modernOnlyMultiOpaqueLeg":("Duration unavailable","/ saved "),
  "modernOnlyMultiPartialLate":("endpoint-42>_>23:42>23=80.2","~1:20"),
  "modernOnlyMultiPartialConflict":("Duration unavailable","/ saved "),
  "modernOnlyTBDLateChartConflict":("Duration unavailable","/ saved "),
  "modernOnlyTBDLateLabelConflict":("Duration unavailable","/ saved "),
  "modernOnlyTBD":("endpoint:13>3203=80.2","~1:20"),
  "modernOnlyTBDExactToCold":("13>3203=80.2","~1:20"),
  "modernOnlyTBDColdToExact":("endpoint:13>3203=80.2","~1:20"),
  "modernOnlyTBDAmbiguous":("TBD · recording flight","13>17>3203=140"),
  "modernOnlyMultiSeedPriority":("~7:56","42>22>23=80"),
  "modernOnlyTBDEarly":("TBD · recording flight","/ saved "),
  "modernOnlyTBDReloadMid":("Elapsed 0:40","/ saved  / active false"),
  "modernOnlyTBDReverse":("/ next Flying to Tarren Mill, Hillsbrad | TBD · recording flight",),
  "modernOnlyTBDFaction":("/ next Flying to Rog'mar, Riverglades | TBD · recording flight",),
  "modernOnlyTBDBoost":("~1:07",),
  "modernOnlyMultiMissingWarmTerrain":("~7:56","/ saved "),
  "modernOnlyMultiUnknownEarly":("TBD · recording flight","/ saved "),
  "modernOnlyMultiHoverConflict":("Duration unavailable","/ saved "),
  "modernOnlyConflict":("Duration unavailable","/ saved "),
  "modernOnlyOpaque":("Duration unavailable","/ saved "),
  "modernOnlyMultiUnknown":("endpoint-42>_>23:42>23=80.2","~1:20"),
  "modernOnlyTBDExact":("13>3203=80.2","Time remaining | 1:20"),
  "modernOnlyTBDExactEarly":("TBD · recording flight","/ saved "),
  "modernOnlyMulti":("~7:56","/ saved "),
  "modernOnlyMultiHover":("~7:56","/ saved "),
 }
 for mode,needles in modes.items():
  actual=run(mode)
  assert all(n in actual for n in needles),(mode,actual)
  if needles[-1]=="/ saved ":assert actual.endswith("/ saved "),actual
  if mode=="modernOnlyTBDAmbiguous":assert "Time remaining" not in actual,actual
  if mode=="modernOnlyMultiSeedPriority":assert "42>22>23=80.2" not in actual,actual
  print("PASS",mode,actual,flush=True)
 if '--matrix' in sys.argv:
  text=(root/"NQT_Database/ForeverTaxiMeasured.lua").read_text()
  rows={int(i):(f,a,b,v) for i,f,a,b,v in re.findall(r'\{(\d+),"(Alliance|Horde|Neutral)","([^"\n]+)","([^"\n]+)",(\d+|false)\}',text)}
  assert len(rows)==263 and sum(r[3]=="false" for r in rows.values())==12
  bank=text.split("local suppliedTaxiBySide=",1)[1].split("local suppliedNameNodes=",1)[0]
  items=[]
  for side,part in [("Alliance",bank.split("Alliance={",1)[1].split("Horde={",1)[0]),("Horde",bank.split("Horde={",1)[1])]:
   for a,b,seconds,direct,i in re.findall(r'\["(\d+)>(\d+)"\]=\{(\d+|false),(true|false),(\d+)\}',part):
    f,o,d,v=rows[int(i)];assert seconds==v
    items.append((side,int(a),int(b),seconds,o,d))
  assert len(items)==284
  counts=collections.Counter()
  with ProcessPoolExecutor(max_workers=4) as executor:
   for n,result in enumerate(executor.map(booking,items,chunksize=3),1):
    counts[result]+=1
    if n%50==0:print("MATRIX",n,dict(counts),flush=True)
  assert counts=={"known":256,"TBD":28},counts
  print("PASS 284 split DB bookings",dict(counts),flush=True)
