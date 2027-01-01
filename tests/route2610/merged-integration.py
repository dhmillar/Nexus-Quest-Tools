from pathlib import Path
from lupa.lua51 import LuaRuntime
w=Path.cwd();root=w/'nqt-release2610-route-physical-front-v4-hold/source'
s=(w/'nqt-release2609-route-front-hold/evidence/integrated-route10.py').read_text().replace('nqt-release2609-route-front-hold/source','nqt-release2610-route-physical-front-v4-hold/source')
s=s.replace('cases=[','src=src.replace(\'load("GatherRouteData");load("GatherRouteOverlays");load("WorldRoute")\',\'load("GatherRouteData");load("GatherRouteOverlays")\',1).replace(\'load("Route")\',\'load("RoutePresentation");assert(type(AT.NewRoutePhysicalFront)=="function");load("Route");load("WorldRoute")\',1)\ncases=[',1)
s=s.replace('except Exception as e:print("ERROR",c,variant,str(e).splitlines()[0],flush=True)','except Exception as e:raise RuntimeError(f"{c} {variant}: {e}")')
exec(s)
print("MERGED GATHERER/OVERLAY 10/10 exact unchanged runtime",flush=True)
