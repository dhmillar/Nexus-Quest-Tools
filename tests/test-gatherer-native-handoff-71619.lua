-- Exercises actual local functions of the module with ordinary public API adapters.
local path=assert(arg[1])
local f=assert(io.open(path,"rb")); local source=f:read("*a"); f:close()
local compiled=assert(loadstring(source..[[
return {observe=observeNativeChoices,settle=settleStartupRestores,resolve=resolveTarget,current=current,world=world,apply=apply,objectFeed=cvars.objectFeed,feedChoice=AT.GetGathererFeedChoice,hasGatheringInterest=hasGatheringInterest}
]],"@"..path))
local clock=1
function GetTime() return clock end
local locked,loaded,style,refuse=false,false,0,false
function InCombatLockdown() return locked end
Enum={InputDeviceInterfaceType={Mkb=0,Gamepad=1},SpellBookSpellBank={Player=0}}
C_InputInterfaceStyle={GetCurrentStyle=function() return style end}
C_AddOns={IsAddOnLoaded=function(name) assert(name=="Lueur"); return loaded end}
local native={}
local writes={}
local function set(k,v) writes[#writes+1]={k,v}; if refuse then return false end; native[k]=v;return true end
C_CVar={GetCVar=function(k)return native[k] end, SetCVar=set, AreCVarsLoaded=function()return true end}
UIParent={CreateTexture=function()return {Hide=function()end,GetTexture=function()return "GatherHerbs" end} end}
function SetUnitCursorTexture()return true end
C_Secrets={CanCompareUnitTokens=function()return true end,ShouldUnitComparisonBeSecret=function()return false end}
local function visibleObjectPlate()
 return {IsForbidden=function()return false end,IsProtected=function()return false end,
  CanBeAccessedInContext=function()return true end,IsVisible=function()return true end}
end
local plateA,plateB=visibleObjectPlate(),visibleObjectPlate()
local modes,aliases,plates={},{},{}
function UnitExists(u)return false end
function UnitIsGameObject(u)return modes[u] end
function UnitIsUnit(a,b) assert(b=="softinteract"); return aliases[a] end
C_NamePlate={GetNamePlateForUnit=function(u) return plates[u] end}
function IsPlayerSpell(id)return id==2383 end
local function init(db)
 writes={}; native={SoftTargetInteract="0",SoftTargetIconGameObject="1",SoftTargetInteractRange="15",SoftTargetInteractArc="2",SoftTargetInteractOnlyInRange="0",SoftTargetInteractRangeIsHard="0",SoftTargetNameplateInteract="0",nameplateGameObjectMaxDistance="60"}
 local AT={db=db or {enabled=true,gathererEnabled=true},Say=function()end}
 local x=compiled("NQT",AT)
 x.hasGatheringInterest()
 return AT,x
end
local nfail=0
local function test(label,fn)
 local ok,err=pcall(fn)
 print(ok and "PASS" or "FAIL",label,not ok and tostring(err) or "")
 if not ok then nfail=nfail+1 end
end
test("a prior direct lookup does not disable the unique live alias after direct disappears",function()
 local AT,x=init();modes={softinteract=true,nameplate1=true};aliases={nameplate1=true};plates={softinteract=plateA,nameplate1=plateA}
 x.world.activeUnits.nameplate1=true
 local u,p=x.resolve();assert(u=="softinteract" and p==plateA)
 plates.softinteract=nil;plates.nameplate1=plateB
 u,p=x.resolve();assert(u=="nameplate1" and p==plateB,"positive native alias lost after first direct receipt")
end)
test("never choose between two positive aliases",function()
 local AT,x=init();modes={softinteract=true,nameplate1=true,nameplate2=true};aliases={nameplate1=true,nameplate2=true};plates={nameplate1=plateA,nameplate2=plateB}
 x.world.activeUnits.nameplate1=true;x.world.activeUnits.nameplate2=true
 assert(x.resolve()==nil)
end)
test("two independent eligible objects with no positive alias remain ambiguous",function()
 local AT,x=init();modes={softinteract=true,nameplate1=true,nameplate2=true};aliases={nameplate1=false};plates={nameplate1=plateA,nameplate2=plateB}
 x.world.activeUnits.nameplate1=true;x.world.activeUnits.nameplate2=true
 assert(x.resolve()==nil)
end)
test("native-off checkbox does not report itself checked",function()
 local AT,x=init({enabled=true,gathererEnabled=true,gathererObjectFeed=true})
 x.apply();native.SoftTargetInteract="0";native.SoftTargetIconGameObject="1"
 assert(x.feedChoice()==false,"UI prevents the positive Enable click")
end)
test("initial explicit user enable acquires native feed; restore stays exact",function()
 local AT,x=init();native.SoftTargetIconGameObject="0"
 -- Simulate the actual new explicit user action rather than login.
 if AT.PrepareGathererEnable then AT.PrepareGathererEnable() end
 assert(x.apply());x.objectFeed()
 assert(native.SoftTargetInteract=="3" and native.SoftTargetIconGameObject=="1","enabled gatherer has no native object feed")
 assert(AT.db.gathererCVarRestore.SoftTargetInteract.original=="0")
 assert(AT.db.gathererCVarRestore.SoftTargetIconGameObject.original=="0")
end)
test("login alone does not override a preserved manual setting",function()
 local AT,x=init({enabled=true,gathererEnabled=true,gathererNativePreferences={SoftTargetInteract=true}})
 native.SoftTargetIconGameObject="0";assert(x.apply());x.objectFeed()
 assert(native.SoftTargetInteract=="0" and native.SoftTargetIconGameObject=="0")
end)
test("Lueur active: no CVar writes",function()
 local AT,x=init();loaded=true;local ok,err=pcall(function()
 if AT.PrepareGathererEnable then AT.PrepareGathererEnable() end
 x.apply();x.objectFeed();assert(#writes==0)
 end);loaded=false;assert(ok,err)
end)
local function ownerStartup()
    debugstack=function() return [[Interface/AddOns/Plater/Plater.lua:1: in function 'RestoreProfileCVars']] end
end
test("actual startup restore event preserves owned interact and object feed through bounded settlement",function()
    local AT,x=init({enabled=true,gathererEnabled=true,gathererObjectFeed=true})
    native.SoftTargetIconGameObject="0";clock=1;assert(x.apply());x.objectFeed()
    assert(native.SoftTargetInteract=="3" and native.SoftTargetIconGameObject=="1")
    ownerStartup()
    native.SoftTargetInteract="0";x.observe("SoftTargetInteract")
    native.SoftTargetIconGameObject="0";x.observe("SoftTargetIconGameObject")
    assert(not AT.db.gathererNativePreferences or not AT.db.gathererNativePreferences.SoftTargetInteract)
    assert(native.SoftTargetInteract=="0")
    x.settle()
    assert(native.SoftTargetInteract=="3" and native.SoftTargetIconGameObject=="1")
    native.SoftTargetInteract="0";x.observe("SoftTargetInteract")
    x.settle()
    assert(native.SoftTargetInteract=="0" and AT.db.gathererNativePreferences.SoftTargetInteract)
end)
test("unknown or manual event supersedes identified startup event before settlement",function()
    local AT,x=init({enabled=true,gathererEnabled=true,gathererObjectFeed=true})
    clock=1;assert(x.apply());ownerStartup()
    native.SoftTargetInteract="0";x.observe("SoftTargetInteract")
    debugstack=function() return "Interface/AddOns/Blizzard_Settings/Panel.lua" end
    x.observe("SoftTargetInteract");x.settle()
    assert(native.SoftTargetInteract=="0" and AT.db.gathererNativePreferences.SoftTargetInteract)
end)
test("late Plater profile write and combat both yield",function()
    local AT,x=init({enabled=true,gathererEnabled=true,gathererObjectFeed=true})
    clock=1;assert(x.apply());ownerStartup()
    clock=7;native.SoftTargetInteract="0";x.observe("SoftTargetInteract");x.settle()
    assert(native.SoftTargetInteract=="0")
    AT,x=init({enabled=true,gathererEnabled=true,gathererObjectFeed=true})
    clock=1;assert(x.apply());native.SoftTargetInteract="0";x.observe("SoftTargetInteract")
    locked=true;x.settle();locked=false
    assert(native.SoftTargetInteract=="0" and AT.db.gathererNativePreferences.SoftTargetInteract)
end)
test("explicit main Enable can restore prior opted-in native feed; no login auto override",function()
    local AT,x=init({enabled=true,gathererEnabled=true,gathererObjectFeed=true,gathererNativePreferences={SoftTargetInteract=true}})
    assert(x.apply());assert(native.SoftTargetInteract=="0")
    AT.PrepareGathererEnable()
    assert(not AT.db.gathererNativePreferences.SoftTargetInteract)
    assert(x.apply());x.objectFeed();assert(native.SoftTargetInteract=="3")
end)
os.exit(nfail==0 and 0 or 1)
