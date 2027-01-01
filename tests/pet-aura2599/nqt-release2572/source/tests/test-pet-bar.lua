local AT={db={enabled=true}}
local sample={health=100,maximum=100,present=true,name="Ember"}
local watcher,bar,created,reads=nil,nil,0,0
UIParent={}
UIParent.GetEffectiveScale=function()return 1 end
UIParent.GetWidth=function()return 800 end
UIParent.GetHeight=function()return 600 end
local function plate(token)
    return {namePlateUnitToken=token,IsForbidden=function(self)return self.forbidden==true end,
        IsVisible=function()return true end,GetFrameLevel=function()return 14 end}
end
local mine,other=plate("nameplate7"),plate("nameplate9")
local direct,listed,ownership=mine,{other,mine},"nameplate7"
local cv,instance
C_NamePlate={
    GetNamePlateForUnit=function(token)
        if instance and cv.nameplateShowFriendlyPlayerPets~="1" then return end
        if token=="pet" then return direct end
        for _,f in ipairs(listed) do if f.namePlateUnitToken==token then return f end end
    end,
    GetNamePlates=function()
        if instance and cv.nameplateShowFriendlyPlayerPets~="1" then return {} end
        return listed
    end,
}
function UnitIsUnit(a,b)return a=="pet" and b==ownership end
cv={nameplateShowFriendlyPlayerPets="0",nameplateShowFriendlyPlayers="0",nameplateShowFriendlyNpcs="0",nameplateShowFriends="0"}
local writes={}
local timers={}
C_Timer={After=function(delay,callback)timers[#timers+1]={delay,callback}end}
C_CVar={
    GetCVar=function(k)return cv[k] end,
    SetCVar=function(k,v) writes[#writes+1]=k;cv[k]=v end,
}
local combat=false
instance=false
function InCombatLockdown()return combat end
function IsInInstance()return instance end
function UnitGUID(u)
    if u=="pet" or u==ownership then return "Pet-0-0-0-0-19-FF" end
    if u=="nameplate9" or u=="nameplate10" then return "Pet-0-0-0-0-20-AA" end
    return "Creature-0-0-0-0-21-AB"
end
function UnitIsFriend(_,u)return u~="nameplate10" end
local function stock(alpha,forbidden)
    return {a=alpha,IsForbidden=function()return forbidden==true end,
        GetAlpha=function(self)return self.a end,SetAlpha=function(self,v)self.a=v end}
end
function hooksecurefunc(o,k,fn)
    local base=o[k]
    o[k]=function(self,value)
        base(self,value)
        fn(self,value)
    end
end
mine.UnitFrame,other.UnitFrame=stock(1),stock(.72)
local petHealth,petLevel,petLevelArt=stock(.97),stock(.78),stock(.82)
petHealth.GetParent=function()return mine.UnitFrame end
petLevel.GetParent=petHealth.GetParent
petLevelArt.GetParent=function()return petLevel end
mine.UnitFrame.HealthBarsContainer,mine.UnitFrame.PlayerLevelDiffFrame=petHealth,petLevel
petLevel.playerLevelDiffIcon=petLevelArt
mine.unitFramePlater,other.unitFramePlater=stock(.84),stock(.71)
mine.ActorNameSpecial,mine.ActorTitleSpecial,mine.unitName=stock(.91),stock(.88),stock(.93)
other.ActorTitleSpecial=stock(.67)
for _,font in ipairs({mine.ActorNameSpecial,mine.ActorTitleSpecial,mine.unitName}) do font.IsForbidden=nil; font.GetParent=function()return mine.unitFramePlater end end
local npc,enemy,protected=plate("nameplate11"),plate("nameplate10"),plate("nameplate12")
npc.UnitFrame,enemy.UnitFrame,protected.UnitFrame=stock(.8),stock(.9),stock(1,true)
listed={mine,other,npc,enemy,protected}
function UnitExists(unit) assert(unit=="pet");return sample.present end
function UnitHealth(unit) assert(unit=="pet");reads=reads+1;return sample.health end
function UnitHealthMax(unit) assert(unit=="pet");return sample.maximum end
function UnitName(unit) assert(unit=="pet");return sample.name,"Owner information" end
local function region()
    return {SetSize=function()end,SetTexture=function(self,v)self.texture=v end,Show=function(self)self.shown=true end,Hide=function(self)self.shown=false end,SetAllPoints=function()end,SetColorTexture=function()end,SetPoint=function(self,...)self.point={...} end,
        SetWidth=function()end,SetHeight=function()end,SetShadowOffset=function()end,GetFont=function()return "MockFont" end,SetFont=function()end,
        SetText=function(self,v)self.text=v end}
end
function CreateFrame(kind,_,parent)
    created=created+1
    local f={events={},shown=true}
    function f:SetScript(k,fn)if k=="OnEvent" then self.onEvent=fn else self.onUpdate=fn end end
    function f:RegisterEvent(e)self.events[e]=true end
    function f:UnregisterEvent(e)self.events[e]=nil end
    function f:RegisterUnitEvent(e,u)self.events[e]=u end
    function f:UnregisterAllEvents()self.events={} end
    function f:Hide()self.shown=false end
    function f:Show()self.shown=true end
    function f:IsShown()return self.shown end
    if kind=="Frame" then watcher=f;return f end
    assert(kind=="StatusBar")
    if parent==UIParent then bar=f end
    f.parent=parent
    f.SetFrameStrata=function()end
    f.SetSize=function(self,w,h)self.width,self.height=w,h end
    f.SetHeight=function(self,h)self.height=h end
    f.SetPoint=function(self,point,owner,anchor,x,y)
        self.point={point,owner,anchor,x,y}
        if point=="TOPLEFT" then self.left=self.point end
        if point=="TOPRIGHT" then self.right=self.point end
    end
    f.ClearAllPoints=function(self)self.point=nil end
    f.SetParent=function(self,o)self.parent=o end
    f.SetFrameLevel=function(self,v)self.level=v end
    f.EnableMouse=function(self,v)self.interactive=v end
    f.SetMinMaxValues=function(self,m,x)self.range={m,x} end
    f.SetStatusBarTexture=function(self,v)assert(v=="Interface\\Buttons\\WHITE8X8")end
    f.CreateTexture=region
    f.CreateFontString=region
    f.SetStatusBarColor=function(self,r,g,b)self.red,self.green,self.blue=r>g,g,b end
    f.SetValue=function(self,n)self.value=n end
    return f
end
assert(loadfile("NQT/PetBar.lua"))("NQT",AT)
AT.InitPetBar()
assert(not bar and reads==0 and not next(watcher.events) and #writes==0,"default off, no polling")
AT.db.petBarEnabled=true
AT.RefreshPetBar()
assert(bar.shown and bar.value==100 and bar.label.text=="100%" and bar.green==1 and not bar.red)
assert(bar.parent==UIParent and bar.point[2]==mine and bar.point[1]=="BOTTOM" and bar.point[3]=="TOP" and bar.point[5]>0)
assert(cv.nameplateShowFriendlyPlayerPets=="1" and cv.nameplateShowFriendlyPlayers=="0"
    and cv.nameplateShowFriendlyNpcs=="0" and cv.nameplateShowFriends=="0")
assert(other.UnitFrame.a==0 and mine.UnitFrame.a==0 and npc.UnitFrame.a==.8 and enemy.UnitFrame.a==.9 and protected.UnitFrame.a==1)
assert(mine.unitFramePlater.a==.84 and other.unitFramePlater.a==.71 and other.ActorTitleSpecial.a==.67,"leave both Plater frame opacities and other pets alone")
assert(mine.ActorNameSpecial.a==0 and mine.ActorTitleSpecial.a==0 and mine.unitName.a==0)
for _,opacity in ipairs({.12,1,.05,.84,1}) do
    mine.unitFramePlater.a=opacity
    watcher.onUpdate(watcher,.21)
    assert(mine.unitFramePlater.a==opacity and mine.ActorNameSpecial.a==0 and mine.ActorTitleSpecial.a==0,
        "Plater parent opacity can freely change without re-exposing either label")
end
assert(bar.height==8 and not bar.interactive and bar.range[1]==0 and bar.range[2]==100)
assert(watcher.events.UNIT_HEALTH=="pet" and watcher.events.UNIT_PET=="player" and watcher.events.UNIT_NAME_UPDATE=="pet")
assert(bar.petName.text=="Ember" and bar.petName.point[1]=="BOTTOM" and bar.petName.point[2]==bar and bar.petName.point[3]=="TOP")
local debuffs={{dispelName="Poison",icon=11},{dispelName="Magic",icon=22}}
IsPlayerSpell=function(id)return id==527 end
C_UnitAuras={GetAuraDataByIndex=function(u,i,f)assert(u=="pet" and f=="HARMFUL|RAID");return debuffs[i] end}
watcher.onEvent(watcher,"SPELLS_CHANGED")
assert(bar.dispel.shown and bar.dispel.texture==22 and bar.dispel.point[2]==bar.petName)
debuffs[2]=nil
watcher.onEvent(watcher,"UNIT_AURA","pet")
assert(not bar.dispel.shown)
IsPlayerSpell=function(id)return id==1152 end
watcher.onEvent(watcher,"SPELLS_CHANGED")
assert(bar.dispel.shown and bar.dispel.texture==11)
IsPlayerSpell=function(id)return id==136 end
C_UnitAuras.GetAuraDataByIndex=function(u,i,f)assert(u=="pet" and f=="HARMFUL");return debuffs[i] end
watcher.onEvent(watcher,"SPELLS_CHANGED")
assert(not bar.dispel.shown,"baseline Mend Pet cannot cleanse")
IsPlayerSpell=function(id)return id==136 or id==19572 end
watcher.onEvent(watcher,"PLAYER_TALENT_UPDATE")
assert(bar.dispel.shown and bar.dispel.texture==11,"learned Improved Mend Pet may cleanse own pet")
C_UnitAuras.GetAuraDataByIndex=function()error("inaccessible")end
watcher.onEvent(watcher,"UNIT_AURA","pet")
assert(not bar.dispel.shown)
IsPlayerSpell=nil;C_UnitAuras=nil;watcher.onEvent(watcher,"SPELLS_CHANGED")
-- Optional XP belongs to the player's hunter pet and shares the health bar's anchor.
local class,currentXP,nextXP,xpReads="HUNTER",0,100,0
function UnitClass(u) assert(u=="player");return "Localized class",class end
function GetPetExperience() xpReads=xpReads+1;return currentXP,nextXP end
AT.RefreshPetBar()
assert(not bar.xp and xpReads==0 and not watcher.events.UNIT_PET_EXPERIENCE)
AT.db.hunterPetXP=true
AT.RefreshPetBar()
local xp=assert(bar.xp)
assert(xp.shown and xp.parent==bar and xp.blue==1 and not xp.interactive and xp.height==3)
assert(xp.left[2]==bar and xp.left[3]=="BOTTOMLEFT" and xp.right[3]=="BOTTOMRIGHT" and xp.left[5]==-2)
assert(watcher.events.UNIT_PET_EXPERIENCE and xp.range[2]==100 and xp.value==0)
currentXP=75
watcher.onEvent(watcher,"UNIT_PET_EXPERIENCE","player")
assert(xp.value==75 and xp.shown and bar.value==100)
currentXP,nextXP=5,200
watcher.onEvent(watcher,"UNIT_PET_EXPERIENCE","pet")
assert(xp.value==5 and xp.range[2]==200)
nextXP=0
watcher.onEvent(watcher,"UNIT_PET_EXPERIENCE","pet")
assert(not xp.shown and bar.shown,"unavailable XP must not hide health")
nextXP=300
watcher.onEvent(watcher,"UNIT_PET","player")
assert(xp.shown and xp.range[2]==300)
watcher.onEvent(watcher,"NAME_PLATE_UNIT_REMOVED",ownership)
assert(not bar.shown and not xp.shown)
watcher.onEvent(watcher,"NAME_PLATE_UNIT_ADDED",ownership)
assert(bar.shown and xp.shown)
class="WARLOCK"
AT.RefreshPetBar()
assert(not xp.shown and bar.shown and not watcher.events.UNIT_PET_EXPERIENCE)
class="HUNTER"
AT.RefreshPetBar()
assert(xp.shown)
AT.db.hunterPetXP=false
AT.RefreshPetBar()
assert(not xp.shown and not watcher.events.UNIT_PET_EXPERIENCE)
-- Enter combat with a healthy replacement, then simulate stock fades
-- without any pet health/name event. Neither stock layer should leak.
combat=true
watcher.onEvent(watcher,"PLAYER_REGEN_DISABLED")
assert(watcher.events.PLAYER_REGEN_DISABLED and bar.shown)
mine.UnitFrame:SetAlpha(.89)
petHealth:SetAlpha(.74)
petLevel:SetAlpha(.72)
petLevelArt:SetAlpha(.69)
assert(mine.UnitFrame.a==0 and petHealth.a==0 and petLevel.a==0 and petLevelArt.a==0)
petHealth.a=.85 -- engine update that does not run Lua's setter hook
watcher.onUpdate(watcher,.21)
assert(bar.shown and petHealth.a==0)
function petLevel:IsProtected() return combat end
petLevel:SetAlpha(.62)
assert(petLevel.a==.62,"never write protected plate art during combat")
combat=false
watcher.onEvent(watcher,"PLAYER_REGEN_ENABLED")
assert(petLevel.a==0)
sample.name="Cinder"
watcher.onEvent(watcher,"UNIT_NAME_UPDATE","target");assert(bar.petName.text=="Ember")
watcher.onEvent(watcher,"UNIT_NAME_UPDATE","pet");assert(bar.petName.text=="Cinder" and mine.UnitFrame.a==0)
sample.name=nil
watcher.onEvent(watcher,"UNIT_NAME_UPDATE","pet");assert(bar.petName.text=="" and bar.shown)
local function health(n,unit)
    sample.health=n
    watcher.onEvent(watcher,"UNIT_HEALTH",unit or "pet")
end
health(10,"target");assert(bar.value==100)
health(50);assert(bar.value==50 and not bar.red)
health(49.9);assert(bar.red and bar.label.text=="49%")
sample.health=38
watcher.onUpdate(watcher,.18);assert(bar.value==38 and bar.label.text=="38%" and bar.red)
sample.health=71
watcher.onUpdate(watcher,.18);assert(bar.value==71 and bar.label.text=="71%" and not bar.red)

health(0);assert(bar.value==0 and bar.red and bar.label.text=="0%")
sample.maximum=50;sample.health=30
watcher.onEvent(watcher,"UNIT_MAXHEALTH","pet");assert(bar.value==60 and not bar.red)
sample.present=false
watcher.onEvent(watcher,"UNIT_PET","player");assert(not bar.shown and cv.nameplateShowFriendlyPlayerPets=="0" and other.UnitFrame.a==.72 and mine.unitFramePlater.a==1)
assert(mine.ActorNameSpecial.a==.91 and mine.ActorTitleSpecial.a==.88 and mine.unitName.a==.93,"restore original font alpha on dismissal")
sample.present=true
watcher.onEvent(watcher,"UNIT_PET","player");assert(bar.shown and created==3)
watcher.onEvent(watcher,"NAME_PLATE_UNIT_REMOVED","nameplate7")
assert(not bar.shown and bar.parent==UIParent and bar.point==nil,"no stale frame after native removal")
direct=nil;listed={other}
health(40);assert(not bar.shown,"no center fallback or wrong pet")
watcher.onEvent(watcher,"NAME_PLATE_UNIT_ADDED","nameplate9")
assert(not bar.shown,"ignore somebody else's nameplate")
local replacement=plate("nameplate8")
ownership,listed="nameplate8",{other,replacement}
watcher.onEvent(watcher,"NAME_PLATE_UNIT_ADDED","nameplate8")
assert(bar.shown and bar.parent==UIParent and bar.point[2]==replacement and not bar.red,"attach by exact event token")
replacement.forbidden=true
health(40);assert(not bar.shown,"never attach to protected nameplates")
replacement.forbidden=false
AT.RefreshPetBar();assert(bar.shown and bar.parent==UIParent and bar.point[2]==replacement,"recover a visible pet via nameplate enumeration")
local secret=123
issecretvalue=function(v)return v==secret end
health(secret);assert(not bar.shown,"hide if no supported API can display restricted values")
local secretPercent={}
issecretvalue=function(v)return v==secret or v==secretPercent end
CurveConstants={ScaleTo100={}}
Enum={LuaCurveType={Step=1}}
function CreateColor(...)local rgba={...};return {GetRGBA=function()return unpack(rgba) end} end
C_CurveUtil={CreateColorCurve=function()
    return {SetType=function(_,n)assert(n==1)end,AddPoint=function(self,x,c) self[x]=c end}
end}
function UnitHealthPercent(unit,predicted,curve)
    assert(unit=="pet" and not predicted)
    if curve==CurveConstants.ScaleTo100 then return secretPercent end
    assert(curve[.5] and curve[0])
    return curve[0]
end
function bar.label:SetFormattedText(fmt,value)assert(value==secretPercent and fmt=="%.0f%%");self.text="native" end
health(secret);assert(bar.shown and bar.value==secretPercent and bar.red and bar.label.text=="native")
local unitPercent=UnitHealthPercent
function UnitHealthPercent(unit,predicted,curve)
    if curve==CurveConstants.ScaleTo100 then return 27 end
    error("curve service unavailable")
end
watcher.onUpdate(watcher,.18);assert(bar.shown and bar.value==27 and bar.red and bar.label.text=="27%")
UnitHealthPercent=unitPercent

replacement.GetCenter=function()return 345 end
replacement.GetTop=function()return 270 end
replacement.GetEffectiveScale=function()return 1 end
watcher.onEvent(watcher,"PLAYER_ENTERING_WORLD")
assert(bar.shown and bar.point[2]==UIParent and bar.point[4]==345)
replacement.GetCenter=function()return 367 end
watcher.onUpdate(watcher,.05)
assert(bar.point[4]==367,"follows exposed screen coordinates without reparenting")
issecretvalue=nil
sample.health=25
combat=true
AT.db.petBarEnabled=false
AT.RefreshPetBar();assert(not bar.shown and watcher.events.PLAYER_REGEN_ENABLED and cv.nameplateShowFriendlyPlayerPets=="1")
combat=false
watcher.onEvent(watcher,"PLAYER_REGEN_ENABLED")
assert(not next(watcher.events) and cv.nameplateShowFriendlyPlayerPets=="0","defer and restore the exact owned category")
AT.db.petBarEnabled=true;AT.db.enabled=false
AT.RefreshPetBar();assert(not bar.shown and not next(watcher.events))
AT.db.enabled=true;AT.db.petBarEnabled=true
cv.nameplateShowFriendlyPlayerPets="1"
AT.RefreshPetBar()
AT.db.petBarEnabled=false;AT.RefreshPetBar()
assert(cv.nameplateShowFriendlyPlayerPets=="1","do not restore a setting we didn't change")
cv.nameplateShowFriendlyPlayerPets="0"
AT.db.petBarEnabled=true;AT.RefreshPetBar()
local beforeDungeonCVars=#writes
instance=true;watcher.onEvent(watcher,"PLAYER_ENTERING_WORLD")
assert(cv.nameplateShowFriendlyPlayerPets=="0" and #writes==beforeDungeonCVars+1,"release NQT’s outdoor lease on entering a dungeon")
assert(not bar.shown and not bar.point,"do not create a default pet plate in the dungeon")
cv.nameplateShowFriendlyPlayerPets="1" -- A separate setting owner enabled pet plates.
AT.RefreshPetBar()
assert(bar.shown and bar.point[4]==367,"a usable pet plate still gets the overhead bar in a dungeon")
replacement.forbidden=true
watcher.onUpdate(watcher,.05)
assert(not bar.shown and not bar.point,"hide if the dungeon withholds the real pet rather than fake a location")
sample.name="Cinder"
watcher.onEvent(watcher,"UNIT_NAME_UPDATE","pet")
health(20)
assert(not bar.shown,"health updates do not resurrect an unanchored bar")
replacement.forbidden=false
replacement.unitToken=replacement.namePlateUnitToken
replacement.namePlateUnitToken=nil
direct=replacement
watcher.onEvent(watcher,"NAME_PLATE_UNIT_ADDED","nameplate8")
assert(bar.shown and bar.point[4]==367 and bar.red and bar.petName.text=="Cinder" and bar.label.text=="40%",
    "rebind by the ordinary unitToken field and update pet health")
replacement.GetCenter=function()return 405 end
watcher.onUpdate(watcher,.05)
assert(bar.shown and bar.point[4]==405,"the bar follows actual pet movement inside the dungeon")
direct=nil;listed={other}
watcher.onEvent(watcher,"NAME_PLATE_UNIT_REMOVED","nameplate8")
assert(not bar.shown and not bar.point,"hide immediately on nameplate removal")
sample.present=false
watcher.onEvent(watcher,"UNIT_PET","player")
assert(not bar.shown and not bar.point,"hide the dungeon bar when the pet is dismissed")
assert(cv.nameplateShowFriendlyPlayerPets=="1","do not undo another addon’s or player’s setting")
sample.present=true
watcher.onEvent(watcher,"UNIT_PET","player")
assert(not bar.shown and not bar.point,"without an exposed new pet plate there is no fake anchor")
assert(cv.nameplateShowFriendlyPlayerPets=="1" and #writes==beforeDungeonCVars+1,"no pet setting writes on dismiss or resummon in the dungeon")
assert(cv.nameplateShowFriendlyPlayers=="0" and cv.nameplateShowFriendlyNpcs=="0" and cv.nameplateShowFriends=="0")
local ownPlayerPlate=plate("player")
local unidentifiedPlate=plate(nil)
direct=ownPlayerPlate;listed={ownPlayerPlate,other}
AT.RefreshPetBar()
assert(not bar.shown and not bar.point,"never attach the overhead pet bar to the player plate")
direct=unidentifiedPlate;listed={unidentifiedPlate,other}
AT.RefreshPetBar()
assert(not bar.shown and not bar.point,"a dungeon plate without a confirmed pet token is not used")
direct=nil;listed={other}
instance=false; direct=nil; listed={}; timers={}
watcher.onEvent(watcher,"PLAYER_ENTERING_WORLD")
assert(not bar.shown and #timers==4,"saved toggle retries without a ready plate")
cv.nameplateShowFriendlyPlayerPets="0"
listed={replacement}
assert(timers[2][1]==.6);timers[2][2]()
assert(bar.shown and cv.nameplateShowFriendlyPlayerPets=="1","late Plater setting and plate are reconciled without toggling")
AT.db.petBarEnabled=false;AT.RefreshPetBar()
timers[4][2]();assert(not bar.shown and cv.nameplateShowFriendlyPlayerPets=="0","stale startup callback cannot re-enable disabled bar")
-- A stock plate can be returned by exact pet lookup before its Lua fields
-- exist. Test both initial display and continued movement with no token.
local stockPet=plate(nil)
stockPet.GetCenter=function()return 450 end
stockPet.GetTop=function()return 320 end
stockPet.GetEffectiveScale=function()return 1 end
stockPet.UnitFrame=stock(.89)
direct,listed=stockPet,{stockPet,other}
AT.db.petBarEnabled=true
AT.RefreshPetBar()
assert(bar.shown and bar.point[4]==450,"exact outdoor pet lookup recovers stock plates without Lua fields")
stockPet.GetCenter=function()return 465 end
watcher.onUpdate(watcher,.05)
assert(bar.shown and bar.point[4]==465,"movement does not drop an exact stock pet plate")
direct=nil;listed={other}
watcher.onEvent(watcher,"NAME_PLATE_UNIT_REMOVED","nameplate14")
assert(not bar.shown and stockPet.UnitFrame.a==.89,"restore stock art when provisional plate is removed")
direct=ownPlayerPlate
AT.RefreshPetBar()
assert(not bar.shown,"explicit player ownership must override an inconsistent pet lookup")
direct,listed=stockPet,{stockPet,other}
watcher.onEvent(watcher,"PLAYER_ENTERING_WORLD")
cv.nameplateShowFriendlyPlayerPets="0"
timers={}
watcher.onEvent(watcher,"CVAR_UPDATE","nameplateShowFriendlyPlayerPets")
assert(#timers==4)
timers[1][2]()
assert(cv.nameplateShowFriendlyPlayerPets=="1" and bar.shown,"recover when another addon resets the category after startup")
AT.db.petBarEnabled=false
AT.RefreshPetBar()
for _,key in ipairs(writes) do assert(key=="nameplateShowFriendlyPlayerPets") end
print("PASS Pet Bar: bright green and red threshold, exact pet anchor, pet-only category lease and restoration, confirmed friendly pet filtering and instance guards")


local ownWatcher,ownBar=watcher,bar
local sameNamePlayer,sameNameNPC,named2,unnamed=plate("nameplate15"),plate("nameplate16"),plate("nameplate17"),plate("nameplate18")
local names={nameplate9="Cat",nameplate10="Cat",nameplate15="Cat",nameplate16="Cat",nameplate17="Cat",nameplate18="Catalyst"}
local teamHealth={nameplate9=49,nameplate17=75,nameplate18=100}
local g=UnitGUID
function UnitGUID(token)
    if token=="nameplate17" or token=="nameplate18" then return "Pet-0-0-0-0-22-"..token end
    return g(token)
end
function UnitIsPlayer(token)return token=="nameplate15" end
function UnitIsOtherPlayersPet(token)return token=="nameplate9" or token=="nameplate10" end
function UnitCanAttack(_,token)return token=="nameplate10" end
function UnitName(token)return token=="pet" and sample.name or names[token] end
function UnitHealth(token)return token=="pet" and sample.health or teamHealth[token] end
function UnitHealthMax(token)return 100 end
local barsByPlate={}
local originalCreate=CreateFrame
function CreateFrame(kind,...)
    local f=originalCreate(kind,...)
    if kind=="StatusBar" then
        local setPoint=f.SetPoint
        function f:SetPoint(point,owner,...)setPoint(self,point,owner,...);if owner~=UIParent then barsByPlate[owner]=self end end
    end
    return f
end
sample.present=false
listed={other,enemy,npc,sameNamePlayer,sameNameNPC,named2,unnamed}
local applied=AT.SetFriendlyPetBarNames(" CAT, cat,, Other Name ")
assert(applied=="CAT, Other Name" and AT.db.petBarEnabled==false)
local namedWatcher=watcher
assert(namedWatcher~=ownWatcher and other.UnitFrame.a==0)
assert(barsByPlate[other].value==49 and barsByPlate[other].red and barsByPlate[other].petName.text=="Cat")
-- Observer has no local pet or owner addon. A paladin's known spells decide.
local catEffects={{dispelName="Magic",icon=92},{dispelName="Poison",icon=91}}
C_UnitAuras={GetAuraDataByIndex=function(u,i)if u=="nameplate9" then return catEffects[i] end end}
IsPlayerSpell=function(id)return id==1152 end
ownWatcher.onEvent(ownWatcher,"SPELLS_CHANGED")
local catIcon=barsByPlate[other].dispel
assert(catIcon.shown and catIcon.texture==91 and not barsByPlate[named2].dispel)
IsPlayerSpell=function(id)return id==4987 end
ownWatcher.onEvent(ownWatcher,"SPELLS_CHANGED")
assert(catIcon.shown and catIcon.texture==92)
IsPlayerSpell=function(id)return id==136 or id==19572 end
ownWatcher.onEvent(ownWatcher,"PLAYER_TALENT_UPDATE")
assert(not catIcon.shown,"Improved Mend cannot cleanse someone else's Cat")
catEffects={}
ownWatcher.onEvent(ownWatcher,"UNIT_AURA","nameplate9")
assert(not catIcon.shown)
IsPlayerSpell=nil;C_UnitAuras=nil;ownWatcher.onEvent(ownWatcher,"SPELLS_CHANGED")
assert(barsByPlate[named2].value==75 and barsByPlate[named2].green==1)
assert(not barsByPlate[enemy] and not barsByPlate[sameNamePlayer] and not barsByPlate[sameNameNPC] and not barsByPlate[unnamed])
AT.db.petBarShowPercent=false
AT.db.petBarWidth=112
AT.db.petBarHeight=14
teamHealth.nameplate9=70
AT.RefreshPetBar()
assert(barsByPlate[other].value==70 and barsByPlate[other].label.text=="" and barsByPlate[other].width==112 and barsByPlate[other].height==14)
assert(barsByPlate[named2].label.text=="" and barsByPlate[named2].width==112 and barsByPlate[named2].height==14)
teamHealth.nameplate9=10
namedWatcher.onUpdate(namedWatcher,.15)
assert(barsByPlate[other].value==10 and barsByPlate[other].red and barsByPlate[other].label.text=="")
namedWatcher.onEvent(namedWatcher,"NAME_PLATE_UNIT_REMOVED","nameplate9")
assert(not barsByPlate[other].shown and not barsByPlate[other].point and other.UnitFrame.a==.72)
listed={named2,unnamed}
names.nameplate17="Not Cat"
namedWatcher.onUpdate(namedWatcher,.15)
assert(not barsByPlate[named2].shown and not barsByPlate[named2].point)
AT.SetFriendlyPetBarNames("")
assert(cv.nameplateShowFriendlyPlayerPets=="0" and not namedWatcher.onUpdate and not next(namedWatcher.events))
sample.present=true; sample.name="Ash"; sample.health=81
direct=stockPet;listed={stockPet}
AT.db.petBarEnabled=true
AT.RefreshPetBar()
assert(ownBar.shown and ownBar.value==81 and ownBar.width==112 and ownBar.height==14 and ownBar.label.text=="","appearance settings apply to own pet too")
AT.db.petBarShowPercent=true
AT.RefreshPetBar()
assert(ownBar.label.text=="81%")
print("PASS named friendly pets: optional exact list, multiple matches, update/removal, enemy and same-name NPC/player exclusion, and shared size/percentage settings")


local dist="15"
local rangeWrites={}
local get,set=C_CVar.GetCVar,C_CVar.SetCVar
function C_CVar.GetCVar(k) if k=="nameplateMaxDistance" then return dist end return get(k) end
function C_CVar.SetCVar(k,v)
    if k=="nameplateMaxDistance" then
        rangeWrites[#rangeWrites+1]=v
        dist=("%0.6f"):format(math.min(40,tonumber(v)))
    else set(k,v) end
end
AT.db.petBarEnabled=false
sample.present=false
names.nameplate17="Ember";names.nameplate9="Cat"
listed={other,named2}
AT.SetFriendlyPetBarNames("Cat")
AT.SetFriendlyPetBarNames("Ember, cat",true)
assert(AT.GetFriendlyPetBarCount()==2 and AT.db.petBarFriendlyNames=="Cat, Ember")
assert(barsByPlate[other].shown and barsByPlate[named2].shown and #rangeWrites==0)
AT.db.petBarExtendedRange=true
AT.RefreshPetBar()
assert(tonumber(dist)==40 and rangeWrites[1]=="45" and AT.db.petBarRangeLease.prior==15 and AT.db.petBarRangeLease.applied==40)
dist="27"
AT.RefreshPetBar()
assert(dist=="27" and #rangeWrites==1,"never fight a later external distance edit")
AT.db.petBarExtendedRange=false;AT.RefreshPetBar()
assert(dist=="27" and not AT.db.petBarRangeLease)
AT.db.petBarExtendedRange=true;AT.RefreshPetBar()
assert(tonumber(dist)==40 and AT.db.petBarRangeLease.prior==27)
combat=true
AT.SetFriendlyPetBarNames("")
assert(tonumber(dist)==40,"do not touch range in combat")
combat=false
ownWatcher.onEvent(ownWatcher,"PLAYER_REGEN_ENABLED")
assert(tonumber(dist)==27 and not AT.db.petBarRangeLease)
local saved={petBarFriendlyNames="Cat, Ember",enabled=true,petBarEnabled=false}
local fresh={db=saved}
assert(loadfile("NQT/PetBar.lua"))("NQT",fresh)
fresh.InitPetBar()
assert(fresh.GetFriendlyPetBarCount()==2 and barsByPlate[other].shown and barsByPlate[named2].shown,"saved distinct names restored at init")
print("PASS per-name Add keeps saved settings; two different saved pets restored at startup; supported range request, clamp and reversible lease")


-- Duplicate native/Plater visuals must be replaced only for the confirmed pet.
local baseStock=stock(.79)
local platerHealth=stock(.86)
local platerName=stock(.92)
local platerParent=stock(.83)
local restricted=stock(.76,true)
platerParent.healthBar=platerHealth
platerParent.actorLevel=restricted
platerParent.unitName=platerName
other.UnitFrame,other.unitFramePlater=baseStock,platerParent
local byToken={}
function hooksecurefunc(o,k,fn)
    local old=o[k]
    o[k]=function(self,...)
        old(self,...)
        fn(self,...)
    end
    byToken[o]=true
end
fresh.RefreshPetBar()
assert(baseStock.a==0 and platerHealth.a==0 and platerName.a==0 and byToken[platerHealth])
assert(platerParent.a==.83 and restricted.a==.76 and enemy.UnitFrame.a==.9 and npc.UnitFrame.a==.8)
platerHealth:SetAlpha(.64)
assert(platerHealth.a==0,"Plater alpha updates cannot flash the duplicate health bar")
teamHealth.nameplate9=nil
watcher.onUpdate(watcher,.15)
assert(baseStock.a==.79 and platerHealth.a==.64 and platerName.a==.92,"leave native visuals when custom health is not displayable")
teamHealth.nameplate9=49
watcher.onUpdate(watcher,.15)
assert(baseStock.a==0 and platerHealth.a==0 and platerName.a==0)
names.nameplate9="Different pet"
platerHealth:SetAlpha(.58)
assert(platerHealth.a==.58,"never suppress a recycled nameplate after it stops matching")
watcher.onUpdate(watcher,.15)
assert(baseStock.a==.79 and platerHealth.a==.58 and platerName.a==.92)
names.nameplate9="Cat"
watcher.onUpdate(watcher,.15)
assert(platerHealth.a==0 and baseStock.a==0)
fresh.SetFriendlyPetBarNames("")
assert(platerHealth.a==.58 and baseStock.a==.79 and platerName.a==.92)
print("PASS named pet duplicate health/name art suppression and safe restoration, including Plater alpha updates, missing health, restricted art, and recycle")
