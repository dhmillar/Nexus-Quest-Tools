local AT,handlers,loggedIn={}, {}, false
function CreateFrame()
  return {RegisterEvent=function()end,UnregisterEvent=function()end,
    SetScript=function(self,name,f) handlers[name]=function(...) f(self,...) end end}
end
local load,events=0,{}
C_AddOns={LoadAddOn=function(name)
  assert(name=="NQTCompanionExport")
  load=load+1
  NQTCompanionBridge={version=2, SetManagedEnabled=function(value)
    events[#events+1]=value;return true end,IsEnabled=function()return events[#events]==true end}
end}
assert(loadfile("NQT/Core.lua"))("NQT",AT)
handlers.OnEvent("ADDON_LOADED","NQT")
handlers.OnEvent("PLAYER_LOGIN")
assert(AT.db.companionEnabled==false and load==0)
assert(AT.GetCompanionStatus()=="Live sync is off.")
AT.db.companionEnabled=true
assert(AT.RefreshCompanion() and load==1 and events[#events]==true)
assert(AT.GetCompanionStatus():find("Signal on"))
AT.db.enabled=false
assert(AT.RefreshCompanion() and events[#events]==false)
AT.db.enabled=true
assert(AT.RefreshCompanion() and events[#events]==true and load==1)
AT.db.companionEnabled=false
assert(AT.RefreshCompanion() and events[#events]==false)
print("Companion default-off, activation, pause and disable passed")
