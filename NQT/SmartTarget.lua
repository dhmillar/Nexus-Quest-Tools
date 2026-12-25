local _, AT = ...
local NAME = "AutoTrackSmartTargetButton"
local BINDING = "CLICK " .. NAME .. ":LeftButton"
BINDING_HEADER_AUTOTRACK = "Nexus Quest Tools"
_G["BINDING_NAME_" .. BINDING] = "Smart Target (out of combat)"

local smartButton
local lastPress="No Smart Target press since reload."
local pending
local liveNameplates={}
function AT.GetSmartTargetDiagnostic()
    return (smartButton and "Smart Target loaded. " or "Smart Target did not load. ")..lastPress
end
function AT.NoteRecallMacroPress()
    lastPress="The action-bar recall macro ran. It does not mark or ping regular mobs."
end
function AT.NoteSmartMacroExecuted()
    if pending then pending.ran=true end
end
local function readable(value)
    return not (issecretvalue and issecretvalue(value))
end

-- Only select a unit the client identifies as eligible on this hardware press.
-- A name search can't test tap status before choosing among duplicate names.
local function read(api, ...)
    if type(api) ~= "function" then return end
    local ok, first, second, third, fourth = pcall(api, ...)
    if not ok then return end
    if not readable(first) then first=nil end
    if not readable(second) then second=nil end
    if not readable(third) then third=nil end
    if not readable(fourth) then fourth=nil end
    return first,second,third,fourth
end

local function unlocked()
    return read(InCombatLockdown)==false
end
local function nativeWrite(fn,...)
    if not unlocked() or type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and readable(result) and result~=false
end
function AT.RefreshSmartTargetButton()
    if not smartButton or not unlocked() then return end
    if AT.db and AT.db.enabled~=false then
        smartButton:Show()
    else
        smartButton:Hide()
    end
end

-- Session-only redirect of stock bar keys whose current slot
-- contains the owned macro. It never changes saved game keybindings.
local routing
local stockBars={
    {"ActionButton","ACTIONBUTTON"}, {"MultiBarBottomLeftButton","MULTIACTIONBAR1BUTTON"},
    {"MultiBarBottomRightButton","MULTIACTIONBAR2BUTTON"}, {"MultiBarRightButton","MULTIACTIONBAR3BUTTON"},
    {"MultiBarLeftButton","MULTIACTIONBAR4BUTTON"}, {"MultiBar5Button","MULTIACTIONBAR5BUTTON"},
    {"MultiBar6Button","MULTIACTIONBAR6BUTTON"}, {"MultiBar7Button","MULTIACTIONBAR7BUTTON"},
}
local function refreshBarKeys()
    if not routing or not unlocked() then return 0 end
    -- These are this addon's temporary override bindings only. Never
    -- clear or replace them through a rejected/opaque native combat API.
    if not nativeWrite(ClearOverrideBindings,routing) then return 0 end
    if not (AT.db and AT.db.enabled~=false and AT.char) then return 0 end
    local applied={}
    for _,bar in ipairs(stockBars) do
        for i=1,12 do
            local btn=_G[bar[1]..i]
            local action=read(function()return readable(btn) and btn and btn.action end)
            if type(action)=="number" and action>0 and action%1==0 then
                local kind,id=read(GetActionInfo,action)
                if kind=="macro" and type(id)=="number" and read(AT.IsOwnTargetMacro,id)==true then
                    local command=bar[2]..i
                    local k1,k2=read(GetBindingKey,command)
                    for _,key in pairs({k1,k2}) do
                        if type(key)=="string" and key~="" and not applied[key]
                            and read(GetBindingAction,key,true)==command
                            and nativeWrite(SetOverrideBindingClick,routing,false,key,NAME,"LeftButton") then
                            applied[key]=true
                        end
                    end
                end
            end
        end
    end
    local count=0
    for _ in pairs(applied) do count=count+1 end
    return count
end
function AT.RefreshSmartTargetBarKeys() return refreshBarKeys() end

local INERT = "/stopmacro"
local OOC = "/stopmacro [combat]"
local function finite(v)
    return type(v)=="number" and v==v and v>-math.huge and v<math.huge
end

local function sampleContext()
    local x,y,z,map=read(UnitPosition,"player")
    local lib=read(function() return LibStub and LibStub("LibRangeCheck-3.0",true) end)
    return {x=x,y=y,z=z,map=map,lib=type(lib)=="table" and lib}
end

local function sampleRange(unit,ctx)
    local squared,valid=read(UnitDistanceSquared,unit)
    if valid==true and finite(squared) and squared>=0 then
        local yards=math.sqrt(squared);return yards,yards
    end
    if finite(ctx.x) and finite(ctx.y) and finite(ctx.map) then
        local x,y,z,map=read(UnitPosition,unit)
        if finite(x) and finite(y) and map==ctx.map then
            local dx,dy,dz=ctx.x-x,ctx.y-y,finite(ctx.z) and finite(z) and ctx.z-z or 0
            local yards=math.sqrt(dx*dx+dy*dy+dz*dz)
            if finite(yards) then return yards,yards end
        end
    end
    local lo,hi
    if ctx.lib then lo,hi=read(ctx.lib.GetRange,ctx.lib,unit,true) end
    if finite(lo) and lo>=0 and (hi==nil or finite(hi) and hi>=lo) then
        return lo,hi or math.huge
    end
    -- A successful test supplies an upper bound; nil/false can also
    -- indicate the interaction isn't available on this unit.
    local ceiling=read(CheckInteractDistance,unit,3)==true and 10
        or read(CheckInteractDistance,unit,2)==true and 12
        or read(CheckInteractDistance,unit,1)==true and 29 or math.huge
    return 0,ceiling
end

local function candidate(unit,ctx,scope)
    if read(UnitExists, unit) ~= true or read(UnitIsPlayer, unit) ~= false
        or read(UnitIsDeadOrGhost, unit) ~= false or read(UnitPlayerControlled,unit)~=false then return end
    local attack=read(UnitCanAttack,"player",unit)
    if type(attack)~="boolean" or not attack and not scope then return end
    if scope then
        local guid=read(UnitGUID,unit)
        local npc=type(guid)=="string" and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
        if npc~=scope.npc or read(UnitName,unit)~=scope.name then return end
    end
    local tapped=read(UnitIsTapDenied,unit)
    if tapped~=false then return nil, tapped==true and "tagged by another group" or "tap status unavailable" end
    local name = read(UnitName, unit)
    if type(name) ~= "string" then return end
    local lo,hi=sampleRange(unit,ctx or sampleContext())
    return {unit=unit,name=name,lo=lo,hi=hi,attack=attack}
end

local function isNameplateToken(token)
    return readable(token) and type(token)=="string" and token:match("^nameplate%d+$")~=nil
end

local function closest(scope)
    local candidates = {}
    local ctx=sampleContext()
    local blockedMatch=false
    local function check(unit)
        local item, reason = candidate(unit,ctx,scope)
        if item and AT.MatchesSavedTarget(item.name) then candidates[#candidates+1] = item
        elseif reason=="tagged by another group" and AT.MatchesSavedTarget(read(UnitName,unit)) then blockedMatch=true end
    end
    local seen={}
    local function scan(unit)
        if not readable(unit) or type(unit)~="string" or seen[unit] then return end
        seen[unit]=true
        check(unit)
    end
    scan("target")
    scan("mouseover")
    scan("focus")
    scan("softenemy") -- available only when the client exposes a soft enemy
    if scope then scan("softfriend");scan("softinteract") end
    local plateTokens={}
    for token in pairs(liveNameplates) do plateTokens[#plateTokens+1]=token end
    table.sort(plateTokens)
    for _,token in ipairs(plateTokens) do scan(token) end
    local plates=read(C_NamePlate and C_NamePlate.GetNamePlates)
    if type(plates)=="table" then
        for _,plate in ipairs(plates) do
            local ok,token=pcall(function() return plate.namePlateUnitToken end)
            if not ok then token=nil end
            if not isNameplateToken(token) then
                ok,token=pcall(function() return plate.UnitFrame.unit end)
                if not ok then token=nil end
            end
            if isNameplateToken(token) then scan(token) end
        end
    end
    for i = 1, 40 do scan("nameplate"..i) end
    -- A second mob can be readable through a companion or party target
    -- even when the client exposes no nameplate for it.
    scan("pettarget")
    if read(IsInRaid)~=true then
        for i=1,4 do scan("party"..i.."target") end
    end
    local nearestUpper=math.huge
    for _,item in ipairs(candidates) do nearestUpper=math.min(nearestUpper,item.hi) end
    local best
    for _,item in ipairs(candidates) do
        if item.lo<=nearestUpper and (not best or item.hi<best.hi
            or item.hi==best.hi and item.lo<best.lo) then
            best=item
        end
    end
    return best, blockedMatch
end

local function action(item)
    if not item then return end
    local unit = item.unit
    local conditions = "[@"..unit..",exists,"..(item.attack and "harm" or "noharm")..",nodead]"
    local body = OOC
    if unit ~= "target" then
        body = body .. "\n/target "..conditions.." "..unit
    end
    if AT.db.pressSkull then
        body = body .. "\n/tm "..conditions.." !"..AT.GetPrimaryMarker()
        if AT.db.pingWithMarker then body = body .. "\n/ping "..conditions..(item.attack and " Attack" or " Assist") end
    end
    -- Never fall back to a blind by-name search after choosing an eligible unit.
    return body, item
end

local function prepare()
    if not AT.db or AT.db.enabled==false then return end
    if AT.GetBossTargetMacro then
        local active,body,note=AT.GetBossTargetMacro(nil,true)
        if active then
            if note and AT.Say then AT.Say(note) end
            if body then
                if AT.NoteBossMacroPress then AT.NoteBossMacroPress("Smart Target",body) end
                return body
            end
            return nil,nil,note or "no boss found"
        end
    end
    local scope,scoped
    if AT.GetQuestObjectiveMacroTarget then scope,scoped=AT.GetQuestObjectiveMacroTarget() end
    if scoped and not scope then return nil,nil,"quest objective no longer current" end
    local name, corpse
    if not scope then name,corpse=AT.GetSelectedMobForSmartTarget() end
    local selectedTapped=not corpse and read(UnitExists,"target")==true and read(UnitIsTapDenied,"target")==true
    if name and not selectedTapped and not AT.MatchesSavedTarget(name) then
        -- Keep the original select-then-press learning, including corpses.
        -- Learning a name doesn't authorize marking the selected mob.
        if AT.SaveSelectedTarget() then
            if corpse then return end
            return action(closest())
        end
    end
    local found,blockedMatch=closest(scope)
    if found then return action(found) end
    -- Without a readable unit token, native search can find the name, but
    -- its result cannot be tap-checked before native mark/ping in this press.
    -- Do not displace an existing hostile or mark an unchecked search result.
    local search=AT.GetSafeTargetSearchLine and AT.GetSafeTargetSearchLine()
    if search and not selectedTapped and not blockedMatch and read(UnitExists,"target")~=true then
        local body=OOC.."\n/stopmacro [exists]\n"..search.."\n/cleartarget [dead]"
        if #body<=255 then return body,nil,"search" end
    end
    if blockedMatch or selectedTapped then return nil,nil,"tagged mob skipped; no readable eligible match" end
end

local function initialize()
    if not unlocked() then return false end
    -- Binding receiver only: no template art, screen anchor, or mouse hitbox.
    local button=CreateFrame("Button",NAME,UIParent,"SecureActionButtonTemplate")
    button:Hide()
    button:SetAlpha(0)
    button:EnableMouse(false)
    button:RegisterForClicks("AnyUp")
    button:SetAttribute("useOnKeyDown",false)
    button:SetAttribute("type","macro")
    button:SetAttribute("*type1","macro")
    button:SetAttribute("macrotext",INERT)
    button:SetScript("PreClick",function(self,physicalButton,down)
        pending=nil
        if not unlocked() then lastPress="No confirmed out-of-combat state; no safe target change was attempted."; return end
        self:SetAttribute("macrotext",INERT)
        self:SetAttribute("*macrotext1",INERT)
        if not readable(down) or not readable(physicalButton) or down or physicalButton~="LeftButton" then return end
        local ok,body,item,note=pcall(prepare)
        if not ok then lastPress="Could not prepare a secure action."; return end
        if not body then
            local _,reason=candidate("target")
            lastPress="No eligible action: "..(note or reason or "no matching living enemy was readable").."."
            return
        end
        if (item or note=="search") and AT.MuteTargetMacroSounds then AT.MuteTargetMacroSounds() end
        pending={ran=false, unit=item and item.unit, wantsMark=AT.db.pressSkull==true,
            wantsPing=AT.db.pressSkull==true and AT.db.pingWithMarker==true, search=note=="search", assist=item and not item.attack}
        lastPress="Prepared a secure action."
        if (item or pending.search) and #body+9<=255 then
            body=body.."\n/atmob z"
            pending.checkDispatch=true
        end
        self:SetAttribute("macrotext",body)
        self:SetAttribute("*macrotext1",body)
    end)
    button:SetScript("PostClick",function(self)
        if unlocked() then
            self:SetAttribute("macrotext",INERT)
            self:SetAttribute("*macrotext1",INERT)
        end
        local press=pending
        if not press then return end
        local function report()
            if pending~=press then return end
            pending=nil
            if press.checkDispatch and not press.ran then
                lastPress="WoW did not reach the end of the secure macro."
            elseif press.search then
                local current=read(UnitName,"target")
                lastPress=current and AT.MatchesSavedTarget(current)
                    and "Saved mob found. Press again to check its tag and mark/ping."
                    or "Native name search did not find the saved mob."
            elseif not press.unit then
                lastPress="Boss macro dispatched."
            else
                local mark=read(GetRaidTargetIndex,press.unit)
                lastPress=(press.ran and "Secure macro ran. " or "Secure action dispatched. ")
                    ..(press.wantsMark and (mark==AT.GetPrimaryMarker() and "Marker confirmed. " or "Marker not confirmed. ") or "Marker disabled. ")
                    ..(press.wantsPing and (press.assist and "Assist ping requested." or "Attack ping requested.") or "Ping disabled.")
            end
        end
        if C_Timer and type(C_Timer.After)=="function" then
            local ok,result=pcall(C_Timer.After,.25,report)
            if not ok or not readable(result) or result==false then report() end
        else report() end
    end)
    smartButton=button
    if RegisterStateDriver and SetOverrideBindingClick and ClearOverrideBindings
        and GetActionInfo and GetBindingKey and GetBindingAction then
        local owner=CreateFrame("Frame",nil,UIParent,"SecureHandlerStateTemplate")
        owner:SetAttribute("_onstate-nqtcombat", 'if newstate == "combat" then self:ClearBindings() end')
        local ok,result=pcall(RegisterStateDriver,owner,"nqtcombat","[combat] combat; peace")
        if ok and readable(result) and result~=false then
            routing=owner
            for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","ACTIONBAR_SLOT_CHANGED",
                "ACTIONBAR_PAGE_CHANGED","UPDATE_BINDINGS","UPDATE_MACROS","UPDATE_BONUS_ACTIONBAR",
                "UPDATE_OVERRIDE_ACTIONBAR","UPDATE_VEHICLE_ACTIONBAR"}) do
                pcall(owner.RegisterEvent,owner,event)
            end
            local pendingKeys
            owner:SetScript("OnEvent",function()
                if not unlocked() or pendingKeys then return end
                if not (C_Timer and type(C_Timer.After)=="function") then refreshBarKeys();return end
                local ticket,arming={},true
                pendingKeys=ticket
                local ok,result=pcall(C_Timer.After,0,function()
                    if pendingKeys~=ticket then return end
                    pendingKeys=nil
                    if not arming then refreshBarKeys() end
                end)
                arming=false
                if pendingKeys==ticket and (not ok or not readable(result) or result==false) then pendingKeys=nil end
            end)
            refreshBarKeys()
        end
    end
    AT.RefreshSmartTargetButton()
    local visibility=CreateFrame("Frame")
    visibility:RegisterEvent("PLAYER_REGEN_ENABLED")
    visibility:RegisterEvent("PLAYER_ENTERING_WORLD")
    visibility:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    visibility:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
    visibility:SetScript("OnEvent",function(_,event,unit)
        if event=="PLAYER_REGEN_ENABLED" then AT.RefreshSmartTargetButton()
        elseif event=="PLAYER_ENTERING_WORLD" then liveNameplates={}
        elseif isNameplateToken(unit) then
            liveNameplates[unit]=event=="NAME_PLATE_UNIT_ADDED" and true or nil
        end
    end)
    return true
end

local init=CreateFrame("Frame")
init:RegisterEvent("PLAYER_LOGIN")
init:SetScript("OnEvent",function(self,event)
    if smartButton or initialize() then
        for _,e in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED"})do
            pcall(self.UnregisterEvent,self,e)
        end
    else
        -- A cold native combat-status read is not permission to create a
        -- protected button. Retry a real later login/world/combat event.
        if event=="PLAYER_LOGIN" then pcall(self.UnregisterEvent,self,event) end
        pcall(self.RegisterEvent,self,"PLAYER_REGEN_ENABLED")
        pcall(self.RegisterEvent,self,"PLAYER_ENTERING_WORLD")
    end
end)
