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
local function newCensus(rows)
 C_NamePlate.GetNamePlates=function(...)assert(select("#",...)==0);censusCalls=censusCalls+1;return rows end
end
if scenario=="completed-provider-replaced-under-cooldown" then
 censusRows={plate};local w=init();seen()
 newCensus(rows);tick(w,1);bothBlank()
 wait(w,6);bothBlank()
 newCensus({plate});second.shown=false;wait(w,8);seen()
elseif scenario=="completed-member-replaced-with-nil-census" then
 censusRows={plate};local w=init();seen()
 newCensus(nil);tick(w,1);bothBlank();wait(w,10);bothBlank()
 newCensus({plate});second.shown=false;wait(w,8);seen()
elseif scenario=="provider-replaced-during-native-census" then
 C_NamePlate.GetNamePlates=function()
  newCensus(rows);return {plate}
 end
 local w=init();bothBlank();wait(w,8);bothBlank()
 newCensus({plate});second.shown=false;wait(w,8);seen()
elseif scenario=="provider-replaced-during-host-read" then
 censusRows={plate}
 local old=plate.GetUnit;local flipped=false
 plate.GetUnit=function(self)
  if not flipped then flipped=true;newCensus(rows) end
  return old(self)
 end
 local w=init();bothBlank();assert(flipped);wait(w,8);bothBlank()
 newCensus({plate});second.shown=false;wait(w,8);seen()
elseif scenario=="generation-pause-native-add-pending" then
 censusRows={plate};local w=init();seen()
 newCensus(nil);tick(w,1);bothBlank()
 AT.db.enabled=false;AT.RefreshGatherer();bothBlank()
 AT.db.enabled=true;AT.RefreshGatherer();event(w,"NAME_PLATE_UNIT_ADDED",token);wait(w,4);bothBlank()
 newCensus({plate,second});wait(w,8);bothBlank()
 second.shown=false;event(w,"NAME_PLATE_UNIT_REMOVED",other);wait(w,4);seen()
elseif scenario=="generation-pending-positive-direct-still-draws" then
 censusRows={plate};local w=init();seen()
 newCensus(nil);tick(w,1);bothBlank()
 direct=true;soft=true;wait(w,4);seen()
 direct=false;soft=false;wait(w,4);bothBlank()
 newCensus({plate});wait(w,8);seen()
elseif scenario=="generation-pending-positive-alias-still-draws" then
 censusRows={plate};local w=init();seen()
 newCensus(nil);tick(w,1);bothBlank()
 C_Secrets.CanCompareUnitTokens=function(a,b)return a==token end
 UnitIsUnit=function(a,b)return a==token and b=="softinteract" end
 wait(w,4);seen()
 C_Secrets.CanCompareUnitTokens=function()return false end;wait(w,4);bothBlank()
 newCensus({plate});wait(w,8);seen()
elseif scenario=="generation-pending-true-world-reset" then
 censusRows={plate};local w=init();seen()
 newCensus(nil);tick(w,1);bothBlank()
 event(w,"PLAYER_LEAVING_WORLD");bothBlank()
 event(w,"NAME_PLATE_UNIT_ADDED",token);event(w,"PLAYER_ENTERING_WORLD");wait(w,5);seen()
elseif scenario=="provider-replacement-prior-direct-proof-recovery" then
 -- Direct positive remains valid, but unavailable census cannot claim
 -- independent uniqueness in a replaced provider generation.
 censusRows={plate};local w=init();seen()
 direct=true;soft=true;wait(w,4);seen()
 local old=C_NamePlate;C_NamePlate={GetNamePlateForUnit=old.GetNamePlateForUnit,GetNamePlates=function()return nil end}
 direct=false;soft=false;wait(w,4);bothBlank()
 newCensus({plate});wait(w,8);seen()
else error("unknown independent selection V8 case") end
assert(nativeWrites==0 and restrictedReads==0)
print("PASS SELECTION V8",scenario,censusCalls,capReads)
