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
local function initialComplete()
 censusRows={plate};local w=init();seen();return w
end
local function opaqueEvent(w)
 local old=C_NamePlate;C_NamePlate=opaque
 event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);bothBlank()
 C_NamePlate=old
end
if scenario=="opaque-native-provider-identical-return-before-cooldown" then
 local w=initialComplete()
 opaqueEvent(w);censusRows={plate,second};tick(w,1);bothBlank();wait(w,8);bothBlank()
 second.shown=false;event(w,"NAME_PLATE_UNIT_REMOVED",other);wait(w,4);seen()
elseif scenario=="opaque-identical-provider-ordinary-event-delay" then
 local w=initialComplete();local old=C_NamePlate
 C_NamePlate=opaque;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,8);bothBlank()
 censusRows={plate,second};C_NamePlate=old;wait(w,4);bothBlank()
 second.shown=false;event(w,"NAME_PLATE_UNIT_REMOVED",other);wait(w,4);seen()
elseif scenario=="opaque-identical-provider-current-positive-direct" then
 local w=initialComplete();opaqueEvent(w);censusRows=nil
 direct=true;soft=true;tick(w,1);seen()
 direct=false;soft=false;wait(w,4);bothBlank()
 censusRows={plate};event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,8);seen()
elseif scenario=="opaque-native-provider-current-positive-comparator" then
 local w=initialComplete();opaqueEvent(w);censusRows=nil
 C_Secrets.CanCompareUnitTokens=function(a,b)return a==token end
 UnitIsUnit=function(a,b)return a==token and b=="softinteract" end
 tick(w,1);seen()
 C_Secrets.CanCompareUnitTokens=function()return false end
 wait(w,4);bothBlank()
 censusRows={plate};event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,8);seen()
elseif scenario=="opaque-provider-pause-and-identical-restore" then
 local w=initialComplete();local old=C_NamePlate;C_NamePlate=opaque;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);bothBlank()
 AT.db.gathererEnabled=false;AT.RefreshGatherer()
 C_NamePlate=old;censusRows=nil
 AT.db.gathererEnabled=true;AT.RefreshGatherer();event(w,"NAME_PLATE_UNIT_ADDED",token);wait(w,4);bothBlank()
 censusRows={plate};event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,8);seen()
elseif scenario=="opaque-provider-true-world-reset" then
 local w=initialComplete();opaqueEvent(w);censusRows=nil
 event(w,"PLAYER_LEAVING_WORLD");event(w,"NAME_PLATE_UNIT_ADDED",token);event(w,"PLAYER_ENTERING_WORLD");wait(w,4);seen()
elseif scenario=="opaque-provider-same-census-member-replacement" then
 local w=initialComplete()
 local old=C_NamePlate;C_NamePlate=opaque;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);bothBlank()
 C_NamePlate=old;newCensus({plate,second});tick(w,1);bothBlank();wait(w,8);bothBlank()
 second.shown=false;event(w,"NAME_PLATE_UNIT_REMOVED",other);wait(w,4);seen()
else error("unknown independent selection V9 case") end
assert(nativeWrites==0 and restrictedReads==0)
print("PASS SELECTION V9",scenario,censusCalls,capReads)
