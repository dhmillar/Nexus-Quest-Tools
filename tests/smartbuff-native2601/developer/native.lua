-- Native display model. Only this test-engine sees the hidden aura values.
-- The actual addon must use public container config, never aura assignment,
-- visibility or protected readback. No live client.
local playerAlive,targetExists,targetFriendly,targetDead=true,false,false,false
local ownSchool,targetSchool=nil,nil
local learned={[8946]=true,[2782]=true}
local native,declared,visualReads= {},0,0
local providerFailure=false
local stateChanges=0
function UnitExists(u) if u=="player" then return true elseif u=="target" then return targetExists end return false end
function UnitCanAssist(_,u) if u=="player" then return true elseif u=="target" then return targetFriendly end return false end
function UnitIsDeadOrGhost(u) if u=="player" then return not playerAlive elseif u=="target" then return targetDead end return false end
function IsPlayerSpell(id)return learned[id]==true end
function CreateColor(r,g,b,a)return {r=r,g=g,b=b,a=a} end
Enum={CustomAuraButtonDispelTypeTextureStyle={PreserveAsset=3}}
C_Spell.GetSpellName=function(id)if id==8946 then return "Cure Poison" elseif id==2782 then return "Remove Curse" end end
C_Spell.IsSpellHelpful=function()return true end
local baseCreate=CreateFrame
function CreateFrame(kind,name,parent,template)
    if kind~="AuraContainer" then return baseCreate(kind,name,parent,template) end
    assert(not combat and template=="CustomAuraContainerTemplate" and parent~=UIParent and not parent.secure)
    local c=object(parent,false)
    local entry={container=c,host=parent,enabled=false,registered={},unit=nil,filters=nil,dirty=true}
    native[#native+1]=entry
    function c:SetEnabled(v)entry.enabled=v;entry.dirty=true;stateChanges=stateChanges+1 end
    function c:SetEditModePreviewEnabled(v)assert(v==false);entry.preview=v end
    function c:SetUnit(u)assert(u=="player" or u=="target");entry.unit=u;entry.dirty=true;stateChanges=stateChanges+1 end
    function c:UpdateAllAuras()entry.dirty=true;stateChanges=stateChanges+1 end
    function c:SetAuraSlotCandidateFilters(key,filters)
        assert(not combat and key=="NQTManualDispel");entry.filters=filters.includeDispelTypes;entry.dirty=true
    end
    function c:AddAuraSlot(key,filter,options)
        assert(not combat and key=="NQTManualDispel" and filter=="HARMFUL|RAID")
        if providerFailure then error("ordinary native slot registration refused") end
        entry.filters=options.candidateFilters.includeDispelTypes
        local b=object(c,false)
        entry.button=b
        -- Native assignment and its visibility are not exposed to addon.
        local function forbidden()visualReads=visualReads+1;error("native aura visibility inaccessible")end
        b.IsShown=forbidden;b.IsVisible=forbidden;b.GetAlpha=forbidden
        function b:CreateTexture()
            local t=object(b,false)
            function t:SetWidth(v)self.w=v end
            function t:SetHeight(v)self.h=v end
            return t
        end
        function b:AddDispelTypeTexture(t,opts)
            assert(t.parent==b and opts.style==3 and opts.showWhenHarmful==true and opts.showWhenHelpful==false)
            assert(t.color and opts.customDispelColorMap.Poison.g==1 and opts.customDispelColorMap.Curse.g==1)
            entry.registered[#entry.registered+1]=t
            -- Native adopts texture. Subsequent state inspection and writes forbidden.
            t.IsShown=forbidden;t.IsVisible=forbidden;t.GetAlpha=forbidden;t.SetAlpha=forbidden
            t.SetVertexColor=forbidden;t.Show=forbidden;t.Hide=forbidden;t.SetShown=forbidden
        end
        options.initializeFrame(b)
        declared=declared+1
        return b
    end
    return c
end
-- Engine derives its own allowlisted visual independently from secret values,
-- as native ManagedAuraContainer/CustomAuraButton does. Addon cannot read it.
local function engineGlow()
    local count=0
    for _,e in ipairs(native) do
        local school=e.unit=="player" and ownSchool or e.unit=="target" and targetSchool or nil
        if e.host.shown and e.enabled and e.filters and school and e.filters[school] and learned[school=="Poison" and 8946 or 2782] then
            count=count+#e.registered
        end
    end
    return count
end
local path = assert(SOURCE)
assert(loadfile(path))("NQT",AT)
AT.InitSmartBuff()
local manual
for _,f in ipairs(all) do if f.secure and f.attrs.type1=="macro" then manual=f end end
assert(manual and manual.attrs.macrotext1=="/cast [@target,help,nodead][@player] Cure Poison")
local originalMacro=manual.attrs.macrotext1
local driver
for _,f in ipairs(all) do if f.events.UNIT_AURA and f.scripts.OnEvent then driver=f end end
assert(driver)
local function event(e,u)
    assert(driver.events[e],"unregistered "..e)
    driver.scripts.OnEvent(driver,e,u)
end
local function verify(n,label)
    local result=engineGlow()
    if BASELINE then
        assert(result==0)
        print("baseline native absent "..label)
    else
        assert(result==n,label.." expected "..n.." got "..result)
        assert(visualReads==0,"read native secret visual")
        print("PASS "..label.." native="..result)
    end
end
if not BASELINE then assert(#native==1 and declared==1 and #native[1].registered==4 and not native[1].preview and not native[1].host.shown) end
combat=true;secret=true;event("PLAYER_REGEN_DISABLED")
local oldWrites,oldReads=writes,reads
verify(0,"combat no aura")
ownSchool="Poison";now=101
event("UNIT_AURA","player")
verify(4,"secret self first dispel appears")
ownSchool=nil;now=102;event("UNIT_AURA","player")
verify(0,"secret self removal")
ownSchool="Curse";now=103;event("UNIT_AURA","player")
verify(0,"wrong fixed-action school")
ownSchool="Poison";targetExists=true;targetFriendly=true;targetDead=false;targetSchool=nil
event("PLAYER_TARGET_CHANGED")
verify(0,"living friendly target takes priority over self")
targetSchool="Poison";now=104
if not BASELINE then event("UNIT_AURA","target") end
verify(4,"secret friendly out-of-group target")
targetSchool=nil;now=105
if not BASELINE then event("UNIT_AURA","target") end
verify(0,"target native removal")
targetFriendly=false
if not BASELINE then event("UNIT_FACTION","target") else event("PLAYER_TARGET_CHANGED") end
verify(4,"hostile target falls back to self")
targetFriendly=true;targetDead=true
if not BASELINE then event("UNIT_FLAGS","target") else event("PLAYER_TARGET_CHANGED") end
verify(4,"dead target falls back to self")
targetDead=false;targetFriendly="opaque"
event("PLAYER_TARGET_CHANGED")
verify(0,"opaque recipient does not guess")
targetExists=false;targetFriendly=false;event("PLAYER_TARGET_CHANGED")
verify(4,"lost target returns self")
playerAlive=false
if not BASELINE then event("PLAYER_DEAD") end
verify(0,"dead player cannot dispel")
playerAlive=true
if not BASELINE then event("PLAYER_ALIVE") end
verify(4,"alive with secret aura")
learned[8946]=false
if not BASELINE then AT.RefreshSmartBuff() end
verify(0,"lost learned spell")
learned[8946]=true
if not BASELINE then AT.RefreshSmartBuff() end
verify(4,"learned spell recovered")
assert(writes==oldWrites and reads==oldReads and manual.attrs.macrotext1==originalMacro and manual.mouse)
combat=false;secret=false;event("PLAYER_REGEN_ENABLED")
verify(0,"combat end native overlay retires")
if not BASELINE then
    AT.db.smartDebuffPosition={x=200,y=40};AT.RefreshSmartBuff()
    assert(#native==1 and native[1].host.points[1][4]==200 and native[1].host.points[1][5]==40)
    AT.CycleSmartDebuffLeft()
    assert(AT.GetSmartDebuffLeft()=="Remove Curse" and native[1].filters.Curse and not native[1].filters.Poison)
    ownSchool="Curse";combat=true;secret=true;event("PLAYER_REGEN_DISABLED");verify(4,"repositioned selected curse")
    AT.db.smartBuffDruidDebuff=false;AT.RefreshSmartBuff();verify(0,"option off during combat")
    assert(visualReads==0)
end
print("PASS native visual contract: no protected writes or combat aura reads; native coordinates and school filters only")
