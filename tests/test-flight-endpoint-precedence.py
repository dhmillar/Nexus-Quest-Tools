"""Check the exact released workbook and native-known alternative leg routes."""
import collections, pathlib, re, sys
from lupa.lua51 import LuaRuntime
root=pathlib.Path(sys.argv[1] if len(sys.argv)>1 else '.').resolve()
source=(root/'NQT/ForeverTaxiMeasured.lua').read_text()
rows={int(i):(f,a,b,v) for i,f,a,b,v in re.findall(r'\{(\d+),"(Alliance|Horde|Neutral)","([^"\n]+)","([^"\n]+)",(\d+|false)\}',source)}
archive=source.split('NQT.ForeverTaxiLegEstimates =',1)[1].split('Additional timer-only',1)[0]
native={int(i):n.strip() for i,n in re.findall(r'^  \[(\d+)\] = \{.*?\}, -- (.+)$',archive,re.M)}
text=source.split('local suppliedTaxiBySide=',1)[1].split('local suppliedNameNodes=',1)[0]
lua=LuaRuntime(unpack_returned_tuples=True); addon=lua.table();lua.eval('assert(loadfile(...))',str(root/'NQT/ForeverTaxiMeasured.lua'))('NQT',addon)
helper=addon.GetSuppliedTaxiEstimate
fixture=str(pathlib.Path(__file__).with_name('flight-booking-session-fixture.lua').resolve())
checked=0;aliases=0
for side,part in [('Alliance',text.split('Alliance={',1)[1].split('Horde={',1)[0]),('Horde',text.split('Horde={',1)[1])]:
    bank={(int(a),int(b)):(int(s) if s!='false' else False,d=='true',int(i)) for a,b,s,d,i in re.findall(r'\["(\d+)>(\d+)"\]=\{(\d+|false),(true|false),(\d+)\}',part)}
    graph=collections.defaultdict(list)
    for (a,b),(seconds,direct,i) in bank.items():
        if direct and seconds is not False and not {a,b}&{559,3242,3203,3276}:graph[a].append((b,seconds))
    for (a,b),(seconds,direct,i) in bank.items():
        # All known native endpoint labels, including workbook aliases,
        # stay usable while IDs are unavailable. No numeric key is saved.
        if a in native and b in native:
            f=LuaRuntime(unpack_returned_tuples=True);call=f.eval('assert(loadfile(...))',fixture)
            actual=call(str(root),'nativeLabelsOnly',f.table_from({'side':side,'from':a,'to':b,'fromName':native[a],'toName':native[b]}))
            expected=('TBD · duration unknown' if seconds is False else f'~{seconds//60}:{seconds%60:02}')
            assert 'Flying to '+native[b] in actual and expected in actual,(side,a,b,expected,actual)
            aliases+=1
        if direct or seconds is False:continue
        # Independently enumerate every simple 2–5-hop path using only known
        # supplied direct legs. Endpoint estimates never override these.
        def dfs(path,total):
            global checked
            head=path[-1]
            if head==b:
                if len(path)>2 and total<=5400:
                    value,kind,*_=helper(side,a,b,'>'.join(map(str,path)),False)
                    assert value==total and kind=='legs',(side,path,total,value,kind)
                    checked+=1
                return
            if len(path)==6:return
            for dest,t in graph[head]:
                if dest not in path:dfs(path+[dest],total+t)
        dfs([a],0)
        endpoint=helper(side,a,b,None,True)
        assert endpoint[0]==seconds and endpoint[1]=='endpoint',(side,a,b,endpoint)
assert helper('Alliance',28,32,'28>26>32',False)==(780,'legs')
assert helper('Alliance',2,74,'2>5>3276>71>74',False)==(False,'tbd')
assert helper('Horde',42,23,'42>22>23',False)==(476,'legs')
assert helper('Alliance',28,32,'28>999900>32',False)==(381,'endpoint-fallback',20)
for chain in ('28>26>28>32','28> 26>32','28>26>33','28>>26>32'):
    assert helper('Alliance',28,32,chain,False) is None,chain
print(f'PASS {checked} alternative fully timed native-topology leg chains; {aliases} actual native endpoint label fixtures; TBD, valid endpoint fallback and malformed route assertions')
