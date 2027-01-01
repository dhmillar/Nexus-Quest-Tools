from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys,runpy,hashlib
home=Path(__file__).resolve().parents[1]
f=runpy.run_path(str(home/'tests/late-fixture.py'))
s=f['s'];root=f['root'];camp=f['camp']
def rep(a,b):
 global s
 assert s.count(a)==1,(a,s.count(a));s=s.replace(a,b,1)
rep('if route and modernOnly then ids={route.from,route.to,route.mid or 999900};names={route.fromName,route.toName,route.midName or "Other Station"} end','if route and modernOnly then ids={route.from,route.to,route.mid or 999900};names={route.fromName,route.toName,route.midName or "Other Station"};if route.case:match("^cached%-") then ids[4],names[4]=25,"Crossroads, The Barrens" end end')
rep('(endpointTBD and 5 or 3)','(route and route.case and route.case:match("^cached%-") and 4 or endpointTBD and 5 or 3)')
rep('function TaxiNodeName(slot) if lateLabelConflict','''function TaxiNodeName(slot) if route and route.case:match("^cached%-") and lateBooked and slot==3 then
 if route.case=="cached-secret" then return secret end
 if taxi and (route.case=="cached-boarding-conflict" or route.case=="cached-boarding-nil-conflict" or route.case=="cached-boarding-positive-conflict") then return "Ratchet, The Barrens" end
 if taxi and route.case=="cached-boarding-opaque" then return secret end
 if route.case=="cached-positive-count" or route.case=="cached-zero" or route.case=="cached-nil" then return "Ratchet, The Barrens" end
 end;if lateLabelConflict''')
rep('function TaxiNodeGetType(slot) if modernOnly then','function TaxiNodeGetType(slot) if route and route.case=="cached-state" and lateBooked and slot==3 then return "CURRENT" end;if modernOnly then')
rep('countReads=countReads+1\n   if route.case=="secret-count" then','''countReads=countReads+1
   if route.case=="cached-zero" or route.case=="cached-zero-control" or taxi and (route.case=="cached-boarding-conflict" or route.case=="cached-boarding-zero-control" or route.case=="cached-boarding-opaque") then return 0 end
   if taxi and (route.case=="cached-boarding-nil-conflict" or route.case=="cached-boarding-nil-control") then return nil end
   if route.case=="cached-nil" then return nil end
   if route.case=="secret-count" then''')
rep('''  if route and route.case and slot==2 then
   if lateBooked and route.case=="secret-slot"''','''  if route and route.case and slot==2 then
   if route.case:match("^cached%-") then
    if lateBooked then return nil end
    if leg==1 then return source and 1 or 3 elseif leg==2 and source then return 3 elseif leg==3 and not source then return 2 end
    return nil
   end
   if lateBooked and route.case=="secret-slot"''')
source=Path(sys.argv[1]).resolve()
modes=sys.argv[2:] or ['cached-boarding-conflict','cached-boarding-nil-conflict','cached-boarding-positive-conflict','cached-boarding-opaque','cached-boarding-zero-control','cached-boarding-nil-control','cached-positive-count','cached-zero','cached-nil','cached-secret','cached-state','cached-control','cached-zero-control']
bad=0
print('SOURCE',hashlib.sha256(source.read_bytes()).hexdigest(),flush=True)
for case in modes:
 route=dict(camp,case=case,legs=3,before=3)
 vm=LuaRuntime(unpack_returned_tuples=True)
 out=vm.execute(s,str(root),'modernOnly',vm.table_from(route),str(source))
 if case.endswith('control'):ok='endpoint-42>22_>23' in out or ('TBD · recording flight' in out and 'endpoint-42>22>_>23:42>23=' in out)
 else:ok=('TBD · duration unknown' in out if case.startswith('cached-boarding-') else 'Duration unavailable' in out) and out.endswith('/ saved ')
 print('GREEN' if ok else 'RED',case,out,flush=True);bad+=not ok
print('RESULT',len(modes)-bad,'/',len(modes),flush=True)
sys.exit(bool(bad))
