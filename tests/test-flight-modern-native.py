"""Run the actual NQT export on the stock modern FlightMap pin lifecycle.
No WoW process/client access: only ordinary native input fixtures."""
import pathlib,re,sys
from lupa.lua51 import LuaRuntime
root=pathlib.Path(sys.argv[1]).resolve()
fixture=pathlib.Path(__file__).with_name("modern-fixture.lua")
def run(mode,route=None):
    lua=LuaRuntime(unpack_returned_tuples=True)
    args=[str(root),mode]
    if route:args.append(lua.table_from(route))
    return lua.eval("assert(loadfile(...))",str(fixture))(*args)
for mode,needle,suffix in [
 ("modernOnly","~3:44","/ saved "),
 ("modernOnlyCountdown","~3:34","/ saved "),
 ("modernOnlyConflict","Duration unavailable","/ saved "),
 ("modernOnlyOpaque","Duration unavailable","/ saved "),
 ("modernOnlyMulti","~7:56","42>22>23=80.2"),
 ("modernOnlyMultiHover","~7:56","42>22>23=80.2"),
 ("modernOnlyMultiHoverConflict","Duration unavailable","/ saved "),
 ("modernOnlyMultiMissing","Duration unavailable","/ saved "),
 ("modernOnlyTBD","TBD · duration unknown","/ saved "),
 ("modernOnlyTBDExact","13>3203=80.2","Time remaining | 1:20"),
 ("modernOnlyTBDExactEarly","TBD · recording flight","/ saved ")
]:
    actual=run(mode)
    print(mode,actual)
    assert needle in actual and actual.endswith(suffix),(mode,needle,suffix,actual)
source=(root/"NQT/ForeverTaxiMeasured.lua").read_text()
rows={int(i):(f,a,b,v) for i,f,a,b,v in re.findall(r'\{(\d+),"(Alliance|Horde|Neutral)","([^"\n]+)","([^"\n]+)",(\d+|false)\}',source)}
banks=source.split("local suppliedTaxiBySide=",1)[1].split("local suppliedNameNodes=",1)[0]
checked=0
for side,part in [("Alliance",banks.split("Alliance={",1)[1].split("Horde={",1)[0]),("Horde",banks.split("Horde={",1)[1])]:
    for a,b,seconds,direct,i in re.findall(r'\["(\d+)>(\d+)"\]=\{(\d+|false),(true|false),(\d+)\}',part):
        a,b,i=int(a),int(b),int(i)
        assert rows[i][3]==seconds
        route={"side":side,"from":a,"to":b,"fromName":rows[i][1],"toName":rows[i][2]}
        actual=run("modernOnly",route)
        expected="TBD · duration unknown" if seconds=="false" else f"~{int(seconds)//60}:{int(seconds)%60:02}"
        assert "Flying to "+route["toName"] in actual and expected in actual and actual.endswith("/ saved "),(route,expected,actual)
        checked+=1
print("PASS",checked,"directed numeric modern cold-route workbook cases; all 11 focused lifecycle cases")
