"""Independent older public native flight fixtures, actual split data adapter."""
from pathlib import Path
from lupa.lua51 import LuaRuntime
import sys
root=Path(sys.argv[1]).resolve()
old=Path(sys.argv[2]).resolve()
adapter=r'''
local original=loadfile
terrainLoads,dbAttached=0,0
function IsInInstance()return false,"none" end
function loadfile(file)
 if file~=root.."/NQT/ForeverTaxiMeasured.lua" then return original(file) end
 return function(name,core)
  assert(name=="NQT" and type(core)=="table")
  local state={NQT_Database="loading"}
  C_AddOns={
   IsAddOnLoaded=function(n)return state[n]~=nil,state[n]=="loaded" end,
   DoesAddOnHaveLoadError=function()return false end,
   IsAddOnLoadOnDemand=function(n)return n=="NQT_Terrain" or n=="NQT_Database" end,
   IsAddOnLoadable=function()return true end,
   LoadAddOn=function(n)terrainLoads=terrainLoads+1;error("flight loaded "..n)end,
  }
  local data={}
  local manifest=assert(io.open(root.."/NQT_Database/NQT_Database.toc"))
  for line in manifest:lines() do if line:match("%.lua%s*$") then
   assert(original(root.."/NQT_Database/"..line:match("^%s*(.-)%s*$")))("NQT_Database",data)
  end end
  manifest:close()
  local seed=data.GetSuppliedTaxiEstimate
  state.NQT_Database="loaded";state.NQT="loading"
  assert(original(root.."/NQT/NamespaceBridge.lua"))("NQT",core)
  assert(core.NQTDatabaseModuleReady and data.NQTDB==core.NQTDB and core.GetSuppliedTaxiEstimate==seed
     and rawget(data,"NQTDB")==nil and _G.NQTInternalDatabaseAttach==nil)
  assert(original(root.."/NQT/TerrainLoader.lua"))("NQT",core)
  assert(not core.IsTerrainLoaded() and not core.NQTDB.RouteWorlds)
  state.NQT="loaded";dbAttached=dbAttached+1
 end
end
'''
families={
"flight-booking-session-fixture.lua":{
 "normal":"~3:44","nativeLegacyNoGlobal":"~3:44","tbd":"~1:20",
 "opaque":"Duration unavailable","classicambiguous":"Duration unavailable","hopconflict":"Duration unavailable",
 "nativeMultiEndpointOverride":"~13:00","nativeMultiEndpointTBD":"1:20"},
"flight-booking-session-fixture-2572.lua":{
 "nativeDisplayColdNoCount":"~3:44","nativeHoverLate":"~7:56","nativeHoverCopy":"~7:56",
 "nativeHoverNever":"TBD · recording flight","nativeSelectedProviderChanged":"~4:15",
 "reloadRide":"~3:04","reloadRideOtherOwner":"Destination unavailable",
 "nativeSinglePartialTBD":"TBD · duration unknown"}
}
count=0
for fixture,modes in families.items():
 for mode,needle in modes.items():
    vm=LuaRuntime(unpack_returned_tuples=True)
    vm.globals().root=str(root);vm.execute(adapter)
    actual=vm.eval("assert(loadfile(...))",str(old/fixture))(str(root),mode)
    assert needle in actual,(fixture,mode,actual)
    assert vm.globals().terrainLoads==0 and vm.globals().dbAttached>=1,(fixture,mode)
    if mode=="reloadRide":assert vm.globals().dbAttached==2
    if mode in ("nativeHoverLate","nativeHoverCopy"):assert actual.endswith("/ saved "),actual
    print("PASS separate legacy fixture",fixture,mode,actual,flush=True)
    count+=1
print("PASS",count,"independent existing legacy flight scenarios, exact full split DB, zero Terrain demands")
