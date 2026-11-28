local AT={db={enabled=true},TownServiceData={
    {map=10,id=11,name="Far local shop",role="vendor",x=.81,y=.5,faction=0},
    {map=10,id=12,name="General provisions",role="general",x=.58,y=.5,faction=1},
    {map=10,id=13,name="Wrong faction repair",role="repair",x=.51,y=.5,faction=2},
    {map=10,id=14,name="Neighbor repair",role="repair",x=.68,y=.5,faction=1},
    {map=11,id=15,name="Closer in the same world",role="repair",x=.54,y=.5,faction=1},
    {map=40,id=16,name="Unrelated continent",role="repair",x=.51,y=.5,faction=1},
    {map=1453,id=20,name="City Flights",role="flight",x=.6,y=.6,faction=1},
    {map=1453,id=21,name="Stormwind Mage",role="class",group="Mage",x=.56,y=.6,faction=1},
    {map=1453,id=22,name="Stormwind Rogue",role="class",group="Rogue",x=.51,y=.6,faction=1},
    {map=1454,id=23,name="Orgrimmar Mage",role="class",group="Mage",x=.5,y=.51,faction=2},
    {map=1453,id=24,name="City inn",role="innkeeper",x=.58,y=.6,faction=1},
    {map=1453,id=25,name="City Inn wrong faction",role="innkeeper",x=.52,y=.5,faction=2},
},TownGuardMenu={[1453]={{role="class",label="Class Trainer"},{role="class",label="Mage",group="Mage"},{role="harbor",label="Stormwind Harbor"}}}}
local map,x,y,inInstance,nativeAllowed=10,.5,.5,false,true
local function v(a,b)return {GetXY=function()return a,b end}end
CreateVector2D=v
local pin,super,quest
C_Map={
    GetBestMapForUnit=function()return map end,
    GetMapInfo=function(id)
        if id==500 then return {mapType=5,parentMapID=1453,name="Mage Quarter"} end
        return {mapType=3,name="Mock "..id}
    end,
    GetPlayerMapPosition=function()return v(x,y)end,
    GetMapWorldSize=function()return 1000,1000 end,
    GetWorldPosFromMapPos=function(id,p) local a,b=p:GetXY();return id==40 and 7 or 1,v(a*1000,b*1000) end,
    CanSetUserWaypointOnMap=function()return nativeAllowed end,
    SetUserWaypoint=function(p)pin=p end,GetUserWaypoint=function()return pin end,ClearUserWaypoint=function()pin=nil;super=false end,
}
UiMapPoint={CreateFromCoordinates=function(id,a,b)return {uiMapID=id,position=v(a,b)}end}
C_SuperTrack={SetSuperTrackedUserWaypoint=function(s)super=s end,IsSuperTrackingUserWaypoint=function()return super end,
    GetSuperTrackedQuestID=function()return quest end}
function IsInInstance()return inInstance end
function UnitFactionGroup()return "Alliance" end
Enum={UIMapType={Zone=3,Micro=5},FlightPathState={Current=0,Reachable=1,Unreachable=2}}
C_TaxiMap={GetTaxiNodesForMap=function(id)
    if id==10 then return {{name="Enemy Flight",faction=1,position=v(.501,.5)},
        {name="Verified Flight Node",faction=2,position=v(.52,.5)}} end
end}

local noop=function()end
local frames={}
local function frame(kind,name,parent)
    local f={kind=kind,name=name,parent=parent,w=1,h=1,x=0,y=0,show=true,events={},scripts={}}
    function f:SetScript(k,fn)self.scripts[k]=fn end
    function f:RegisterEvent(e)self.events[e]=true end
    function f:SetSize(a,b)self.w,self.h=a,b;if self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self) end end
    function f:SetWidth(a)self.w=a end
    function f:SetHeight(b)self.h=b end
    function f:GetWidth()return self.w end
    function f:GetHeight()return self.h end
    function f:GetCenter()return self.x,self.y end
    function f:SetPoint(...) self.point={...} end
    function f:SetText(t)self.text=t end
    function f:IsShown()return self.show end
    function f:Show()self.show=true end
    function f:Hide()self.show=false;if self.scripts.OnHide then self.scripts.OnHide(self) end end
    function f:SetShown(show)self.show=show end
    function f:SetResizable(yes)self.resize=yes end
    function f:StartMoving()self.moving=true end
    function f:StartSizing()self.sizing=true end
    function f:StopMovingOrSizing()self.moving,self.sizing=false,false end
    function f:CreateFontString()return frame("FontString",nil,self)end
    function f:CreateTexture()return frame("Texture",nil,self)end
    for _,n in ipairs({"SetFont","SetBackdrop","SetBackdropColor","SetBackdropBorderColor","SetTextColor","SetJustifyH",
        "SetTexture","ClearAllPoints","SetVerticalScroll","SetScrollChild","EnableMouseWheel","EnableMouse","SetFrameStrata",
        "SetClampedToScreen","SetMovable","SetResizeBounds","RegisterForDrag","SetWordWrap","SetAllPoints"})do f[n]=noop end
    frames[#frames+1]=f
    return f
end
CreateFrame=frame
UIParent=frame("Frame");UIParent:SetSize(1600,1000)
local function fire(e)
    for _,f in ipairs(frames) do if f.events[e] then f.scripts.OnEvent(f,e) end end
end
local function button(s)
    for _,f in ipairs(frames) do
        if f.kind=="Button" and f.title and f.title.text==s and f:IsShown() then return f end
    end
end
local function click(s)
    local b=assert(button(s),s);b.scripts.OnClick(b)
end

assert(loadfile("NQT/TownServices.lua"))("NQT",AT)
local nearby=AT.FindTownServices("repair")
assert(#nearby==2 and nearby[1].name=="Closer in the same world" and math.abs(nearby[1].distance-40)<1e-7)
assert(AT.FindTownServices("vendor")[1].name=="General provisions")
assert(not AT.FindTownServices("class")[1],"no capital menu outside a city")
assert(AT.FindTownServices("flight")[1].name=="Verified Flight Node")
AT.ToggleTownServices()
local main
for _,f in ipairs(frames) do if f.name=="NQTTownServicesPanel" then main=f end end
assert(main and main:IsShown() and main.resize)
assert(button("Innkeeper") and button("Repair") and button("Food and Drink") and button("General Goods") and button("Vendor") and button("Flight Masters"))
assert(not button("Class Trainer"))
click("Repair")
assert(AT.GetTownServiceWaypoint().name=="Closer in the same world" and pin.uiMapID==11 and super)
assert(loadfile("NQT/Walking.lua"))("NQT",AT)
function AT.GetQuestNavigationID()return 82,"guide" end
assert(AT.GetWalkingNavigationID()==-1,"town pick overrides a previously tracked guide giver")
click("Clear waypoint")
assert(pin==nil and AT.GetTownServiceWaypoint()==nil and AT.GetWalkingNavigationID()==82)
main:SetSize(535,460);main.x,main.y=276,121
click("-");assert(not main.resize and main.h==42)
click("+");assert(main.resize and main.w==535 and main.h==460 and main.x==276 and main.y==121)
assert(AT.db.townServicesWindow.x==276)
map=500;fire("ZONE_CHANGED")
local _,cap=AT.GetTownServiceContext()
assert(cap==1453 and button("Class Trainer") and button("Mage") and button("Stormwind Harbor"))
click("Mage")
assert(button("Stormwind Mage") and not button("Stormwind Rogue") and not AT.GetTownServiceWaypoint())
nativeAllowed=false
click("Stormwind Mage")
assert(AT.GetTownServiceWaypoint().map==1453 and not pin)
fire("USER_WAYPOINT_UPDATED")
assert(AT.GetTownServiceWaypoint(),"an unchanged stock event does not clear an addon-only waypoint")
quest=7;fire("SUPER_TRACKING_CHANGED")
assert(not AT.GetTownServiceWaypoint(),"a new native quest selection overrides an addon-only waypoint")
click("Stormwind Harbor")
assert(not AT.GetTownServiceWaypoint(),"unverified service does not guess")
map=10;fire("ZONE_CHANGED_NEW_AREA")
assert(button("Repair") and not button("Class Trainer"))
click("Flight Masters")
assert(AT.GetTownServiceWaypoint().name=="Verified Flight Node")
inInstance=true;fire("PLAYER_ENTERING_WORLD")
assert(not AT.GetTownServiceWaypoint() and #AT.FindTownServices("flight")==0)
print("PASS Town Services: actual window entry, major-city guard topics, six local options, cross-map nearest, faction/world gates, native and addon waypoints, move/resize/minimize and clear")

