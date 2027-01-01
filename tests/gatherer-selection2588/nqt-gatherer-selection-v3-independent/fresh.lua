local staleCalls,allowedCalls=0,0
local function unavailable()return false end
local function staleComparator(...)staleCalls=staleCalls+1;return true end
local function stableComparator(a,b)allowedCalls=allowedCalls+1;if a==selected then return compare1 elseif a==other then return compare2 end end
local direct2=false;local origPlate=C_NamePlate.GetNamePlateForUnit
C_NamePlate.GetNamePlateForUnit=function(u)if u=="softinteract" and direct2 then return p2 end;return origPlate(u) end
local function arm(mode)
 UnitIsUnit=staleComparator
 if mode=="provider" then
  C_Secrets={CanCompareUnitTokens=function()
   C_Secrets={CanCompareUnitTokens=unavailable};return true
  end}
 elseif mode=="member" then
  C_Secrets={CanCompareUnitTokens=function()
   C_Secrets.CanCompareUnitTokens=unavailable;return true
  end}
 elseif mode=="comparator" then
  C_Secrets={CanCompareUnitTokens=function()
   UnitIsUnit=staleComparator;C_Secrets.CanCompareUnitTokens=unavailable;return true
  end}
  UnitIsUnit=function()allowedCalls=allowedCalls+1;return true end
 end
end
local function stable()
 C_Secrets={CanCompareUnitTokens=function(a,b)return a==selected and compare1~=nil or a==other and compare2~=nil end}
 UnitIsUnit=stableComparator
end
if scenario=="fallback-permission-provider-swap" then
 arm("provider");local w=boot();assert(staleCalls==0,"comparison used expired native permission provider")
 second();stable();event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,4);bothBlank()
elseif scenario=="fallback-permission-member-swap" then
 arm("member");local w=boot();assert(staleCalls==0,"comparison used replaced native permission member")
 second();stable();event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,4);bothBlank()
elseif scenario=="fallback-permission-comparator-swap" then
 arm("comparator");local w=boot();assert(staleCalls==0 and allowedCalls==0,"comparison used replaced native comparator")
 second();stable();event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,4);bothBlank()
elseif scenario=="direct-permission-provider-swap" then
 direct2=true
 arm("provider");local w=boot();assert(staleCalls==0,"direct native host compared using expired provider")
 second()
elseif scenario=="direct-permission-member-swap" then
 direct2=true
 arm("member");local w=boot();assert(staleCalls==0,"direct native host compared using replaced permission member")
 second()
elseif scenario=="result-provider-swap-discards-positive" then
 -- First comparator returns ordinary positive but mutates permission provider
 -- before returning. New provider cannot certify that result.
 local called=0
 C_Secrets={CanCompareUnitTokens=function(a,b)return a==selected end}
 UnitIsUnit=function(a,b)called=called+1;C_Secrets={CanCompareUnitTokens=unavailable};return true end
 local w=boot();assert(called==1)
 second()
elseif scenario=="result-comparator-swap-discards-positive" then
 local called=0
 C_Secrets={CanCompareUnitTokens=function(a,b)return a==selected end}
 UnitIsUnit=function(a,b)called=called+1;UnitIsUnit=function()return nil end;return true end
 local w=boot();assert(called==1)
 second()
elseif scenario=="ordinary-positive-negative-unknown-native-result" then
 stable();local w=boot();bothBlank();assert(allowedCalls>0)
 compare1=nil;compare2=true;event(w,"PLAYER_SOFT_INTERACT_CHANGED",opaque,opaque);wait(w,4);second()
 compare2=nil;C_Secrets.CanCompareUnitTokens=unavailable;wait(w,4);second()
else error("unknown independent selection V3 case") end
assert(nativeWrites==0 and restrictedReads==0)
print("PASS SELECTION V3",scenario,staleCalls,allowedCalls)
