from pathlib import Path
import sys,os,hashlib
import lupa.lua51 as lua
from collections import Counter
root=Path(sys.argv[1]).resolve()
group=sys.argv[2]
configs={
 'credits114':('nqt-routing-10h/tests/real-credits114.py',[],20),
 'fresh116':('nqt-routing-10h/sweep116/fresh116.py',[],32),
 'fresh117':('nqt-routing-independent-10h/tests/fresh117.py','next115-fresh117-idless-localized next115-fresh117-alias next115-negative-fresh117-idless-duplicateprogress next115-negative-fresh117-required next115-negative-fresh117-type next115-negative-fresh117-new-ID next115-negative-fresh117-both-done next115-negative-fresh117-late-reset next115-fresh117-motion-refusal'.split(),18),
 'successor-probe':('nqt-routing-10h/sweep116/successor-probe.py',[],4),
 'successor117':('nqt-routing-10h/sweep117/fresh-successor117.py',[],20),
 'successor118':('nqt-routing-independent-10h/tests/fresh-successor118.py','next115-successor-quest-latest-from-pin next115-successor-pin-same-epoch next115-successor-quest-marker-recovery next115-successor-negative-reset next115-successor-negative-opaque-ID next115-successor-negative-old-marker next115-successor-negative-crosschart-pin next115-successor-negative-taxi'.split(),16),
 'clear119':('nqt-routing-10h/sweep119/fresh-clear119.py',[],20),
 'ordinary120':('nqt-routing-10h/sweep120/ordinary-clear120.py',[],20),
 'clipped121':('nqt-routing-independent-10h/tests/spf121-clipped-restore.py','next115-negative-spf120-pan-clipped next115-negative-spf120-pan-clipped-unpan next115-negative-spf120-pan-clipped-release'.split(),6),
 'restore122':('nqt-routing-10h/sweep122/fresh-restore122.py',[],16),
 'pan120':('nqt-routing-independent-10h/tests/spf120-successor-pan.py','next115-spf120-pan next115-spf120-successor-pan next115-spf120-camera next115-spf120-cold next115-negative-spf120-wrong-chart'.split(),10),
 'pan121':('nqt-routing-independent-10h/tests/spf121-fresh.py','next115-spf120-pan-reverse next115-spf120-pan-inset next115-spf120-pan-repeated next115-spf120-pan-motion next115-negative-spf120-pan-opaque'.split(),10),
 'spf123':('nqt-routing-independent-10h/tests/spf123-independent.py','next115-negative-spf120-pan-clipped-root122 next115-negative-spf120-pan-clipped-provider122 next115-negative-spf120-pan-clipped-alternate122 next115-negative-spf120-pan-clipped-wrongchart122 next115-negative-spf120-pan-clipped-opaque122 next115-negative-spf120-pan-clipped-unshown122'.split(),12),
 'caption123':('nqt-routing-independent-10h/tests/spf123-caption-final.py','next115-negative-spf120-pan-clipped-caption123-blank next115-negative-spf120-pan-clipped-caption123-opaque next115-negative-spf120-pan-clipped-caption123-foreign next115-negative-spf120-pan-clipped-caption123-protected'.split(),8),
 'caption124':('nqt-routing-independent-10h/tests/spf124-caption-native.py','next115-negative-spf120-pan-clipped-caption123-parent124-nil next115-negative-spf120-pan-clipped-caption123-parent124-opaque next115-negative-spf120-pan-clipped-caption123-parent124-protected next115-negative-spf120-pan-clipped-caption123-parent124-optional next115-negative-spf120-pan-clipped-caption123-parent124-foreign'.split(),10),
}
assert sum(n for _,_,n in configs.values())==222
configs["ordinary125"]=("nqt-routing-10h/sweep124/ordinary-clip125.py",[],14)
file,modes,n=configs[group]
expected={'Route.lua':'ed88f66b63cb032008eaa3a79aaed0efa539be9e77309b6bd5969de404891379','WorldRoute.lua':'d193eea93902906af1f4b0ccb406bfaf6ad3a81496e67ee8d4f240584dc00751','Walking.lua':'6c115ee2fb651eb255eec5243a3692e2cb1309e709de1e1f2cda5058ab56d623','GatherRouteOverlays.lua':'8688e15d88e22ddd336b49958cceaaec40649dbe4dcf8c582161efcfda8014d8'}
for name,digest in expected.items():assert hashlib.sha256((root/'NQT'/name).read_bytes()).hexdigest()==digest
old=lua.LuaRuntime
cases=[]
class Wrapper:
 def __init__(self,*a,**kw):
  self.l=old(*a,**kw);self.seen={};seen=self.seen
  def exact(path):
   name=path.replace('\\','/').rsplit('/',1)[-1]
   if name in expected:
    actual=root/'NQT'/name
    digest=hashlib.sha256(actual.read_bytes()).hexdigest();assert digest==expected[name]
    seen[name]=digest;return str(actual)
   return path
  self.l.globals().exact_loaded_path=exact
  self.l.execute('local original=loadfile;loadfile=function(p,...)return original(exact_loaded_path(p),...)end')
 def __getattr__(self,key):return getattr(self.l,key)
 def execute(self,s,*a):
  result=self.l.execute(s,*a)
  if len(a)==5:
   assert {'Route.lua','WorldRoute.lua','Walking.lua'}<=set(self.seen),(group,a,self.seen)
   variant,c=a[1],a[4];assert (variant,c) not in cases,(group,variant,c);cases.append((variant,c))
   print('EXACT PASS',group,variant,c,','.join(f'{k}={v}' for k,v in sorted(self.seen.items())),sep='\t',flush=True)
  self.l.globals().exact_loaded_path=None
  return result
lua.LuaRuntime=Wrapper
os.environ['NQT_CANDIDATE']=str(root)
sys.argv=[file,*modes]
s=Path(file).read_text()
if group=='credits114':
 s=s.replace("candidate='nqt-routing-10h/sweep112'",f"candidate={str(root)!r}",1)
try:exec(compile(s,file,'exec'),{'__name__':'__main__','__file__':file})
except SystemExit as e:assert e.code in (None,0),e
assert len(cases)==n,(group,len(cases),n)
assert Counter(v for v,c in cases)=={'stock':n//2,'openmap-own':n//2}
print('TOTAL EXACT',group,n,'green 0 red',flush=True)
