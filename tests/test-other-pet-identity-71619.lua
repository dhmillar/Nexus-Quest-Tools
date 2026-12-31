local path=assert(arg[1]);local f=assert(io.open(path,"rb"));local src=f:read("*a");f:close()
local code=assert(loadstring(src..[[
return {match=matchUnlisted,named=matchNamed,filter=filterExistingPlates,setNames=function(x)namesWanted=x end,setFilter=function(f)updateFiltered=f end}
]],"@"..path))
local unit="nameplate1"
local petGUID="Pet-0-1-2-3-4-ABC"
local playerGUID="Pet-0-1-2-3-5-DEF"
local name,ownExists,other,friendly,attack,isPlayer=nil,true,true,true,false,false
local plate={}
function plate:GetUnit() return unit end
function plate:IsForbidden()return false end
function plate:IsProtected()return false end
function plate:CanBeAccessedInContext()return true end
function plate:IsVisible()return true end
function plate:GetEffectiveAlpha()return 1 end
C_NamePlate={GetNamePlateForUnit=function(u)return u==unit and plate or nil end,GetNamePlates=function(...)assert(select("#",...)==0,"71619 native GetNamePlates() accepts no arguments");return {plate} end}
function IsInInstance()return false end
function InCombatLockdown()return false end
function UnitExists(u)return u=="pet" and ownExists or u==unit end
function UnitIsUnit(a,b)return a==b end
function UnitGUID(u)return u=="pet" and (ownExists and playerGUID or nil) or u==unit and petGUID end
function UnitIsFriend()return friendly end
function UnitCanAttack()return attack end
function UnitIsPlayer()return isPlayer end
function UnitIsOtherPlayersPet()return other end
function UnitName()return name end
local AT={db={enabled=true,petBarEnabled=true},char={}}
local x=code("NQT",AT)
local bad=0
local function test(label,fn)
 local ok,e=pcall(fn);print(ok and "PASS" or "FAIL",label,not ok and e or "");if not ok then bad=bad+1 end
end
test("ordinary named owner-receipt other pet with unreadable name still filters in own-only mode",function()
 name=nil;local n,g=x.match(unit,plate);assert(n and g==petGUID)
end)
test("named exception preserves unknown name and matches exact named exception",function()
 x.setNames({wolf=true});name=nil;assert(not x.match(unit,plate));name="Wolf";assert(not x.match(unit,plate));assert(x.named(unit,plate)=="Wolf")
 name="Boar";assert(x.match(unit,plate)=="Boar")
 x.setNames({})
end)
test("exact own GUID not filtered",function()
 name="Own";petGUID=playerGUID;other=false
 assert(not x.match(unit,plate));petGUID="Pet-0-1-2-3-4-ABC";other=true
end)
test("hostile and player bars unaffected",function()
 name="Other";attack=true;assert(not x.match(unit,plate));attack=false;isPlayer=true;assert(not x.match(unit,plate));isPlayer=false
end)
test("native census uses exact documented zero-argument signature and finds existing pet",function()
 local n=0
 x.setFilter(function(t,p) assert(t==unit and p==plate);n=n+1 end)
 x.filter();assert(n==1,"existing plates not scanned at enable/login")
end)
os.exit(bad==0 and 0 or 1)
