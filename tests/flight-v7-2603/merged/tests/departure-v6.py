from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys,runpy,hashlib
home=Path(__file__).resolve().parents[1]
f=runpy.run_path(str(home/'tests/late-fixture.py'))
root=f['root'];s=f['s'];org=f['org'];camp=f['camp'];tbd=f['tbd']
def rep(a,b):
 global s
 assert s.count(a)==1,(a,s.count(a));s=s.replace(a,b,1)
rep('if route.case=="after-departure" and not taxi then return 0 end','''if route.case:match("^boarding%-") then
    if not taxi then if route.case=="boarding-stale-count" or route.case=="boarding-same-count" then return 2 end;return 0 end
    departureReads=departureReads+1
    if route.case=="boarding-count-withdrawn" then return departureReads==1 and 2 or 0 end
    if route.case=="boarding-stale-count" then return departureReads==1 and 1 or 0 end
    if route.case=="boarding-final-withdrawn" then return departureReads<=2 and 2 or 0 end
    if route.case=="boarding-final-conflict" then return departureReads<=2 and 2 or 1 end
    if route.case=="boarding-opaque-final" then if departureReads>2 then return secret end end
    if route.case=="boarding-nil-final" then if departureReads>2 then return nil end end
    if route.case=="boarding-throw-final" then if departureReads>2 then error("native refusal") end end
    if route.case=="boarding-ordinary-nil" then return nil end
    if route.case=="boarding-complete-final-zero" then return departureReads<=2 and 2 or 0 end
    if route.case=="boarding-complete-final-nil" then if departureReads>2 then return nil end end
    if route.case=="boarding-complete-final-control" then return 2 end
    return 2
   end
   if route.case:match("^departure") and not taxi then return 0 end
   if route.case=="departure-opaque-count" then return secret end
   if route.case=="departure-throw-count" then error("ordinary native count refusal at boarding") end
   if route.case=="departure-ordinary-zero" then return 0 end
   if route.case=="departure-count-change" then departureReads=departureReads+1;return departureReads==1 and 2 or 1 end''')
rep('local lateConflict=false;local lateBooked=false;local countReads=0','local lateConflict=false;local lateBooked=false;local countReads=0;local departureReads=0')
rep('if route.case=="provider-replaced" then','if route.case=="provider-replaced" or route.case=="departure-provider" and taxi then')
rep('if lateBooked and route.case=="secret-slot" and leg==1 and not source then return secret end','if lateBooked and (route.case=="secret-slot" or route.case=="departure-secret") and leg==1 and not source then return secret end')
rep('if lateBooked and route.case=="conflict-endpoint" and leg==1 and source then return 3 end','if lateBooked and (route.case=="conflict-endpoint" or route.case=="departure-conflict") and leg==1 and source then return 3 end')
rep('route.case=="partial-unknown" then','route.case=="partial-unknown" or route.case=="departure-partial" or route.case:match("^boarding%-") and not route.case:match("^boarding%-complete") then')
rep("function TakeTaxiNode(slot) lateBooked=true;if mode=='normal'",'''function TakeTaxiNode(slot) lateBooked=true;
 if route and route.case=="control-first" then taxi=true;event("PLAYER_CONTROL_LOST");board=false;event("TAXIMAP_CLOSED");return end
 if route and route.case=="close-first-control" then board=false;event("TAXIMAP_CLOSED");taxi=true;event("PLAYER_CONTROL_LOST");return end
 if mode=='normal' ''')
rep("now=now+.05; taxi=true;event('PLAYER_CONTROL_LOST')",'''if route and route.case=="departure-early" then TaxiRequestEarlyLanding() end
if route and route.case=="departure-owner" then mockGUID="Player-1-NEW" end
if route and route.case=="departure-old" then now=now+.4 else now=now+.05 end
taxi=true;event('PLAYER_CONTROL_LOST')''')
rep('verifyTaxiTerrain()\nif mode=="modernOnlyCountdown"','''verifyTaxiTerrain()
if route and route.case=="departure-once" then
 local first=countReads
 for i=1,30 do now=now+.2;for _,f in ipairs(frames) do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,.2) end end end
 assert(countReads==first,"periodic taxi native route read")
end
if mode=="modernOnlyCountdown"''')
cases={
 'boarding-nil-final':(tbd,2,'modernOnly',('TBD · duration unknown','/ saved ')),
 'boarding-throw-final':(tbd,2,'modernOnly',('TBD · duration unknown','/ saved ')),
 'boarding-ordinary-nil':(tbd,2,'modernOnly',('TBD · recording flight','endpoint:13>3203=')),
 'boarding-complete-final-zero':(camp,2,'modernOnly',('TBD · duration unknown','/ saved ')),
 'boarding-complete-final-nil':(camp,2,'modernOnly',('TBD · duration unknown','/ saved ')),
 'boarding-complete-final-control':(camp,2,'modernOnly',('~7:56','/ saved ')),
 'boarding-partial':(tbd,2,'modernOnly',('TBD · recording flight','endpoint-13>_>3203:13>3203=')),
 'boarding-count-withdrawn':(tbd,2,'modernOnly',('TBD · duration unknown','/ saved ')),
 'boarding-stale-count':(tbd,2,'modernOnly',('TBD · duration unknown','/ saved ')),
 'boarding-same-count':(camp,2,'modernOnly',('TBD · recording flight','endpoint-42>_>23:42>23=')),
 'boarding-final-withdrawn':(tbd,2,'modernOnly',('TBD · duration unknown','/ saved ')),
 'boarding-final-conflict':(tbd,2,'modernOnly',('TBD · duration unknown','/ saved ')),
 'boarding-opaque-final':(tbd,2,'modernOnly',('TBD · duration unknown','/ saved ')),
 'departure-multi':(camp,2,'modernOnly',('~7:56','/ saved ')),
 'departure-partial':(camp,2,'modernOnly',('TBD · recording flight','endpoint-42>_>23:42>23=')),
 'departure-conflict':(camp,2,'modernOnly',('TBD · duration unknown','/ saved ')),
 'departure-secret':(camp,2,'modernOnly',('TBD · duration unknown','/ saved ')),
 'departure-provider':(camp,2,'modernOnly',('Duration unavailable','/ saved ')),
 'departure-old':(camp,2,'modernOnly',('TBD · recording flight','endpoint:42>23=')),
 'departure-early':(camp,2,'modernOnly',('Elapsed','/ saved ')),
 'departure-owner':(camp,2,'modernOnly',('/ saved ',)),
 'departure-opaque-count':(camp,2,'modernOnly',('TBD · duration unknown','/ saved ')),
 'departure-throw-count':(camp,2,'modernOnly',('TBD · duration unknown','/ saved ')),
 'departure-count-change':(camp,2,'modernOnly',('TBD · duration unknown','/ saved ')),
 'departure-ordinary-zero':(camp,2,'modernOnly',('TBD · recording flight','endpoint:42>23=')),
 'departure-once':(camp,2,'modernOnly',('~7:50','/ saved ')),
 'departure-tbd':(tbd,1,'modernOnlyTBDExact',('TBD · recording flight','13>3203=','Time remaining | 1:20')),
 'departure-reload':(camp,2,'modernOnlyTBDReloadMid',('~7:26','~7:16','active false')),
 'control-first':(camp,2,'modernOnly',('~7:56','/ saved ')),
 'close-first-control':(camp,2,'modernOnly',('~7:56','/ saved ')),
}
source=Path(sys.argv[1]).resolve()
modes=sys.argv[2:] or list(cases)
bad=0
print('SOURCE',hashlib.sha256(source.read_bytes()).hexdigest(),flush=True)
for case in modes:
 base,legs,mode,expected=cases[case]
 route=dict(base,case=case,legs=legs,before=2 if case in ("boarding-stale-count","boarding-same-count") else 0)
 try:
  vm=LuaRuntime(unpack_returned_tuples=True)
  out=vm.execute(s,str(root),mode,vm.table_from(route),str(source))
  ok=all(n in out for n in expected) and (expected[-1]!='/ saved ' or out.endswith('/ saved '))
  if case=='departure-owner':ok=ok and 'Flying to' not in out
  print('GREEN' if ok else 'RED',case,out,flush=True);bad+=not ok
 except Exception as e:
  bad+=1;print('ERROR',case,str(e),flush=True)
print('RESULT',len(modes)-bad,'/',len(modes),flush=True)
sys.exit(bool(bad))
