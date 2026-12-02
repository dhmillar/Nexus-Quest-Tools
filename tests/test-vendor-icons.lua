local AT={db={},LevelGuideNPCServices={[20]={{3,0,.5,.5,"John Smith"},{6,0,.4,.4,"Serena"},{4,0,.3,.3,"Alda"}}}}
local npcs,plates,overlays,queue={},{},{},{}
local event
local cvars,combat,instance={nameplateShowFriendlyNpcs="0",nameplateShowFriends="0"},false,false
function GetCVar(k)return cvars[k] end
function SetCVar(k,v) assert(not combat);cvars[k]=v end
function InCombatLockdown()return combat end
function IsInInstance()return instance end
UIParent={}
local function no()end
local function texture()
    return {SetSize=function(self,w,h)self.w,self.h=w,h end,SetPoint=function(self,edge,owner,point,x,y)self.point={edge,owner,point,x,y}end,
        ClearAllPoints=no,SetTexCoord=function(self,...)self.uv={...}end,SetVertexColor=function(self,...)self.tint={...}end,SetColorTexture=no,SetTextColor=function(self,...)self.color={...}end,
        SetFont=function(self,_,sz)self.fontSize=sz end,SetText=function(self,s)self.text=s end,
        Show=function(self)self.shown=true end,Hide=function(self)self.shown=false end,IsShown=function(self)return self.shown end,
        SetTexture=function(self,value)self.texture=value;return true end}
end
function CreateFrame(_,_,parent)
    local f={parent=parent,SetPoint=function(self,_,owner) if owner then self.anchor=owner;overlays[owner]=self end end,ClearAllPoints=no,EnableMouse=no,SetFrameLevel=no,SetSize=no,arts={},registered={},RegisterEvent=function(self,e)self.registered[e]=true end,
        UnregisterEvent=function(self,e)self.registered[e]=nil end,
        Show=function(self)self.shown=true end,Hide=function(self)self.shown=false end,IsShown=function(self)return self.shown end,
        CreateTexture=function(self,_,kind)local t=texture();if kind=="ARTWORK" then self.arts[#self.arts+1]=t else self.borders=self.borders or {};self.borders[#self.borders+1]=t end;return t end,
        CreateFontString=function(self)
          local t=texture();self.labels=self.labels or {};self.labels[#self.labels+1]=t;return t
        end,
        SetScript=function(self,key,script)if key=="OnUpdate" then self.update=script else self.event=script end end}
    if not parent then event=f end
    return f
end
local function npc(id,name,title,flags)
    local token="nameplate"..id
    flags=flags or {}
    local unit={name=name,title=title,flags=flags}
    local plate={unitToken=token,IsForbidden=function()return flags.forbidden==true end,GetFrameLevel=function()return 5 end}
    npcs[token],plates[token]=unit,plate
    return token,plate,unit
end
function UnitExists(t)return npcs[t]~=nil end
function UnitIsPlayer(t)if not npcs[t].flags.legacy then return npcs[t].flags.player==true end end
function UnitIsDeadOrGhost(t)if not npcs[t].flags.legacy then return npcs[t].flags.dead==true end end
function UnitCanAttack(_,t)return npcs[t].flags.hostile==true or npcs[t].flags.neutral==true end
function UnitPlayerControlled(t)return npcs[t].flags.playerPet==true end
function UnitReaction(t)return npcs[t].flags.hostile and 3 or npcs[t].flags.neutral and 4 or 5 end
function UnitName(t)return npcs[t].name end
local SECRET={}
function issecretvalue(v)return v==SECRET end
function UnitGUID(t)
    local flag=npcs[t].flags
    return flag.secret and SECRET or flag.pet and "Pet-0-0-0-0-99-00001" or "Creature-0-0-0-0-88-00002"
end
C_TooltipInfo={GetUnit=function(token)
    local n=npcs[token]; if not n.title then return end
    return {lines={{leftText=n.name},{leftText=n.title},{leftText="Quest: vendor trainer repair"}}}
end}
C_NamePlate={GetNamePlateForUnit=function(t)return plates[t] end,GetNamePlates=function()
    if cvars.nameplateShowFriendlyNpcs~="1" or cvars.nameplateShowFriends~="1" then return {} end
    local result={}
    for _,p in pairs(plates) do result[#result+1]=p end
    return result
end}
C_Timer={After=function(_,fn)queue[#queue+1]=fn end}
local function check(plate,icon,num)
    local f=overlays[plate];assert(f and f.shown,"no overlay")
    assert(f.parent==UIParent and f.anchor==plate,"must attach without inheriting nameplate opacity")
    local art=f.arts[num or 1]
    assert(art.shown and art.w==(AT.db.vendorIconSize or 34) and art.texture:match(icon.."$"),art.texture or "texture missing")
end
local rem,p=npc(1,"Ruben","Trade Supplies")
local flightToken,flightPlate,flightUnit=npc(49,"Green Boots","Flight Master")
local _,p2=npc(2,"Lynnia","Reagents & Repairs")
local _,p3=npc(3,"Ursula","|cffffffff<Hunter Trainer>|r")
local _,p4=npc(4,"Uriah","Engineering Trainer")
local _,p5=npc(5,"Berthan","Gunsmith")
local _,p6=npc(6,"Bernard","Bowyer")
local _,hidden=npc(7,"Vendor","General Goods",{forbidden=true})
local _,pet=npc(8,"Vendor","General Goods",{pet=true})
local _,hostile=npc(9,"Vendor","General Goods",{hostile=true})
local _,known=npc(10,"John Smith","")
local _,uncertain=npc(11,"Nobody","Level 20")
local retry,delayed,retryUnit=npc(12,"Yara",nil)
local _,pl=npc(13,"Player","General Goods",{player=true})
local _,sec=npc(14,"Malla","Alchemy Trainer",{secret=true})
local _,vendor=npc(15,"Serena",nil)
local _,class=npc(16,"Alda",nil)
local _,savanne=npc(17,"Savanne",nil,{legacy=true})
local _,harklane=npc(18,"Harklane",nil)
local _,recycled=npc(19,"Quiet Villager",nil)
harklane.unitFramePlater={ActorNameSpecial={GetText=function()return "Harklane" end},ActorTitleSpecial={GetText=function()return "<Fish Vendor>" end,IsShown=function()return true end}}
recycled.unitFramePlater=harklane.unitFramePlater
function C_TooltipInfo.GetHyperlink(link)
    if link=="unit:Creature-0-0-0-0-89-00003" then
        return {lines={{leftText="Savanne"},{leftText="Fishing Supplies"}}}
    end
end
local old=UnitGUID
function UnitGUID(t) if t=="nameplate17" then return "Creature-0-0-0-0-89-00003" end return old(t) end
assert(loadfile("NQT/ForeverTownPins.lua"))("NQT",AT)
assert(loadfile("NQT/Core.lua"))("NQT",AT)
assert(loadfile("NQT/VendorIcons.lua"))("NQT",AT)
AT.InitVendorIcons()
assert(cvars.nameplateShowFriendlyNpcs=="0" and cvars.nameplateShowFriends=="0","default must not shift stock NPC positions")
cvars.nameplateShowFriends="1" -- user enables native friendly nameplates independently
AT.db.vendorIconsExpandNPCs=true
AT.RefreshVendorIcons()
assert(cvars.nameplateShowFriendlyNpcs=="1" and cvars.nameplateShowFriends=="1","explicit expansion exposes more NPC anchors")
check(savanne,"INV_Fishingpole_02");check(harklane,"INV_Misc_Fish_02");assert(not overlays[recycled])
check(p,"INV_Crate_01")
local boot=overlays[flightPlate].arts[1]
assert(boot.texture:match("Tracking\\FlightMaster$") and boot.shown)
assert(boot.w>overlays[p].arts[1].w and boot.uv[1]==0 and boot.uv[2]==1 and boot.tint[2]>boot.tint[1])
flightUnit.title="General Goods"
event:event("NAME_PLATE_UNIT_REMOVED",flightToken)
event:event("NAME_PLATE_UNIT_ADDED",flightToken)
check(flightPlate,"INV_Crate_01")
assert(boot.uv[1]==.07 and boot.tint[1]==1,"restores crop and white tint when the icon is reused")
assert(not overlays[p].labels and overlays[p].borders[1].point[2]==overlays[p] and overlays[p].borders[1].point[3]=="TOP" and overlays[p].borders[1].point[4]==0)
check(p2,"INV_Misc_Dust_02");check(p2,"Trade_BlackSmithing",2)
check(p3,"INV_Weapon_Bow_07")
check(p4,"Trade_Engineering")
check(p5,"INV_Ammo_Bullet_01");check(p6,"INV_Ammo_Arrow_02")
check(known,"Trade_BlackSmithing");check(sec,"Trade_Alchemy")
check(vendor,"INV_Misc_Bag_10");check(class,"INV_Misc_Book_11")
for _,guarded in ipairs({hidden,pet,hostile,uncertain,pl,delayed}) do assert(not overlays[guarded]) end
retryUnit.title="Tailoring Trainer"
for _,fn in ipairs(queue) do fn() end
check(delayed,"Trade_Tailoring")
event:event("NAME_PLATE_UNIT_REMOVED",rem);assert(not overlays[p].shown)
event:event("NAME_PLATE_UNIT_ADDED",rem);check(p,"INV_Crate_01")
AT.db.vendorIcons=false;AT.RefreshVendorIcons()
assert(cvars.nameplateShowFriendlyNpcs=="0" and cvars.nameplateShowFriends=="1","restore only the NPC switch NQT changed")
for _,f in pairs(overlays) do assert(not f.shown) end
AT.db.vendorIcons=true;AT.RefreshVendorIcons()
check(p,"INV_Crate_01")
AT.db.enabled=false;AT.RefreshVendorIcons();assert(not overlays[p].shown)
print("PASS overhead vendor icons default on, service roles, plate visibility and recycling, per-option disable, protected frames ignored")
local verified,fake,repair
local verifiedToken
verifiedToken,verified=npc(20,"Marla Bell",nil)
_,fake=npc(21,"Marla Bell",nil)
_,repair=npc(22,"Localized Repair Name",nil)
assert(loadfile("NQT/NQTDB.lua"))("NQT",AT)
local db=AT.NQTDB.VerifiedVendorServices
assert(not db[256575],"a Basket of Textile Supplies is not an NPC")
assert(db[272437][2]=="Reagent Vendor" and db[263440][4])
local faction="Alliance"
function UnitFactionGroup()return faction end
-- Load exact observed role data before first classification with an ID.
local pre=UnitGUID
function UnitGUID(t)
    if t=="nameplate20" then return "Creature-0-0-0-0-272437-00121" end
    if t=="nameplate22" then return "Creature-0-0-0-0-263440-00122" end
    return pre(t)
end
AT.db.enabled=true;AT.RefreshVendorIcons()
check(verified,"INV_Misc_Dust_02")
assert(not overlays[fake] and not overlays[repair],"ID and faction gates")
faction="Horde";AT.RefreshVendorIcons()
assert(not overlays[verified].shown and not overlays[fake])
check(repair,"Trade_BlackSmithing")
event:event("NAME_PLATE_UNIT_REMOVED",verifiedToken)
assert(not overlays[verified].shown)
print("PASS exact vendor-ID fallback, faction, localized name, reagent/repair art, and no same-name alias")
local _,rogue=npc(23,"Localized NPC",nil)
local _,smith=npc(24,"Alphonse Dumas",nil)
local _,weapon=npc(25,"Woo Ping",nil)
local _,decoy=npc(26,"Woo Ping",nil)
local prevGUID=UnitGUID
function UnitGUID(t)
    if t=="nameplate23" then return "Creature-0-0-0-0-3170-00123" end
    if t=="nameplate24" then return "Creature-0-0-0-0-259250-00124" end
    if t=="nameplate25" then return "Creature-0-0-0-0-11867-00125" end
    return prevGUID(t)
end
AT.RefreshVendorIcons()
check(rogue,"Ability_Rogue_SliceDice")
assert(not overlays[smith] and not overlays[weapon] and not overlays[decoy])
faction="Alliance";AT.RefreshVendorIcons()
check(smith,"INV_Hammer_20");check(weapon,"INV_Sword_04")
assert(not overlays[rogue].shown and not overlays[decoy])
print("PASS actual verified trainer ID art without a subtitle: rogue, blacksmith, weapon trainer, faction and same-name decoy")

local live,livePlate,unit=npc(27,"Vendor Without Subtitle",nil)
local decoy,decoyPlate=npc(28,"Vendor Without Subtitle",nil)
local blocked,blockedPlate=npc(29,"Vendor Without Subtitle",nil,{forbidden=true})
local oldGUID=UnitGUID
function UnitGUID(t)
 if t==live or t==blocked or t=="npc" then return "Creature-0-0-0-0-301123-00001" end
 if t==decoy then return "Creature-0-0-0-0-301124-00001" end
 return oldGUID(t)
end
event:event("NAME_PLATE_UNIT_ADDED",live)
event:event("NAME_PLATE_UNIT_ADDED",decoy)
event:event("NAME_PLATE_UNIT_ADDED",blocked)
assert(not overlays[livePlate] and not overlays[decoyPlate])
event:event("MERCHANT_SHOW")
assert(not overlays[livePlate],"no current merchant NPC, must not learn target or name")
npcs.npc=unit
local repairs=false
function CanMerchantRepair()return repairs end
event:event("MERCHANT_SHOW")
check(livePlate,"INV_Misc_Bag_10")
assert(not overlays[decoyPlate] and not overlays[blockedPlate])
repairs=true
event:event("MERCHANT_SHOW")
check(livePlate,"Trade_BlackSmithing")
event:event("NAME_PLATE_UNIT_REMOVED",live)
assert(not overlays[livePlate].shown)
npcs.npc=nil
event:event("NAME_PLATE_UNIT_ADDED",live)
check(livePlate,"Trade_BlackSmithing")
assert(not overlays[decoyPlate])
print("PASS native merchant interaction immediately identifies exact previously uncatalogued vendor and repairs, without same-name, forbidden plate or missing-NPC aliases")


-- A stock frame can already exist when the addon initializes without
-- exposing a token (or with a stale token from the previous pool owner).
local bareToken,bare=npc(30,"Bare Stock Vendor","General Goods")
local staleToken,stale=npc(31,"Recycled Stock Trainer","Engineering Trainer")
local _,nonVendor=npc(33,"Civilian","General Goods",{player=true})
bare.unitToken=nil
stale.unitToken=bareToken
nonVendor.unitToken=nil
local cvarWrites,reads=0,0
local origSet=SetCVar
function SetCVar(...)cvarWrites=cvarWrites+1;return origSet(...)end
local lookup=C_NamePlate.GetNamePlateForUnit
C_NamePlate.GetNamePlateForUnit=function(t)reads=reads+1;return lookup(t) end
AT.RefreshVendorIcons()
check(bare,"INV_Crate_01");check(stale,"Trade_Engineering")
assert(not overlays[nonVendor] and cvarWrites==0 and reads<=120,"bounded initial recovery with player and settings safeguards")
event:event("NAME_PLATE_UNIT_REMOVED",bareToken);assert(not overlays[bare].shown)
print("PASS rediscovered stock vendor/trainer frames with missing and stale tokens, without changing nameplate settings")

-- The native pool can reassign a plate before sending the old token's
-- removal. Either ordering must leave only the current NPC's service icon.
local oldToken,shared=npc(34,"First Vendor","General Goods")
local newToken=npc(35,"Second Vendor","Reagents")
event:event("NAME_PLATE_UNIT_ADDED",oldToken)
check(shared,"INV_Crate_01")
plates[oldToken]=nil;plates[newToken]=shared
event:event("NAME_PLATE_UNIT_ADDED",newToken)
check(shared,"INV_Misc_Dust_02")
event:event("NAME_PLATE_UNIT_REMOVED",oldToken)
check(shared,"INV_Misc_Dust_02")
local civilian=npc(36,"Quiet Civilian",nil)
plates[newToken]=nil;plates[civilian]=shared
event:event("NAME_PLATE_UNIT_ADDED",civilian)
assert(not overlays[shared].shown,"recycled non-vendor kept old icon while removal was pending")
event:event("NAME_PLATE_UNIT_REMOVED",newToken)
assert(not overlays[shared].shown)
print("PASS vendor overlays survive out-of-order native pool rewiring without leaking onto civilians")

local _, innByTitle=npc(37,"A Friendly Host","<Innkeeper>")
local _, innByName=npc(38,"Innkeeper Moore",nil)
local _, innByID=npc(39,"Localized Host",nil)
local _, invalidInn=npc(40,"Innkeeper Enemy",nil,{hostile=true})
local currentID=UnitGUID
function UnitGUID(t)
    if t=="nameplate39" then return "Creature-0-0-0-0-295-00039" end
    return currentID(t)
end
local titleLabel={GetText=function()return "A Friendly Host" end,IsShown=function()return true end}
innByTitle.UnitFrame={name=titleLabel}
local staleLabel={GetText=function()return "Some Other NPC" end,IsShown=function()return true end}
innByID.unitFramePlater={ActorNameSpecial=staleLabel}
AT.RefreshVendorIcons()
check(innByTitle,"INV_Misc_Rune_01")
check(innByName,"INV_Misc_Rune_01")
check(innByID,"INV_Misc_Rune_01")
assert(not overlays[titleLabel] and not overlays[staleLabel] and not overlays[invalidInn])
event:event("NAME_PLATE_UNIT_REMOVED","nameplate37")
assert(not overlays[innByTitle].shown)
print("PASS innkeeper service via subtitle, NPC name, or verified ID; aligns with live name and excludes stale name and hostile NPC")

local nativeWrites=0
local function native(text,alpha)
    local function unexpected() nativeWrites=nativeWrites+1 end
    return {point={"CENTER","STOCK",0,-16},alpha=alpha,GetAlpha=function(self)return self.alpha end,
        GetText=function()return text end,IsVisible=function()return true end,
        SetAlpha=unexpected,SetPoint=unexpected,ClearAllPoints=unexpected,SetFont=unexpected,
        Hide=unexpected,Show=unexpected,SetText=unexpected}
end
local stockName,nativeHealth,nativeTitle=native("Mardrack Greenwell",1),native(nil,.7),native("Food & Drink",1)
local food,foodPlate=npc(41,"Mardrack Greenwell","<Food & Drink>")
local stable,stablePlate=npc(42,"Ainarius","<Stable Master>")
local cloth,clothPlate=npc(43,"Dulciea Frostmoon","<Cloth Armor Merchant>")
local war,warPlate=npc(44,"A Warrior Trainer","Warrior Trainer")
foodPlate.UnitFrame={name=stockName,healthBar=nativeHealth,title=nativeTitle}
for _,t in ipairs({food,stable,cloth,war})do event:event("NAME_PLATE_UNIT_ADDED",t)end
check(foodPlate,"INV_Misc_Food_11");check(stablePlate,"Ability_Hunter_BeastCall")
check(clothPlate,"INV_Chest_Cloth_21");check(warPlate,"INV_Sword_27")
assert(stockName.alpha==1 and nativeHealth.alpha==.7 and nativeTitle.alpha==1 and nativeWrites==0,"do not change any native label or health bar")
local f=overlays[foodPlate]
AT.db.vendorIconSize=57
AT.RefreshVendorIconSizes()
check(foodPlate,"INV_Misc_Food_11")
assert(not f.labels and f.borders[1].point[2]==stockName and f.borders[1].point[3]=="TOP")
event:event("NAME_PLATE_UNIT_REMOVED",food)
assert(stockName.alpha==1 and nativeHealth.alpha==.7 and nativeTitle.alpha==1 and nativeWrites==0 and not f.shown,"removing the overlay never touches native artwork")
AT.db.vendorIcons=false; AT.RefreshVendorIcons()
cvars.nameplateShowFriends="1" -- user or another addon already turned this on
combat=true; AT.db.vendorIcons=true; AT.RefreshVendorIcons()
assert(cvars.nameplateShowFriendlyNpcs=="0","do not touch restricted settings in combat")
combat=false; event:event("PLAYER_REGEN_ENABLED")
assert(cvars.nameplateShowFriendlyNpcs=="1")
AT.db.vendorIcons=false; AT.RefreshVendorIcons()
assert(cvars.nameplateShowFriendlyNpcs=="0" and cvars.nameplateShowFriends=="1","leave pre-enabled client setting alone")
print("PASS Plater-free NPC anchors, centered type-specific service icons, icon sizing and untouched native regions")

local petTrainer,petTrainerPlate=npc(45,"Karrina Mekenda",nil)
local rider,riderPlate=npc(46,"Velma Warnam",nil)
local portal,portalPlate=npc(47,"Lexington Mortaim",nil)
local stocker,stockerPlate=npc(48,"Kalsey Sanden",nil)
local wental,wentalPlate=npc(49,"Bartender Wental","Food and Drinks")
local earlier=UnitGUID
function UnitGUID(t)
    local id=({[petTrainer]=2879,[rider]=4773,[portal]=2492,[stocker]=256731,[wental]=5620})[t]
    return id and ("Creature-0-0-0-0-"..id.."-00033") or earlier(t)
end
AT.db.vendorIcons=true;AT.RefreshVendorIcons()
check(petTrainerPlate,"Ability_Hunter_Pet_Wolf")
check(stockerPlate,"INV_Scroll_03");check(wentalPlate,"INV_Misc_Food_11")
faction="Horde";AT.RefreshVendorIcons()
check(riderPlate,"Spell_Nature_Swiftness");check(portalPlate,"Spell_Arcane_PortalStormWind")
assert(not overlays[petTrainerPlate].shown)
print("PASS exact role data picks distinct pet, portal, riding, recipe and plural food art even when client subtitles are absent")

do
    AT.db.enabled=true
    AT.db.vendorIcons=true
    combat,instance=false,false
    local unitId,plate=npc(38,"Questing Smith","Blacksmithing Supplies")
    local prior=UnitGUID
    function UnitGUID(token) if token==unitId then return "Creature-0-0-0-0-9191-00001" end return prior(token) end
    local markerVisible=true
    local atlas="Quest-Available"
    plate.UnitFrame={QuestIcon={IsVisible=function()return markerVisible end,GetAtlas=function()return atlas end}}
    local liveOffer=false
    local ready=false
    C_Map={GetBestMapForUnit=function()return 20 end}
    C_QuestLog={
        GetQuestsOnMap=function()return liveOffer and {{questID=30,isQuestStart=true,questGiverName="Questing Smith"}} or {} end,
        GetNumQuestLogEntries=function()return 1 end,
        GetInfo=function()return {questID=31}end,
        ReadyForTurnIn=function()return ready end,
    }
    function UnitFactionGroup()return "Alliance"end
    AT.ForeverVerifiedEndpointReferences={[31]={{20,.5,.5,1,9191,1,"Questing Smith"}}}
    event:event("NAME_PLATE_UNIT_ADDED",unitId)
    local f=assert(overlays[plate])
    local function hasSide(expected)
        assert(f.shown and not f.labels and nativeWrites==0)
        assert(f.borders[1].point[1]==(expected and "RIGHT" or "BOTTOM"))
        local name=plate.UnitFrame.name
        assert(f.borders[1].point[2]==(name or f))
        assert(f.borders[1].point[3]==(expected and (name and "LEFT" or "CENTER") or "TOP"))
        if expected and not name then assert(f.borders[1].point[4]<-30) end
    end
    hasSide(true)
    local stock=native("Questing Smith",1)
    local originalAnchor=stock.point
    plate.UnitFrame.name=stock
    event:update(.4);hasSide(true) -- late native region is discovered without a quest change
    AT.db.vendorIconSize=64
    AT.RefreshVendorIconSizes()
    hasSide(true)
    AT.db.vendorIconSize=34
    atlas="Quest-TurnIn";event:update(.4);hasSide(true)
    atlas="Quest-Objective";event:update(.4);hasSide(false)
    assert(stock.point==originalAnchor and stock.alpha==1,"losing the quest marker moves only the vendor icon")
    plate.UnitFrame.name=nil
    event:update(.4);hasSide(false) -- client-drawn label fallback
    markerVisible=false
    liveOffer=true;event:event("QUEST_LOG_UPDATE");event:update(.4);hasSide(true)
    liveOffer=false;ready=true;event:event("QUEST_LOG_UPDATE");event:update(.4);hasSide(true)
    ready=false;event:event("QUEST_TURNED_IN");event:update(.4);hasSide(false)
    assert(markerVisible==false,"NQT does not change the native marker")
    print("PASS vendor icons yield left of the name for visible offer/turn-in markers, qualified native offers and verified ready quests")
end

do
    local unitId,plate=npc(39,"Marin Noggenfogger","Trade Supplies")
    local prior=UnitGUID
    function UnitGUID(token) if token==unitId then return "Creature-0-0-0-0-7564-00001" end return prior(token) end
    local level,held,ready=49,nil,false
    local completed={}
    C_Map.GetBestMapForUnit=function()return 1446 end
    C_QuestLog={
        GetQuestsOnMap=function()return {}end,
        IsOnQuest=function(id)return held==id end,
        IsQuestFlaggedCompleted=function(id)return completed[id]==true end,
        GetNumQuestLogEntries=function()return held and 1 or 0 end,
        GetInfo=function()return {questID=held}end,
        ReadyForTurnIn=function()return ready end,
    }
    function UnitLevel()return level end
    local function update(mark)
        event:event("QUEST_LOG_UPDATE");event:update(.4)
        assert(overlays[plate].borders[1].point[3]==(mark and "CENTER" or "TOP"))
    end
    event:event("NAME_PLATE_UNIT_ADDED",unitId)
    update(true)
    level=43;update(false)
    level=49;held=2605;update(false)
    assert(AT.ObservedQuestTurnIns[2605][1][5]==7564)
    ready=true;update(true)
    held=nil;ready=false;completed[2605]=true;update(false)
    completed[2661]=true;update(true)
    completed[2662]=true;update(false)
    print("PASS Marin #7564 with no readable icon or native map offer: first offer, in-progress, turn-in, gated follow-up, chain completed")
end

do
    local a,angler=npc(60,"Katoom the Angler",nil)
    local b,neutral=npc(61,"Baelann Swiftcurrent",nil)
    local c,subtitle=npc(62,"The Old Angler","Fishing Instructor")
    local d,ordinary=npc(63,"The Old Fisherman","Fisherman")
    local e,alias=npc(64,"Baelann Swiftcurrent",nil)
    local oldGUID,oldFaction=UnitGUID,UnitFactionGroup
    local ids={[a]=14740,[b]=257008,[e]=889999}
    local side="Alliance"
    function UnitFactionGroup() return side end
    function UnitGUID(token) return ids[token] and ("Creature-0-0-0-0-"..ids[token].."-00001") or oldGUID(token) end
    for _,token in ipairs({a,b,c,d,e}) do event:event("NAME_PLATE_UNIT_ADDED",token) end
    assert(not overlays[angler],"do not grant an opposing-faction service")
    check(neutral,"Trade_Fishing")
    check(subtitle,"Trade_Fishing")
    assert(not overlays[ordinary] and not overlays[alias],"a bare title or same-name decoy is not training evidence")
    side="Horde";event:event("NAME_PLATE_UNIT_ADDED",a);check(angler,"Trade_Fishing")
    assert(not overlays[angler].labels and not overlays[neutral].labels,"native names stay untouched")
    UnitGUID,UnitFactionGroup=oldGUID,oldFaction
    print("PASS known fishing trainer IDs without subtitles, explicit instructor titles, and non-trainer exclusions")
end

do
    AT.db.vendorIcons=true;AT.db.vendorIconsExpandNPCs=nil
    cvars.nameplateShowFriendlyNpcs,cvars.nameplateShowFriends="1","1"
    AT.db.vendorNameplateLease={nameplateShowFriendlyNpcs=true,nameplateShowFriends=true}
    AT.db.friendlyNames=true
    AT.RefreshVendorIcons()
    assert(cvars.nameplateShowFriendlyNpcs=="0" and cvars.nameplateShowFriends=="1")
    assert(not AT.db.vendorNameplateLease and AT.db.friendlyDisplayLease==true)
    AT.db.friendlyNames=false;AT.db.friendlyDisplayLease=nil
    cvars.nameplateShowFriendlyNpcs="1" -- user-owned native option remains on
    AT.RefreshVendorIcons()
    assert(cvars.nameplateShowFriendlyNpcs=="1" and not AT.db.vendorNameplateLease)
    check(p,"INV_Crate_01")
    print("PASS legacy NPC lease restores stock position settings and leaves user-owned plates visible")
end

do
    local baseCreate=CreateFrame
    local secure={}
    function CreateFrame(ty,name,parent,template)
        if ty~="Button" or not template then return baseCreate(ty,name,parent) end
        local btn=baseCreate(ty,name,parent)
        btn.attrs={};btn.scripts={}
        function btn:SetFrameStrata() end
        function btn:SetMouseClickEnabled(value) self.mouseClick=value end
        function btn:EnableMouse(value) self.mouse=value end
        function btn:SetPassThroughButtons(button) self.pass=button end
        function btn:RegisterForClicks(...) self.clicks={...} end
        function btn:SetAttribute(k,v) self.attrs[k]=v end
        function btn:SetScript(k,fn) self.scripts[k]=fn end
        secure[#secure+1]=btn
        return btn
    end
    function RegisterStateDriver(btn,state,condition)
        assert(state=="nqtnpccombat" and condition=="[combat] locked; free")
        assert(btn.attrs["_onstate-nqtnpccombat"]:match('self:Hide'))
        assert(btn.mouseClick==true and btn.mouse==true and btn.pass=="RightButton","secure left click and native right-click pass-through")
    end
    function SpellIsTargeting() return false end
    function CursorHasItem() return false end
    AT.db.enabled=true
    AT.db.vendorIcons=true
    AT.db.overheadQuestIcons=true -- a saved setting from an older version must do nothing
    local token,plate,unit=npc(76,"Chief Engineer Bilgewhizzle","General Goods")
    local readGuid=UnitGUID
    local guid="Creature-0-0-0-0-7407-01000"
    function UnitGUID(u) if u==token then return guid end return readGuid(u) end
    local stock=texture()
    stock.shown=true
    function stock:IsShown() return self.shown end
    function stock:GetAtlas() return "quest-turnin" end
    plate.QuestIcon=stock
    event:event("NAME_PLATE_UNIT_ADDED",token)
    local f=assert(overlays[plate])
    local q=f.arts[1]
    assert(#f.borders==3 and stock.shown,"leave only the native quest marker, even with a stale setting")
    function f:IsVisible() return self.shown end
    function q:IsVisible() return self.shown end
    local drift=0
    function q:GetRect() return 400+drift,200,52,52 end
    event:update(.1)
    local hit
    for _,button in ipairs(secure) do if button.npcToken==token then hit=button end end
    assert(hit and hit.shown and hit.parent==UIParent and hit.clicks[1]=="LeftButtonUp")
    function UIParent:GetEffectiveScale()return 1 end
    local rx,ry=432,217
    function GetCursorPosition()return rx,ry end
    drift=1.1
    hit.scripts.PreClick(hit)
    assert(hit.attrs.type1=="target" and hit.attrs.unit==token,"small movement cannot drop a valid click")
    rx=395
    hit.scripts.PreClick(hit)
    assert(not hit.attrs.type1,"reject an old hitbox when the cursor is no longer on the visible icon")
    rx=432
    hit.scripts.PostClick(hit)
    assert(not hit.attrs.type1 and not hit.attrs.unit)
    guid="Creature-0-0-0-0-7407-02000" -- same name and NPC template, different spawn
    hit.scripts.PreClick(hit)
    assert(not hit.attrs.type1,"never target a recycled spawn")
    guid="Creature-0-0-0-0-7407-01000"
    combat=true;hit.scripts.PreClick(hit)
    assert(not hit.attrs.type1,"no insecure combat retargeting")
    combat=false;q:Hide();event:update(.5)
    hit.scripts.PreClick(hit)
    assert(not hit.attrs.type1,"old hitbox cannot target when its art is gone")
    event:update(.1)
    assert(not hit.shown)
    print("PASS native quest mark untouched and exact secure service click target; recycled GUID, hidden art and combat rejected")
end

do
    local token,plate=npc(77,"Compact Test",nil,{neutral=true})
    local scale,hovered,instanceOn=1,false,false
    function UIParent:GetEffectiveScale()return 1 end
    function GetCursorPosition()if hovered then return 200,100 end;return -200,-100 end
    local function native(caption,pt,flags)
        local label={alpha=.8}
        function label:IsShown() return true end
        function label:IsMouseOver() return hovered end
        function label:GetText() return caption end
        function label:GetEffectiveScale() return scale end
        function label:GetCenter() return 200/scale,100/scale end
        function label:GetFont() return "Fonts\\FRIZQT__.TTF",pt,flags end
        function label:GetAlpha() return self.alpha end
        function label:SetAlpha(v) self.alpha=v end
        return label
    end
    local name=native("Compact Test",22,"OUTLINE")
    local title=native("<Gadgetzan Water Co.>",21,"")
    plate.unitFrame={Name=name,ActorTitleSpecial=title}
    local frames={}
    local oldCreate=CreateFrame
    function CreateFrame(ty,n,p,t)
        local f=oldCreate(ty,n,p,t)
        if ty=="Frame" and p==UIParent then frames[#frames+1]=f end
        return f
    end
    function IsInInstance()return instanceOn end
    AT.db.enabled=true
    AT.db.vendorIcons=true
    AT.db.compactNPCNames=false -- legacy toggle cannot disable vendor-owned names
    event:event("NAME_PLATE_UNIT_ADDED",token)
    event:update(.15)
    local one,two=frames[1],frames[2]
    assert(one.parent==UIParent and two.parent==UIParent and one.shown and two.shown)
    assert(one.labels[1].fontSize==10 and two.labels[1].fontSize==9 and not overlays[plate])
    assert(name.alpha==0 and title.alpha==0,"draw one copy of each line")
    assert(one.labels[1].point[2]==UIParent and two.labels[1].point[2]==one.labels[1] and two.labels[1].point[5]==-3,"one scale-independent anchor and stacked subtitle")
    scale=3;event:update(.15)
    assert(one.labels[1].fontSize==10 and two.labels[1].fontSize==9,"screen sizes are independent of world plate scale")
    hovered=true;event:update(.15)
    assert(one.labels[1].fontSize==10 and two.labels[1].fontSize==9,"hover no longer resizes names")
    AT.db.friendlyNPCNameSize=15
    AT.RefreshCompactNPCNames()
    assert(one.labels[1].fontSize==15 and two.labels[1].fontSize==14)
    hovered=false;event:update(.15)
    assert(one.labels[1].fontSize==15 and two.labels[1].fontSize==14)
    combat=true;event:update(.15)
    assert(not one.shown and not two.shown and name.alpha==.8 and title.alpha==.8)
    combat=false;instanceOn=true;event:update(.15)
    assert(name.alpha==.8 and title.alpha==.8)
    instanceOn=false;event:update(.15)
    assert(name.alpha==0 and title.alpha==0)
    AT.db.friendlyNPCNameSize=24;AT.RefreshCompactNPCNames()
    if one.labels[1].text~="Compact Test" then one,two=two,one end
    assert(two.labels[1].point[1]=="TOP" and two.labels[1].point[3]=="BOTTOM" and two.labels[1].point[5]==-3 and one.labels[1].fontSize==24)
    function name:GetCenter() return nil end
    AT.RefreshCompactNPCNames()
    assert(one.shown and two.shown and one.labels[1].point[2]==name and two.labels[1].point[2]==one.labels[1],
        "missing world coordinates retain fixed UI copy and stacked title")
    assert(one.labels[1].fontSize==24 and name.alpha==0)
    -- Plater swaps in a different name string for some layouts and may
    -- keep a second same-name string shown. Only one fixed copy may survive.
    local alternate=native("Compact Test",44,"OUTLINE")
    local unrelated=native("Level 44",44,"OUTLINE")
    plate.CurrentUnitNameString=alternate
    plate.unitFrame.healthBar={unitName=alternate,NameText=unrelated}
    scale=4
    AT.RefreshCompactNPCNames()
    assert(alternate.alpha==0 and name.alpha==0 and unrelated.alpha==.8)
    local copies=0
    for _,f in ipairs(frames) do
        if f.shown and f.labels[1].text=="Compact Test" then
            assert(f.labels[1].fontSize==24 and f.parent==UIParent)
            copies=copies+1
        end
    end
    assert(copies==1,"world-scale label swap must leave exactly one fixed-rendered name")
    -- Another addon rewrites the backup's alpha while it is still active.
    name.alpha=.55
    event:update(.15)
    assert(name.alpha==0 and alternate.alpha==0)
    plate.CurrentUnitNameString=name
    AT.RefreshCompactNPCNames()
    assert(name.alpha==0 and alternate.alpha==0)
    name.alpha=.4
    AT.db.vendorIcons=false;AT.RefreshVendorIcons()
    assert(name.alpha==.4 and title.alpha==.8 and alternate.alpha==.8 and unrelated.alpha==.8,"restore the original title but preserve a newer name alpha")
    event:event("NAME_PLATE_UNIT_REMOVED",token)
    -- Model the stock friendly plate in the screenshot: an unlabeled native
    -- font string, a big green health-bar container and a separate quest mark.
    local marvon,stock=npc(78,"Marvon Rivetseeker")
    local stockName=native("Marvon Rivetseeker",28,"OUTLINE")
    function stockName:GetObjectType() return "FontString" end
    function stockName:GetCenter() return 310/scale,140/scale+100*scale end
    local questMark={alpha=1}
    local stockBar,levelBadge=native("",0,""),native("",0,"")
    local levelText,levelBorder=native("40",10,""),native("",0,"")
    function levelBadge:GetRegions() return levelText,levelBorder end
    stock.LevelBadge=levelBadge -- alternate client: attached directly to the plate
    local foreverBadge,foreverNumber,foreverTrim=native("",0,""),native("40",10,""),native("",0,"")
    foreverBadge.playerLevelDiffText,foreverBadge.playerLevelDiffIcon=foreverNumber,foreverTrim
    local raidIcon=native("",0,"")
    function raidIcon:GetWidth() return 18 end
    local raidIndex
    function GetRaidTargetIndex(id) if id==marvon then return raidIndex end end
    function SetRaidTargetIconTexture(icon,index) icon.raidIndex=index end
    stock.UnitFrame={NameContainer={GetRegions=function() return questMark,stockName end},
        HealthBarsContainer=stockBar,PlayerLevelDiffFrame=foreverBadge,QuestIcon=questMark,
        RaidTargetFrame={RaidTargetIcon=raidIcon}}
    local excluded={}
    for index,kind in ipairs({"player","pet","neutral","hostile"}) do
        local id,plate=npc(78+index,"Other "..kind,nil,{[kind]=true})
        local bar=native("",0,"")
        plate.UnitFrame={Name=native("Other "..kind,16,""),HealthBarsContainer=bar}
        excluded[#excluded+1]={id,bar}
    end
    AT.db.vendorIcons=true
    AT.db.friendlyNPCNameSize=10
    event:event("NAME_PLATE_UNIT_ADDED",marvon)
    for _,other in ipairs(excluded) do event:event("NAME_PLATE_UNIT_ADDED",other[1]) end
    local function checkStock(zoom)
        scale=zoom
        event:update(.15)
        assert(stockName.alpha==0 and stockBar.alpha==0 and levelBadge.alpha==0 and levelText.alpha==0 and levelBorder.alpha==0 and questMark.alpha==1)
        assert(foreverBadge.alpha==0 and foreverNumber.alpha==0 and foreverTrim.alpha==0,"Forever native level badge")
        local copies=0
        for _,f in ipairs(frames) do
            if f.shown and f.labels[1] and f.labels[1].text=="Marvon Rivetseeker" then
                assert(f.labels[1].fontSize==10 and f.parent==UIParent)
                local anchor=f.labels[1].point
                assert(anchor[1]=="TOP" and anchor[2]==stockBar and anchor[3]=="BOTTOM" and anchor[5]==-5,
                    "camera-dependent native text position cannot lift NQT text above the old bar")
                copies=copies+1
            end
        end
        assert(copies==1)
        for _,other in ipairs(excluded) do assert(other[2].alpha==.8,"never remove a player, pet, hostile or attackable neutral bar") end
    end
    checkStock(1)
    checkStock(4)
    local hoverLabel=native("Marvon Rivetseeker",34,"OUTLINE")
    function stockName:GetTextColor() return .2,.8,.1 end
    local function activeName()
        for _,f in ipairs(frames) do
            if f.shown and f.labels[1] and f.labels[1].text=="Marvon Rivetseeker" then return f.labels[1] end
        end
    end
    checkStock(4)
    local fixedName=activeName()
    local alphaHooks={}
    function hooksecurefunc(label,method,fn)
        assert(method=="SetAlpha")
        alphaHooks[label]=fn
        local original=label.SetAlpha
        function label:SetAlpha(a) original(self,a);fn(self,a) end
    end
    local backup=native("Marvon Rivet...",28,"OUTLINE")
    local backupShown,backupOnShow=false
    function backup:IsShown() return backupShown end
    function backup:Hide() backupShown=false end
    function backup:Show() backupShown=true;if backupOnShow then backupOnShow(self) end end
    function backup:HookScript(key,fn)assert(key=="OnShow");backupOnShow=fn end
    stock.UnitFrame.Name=backup
    checkStock(4)
    assert(alphaHooks[backup] and alphaHooks[stockName],"both exact native names are watched before hover")
    assert(backupOnShow,"watch alternate native show paths that never call SetAlpha")
    backup:Show()
    assert(not backup:IsShown(),"never let the native abbreviated backup appear")
    stockName:SetAlpha(.75)
    backup:SetAlpha(.65)
    assert(stockName.alpha==0 and backup.alpha==0 and activeName()==fixedName,"no stock text can flash between NQT updates")
    function backup:IsProtected() return true end
    backup:SetAlpha(.45)
    assert(backup.alpha==.45,"never suppress protected stock artwork")
    function backup:IsProtected() return false end
    checkStock(4)

    function stockName:IsShown() return false end
    stock.CurrentUnitNameString=hoverLabel
    function stockName:GetTextColor() return 1,1,1 end
    for i=1,10 do
        checkStock(4)
        assert(activeName()==fixedName and fixedName.color[1]==.2 and hoverLabel.alpha==0,
            "native hover name swap, visibility and tint must not break or restyle the NQT label")
    end
    function stockName:IsShown() return true end
    stock.CurrentUnitNameString=nil
    checkStock(4)
    raidIndex=4
    event:event("RAID_TARGET_UPDATE")
    checkStock(4)
    local marker
    for _,f in ipairs(frames) do
        if f.shown and f.labels[1] and f.labels[1].text=="Marvon Rivetseeker" then
            marker=f.borders and f.borders[1]
            assert(marker and marker.shown and marker.w==44 and marker.h==44 and marker.raidIndex==4)
            assert(marker.point[1]=="BOTTOM" and marker.point[2]==f.labels[1]
                and marker.point[3]=="TOP" and marker.point[4]==0,
                "center on the drawn name even when the native plate and name have different centers")
        end
    end
    assert(marker and raidIcon.alpha==0 and questMark.alpha==1)
    raidIndex=8
    combat=true
    stockName.alpha=.75 -- stock renderer made the NPC name visible in combat
    event:event("PLAYER_REGEN_DISABLED")
    checkStock(4)
    assert(marker.raidIndex==8 and stockName.alpha==0)
    function stock:IsProtected() return combat end
    event:update(.15)
    assert(stockName.alpha==.75 and raidIcon.alpha==.8 and not marker.shown,"leave protected combat plates stock")
    combat=false
    event:event("PLAYER_REGEN_ENABLED")
    for _,f in ipairs(frames) do
        if f.shown and f.labels[1]==activeName() then marker=f.borders and f.borders[1] end
    end
    assert(stockName.alpha==0 and raidIcon.alpha==0 and marker.shown)
    raidIndex=nil
    local visible=true
    local wrapper=stock.UnitFrame.RaidTargetFrame
    wrapper.RaidTargetIcon=nil
    wrapper.Icon=raidIcon
    function wrapper:IsShown() return visible end
    function raidIcon:GetTexture() return 137009 end
    function raidIcon:GetTexCoord() return .75,1,0,.25 end
    checkStock(4)
    assert(marker.shown and marker.texture==137009 and #marker.uv==4 and marker.uv[1]==.75,
        "a live stock marker can be positioned and drawn without a readable raid index")
    visible=false
    checkStock(4)
    assert(not marker.shown and raidIcon.alpha==.8 and questMark.alpha==1)
    -- In the Forever XML, the stock 22x22 frame owns the raid artwork.
    -- The game can still place and draw it when Lua cannot read its ID.
    local rawPoint={"RIGHT",stockBar,"LEFT",-2,0}
    wrapper.points={rawPoint}
    wrapper.w,wrapper.h=22,22
    function wrapper:GetNumPoints() return #self.points end
    function wrapper:GetPoint(index) return (table.unpack or unpack)(self.points[index] or {}) end
    function wrapper:ClearAllPoints() self.points={} end
    function wrapper:SetPoint(...) self.points[#self.points+1]={...} end
    function wrapper:GetWidth() return self.w end
    function wrapper:GetHeight() return self.h end
    function wrapper:SetSize(w,h) self.w,self.h=w,h end
    visible=true
    event:event("RAID_TARGET_UPDATE")
    assert(wrapper.w==22 and wrapper.h==22 and wrapper.points[1]==rawPoint,
        "the native marker must never be resized or reanchored in the stock layout")
    assert(marker.shown and raidIcon.alpha==0 and marker.w==44)
    stockBar.alpha=.65
    checkStock(.5)
    event:event("NAME_PLATE_UNIT_REMOVED",marvon)
    event:update(.15)
    assert(stockName.alpha==.75 and stockBar.alpha==.65 and levelBadge.alpha==.8 and levelText.alpha==.8 and levelBorder.alpha==.8 and questMark.alpha==1)
    assert(foreverBadge.alpha==.8 and foreverNumber.alpha==.8 and foreverTrim.alpha==.8)
    assert(wrapper.w==22 and wrapper.h==22 and wrapper.points[1][1]=="RIGHT" and wrapper.points[1][2]==stockBar)
    function wrapper:SetPoint(...)
        if select(1,...)~="BOTTOM" then self.points[#self.points+1]={...} end
    end
    visible=true;raidIndex=7
    event:event("NAME_PLATE_UNIT_ADDED",marvon)
    event:event("RAID_TARGET_UPDATE")
    assert(wrapper.w==22 and wrapper.points[1][1]=="RIGHT" and raidIcon.alpha==0,
        "draw the centered replacement without touching native geometry")
    local attempted=0
    function wrapper:IsAnchoringRestricted() return true end
    function wrapper:GetPoint() attempted=attempted+1;error("Can't measure restricted regions") end
    function raidIcon:IsAnchoringRestricted() return true end
    function raidIcon:GetWidth() attempted=attempted+1;error("Can't measure restricted regions") end
    raidIndex=7
    event:event("NAME_PLATE_UNIT_ADDED",marvon)
    event:event("RAID_TARGET_UPDATE")
    checkStock(4)
    assert(attempted==0 and wrapper.w==22 and wrapper.points[1][1]=="RIGHT","never measure or move a restricted native marker")
    local visual
    for _,f in ipairs(frames) do
        if f.shown and f.labels[1] and f.labels[1].text=="Marvon Rivetseeker" then visual=f.borders and f.borders[1] end
    end
    assert(visual and visual.shown and visual.raidIndex==7 and visual.w==44 and raidIcon.alpha==0)
    -- Live Forever can restrict the marker child but still let the stock
    -- marker container's alpha be set with no geometry queries.
    wrapper.alpha=.95
    function wrapper:GetAlpha() return self.alpha end
    function wrapper:SetAlpha(v) self.alpha=v end
    function raidIcon:IsProtected() return true end
    raidIcon.alpha=.8
    event:event("RAID_TARGET_UPDATE")
    assert(visual.shown and visual.w==44 and visual.raidIndex==7 and wrapper.alpha==0 and raidIcon.alpha==.8)
    assert(attempted==0 and questMark.alpha==1)
    local stockRaidTexture=SetRaidTargetIconTexture
    SetRaidTargetIconTexture=nil
    event:event("RAID_TARGET_UPDATE")
    assert(visual.shown and visual.texture:match("UI%-RaidTargetingIcon_7$") and wrapper.alpha==0,
        "draw the centered mark even if the client does not expose its raid texture helper")
    SetRaidTargetIconTexture=stockRaidTexture
    raidIndex=nil;visible=false
    event:event("RAID_TARGET_UPDATE")
    assert(not visual.shown and wrapper.alpha==.95,"unmark restores only the stock container")
    -- Up close, Forever can replace rendered NPC text before its new
    -- font is available. The active marker must remain centered on the
    -- same unit and never fall back to the native left-hand position.
    local noCaption=false
    function stockName:GetText() return not noCaption and "Marvon Rivetseeker" or "" end
    function raidIcon:IsProtected() return false end
    visible=true;raidIndex=7;noCaption=true
    event:update(.15)
    local independent
    for _,f in ipairs(frames) do
        if f.borders and f.borders[1].shown then
            assert(not independent,"text and plate must never draw duplicate markers")
            independent=f.borders[1]
        end
    end
    assert(independent and independent.raidIndex==7
        and (independent.point[2]==stock or independent.point[2].text=="Marvon Rivetseeker")
        and independent.point[1]=="BOTTOM" and independent.point[4]==0 and wrapper.alpha==0)
    noCaption=false;checkStock(4)
    assert(not independent.shown,"restore the normal marker once the fixed name returns")
    event:event("NAME_PLATE_UNIT_REMOVED",marvon);event:update(.15)
    assert(wrapper.alpha==.95 and raidIcon.alpha==.8 and questMark.alpha==1 and backup.alpha==.45 and backup:IsShown(),
        "retire the centered marker and restore stock art on recycled plates")
    -- The near layout can use a separate lower-case wrapper (or Plater's
    -- custom marker); the old lookup left its skull 75 px left of our caption.
    local remote,near=native("",0,""),native("",0,"")
    local custom={RaidTargetIcon=near}
    local layoutClose=false
    function remote:IsShown() return not layoutClose end
    function near:IsShown() return layoutClose end
    stock.UnitFrame.RaidTargetFrame={RaidTargetIcon=remote}
    stock.unitFramePlater={PlaterRaidTargetFrame=custom}
    function UnitIsUnit(a,b)return a==marvon and b=="target" end
    plates.target=stock
    function GetRaidTargetIndex(unit)
        if unit==marvon and not layoutClose then return 8 end
        if unit=="target" and layoutClose then return 8 end
    end
    event:event("NAME_PLATE_UNIT_ADDED",marvon)
    event:event("RAID_TARGET_UPDATE")
    local function centered()
        local visual
        for _,f in ipairs(frames) do
            if f.shown and f.labels[1] and f.labels[1].text=="Marvon Rivetseeker" then
                for _,icon in ipairs(f.borders or {}) do if icon.shown then
                    assert(not visual);visual=icon
                    assert(icon.point[1]=="BOTTOM" and icon.point[2]==f.labels[1]
                        and icon.point[3]=="TOP" and icon.point[4]==0 and icon.w==44)
                end end
            end
        end
        return visual
    end
    assert(centered().raidIndex==8 and remote.alpha==0 and near.alpha==.8)
    layoutClose=true
    event:event("RAID_TARGET_UPDATE")
    assert(centered().raidIndex==8 and remote.alpha==.8 and near.alpha==0,
        "close mark uses the target alias only when it is the exact same plate and unit")
    local actualHelper=SetRaidTargetIconTexture
    function UnitIsUnit()return false end
    event:event("RAID_TARGET_UPDATE")
    assert(not centered() and near.alpha==.8,"same plate handle is not sufficient proof of the target's identity")
    function GetRaidTargetIndex(unit) if unit==marvon then return SECRET end end
    function SetRaidTargetIconTexture(texture,index)
        assert(index==SECRET,"forward opaque index only to the native texture helper")
        texture.raidIndex=8
    end
    event:event("RAID_TARGET_UPDATE")
    assert(centered().raidIndex==8 and near.alpha==0)
    function SetRaidTargetIconTexture()error("restricted on this build")end
    event:event("RAID_TARGET_UPDATE")
    assert(not centered() and near.alpha==.8,"failed native render retains the stock icon")
    SetRaidTargetIconTexture=actualHelper
    function GetRaidTargetIndex(unit) if unit==marvon then return 8 end end
    function remote:IsShown()return true end
    event:event("RAID_TARGET_UPDATE")
    assert(centered() and remote.alpha==0 and near.alpha==0,"both verified skins are masked, exactly one icon drawn")
    plates.target=nil
    event:event("NAME_PLATE_UNIT_REMOVED",marvon)
    event:update(.15)
    assert(not centered() and remote.alpha==.8 and near.alpha==.8)
    print("PASS near/far raid marker ownership, target identity, opaque Blizzard art, one centered icon and stock restoration")
    print("PASS NPC raid marker remains centered when close plate replaces or withholds its name")
    print("PASS native stock NPC text cannot flash between refreshes; protected and retired labels are restored")
    print("PASS stock friendly NPC name stays fixed; health bar and Forever level badge hide and restore")
    print("PASS fixed UIParent NPC names and subtitles remain the same at 3x camera scale; hover and restore work")
end

do
    local vanilla={
        UnitNameFriendlySpecialNPCName="1",UnitNameInteractiveNPC="1",
        UnitNameNPC="1",UnitNameHostleNPC="1",ShowQuestUnitCircles="1",UnitNameFriendlyPlayerName="1",
    }
    for name,v in pairs(vanilla) do cvars[name]=v end
    AT.db.vendorIcons=true
    AT.db.vendorIconsExpandNPCs=false
    AT.RefreshVendorIcons()
    assert(cvars.UnitNameFriendlySpecialNPCName=="1" and cvars.UnitNameInteractiveNPC=="1")
    AT.db.vendorIconsExpandNPCs=true
    local framesForWorldCaption={}
    local spawn=CreateFrame
    function CreateFrame(...)
        local args={...}
        local f=spawn(...)
        if args[1]=="Frame" and args[3]==UIParent then
            framesForWorldCaption[#framesForWorldCaption+1]=f
        end
        return f
    end
    local id,plate=npc(95,"Close Plate Marshal")
    local tiny=texture()
    tiny.alpha,tiny.shown=1,true
    function tiny:GetText() return "Close Plate Mar..." end
    function tiny:GetAlpha() return self.alpha end
    function tiny:SetAlpha(n) self.alpha=n end
    plate.UnitFrame={unit=id,name=tiny}
    AT.RefreshVendorIcons()
    assert(not tiny:IsShown() and tiny.alpha==0,"a live compact label must also be hidden when NQT owns only the fallback caption")
    assert(cvars.UnitNameFriendlySpecialNPCName=="0" and cvars.UnitNameInteractiveNPC=="0")
    for _,name in ipairs({"UnitNameNPC","UnitNameHostleNPC","ShowQuestUnitCircles","UnitNameFriendlyPlayerName"}) do
        assert(cvars[name]==vanilla[name],"do not edit unrelated stock caption controls")
    end
    local labels=0
    for _,frame in ipairs(framesForWorldCaption or {}) do
        if frame.shown and frame.labels and frame.labels[1].text=="Close Plate Marshal" then labels=labels+1 end
    end
    assert(labels==1,"can draw NQT name even when stock text isn't available")
    cvars.UnitNameInteractiveNPC="1" -- someone explicitly changed it
    AT.RefreshVendorIcons()
    assert(cvars.UnitNameInteractiveNPC=="1","yield to an external settings change")
    AT.db.vendorIcons=false
    AT.RefreshVendorIcons()
    assert(cvars.UnitNameFriendlySpecialNPCName=="1" and cvars.UnitNameInteractiveNPC=="1")
    assert(not AT.db.vendorWorldCaptionLease)
    for _,frame in ipairs(framesForWorldCaption) do assert(not frame.shown,"clear the dedicated NPC fallback") end
    event:event("NAME_PLATE_UNIT_REMOVED",id)
    print("PASS scoped stock friendly world-caption settings, no NPC hover, readable fixed replacement, and external-change restoration")
end

AT.db.vendorIcons=false;combat=false;AT.RefreshVendorIcons()
assert(not event.update and not next(event.registered),"vendor toggle removes all subscriptions and every-frame callback")
AT.db.vendorIcons=true; AT.db.vendorIconsExpandNPCs=false; cvars.nameplateShowFriendlyNpcs="0"; cvars.nameplateShowFriends="0"
AT.RefreshVendorIcons()
assert(not event.update and event.registered.NAME_PLATE_UNIT_ADDED and event.registered.MERCHANT_SHOW,
    "enabled vendor feature is event-driven when no service frames are present, even after allocating click hitboxes")
event:event("NAME_PLATE_UNIT_ADDED",rem)
assert(event.update and overlays[p].shown,"a displayed vendor reactivates tracking")
event:event("NAME_PLATE_UNIT_REMOVED",rem)
if event.update then event:update(.4) end
assert(not event.update,"last vendor disappears and does not leave the frame callback running")
AT.db.enabled=false;AT.RefreshVendorIcons()
assert(not event.update and not next(event.registered),"global disable is equivalent to local disable")
print("PASS vendor lifecycle: zero disabled callbacks, idle after last vendor, merchant/appearance wake and global disable")
