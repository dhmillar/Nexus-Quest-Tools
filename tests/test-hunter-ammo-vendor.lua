local at={db={enabled=true,hunterAmmoVendorEnabled=false,hunterAmmoVendorThreshold=350}}
local frames, scans, pins, time, stock, units={},0,{},0,{},{}
local combat, merchant, inInstance=false,false,false
local class="HUNTER"
local head
local ammo={itemID=2512,count=350,kind="arrow",name="Rough Arrow",icon=123}
local function widget(parent)
    local w={shown=true,scripts={},attr={},children={},events={}}
    if parent and parent.children then parent.children[#parent.children+1]=w end
    for _,name in ipairs({"SetSize","SetWidth","SetPoint","SetFrameStrata","SetClampedToScreen","SetBackdrop",
        "SetBackdropColor","SetBackdropBorderColor","SetJustifyH","SetWordWrap","RegisterForClicks",
        "SetFrameRef"}) do w[name]=function() end end
    function w:ClearAllPoints() self.point=nil end
    function w:SetPoint(...) self.point={...} end
    function w:IsShown() return self.shown end
    function w:UnregisterEvent(e) self.events[e]=nil end
    function w:CreateTexture() return widget(self) end
    function w:CreateFontString() return widget(self) end
    function w:SetTexture(v) self.texture=v end
    function w:SetText(v) self.text=v end
    function w:SetScript(k,fn) self.scripts[k]=fn end
    function w:SetAttribute(k,v) self.attr[k]=v end
    function w:RegisterEvent(e) self.events[e]=true end
    function w:Hide() self.shown=false end
    function w:Show() self.shown=true end
    return w
end
UIParent={GetWidth=function() return 1000 end,GetHeight=function() return 700 end,
 GetEffectiveScale=function() return 1 end}
function CreateFrame(kind,_,parent)
    local w=widget(parent)
    frames[#frames+1]=w
    return w
end
function RegisterStateDriver() end
function UnitClass() return class, class end
function UnitCanAttack(_,unit) return not not (units[unit] and units[unit].attack) end
function UnitIsPlayer(unit) return not not (units[unit] and units[unit].player) end
function UnitIsDeadOrGhost(unit) return not not (units[unit] and units[unit].dead) end
function UnitGUID(unit) return units[unit] and units[unit].guid end
function CheckInteractDistance(unit) return not not (units[unit] and units[unit].near) end
function InCombatLockdown() return combat end
function IsInInstance() return inInstance end
function SecureCmdOptionParse(command) return "yes",command:match("^%[@([%w]+),") end
function GetTime() return time end
function GetMerchantNumItems() return #stock end
function GetMerchantItemID(i) return stock[i] end
function GetItemInfoInstant(id)
    if id==2512 then return id,nil,nil,nil,nil,6,2 end
    if id==2516 then return id,nil,nil,nil,nil,6,3 end
    if id==17056 then return id,nil,nil,nil,nil,7,0 end
end
MerchantFrame={IsShown=function() return merchant end}
C_NamePlate={GetNamePlateForUnit=function(token) if token=="player" then return head end end,GetNamePlates=function()
    return {{GetUnit=function()return "nameplate9" end},{unitToken="nameplate8"}}
end}
at.HunterAmmo={GetState=function() return ammo end}
local function row(id,name,distance,role,group)
    return {id=id,name=name,role=role,group=group,distance=distance,map=1455,x=id/1000,y=.5}
end
local far=row(3,"Far Ammunition",103,"ammunition")
local generic=row(4,"Generic Ammunition",20,"ammunition")
local gunsmith=row(5,"Guns Only",6,"ammunition","Gunsmith")
local exact=row(6,"Confirmed Arrows",28,"vendor")
at.HunterAmmoVendorStock={[6]={[2512]=true,arrow=true}}
local ammoRows={far,gunsmith,generic}
local vendorRows={exact}
at.FindTownServices=function(role)
    scans=scans+1
    assert(role=="ammunition" or role=="vendor")
    return role=="ammunition" and ammoRows or vendorRows
end
at.TrackTownService=function(r) pins[#pins+1]=r;return true end
at.GetPrimaryMarker=function() return 4 end
assert(loadfile("NQT/HunterAmmoVendor.lua"))("NQT",at)
at.InitHunterAmmoVendor()
local events,alert,pin,no=unpack(frames)
local function tick(event)
    time=time+2
    if event then events.scripts.OnEvent(events,event)
    elseif events.scripts.OnUpdate then events.scripts.OnUpdate(events,2) end
end
local function guid(id,spawn)
    return "Creature-0-0-0-0-"..id.."-"..(spawn or "1")
end
local function click()
    pin.scripts.PreClick(pin,"LeftButton",false)
    local commands=pin.attr.macrotext1
    pin.scripts.PostClick(pin,"LeftButton",false)
    assert(pin.attr.type1==nil and pin.attr.macrotext1==nil)
    return commands
end
assert(not alert.shown and not events.scripts.OnUpdate and scans==0)
at.db.hunterAmmoVendorEnabled=true
at.RefreshHunterAmmoVendor()
assert(alert.shown and alert.body.text:find("Confirmed Arrows",1,true) and alert.icon.texture==123)
assert(events.events.NAME_PLATE_UNIT_ADDED,"nearby alert listens only while feature is enabled")
assert(#pins==0,"must never pin during detection")
units.target={guid=guid(5),near=true}
units.nameplate9={guid=guid(6),near=true}
assert(click()=="/tm [@nameplate9,exists,nodead,nocombat] !4\n/ping [@nameplate9,exists,nodead,nocombat] Assist")
assert(#pins==1 and pins[1]==exact)
vendorRows={}
tick()
assert(alert.shown and alert.body.text:find("exact stock not verified",1,true))
no.scripts.OnClick()
tick()
assert(not alert.shown and #pins==1,"Not now should suppress the same nearby shop and mismatched gunsmith")
generic.distance=110
tick()
generic.distance=20
tick()
assert(alert.shown and alert.body.text:find("Generic Ammunition",1,true))
units.target={guid=guid(4),near=true}
units.nameplate9={guid=guid(4,"2"),near=true}
assert(click()==nil,"multiple live copies must not be marked/pinged")
assert(#pins==2 and pins[2]==generic)
ammo.count=351;tick("BAG_UPDATE_DELAYED");assert(not alert.shown)
ammo.count=350;tick()
assert(alert.shown)
generic.distance=110
assert(click()==nil and #pins==2,"leaving before clicking invalidates the pin")
ammoRows={gunsmith};vendorRows={exact}
units.npc={guid=guid(6),near=true}
merchant=true;stock={2516,17056}
tick("MERCHANT_SHOW");assert(not alert.shown)
merchant=false;tick("MERCHANT_CLOSED")
assert(not alert.shown,"complete observed contrary stock overrides a seeded match")
merchant=true;stock={2512,17056}
tick("MERCHANT_SHOW")
merchant=false;tick("MERCHANT_CLOSED")
assert(alert.shown)
combat=true
assert(click()==nil and #pins==2,"combat lock cannot pin or act from a stale button")
combat=false;inInstance=true
tick("PLAYER_REGEN_ENABLED");assert(not alert.shown)
inInstance=false
class="WARRIOR";at.RefreshHunterAmmoVendor()
assert(not alert.shown and not events.scripts.OnUpdate)
-- A vendor tagged "Ammo" in bundled Town Services (Fizzix Boomshot).
-- No target/nameplate for this NPC, no merchant open, and no stock observation.
class="HUNTER"
ammo={itemID=2516,count=350,kind="bullet",name="Light Shot",icon=456}
ammoRows={}; local nearby=row(260566,"Fizzix Boomshot",115,"vendor","Ammo")
nearby.map,nearby.x,nearby.y=2548,.786,.5363; vendorRows={nearby}; units.npc=nil; merchant=false
at.RefreshHunterAmmoVendor()
assert(not alert.shown,"out of range")
nearby.distance=65
head={IsVisible=function() return true end,GetCenter=function() return 560 end,
 GetTop=function() return 375 end,GetEffectiveScale=function() return 1 end}
tick()
assert(alert.shown and alert.body.text:find("Fizzix Boomshot",1,true),"bundled Ammo-tagged vendor should alert before interaction")
assert(alert.point[1]=="BOTTOM" and alert.point[2]==UIParent and alert.point[4]==560 and alert.point[5]>375,
 "positioned above the personal nameplate")
head.GetCenter=function() return 625 end
events.scripts.OnUpdate(events,.15)
assert(alert.point[4]==625,"shown reminder follows the player head between proximity scans")
head.GetEffectiveScale=function() return .8 end
events.scripts.OnUpdate(events,.15)
assert(alert.point[4]==500 and alert.point[5]==312,"plate scale is converted into parent coordinates")
head.IsVisible=function() return false end
events.scripts.OnUpdate(events,.15)
assert(alert.point[4]==500 and alert.point[5]>350,"safe above-center fallback without a readable personal plate")
assert(#pins==2,"still requires consent to pin")
at.db.hunterAmmoVendorEnabled=false;at.RefreshHunterAmmoVendor()
assert(not events.scripts.OnUpdate and not events.events.NAME_PLATE_UNIT_ADDED)
-- Integration with the bundled town index, not a mocked list.
local playerX=.76
C_Map={GetBestMapForUnit=function() return 2548 end,
 GetMapInfo=function(map) if map==2548 then return {mapType=3,name="Riverglades"} end end,
 GetPlayerMapPosition=function(map) if map==2548 then return {GetXY=function() return playerX,.5363 end} end end,
 GetMapWorldSize=function() return 5000,5000 end}
function UnitFactionGroup() return "Alliance" end
assert(loadfile("NQT/ForeverTownPins.lua"))("NQT",at)
assert(loadfile("NQT/TownServices.lua"))("NQT",at)
at.db.hunterAmmoVendorEnabled=true
at.RefreshHunterAmmoVendor()
assert(not alert.shown)
playerX=.78
tick()
assert(alert.shown and alert.body.text:find("Fizzix Boomshot",1,true),"never-opened bundled shop found after entering 100-yard range")
assert(#pins==2 and units.npc==nil and not merchant)
print("Hunter ammo vendor: thresholds, match/stock precedence, placement consent, nameplate identity/range, dismiss/reenter, combat and non-Hunter guards")

