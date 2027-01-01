from lupa.lua51 import LuaRuntime
from pathlib import Path
import sys
base=Path(sys.argv[2]).resolve()
candidate=str(Path(sys.argv[1]).resolve())
s=Path(__file__).with_name("historical.lua").read_text()
s=s.replace('root.."/NQT/GatherRouteData.lua"','root.."/NQT_Database/GatherRouteData.lua"').replace('root.."/NQT/GatherRouteOverlays.lua"',f'"{candidate}"')
LuaRuntime(unpack_returned_tuples=True).execute(s,None,str(base))
