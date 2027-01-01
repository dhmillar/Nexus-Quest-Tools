direct=false;soft=false;comparisons=false;censusReady=true
local second=frame(UIParent);second.native=true;second.level=17;second.scale=.75
local other="nameplate2";function second:GetUnit()return other end;function second:IsAnchoringSecret()return false end
local p,o=C_NamePlate.GetNamePlateForUnit,UnitIsGameObject
C_NamePlate.GetNamePlateForUnit=function(u)if u==other then return second end;return p(u)end
UnitIsGameObject=function(u)if u==other then return true end;return o(u)end
local capReads=0
local rows={plate}
for i=2,128 do
 local bad=frame(UIParent);bad.native=true
 function bad:IsForbidden()capReads=capReads+1;return true end
 function bad:GetUnit()restrictedReads=restrictedReads+1;error("forbidden")end
 rows[i]=bad
end
rows[129]=second
local censusRows=rows
C_NamePlate.GetNamePlates=function(...)assert(select("#",...)==0);censusCalls=censusCalls+1;return censusRows end
local function secondMarker()
 local count=0
 for _,r in ipairs(frames)do if r.texture and r.parent and r.parent.parent==second and r:IsVisible() and r.textureAssignment and r.textureAssignment:find("Gatherer",1,true) then count=count+1 end end
 return count
end
local function bothBlank()blank();assert(secondMarker()==0,"second marker wrongly visible")end
local function start()local w=init();bothBlank();return w end
if scenario=="overcap-same-world-option-pause" then
 local w=start()
 AT.db.gathererEnabled=false;AT.RefreshGatherer();bothBlank()
 censusRows=nil
 AT.db.gathererEnabled=true;AT.RefreshGatherer()
 event(w,"NAME_PLATE_UNIT_ADDED",token);wait(w,4);bothBlank()
 censusRows={plate,second};event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,8);bothBlank()
 second.shown=false;event(w,"NAME_PLATE_UNIT_REMOVED",other);wait(w,8);seen()
elseif scenario=="overcap-native-unknown-then-complete" then
 local w=start();wait(w,12);bothBlank()
 censusRows=opaque;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,8);bothBlank()
 censusRows={plate};second.shown=false;event(w,"NAME_PLATE_UNIT_REMOVED",other);wait(w,8);seen()
elseif scenario=="overcap-positive-comparator-direct" then
 local w=start()
 C_Secrets.CanCompareUnitTokens=function(a,b)return a==token end
 UnitIsUnit=function(a,b)return a==token and b=="softinteract" end
 wait(w,5);seen()
elseif scenario=="overcap-native-confirmed-new-add" then
 local w=start()
 C_Secrets.CanCompareUnitTokens=function(a,b)return a==other end
 UnitIsUnit=function(a,b)return a==other and b=="softinteract" end
 event(w,"NAME_PLATE_UNIT_ADDED",other);wait(w,5);assert(secondMarker()==3);blank()
elseif scenario=="overcap-stationary-no-census-storm" then
 local w=start();local calls=censusCalls
 for i=1,120 do tick(w,1);bothBlank() end
 assert(calls==censusCalls and capReads==127)
elseif scenario=="exact128-positive-complete" then
 rows[129]=nil;local w=init();seen();assert(capReads==127)
elseif scenario=="overcap-real-world-reset" then
 local w=start();event(w,"PLAYER_LEAVING_WORLD");bothBlank()
 censusRows={plate};event(w,"PLAYER_ENTERING_WORLD");wait(w,5);seen()
else error("unknown independent selection V7 case") end
assert(nativeWrites==0 and restrictedReads==0)
print("PASS SELECTION V7",scenario,censusCalls,capReads)
