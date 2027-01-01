AT.db.gathererObjectFeed=false
local originalObject=UnitIsGameObject
local originalExist=UnitExists
local absent=true;local existsValue=false
comparisons=false
UnitIsGameObject=function(u) if u=="softinteract" then return true end;if u==token and absent then return false end;return originalObject(u)end
UnitExists=function(u)if u==token and absent then return existsValue end;return originalExist(u)end
local function assertBlank() assert(#visibleLayers()==0,"unproved actual native marker visible")end
local function assertArrow() exact("arrow",112,-48)end
if scenario=="direct-with-absent-secondary-style-resize" then
 local w=init();local r=assert(marker());assertArrow()
 AT.db.gathererMarkerSize=136;AT.db.gathererMarkerOffset=-60;assert(AT.SetGathererStyle("circle"));AT.RefreshGatherer();wait(w,2)
 exact("circle",136,-60);assert(marker()==r,"style update needlessly replaced owned root")
 assert(AT.SetGathererStyle("triangle"));AT.RefreshGatherer();wait(w,2);exact("triangle",136,-60);assert(marker()==r)
elseif scenario=="direct-with-absent-secondary-cursor-late" then
 cursorRefusal=true;local w=init();assertBlank();wait(w,4);assertBlank()
 cursorRefusal=false;refresh(w);wait(w,3);assertArrow()
 cursorRefusal=true;refresh(w);wait(w,2);assertBlank()
 cursorRefusal=false;refresh(w);wait(w,2);assertArrow()
elseif scenario=="direct-with-unknown-secondary-exists-recovery" then
 existsValue=nil;local w=init();assertBlank();wait(w,8);assertBlank()
 existsValue=false;refresh(w);wait(w,3);assertArrow()
 existsValue=opaque;refresh(w);wait(w,2);assertBlank()
 existsValue=false;refresh(w);wait(w,2);assertArrow()
elseif scenario=="direct-secondary-untrained-ore-then-learning" then
 kind="ore";herb=true;ore=false;local w=init();assertBlank()
 ore=true;event(w,"SPELLS_CHANGED");wait(w,3);assertArrow()
 ore=false;event(w,"SPELLS_CHANGED");wait(w,3);assertBlank()
 kind="herb";refresh(w);wait(w,3);assertArrow()
elseif scenario=="direct-secondary-absent-native-geometry-refusal" then
 failLevel=true;local w=init();assertBlank()
 failLevel=false;refresh(w);wait(w,4);assertArrow()
 plate.shown=false;refresh(w);wait(w,2);assertBlank()
 plate.shown=true;refresh(w);wait(w,2);assertArrow()
elseif scenario=="direct-secondary-absent-context-secret-transition" then
 local w=init();assertArrow()
 nativeSecret=true;refresh(w);wait(w,1);assertBlank();assert(restrictedReads==0)
 nativeSecret=false;refresh(w);wait(w,2);assertArrow()
 nativeForbidden=true;refresh(w);wait(w,1);assertBlank();assert(restrictedReads==0)
 nativeForbidden=false;refresh(w);wait(w,2);assertArrow()
else error("unknown neutral direct")end
assert(nativeWrites==0 and inappropriateWrites==0 and restrictedReads==0)
print("PASS DIRECT NEUTRAL",scenario)
