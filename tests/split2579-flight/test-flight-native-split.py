"""Full actual split database manifest, canonical bridge and native flight lifecycle."""
from pathlib import Path
from concurrent.futures import ProcessPoolExecutor
from lupa.lua51 import LuaRuntime
import hashlib,re,sys,collections,gc
ROOT=Path(sys.argv[1]).resolve()
FIXTURE=Path(__file__).with_name("flight-native-split-fixture.lua").resolve()
FILES=("NQT/NQT.toc","NQT/NamespaceBridge.lua","NQT/TerrainLoader.lua","NQT/FlightCountdown.lua",
       "NQT_Database/NQT_Database.toc","NQT_Database/DatabaseReady.lua","NQT_Database/ForeverTaxiMeasured.lua","NQT_Terrain/NQT_Terrain.toc")
def hashes():
    return {f:hashlib.sha256((ROOT/f).read_bytes()).hexdigest() for f in FILES}
def run(mode,route=None):
    vm=LuaRuntime(unpack_returned_tuples=True)
    out=vm.eval("assert(loadfile(...))",str(FIXTURE))(str(ROOT),mode,vm.table_from(route) if route else None)
    del vm
    gc.collect()
    return out
def booking(item):
    side,a,b,seconds,origin,dest=item
    actual=run("modernOnly",{"side":side,"from":a,"to":b,"fromName":origin,"toName":dest})
    assert "Flying to "+dest in actual,(item,actual)
    if seconds=="false":
        assert "TBD · recording flight" in actual and f"71619:{side}:0:endpoint:{a}>{b}=80.2" in actual,(item,actual)
        return "TBD"
    assert f"~{int(seconds)//60}:{int(seconds)%60:02}" in actual and actual.endswith("/ saved "),(item,actual)
    return "known"
if __name__=="__main__":
    before=hashes()
    assert before["NQT/FlightCountdown.lua"]=="ee6a862900e134d6fe9cca2b82aa2d00c7cc425bf089f98ac61ed99f8656af59"
    assert before["NQT_Database/ForeverTaxiMeasured.lua"]=="0f09824aa6be118c25ef7d67aff86e72d38ced42a4d6a31f7da7e6e634b59559"
    print("SOURCE HASHES",before,flush=True)
    # Initial actual split proof followed by distinct adversarial families.
    primary=run("modernOnlyMultiMissing")
    assert "~7:56" in primary and primary.endswith("/ saved "),primary
    print("PRIMARY GREEN",primary,flush=True)
    groups={
      "native ordinal/tick":{
        "modernOnlyMultiMissingCountdown":("~7:46","/ saved "),
        "modernOnlyMultiZeroRedundant":("~7:56","/ saved "),
        "modernOnlyMultiOpaqueLeg":("Duration unavailable","/ saved ")},
      "late board and contradictory evidence":{
        "modernOnlyMultiPartialLate":("endpoint-42>_>23:42>23=80.2","~1:20"),
        "modernOnlyMultiPartialConflict":("Duration unavailable","/ saved "),
        "modernOnlyTBDLateChartConflict":("Duration unavailable","/ saved "),
        "modernOnlyTBDLateLabelConflict":("Duration unavailable","/ saved ")},
      "persistent DB and representation":{
        "modernOnlyTBD":("endpoint:13>3203=80.2","~1:20"),
        "modernOnlyTBDExactToCold":("13>3203=80.2","~1:20"),
        "modernOnlyTBDColdToExact":("endpoint:13>3203=80.2","~1:20"),
        "modernOnlyTBDAmbiguous":("TBD · recording flight","13>17>3203=140"),
        "modernOnlyMultiSeedPriority":("~7:56","42>22>23=80")},
      "arrival and owner isolation":{
        "modernOnlyTBDEarly":("TBD · recording flight","/ saved "),
        "modernOnlyTBDReloadMid":("Elapsed 0:40","/ saved  / active false"),
        "modernOnlyTBDReverse":("/ next Flying to Tarren Mill, Hillsbrad | TBD · recording flight",),
        "modernOnlyTBDFaction":("/ next Flying to Rog'mar, Riverglades | TBD · recording flight",),
        "modernOnlyTBDBoost":("~1:07",)},
      "warm native terrain and cold control":{
        "modernOnlyMultiMissingWarmTerrain":("~7:56","/ saved "),
        "modernOnlyMultiUnknownEarly":("TBD · recording flight","/ saved ")}
    }
    for family,modes in groups.items():
        for mode,needles in modes.items():
            actual=run(mode)
            assert all(n in actual for n in needles),(mode,actual)
            if needles[-1]=="/ saved ":assert actual.endswith("/ saved "),actual
            if mode=="modernOnlyTBDAmbiguous":assert "Time remaining" not in actual,actual
            if mode=="modernOnlyMultiSeedPriority":assert "42>22>23=80.2" not in actual,actual
            print("PASS",family,mode,actual,flush=True)
    text=(ROOT/"NQT_Database/ForeverTaxiMeasured.lua").read_text()
    rows={int(i):(f,a,b,v) for i,f,a,b,v in re.findall(r'\{(\d+),"(Alliance|Horde|Neutral)","([^"\n]+)","([^"\n]+)",(\d+|false)\}',text)}
    assert len(rows)==263 and sum(r[3]=="false" for r in rows.values())==12
    if len(sys.argv)>2:
        import openpyxl
        workbook=Path(sys.argv[2])
        assert hashlib.sha256(workbook.read_bytes()).hexdigest()=="f06784f652b84ec1737100b1434f6762151305130fd3fd991987e6f71ddf154f"
        records=list(openpyxl.load_workbook(workbook,read_only=True,data_only=True)["All Routes"].values)
        for i,(side,a,b,v) in rows.items():
            r=records[i-1]
            if r[6]=="TBD (New)":seconds="false"
            else:
                m,s=map(int,re.fullmatch(r"(\d+)m (\d+)s",r[6]).groups())
                seconds=str(m*60+s)
            assert (r[5],r[2],r[4],seconds)==(side,a,b,v),(i,r,rows[i])
        print("PASS exact 263 user workbook signed rows",flush=True)
    bank=text.split("local suppliedTaxiBySide=",1)[1].split("local suppliedNameNodes=",1)[0]
    items=[]
    for side,part in [("Alliance",bank.split("Alliance={",1)[1].split("Horde={",1)[0]),("Horde",bank.split("Horde={",1)[1])]:
        for a,b,seconds,direct,i in re.findall(r'\["(\d+)>(\d+)"\]=\{(\d+|false),(true|false),(\d+)\}',part):
            f,o,d,v=rows[int(i)];assert seconds==v
            items.append((side,int(a),int(b),seconds,o,d))
    assert len(items)==284
    counts=collections.Counter()
    with ProcessPoolExecutor(max_workers=4) as executor:
        for count,result in enumerate(executor.map(booking,items,chunksize=3),1):
            counts[result]+=1
            if count%50==0:print("FULL MANIFEST native booking cases",count,dict(counts),flush=True)
    assert counts=={"known":256,"TBD":28},counts
    assert hashes()==before,"split runtime changed during gate; reset all tests"
    print("PASS 284 full manifest cold native bookings",dict(counts),"with zero Terrain demands; source hash unchanged")
