local AT={db={enabled=true},TownServiceData={
    {map=10,id=11,name="Far local shop",role="vendor",x=.81,y=.5,faction=0},
    {map=10,id=12,name="General provisions",role="general",x=.58,y=.5,faction=1},
    {map=10,id=31,name="Local grocer",role="food",x=.59,y=.5,faction=1},
    {map=10,id=13,name="Wrong faction repair",role="repair",x=.51,y=.5,faction=2},
    {map=10,id=14,name="Neighbor repair",role="repair",x=.68,y=.5,faction=1},
    {map=11,id=15,name="Closer in the same world",role="repair",x=.54,y=.5,faction=1},
    {map=40,id=16,name="Unrelated continent",role="repair",x=.51,y=.5,faction=1},
    {map=92,id=200,name="Village Alchemist",role="profession",group="Alchemy",x=.94,y=.94,faction=1},
    {map=92,id=201,name="Village Class Trainer",role="class",group="Rogue",x=.95,y=.94,faction=2},
    {map=40,id=202,name="Other-world Stable Master",role="stable",x=.94,y=.94,faction=1},
    {map=92,id=203,name="Village Reagents",role="reagent",x=.94,y=.96,faction=1,shop=true},
    {map=1453,id=20,name="City Flights",role="flight",x=.6,y=.6,faction=1},
    {map=1453,id=21,name="Stormwind Mage",role="class",group="Mage",x=.56,y=.6,faction=1},
    {map=1453,id=22,name="Stormwind Rogue",role="class",group="Rogue",x=.51,y=.6,faction=1},
    {map=1453,id=141,name="Stormwind Artisan",role="profession",group="Tailoring",x=.53,y=.6,faction=1},
    {map=1453,id=142,name="Stormwind Apothecary",role="profession",group="Alchemy",x=.54,y=.6,faction=1},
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
        if id==501 then return {mapType=5,parentMapID=1444,name="Feathermoon Stronghold"} end
        return {mapType=3,name="Mock "..id}
    end,
    GetPlayerMapPosition=function(m)
        if m==501 then return end
        return v(x,y)
    end,
    GetMapWorldSize=function()return 1000,1000 end,
    GetWorldPosFromMapPos=function(id,p) local a,b=p:GetXY();return (id==40 or id==1444) and 7 or 1,v(a*1000,b*1000) end,
    CanSetUserWaypointOnMap=function()return nativeAllowed end,
    SetUserWaypoint=function(p)pin=p end,GetUserWaypoint=function()return pin end,ClearUserWaypoint=function()pin=nil;super=false end,
}
UiMapPoint={CreateFromCoordinates=function(id,a,b)return {uiMapID=id,position=v(a,b)}end}
C_SuperTrack={SetSuperTrackedUserWaypoint=function(s)super=s end,IsSuperTrackingUserWaypoint=function()return super end,
    GetSuperTrackedQuestID=function()return quest end}
function IsInInstance()return inInstance end
function GetSubZoneText()return map==501 and "Feathermoon Stronghold" or "" end
function GetRealZoneText()return map==501 and "Feralas" or "" end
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
    function f:SetScale(a)self.scale=a end
    function f:GetScale()return self.scale or 1 end
    function f:SetHeight(b)self.h=b end
    function f:GetWidth()return self.w end
    function f:GetHeight()return self.h end
    function f:GetCenter()return self.x,self.y end
    function f:SetPoint(...) self.point={...} end
    function f:SetTexture(t)self.texture=t end
    function f:SetTexCoord(...)self.uv={...}end
    function f:SetText(t)self.text=t end
    function f:IsShown()return self.show end
    function f:Show()self.show=true end
    function f:Hide()self.show=false;if self.scripts.OnHide then self.scripts.OnHide(self) end end
    function f:SetShown(show)self.show=show end
    function f:SetResizable(yes)self.resize=yes end
    function f:SetEnabled(yes)self.enabled=yes end
    function f:SetScrollChild(child)self.scrollChild=child end
    function f:SetVerticalScroll(y)
        assert(self:IsShown() and self.scrollChild:GetHeight()>1,
            "do not scroll the hidden or unlaid-out results pane")
        self.scroll=y
    end
    function f:GetVerticalScrollRange()return self.range end
    function f:GetVerticalScroll()return self.scroll or 0 end
    function f:SetDesaturated(yes)self.desaturated=yes end
    function f:SetAlpha(a)self.alpha=a end
    function f:SetBackdropColor(r,g,b,a)self.background={r,g,b,a} end
    function f:SetTextColor(...) self.color={...} end
    function f:StartMoving()self.moving=true end
    function f:StartSizing()self.sizing=true end
    function f:StopMovingOrSizing()self.moving,self.sizing=false,false end
    function f:CreateFontString()return frame("FontString",nil,self)end
    function f:CreateTexture()return frame("Texture",nil,self)end
    for _,n in ipairs({"SetFont","SetBackdrop","SetBackdropBorderColor","SetJustifyH",
        "ClearAllPoints","EnableMouseWheel","EnableMouse","SetFrameStrata",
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
        if f.kind=="Button" and f.title and f.title.text==s then
            local p=f
            while p and p:IsShown() do p=p.parent end
            if not p then return f end
        end
    end
end
local function click(s)
    local b=assert(button(s),s);b.scripts.OnClick(b)
end
local function unavailable(prefix)
    for n=1,60 do
        local b=button(("%s unavailable (%d)"):format(prefix,n))
        if b then return b end
    end
end
local function toggleUnavailable(prefix)
    local b=assert(unavailable(prefix));b.scripts.OnClick(b)
end

local verified={}
assert(loadfile("NQT/ForeverTownPins.lua"))("NQT",verified)
for _,r in ipairs(verified.TownServiceData) do
    if r.id==7736 or r.id==7942 or r.id==10293 or r.city==1457 then table.insert(AT.TownServiceData,r) end
end
AT.TownClassicGuardMenu=verified.TownClassicGuardMenu
AT.LevelGuideNPCServices={[1457]={{6,1,.5900,.4605,"Cylania"},{6,1,.5556,.8959,"아나디야"}}}
AT.TownServiceClassicReference={
    {map=10,id=101,name="Historical inn",role="innkeeper",x=.55,y=.5,faction=0},
    {map=10,id=102,name="Historical repair",role="repair",x=.51,y=.5,faction=0},
    {map=10,id=103,name="Historical enemy inn",role="innkeeper",x=.505,y=.5,faction=2},
    {map=10,id=104,name="Historical remote inn",role="innkeeper",x=.96,y=.96,faction=0},
    {map=11,id=105,name="Historical other zone inn",role="innkeeper",x=.51,y=.5,faction=0},
    {map=1444,id=106,name="Historical parent flight",role="flight",x=.51,y=.5,faction=1},
}
AT.db.townServicesWindow={w=492,h=454,x=207,y=100}
assert(loadfile("NQT/Core.lua"))("NQT",AT)
assert(loadfile("NQT/TownServices.lua"))("NQT",AT)
local nearby=AT.FindTownServices("repair")
local classicInns=AT.FindTownServices("innkeeper")
assert(#classicInns==1 and classicInns[1].id==101 and classicInns[1].classicReference,
    "references must be nearby, same zone, faction-safe, and labeled")
assert(nearby[1] and not nearby[1].classicReference,"verified service beats a closer Classic location")
map=501
assert(AT.FindTownServices("flight")[1].classicReference,"native player point on parent chart permits matching reference")
map=10
assert(#nearby==3 and nearby[1].name=="Closer in the same world" and math.abs(nearby[1].distance-40)<1e-7
    and nearby[3].classicReference,"current results keep their rank; distinct historical references remain available")
assert(AT.FindTownServices("vendor")[1].name=="General provisions")
assert(not AT.FindTownServices("class")[1],"no capital menu outside a city")
assert(AT.FindTownServices("flight")[1].name=="Verified Flight Node")
AT.ToggleTownServices()
local main
for _,f in ipairs(frames) do if f.name=="NQTTownServicesPanel" then main=f end end
assert(main and main:IsShown() and main.resize and main.w==226 and main.h==286,
    "old two-column window size migrates but keeps its location")
assert(main.point[1]=="TOPRIGHT" and main.point[4]==320 and main.point[5]==243)
assert(button("General Goods").ico.texture=="Interface\\Icons\\INV_Crate_01","uses existing crate art")
assert(button("Innkeeper") and button("Repair") and button("Food and Drink") and button("General Goods") and button("Vendor") and button("Flight Masters"))
assert(button("Flight Masters").ico.texture=="Interface\\Minimap\\Tracking\\FlightMaster"
    and button("Flight Masters").ico.uv[1]==0 and button("Flight Masters").ico.w>button("General Goods").ico.w)
local function header(text)
    for _,f in ipairs(frames) do if f.kind=="FontString" and f.text==text then return f end end
end
assert(header("Nearby Services") and button("Innkeeper").enabled)
assert(button("Repair").enabled and not button("Repair").ico.desaturated)
assert(not button("Class Trainers"))
click("Repair")
assert(not AT.GetTownServiceWaypoint() and not pin and not super,"browsing never creates a waypoint")
local pane=button("Closer in the same world").parent.parent
assert(pane.scroll==0)
pane.scripts.OnMouseWheel(pane,-1) -- native range briefly unavailable after layout
assert(pane.scroll==0)
pane.range=100
pane.scripts.OnMouseWheel(pane,-1)
assert(pane.scroll==65)
local nearestButton=assert(button("Closer in the same world"))
local fartherButton=assert(button("Neighbor repair"))
assert(nearestButton.distance.text=="40 yd" and fartherButton.distance.text=="180 yd"
    and nearestButton.point[3]>fartherButton.point[3],"results show actual yards in nearest-first order")
local manualPin=UiMapPoint.CreateFromCoordinates(10,.52,.53)
pin,super=manualPin,true
click("Vendor")
assert(pin==manualPin and super and not AT.GetTownServiceWaypoint(),"browsing preserves a manually placed pin")
click("Repair")
assert(pin==manualPin and super and not AT.GetTownServiceWaypoint())
click("Closer in the same world")
assert(AT.GetTownServiceWaypoint().name=="Closer in the same world" and pin.uiMapID==11 and super)
click("Innkeeper")
assert(AT.GetTownServiceWaypoint().name=="Closer in the same world" and pin.uiMapID==11,
    "opening historical results must not change the route")
assert(button("Historical inn").detail.text:find("Classic location:",1,true)==1)
click("Historical inn")
assert(AT.GetTownServiceWaypoint().name=="Historical inn" and pin.uiMapID==10,
    "an explicit click sets the labeled historical waypoint")
assert(loadfile("NQT/Walking.lua"))("NQT",AT)
function AT.GetQuestNavigationID()return 82,"guide" end
assert(AT.GetWalkingNavigationID()==-1,"town pick overrides a previously tracked guide giver")
local clearControl=assert(button("Clear waypoint"))
assert(clearControl.parent==main and clearControl.point[2]==button("-") and clearControl.point[3]=="LEFT",
    "clear pin icon sits just left of minimize in the window header")
click("-")
assert(button("Clear waypoint") and button("+"),"the clear icon stays available while minimized")
click("+")
click("Clear waypoint")
assert(not button("Clear waypoint"))
assert(pin==nil and AT.GetTownServiceWaypoint()==nil and AT.GetWalkingNavigationID()==82)
click("Back");assert(main.w==226 and not button("Back"))
main:SetSize(270,395)
click("-");assert(not main.resize and main.h==42)
local function dragTo(x,y)
    main.x,main.y=x,y
    for _,f in ipairs(frames) do
        if f.parent==main and f.scripts.OnDragStop and f.kind=="Frame" then f.scripts.OnDragStop() end
    end
end
dragTo(276,121)
local remembered=AT.db.townServicesWindow
assert(remembered.right==411 and remembered.top==142)
click("+");assert(main.resize and main.w==270 and main.h==395)
-- An expanded drag or screen clamp must not overwrite the minimized anchor.
dragTo(133,-36)
local expandedRight,expandedTop=remembered.fullRight,remembered.fullTop
assert(expandedRight==268 and expandedTop==-36+main.h/2)
click("-");assert(main.point[4]==411 and main.point[5]==142)
click("+");assert(main.point[4]==expandedRight and main.point[5]==expandedTop)
assert(remembered.right==411 and remembered.top==142)
AT.db.townServicesDock=true
dragTo(-656,50)
assert(remembered.fullDock=="LEFT" and main.point[4]==-800+main.w)
click("-");dragTo(651,45)
assert(remembered.dock=="RIGHT" and main.point[4]==800)
dragTo(800-main.w/2-9,500-main.h/2-13)
assert(remembered.dock=="TOPRIGHT" and main.point[4]==800 and main.point[5]==500)
click("+");assert(main.point[4]==-800+main.w and remembered.fullDock=="LEFT")
dragTo(-800+main.w/2+11,-500+main.h/2+18)
assert(remembered.fullDock=="BOTTOMLEFT" and main.point[4]==-800+main.w and main.point[5]==-500+main.h)
click("-");assert(main.point[4]==800 and main.point[5]==500)
dragTo(-800+main.w/2+2,500-main.h/2-20)
assert(remembered.dock=="TOPLEFT" and main.point[4]==-800+main.w and main.point[5]==500)
dragTo(800-main.w/2-7,-500+main.h/2+15)
assert(remembered.dock=="BOTTOMRIGHT" and main.point[4]==800 and main.point[5]==-500+main.h)
click("+");assert(main.point[4]==-800+main.w and main.point[5]==-500+main.h)
AT.db.townServicesDock=false
dragTo(220,160)
assert(remembered.fullDock==nil and main.point[4]==220+main.w/2)
map=500;fire("ZONE_CHANGED")
local _,cap=AT.GetTownServiceContext()
assert(cap==1453 and header("Stormwind City") and button("Class Trainers") and not button("Mage") and not button("Rogue") and not button("Stormwind Harbor"))
assert(unavailable("Show"),"unavailable services start hidden")
toggleUnavailable("Show")
assert(not button("Stormwind Harbor").enabled,"unresolved capital guard choices remain grey and disabled")
click("Class Trainers")
assert(button("Stormwind Mage") and button("Back") and button("Class Trainers") and button("Stormwind Rogue") and not AT.GetTownServiceWaypoint())
assert(main.w>350 and button("Stormwind Mage").parent~=button("Class Trainers").parent,"results expand alongside the categories")
assert(button("Stormwind Mage").detail.text:find("|cff69ccf0Mage|r Trainer",1,true))
assert(button("Stormwind Rogue").detail.text:find("|cffffff69Rogue|r Trainer",1,true)
    or button("Stormwind Rogue").detail.text:find("|cfffff569Rogue|r Trainer",1,true))
RAID_CLASS_COLORS={ROGUE={r=1,g=.96,b=.41}}
fire("ZONE_CHANGED_INDOORS")
assert(button("Stormwind Rogue").detail.text:find("|cfffff569Rogue|r Trainer",1,true))
RAID_CLASS_COLORS=nil
nativeAllowed=false
click("Stormwind Mage")
assert(AT.GetTownServiceWaypoint().map==1453 and not pin)
fire("USER_WAYPOINT_UPDATED")
assert(AT.GetTownServiceWaypoint(),"an unchanged stock event does not clear an addon-only waypoint")
quest=7;fire("SUPER_TRACKING_CHANGED")
assert(AT.GetTownServiceWaypoint() and AT.GetWalkingNavigationID()==-1,"a native quest selection cannot replace an active addon waypoint")
click("Clear waypoint")
assert(not AT.GetTownServiceWaypoint())
click("Back")
assert(button("Class Trainers") and not button("Stormwind Mage") and main.w==270,"hide results and return to the saved narrow width")
assert(button("Profession Trainers") and not button("Alchemy") and not button("Tailoring"))
click("Profession Trainers")
assert(button("Stormwind Artisan").detail.text:find("Tailoring",1,true))
assert(button("Stormwind Apothecary").detail.text:find("Alchemy",1,true))
assert(not button("Stormwind Mage") and not AT.GetTownServiceWaypoint())
click("Back")
click("Stormwind Harbor")
assert(not AT.GetTownServiceWaypoint(),"unverified service does not guess")
map=10;fire("ZONE_CHANGED_NEW_AREA")
assert(button("Repair") and not button("Class Trainers"))
click("Flight Masters")
assert(button("Verified Flight Node") and not AT.GetTownServiceWaypoint(),"even one result requires an NPC click")
click("Verified Flight Node")
assert(AT.GetTownServiceWaypoint().name=="Verified Flight Node")
map,x,y,nativeAllowed=501,.307,.434,true
fire("ZONE_CHANGED_INDOORS")
local live=AT.FindTownServices("general")
assert(header("Feathermoon Stronghold") and button("General Goods").enabled and button("Innkeeper").enabled)
assert(live[1] and live[1].name=="Faralorn" and live[1].map==1444 and live[1].distance<1,
    "Feathermoon submap with no position recovers the native Feralas chart and exact General Supplies destination")
click("General Goods")
assert(AT.GetTownServiceWaypoint().name=="Verified Flight Node" and button("Faralorn") and main.w>350)
click("Faralorn")
assert(AT.GetTownServiceWaypoint().name=="Faralorn")
click("Innkeeper")
assert(AT.GetTownServiceWaypoint().name=="Faralorn")
click("Innkeeper Shyria")
assert(AT.GetTownServiceWaypoint().name=="Innkeeper Shyria" and pin.uiMapID==1444)
assert(button("Vendor") and button("Innkeeper Shyria") and main.w>350)
inInstance=true;fire("PLAYER_ENTERING_WORLD")
assert(not AT.GetTownServiceWaypoint() and #AT.FindTownServices("flight")==0)
inInstance=false
click("X");assert(not main:IsShown())
AT.db.townServicesAlwaysShow=true
AT.ResetTownServicesPosition()
assert(AT.db.townServicesWindow.right==nil and main.point[4]==413 and main.point[5]==169)
AT.db.townServicesOpacity=0
AT.db.townServicesScale=120
AT.RefreshTownServicesWindow()
assert(main:IsShown() and not button("X") and button("-") and main.background[4]==0 and main.scale==1.2)
click("-")
AT.RefreshTownServicesWindow()
assert(main.h==42 and button("+") and not button("X"),"appearance refresh does not unminimize")
AT.RefreshTownServicesWindow()
assert(main.h==42)
AT.db.townServicesAlwaysShow=false
AT.RefreshTownServicesWindow()
assert(button("X") and button("+") and AT.db.townServicesWindow.min)
click("X");assert(not main:IsShown())
print("PASS Town Services: actual window entry, major-city guard topics, six local options, cross-map nearest, faction/world gates, native and addon waypoints, move/resize/minimize and clear")


do
    local timers={}
    C_Timer={After=function(delay,fn) assert(delay==.5);timers[#timers+1]=fn end}
    local function tick()
        local f=assert(table.remove(timers,1),"arrival timer was not armed")
        f()
    end
    local goal={map=10,x=.54,y=.5,name="Town waypoint"}
    local original={map=10,x=.69,y=.5,name="Previous service"}
    map,x,y,nativeAllowed=10,.5,.5,true
    assert(not main:IsShown() and AT.TrackTownService(goal) and pin)
    local getter=C_Map.GetUserWaypoint
    C_Map.HasUserWaypoint=function()return pin~=nil end
    C_Map.GetUserWaypoint=function()return nil end
    fire("USER_WAYPOINT_UPDATED")
    assert(AT.GetSelectedUserWaypoint().name==goal.name,"use exact chosen service coordinates when Blizzard reports a pin but hides its position")
    C_Map.GetUserWaypoint=getter
    C_Map.HasUserWaypoint=nil
    tick()
    assert(AT.GetTownServiceWaypoint(),"do not clear outside the arrival radius")
    x=.534
    tick();tick()
    assert(pin and AT.GetTownServiceWaypoint(),"no route data at six yards is not arrival")
    function AT.GetQuestRouteStatus()return "planning" end
    tick();tick()
    assert(pin and AT.GetTownServiceWaypoint(),"a planning route at six yards is not arrival")
    AT.GetQuestRouteStatus=nil
    function AT.GetWaypointWalkingDistance()return math.huge end
    tick();tick()
    assert(pin and AT.GetTownServiceWaypoint(),"an infinite walking remainder is a known blocker")
    function AT.GetWaypointWalkingDistance()return 110 end
    tick();tick()
    assert(pin and AT.GetTownServiceWaypoint(),"a verified detour prevents across-wall arrival")
    function AT.GetWaypointWalkingDistance()return 3 end
    function IsFlying()return true end
    tick();tick()
    assert(pin,"passing above a waypoint is not arrival")
    IsFlying=nil
    tick()
    assert(pin and AT.GetTownServiceWaypoint(),"require stable arrival")
    tick()
    assert(pin==nil and not AT.GetTownServiceWaypoint() and #timers==0,
        "only the owned pin clears at arrival, even with the panel hidden")
    assert(AT.GetWalkingNavigationID()==82,"quest navigation resumes")
    AT.GetWaypointWalkingDistance=nil

    x=.54
    pin=UiMapPoint.CreateFromCoordinates(10,.54,.5)
    AT.TrackTownService(goal);tick();tick()
    assert(pin and not AT.GetTownServiceWaypoint(),"an existing same-place manual pin is not owned")
    pin=nil
    AT.TrackTownService(goal)
    local manual=UiMapPoint.CreateFromCoordinates(10,.8,.5)
    pin=manual
    tick();tick()
    assert(pin==manual and not AT.GetTownServiceWaypoint(),"replacement manual pin survives even before native event arrives")

    nativeAllowed=false;pin=manual
    AT.TrackTownService(original)
    AT.TrackTownService(goal)
    tick()
    assert(AT.GetTownServiceWaypoint().name=="Town waypoint","superseded polling may not alter the newer destination")
    tick();tick()
    assert(pin==manual and not AT.GetTownServiceWaypoint(),"addon-only waypoint clears, manual stock pin remains")

    nativeAllowed=true
    local remote={map=40,x=.54,y=.5,name="Different world"}
    AT.TrackTownService(remote);tick();tick()
    assert(AT.GetTownServiceWaypoint(),"matching map fractions on another continent do not count as arrival")
    AT.UntrackTownService(true);tick()
    assert(#timers==0)
    print("PASS Nearby Services auto-clears only its own waypoint after stable arrival, while hidden, without clearing manual pins or skipping a detour")
end


do
    local ghost={map=10,x=.62,y=.5,name="Dormant service pin"}
    AT.char={}
    map,x,y,nativeAllowed=10,.5,.5,true
    assert(AT.TrackTownService(ghost))
    assert(pin and AT.char.townServicePin and AT.char.townServicePin.x==ghost.x)
    AT.UntrackTownService(false)
    assert(pin and not AT.GetTownServiceWaypoint(),"the owned stock pin can remain when the user tracks a quest")
    if not main:IsShown() then AT.ToggleTownServices() end
    assert(button("Clear waypoint"))
    click("Clear waypoint")
    assert(not pin and not AT.char.townServicePin and not button("Clear waypoint"),"header clear removes dormant service pins too")
    pin=UiMapPoint.CreateFromCoordinates(10,.7,.5)
    AT.char.townServicePin={map=10,x=.62,y=.5}
    AT.RefreshTownServicesWindow()
    assert(pin and not AT.char.townServicePin and button("Clear waypoint"),"a changed manual pin is not owned but can be cleared explicitly")
    click("Clear waypoint")
    assert(not pin and not button("Clear waypoint"),"explicit clear includes manual pins")
    print("PASS header clear removes active and retained service pins and explicitly selected manual pins")
end


do
    map,x,y,nativeAllowed=501,.308,.431,true
    fire("ZONE_CHANGED_NEW_AREA")
    local repair=AT.FindTownServices("repair")
    assert(repair[1] and repair[1].name=="Dulciea Frostmoon" and repair[1].distance<1,
        "current Feathermoon repair point is present before opening a merchant")
    local openRepair=false
    function UnitGUID(unit)if unit=="npc" then return "Creature-0-0-0-0-209810-00000001" end end
    function UnitName(unit)if unit=="npc" then return "Unlisted cloth merchant" end end
    function UnitCanAttack()return false end
    C_MerchantFrame={CanMerchantRepair=function()return openRepair end}
    x=.305
    fire("MERCHANT_SHOW")
    assert(#AT.FindTownServices("repair")==1 or AT.FindTownServices("repair")[1].name~="Unlisted cloth merchant")
    openRepair=true
    fire("MERCHANT_UPDATE")
    local seen=AT.FindTownServices("repair")
    assert(seen[1].name=="Unlisted cloth merchant" and seen[1].distance==0 and not seen[1].classicReference,
        "native repair confirmation upgrades the directory and orders the nearby merchant first")
    fire("MERCHANT_CLOSED")
    UnitGUID,UnitName,UnitCanAttack,C_MerchantFrame=nil,nil,nil,nil

    if button("+") then click("+") end
    AT.db.townServicesWindow.h=nil
    for i=1,24 do
        AT.TownGuardMenu[1453][#AT.TownGuardMenu[1453]+1]={role="transit",label="Guard topic "..i,group="other "..i}
    end
    map=500;fire("ZONE_CHANGED_NEW_AREA")
    assert(main.h<800 and unavailable("Show"),"hidden unavailable services do not consume panel height")
    toggleUnavailable("Show")
    assert(main.h>800 and main.h<1000,"town list should auto-fit a tall category set within the screen")
    map=10;fire("ZONE_CHANGED_NEW_AREA")
    assert(main.h==286,"a shorter area returns to compact height")
    print("PASS repair discovery including delayed merchant API, right-aligned nearest-first distances, and auto-fit by city size")
end

do
    map,x,y=1457,.60,.45
    fire("ZONE_CHANGED_NEW_AREA")
    assert(header("Darnassus") and header("Classic guard topics"))
    assert(button("The Inn") and button("Stable Master") and button("Weapon Master"))
    assert(not button("Druid") and not button("Alchemy"),"trainer subclasses never become category buttons")
    toggleUnavailable("Show")
    assert(not button("Zeppelin") and not button("Deeprun Tram") and not button("Transportation"),
        "unrelated transit options never enter the Darnassus directory")
    local seen={}
    for _,r in ipairs(AT.FindTownServices("vendor")) do seen[r.name]=(seen[r.name] or 0)+1 end
    assert(seen.Cylania==1 and seen.Anadyia==1 and seen.Vinasia==1 and seen.Andrus==1 and not seen["아나디야"],
        "duplicate legacy map pins and mixed locales cannot leak into Darnassus results")
    print("PASS Darnassus Classic topics, current role sightings, and canonical name/identity")
end


do
    map,x,y=92,.50,.50
    if not main:IsShown() then AT.ToggleTownServices() end
    fire("ZONE_CHANGED_NEW_AREA")
    assert(not button("Profession Trainers"),"no trainer category on the far side of the same zone")
    x,y=.9,.9
    main.scripts.OnUpdate(main,1.5)
    assert(button("Profession Trainers") and button("Reagents"),"walking in range shows local specialties")
    assert(not button("Class Trainers") and not button("Stable Masters"),"no foreign-faction or other-world categories")
    if unavailable("Show") then toggleUnavailable("Show") end
    assert(not button("Class Trainers"),"irrelevant specialties stay absent even when unavailable rows are shown")
    click("Profession Trainers")
    assert(button("Village Alchemist") and not AT.GetTownServiceWaypoint(),"the category opens NPC choices without automatically picking a pin")
    click("Village Alchemist");assert(AT.GetTownServiceWaypoint().name=="Village Alchemist")
    x,y=.5,.5
    main.scripts.OnUpdate(main,1.5)
    assert(not button("Profession Trainers") and not button("Village Alchemist") and AT.GetTownServiceWaypoint(),
        "the nearby list updates with movement without clearing a waypoint the user already chose")
    print("PASS local categories and results follow movement, faction, and world without replacing manual navigation")
end

do
    map,x,y=10,.5,.5
    AT.UntrackTownService(true)
    fire("ZONE_CHANGED_NEW_AREA")
    assert(not button("Class Trainers"),"ordinary local mode stays local")
    local oldWorld=C_Map.GetWorldPosFromMapPos
    local thisContinent={[10]=true,[11]=true,[1453]=true,[1454]=true}
    C_Map.GetWorldPosFromMapPos=function(m,p)
        local a,b=p:GetXY()
        return thisContinent[m] and 1 or 7,v(a*1000,b*1000)
    end
    local repair=assert(AT.FindClosestTownService("repair"))
    assert(repair.map==11 and repair.id==15 and math.abs(repair.distance-40)<.001,
        "compare world yards across map boundaries and reject closer enemy or other-continent NPCs")
    assert(not AT.FindClosestTownService("stable"),"only compare locations on the current continent")
    inInstance=true;assert(not AT.FindClosestTownService("class"));inInstance=false
    click("Search All")
    assert(button("Show Nearby") and button("Class Trainers").enabled and button("Stable Masters").enabled)
    click("Stable Masters")
    assert(header("No verified match on this continent.") and not AT.GetTownServiceWaypoint())
    click("Class Trainers")
    assert(button("Stormwind Rogue") and not button("Stormwind Mage") and not button("Orgrimmar Mage"))
    assert(button("Stormwind Rogue").detail.text:find("Mock 1453",1,true) and not AT.GetTownServiceWaypoint())
    x,y=.56,.6
    click("Class Trainers")
    assert(button("Stormwind Mage") and not button("Stormwind Rogue"),"reclick uses live player position")
    click("Stormwind Mage")
    assert(AT.GetTownServiceWaypoint().name=="Stormwind Mage" and pin.uiMapID==1453)
    click("Show Nearby")
    assert(button("Search All") and not button("Class Trainers") and AT.GetTownServiceWaypoint())
    click("Clear waypoint")
    C_Map.GetWorldPosFromMapPos=oldWorld
    print("PASS Service Search lists all categories, finds one cross-zone nearest, refreshes on click, and routes only after NPC selection")
end

do
    -- Exercise the real panel with the bundled Feralas corpus, beyond
    -- Feathermoon, and with position data missing and then recovering.
    local data={db={enabled=true,townServicesScale=150,townServicesDock=true}}
    assert(loadfile("NQT/ForeverTownPins.lua"))("NQT",data)
    assert(loadfile("NQT/NQTDB.lua"))("NQT",data)
    assert(loadfile("NQT/QuestMobData.lua"))("NQT",data)
    assert(loadfile("NQT/TownServices.lua"))("NQT",data)
    local realPos,realInfo=C_Map.GetPlayerMapPosition,C_Map.GetMapInfo
    C_Map.GetMapInfo=function(m) if m==1444 then return {mapType=3,name="Feralas"} end return realInfo(m) end
    local unreadable=false
    C_Map.GetPlayerMapPosition=function(m) if not unreadable then return realPos(m) end end
    pin,super,map,x,y=nil,false,1444,.50,.55
    local firstFrame=#frames
    data.ToggleTownServices()
    local feralas
    for i=firstFrame+1,#frames do if frames[i].name=="NQTTownServicesPanel" then feralas=frames[i] end end
    assert(feralas and feralas:IsShown())
    local function inPanel(name)
        for i=firstFrame+1,#frames do
            local f=frames[i]
            if f.kind=="Button" and f.title and f.title.text==name then
                local p=f
                while p and p:IsShown() do if p==feralas then return f end;p=p.parent end
            end
        end
    end
    local browsed=0
    for _,p in ipairs({{.50,.55},{.62,.52},{.72,.46}}) do
        x,y=p[1],p[2]
        feralas.scripts.OnUpdate(feralas,1.3)
        for _,cat in ipairs({"Innkeeper","Repair","Food and Drink","General Goods","Vendor","Flight Masters"}) do
            local b=inPanel(cat)
            if b and b.enabled then
                b.scripts.OnClick(b)
                assert(not pin and not data.GetTownServiceWaypoint(),"Feralas browsing must never set a pin")
                browsed=browsed+1
            end
        end
    end
    assert(browsed>=3)
    local old=inPanel("Repair") or inPanel("Vendor")
    assert(old and old.enabled)
    unreadable=true
    old.scripts.OnClick(old)
    assert(not pin and not data.GetTownServiceWaypoint())
    assert(not inPanel("Repair") and not inPanel("Vendor"))
    feralas.scripts.OnUpdate(feralas,1.3)
    unreadable=false
    feralas.scripts.OnUpdate(feralas,1.3)
    assert(inPanel("Repair") or inPanel("Vendor"),"nearby categories recover when map data returns")
    print("PASS bundled Feralas categories, no pin during browsing, and unavailable position recovery")
end

do
    local data={db={enabled=true}}
    assert(loadfile("NQT/ForeverTownPins.lua"))("NQT",data)
    assert(loadfile("NQT/NQTDB.lua"))("NQT",data)
    assert(loadfile("NQT/QuestMobData.lua"))("NQT",data)
    assert(loadfile("NQT/TownServices.lua"))("NQT",data)
    local faction="Alliance"
    function UnitFactionGroup() return faction end
    map,x,y=1426,.29,.68
    local function count(rows,id)
        local n=0
        for _,r in ipairs(rows) do
            if r.id==id then
                assert(r.map==1426 and r.distance and r.distance<25)
                n=n+1
            end
        end
        return n
    end
    local vendors=data.FindTownServices("vendor")
    for spec,id in pairs({Skinning=267336,Mining=267337,Herbalism=267338}) do
        local list=data.FindTownServices("profession",spec)
        assert(count(list,id)==1,"missing or duplicated "..spec)
        for _,r in ipairs(list) do
            assert(r.id<267336 or r.id>267338 or r.id==id,"wrong specialty")
        end
    end
    assert(count(vendors,267336)==1 and count(vendors,267337)==1 and count(vendors,267338)==0)
    faction="Horde"
    assert(count(data.FindTownServices("profession"),267336)==0 and count(data.FindTownServices("vendor"),267337)==0)
    faction="Alliance"
    x,y=.99,.05
    assert(count(data.FindTownServices("profession"),267338)==0,"local trainer category respects distance")
    print("PASS Coldridge Valley specialty, dual services, distance and faction")
end

AT.db.enabled=true
AT.db.townServicesAlwaysShow=true
AT.UpdateTownServicesVisibility()
assert(main:IsShown(),"enabling Nearby Services in settings opens it")
AT.db.townServicesAlwaysShow=false
AT.UpdateTownServicesVisibility()
assert(not main:IsShown(),"turning the setting off hides the panel immediately")
print("PASS Settings opens and hides Nearby Services without the toolbar")
