-- Two ordinary native exposed game objects, with no direct alias frame.
-- A positive comparator for the selected ordinary token need not grant
-- drawing access to its native host. Other ordinary comparator may be unavailable.
local selected=token
local other="nameplate2"
local p1=plate
local p2=frame(UIParent);p2.native=true;p2.level=17;p2.scale=.75;p2.w,p2.h=50,30
function p2:GetUnit()return other end
function p2:IsAnchoringSecret()return false end
local show1,show2=true,true
local compare1,compare2=true,nil
local p1Object,p2Object=true,true
local c1,c2="ore","herb"
direct=false;soft=true;censusReady=false
local rawCursor=SetUnitCursorTexture
SetUnitCursorTexture=function(t,u) cursorKinds[u]=u==selected and c1 or c2;return rawCursor(t,u) end
C_NamePlate.GetNamePlateForUnit=function(u)
 if u==selected and show1 then return p1 elseif u==other and show2 then return p2 end
end
UnitExists=function(u)return false end
UnitIsGameObject=function(u)
 if u==selected then return p1Object elseif u==other then return p2Object elseif u=="softinteract" then return true end
 return false
end
C_Secrets.CanCompareUnitTokens=function(u,s)return u==selected and compare1~=nil or u==other and compare2~=nil end
UnitIsUnit=function(u,s)if u==selected then return compare1 elseif u==other then return compare2 end end
local function visibleOn(p)
 local n=0
 for _,r in ipairs(frames)do if r.texture and r.parent and r.parent.parent==p and r:IsVisible() and r.textureAssignment and r.textureAssignment:find("Gatherer",1,true) then n=n+1 end end
 return n
end
local function bothBlank() assert(visibleOn(p1)==0 and visibleOn(p2)==0,"unselected/ineligible object drew marker") end
local function first() assert(visibleOn(p1)==3 and visibleOn(p2)==0,"selected native host not exactly marked") end
local function second() assert(visibleOn(p1)==0 and visibleOn(p2)==3,"new selection native host not exactly marked") end
local function boot()
 local w=init()
 event(w,"NAME_PLATE_UNIT_ADDED",selected)
 event(w,"NAME_PLATE_UNIT_ADDED",other);wait(w,4)
 return w
end
if scenario=="selection-unlearned-ore-locally-herb-only" then
 local w=boot();bothBlank()
 compare1=nil;wait(w,4);bothBlank()
 c1="herb";show2=false;event(w,"NAME_PLATE_UNIT_REMOVED",other);wait(w,4);first()
elseif scenario=="selection-hidden-native-host" then
 c1="herb";p1.shown=false
 local w=boot();bothBlank()
 compare1=nil;wait(w,4);bothBlank()
 p1.shown=true;compare1=true;wait(w,4);first()
elseif scenario=="selection-forbidden-native-host" then
 c1="herb";nativeForbidden=true
 local w=boot();bothBlank();assert(restrictedReads==0)
 compare1=nil;wait(w,4);bothBlank();assert(restrictedReads==0)
 nativeForbidden=false;compare1=true;wait(w,4);first()
elseif scenario=="selection-unavailable-native-host" then
 show1=false
 local w=boot();bothBlank()
 compare1=nil;wait(w,4);bothBlank()
 show1=true;c1="herb";compare1=true;wait(w,4);first()
elseif scenario=="selection-recycled-native-token" then
 local w=boot();bothBlank()
 compare1=nil;event(w,"NAME_PLATE_UNIT_REMOVED",selected)
 show1=false;wait(w,4);bothBlank()
 show1=true;c1="herb";event(w,"NAME_PLATE_UNIT_ADDED",selected);wait(w,4);bothBlank()
 show1=false;event(w,"NAME_PLATE_UNIT_REMOVED",selected)
 event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,4);second()
elseif scenario=="selection-same-world-pause" then
 local w=boot();bothBlank()
 AT.db.gathererEnabled=false;AT.RefreshGatherer();bothBlank()
 compare1=nil;AT.db.gathererEnabled=true;AT.RefreshGatherer()
 event(w,"NAME_PLATE_UNIT_ADDED",other);wait(w,4);bothBlank()
 event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,4);second()
elseif scenario=="selection-gamepad-pause" then
 local w=boot();bothBlank()
 inputStyle=1;event(w,"INPUT_DEVICE_INTERFACE_TRANSITION");bothBlank()
 compare1=nil;inputStyle=0;event(w,"INPUT_DEVICE_INTERFACE_TRANSITION");wait(w,4);bothBlank()
 compare2=true;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,4);second()
elseif scenario=="selection-world-reset-clears-suppression" then
 local w=boot();bothBlank()
 event(w,"PLAYER_LEAVING_WORLD");bothBlank()
 show1=false;compare1=nil;event(w,"NAME_PLATE_UNIT_ADDED",other)
 event(w,"PLAYER_ENTERING_WORLD");wait(w,4);second()
elseif scenario=="selection-opaque-recovery-positive-other" then
 local w=boot();bothBlank()
 compare1=nil;wait(w,4);bothBlank()
 compare2=true;wait(w,4);second()
else error("unknown independent selection case") end
assert(nativeWrites==0,"feed off wrote native setting")
print("PASS SELECTION",scenario)
