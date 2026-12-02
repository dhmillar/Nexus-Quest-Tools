local players={
    nameplate1={name="Orange",surname="Druid",class="DRUID",hp=65,friend=true,player=true},
    nameplate2={name="Enemy",surname="Player",faction="Horde",class="MAGE",hp=99,attack=true,player=true},
    nameplate3={name="NPC",class="MAGE",hp=99,friend=true},
    nameplate4={name="Blocked",class="MAGE",hp=99,friend=true,player=true,blocked=true},
    nameplate5={name="Blue Mage",surname="Mage",class="MAGE",hp=85,friend=true,player=true},
    nameplate6={name="Hostile Mob",class="MAGE",hp=99,attack=true},
    nameplate7={name="Alliance Rival",faction="Alliance",class="MAGE",hp=99,attack=true,player=true},
}
local secret={}
local function nilop() end
local frames,hooked={},{}
local function widget(parent)
    local w={parent=parent,alpha=1,shown=true, SetPoint=nilop,ClearAllPoints=nilop,EnableMouse=nilop,SetFrameStrata=nilop,SetFrameLevel=nilop,
        SetStatusBarTexture=nilop,SetJustifyH=nilop,SetColorTexture=nilop}
    function w:SetSize(x,y)self.width,self.height=x,y end
    function w:SetFont(_,n,outline)self.size,self.outline=n,outline end
    function w:SetText(text)self.text=text end
    function w:SetTextColor(r,g,b)self.color={r,g,b} end
    w.SetStatusBarColor=w.SetTextColor
    function w:SetValue(v)self.value=v end
    function w:SetMinMaxValues(min,max)self.low,self.high=min,max end
    function w:SetScript(k,f)self[k]=f end
    function w:RegisterEvent(e) self.reg=self.reg or {}; self.reg[e]=true end
    function w:UnregisterEvent(e) self.reg[e]=nil end
    function w:SetShown(v)self.shown=v end
    function w:Show()self.shown=true end
    function w:Hide()self.shown=false end
    function w:GetAlpha()return self.alpha end
    function w:IsForbidden()return false end
    function w:SetAlpha(a)self.alpha=a;if hooked[self] then hooked[self](self,a) end end
    function w:SetTexture(t)self.texture=t end
    function w:CreateTexture()return widget(self) end
    function w:CreateFontString()return widget(self) end
    return w
end
function hooksecurefunc(f,name,cb)assert(name=="SetAlpha");hooked[f]=cb end
function CreateFrame(_,_,parent) local f=widget(parent);frames[#frames+1]=f;return f end
UIParent={}
local plates={}
for u,p in pairs(players) do
    local frame=widget();frame.unitToken=u;frame.UnitFrame=widget(frame);frame.unitFramePlater=widget(frame);frame.ActorNameSpecial=widget(frame);frame.UnitFrame.name=widget(frame.UnitFrame);frame.UnitFrame.healthBar=widget(frame.UnitFrame)
    function frame:IsForbidden()return p.blocked==true end
    function frame:IsVisible()return self.shown end
    plates[u]=frame
end
C_NamePlate={GetNamePlates=function()local p={};for _,f in pairs(plates) do p[#p+1]=f end;return p end, GetNamePlateForUnit=function(u)return plates[u]end}
local indoors,combat,instanceType=false,false,"none"
function IsInInstance()return indoors,instanceType end
function InCombatLockdown()return combat end
local live,range,nativeNames="0","25","0"
local nativeWrites=0
local writes=0
C_CVar={GetCVar=function(k)
 if k=="nameplateShowFriends" then return live end
 if k=="UnitNameEnemyPlayerName" then return nativeNames end
 if k=="nameplatePlayerMaxDistance" then return range end
end,SetCVar=function(k,v)
 if k=="nameplateShowFriends" then live=v;writes=writes+1
 elseif k=="nameplatePlayerMaxDistance" then range=v
 elseif k=="UnitNameEnemyPlayerName" then nativeNames=v;nativeWrites=nativeWrites+1
 else error("Must never alter shared or mob settings") end
end}
function issecretvalue(v)return v==secret end
function UnitExists(u)return players[u]~=nil end
function UnitIsPlayer(u)return players[u].player==true end
function UnitIsFriend(_,u)return players[u].friend==true end
function UnitCanAttack(_,u)return players[u].attack==true end
function UnitIsUnit()return false end
function UnitClass(u)return "Class",players[u].class end
function UnitName(u)return players[u].name,players[u].surname end
function UnitFactionGroup(u)if u=="player" then return "Alliance" end;return players[u] and players[u].faction end
function UnitHealth(u)return players[u].hp end
function UnitHealthMax()return 100 end
RAID_CLASS_COLORS={DRUID={r=1,g=.49,b=.04},MAGE={r=.25,g=.78,b=.92}}
local AT={db={}}
assert(loadfile("NQT/FriendlyDisplay.lua"))("NQT",AT)
AT.InitFriendlyDisplay()
assert(#frames==1 and live=="0" and not AT.db.friendlyDisplayLease)
local event=frames[1]
assert(not event.OnUpdate and not next(event.reg or {}),"disabled friendly display registers no events or per-frame callbacks")
AT.db.friendlyNames=true;AT.db.friendlyNameSize=21
AT.RefreshFriendlyDisplay()
assert(live=="1" and writes==1 and range=="45")
assert(event.OnUpdate and event.reg.NAME_PLATE_UNIT_ADDED and not event.reg.UNIT_HEALTH and not event.reg.UNIT_MAXHEALTH,"names-only excludes health events")
local function find(text)for _,f in ipairs(frames) do if f.name and f.name.text==text then return f end end end
local orange,blue=find("Orange Druid"),find("Blue Mage")
assert(orange.name.shown and orange.name.size==21 and orange.name.outline=="OUTLINE")
assert(orange.name.color[1]==1 and not orange.bar.shown and blue.name.color[3]==.92)
assert(not find("Enemy") and not find("NPC") and not find("Blocked"))
assert(plates.nameplate1.UnitFrame.alpha==0 and plates.nameplate1.unitFramePlater.alpha==0 and plates.nameplate1.ActorNameSpecial.alpha==0)
assert(plates.nameplate2.UnitFrame.alpha==1 and plates.nameplate3.UnitFrame.alpha==1 and plates.nameplate4.UnitFrame.alpha==1)
plates.nameplate1.unitFramePlater:SetAlpha(.8);assert(plates.nameplate1.unitFramePlater.alpha==0)
AT.db.friendlyBars=true;AT.db.friendlyBarWidth=80;AT.db.friendlyBarHeight=13;AT.RefreshFriendlyDisplay()
assert(orange.bar.shown and orange.bar.width==80 and orange.bar.height==13 and orange.bar.value==.65 and orange.bar.color[2]==.49)
assert(event.reg.UNIT_HEALTH and event.reg.UNIT_MAXHEALTH)
players.nameplate1.hp=42;event:OnEvent("UNIT_HEALTH","nameplate1")
assert(orange.bar.value==.42)
AT.db.friendlyNameSize=0;AT.RefreshFriendlyDisplay()
assert(AT.db.friendlyNames and not orange.name.shown and orange.bar.shown and orange.bar.value==.42)
assert(plates.nameplate1.UnitFrame.alpha==0 and plates.nameplate1.unitFramePlater.alpha==0,"stock friendly names stay hidden")
AT.db.friendlyBars=false;AT.RefreshFriendlyDisplay()
assert(not orange.name.shown and not orange.bar.shown and plates.nameplate1.UnitFrame.alpha==0)
AT.db.friendlyNameSize=1;AT.RefreshFriendlyDisplay()
assert(orange.name.shown and orange.name.size==1 and not orange.bar.shown,"moving off zero restores the name")
AT.db.friendlyNameSize=21;AT.db.friendlyBars=true
AT.db.friendlyNames=false;AT.RefreshFriendlyDisplay()
assert(not orange.name.shown and orange.bar.shown)
players.nameplate1.hp=secret
CurveConstants={ScaleTo100={}}
function UnitHealthPercent(u,pct,curve)
    assert(u=="nameplate1" and pct==false and curve==CurveConstants.ScaleTo100)
    return secret
end
event:OnEvent("UNIT_HEALTH","nameplate1")
assert(orange.shown and orange.bar.shown and orange.bar.high==100 and orange.bar.value==secret)
UnitHealthPercent=nil
event:OnEvent("UNIT_HEALTH","nameplate1")
assert(not orange.shown and plates.nameplate1.unitFramePlater.alpha==.8)
players.nameplate1.hp=42;event:OnEvent("NAME_PLATE_UNIT_ADDED","nameplate1")
assert(orange.shown)
plates.nameplate1.shown=false
event:OnEvent("NAME_PLATE_UNIT_REMOVED","nameplate1")
assert(not orange.shown and plates.nameplate1.UnitFrame.alpha==1)
indoors=true;event:OnEvent("PLAYER_ENTERING_WORLD")
assert(live=="0" and range=="25" and not blue.shown and plates.nameplate5.UnitFrame.alpha==1)
assert(not AT.db.friendlyDisplayLease)
indoors=false;combat=true;event:OnEvent("PLAYER_ENTERING_WORLD")
assert(live=="0")
combat=false;event:OnEvent("PLAYER_REGEN_ENABLED")
assert(live=="1" and blue.shown)
AT.db.friendlyBars=false;AT.RefreshFriendlyDisplay()
assert(live=="0" and plates.nameplate5.UnitFrame.alpha==1)
print("PASS class-colored name and health bar, sizing, native and Plater art police, restore and exclusion, opt-in CVar and protected-state guards")


assert(range=="25" and not AT.db.friendlyRangeLease)
AT.db.enemyPlayerNames=true
AT.RefreshFriendlyDisplay()
local horde,ally=find("Enemy Player"),find("Alliance Rival")
assert(horde and horde.shown and horde.horde.shown and horde.horde.texture:find("UI%-PVP%-Horde"))
assert(ally and ally.shown and not ally.horde.shown and not find("Hostile Mob"))
assert(range=="45" and live=="0")
assert(plates.nameplate2.UnitFrame.name.alpha==0 and plates.nameplate2.UnitFrame.alpha==1 and plates.nameplate2.UnitFrame.healthBar.alpha==1)
assert(plates.nameplate6.UnitFrame.alpha==1 and plates.nameplate6.UnitFrame.name.alpha==1)
AT.db.friendlyNameSize=0;AT.RefreshFriendlyDisplay()
assert(horde.name.shown and horde.horde.shown and horde.name.size==16,"zero does not hide enemy names")
AT.db.friendlyNameSize=21;AT.RefreshFriendlyDisplay()
range="41" -- external player-only edit; do not restore over it
AT.db.enemyPlayerNames=false;AT.RefreshFriendlyDisplay()
assert(range=="41" and not horde.shown and plates.nameplate2.UnitFrame.name.alpha==1)
print("PASS player-only range lease; Horde badge on hostile players only; health bars, mobs and external settings preserved")


-- A yellow name can be an opposing-faction player that isn't currently
-- attackable. Delayed identity must make it through the bounded retry.
local nativeFaction=UnitFactionGroup
function UnitFactionGroup(u)if u=="player" then return "Alliance" end;return nativeFaction(u) end
local grouped=false
function UnitInParty(u)return u=="nameplate2" and grouped end
players.nameplate2.attack=false
players.nameplate2.class=nil
plates.nameplate2.ActorTitleSpecial=widget(plates.nameplate2)
players.nameplate7.attack=false
AT.db.enemyPlayerNames=true
AT.RefreshFriendlyDisplay()
assert(horde.shown and horde.horde.shown and horde.name.color[1]==1)
assert(not ally.shown and plates.nameplate2.ActorTitleSpecial.alpha==0)
assert(plates.nameplate2.UnitFrame.healthBar.alpha==1 and not find("Hostile Mob"))
grouped=true
event:OnEvent("GROUP_ROSTER_UPDATE")
assert(not horde.shown and plates.nameplate2.ActorTitleSpecial.alpha==1)
grouped=false
local late={}
C_Timer={After=function(_,callback)late[#late+1]=callback end}
players.nameplate2.player=false
event:OnEvent("NAME_PLATE_UNIT_ADDED","nameplate2")
assert(not horde.shown and #late==2)
players.nameplate2.player=true
late[1]()
assert(horde.shown and horde.horde.shown)
event:OnEvent("NAME_PLATE_UNIT_REMOVED","nameplate2")
late[2]()
assert(not horde.shown,"a timer cannot resurrect a removed player")
print("PASS neutral opposing player and delayed recognition, same-faction and grouped exclusions, class-unavailable fallback, and stock health preserved")

-- With no Lua plate, WoW still owns the player-only floating names.
AT.db.enemyPlayerNames=false
AT.RefreshFriendlyDisplay()
assert(nativeNames=="0" and not AT.db.enemyNativeNameLease)
players.target=players.nameplate2
plates.nameplate2.shown=false
AT.db.enemyPlayerNames=true
AT.RefreshFriendlyDisplay()
assert(nativeNames=="1" and AT.db.enemyNativeNameLease and not horde.shown)
-- Toggling off restores only a setting NQT enabled; preexisting names stay enabled.
AT.db.enemyPlayerNames=false; AT.RefreshFriendlyDisplay()
assert(nativeNames=="0" and not AT.db.enemyNativeNameLease)
nativeNames="1"; local before=nativeWrites
AT.db.enemyPlayerNames=true; AT.RefreshFriendlyDisplay()
assert(nativeWrites==before and not AT.db.enemyNativeNameLease)
-- A newly available plate is picked up on target change and in PvP when allowed.
plates.target=plates.nameplate2
plates.nameplate2.shown=true
event:OnEvent("PLAYER_TARGET_CHANGED")
assert(horde.shown and horde.horde.shown)
plates.target=nil
indoors,instanceType=true,"pvp"
event:OnEvent("PLAYER_ENTERING_WORLD")
assert(horde.shown and not blue.shown and range=="41")
instanceType="party"
event:OnEvent("PLAYER_ENTERING_WORLD")
assert(not horde.shown and nativeNames=="1" and plates.nameplate2.UnitFrame.name.alpha==1)
AT.db.enemyPlayerNames=false; AT.RefreshFriendlyDisplay()
assert(nativeNames=="1" and nativeWrites==before)
print("PASS native player-only name fallback, lease restoration, targeting refresh, and non-forbidden PvP plates; no mob CVars changed")

-- Protected dungeon layouts are requested through player-specific settings,
-- not by accessing protected nameplate regions.
local prevGet,prevSet=C_CVar.GetCVar,C_CVar.SetCVar
local show="nameplateShowFriendlyPlayers"
local only="nameplateShowOnlyNameForFriendlyPlayerUnits"
local colors="nameplateUseClassColorForFriendlyPlayerUnitNames"
local initial={[show]="0",[only]="0",[colors]="0"}
local cv={[show]="0",[only]="0",[colors]="0"}
local nWrites=0
C_CVar.GetCVar=function(k) if initial[k] then return cv[k] end;return prevGet(k) end
C_CVar.SetCVar=function(k,v)
 if not initial[k] then return prevSet(k,v) end
 assert(not combat);assert(cv[k]~=nil,"unsupported key must not be written")
 cv[k]=v;nWrites=nWrites+1
end
AT.db.enemyPlayerNames=false
AT.db.friendlyNames=true;AT.db.friendlyNameSize=16;AT.db.friendlyBars=false
indoors,instanceType=true,"party"
combat=true
local frameCount=#frames
event:OnEvent("PLAYER_ENTERING_WORLD")
assert(nWrites==0 and cv[only]=="0")
combat=false
event:OnEvent("PLAYER_REGEN_ENABLED")
assert(cv[show]=="1" and cv[only]=="1" and cv[colors]=="1")
assert(#frames==frameCount and not orange.shown and plates.nameplate1.UnitFrame.alpha==1)
AT.db.friendlyBars=true;AT.RefreshFriendlyDisplay()
assert(cv[only]=="0" and cv[colors]=="1")
cv[colors]="0" -- player/another addon changes the native option
event:OnEvent("GROUP_ROSTER_UPDATE")
assert(cv[colors]=="0","do not fight another owner of the CVar")
indoors,instanceType=false,"none"
event:OnEvent("PLAYER_ENTERING_WORLD")
assert(cv[show]=="0" and cv[only]=="0" and cv[colors]=="0" and not AT.db.friendlyDungeonLease)
assert(range=="45")
-- Unsupported client options are skipped; support can be partial.
cv[only]=nil
indoors,instanceType=true,"raid";AT.db.friendlyBars=false
event:OnEvent("PLAYER_ENTERING_WORLD")
assert(cv[only]==nil and cv[show]=="1" and cv[colors]=="1")
AT.db.friendlyNames=false;AT.RefreshFriendlyDisplay()
assert(cv[show]=="0" and cv[colors]=="0" and not AT.db.friendlyDungeonLease)
print("PASS dungeon and raid native controls, no custom instance anchors, combat defer, unsupported controls and external changes")

-- Neutral cross-faction player exposed through the player-only option, but
-- the visible nameplate token's identity payload arrives later.
local mine="Alliance"
function UnitFactionGroup(u) if u=="player" then return mine end; return nativeFaction(u) end
indoors,instanceType=false,"none"
AT.db.enemyPlayerNames=true
event:OnEvent("PLAYER_ENTERING_WORLD")
assert(cv[show]=="1" and AT.db.enemyNeutralPlateLease)
local neutral=players.nameplate2
players.target=neutral
neutral.faction="Horde"
neutral.attack=false
players.nameplate2={player=true,name="Partial"}
plates.target=plates.nameplate2
event:OnEvent("PLAYER_TARGET_CHANGED")
assert(horde.shown and horde.horde.shown and not horde.bar.shown)
plates.target=nil
players.mouseover=neutral
plates.mouseover=plates.nameplate2
event:OnEvent("UPDATE_MOUSEOVER_UNIT")
assert(horde.shown and horde.horde.shown)
plates.mouseover=plates.nameplate3
event:OnEvent("UPDATE_MOUSEOVER_UNIT")
event:OnUpdate(.6)
assert(not horde.shown and plates.nameplate3.UnitFrame.name.alpha==1,"proxy mismatch never affects NPCs and stale badge is dropped")
players.nameplate2=neutral
plates.mouseover=nil
players.mouseover=nil
mine="Horde"
event:OnEvent("UNIT_FACTION","nameplate7")
assert(ally.shown and ally.horde.shown and ally.horde.texture:find("UI%-PVP%-Alliance"))
AT.db.enemyPlayerNames=false;AT.RefreshFriendlyDisplay()
assert(cv[show]=="0" and not AT.db.enemyNeutralPlateLease)
print("PASS yellow player with incomplete token, exact target/mouseover association, both faction badges, recycled and NPC plates, player-only CVar restoration")



-- A yellow unflagged player can have an unreadable faction query but still
-- expose a known playable race. Use that evidence only in the overworld.
players.nameplate2={name="Neutral",surname="Orc",class="MAGE",player=true,faction=secret,attack=false}
plates.nameplate2.shown=true
mine="Alliance";indoors=false;instanceType="none"
function UnitRace(u) if u=="nameplate2" then return "Orc","Orc",2 end end
AT.db.enemyPlayerNames=true;AT.RefreshFriendlyDisplay()
local orc=assert(find("Neutral Orc"))
assert(orc.shown and orc.horde.shown and orc.horde.texture:find("UI%-PVP%-Horde") and orc.horde.width>=18)
players.nameplate2.faction="Alliance"
event:OnUpdate(.6)
assert(not orc.horde.shown,"native faction takes precedence over race")
players.nameplate2.faction=secret
indoors=true;instanceType="pvp"
AT.RefreshFriendlyDisplay()
assert(not orc.shown,"do not infer teams from race inside a PvP instance")
print("PASS unflagged Horde badge uses verified race fallback outdoors and updates when native faction becomes known")

AT.db.enemyPlayerNames=false; AT.db.friendlyNames=false; AT.db.friendlyBars=false
indoors=false; instanceType="none"; combat=false
AT.RefreshFriendlyDisplay()
assert(not event.OnUpdate and not next(event.reg),"disabling all nameplate features unregisters all events and stops frame polling")
AT.db.friendlyNames=true;AT.db.friendlyNameSize=21;AT.RefreshFriendlyDisplay()
assert(event.OnUpdate and event.reg.NAME_PLATE_UNIT_REMOVED and not event.reg.UNIT_HEALTH)
for unit in pairs(plates) do
    event:OnEvent("NAME_PLATE_UNIT_REMOVED",unit)
end
assert(not event.OnUpdate,"with the feature on but no tracked nameplates there is no frame polling")
assert(event.reg.NAME_PLATE_UNIT_ADDED,"a new plate still wakes display")
for unit in pairs(plates) do event:OnEvent("NAME_PLATE_UNIT_ADDED",unit) end
assert(event.OnUpdate,"visible plate reactivates polling")
AT.db.friendlyNames=false;combat=true;AT.RefreshFriendlyDisplay()
assert(not event.OnUpdate and event.reg.PLAYER_REGEN_ENABLED and not event.reg.NAME_PLATE_UNIT_ADDED,
    "combat defer registers only restoration event, with no polling")
combat=false;event:OnEvent("PLAYER_REGEN_ENABLED")
assert(not next(event.reg) and not event.OnUpdate, "out of combat releases pending restoration listener")
print("PASS friendly lifecycle: zero disabled callbacks, names-only no health events, last-plate idle, combat restore and re-enable")
