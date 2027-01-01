"""Offline actual NQT InitOptions role lifecycle fixture. No game/client/SavedVariables access."""
from pathlib import Path
from lupa.lua51 import LuaRuntime
import hashlib,re,sys
here=Path(__file__).resolve().parent
options=Path(sys.argv[1]).resolve()
root=Path(sys.argv[2]).resolve()
cases=sys.argv[3:]
fixture=(here/'public.lua').read_text()
if not cases:cases=sorted(set(re.findall(r'scenario=="([^"]+)"',fixture)))
print('OPTIONS SHA256',hashlib.sha256(options.read_bytes()).hexdigest(),flush=True)
bad=0
for case in cases:
    try:
        LuaRuntime(unpack_returned_tuples=True).execute(fixture,str(options),str(root/'NQT/Gatherer.lua'),str(root/'NQT/SettingsSearch.lua'),case)
    except Exception as err:
        print('RED',case,err,flush=True);bad+=1
print('TOTAL',len(cases)-bad,'green',bad,'red',flush=True)
sys.exit(bool(bad))
