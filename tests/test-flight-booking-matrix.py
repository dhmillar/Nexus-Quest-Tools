import re, pathlib,sys,collections
from lupa.lua51 import LuaRuntime
root=pathlib.Path(sys.argv[1] if len(sys.argv)>1 else '.').resolve()
fixture=str(pathlib.Path(__file__).with_name('flight-booking-session-fixture.lua').resolve())
s=(root/'NQT/ForeverTaxiMeasured.lua').read_text(); rows={int(i):(a,b,c,d) for i,a,b,c,d in re.findall(r'\{(\d+),"(Alliance|Horde|Neutral)","([^"\n]+)","([^"\n]+)",(\d+|false)\}',s)}
bank=s.split('local suppliedTaxiBySide=',1)[1].split('function NQT.GetSuppliedTaxiEstimate',1)[0]; items=[]
for side,part in [('Alliance',bank.split('Alliance={',1)[1].split('Horde={',1)[0]),('Horde',bank.split('Horde={',1)[1])]:
 for fr,to,seconds,direct,i in re.findall(r'\["(\d+)>(\d+)"\]=\{(\d+|false),(true|false),(\d+)\}',part):
  a,b,c,d=rows[int(i)]; assert seconds==d,(i,seconds,d); items.append(dict(side=side,from_=int(fr),to=int(to),fromName=b,toName=c,seconds=seconds))
print('directional entries',len(items),collections.Counter(x['side'] for x in items))
errors=[];counts=collections.Counter()
for mode in ['normal','long','nochart','status','statusnochart','partial','classic','classicalias','nativeLabelsOnly','nativePartial','nativeLegacyNoGlobal']:
 for r in items:
  p={**r,'from':r['from_']};lua=LuaRuntime(unpack_returned_tuples=True); fn=lua.eval('assert(loadfile(...))',fixture); actual=fn(str(root),mode,lua.table_from(p)); seconds=r['seconds']; target=r['toName']; expected=(f'~{int(seconds)//60}:{int(seconds)%60:02}' if seconds!='false' else ('TBD · duration unknown' if mode in ('nativeLabelsOnly','nativeLegacyNoGlobal') else 'TBD · recording flight'))
  heading='Flying to '+target
  if heading not in actual or expected not in actual: errors.append((mode,r,expected,actual))
  else: counts[mode]+=1
print('PASS counts',counts,'errors',len(errors)); print('sample errors',errors[:12])
def scenario(mode):
    lua=LuaRuntime(unpack_returned_tuples=True)
    return lua.eval('assert(loadfile(...))',fixture)(str(root),mode)
for mode in ('normal','long','nochart','status','statusnochart','partial','alias','classic','classicalias'):
    a=scenario(mode); assert 'Flying to Thunder Bluff' in a and '~3:44' in a,(mode,a)
for mode in ('wrongscope','duplicate'):
    a=scenario(mode);assert 'Destination unavailable' in a and 'Flying to' not in a,(mode,a)
# The old full itinerary gate still rejects these. The exact ordinary
# selected native slot label is now independently valid; no estimate,
# route identity, or learned sample is attached to rejected evidence.
for mode in ('opaque','classicambiguous','hopconflict'):
    a=scenario(mode);assert 'Flying to Thunder Bluff' in a and 'Duration unavailable' in a and '~3:44' not in a,(mode,a)
for mode in ('nativeLabelsOnly','nativePartial','nativeLegacyNoGlobal'):
    a=scenario(mode);assert 'Flying to Thunder Bluff' in a and '~3:44' in a,(mode,a)
assert '~4:29' in scenario('multihop')
a=scenario('tbd');assert 'TBD · recording flight' in a and '71619:Horde:0:endpoint:13>3203=80.2' in a and '~1:20' in a,a
assert scenario('tbdEarly').endswith('/ saved ')
for mode in ('nativeMultiLabels','nativeMultiPartial','nativeMultiIDs','nativeMultiNoGlobal','nativeMultiDistant','nativeMultiLabelLearning','nativeMultiZeroRedundant'):
    a=scenario(mode);assert 'Flying to Orgrimmar, Durotar' in a and '~7:56' in a,(mode,a)
for mode in ('nativeMultiConflict','nativeMultiSecret','nativeMultiMissing','nativeMultiZeroMissing','nativeMultiDuplicate','nativeMultiRefusedChart'):
    a=scenario(mode);assert 'Flying to Orgrimmar, Durotar' in a and 'Duration unavailable' in a,(mode,a)
assert '~7:12' in scenario('nativeMultiViaTaurajo')
assert '~6:13' in scenario('nativeMultiMixed')
assert '~3:20' in scenario('nativeMultiCrossroads')
assert '71619:Horde:0:42>22>23=80.2' in scenario('nativeMultiIDs')
assert scenario('nativeMultiLabelLearning').endswith('/ saved ')
a=scenario('nativeMultiTBD');assert 'TBD · recording flight' in a and '71619:Horde:0:17>21>3203=80.2' in a and '1:20' in a,a
assert scenario('nativeMultiTBDEarly').endswith('/ saved ')
a=scenario('nativeMultiExpired');assert 'Estimate elapsed · still in flight' in a and 'Duration unavailable' not in a,a
print('PASS exact multi-leg native slot receipt, alternate routes, partial/names-only chart, ordinary zero redundancy, positive conflicts, unknown route learning and elapsed estimate')
for mode in ('nativeMultiEndpointOverride','nativeMultiEndpointLabels'):
    a=scenario(mode);assert 'Flying to Theramore, Dustwallow Marsh' in a and '~13:00' in a,(mode,a)
a=scenario('nativeMultiEndpointTBD');assert 'TBD · recording flight' in a and '71619:Alliance:0:2>5>3276>71>74=80.2' in a and '1:20' in a and '~4:15' not in a,a
assert scenario('nativeMultiEndpointTBDEarly').endswith('/ saved ')
a=scenario('nativeMultiEndpointMissing');assert 'Estimated endpoint time remaining' in a and '~6:21' in a,a
print('PASS known actual itinerary overrides workbook endpoint; unmeasured interior blocks endpoint; actual TBD learns and replays')
assert scenario('noclick')=='no request'
print('PASS booking edge cases, same-route learned TBD replay, early landing, no selection, contradictory and opaque data')
sys.exit(bool(errors))
