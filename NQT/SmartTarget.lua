local _, AT = ...
local NAME = "AutoTrackSmartTargetButton"
local BINDING = "CLICK " .. NAME .. ":LeftButton"
BINDING_HEADER_AUTOTRACK = "Nexus Quest Tools"
_G["BINDING_NAME_" .. BINDING] = "Smart Target (out of combat)"

local smartButton,buttonDraft
local disarmButton,receiverGeometry,receiverReady,ensureRouting,retireReceiver,clearRouting,routingReady
local buttonScripts,receiverFaulted
local routingScript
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
local function frameObserved(frame,key,expected,...)
    local ok,method=pcall(function()return frame[key]end)
    if not ok or not readable(method) or type(method)~="function" then return false end
    local got,value=pcall(method,frame,...)
    return got and readable(value) and rawequal(value,expected)
end
local function nativeWritable(frame)
    return frame~=nil and readable(frame) and unlocked()
        and frameObserved(frame,"IsForbidden",false) and frameObserved(frame,"CanChangeProtectedState",true)
end
local function nativeWrite(fn,...)
    local frame=select(1,...)
    if not nativeWritable(frame) or not readable(fn) or type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and readable(result) and result~=false
end
local function attributeMatches(frame,key,wanted)
    local known,method=pcall(function()return frame.GetAttribute end)
    if not known or not readable(method) or type(method)~="function" then return false end
    local ok,value=pcall(method,frame,key)
    return ok and readable(value) and value==wanted
end
local function nativeScript(frame,key,fn)
    return frameObserved(frame,"GetScript",fn,key)
        or nativeWrite(frame.SetScript,frame,key,fn) and frameObserved(frame,"GetScript",fn,key)
end
local function inertAction(frame)
    return attributeMatches(frame,"type",nil) and attributeMatches(frame,"*type1",nil)
        or attributeMatches(frame,"macrotext","/stopmacro") and attributeMatches(frame,"*macrotext1","/stopmacro")
end
local function nativeAttribute(frame,key,value)
    return nativeWrite(frame.SetAttribute,frame,key,value) and attributeMatches(frame,key,value)
end
function AT.RefreshSmartTargetButton()
    if not smartButton or not nativeWritable(smartButton) then return end
    local enabled=AT.db and AT.db.enabled~=false
    if not disarmButton(smartButton) or not enabled or not receiverGeometry(smartButton)
        or not buttonScripts or not nativeScript(smartButton,"PreClick",buttonScripts.pre)
        or not nativeScript(smartButton,"PostClick",buttonScripts.post)
        or not nativeAttribute(smartButton,"type","macro") or not nativeAttribute(smartButton,"*type1","macro") then
        retireReceiver(smartButton);return
    end
    if not frameObserved(smartButton,"IsEnabled",true)
        and (not nativeWrite(smartButton.Enable,smartButton) or not frameObserved(smartButton,"IsEnabled",true)) then
        retireReceiver(smartButton);return
    end
    if not nativeWrite(smartButton.Show,smartButton) or not frameObserved(smartButton,"IsShown",true) then
        retireReceiver(smartButton);return
    end
    receiverFaulted=false
end
-- Session-only redirect of stock bar keys whose current slot
-- contains the owned macro. It never changes saved game keybindings.
local routing,routingDraft
local routedKeys={}
local routeEvents={"PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","ACTIONBAR_SLOT_CHANGED",
    "ACTIONBAR_PAGE_CHANGED","UPDATE_BINDINGS","UPDATE_MACROS","UPDATE_BONUS_ACTIONBAR",
    "UPDATE_OVERRIDE_ACTIONBAR","UPDATE_VEHICLE_ACTIONBAR"}
local stockBars={
    {"ActionButton","ACTIONBUTTON"}, {"MultiBarBottomLeftButton","MULTIACTIONBAR1BUTTON"},
    {"MultiBarBottomRightButton","MULTIACTIONBAR2BUTTON"}, {"MultiBarRightButton","MULTIACTIONBAR3BUTTON"},
    {"MultiBarLeftButton","MULTIACTIONBAR4BUTTON"}, {"MultiBar5Button","MULTIACTIONBAR5BUTTON"},
    {"MultiBar6Button","MULTIACTIONBAR6BUTTON"}, {"MultiBar7Button","MULTIACTIONBAR7BUTTON"},
}
clearRouting=function()
    if not routing or not unlocked() then return false end
    if not nativeWrite(ClearOverrideBindings,routing) then return false end
    for key in pairs(routedKeys)do
        local current=read(GetBindingAction,key,true)
        if type(current)~="string" or current==BINDING then return false end
    end
    routedKeys={}
    return true
end
local function refreshBarKeys()
    if not routing or not unlocked() then return 0 end
    if not clearRouting() then return 0 end
    if not (AT.db and AT.db.enabled~=false and AT.char and not receiverFaulted and receiverReady and receiverReady(smartButton)
        and frameObserved(smartButton,"IsShown",true) and routingReady(routing)) then return 0 end
    local applied,attempted={},{}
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
                        if type(key)=="string" and key~="" and not attempted[key]
                            and read(GetBindingAction,key,true)==command then
                            -- Keep the exact attempted key before any native
                            -- write. A contradictory/opaque setter receipt may
                            -- still have installed an override owned by us.
                            attempted[key]=true
                            local accepted=nativeWrite(SetOverrideBindingClick,routing,false,key,NAME,"LeftButton")
                            local current=read(GetBindingAction,key,true)
                            if accepted and current==BINDING then applied[key]=true
                            else
                                routedKeys=attempted
                                -- Clear only our temporary routing owner's
                                -- overrides; failed/opaque cleanup keeps the
                                -- attempted receipt for the next legal event.
                                clearRouting()
                                return 0
                            end
                        end
                    end
                end
            end
        end
    end
    routedKeys=applied
    local count=0
    for _ in pairs(applied) do count=count+1 end
    return count
end
function AT.RefreshSmartTargetBarKeys()
    if routing and not routingReady(routing) then
        if not clearRouting() then return 0 end
        routingDraft=routing;routing=nil
    end
    if not routing and smartButton and AT.db and AT.db.enabled~=false and ensureRouting then ensureRouting() end
    return refreshBarKeys()
end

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

disarmButton=function(button)
    if not nativeWritable(button) then return false end
    local t=nativeAttribute(button,"type",nil)
    local t1=nativeAttribute(button,"*type1",nil)
    local m=nativeAttribute(button,"macrotext",INERT)
    local m1=nativeAttribute(button,"*macrotext1",INERT)
    return t and t1 and m and m1
end
receiverGeometry=function(button)
    return nativeWritable(button) and frameObserved(button,"GetParent",UIParent) and frameObserved(button,"GetAlpha",0)
        and frameObserved(button,"IsMouseEnabled",false) and frameObserved(button,"IsMouseClickEnabled",false)
end
receiverReady=function(button)
    return receiverGeometry(button) and not receiverFaulted and buttonScripts
        and frameObserved(button,"GetScript",buttonScripts.pre,"PreClick")
        and frameObserved(button,"GetScript",buttonScripts.post,"PostClick")
        and frameObserved(button,"IsEnabled",true)
end
retireReceiver=function(button)
    receiverFaulted=true
    -- Native disabled state and clearing temporary owned overrides are
    -- independent safeguards. Hiding alone does not establish that a saved
    -- CLICK binding cannot dispatch. Never force a protected mutation.
    local disabled=frameObserved(button,"IsEnabled",false)
        or nativeWrite(button.Disable,button) and frameObserved(button,"IsEnabled",false)
    if nativeWritable(button) then nativeWrite(button.Hide,button) end
    if routing then clearRouting() end
    return disabled
end
routingReady=function(owner)
    if not nativeWritable(owner) or not routingScript or not frameObserved(owner,"GetScript",routingScript,"OnEvent")
        or not attributeMatches(owner,"state-nqtcombat","peace") then return false end
    for _,event in ipairs(routeEvents)do if not frameObserved(owner,"IsEventRegistered",true,event) then return false end end
    return true
end
ensureRouting=function()
    if routing or not smartButton or not unlocked() then return end
    if not (RegisterStateDriver and SetOverrideBindingClick and ClearOverrideBindings
        and GetActionInfo and GetBindingKey and GetBindingAction) then return end
    local owner=routingDraft or read(CreateFrame,"Frame",nil,UIParent,"SecureHandlerStateTemplate")
    if not owner then return end
    routingDraft=owner
    if not nativeWritable(owner) or not frameObserved(owner,"GetParent",UIParent) then return end
    -- Only an ordinary stale supported peace state is ours to clear.
    -- Unknown or contradictory combat state cannot authorize a reset.
    local known,getter=pcall(function()return owner.GetAttribute end)
    if not known or not readable(getter) or type(getter)~="function" then return end
    local ok,state=pcall(getter,owner,"state-nqtcombat")
    if not ok or not readable(state) or (state~=nil and state~="peace") then return end
    if state=="peace" and not nativeAttribute(owner,"state-nqtcombat",nil) then return end
    local rule='if newstate == "combat" then self:ClearBindings() end'
    if not nativeAttribute(owner,"_onstate-nqtcombat",rule)
        or not attributeMatches(owner,"state-nqtcombat",nil)
        or not frameObserved(owner,"GetParent",UIParent)
        or not nativeWrite(RegisterStateDriver,owner,"nqtcombat","[combat] combat; peace")
        or not attributeMatches(owner,"state-nqtcombat","peace") then return end
    local pendingKeys
    local function bindingClock()local v=read(GetTime);if type(v)=="number" and v==v and v>=0 and v<math.huge then return v end end
    local handler=function()
        if routing~=owner or not unlocked() then return end
        local t=bindingClock()
        if pendingKeys then
            if t and pendingKeys.at and (t<pendingKeys.at or t-pendingKeys.at>=.5) then pendingKeys=nil
            else if t and not pendingKeys.at then pendingKeys.at=t end;return end
        end
        if not (C_Timer and type(C_Timer.After)=="function") then return end
        local ticket,arming={at=t},true
        pendingKeys=ticket
        local ok,result=pcall(C_Timer.After,0,function()
            if pendingKeys~=ticket then return end
            pendingKeys=nil
            if not arming then refreshBarKeys() end
        end)
        arming=false
        if pendingKeys==ticket and (not ok or not readable(result) or result==false) then pendingKeys=nil end
    end
    if not nativeScript(owner,"OnEvent",handler) then return end
    for _,event in ipairs(routeEvents)do
        if not frameObserved(owner,"IsEventRegistered",true,event) and
            (not nativeWrite(owner.RegisterEvent,owner,event) or not frameObserved(owner,"IsEventRegistered",true,event)) then return end
    end
    routingScript=handler
    if not routingReady(owner) then return end
    routing=owner;routingDraft=nil
end

local function initialize()
    if not unlocked() then return false end
    -- Existing binding receiver only: no template art, screen anchor, or
    -- mouse hitbox. Failed native setup retains one hidden inert draft.
    local button=buttonDraft or read(CreateFrame,"Button",NAME,UIParent,"SecureActionButtonTemplate")
    if not button then return false end
    buttonDraft=button
    if not nativeWritable(button) or not nativeWrite(button.Hide,button) or not frameObserved(button,"IsShown",false)
        or (not frameObserved(button,"IsEnabled",false) and
            (not nativeWrite(button.Disable,button) or not frameObserved(button,"IsEnabled",false)))
        or not nativeWrite(button.SetAlpha,button,0) or not nativeWrite(button.EnableMouse,button,false)
        or not receiverGeometry(button) or not nativeWrite(button.RegisterForClicks,button,"AnyUp")
        or not nativeAttribute(button,"useOnKeyDown",false) or not disarmButton(button) then return false end
    -- Retain an explicitly inert initial macro type for the existing
    -- stock template. Every physical press disarms before fresh setup.
    if not nativeAttribute(button,"type","macro") or not nativeAttribute(button,"*type1","macro") then disarmButton(button);return false end
    local pre=function(self,physicalButton,down)
        pending=nil
        if not receiverReady(self) then
            if unlocked() and not inertAction(self) then retireReceiver(self) end
            lastPress="No confirmed out-of-combat state; no safe target change was attempted.";return
        end
        if not disarmButton(self) then
            if inertAction(self) then lastPress="Native action reset unavailable; no action prepared."
            else
                local disabled=retireReceiver(self)
                lastPress=disabled and "Native action reset unavailable; Smart Target disabled." or "Native reset and disable unavailable; avoid Smart Target until recovery."
            end
            return
        end
        if not readable(down) or not readable(physicalButton) or down or physicalButton~="LeftButton" then return end
        local ok,body,item,note=pcall(prepare)
        if not ok then lastPress="Could not prepare a secure action.";return end
        if not body then
            local _,reason=candidate("target")
            lastPress="No eligible action: "..(note or reason or "no matching living enemy was readable").."."
            return
        end
        -- Existing Smart Target is OOC only. Never arm a different native
        -- macro contract or exceed the existing smart-boss compiler limit.
        if not readable(body) or type(body)~="string" or #body>900 or body:sub(1,#OOC)~=OOC then
            lastPress="Native action body was not available.";return
        end
        local press={ran=false,unit=item and item.unit,wantsMark=AT.db.pressSkull==true,
            wantsPing=AT.db.pressSkull==true and AT.db.pingWithMarker==true,search=note=="search",assist=item and not item.attack}
        if (item or press.search) and #body+9<=255 then body=body.."\n/atmob z";press.checkDispatch=true end
        -- Publish the native action type only after *both* existing
        -- macrotext receipts are exact and readable for this physical click.
        if not nativeAttribute(self,"macrotext",body) or not nativeAttribute(self,"*macrotext1",body)
            or not nativeAttribute(self,"type","macro") or not nativeAttribute(self,"*type1","macro") then
            if not disarmButton(self) and not inertAction(self) then retireReceiver(self) end
            lastPress="Native action setup was refused.";return
        end
        pending=press;lastPress="Prepared a secure action."
        if (item or press.search) and AT.MuteTargetMacroSounds then AT.MuteTargetMacroSounds() end
    end
    local post=function(self)
        if unlocked() and not disarmButton(self) and not inertAction(self) then
            local disabled=retireReceiver(self)
            pending=nil
            lastPress=disabled and "Native action reset unavailable; Smart Target disabled." or "Native reset and disable unavailable; avoid Smart Target until recovery."
            return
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
    end
    if not nativeScript(button,"PreClick",pre) or not nativeScript(button,"PostClick",post) then
        disarmButton(button);retireReceiver(button);return false
    end
    buttonScripts={pre=pre,post=post}
    smartButton=button;buttonDraft=nil
    AT.RefreshSmartTargetButton()
    AT.RefreshSmartTargetBarKeys()
    local visibility=CreateFrame("Frame")
    visibility:RegisterEvent("PLAYER_REGEN_ENABLED")
    visibility:RegisterEvent("PLAYER_ENTERING_WORLD")
    visibility:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    visibility:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
    visibility:SetScript("OnEvent",function(_,event,unit)
        if event=="PLAYER_REGEN_ENABLED" then AT.RefreshSmartTargetButton();if not routing then AT.RefreshSmartTargetBarKeys() end
        elseif event=="PLAYER_ENTERING_WORLD" then liveNameplates={};if not routing then AT.RefreshSmartTargetBarKeys() end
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
