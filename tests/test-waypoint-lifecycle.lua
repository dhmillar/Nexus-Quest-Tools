-- The map action operates on native placement, not the transient tracked bit.
local AT={db={enabled=true,showQuestRoute=false}}
local pin,clearFails,flight,nativeHidden,detour,goX,map,cleared,ticks
local function vec(x,y)return {GetXY=function()return x,y end}end
function IsInInstance()return false end
function IsFlying()return flight end
local function target(x) return {uiMapID=1,position=vec(x,.5)} end
pin=target(.65);goX=.60;map=1;cleared=0;ticks=0
C_Map={
 GetUserWaypoint=function()if not nativeHidden then return pin end end,
 HasUserWaypoint=function()return pin~=nil end,
 ClearUserWaypoint=function()if not clearFails then pin=nil;cleared=cleared+1 end end,
 GetBestMapForUnit=function()return map end,
 GetPlayerMapPosition=function()return vec(goX,.5)end,
 GetMapWorldSize=function()return 1000,1000 end,
}
C_SuperTrack={IsSuperTrackingUserWaypoint=function()return false end}
function AT.GetQuestNavigationID()return 101,"nearby" end
function AT.RefreshQuests()ticks=ticks+1 end
function AT.GetWaypointWalkingDistance()return detour end
assert(loadfile("NQT/Walking.lua"))("NQT",AT)
assert(AT.HasPriorityWaypoint() and AT.GetWalkingNavigationID()==-1)
nativeHidden=true
assert(AT.HasPriorityWaypoint() and AT.GetWalkingNavigationID()==-1 and not AT.GetSelectedUserWaypoint())
clearFails=true
assert(not AT.ClearNavigationWaypoint() and pin and ticks==0,"failed native clear keeps pin priority")
nativeHidden,clearFails=false,false
assert(AT.ClearNavigationWaypoint() and cleared==1 and ticks==1 and AT.GetWalkingNavigationID()==101)
pin=target(.65);goX=.647;detour=math.huge
AT.UpdateNativeWaypointArrival();AT.UpdateNativeWaypointArrival()
assert(pin and cleared==1,"a known detour blocks across-wall clearing")
detour=6;flight=true
AT.UpdateNativeWaypointArrival();AT.UpdateNativeWaypointArrival()
assert(pin,"passing overhead does not clear the pin")
flight=false;goX=.644
AT.UpdateNativeWaypointArrival()
assert(pin,"one close sample does not clear")
pin=target(.646)
AT.UpdateNativeWaypointArrival();assert(pin,"replacement resets arrival samples")
assert(AT.UpdateNativeWaypointArrival() and not pin and AT.GetWalkingNavigationID()==101)
pin=target(.65);goX=.648;detour=nil
AT.UpdateNativeWaypointArrival()
assert(AT.UpdateNativeWaypointArrival() and not pin,"without terrain, clear only upon reaching the exact pin vicinity")
local control
UIParent={}
WorldMapFrame={IsVisible=function()return true end,GetFrameLevel=function()return 3 end}
function CreateFrame(_,_,host,template)
 assert(host==WorldMapFrame and template=="UIPanelButtonTemplate")
 control={SetSize=function()end,SetText=function(self,s)self.text=s end,
  SetScript=function(self,k,v)self[k]=v end,SetParent=function()end,SetFrameLevel=function()end,
  SetFrameStrata=function()end,ClearAllPoints=function()end,SetPoint=function()end,
  Show=function(self)self.shown=true end,Hide=function(self)self.shown=false end}
 return control
end
assert(loadfile("NQT/WorldRoute.lua"))("NQT",AT)
AT.RenderWorldQuestRoute("disabled");assert(not control)
pin=target(.63)
AT.RenderWorldQuestRoute("disabled")
assert(control.shown and control.text=="Clear Waypoint","the clear control is visible with route lines disabled")
clearFails=true;control.OnClick();assert(control.shown and pin)
clearFails=false;control.OnClick();assert(not control.shown and not pin and AT.GetWalkingNavigationID()==101)
print("PASS unselected/unreadable pin priority, failed/successful clearing, arrival/flight/detour/replacement, and actual world-map clear control")