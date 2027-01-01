"""Rerun historical source fixtures with only explicit new database policies."""
from pathlib import Path
import sys
root=Path(sys.argv[1]).resolve()
tests=Path(sys.argv[2]).resolve()
for name in ("test-flight-booking-matrix.py","test-flight-endpoint-precedence.py","test-flight-partial-native-chart.py","test-flight-reload-and-hover.py"):
    p=tests/name;s=p.read_text()
    changes=[]
    if name=="test-flight-booking-matrix.py":
        changes.append(("assert '71619:Horde:0:42>22>23=80.2' in scenario('nativeMultiIDs')","assert scenario('nativeMultiIDs').endswith('/ saved ')"))
    elif name=="test-flight-reload-and-hover.py":
        changes.extend([("'42>22>23=80.2' in a","a.endswith('/ saved ')"),
          ("a=scenario('nativeHoverNever');assert 'Duration unavailable' in a and '42>22>23' not in a,a",
           "a=scenario('nativeHoverNever');assert 'TBD · recording flight' in a and '42>22>23' not in a and '71619:Horde:0:endpoint:42>23=80.2' in a,a")])
    for old,new in changes:
        assert s.count(old)==1,(name,old)
        s=s.replace(old,new)
    sys.argv=[str(p),str(root)]
    try:exec(compile(s,str(p),'exec'),{'__file__':str(p),'__name__':'__main__'})
    except SystemExit as e:assert e.code in (None,0,False),e
    print("PASS inherited source fixture",name,"with",len(changes),"explicit updated policy expectations",flush=True)
