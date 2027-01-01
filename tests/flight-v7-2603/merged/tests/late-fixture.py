from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys,hashlib
home=Path(__file__).resolve().parents[1]
root=Path(__import__("os").environ["NQT_FLIGHT_TEST_ROOT"]).resolve()
candidate=home/'NQT/FlightCountdown.lua'
s=(Path(__import__("os").environ["NQT_FLIGHT_NATIVE_FIXTURE"]).resolve()).read_text()
def rep(a,b):
 global s
 assert s.count(a)==1,(a,s.count(a));s=s.replace(a,b,1)
rep('local lateConflict=false','local lateConflict=false;local lateBooked=false;local countReads=0')
rep('function GetNumRoutes(slot) if modernOnly then', '''function GetNumRoutes(slot) if modernOnly then
 if route and route.case and slot==2 then
  if lateBooked then
   countReads=countReads+1
   if route.case=="secret-count" then return secret end
   if route.case=="late-disappears" and countReads>1 then return 0 end
   if route.case=="provider-replaced" then
    GetNumRoutes=function()return 1 end
    return 1
   end
   if route.case=="after-departure" and not taxi then return 0 end
   return route.legs or 1
  end
  if board then return route.before or 0 end
 end''')
rep('function TaxiGetNodeSlot(slot,leg,source)\n if modernOnly then','''function TaxiGetNodeSlot(slot,leg,source)
 if modernOnly then
  if route and route.case and slot==2 then
   if lateBooked and route.case=="secret-slot" and leg==1 and not source then return secret end
   if lateBooked and route.case=="conflict-endpoint" and leg==1 and source then return 3 end
   if not lateBooked or route.case=="partial" or route.case=="partial-known" or route.case=="partial-unknown" then
     if leg==1 and not source or leg==2 and source then return nil end
   end
   if lateBooked or board and (route.before or 0)>0 then
     if (route.legs or 1)==2 or not lateBooked and route.before==2 then
       if leg==1 then return source and 1 or 3 else return source and 3 or 2 end
     end
     return source and 1 or 2
   end
   return nil
  end''')
rep('local function event(e,... ) for _,f in ipairs(frames) do','local function event(e,... ) if e=="TAXIMAP_OPENED" then lateBooked=false;countReads=0 end;for _,f in ipairs(frames) do')
rep("function TakeTaxiNode(slot) if mode=='normal'","function TakeTaxiNode(slot) lateBooked=true;if mode=='normal'")
rep('assert(loadfile(ROOT.."/NQT/FlightCountdown.lua"))("NQT",A)','assert(loadfile(candidate or ROOT.."/NQT/FlightCountdown.lua"))("NQT",A)')
org={"side":"Horde","from":23,"to":22,"fromName":"Orgrimmar, Durotar","toName":"Thunder Bluff, Mulgore"}
camp={"side":"Horde","from":42,"to":23,"mid":22,"fromName":"Camp Mojache, Feralas","toName":"Orgrimmar, Durotar","midName":"Thunder Bluff, Mulgore"}
tbd={"side":"Horde","from":13,"to":3203,"fromName":"Tarren Mill, Hillsbrad","toName":"Rog'mar, Riverglades"}
cases={
 'late-direct':(org,1,0,'modernOnly',('~3:44','/ saved ')),
 'late-multi':(camp,2,0,'modernOnly',('~7:56','/ saved ')),
 'partial-to-complete':(camp,2,2,'modernOnly',('~7:56','/ saved ')),
 'partial-known':(org|{'mid':25,'midName':'Crossroads, The Barrens'},2,0,'modernOnly',('~3:44','/ saved ')),
 'partial-unknown':(camp,2,0,'modernOnly',('TBD · recording flight','endpoint-42>_>23:42>23=')),
 'late-tbd':(tbd,1,0,'modernOnlyTBDExact',('TBD · recording flight','13>3203=','Time remaining | 1:20')),
 'conflict-count':(camp,1,2,'modernOnly',('Duration unavailable','/ saved ')),
 'conflict-endpoint':(camp,2,0,'modernOnly',('Duration unavailable','/ saved ')),
 'secret-slot':(camp,2,0,'modernOnly',('Duration unavailable','/ saved ')),
 'secret-count':(camp,2,0,'modernOnly',('Duration unavailable','/ saved ')),
 'excess-count':(camp,33,0,'modernOnly',('Duration unavailable','/ saved ')),
 'provider-replaced':(org,1,0,'modernOnly',('Duration unavailable','/ saved ')),
 'late-disappears':(org,1,0,'modernOnly',('~3:44','/ saved ')),
 'after-departure':(org,1,0,'modernOnly',('~3:44','/ saved ')),
 'reload-known':(org,1,0,'modernOnlyTBDReloadMid',('Flying to Thunder Bluff, Mulgore','Estimated','/ active false')),
}
if __name__=='__main__':
 source=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else candidate
 modes=sys.argv[2:] or list(cases)
 failures=0
 print('SOURCE',hashlib.sha256(source.read_bytes()).hexdigest(),flush=True)
 for case in modes:
  base,legs,before,mode,needles=cases[case]
  route=dict(base,case=case,legs=legs,before=before)
  vm=LuaRuntime(unpack_returned_tuples=True)
  try:
   out=vm.execute(s,str(root),mode,vm.table_from(route),str(source))
   good=all(n in out for n in needles)
   if needles[-1]=='/ saved ':good=good and out.endswith('/ saved ')
   print('GREEN' if good else 'RED',case,out,flush=True)
   failures+=not good
  except Exception as e:
   failures+=1;print('ERROR',case,str(e),flush=True)
 print('RESULT',len(modes)-failures,'/',len(modes),flush=True)
 sys.exit(bool(failures))
