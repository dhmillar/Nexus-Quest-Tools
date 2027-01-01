"""Actual exported module event fixture; native APIs are ordinary mocked inputs, not live client access."""
import pathlib,re,sys
from lupa.lua51 import LuaRuntime
root=pathlib.Path(sys.argv[1]).resolve()
fixture=pathlib.Path(__file__).with_name('flight-booking-session-fixture-2572.lua')
def scenario(mode,route=None):
    lua=LuaRuntime(unpack_returned_tuples=True)
    args=[str(root),mode]
    if route:args.append(lua.table_from(route))
    return lua.eval("assert(loadfile(...))",str(fixture))(*args)
for mode in ('reloadRide','reloadRideLogoutFirst','reloadRideCold','reloadRideInitiallyFalse'):
    a=scenario(mode)
    assert 'Flying to Thunder Bluff, Mulgore' in a and '~3:14' in a and '~3:04' in a and a.endswith('/ saved  / active false'),(mode,a)
    print(mode,a)
for mode in ('reloadRideOtherOwner','reloadRideNormalLogin','reloadRideNoTaxi','reloadRideClockJump','reloadRideStale','reloadRideEarly'):
    a=scenario(mode)
    assert 'Flying to' not in a and '~3:' not in a and a.endswith('/ saved  / active false'),(mode,a)
    print(mode,a)
for mode in ('nativeHoverLate','nativeHoverCopy'):
    a=scenario(mode);assert '~7:56' in a and '42>22>23=80.2' in a,(mode,a)
    print(mode,a)
a=scenario('nativeHoverNever');assert 'Duration unavailable' in a and '42>22>23' not in a,a
for mode in ('nativeDisplayColdSingle','nativeDisplayColdNoCount'):
    a=scenario(mode);assert '~3:44' in a and a.endswith('/ saved '),(mode,a)
for mode in ('nativeDisplayColdConflict','nativeDisplayColdOpaque'):
    a=scenario(mode);assert 'Duration unavailable' in a and a.endswith('/ saved '),(mode,a)
a=scenario('nativeSelectedProviderChanged');assert '~4:15' in a,a
a=scenario('nativeMultiExpired');assert 'Estimate elapsed · still in flight' in a and 'Over +0:01' in a,a
# All active native label pairs in the original supplied table stay
# useful while numeric providers positively expose no rows.
txt=(root/'NQT/ForeverTaxiMeasured.lua').read_text()
rows={int(i):(f,a,b,v) for i,f,a,b,v in re.findall(r'\{(\d+),"(Alliance|Horde|Neutral)","([^"\n]+)","([^"\n]+)",(\d+|false)\}',txt)}
archive=txt.split('NQT.ForeverTaxiLegEstimates =',1)[1].split('Additional timer-only',1)[0]
native={int(i):n.strip() for i,n in re.findall(r'^  \[(\d+)\] = \{.*?\}, -- (.+)$',archive,re.M)}
banks=txt.split('local suppliedTaxiBySide=',1)[1].split('local suppliedNameNodes=',1)[0]
checked=0
for side,part in [('Alliance',banks.split('Alliance={',1)[1].split('Horde={',1)[0]),('Horde',banks.split('Horde={',1)[1])]:
 for a,b,seconds,direct,i in re.findall(r'\["(\d+)>(\d+)"\]=\{(\d+|false),(true|false),(\d+)\}',part):
  a,b,i=int(a),int(b),int(i);assert rows[i][3]==seconds
  if a not in native or b not in native: continue
  for mode in ('nativeDisplayColdSingle','nativeDisplayColdNoCount'):
   x=scenario(mode,dict(side=side,**{'from':a,'to':b},fromName=native[a],toName=native[b]))
   expected='TBD · duration unknown' if seconds=='false' else f'~{int(seconds)//60}:{int(seconds)%60:02}'
   assert 'Flying to '+native[b] in x and expected in x and x.endswith('/ saved '),(side,a,b,mode,expected,x)
   checked+=1
print("PASS",checked,"empty numeric chart directed-name cases plus reload/ownership/cold/hover/provider/overrun cases")
