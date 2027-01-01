"""Exact native flight lifecycle, supplied workbook parity and durable DB checks."""
from pathlib import Path
from lupa.lua51 import LuaRuntime
import re,sys,hashlib,collections
base=Path(sys.argv[1]).resolve()
candidate=Path(sys.argv[2]).resolve()
fixture=Path(__file__).with_name("database-fixture.lua")
def run(mode,route=None,src=candidate):
    vm=LuaRuntime(unpack_returned_tuples=True)
    return vm.eval("assert(loadfile(...))",str(fixture))(str(base),mode,vm.table_from(route) if route else None,str(src))
red=run("modernOnlyMultiMissing",src=base/"NQT/FlightCountdown.lua")
assert "Flying to Orgrimmar, Durotar" in red and "Duration unavailable" in red and red.endswith("/ saved "),red
print("RED",red)
for mode,needles in [
 ("modernOnlyMultiMissing",("~7:56","/ saved ")),
 ("modernOnlyMultiMissingCountdown",("~7:46","/ saved ")),
 ("modernOnlyMultiZeroRedundant",("~7:56","/ saved ")),
 ("modernOnlyMultiOpaqueLeg",("Duration unavailable","/ saved ")),
 ("modernOnlyMultiHoverConflict",("Duration unavailable","/ saved ")),
 ("modernOnlyMultiPartialConflict",("Duration unavailable","/ saved ")),
 ("modernOnlyTBDLateLabelConflict",("Duration unavailable","/ saved ")),
 ("modernOnlyTBDLateChartConflict",("Duration unavailable","/ saved ")),
 ("modernOnlyMultiPartialLate",("endpoint-42>_>23:42>23=80.2","/ next Flying to Orgrimmar, Durotar | Estimated time remaining | ~1:20")),
 ("modernOnlyMultiUnknownEarly",("TBD · recording flight","/ saved ")),
 ("modernOnlyMultiSeedPriority",("~7:56","42>22>23=80")),
 ("modernOnlyConflict",("Duration unavailable","/ saved ")),
 ("modernOnlyOpaque",("Duration unavailable","/ saved ")),
 ("modernOnlyMultiUnknown",("endpoint-42>_>23:42>23=80.2","/ next Flying to Orgrimmar, Durotar | Estimated time remaining | ~1:20")),
 ("modernOnlyTBD",("TBD · recording flight","endpoint:13>3203=80.2","/ next Flying to Rog'mar, Riverglades | Estimated time remaining | ~1:20")),
 ("modernOnlyTBDExact",("13>3203=80.2","/ next Flying to Rog'mar, Riverglades | Time remaining | 1:20")),
 ("modernOnlyTBDEarly",("TBD · recording flight","/ saved ")),
 ("modernOnlyTBDExactEarly",("TBD · recording flight","/ saved ")),
 ("modernOnlyTBDExactToCold",("13>3203=80.2","/ next Flying to Rog'mar, Riverglades | Estimated time remaining | ~1:20")),
 ("modernOnlyTBDColdToExact",("endpoint:13>3203=80.2","/ next Flying to Rog'mar, Riverglades | Estimated time remaining | ~1:20")),
 ("modernOnlyTBDAmbiguous",("TBD · recording flight","13>17>3203=140")),
 ("modernOnlyTBDReverse",("endpoint:13>3203=80.2","/ next Flying to Tarren Mill, Hillsbrad | TBD · recording flight")),
 ("modernOnlyTBDFaction",("endpoint:13>3203=80.2","/ next Flying to Rog'mar, Riverglades | TBD · recording flight")),
 ("modernOnlyTBDBoost",("endpoint:13>3203=80.2","/ next Flying to Rog'mar, Riverglades | Estimated time remaining | ~1:07")),
 ("modernOnlyTBDReloadMid",("TBD · duration unknown","Elapsed 0:40","/ saved  / active false")),
 ("modernOnlyMulti",("~7:56","/ saved ")),
 ("modernOnlyMultiHover",("~7:56","/ saved ")),
]:
    actual=run(mode)
    assert all(n in actual for n in needles),(mode,actual)
    if needles[-1]=="/ saved ":assert actual.endswith("/ saved "),actual
    if mode=="modernOnlyMultiSeedPriority":assert "42>22>23=80.2" not in actual,actual
    if mode=="modernOnlyTBDAmbiguous":assert "~1:" not in actual and "Time remaining" not in actual,actual
    print("PASS",mode,actual)
actual=run("modernOnlyMultiPartialKnown",{"side":"Horde","from":23,"to":22,"mid":25,"fromName":"Orgrimmar, Durotar","toName":"Thunder Bluff, Mulgore","midName":"Crossroads, The Barrens"})
assert "Estimated endpoint time remaining | ~3:44" in actual and actual.endswith("/ saved "),actual
print("PASS known endpoint with genuinely undisclosed intermediate",actual)
text=(base/"NQT/ForeverTaxiMeasured.lua").read_text()
rows={int(i):(f,a,b,v) for i,f,a,b,v in re.findall(r'\{(\d+),"(Alliance|Horde|Neutral)","([^"\n]+)","([^"\n]+)",(\d+|false)\}',text)}
assert len(rows)==263 and sum(r[3]=="false" for r in rows.values())==12
if len(sys.argv)>3:
    import openpyxl
    workbook=Path(sys.argv[3])
    assert hashlib.sha256(workbook.read_bytes()).hexdigest()=="f06784f652b84ec1737100b1434f6762151305130fd3fd991987e6f71ddf154f"
    sheet=openpyxl.load_workbook(workbook,read_only=True,data_only=True)["All Routes"]
    records=list(sheet.values)
    for i,(f,a,b,v) in rows.items():
        r=records[i-1]
        if r[6]=="TBD (New)":seconds="false"
        else:
            m,s=map(int,re.fullmatch(r"(\d+)m (\d+)s",r[6]).groups())
            seconds=str(m*60+s)
        assert (r[5],r[2],r[4],seconds)==(f,a,b,v),(i,r,rows[i])
    print("PASS all 263 supplied workbook original duration/faction/station rows")
banks=text.split("local suppliedTaxiBySide=",1)[1].split("local suppliedNameNodes=",1)[0]
checked=collections.Counter()
for side,part in [("Alliance",banks.split("Alliance={",1)[1].split("Horde={",1)[0]),("Horde",banks.split("Horde={",1)[1])]:
    for a,b,seconds,direct,i in re.findall(r'\["(\d+)>(\d+)"\]=\{(\d+|false),(true|false),(\d+)\}',part):
        a,b,i=int(a),int(b),int(i)
        assert rows[i][3]==seconds
        route={"side":side,"from":a,"to":b,"fromName":rows[i][1],"toName":rows[i][2]}
        actual=run("modernOnly",route)
        if seconds=="false":
            assert "TBD · recording flight" in actual and f"71619:{side}:0:endpoint:{a}>{b}=80.2" in actual,(side,a,b,actual)
            checked["TBD"]+=1
        else:
            expected=f"~{int(seconds)//60}:{int(seconds)%60:02}"
            assert expected in actual and actual.endswith("/ saved "),(side,a,b,actual)
            checked["known"]+=1
        assert "Flying to "+route["toName"] in actual,(side,a,b,actual)
assert sum(checked.values())==284,checked
print("PASS 284 directed modern numeric workbook endpoint bookings",dict(checked))
