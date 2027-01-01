direct=false;soft=false;comparisons=false;censusReady=true
local function census(rows)
 C_NamePlate.GetNamePlates=function(...)
  assert(select("#",...)==0);censusCalls=censusCalls+1;return rows
 end
end
if scenario=="census-sparse-positive-only" then
 census({[7]=plate});local w=init();seen();assert(censusCalls==1);wait(w,10);seen();assert(censusCalls==1)
elseif scenario=="census-keyed-positive-only" then
 census({nativeObject=plate});local w=init();seen();assert(censusCalls==1)
elseif scenario=="census-keyed-duplicates-one-marker" then
 census({nativeObject=plate,second=plate,[51]=plate});local w=init();local root=exact("arrow",112,-48)
 for i=1,50 do tick(w,1);assert(marker()==root);seen()end
 assert(censusCalls==1 and texCount==4)
elseif scenario=="census-keyed-hidden-host-later-visible" then
 plate.shown=false;census({[38]=plate});local w=init();blank()
 plate.shown=true;wait(w,8);seen()
elseif scenario=="census-keyed-native-token-late" then
 local old=plate.GetUnit;plate.GetUnit=function()return nil end
 census({[38]=plate});local w=init();blank()
 plate.GetUnit=old;wait(w,8);seen()
elseif scenario=="census-opaque-and-forbidden-hosts" then
 local bad=frame(UIParent);bad.native=true
 function bad:IsForbidden()return true end
 function bad:GetUnit()restrictedReads=restrictedReads+1;error("forbidden")end
 census({junk=opaque,denied=bad,actual=plate,[47]=plate})
 local w=init();seen();assert(restrictedReads==0)
elseif scenario=="census-overcap-guard" then
 local count=0;local rows={}
 for i=1,145 do
  local bad=frame(UIParent);bad.native=true
  function bad:IsForbidden()count=count+1;return true end
  function bad:GetUnit()restrictedReads=restrictedReads+1;error("forbidden")end
  rows["native"..i]=bad
 end
 census(rows);local w=init();blank();assert(count==128,"native census exceeded max128 or skipped keyed values: "..count)
 census({active=plate});event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,8);seen()
elseif scenario=="census-keyed-remove-stale-readd" then
 local rows={active=plate};census(rows);local w=init();seen()
 event(w,"NAME_PLATE_UNIT_REMOVED",token);event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,10);blank()
 event(w,"NAME_PLATE_UNIT_ADDED",token);wait(w,5);seen()
elseif scenario=="census-keyed-two-eligible-ambiguous" then
 local second=frame(UIParent);second.native=true;second.level=17;second.scale=.75
 local other="nameplate2";function second:GetUnit()return other end;function second:IsAnchoringSecret()return false end
 local p,o=C_NamePlate.GetNamePlateForUnit,UnitIsGameObject
 C_NamePlate.GetNamePlateForUnit=function(u)if u==other then return second end;return p(u)end
 UnitIsGameObject=function(u)if u==other then return true end;return o(u)end
 census({first=plate,second=second});local w=init();blank()
 second.shown=false;event(w,"NAME_PLATE_UNIT_REMOVED",other);wait(w,4);seen()
elseif scenario=="census-opaque-table-then-new-provider-keyed" then
 census(opaque);local w=init();blank()
 census({object=plate});event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,8);seen()
else error("unknown independent selection V6 case") end
assert(nativeWrites==0 and restrictedReads==0)
print("PASS SELECTION V6",scenario,censusCalls,texCount)
