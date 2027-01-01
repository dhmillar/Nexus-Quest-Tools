#!/usr/bin/env python3
from pathlib import Path
from lupa.lua51 import LuaRuntime
import re, hashlib, sys
base=Path(sys.argv[1] if len(sys.argv)>1 else "nqt-release2581-final/source")
cand=Path(sys.argv[2] if len(sys.argv)>2 else "nqt-routing-10h/sweep01")
home=Path(__file__).resolve().parent
for file in ["Route.lua","WorldRoute.lua"]:
 print("CANDIDATE",file,hashlib.sha256((cand/"NQT"/file).read_bytes()).hexdigest())
def run(f,variant,mode,terrain=False,root=cand):
 l=LuaRuntime(unpack_returned_tuples=True)
 return l.eval("assert(loadfile(...))",str(home/f))(str(base),variant,terrain,str(root) if root else None,mode)
stock_only=set("canvas-repeated-alternation clone-faded-new-host clone-failed-creation clone-failed-viewport clone-failed-world-reveal clone-failure-100 clone-map-only-callback clone-overlay-hide-refusal openmap-handoff partial-native-allocation partial-new-hosts-bounded caption-point-refusal new-layer-anchor-refusal reentrant-clone-retire-world-lost reparent-anchor-refusal reparent-combat-bounded reparent-refusal-bounded stock-canvas-clone unique-stock-clones".split())
modes=sorted(set(re.findall(r'attack=="([^"]+)"',(home/"physical-sweep01.lua").read_text())))
n=0;fail=[]
for mode in modes:
 for variant in ["stock","openmap-own"]:
  if mode in stock_only and variant!="stock":continue
  try:
   r=run("physical-sweep01.lua",variant,mode)
   if mode=="stationary-churn":
    baseline=run("physical-sweep01.lua",variant,mode,root=None)
    assert r==baseline==(0,0,0),(r,baseline)
   print("GREEN current",variant,mode,r if r is not None else "")
   n+=1
  except Exception as e: print("RED current",variant,mode,e);fail.append((variant,mode))
for mode in ["primary","canvas-rectangle","canvas-dimensions","world-reveal","minimap-reveal","terrain-viewport"]:
 for variant in ["stock","openmap-own"]:
  try:run("prior-2574-split.lua",variant,mode,mode=="terrain-viewport");print("GREEN prior physical",variant,mode);n+=1
  except Exception as e:print("RED prior physical",variant,mode,e);fail.append((variant,mode))
for mode in ["primary","zone","native-events","queued","canvas","uncertain","cold","missed-control","frame-fallback","disabled","diagnostic"]:
 for variant in ["stock","openmap-own"]:
  try:run("prior-taxi2576-split.lua",variant,mode);print("GREEN prior taxi",variant,mode);n+=1
  except Exception as e:print("RED prior taxi",variant,mode,e);fail.append((variant,mode))
print("TOTAL",n,"green;",len(fail),"red")
assert not fail,fail
