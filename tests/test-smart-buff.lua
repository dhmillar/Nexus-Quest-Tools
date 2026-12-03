local AT={db={enabled=true},char={}}
local class="PALADIN"
local spells={[19740]="Blessing of Might",[19834]="Blessing of Might",[19742]="Blessing of Wisdom",
    [20217]="Blessing of Kings",[25898]="Greater Blessing of Kings",[1459]="Arcane Intellect",
    [23028]="Arcane Brilliance",[1126]="Mark of the Wild",[1243]="Power Word: Fortitude",
    [6673]="Battle Shout",[324]="Lightning Shield",[8075]="Strength of Earth Totem",
    [13165]="Aspect of the Hawk",[687]="Demon Skin"}
local knowns,members,auras,range={},{},{},{}
local locked=false
function IsPlayerSpell(id)return knowns[id]==true end
C_Spell={GetSpellName=function(i)return spells[i] end,IsSpellInRange=function(_,u)return range[u] end}
function GetNormalizedRealmName()return "Forever" end
function UnitClass(u) return nil,u=="player" and class or members[u] and members[u].class end
function UnitFullName(u) if u=="player" then return "Self","" end
    local m=members[u];if m then return m.name,m.realm end end
function UnitExists(u)return members[u]~=nil end
function UnitCanAssist(a,u)return members[u]~=nil end
function UnitIsConnected(u)return not (members[u] and members[u].offline) end
function UnitIsDeadOrGhost(u)return members[u] and members[u].dead or false end
local raid=false
function GetNumSubgroupMembers()return 3 end
function GetNumGroupMembers()return 3 end
function IsInRaid()return raid end
function GetRaidRosterInfo(i)return nil,nil,i==3 and 2 or 1 end
function UnitIsUnit(a,b)return raid and a=="raid1" and b=="player" end
function InCombatLockdown()return locked end
C_UnitAuras={GetAuraDataByIndex=function(u,i)
    local id=auras[u] and auras[u][i]
    if id then return {spellId=id,name=spells[id],sourceUnit=(u=="player" and "player" or nil)} end
end}
local edits={}
AT.SyncSmartBuffAction=function(cmd,pickup)edits[#edits+1]={cmd,pickup};return true end
assert(loadfile("NQT/SmartBuff.lua"))("NQT",AT)
knowns={[19740]=true,[19834]=true,[19742]=true,[20217]=true}
members.party1={class="MAGE",name="Mira"}
members.party2={class="WARRIOR",name="Grom"}
members.party3={class="MAGE",name="Mira",realm="Another Realm"}
auras.player={25898}
local result=AT.GetSmartBuffPlan(class)
assert(#result==3 and result[1].id==19742 and result[2].id==19834 and result[3].id==19742)
assert(AT.SetSmartBuffAssignment("MAGE",nil,"kings"))
assert(AT.SetSmartBuffAssignment(nil,"mIrA","might"))
result=AT.GetSmartBuffPlan(class)
assert(result[1].id==19834 and result[1].unit=="party1" and result[3].id==20217,
    "character override beats class default and does not apply to a different realm")
assert(AT.SetSmartBuffAssignment(nil,"Mira-Another Realm","skip"))
assert(#AT.GetSmartBuffPlan(class)==2)
assert(AT.SetSmartBuffAssignment(nil,"Mira",nil) and not AT.GetSmartBuffAssignment(nil,"Mira"))
result=AT.GetSmartBuffPlan(class)
assert(#result==2 and result[1].id==20217)
range.party1=false;members.party2.dead=true
assert(#AT.GetSmartBuffPlan(class)==0)
range.party1=nil;members.party2.dead=nil
AT.db.smartBuffEnabled=true
assert(AT.PickupSmartBuffMacro())
assert(edits[#edits][2] and edits[#edits][1]:find("/cast [@party1,help,nodead,nocombat]",1,true))
locked=true
local previous=#edits
auras.party1={20217}
AT.RefreshSmartBuff()
assert(#edits==previous,"no macro edits while locked")
locked=false;AT.RefreshSmartBuff()
assert(edits[#edits][1]:find("@party2",1,true))
auras.party2={19740};AT.RefreshSmartBuff()
assert(edits[#edits][1]=="# No buff to cast","no queued action after coverage is complete")
-- Two-part Forever names accept the chat separator and spaces, without
-- matching another character who shares the same first name.
members.party1.name="Mira"
members.party3.name,members.party3.realm="Mira Dawn",""
function GetUnitName(u)
    if u=="party1" then return "Mira-Stone"
    elseif u=="party3" then return "Mira Dawn" end
end
assert(AT.SetSmartBuffAssignment(nil,"  MIRA  Stone ","might"))
assert(AT.GetSmartBuffAssignment(nil,"Mira-Stone")=="might")
assert(AT.SetSmartBuffAssignment(nil,"Mira-Dawn","wisdom"))
auras.party1={};auras.party3={}
result=AT.GetSmartBuffPlan(class)
assert(#result==2 and result[1].unit=="party1" and result[1].id==19834
    and result[2].unit=="party3" and result[2].id==19742)
GetUnitName=nil
class="MAGE";knowns={[1459]=true};auras.player={23028};auras.party1={23028};auras.party2={}
result=AT.GetSmartBuffPlan(class)
assert(#result==2 and result[1].unit=="party2" and result[2].unit=="party3","generic spells ignore Paladin configuration")
assert(AT.SetSmartBuffAssignment("MAGE",nil,"skip"))
assert(AT.SetSmartBuffAssignment("MAGE",nil,nil))
class="WARRIOR";knowns={[6673]=true};raid=true
members.raid2={class="ROGUE",name="Rook"};members.raid3={class="MAGE",name="Tower"}
auras.player={6673};auras.raid2={6673}
assert(#AT.GetSmartBuffPlan(class)==0,"Battle Shout does not chase missing buffs in a different raid subgroup")
auras.raid2={};assert(AT.GetSmartBuffPlan(class)[1].unit=="player")
raid=false
members={}
for c,id in pairs({DRUID=1126,PRIEST=1243,SHAMAN=324,HUNTER=13165,WARLOCK=687}) do
    class=c;knowns={[id]=true};auras.player={}
    local plan=AT.GetSmartBuffPlan(c)
    assert(#plan==1 and plan[1].id==id,c)
    auras.player={id}
    assert(#AT.GetSmartBuffPlan(c)==0,c.." already buffed")
end
do
    class="WARLOCK";auras.player={687};knowns={[687]=true,[6366]=true,[17728]=true}
    local main,mainID,off,offID,hasOff,hasMain=false,0,false,0,false,true
    local bag,bank={},{}
    function GetInventoryItemID(_,slot)
        if slot==16 and hasMain or slot==17 and hasOff then return 555 end
    end
    function GetWeaponEnchantInfo()return main,0,0,mainID,off,0,0,offID end
    C_Item={GetItemCount=function(id,includeBank)return bag[id] or (includeBank and bank[id]) or 0 end}
    local function plan()return AT.GetSmartBuffPlan("WARLOCK") end
    assert(AT.GetSmartBuffWarlockStone()=="off" and #plan()==0)
    assert(not AT.SetSmartBuffWarlockStone("invalid"))
    assert(AT.SetSmartBuffWarlockStone("spellstone") and plan()[1].name=="Create Spellstone")
    bank[13603]=1;assert(plan()[1].name=="Create Spellstone","banked stone is not in bags")
    bag[13603]=1;assert(plan()[1].name=="Apply Spellstone" and not plan()[1].id and not plan()[1].unit)
    main,mainID=true,8059;assert(#plan()==0,"any rank of the selected stone is active")
    assert(AT.SetSmartBuffWarlockStone("firestone") and plan()[1].name=="Create Firestone")
    bag[1254]=1;assert(plan()[1].name=="Apply Firestone","a different stone is not mistaken for the chosen one")
    hasOff,off,offID=true,true,1825;assert(#plan()==0,"the selected stone on an off-hand weapon also counts")
    off,offID=false,0;mainID=nil;assert(#plan()==0,"do not guess when the weapon enhancement type is hidden")
    main,mainID=false,0;hasMain=false;assert(#plan()==0)
    hasMain=true;bag[1254]=nil;knowns[6366]=nil
    assert(#plan()==0,"no reminder for a stone that cannot yet be made")
    assert(AT.SetSmartBuffWarlockStone("off"));assert(#plan()==0)
    class="MAGE";assert(AT.SetSmartBuffWarlockStone("spellstone")); class="WARLOCK"; assert(AT.GetSmartBuffWarlockStone()=="spellstone")
    GetInventoryItemID,GetWeaponEnchantInfo,C_Item=nil,nil,nil
    print("PASS Warlock stones use learned ranks, bags, main/off-hand enchant IDs, and only the selected reminder")
end
class="ROGUE"
function GetWeaponEnchantInfo()return false,0,0,0,true end
function UnitLevel()return 60 end
function GetInventoryItemID(_,slot)if slot==16 then return 4 end end
assert(AT.GetSmartBuffPlan(class)[1].name=="Apply main-hand poison")
assert(not AT.PickupSmartBuffMacro())
print("PASS Smart Buff plans for all nine classes, missing buffs, highest known rank, raid subgroup, Paladin defaults and exact named overrides, one safe cast per macro")
do
    local frames={}
    local noop=function()end
    local function obj()
        local o={scripts={},attrs={},events={}}
        return setmetatable(o,{__index=function(_,k)
            if k=="isMoving" or k=="nqtScale" or k=="nqtIconOnly" or k=="bound" then return nil end
            if k=="CreateFontString" or k=="CreateTexture" then return function()return obj()end end
            if k=="SetShown" then return function(self,v)self.visible=v end end
            if k=="Hide" then return function(self)self.visible=false end end
            if k=="SetSize" then return function(self,w,h)self.width,self.height=w,h end end
            if k=="SetScale" then return function(self,s)self.scale=s end end
            if k=="SetPoint" then return function(self,...)self.point={...}end end
            if k=="SetScript" then return function(self,e,fn)self.scripts[e]=fn end end
            if k=="RegisterEvent" then return function(self,event) self.events[event]=true end end
            if k=="UnregisterEvent" then return function(self,event) self.events[event]=nil end end
            if k=="GetCenter" then return function()return 500,350 end end
            if k=="GetSize" then return function(self)return self.width,self.height end end
            if k=="GetFrameLevel" then return function()return 5 end end
            if k=="IsShown" then return function(self)return self.visible==true end end
            if k=="Show" then return function(self)self.visible=true end end
            if k=="SetAttribute" then return function(self,key,v)self.attrs[key]=v end end
            return noop
        end})
    end
    UIParent=obj()
    function CreateFrame() local f=obj();frames[#frames+1]=f;return f end
    function RegisterStateDriver(f,key,expr)f.stateRule=expr end
    class="MAGE";knowns={[1459]=true};auras.player={1459};AT.db.smartBuffEnabled=false
    local timers={}
    local priorTimer=C_Timer
    C_Timer={NewTicker=function(_,fn)
        local t={fn=fn};function t:Cancel() self.cancelled=true end
        timers[#timers+1]=t;return t
    end}
    AT.InitSmartBuff()
    local watcher=frames[2]
    assert(not next(watcher.events) and #timers==0,"disabled Mage reminders start no timers or subscriptions")
    AT.db.smartBuffEnabled=true;AT.RefreshSmartBuff()
    assert(#timers==1 and watcher.events.UNIT_AURA and watcher.events.BAG_UPDATE_DELAYED)
    AT.db.smartBuffEnabled=false;locked=true;AT.RefreshSmartBuff()
    assert(timers[1].cancelled and watcher.events.PLAYER_REGEN_ENABLED and not watcher.events.UNIT_AURA)
    locked=false;watcher.scripts.OnEvent(watcher,"PLAYER_REGEN_ENABLED")
    assert(not next(watcher.events),"out of combat completes cleanup and unregisters all events")
    class="HUNTER";AT.RefreshSmartBuff()
    assert(#timers==1 and watcher.events.UNIT_AURA and watcher.events.UNIT_SPELLCAST_SUCCEEDED
        and not watcher.events.BAG_UPDATE_DELAYED and not watcher.events.PLAYER_TARGET_CHANGED,"independent Hunter aspect macro retains only its event set")
    AT.db.enabled=false;AT.RefreshSmartBuff()
    assert(not next(watcher.events),"master toggle stops independent Hunter macro updates too")
    AT.db.enabled=true;class="MAGE";AT.db.smartBuffEnabled=true;AT.RefreshSmartBuff()
    assert(#timers==2 and not timers[2].cancelled and watcher.events.UNIT_AURA)
    AT.db.smartBuffEnabled=false;AT.RefreshSmartBuff()
    assert(timers[2].cancelled)
    C_Timer=priorTimer
    AT.db.smartBuffEnabled=true;AT.RefreshSmartBuff()
    print("PASS Smart Buff lifecycle: zero off callbacks, combat cleanup, independent Aspect updates and active-only ticker")
    local f,click=frames[1],frames[3]
    assert(not f.visible and f.scale==1 and not click.visible,"no reminder when all buffs are covered")
    AT.SetSmartBuffPreview(true);assert(f.visible)
    AT.SetSmartBuffAppearance(1.6)
    AT.db.smartBuffIconOnly=true
    AT.RefreshSmartBuff()
    assert(f.scale==1.6 and f.width==52 and not f.text.visible)
    f.scripts.OnDragStart();f.scripts.OnDragStop()
    assert(AT.db.smartBuffPosition.x==300)
    AT.SetSmartBuffPreview(false);assert(not f.visible)
    auras.player={};AT.RefreshSmartBuff();assert(f.visible and click.visible and click.attrs.type1=="spell" and click.attrs.spell1=="Arcane Intellect" and click.attrs.unit1=="player")
    assert(click.stateRule=="[combat] locked; free" and string.find(click.attrs["_onstate-nqtbuffcombat"],"self:Hide()",1,true))
    AT.ResetSmartBuffAppearance()
    assert(f.scale==1 and f.width==257 and f.text.visible and not AT.db.smartBuffPosition)
    auras.player={1459};AT.RefreshSmartBuff();assert(not f.visible and not click.visible and not click.attrs.spell1)
    local menu,opened
    MenuUtil={CreateContextMenu=function(owner,build)
        opened=owner
        menu={buttons={},CreateTitle=function(self,t)self.title=t end,
            CreateButton=function(self,label,click)self.buttons[label]=click end}
        build(owner,menu)
    end}
    class="PALADIN";knowns={[19740]=true,[19742]=true,[20217]=true}
    auras.player={20217}
    members.party1={class="MAGE",name="Arden Vale"};auras.party1={}
    AT.RefreshSmartBuff()
    assert(click.visible and click.attrs.unit1=="party1")
    locked=true;click.scripts.PostClick(click,"RightButton");assert(not opened)
    locked=false;click.scripts.PostClick(click,"LeftButton");assert(not opened)
    click.scripts.PostClick(click,"RightButton")
    assert(opened==click and menu.title=="Blessing for Arden Vale")
    menu.buttons["Blessing of Wisdom"]()
    assert(AT.GetSmartBuffAssignment(nil,"Arden-Vale")=="wisdom")
    assert(click.attrs.type1=="spell" and click.attrs.spell1=="Blessing of Wisdom")
    click.scripts.PostClick(click,"RightButton");menu.buttons["Reset to class default"]()
    assert(not AT.GetSmartBuffAssignment(nil,"Arden Vale"))
    opened=nil;members.party1.name="Arden Wren"
    click.scripts.PostClick(click,"RightButton");assert(not opened,"stale slot must not open for the wrong player")
    click.scripts.PostClick(click,"RightButton");assert(menu.title=="Blessing for Arden Wren")
    print("PASS direct reminder menu, full names, reset, left-click cast, lockdown and recycled slots")
    class="HUNTER"
    spells[13165],spells[13163],spells[5118],spells[13159]="Aspect of the Hawk","Aspect of the Monkey","Aspect of the Cheetah","Aspect of the Pack"
    knowns={[13165]=true,[13163]=true,[5118]=true,[13159]=true};auras.player={13165}
    assert(AT.PickupSmartBuffMacro())
    local travel=edits[#edits][1]
    assert(#("# NQT:smart-buff:v1\n"..travel)<=255 and edits[#edits][2])
    assert(travel:find("[combat,mod:shift,@player] !Aspect of the Monkey",1,true))
    assert(travel:find("[combat,@player] !Aspect of the Hawk; [nocombat,group,@player] !Aspect of the Pack; [nocombat,@player] !Aspect of the Cheetah",1,true))
    for _,aspect in ipairs({5118,13159}) do
        auras.player={aspect}
        frames[2].scripts.OnEvent(frames[2],"UNIT_AURA","player")
        local next=edits[#edits][1]
        assert(next:find("[nocombat,@player] !Aspect of the Hawk",1,true))
        assert(not next:find("Cheetah",1,true) and not next:find("Pack",1,true))
    end
    -- An unrelated unreadable aura must not pin a verifiably active Hawk.
    local readByIndex=C_UnitAuras.GetAuraDataByIndex
    C_UnitAuras.GetAuraDataByIndex=function(u,i)
        if u=="player" then return {} end
        return readByIndex(u,i)
    end
    local activeAspect=13165
    function C_UnitAuras.GetPlayerAuraBySpellID(id)
        if id==activeAspect then return {spellId=id,name=spells[id],sourceUnit=(u=="player" and "player" or nil)} end
    end
    function IsIndoors() error("Hunter aspects should not consult indoor state") end
    AT.RefreshSmartBuff()
    assert(edits[#edits][1]:find("[nocombat,@player] !Aspect of the Cheetah",1,true))
    activeAspect=5118
    AT.RefreshSmartBuff()
    assert(edits[#edits][1]:find("[nocombat,@player] !Aspect of the Hawk",1,true))
    C_UnitAuras.GetAuraDataByIndex=readByIndex
    C_UnitAuras.GetPlayerAuraBySpellID=nil
    IsIndoors=nil
    auras.player={13165};knowns[13159]=nil;AT.RefreshSmartBuff()
    assert(not edits[#edits][1]:find("Pack",1,true) and edits[#edits][1]:find("Cheetah",1,true))
    local count=#edits
    locked=true;AT.RefreshSmartBuff();assert(#edits==count,"never edit the macro during combat")
    function UnitAffectingCombat() return true end
    function UnitIsUnit(u,v)return u=="targettarget" and v=="player" end
    function UnitCanAttack(_,u)return u=="target" end
    function C_Spell.IsSpellInRange(id,u) return id==2973 and u=="target" end
    AT.RefreshSmartBuff()
    assert(f.visible and #edits==count,"confirmed melee threat shows advice, not a protected write")
    auras.player={13163};AT.RefreshSmartBuff();assert(not f.visible)
    print("PASS Hunter travel toggle, group clause, combat Hawk/Shift-Monkey, learned-spell guard, and melee advice")
    locked=false
    -- The reminders checkbox must not turn an already installed Hunter button into a no-op.
    AT.db.smartBuffEnabled=false
    auras.player={13165}
    AT.RefreshSmartBuff()
    assert(not f.visible and not click.visible)
    assert(edits[#edits][1]:find("!Aspect of the Cheetah",1,true))
    assert(AT.PickupSmartBuffMacro(),"Hunter can place the macro with reminders off")
    auras.player={5118}
    frames[2].scripts.OnEvent(frames[2],"UNIT_AURA","player")
    assert(edits[#edits][1]:find("[nocombat,@player] !Aspect of the Hawk",1,true))
    assert(not edits[#edits][1]:find("Cheetah",1,true) and not f.visible)
    AT.db.enabled=false
    AT.RefreshSmartBuff()
    assert(edits[#edits][1]=="# No buff to cast" and not AT.PickupSmartBuffMacro())
    AT.db.enabled=true
    AT.db.smartBuffEnabled=true
    print("PASS Hunter action-bar toggle works with reminders switched off; master disable still stops it")

    -- Client temporarily withholds aura info; a successful self-aspect cast
    -- must advance the next press. A separate Hunter's Pack cannot pin Hawk.
    local oldRead=C_UnitAuras.GetAuraDataByIndex
    local now=100
    function GetTime()return now end
    C_UnitAuras.GetAuraDataByIndex=function(_,i) if i==1 then return {} end end
    local watchFrame=frames[2]
    AT.RefreshSmartBuff()
    local fallback=edits[#edits][1]
    assert(fallback:find("/castsequence",1,true) and fallback:find("Cheetah",1,true))
    watchFrame.scripts.OnEvent(watchFrame,"UNIT_SPELLCAST_SUCCEEDED","player","spell",13165)
    assert(edits[#edits][1]:find("[nocombat,@player] !Aspect of the Cheetah",1,true))
    watchFrame.scripts.OnEvent(watchFrame,"UNIT_SPELLCAST_SUCCEEDED","player","spell",5118)
    assert(edits[#edits][1]:find("[nocombat,@player] !Aspect of the Hawk",1,true))
    now=101
    C_UnitAuras.GetAuraDataByIndex=function(u,i)
        if i==1 then return {spellId=13159,sourceUnit="party1"} end
        if i==2 then return {spellId=13165,sourceUnit="player"} end
    end
    AT.RefreshSmartBuff()
    assert(edits[#edits][1]:find("[nocombat,@player] !Aspect of the Cheetah",1,true))
    C_UnitAuras.GetAuraDataByIndex=oldRead
    watchFrame.scripts.OnEvent(watchFrame,"PLAYER_DEAD")
    print("PASS Hunter recovery: unknown aura, successful casts, and a party member's Pack")

    spells[13161]="Aspect of the Beast"
    assert(AT.GetSmartBuffHunterAspect()=="hawk","new option defaults to Hawk")
    assert(not AT.SetSmartBuffHunterAspect("invalid") and AT.GetSmartBuffHunterAspect()=="hawk")
    knowns[13159]=true
    auras.player={5118}
    assert(AT.SetSmartBuffHunterAspect("beast") and AT.db.smartBuffHunterAspect=="beast")
    assert(edits[#edits][1]:find("[nocombat,@player] !Aspect of the Hawk",1,true),"unlearned Beast uses Hawk")
    knowns[13161]=true
    watchFrame.scripts.OnEvent(watchFrame,"SPELLS_CHANGED")
    AT.RefreshSmartBuff()
    local beast=edits[#edits][1]
    assert(beast:find("[combat,@player] !Aspect of the Beast",1,true))
    assert(beast:find("[nocombat,@player] !Aspect of the Beast",1,true))
    assert(beast:find("[combat,mod:shift,@player] !Aspect of the Monkey",1,true))
    assert(not beast:find("Hawk",1,true) and #("# NQT:smart-buff:v1\n"..beast)<=255)
    auras.player={}
    local plan=AT.GetSmartBuffPlan("HUNTER")
    assert(plan[1] and plan[1].id==13161,"reminder uses the learned selected aspect")
    auras.player={13161}
    watchFrame.scripts.OnEvent(watchFrame,"UNIT_SPELLCAST_SUCCEEDED","player","spell",13161)
    assert(edits[#edits][1]:find("[nocombat,group,@player] !Aspect of the Pack",1,true))
    assert(edits[#edits][1]:find("[nocombat,@player] !Aspect of the Cheetah",1,true))
    local since=#edits
    locked=true;assert(AT.SetSmartBuffHunterAspect("hawk"));assert(#edits==since)
    locked=false;watchFrame.scripts.OnEvent(watchFrame,"PLAYER_REGEN_ENABLED")
    assert(edits[#edits][1]:find("[combat,@player] !Aspect of the Hawk",1,true))
    print("PASS Hunter aspect preference: Hawk default, Beast selected, unlearned guard, unchanged travel/Monkey, and combat unlock")

    print("PASS movable reminder scale, icon-only edit mode, reset and hide when covered")
end

-- Exercise the real native macro path: queued cast, idle, migration in place,
-- no repeated writes, no edits during combat, and no changes to other macros.
do
    local native={}
    local writes,creates=0,0
    function GetMacroInfo(id)
        local m=native[id]
        if m then return m.name,m.icon,m.body end
    end
    function EditMacro(id,name,asset,body)
        assert(not locked)
        writes=writes+1
        native[id]={name=name,icon=asset or native[id].icon,body=body}
        return id
    end
    function CreateMacro(name,asset,body,personal)
        assert(not locked and personal)
        creates=creates+1
        native[121]={name=name,icon=asset,body=body}
        return 121
    end
    local picked
    function PickupMacro(id) picked=id end
    GetCursorInfo=nil
    local nqt={}
    assert(loadfile("NQT/Target.lua"))("NQT",nqt)
    local idle="# No buff to cast"
    local active="#showtooltip\n/cast [@party1,help,nodead,nocombat] Arcane Intellect"
    local header="# NQT:smart-buff:v1\n"
    locked=false
    class="PALADIN"
    native[1]={name="Foreign",icon=134400,body=header..idle}
    native[121]={name="NQT Smart Buff",icon=134400,body=header..idle}
    assert(nqt.SyncSmartBuffAction(idle,false))
    assert(writes==1 and creates==0 and native[121].icon==135987 and native[121].body==header..idle)
    assert(native[1].icon==134400,"do not change an account macro")
    assert(nqt.SyncSmartBuffAction(idle,false) and writes==1)
    assert(nqt.SyncSmartBuffAction(active,false) and native[121].body==header..active and native[121].icon==135987)
    assert(nqt.SyncSmartBuffAction(idle,false) and native[121].body==header..idle and native[121].icon==135987)
    native[121].icon=132331
    assert(nqt.SyncSmartBuffAction(active,false) and native[121].icon==132331,"preserve an explicit custom icon")
    locked=true
    local before=writes
    assert(not nqt.SyncSmartBuffAction(idle,false) and writes==before)
    locked=false
    native[121]=nil
    assert(nqt.SyncSmartBuffAction(idle,false) and creates==0)
    assert(nqt.SyncSmartBuffAction(idle,true) and creates==1 and picked==121 and native[121].icon==135987)
    class="HUNTER"
    native[121].icon=135987 -- The icon saved by 1.5.214, not a question mark.
    local hunter="#showtooltip\n/cast [combat,@player] !Aspect of the Hawk; [nocombat,@player] !Aspect of the Cheetah"
    native[121].body=header..hunter
    assert(nqt.SyncSmartBuffAction(hunter,false) and native[121].icon==134400 and native[121].body==header..hunter)
    native[121].icon=136076 -- Migration from the fixed Hawk icon shipped in 1.5.215.
    assert(nqt.SyncSmartBuffAction(hunter,false) and native[121].icon==134400)
    local unchanged=writes
    assert(nqt.SyncSmartBuffAction(hunter,false) and writes==unchanged)
    assert(nqt.SyncSmartBuffAction(idle,false) and native[121].icon==136076)
    class="MAGE"
    function C_Spell.GetSpellTexture(id) if id==1459 then return 135932 end end
    native[121].icon=135987
    assert(nqt.SyncSmartBuffAction(idle,false) and native[121].icon==135932)
    class="PRIEST"
    function C_Spell.GetSpellTexture(id) if id==1243 then return 135987 end end
    native[121].icon=135987
    unchanged=writes
    assert(nqt.SyncSmartBuffAction(idle,false) and writes==unchanged,"preserve a correct class icon")
    print("PASS Hunter dynamic cast icon, idle Hawk, in-place legacy migration and class-specific buff icons")
    print("PASS Smart Buff native action-bar icon migration, no-action state, custom icon and combat guard")
end


do
    local account,character=AT.db,AT.char
    AT.db={}
    local previous={
        smartBuffWarlockStone="firestone",
        smartBuffAssignments={classes={MAGE="kings"},names={["mira stone"]={name="Mira Stone",key="might"}}},
        smartBuffScale=1.4,smartBuffPosition={x=28,y=48},
    }
    AT.char=previous
    AT.MigrateSharedSmartBuffSettings()
    assert(AT.GetSmartBuffWarlockStone()=="firestone" and AT.GetSmartBuffAssignment("MAGE")=="kings")
    assert(AT.GetSmartBuffAssignment(nil,"Mira Stone")=="might" and AT.GetSmartBuffAppearance()==1.4)
    assert(AT.db.smartBuffPosition.y==48 and AT.db.smartBuffPosition~=previous.smartBuffPosition)
    assert(AT.db.smartBuffAssignments~=previous.smartBuffAssignments)
    class="MAGE"
    assert(AT.SetSmartBuffAssignment("MAGE",nil,"wisdom"))
    assert(AT.SetSmartBuffWarlockStone("off"))
    AT.ResetSmartBuffAppearance()
    AT.char={smartBuffWarlockStone="spellstone",smartBuffScale=1.8,smartBuffAssignments=previous.smartBuffAssignments}
    AT.MigrateSharedSmartBuffSettings()
    class="PALADIN";assert(AT.GetSmartBuffAssignment("MAGE")=="wisdom")
    class="WARLOCK";assert(AT.GetSmartBuffWarlockStone()=="off" and AT.GetSmartBuffAppearance()==1)
    assert(not AT.db.smartBuffPosition and previous.smartBuffAssignments.classes.MAGE=="kings")
    AT.db,AT.char=account,character
    print("PASS automatic migration, shared editing across characters and explicit reset protection")
end
