"""Public announcement fixtures run with the real split database manifest and bridge.
No actual WoW client, native access, or saved state used.
"""
from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
root=Path(sys.argv[1]).resolve()
fixture_dir=Path(sys.argv[2]).resolve() if len(sys.argv)>2 else None
repo_fixtures=Path(__file__).resolve().parents[1]/"announcements-2577"
split_fixtures=Path(__file__).resolve().parent/"fixtures"
bridge=r'''
local states={NQT_Database="loading"}
local database={}
local manifest=assert(io.open(base.."/NQT_Database/NQT_Database.toc"))
for line in manifest:lines() do
    if line:match("%.lua%s*$") then
        local f=line:match("^%s*(.-)%s*$")
        assert(loadfile(base.."/NQT_Database/"..f))("NQT_Database",database)
    end
end
manifest:close()
states.NQT_Database="loaded"
states.NQT="loading"
local terrainLoads=0
C_AddOns={
 IsAddOnLoaded=function(n)return states[n]~=nil,states[n]=="loaded" end,
 DoesAddOnHaveLoadError=function()return false end,
 IsAddOnLoadOnDemand=function(n)return n=="NQT_Terrain" or n=="NQT_Database" end,
 IsAddOnLoadable=function()return true end,
 LoadAddOn=function(n)terrainLoads=terrainLoads+1;error("announcement attempted terrain loading: "..n)end,
}
assert(loadfile(base.."/NQT/NamespaceBridge.lua"))("NQT",AT)
assert(AT.NQTDatabaseModuleReady and database.NQTDB==AT.NQTDB and _G.NQTInternalDatabaseAttach==nil)
assert(loadfile(base.."/NQT/TerrainLoader.lua"))("NQT",AT)
assert(loadfile(base.."/NQT/Core.lua"))("NQT",AT)
states.NQT="loaded"
'''
startup=fixture_dir/'test-startup.lua' if fixture_dir else repo_fixtures/'startup.lua'
scenarios=[(startup,scene) for scene in ('settings-off','join','cold-guid','cold-log','locked-login','locked-login-already-ready','mute-reopen')]
for version,name in [('v2','test-reconnect.lua'),('v3','test-channel-startup.lua'),('v5','test-membership-permutations.lua'),('v6','test-master-pacing.lua'),('v7','test-nested-lfg.lua'),('v8','test-own-peer-event.lua')]:
    if fixture_dir:
        path=fixture_dir/f'pass2-{version}'/name
    elif version in ('v5','v6','v7'):
        path=split_fixtures/name
    else:
        path=repo_fixtures/name.removeprefix('test-')
    scenarios.append((path,version))
for fixture,scene in scenarios:
    s=fixture.read_text()
    old='assert(loadfile(base.."/NQT/Core.lua"))("NQT",AT)'
    assert s.count(old)==1
    s=s.replace(old,bridge)+'\nassert(terrainLoads==0 and not AT.IsTerrainLoaded(), "announcement warmed terrain")'
    lua=LuaRuntime(unpack_returned_tuples=True)
    lua.globals().arg=lua.table_from({1:str(root),2:scene})
    lua.execute(s)
print("PASS all 13 announcement domain fixtures with exact native split cold Database load, zero Terrain demands")
