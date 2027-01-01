local direct2=false
local aliasObject=true
local rawNativePlate=C_NamePlate.GetNamePlateForUnit
C_NamePlate.GetNamePlateForUnit=function(u)
 if u=="softinteract" and direct2 then return p2 end
 return rawNativePlate(u)
end
local rawObject=UnitIsGameObject
UnitIsGameObject=function(u)if u=="softinteract" then return aliasObject end;return rawObject(u) end
local function stale()
 local w=boot();bothBlank()
 -- Synchronous event arrives while native comparison still shows prior target.
 event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);bothBlank()
 compare1=nil
 return w
end
local function directNew(w,borrowed)
 direct2=true;aliasObject=borrowed and nil or true
 if borrowed then aliasObject=nil end
 wait(w,4);second()
end
local function lose(w)
 direct2=false;aliasObject=nil;wait(w,4);second()
end
if scenario=="direct-then-fallback-new-token" then
 local w=stale();directNew(w,false);lose(w)
elseif scenario=="borrowed-then-fallback-new-token" then
 local w=stale();directNew(w,true);lose(w)
elseif scenario=="direct-retry-art-then-fallback" then
 local w=stale();refusal=true;direct2=true;wait(w,4);bothBlank()
 refusal=false;wait(w,8);second();lose(w)
elseif scenario=="direct-hidden-before-success" then
 local w=stale();direct2=true;p2.shown=false;wait(w,4);bothBlank()
 direct2=false;p2.shown=true;wait(w,4);bothBlank()
 directNew(w,false);lose(w)
elseif scenario=="direct-recycled-token-before-fallback" then
 local w=stale();directNew(w,false)
 direct2=false;aliasObject=nil;show2=false;event(w,"NAME_PLATE_UNIT_REMOVED",other);wait(w,4);bothBlank()
 show2=true;event(w,"NAME_PLATE_UNIT_ADDED",other);wait(w,4);bothBlank()
 compare2=true;wait(w,4);second()
elseif scenario=="direct-old-ineligible-then-positive-other" then
 local w=stale();direct2=true;c2="ore";wait(w,4);bothBlank()
 direct2=false;c2="herb";compare2=true;wait(w,4);second()
elseif scenario=="direct-provider-replacement-stable" then
 local w=stale();directNew(w,false)
 local old=C_NamePlate;C_NamePlate={GetNamePlateForUnit=old.GetNamePlateForUnit,GetNamePlates=old.GetNamePlates}
 lose(w)
elseif scenario=="direct-pause-and-real-retarget" then
 local w=stale();directNew(w,false)
 AT.db.gathererEnabled=false;AT.RefreshGatherer();bothBlank()
 direct2=false;aliasObject=nil;compare1=true;c1="herb"
 event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque)
 AT.db.gathererEnabled=true;AT.RefreshGatherer();event(w,"NAME_PLATE_UNIT_ADDED",selected);wait(w,4);first()
elseif scenario=="direct-inaccessible-host-before-success" then
 local w=stale();direct2=true;inaccessibleChild=p2;wait(w,4);bothBlank()
 direct2=false;inaccessibleChild=nil;wait(w,4);bothBlank()
 directNew(w,false);lose(w)
elseif scenario=="direct-soft-event-during-owned-show" then
 local w=stale()
 -- An actual owned frame Show can synchronously dispatch user/UI hooks.
 -- Deliver the documented target-change event once at this boundary.
 local hookFired=false
 local oldCreate=CreateFrame
 CreateFrame=function(...)
  local f=oldCreate(...)
  local original=f.Show
  f.Show=function(self,...)
   local out=original(self,...)
   if not hookFired and self.parent==p2 then
    hookFired=true;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque)
   end
   return out
  end
  return f
 end
 direct2=true;wait(w,4);second();assert(hookFired,"owned Show callback not exercised")
 -- New target's confirmed ordinary native state becomes visible.
 direct2=false;compare1=true;c1="herb";wait(w,4);first()
else error("unknown independent selection V2 case") end
assert(nativeWrites==0,"feed off wrote native setting")
assert(restrictedReads==0,"forbidden native host read")
print("PASS SELECTION V2",scenario)
