from pathlib import Path
from lupa.lua51 import LuaRuntime
import subprocess,sys,tempfile
base=Path(sys.argv[1] if len(sys.argv)>1 else 'nqt-release2581-final/source').resolve()
candidate=Path(sys.argv[2] if len(sys.argv)>2 else 'nqt-settings-search-candidate').resolve()
innervate=Path(sys.argv[3] if len(sys.argv)>3 else 'nqt-innervate2582').resolve()
fixture=candidate/'tests/public-options.lua'
module=candidate/'NQT/SettingsSearch.lua'
options=candidate/'NQT/Options.lua'
gather=base/'NQT/Gatherer.lua'
def invoke(opts,search,case,w=1920,h=1080,ph=592,water=False,out=None):
    lua=LuaRuntime(unpack_returned_tuples=True)
    try:
        return lua.eval('assert(loadfile(...))',str(fixture))(str(opts),str(gather),str(search) if search else None,case,w,h,806,ph,water,str(out) if out else None)
    finally:
        lua.execute('io.flush()')
try:
    invoke(base/'NQT/Options.lua',None,'baseline')
except Exception as e:
    assert 'actual main settings search control missing' in str(e),str(e)
    print('EXPECTED RED frozen .2581 public entrypoint',flush=True)
else: raise AssertionError('baseline unexpectedly green')
n=0
def go(case,w=1920,h=1080,ph=592,water=False,opts=options,out=None):
    global n
    invoke(opts,module,case,w,h,ph,water,out)
    n+=1
for case in ('query','keyboard','state','wheel','duplicate-labels','missing-flight','disabled-master','resize-reveal','section-jumps','stale-pooled-press','dynamic-state','tooltip-ownership','unavailable-section'):
    go(case)
for w,h,ph in ((1920,1080,592),(1366,768,340),(1280,720,592)):
    for water in (False,True):
        for case in ('primary','inventory','geometry'):
            go(case,w,h,ph,water)
with tempfile.TemporaryDirectory(prefix='nqt-search-merge-') as tmp:
    merged=Path(tmp)/'Options.lua'
    merged.write_bytes(subprocess.check_output(['diff3','-m',str(options),str(base/'NQT/Options.lua'),str(innervate/'NQT/Options.lua')]))
    for case in ('merged-innervate','inventory','primary'):
        go(case,1366,768,340,False,merged)
go('visual',out=candidate/'audits/measured-search.tsv')
print('GREEN',n,'public Options cases',flush=True)
