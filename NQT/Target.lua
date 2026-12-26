local _, AT = ...
local marker, previousMarker, oldMarker, v1Marker = "#AT4", "#AT3:t", "# AT2:target", "# AutoTrack:owned:v1"
local icon = 134400
local macroNames = { "Auto Track", "Auto Track AT" }
local setupLine = "/atmob [btn:2]e;c"
local captureCondition = "[harm,nodead,nocombat,nomod]"
local recallStop = "/stopmacro [btn:2]" .. captureCondition
local recallPrefix, partialPrefix = "/targetexact ", "/target "
local cleanupLine = "/cleartarget [dead]"
local quietLine = "/atmob q"
local tapLine = "/atmob m"
local markerNames = {"Star","Circle","Diamond","Triangle","Moon","Square","X","Skull"}
AT.MarkerNames = markerNames

function AT.GetPrimaryMarker()
    local id = AT.char and AT.char.primaryMarker
    if issecretvalue and issecretvalue(id) or type(id) ~= "number" or id < 1 or id > 8 or id % 1 ~= 0 then return 8 end
    return id
end

function AT.GetSecondaryMarker()
    return AT.GetPrimaryMarker() == 7 and 6 or 7
end

local function markLine(condition)
    return "/tm [" .. condition .. "] !" .. AT.GetPrimaryMarker()
end

local function pingLine(condition)
    return "/ping [@target," .. condition .. "] Attack"
end

local maxNameLength = 255 - #table.concat({marker, setupLine, recallStop, recallPrefix, cleanupLine}, "\n")

local function say(message)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff38ddd1Nexus Quest Tools:|r " .. message) end
end

local function private(value)
    return type(issecretvalue) == "function" and issecretvalue(value)
end

local function combatState()
    local ok,value=pcall(InCombatLockdown)
    if ok and not private(value) and type(value)=="boolean" then return value end
end
local function unlocked() return combatState()==false end
local function macroInfo(id)
    if type(GetMacroInfo)~="function" then return nil,nil,nil,false end
    local ok,name,texture,body=pcall(GetMacroInfo,id)
    -- Empty native slots are ordinary nil; a cold or opaque record is
    -- not free space or proof of an unrelated macro's ownership.
    if not ok or private(name) or private(body)
        or name~=nil and (type(name)~="string" or type(body)~="string")
        or name==nil and body~=nil then return nil,nil,nil,false end
    return name,texture,body,true
end
local function cursorIs(want,macroID)
    if type(GetCursorInfo)~="function" then return false end
    local ok,value,index=pcall(GetCursorInfo)
    return ok and not private(value) and value==want
        and (macroID==nil or not private(index) and type(index)=="number" and index==macroID)
end
-- Reject any native timer that refuses or calls prematurely; a late
-- callback from a rejected attempt never acquires macro/sound ownership.
local function nativeAfter(delay,callback)
    if not C_Timer or type(C_Timer.After)~="function" then return false end
    local accepted,premature,consumed
    local ok,result=pcall(C_Timer.After,delay,function()
        if accepted==nil then premature=true;return end
        if not accepted or consumed then return end
        consumed=true;callback()
    end)
    accepted=ok and not premature and not private(result) and result~=false
    return accepted
end
local function nativeClock()
    local ok,t=pcall(GetTime)
    if ok and not private(t) and type(t)=="number" and t==t and t>=0 and t<math.huge then return t end
end
local function ownedBody(body)
    return not private(body) and type(body) == "string"
        and (body:sub(1,#marker+1) == marker .. "\n" or body:sub(1,#previousMarker+1) == previousMarker .. "\n"
            or body:sub(1,#oldMarker+1) == oldMarker .. "\n"
            or body:sub(1,#v1Marker+1) == v1Marker .. "\n")
end

local function validName(value)
    if private(value) or type(value) ~= "string" then return nil end
    value = value:gsub("^ +", ""):gsub(" +$", "")
    if #value == 0 or #value > maxNameLength or value:find("[%c%[%];|/]") then return nil end
    return value
end

function AT.GetTargetName()
    return AT.char and validName(AT.char.targetName)
end

function AT.IsPartialTarget()
    return AT.char and AT.char.targetPartial == true or false
end

local function matchesSaved(name)
    local saved = AT.GetTargetName()
    if name == saved then return true end
    if not name or not saved or not AT.IsPartialTarget() then return false end
    return name:lower():find(saved:lower(), 1, true) ~= nil
end

local function validPartial(name)
    if name:find("[%%*?]") then return false end
    -- /target can also interpret a unit token; a typed text query must not.
    local token = name:lower()
    while token:sub(-6)=="target" and token~="target" do token=token:sub(1,-7) end
    local reserved = {player=true, target=true, pet=true, focus=true, mouseover=true,
        vehicle=true, npc=true, none=true, softenemy=true, softfriend=true, softinteract=true}
    if reserved[token] then return false end
    for _,prefix in ipairs({"party","partypet","raid","raidpet","arena","arenapet","boss","nameplate","maintank","mainassist"}) do
        if token:match("^" .. prefix .. "%d+$") then return false end
    end
    return true
end

function AT.GetSafeTargetSearchLine()
    local saved=AT.GetTargetName()
    if not saved then return end
    local partial=AT.IsPartialTarget()
    if partial and not validPartial(saved) then return end
    return (partial and "/target " or "/targetexact ").."[noexists] "..saved
end

local function enabled()
    return not AT.db or AT.db.enabled ~= false
end

local targetStop = "/stopmacro [btn:2][dead]"
local targetConditional = "[nocombat,noharm][noexists] "
local compactConditional = "[noexists] "

-- For both option states, no existing living hostile or selected corpse
-- can be displaced by recall. An out-of-combat selection is learned first.
local function targetBody(name, compact)
    local lines = {marker, setupLine}
    if not enabled() then return table.concat(lines,"\n") end
    lines[#lines+1] = targetStop
    local safetyEnd = #lines
    if name then
        lines[#lines+1] = (AT.IsPartialTarget() and partialPrefix or recallPrefix)
            .. (compact and compactConditional or targetConditional) .. name
        lines[#lines+1] = cleanupLine
    end
    local left = 255 - #table.concat(lines,"\n")
    if left < 0 then return end
    -- A normal macro cannot branch on tap status. Do not send a blind marker or ping.
    if name and AT.db and AT.db.quietTarget and left >= #quietLine+1 then
        table.insert(lines,safetyEnd+1,quietLine)
        left = left-#quietLine-1
    end
    if name and left >= #tapLine+1 then lines[#lines+1]=tapLine end
    return table.concat(lines,"\n")
end

local bossMacroUntil,bossRefreshQueued=0,false
local ownedBossBody
local function macroBody(name)
    if AT.GetBossTargetMacro then
        local prefix=marker.."\n/atmob [btn:2]e;h\n/stopmacro [btn:2][combat]\n"
        local active,body=AT.GetBossTargetMacro(true,nil,255-#prefix+#"/stopmacro [combat]\n")
        if active then
            if body then body=body:gsub("^/stopmacro %[combat%]\n","",1) end
            local out=prefix..(body or "/atmob b")
            if #out<=255 then return out end
            return marker.."\n/atmob [btn:2]e;b"
        end
    end
    return targetBody(name,false) or targetBody(name,true) or targetBody(nil,true)
end
function AT.GetMarkerPingNotice()
    if not (AT.db and AT.db.enabled and AT.db.pressSkull) then return end
    return "Smart Target marks tag-eligible mobs and verified living quest creature objectives."
end

function AT.IsOwnTargetMacro(id)
    if private(id) or type(id) ~= "number" or not GetMacroInfo then return false end
    local limits = Constants and Constants.MacroConsts or {}
    local first = limits.MAX_ACCOUNT_MACROS or MAX_ACCOUNT_MACROS or 120
    if id <= first then return false end
    local _,_,body,known=macroInfo(id)
    return known and ownedBody(body) or false
end

local function findMacro()
    local taken = {}
    local limits = Constants and Constants.MacroConsts or {}
    local bankStart = limits.MAX_ACCOUNT_MACROS or MAX_ACCOUNT_MACROS or 120
    local bankCount = limits.MAX_CHARACTER_MACROS or MAX_CHARACTER_MACROS or 18
    for i = 1, bankStart + bankCount do
        local name,texture,body,known=macroInfo(i)
        if not known then return nil,nil,nil,nil,false end
        if name then
            taken[name] = true
            if i > bankStart and ownedBody(body) then
                return i,name,body,texture,true
            end
        end
    end
    for _, name in ipairs(macroNames) do
        if not taken[name] then return nil,name,nil,nil,true end
    end
    return nil,nil,nil,nil,true
end

local function syncMacro(create)
    if not unlocked() then return false, "The target macro can only be edited out of combat." end
    if not create and (bossMacroUntil==nil or bossMacroUntil>0) then
        local t=nativeClock()
        if not t then return false,"The native macro timing is temporarily unavailable." end
        if bossMacroUntil==nil then bossMacroUntil=t+.09 end
        if t<bossMacroUntil then
            if not bossRefreshQueued then
                local ticket={}
                bossRefreshQueued=ticket
                local accepted=nativeAfter(math.max(.01,bossMacroUntil-t),function()
                    if bossRefreshQueued~=ticket then return end
                    bossRefreshQueued=nil
                    if AT.RefreshBossActionBar then AT.RefreshBossActionBar() end
                end)
                if not accepted and bossRefreshQueued==ticket then bossRefreshQueued=nil end
            end
            return true
        end
        bossRefreshQueued,bossMacroUntil=nil,0
    end
    if not GetMacroInfo or not CreateMacro or not EditMacro then
        return false, "This client does not expose the macro editor."
    end
    local id,label,previous,_,known=findMacro()
    if not known then return false,"WoW’s macro list is temporarily unavailable." end
    if not id and not create then return true end
    if not label then return false, "Both Auto Track macro names are already in use." end
    local body = macroBody(AT.GetTargetName())
    if #body > 255 then return false, "That name is too long for a WoW macro." end
    if id and previous == body then ownedBossBody=body;return true, nil, id end
    if not unlocked() then return false,"Leave combat before editing the macro." end
    local ok, result
    if id then
        ok, result = pcall(EditMacro, id, label, nil, body)
    else
        ok, result = pcall(CreateMacro, label, icon, body, true)
    end
    if ok and not private(result) and result~=false then
        local actualID, _, actualBody = findMacro()
        if actualID and actualBody == body then ownedBossBody=body;return true, nil, actualID end
    end
    if id and type(previous)=="string" and previous:find("/cleartarget [nocombat]", 1, true) then
        return false, "The old target macro still clears your target. Close Macros and /reload out of combat before using it."
    end
    return false, id and "WoW did not update the existing target macro. Close the Macros window and try again." or
        "WoW could not create the character macro. Check for a free character macro slot."
end

function AT.EnsureTargetMacro()
    return syncMacro(true)
end
function AT.RefreshBossActionBar()
    if unlocked() then return syncMacro(false) end
end

function AT.PickupTargetMacro()
    if not unlocked() then return false,"Leave combat before picking up the macro." end
    if not cursorIs(nil) then return false,"Clear your cursor before picking up the macro." end
    local ok, err, id = AT.EnsureTargetMacro()
    if not ok then return false, err end
    local name,_,body,known=macroInfo(id)
    if not (known and name and ownedBody(body) and body==ownedBossBody) then
        return false,"WoW's target macro is temporarily unavailable."
    end
    if not unlocked() or not cursorIs(nil) then return false,"Clear your cursor and leave combat before picking up the macro." end
    local picked,result = pcall(PickupMacro, id)
    if picked and not private(result) and result~=false and cursorIs("macro",id) then
        local actualName,_,actualBody,readable=macroInfo(id)
        if readable and actualName==name and actualBody==body then return true end
    end
    -- CURSOR_CHANGED is synchronous. Do not report success for another
    -- macro, or change/clear whatever the player now holds.
    return false, "Check your cursor. If needed, open /macro and drag the Auto Track character macro to your bar."
end

-- An independent native macro avoids modifier/keybind collisions and the name macro's byte budget.
local function findNativeMacro(header, labels)
    local limits = Constants and Constants.MacroConsts or {}
    local bankStart = limits.MAX_ACCOUNT_MACROS or MAX_ACCOUNT_MACROS or 120
    local bankCount = limits.MAX_CHARACTER_MACROS or MAX_CHARACTER_MACROS or 18
    local taken = {}
    for i = 1, bankStart + bankCount do
        local name,texture,body,known=macroInfo(i)
        if not known then return nil,nil,nil,nil,false end
        if not private(name) and type(name) == "string" then taken[name] = true end
        if i > bankStart and not private(body) and type(body) == "string"
            and body:sub(1, #header + 1) == header .. "\n" then
            return i,name,body,texture,true
        end
    end
    for _, name in ipairs(labels) do
        if not taken[name] then return nil,name,nil,nil,true end
    end
    return nil,nil,nil,nil,true
end

local function isAutomaticMacroIcon(texture)
    return not private(texture) and (texture == 134400 or (type(texture) == "string"
        and texture:lower():find("inv_misc_questionmark", 1, true) ~= nil))
end

local function syncNative(header, labels, asset, command, create, replaceLegacyIcon, alternateIcon)
    if not unlocked() then return false,"Leave combat before editing the macro." end
    if not (GetMacroInfo and CreateMacro and EditMacro) then return false, "WoW's macro editor is unavailable." end
    if private(command) or type(command)~="string" or #header+1+#command>255 then return false,"This macro exceeds WoW's macro limit or is unavailable." end
    local id,name,previous,texture,known=findNativeMacro(header,labels)
    if not known then return false,"WoW’s macro list is temporarily unavailable." end
    if not id and not create then return true end
    if not name then return false, "Both names for this Auto Track macro are already in use." end
    local body = header .. "\n" .. command
    -- Keep a real icon when Smart Buff intentionally has no spell to cast.
    -- Migrate the old question mark or generic buff icon, not a custom icon.
    local automatic = asset == 134400
    local replaceIcon = id and replaceLegacyIcon and not private(texture) and texture ~= asset and
        (texture == nil or texture == 135987 or (alternateIcon and texture == alternateIcon)
            or (not automatic and isAutomaticMacroIcon(texture)))
    if previous ~= body or replaceIcon then
        if not unlocked() then return false,"Leave combat before editing the macro." end
        local ok,result
        if id then ok,result=pcall(EditMacro, id, name, replaceIcon and asset or nil, body)
        else ok,result=pcall(CreateMacro, name, asset, body, true) end
        if not ok or private(result) or result==false then
            return false,"WoW did not save the macro. Close /macro and check for a free character macro slot."
        end
        local updatedID, _, actual, updatedTexture = findNativeMacro(header, labels)
        if not updatedID or actual ~= body or (replaceIcon and (private(updatedTexture) or (updatedTexture ~= asset and not (automatic and isAutomaticMacroIcon(updatedTexture))))) then
            return false, "WoW did not save the macro. Close /macro and check for a free character macro slot."
        end
        id = updatedID
    end
    return true, nil, id, name
end

local function pickupNative(header, labels, asset, command, migrateQuestionIcon, alternateIcon)
    if not unlocked() then return false, "Leave combat before setting up this macro." end
    if not PickupMacro then return false, "WoW's macro editor is unavailable." end
    if not unlocked() or not cursorIs(nil) then return false,"Clear your cursor and leave combat before picking up the macro." end
    local ready, why, id, name = syncNative(header, labels, asset, command, true, migrateQuestionIcon, alternateIcon)
    if not ready then return false, why end
    if not unlocked() or not cursorIs(nil) then return false,"Leave combat and clear your cursor before picking up the macro." end
    local ok,result = pcall(PickupMacro, id)
    if not ok or private(result) or result==false or not cursorIs("macro") then
        return false, "Open /macro and drag the " .. name .. " character macro to an empty action-bar slot."
    end
    return true
end

local buffHeader, buffLabels = "# NQT:smart-buff:v1", {"NQT Smart Buff","NQT Buff"}
local legacyBuffIcon = 135987
local classBuffSpells = {
    DRUID=1126, HUNTER=13165, MAGE=1459, PALADIN=20217, PRIEST=1243,
    SHAMAN=324, WARLOCK=687, WARRIOR=6673,
}
local function smartBuffMacroIcon()
    local ok, _, class
    if UnitClass then ok, _, class = pcall(UnitClass, "player") end
    if not ok or private(class) then return legacyBuffIcon end
    local spell = classBuffSpells[class]
    if class == "HUNTER" then return 136076, true end -- Hawk is the idle fallback for Hunters.
    local getTexture = C_Spell and C_Spell.GetSpellTexture or GetSpellTexture
    if spell and getTexture then
        local got, texture = pcall(getTexture, spell)
        if got and not private(texture) and type(texture) == "number" and texture > 0 and texture ~= 134400 then
            return texture,nil,class=="DRUID"
        end
    end
    return legacyBuffIcon,nil,class=="DRUID"
end
function AT.SyncSmartBuffAction(command,pickup)
    if not unlocked() then return false,"Leave combat before setting up Smart Buff." end
    if private(command) or type(command)~="string" then return false,"Smart Buff command is unavailable." end
    local fallback, hunter, druid = smartBuffMacroIcon()
    local dynamic = hunter and command:sub(1,19) == "#showtooltip\n/cast "
    local buffIcon = dynamic and 134400 or fallback
    if druid then
        if pickup and (not PickupMacro or not cursorIs(nil)) then
            return false,"Clear your cursor before picking up Smart Buff."
        end
        local owner,profile,reader,editor=AT.char,AT.db,GetMacroInfo,EditMacro
        local ok,why,id,name=syncNative(buffHeader,buffLabels,buffIcon,command,false,true)
        if not ok then return false,why end
        -- Different bar buttons can reference separate character copies.
        -- Never leave a stale cleanse on an otherwise updated buff bar.
        if id then
            local prefix=buffHeader.."\n"
            local wanted=prefix..command
            local limits=Constants and Constants.MacroConsts or {}
            local first=limits.MAX_ACCOUNT_MACROS or MAX_ACCOUNT_MACROS or 120
            local count=limits.MAX_CHARACTER_MACROS or MAX_CHARACTER_MACROS or 18
            local retry="Smart Buff could not verify all character copies. Leave combat and try again."
            local function current()
                return owner==AT.char and profile==AT.db and reader==GetMacroInfo and editor==EditMacro and unlocked()
            end
            local edited
            for slot=id+1,first+count do
                local label,_,body,known=macroInfo(slot)
                if not known then return false,retry end
                if body and body:sub(1,#prefix)==prefix and body~=wanted then
                    local same,_,before,readable=macroInfo(slot)
                    if not readable or same~=label or before~=body or not current() then return false,retry end
                    local saved,result=pcall(editor,slot,label,nil,wanted)
                    if not saved or private(result) or result==false then return false,retry end
                    edited=edited or {[id]=name}
                    edited[slot]=label
                end
            end
            if edited then
                for slot=first+1,first+count do
                    local label,_,body,known=macroInfo(slot)
                    if not known or edited[slot] and (label~=edited[slot] or body~=wanted)
                        or body and body:sub(1,#prefix)==prefix and body~=wanted then return false,retry end
                end
            end
            if not current() then return false,retry end
        end
        if not pickup then return true,nil,id,name end
    end
    if pickup then return pickupNative(buffHeader,buffLabels,buffIcon,command,true,dynamic and fallback) end
    return syncNative(buffHeader,buffLabels,buffIcon,command,false,true,dynamic and fallback)
end

-- An owned native character macro: secure conditions are evaluated by the
-- game on the player's press. The question-mark icon + #showtooltip is
-- resolved by the same native cast command, including in combat.
local shiftHeader, shiftLabels = "# NQT:smart-shift:v1", {"NQT Smart Shift","NQT Shift"}
local shiftBusy
local function refreshShiftCopies(command,pickup)
    if pickup and (not PickupMacro or not cursorIs(nil)) then
        return false,"Clear your cursor before picking up Smart Shift."
    end
    local limits=Constants and Constants.MacroConsts or {}
    local first=limits.MAX_ACCOUNT_MACROS or MAX_ACCOUNT_MACROS or 120
    local count=limits.MAX_CHARACTER_MACROS or MAX_CHARACTER_MACROS or 18
    local prefix=shiftHeader.."\n"
    local wanted=prefix..command
    local retry="Smart Shift could not verify every character copy. Leave combat and try again."
    -- Action bars may refer to different copies. Only an exact first-line
    -- marker in the character bank establishes ownership, never the name.
    local copies={}
    for id=first+1,first+count do
        local name,_,body,known=macroInfo(id)
        if not known then return false,retry end
        if body and body:sub(1,#prefix)==prefix then
            copies[#copies+1]={id=id,name=name,body=body}
        end
    end
    if #copies==0 then
        if pickup then return pickupNative(shiftHeader,shiftLabels,134400,command) end
        return true
    end
    local failed,edited=false,false
    for _,copy in ipairs(copies) do
        if copy.body~=wanted then
            local name,_,body,known=macroInfo(copy.id)
            if not known or name~=copy.name or body~=copy.body or not unlocked() then return false,retry end
            local ok,result=pcall(EditMacro,copy.id,name,nil,wanted)
            edited=true
            if not ok or private(result) or result==false then failed=true end
        end
    end
    if failed or not unlocked() then return false,retry end
    if edited or pickup then
        -- A native edit may silently fail or trigger another macro update.
        local n=0
        for id=first+1,first+count do
            local name,_,body,known=macroInfo(id)
            if not known then return false,retry end
            if body and body:sub(1,#prefix)==prefix then
                n=n+1
                local copy=copies[n]
                if not copy or copy.id~=id or copy.name~=name or body~=wanted then return false,retry end
            end
        end
        if n~=#copies then return false,retry end
    end
    local firstID=copies[1].id
    if not pickup then return true,nil,firstID,copies[1].name end
    if not cursorIs(nil) or not unlocked() then return false,retry end
    local ok,result=pcall(PickupMacro,firstID)
    if not ok or private(result) or result==false or not cursorIs("macro") then
        return false,"Open /macro and drag the Smart Shift character macro to your bar."
    end
    return true
end
function AT.SyncSmartShiftAction(command,pickup)
    if not unlocked() then return false,"Leave combat before setting up Smart Shift." end
    if private(command) or type(command)~="string" or #shiftHeader+1+#command>255 then return false,"Smart Shift exceeds WoW's macro limit." end
    if shiftBusy then return false,"Smart Shift is already updating." end
    shiftBusy=true
    local ok,ready,why,id,name=pcall(refreshShiftCopies,command,pickup)
    shiftBusy=nil
    if not ok then return false,"Smart Shift could not read the character macros. Try again." end
    return ready,why,id,name
end

local primaryHeader, primaryLabels = "# AutoTrack:skull:v1", {"AT Skull", "AutoTrack Skull"}
local secondaryHeader, secondaryLabels = "# AutoTrack:cross:v1", {"AT X", "AutoTrack X"}
local function primaryCommand()
    local command = markLine("harm,nodead")
    if AT.db and AT.db.pingWithMarker then command = command .. "\n" .. pingLine("harm,nodead") end
    return command
end
local function secondaryCommand()
    return "/tm [@mouseover,harm,nodead] ~" .. AT.GetSecondaryMarker()
end

function AT.PickupSkullMacro()
    return pickupNative(primaryHeader, primaryLabels, 132331, primaryCommand())
end

function AT.PickupPingMacro()
    return pickupNative("# AutoTrack:ping:v1", {"AT Ping", "AutoTrack Ping"}, 134400, "/ping [@mouseover,harm,nodead] Attack")
end

function AT.PickupCrossMacro()
    return pickupNative(secondaryHeader, secondaryLabels, 134400, secondaryCommand())
end
local needsRefresh = false
function AT.RefreshTargetMacro()
    if not unlocked() then
        needsRefresh = true
        return false, "The action-bar macro will update when combat ends."
    end
    needsRefresh = false
    local ok, why = syncMacro(false)
    if not ok then return false, why end
    ok, why = syncNative(primaryHeader, primaryLabels, 132331, primaryCommand(), false)
    if not ok then return false, why end
    return syncNative(secondaryHeader, secondaryLabels, 134400, secondaryCommand(), false)
end

function AT.SetPrimaryMarker(id)
    if not AT.char then return false, "Character settings are not ready." end
    if not unlocked() then return false, "Leave combat before changing raid markers." end
    if private(id) or type(id) ~= "number" or not markerNames[id] then return false, "Choose one of the eight raid markers." end
    local previous = AT.char.primaryMarker
    AT.char.primaryMarker = id
    local ok, why = AT.RefreshTargetMacro()
    if not ok then
        AT.char.primaryMarker = previous
        AT.RefreshTargetMacro()
        return false, why
    end
    return true
end

function AT.SetMarkerPing(value)
    if not AT.db then return false, "Settings are not ready." end
    if not unlocked() then return false, "Leave combat before changing marker pings." end
    if private(value) or type(value)~="boolean" then return false,"Marker ping setting is unavailable." end
    local before = AT.db.pingWithMarker
    AT.db.pingWithMarker = value == true
    local ok, why = AT.RefreshTargetMacro()
    if not ok then
        AT.db.pingWithMarker = before
        AT.RefreshTargetMacro()
        return false, why
    end
    return true
end

local initialized, pendingEnemy, captureVersion = nil, nil, 0
local pendingCorpse = false

function AT.IsTargetNameLocked()
    return AT.char and AT.char.targetNameLocked == true or false
end

local function setName(value, partial, lock, questScope)
    if not AT.char then return false, "Character settings are not loaded yet." end
    if not unlocked() then return false, "Leave combat before changing the saved target." end
    local name = validName(value)
    local clear = not private(value) and type(value) == "string" and value:match("^ *$") ~= nil
    if not name and not clear then return false, ("Enter a plain monster name (up to %d bytes)."):format(maxNameLength) end
    if name and partial and not validPartial(name) then return false, "Enter literal name text, not a unit token or wildcard." end
    local oldName, oldPartial, oldLock, oldScope = AT.char.targetName, AT.char.targetPartial, AT.char.targetNameLocked, AT.char.targetQuestMob
    local newLock = AT.IsTargetNameLocked()
    if lock ~= nil then newLock = lock == true end
    newLock = (name and newLock) and true or nil
    local newPartial = (name and partial == true) and true or nil
    if oldName == name and oldPartial == newPartial and oldLock == newLock and oldScope==questScope then
        local ok, err = AT.EnsureTargetMacro()
        if ok and AT.RefreshPortrait then AT.RefreshPortrait() end
        return ok, err
    end
    AT.char.targetName, AT.char.targetPartial, AT.char.targetNameLocked, AT.char.targetQuestMob = name, newPartial, newLock, questScope
    local ok, err = AT.EnsureTargetMacro()
    if not ok then AT.char.targetName, AT.char.targetPartial, AT.char.targetNameLocked, AT.char.targetQuestMob = oldName, oldPartial, oldLock, oldScope; return false, err end
    say(name and ("Target saved: " .. name .. (newPartial and " (partial match)" or "")) or "Saved target cleared.")
    if AT.RefreshOptions then AT.RefreshOptions() end
    if AT.RefreshPortrait then AT.RefreshPortrait() end
    return true
end

-- A Nexus Quest click sets an exact saved name. It never acquires a unit,
-- marks it, pings it, or unlocks a manually locked target.
function AT.SetQuestMobTarget(value)
    if not enabled() then return false, "Auto Macro is disabled." end
    if AT.IsTargetNameLocked() then return false, "The saved target name is locked." end
    local name=validName(value)
    if not name or not validPartial(name) then return false, "No exact monster name is available." end
    local ok,why=setName(name,false)
    if not ok and why then say(why) end
    return ok,why
end

function AT.GetQuestObjectiveMacroTarget()
    local s=AT.char and AT.char.targetQuestMob
    if private(s) then return nil,true end
    if type(s)~="table" then return nil,s~=nil end
    if private(s.name) or s.name~=AT.GetTargetName() or AT.IsPartialTarget() then return nil,true end
    if not AT.ValidateQuestObjectiveMacroTarget or AT.ValidateQuestObjectiveMacroTarget(s.qid,s.index,s.name,s.npc,s.action)~=true then return nil,true end
    return s,true
end
function AT.SetQuestObjectiveMacroTarget(qid,index,value,npc,action)
    if not enabled() then return false,"Auto Macro is disabled." end
    if AT.IsTargetNameLocked() then return false,"The saved target name is locked." end
    if not unlocked() then return false,"Leave combat before changing the saved target." end
    local name=validName(value)
    if not name or not validPartial(name) or not AT.ValidateQuestObjectiveMacroTarget
        or AT.ValidateQuestObjectiveMacroTarget(qid,index,name,npc,action)~=true then return false,"This quest objective is no longer current." end
    return setName(name,false,nil,{qid=qid,index=index,name=name,npc=npc,action=action})
end

local editor, input, warning, lockCheck
function AT.OpenTargetEditor()
    if not unlocked() then say("Leave combat before changing the saved target."); return end
    if not editor then
        editor = CreateFrame("Frame", "AutoTrackTargetEditor", UIParent, "BackdropTemplate")
        editor:SetSize(365, 224)
        editor:SetPoint("CENTER")
        editor:SetFrameStrata("DIALOG")
        editor:EnableMouse(true)
        editor:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12, insets = {left=2,right=2,top=2,bottom=2}})
        editor:SetBackdropColor(0.055, 0.07, 0.095, 0.99)
        local heading = editor:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        heading:SetPoint("TOPLEFT", 18, -16)
        heading:SetText("Nexus Quest Tools | Saved monster")
        local help = editor:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        help:SetPoint("TOPLEFT", 18, -43)
        help:SetText("Type part of a name (e.g. Rap), or save an exact name.")
        input = CreateFrame("EditBox", nil, editor, "InputBoxTemplate")
        input:SetSize(310, 28)
        input:SetPoint("TOPLEFT", 22, -62)
        input:SetMaxLetters(maxNameLength)
        input:SetAutoFocus(false)
        local useSelected = CreateFrame("Button", nil, editor, "UIPanelButtonTemplate")
        useSelected:SetSize(163, 24)
        useSelected:SetPoint("TOPLEFT", 18, -98)
        useSelected:SetText("Save selected mob")
        useSelected:SetScript("OnClick", function()
            local ok, err = AT.SaveSelectedTarget()
            if ok then editor:Hide() else warning:SetText(err) end
        end)
        lockCheck = CreateFrame("CheckButton", nil, editor, "UICheckButtonTemplate")
        lockCheck:SetSize(24, 24)
        lockCheck:SetPoint("TOPLEFT", 18, -130)
        local lockLabel = editor:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        lockLabel:SetPoint("LEFT", lockCheck, "RIGHT", 4, 0)
        lockLabel:SetText("Lock saved name (applies when you save)")
        warning = editor:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        warning:SetPoint("TOPLEFT", 18, -158)
        warning:SetWidth(327)
        warning:SetJustifyH("LEFT")
        warning:SetTextColor(1, 0.65, 0.33)
        local function accept(partial)
            local ok, err = setName(input:GetText(), partial, lockCheck:GetChecked() and true or false)
            if ok then
                captureVersion = captureVersion + 1
                pendingEnemy, pendingCorpse = nil, false
                editor:Hide()
            else warning:SetText(err) end
        end
        local save = CreateFrame("Button", nil, editor, "UIPanelButtonTemplate")
        save:SetSize(110, 23)
        save:SetPoint("BOTTOMRIGHT", -14, 12)
        save:SetText("Save partial")
        save:SetScript("OnClick", function() accept(true) end)
        local exact = CreateFrame("Button", nil, editor, "UIPanelButtonTemplate")
        exact:SetSize(100, 23)
        exact:SetPoint("RIGHT", save, "LEFT", -8, 0)
        exact:SetText("Save exact")
        exact:SetScript("OnClick", function() accept(false) end)
        local cancel = CreateFrame("Button", nil, editor, "UIPanelButtonTemplate")
        cancel:SetSize(85, 23)
        cancel:SetPoint("RIGHT", exact, "LEFT", -8, 0)
        cancel:SetText("Cancel")
        cancel:SetScript("OnClick", function() editor:Hide() end)
        input:SetScript("OnEnterPressed", function()
            accept(validName(input:GetText()) ~= AT.GetTargetName() or AT.IsPartialTarget())
        end)
        input:SetScript("OnEscapePressed", function() editor:Hide() end)
        editor:SetScript("OnHide", function() input:ClearFocus() end)
    end
    warning:SetText("")
    lockCheck:SetChecked(AT.IsTargetNameLocked())
    input:SetText(AT.GetTargetName() or "")
    editor:Show()
    input:SetFocus()
    input:HighlightText()
end

local function selectedHostile(allowCombat, allowCorpse)
    if not unlocked() and not allowCombat then return nil end
    local ok, name, corpse = pcall(function()
        local attack, player, dead = UnitCanAttack("player", "target"), UnitIsPlayer("target"), UnitIsDeadOrGhost("target")
        if private(attack) or private(player) or private(dead) or type(attack)~="boolean" or type(dead)~="boolean" or player~=false or type(UnitPlayerControlled)~="function" then return nil end
        local controlled=UnitPlayerControlled("target")
        if private(controlled) or controlled~=false then return nil end
        if dead then
            if not allowCorpse or dead ~= true or type(UnitReaction) ~= "function" then return nil end
            -- Dead units may be nonattackable. Only definitely hostile NPCs qualify.
            if attack ~= true then
                local reaction = UnitReaction("player","target")
                if private(reaction) or type(reaction) ~= "number" or reaction < 1 or reaction > 3 then return nil end
            end
            if UnitIsUnit then
                local same = UnitIsUnit("target", "pet")
                if private(same) or same then return nil end
            end
            return validName(UnitName("target")), true
        end
        if attack ~= true then return nil end
        if allowCombat and (attack ~= true or player ~= false or dead ~= false) then return nil end
        return validName(UnitName("target"))
    end)
    if ok then return name, corpse end
end

function AT.GetSelectedMobForSmartTarget()
    return selectedHostile(false, true)
end

function AT.MatchesSavedTarget(name)
    return matchesSaved(name)
end

function AT.SaveSelectedTarget()
    if AT.IsTargetNameLocked() then return false, "The saved name is locked. Uncheck Lock saved name and save to unlock it." end
    if not unlocked() then return false, "Leave combat before saving a different mob." end
    local name = selectedHostile(false, true)
    if not name then return false, "Select a hostile mob (living or dead), or use Edit target name." end
    return setName(name)
end

local targetSounds = { 567453, 567520 }
local mutedSounds = {}
local muteGeneration,muteTicket,attempts,remaining=0,nil,0,nil
local soundWatch,watchActive
local releaseSounds,watchUpdate,watchEvent
local soundEvents={"PLAYER_LOGOUT","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED"}
local delays={.12,.12,.25,.5,1}
local function soundState(sound)
    if type(IsSoundFileMuted)~="function" then return nil,false end
    local ok,state=pcall(IsSoundFileMuted,sound)
    if ok and not private(state) and type(state)=="boolean" then return state,true end
    return nil,true
end
local function observed(frame,key,...)
    if not frame or private(frame) then return end
    local ok,fn=pcall(function()return frame[key]end)
    if not ok or private(fn) or type(fn)~="function" then return end
    local got,value=pcall(fn,frame,...)
    if got and not private(value) then return value end
end
local function watchWrite(frame,key,...)
    if observed(frame,"IsForbidden")~=false then return false end
    local got,fn=pcall(function()return frame[key]end)
    if not got or private(fn) or type(fn)~="function" then return false end
    local ok,result=pcall(fn,frame,...)
    return ok and not private(result) and result~=false
end
local function scriptMatches(key,fn)
    if not soundWatch then return false end
    local got,method=pcall(function()return soundWatch.GetScript end)
    if not got or private(method) or type(method)~="function" then return false end
    local ok,value=pcall(method,soundWatch,key)
    return ok and not private(value) and value==fn
end
local function setWatchScript(key,fn)
    if not soundWatch then return false end
    return scriptMatches(key,fn) or watchWrite(soundWatch,"SetScript",key,fn) and scriptMatches(key,fn)
end
local function retireWatch(all)
    remaining=nil;watchActive=false
    setWatchScript("OnUpdate",nil)
    if all and soundWatch then
        for _,event in ipairs(soundEvents)do
            if observed(soundWatch,"IsEventRegistered",event)==true then
                watchWrite(soundWatch,"UnregisterEvent",event)
            end
        end
        setWatchScript("OnEvent",nil)
    end
end
local function prepareWatch()
    if not soundWatch then
        local ok,frame=pcall(CreateFrame,"Frame",nil,UIParent)
        if not ok or private(frame) or not frame then return false end
        soundWatch=frame
    end
    if observed(soundWatch,"IsForbidden")~=false or observed(soundWatch,"GetParent")~=UIParent
        or observed(soundWatch,"IsShown")~=true or not setWatchScript("OnEvent",watchEvent)
        or not setWatchScript("OnUpdate",watchUpdate) then return false end
    for _,event in ipairs(soundEvents)do
        if observed(soundWatch,"IsEventRegistered",event)~=true and
            (not watchWrite(soundWatch,"RegisterEvent",event) or observed(soundWatch,"IsEventRegistered",event)~=true) then
            return false
        end
    end
    return true
end
local function scheduleRelease(generation,ticket,delay)
    return nativeAfter(delay,function()releaseSounds(generation,ticket,false)end)
end
releaseSounds=function(generation,ticket,logout)
    if generation~=muteGeneration or ticket~=muteTicket then return end
    muteTicket=nil;remaining=nil
    for sound,receipt in pairs(mutedSounds)do
        local state,known=soundState(sound)
        if state==false then mutedSounds[sound]=nil
        elseif state==true or not known and receipt=="legacy" then
            local ok,result=pcall(UnmuteSoundFile,sound)
            local after,observable=soundState(sound)
            if after==false or not observable and receipt=="legacy" and ok and not private(result) and result~=false then mutedSounds[sound]=nil end
        end
    end
    if not next(mutedSounds) then retireWatch(true);return end
    attempts=attempts+1
    local delay=not logout and delays[attempts]
    if delay then
        local nextTicket={}
        muteTicket=nextTicket;remaining=delay+.05
        -- This is an already-owned mute. If the native retry timer is
        -- rejected, the short-lived update receipt is still responsible.
        scheduleRelease(generation,nextTicket,delay)
    else
        -- No permanent polling if the native sound provider genuinely refuses.
        -- Retain only this sound receipt and existing passive lifecycle events.
        retireWatch(false)
    end
end
watchUpdate=function(_,elapsed)
    if not watchActive then return end
    if not next(mutedSounds) then retireWatch(true);return end
    if not remaining or not muteTicket or private(elapsed) or type(elapsed)~="number" or elapsed~=elapsed
        or elapsed<=0 or elapsed>=math.huge then return end
    remaining=remaining-elapsed
    if remaining<=0 then releaseSounds(muteGeneration,muteTicket,false) end
end
watchEvent=function(_,event)
    if not next(mutedSounds) then retireWatch(true);return end
    if event=="PLAYER_LOGOUT" or event=="PLAYER_ENTERING_WORLD" or not muteTicket then
        local ticket=muteTicket or {}
        muteTicket=ticket
        releaseSounds(muteGeneration,ticket,event=="PLAYER_LOGOUT")
    end
end
function AT.MuteTargetMacroSounds()
    if not (AT.db and AT.db.quietTarget and type(MuteSoundFile)=="function" and type(UnmuteSoundFile)=="function") then return end
    -- Acquire only when both native release receipts are ready. A rejected
    -- extra keypress never invalidates an already-owned short mute.
    if not prepareWatch() then if not next(mutedSounds) then retireWatch(true) end;return end
    local generation,ticket=muteGeneration+1,{}
    if not scheduleRelease(generation,ticket,.12) then
        if not next(mutedSounds) then retireWatch(true) end
        return
    end
    muteGeneration,muteTicket,attempts,remaining,watchActive=generation,ticket,0,.17,true
    for _,sound in ipairs(targetSounds) do
        if not mutedSounds[sound] then
            local before,known=soundState(sound)
            if before==false or not known then
                local ok,result=pcall(MuteSoundFile,sound)
                local after=soundState(sound)
                -- A positive observed own state change needs cleanup even
                -- if the native setter returned an inconsistent receipt.
                -- The historical no-accessor path only accepts a native
                -- acknowledged call, never an assumed pre-muted state.
                if before==false and after==true or ok and not private(result) and result~=false and after~=false then
                    mutedSounds[sound]=known and "observed" or "legacy"
                end
            end
        end
    end
    if not next(mutedSounds) then muteTicket=nil;retireWatch(true) end
end

local lastTagHint = -math.huge
local function warnIfTagged(expected)
    if not expected or not UnitIsTapDenied or not unlocked() then return end
    pcall(function()
        local current = selectedHostile()
        if not current or current:lower() ~= expected:lower() then return end
        local denied = UnitIsTapDenied("target")
        if private(denied) or not denied then return end
        local now = GetTime and GetTime() or 0
        if now - lastTagHint >= 3 then
            lastTagHint = now
            say("Tagged by another group. Use the slot keybind or the Smart Target key out of combat to skip tagged mobs.")
        end
    end)
end

local function rememberAfterCombat(name, corpse)
    if not (enabled() and AT.db and corpse) then return end
    pendingCorpse = corpse == true
    if matchesSaved(name) then
        if pendingEnemy then
            pendingEnemy = nil
            say("Kept " .. name .. " as the saved target.")
        end
    elseif pendingEnemy ~= name then
        pendingEnemy = name
        say("Will save " .. name .. " when combat ends.")
    end
end
function AT.InitTarget()
    if initialized then return end
    initialized = true
    SLASH_NQTTARGETDEBUG1 = "/nqttargetdebug"
    SlashCmdList.NQTTARGETDEBUG=function()
        say(AT.GetSmartTargetDiagnostic and AT.GetSmartTargetDiagnostic() or "Smart Target module did not load.")
    end
    SLASH_AUTOTRACKMOB1 = "/atmob"
    SlashCmdList.AUTOTRACKMOB = function(message)
        message = message or ""
        local parsed, command = true, message
        if SecureCmdOptionParse then parsed, command = pcall(SecureCmdOptionParse, message) end
        if not parsed or private(command) or type(command) ~= "string" then return end
        if command == "q" and enabled() then AT.MuteTargetMacroSounds(); return end
        if command=="z" then if AT.NoteSmartMacroExecuted then AT.NoteSmartMacroExecuted() end; return end
        if command == "m" and enabled() then
            if AT.NoteRecallMacroPress then AT.NoteRecallMacroPress() end
            warnIfTagged(AT.GetTargetName()); return
        end
        if command == "edit" or command == "e" then AT.OpenTargetEditor(); return end
        if command=="h" then
            if AT.db and AT.db.bossAutoMark then
                local t=nativeClock()
                bossMacroUntil=t and t+.09 or nil
                if AT.NoteBossMacroPress then AT.NoteBossMacroPress("Auto Track",ownedBossBody) end
            end
            return
        end
        local recovery=command:match("^v(%d+)$")
        if recovery and AT.RememberBossRecovery then AT.RememberBossRecovery(tonumber(recovery)); return end
        local step=command:match("^p(%d+)$")
        if step and AT.ObserveBossSearch then AT.ObserveBossSearch(tonumber(step)); return end
        local finish,slot=command:match("^j([0-8]):(%d+)$")
        if finish and AT.FinishBossSearch then AT.FinishBossSearch(tonumber(finish),tonumber(slot)); return end
        local nativeIcon,nativePlan,nativeSlot=command:match("^n([0-8]):(%d+):(%d+)$")
        if nativeIcon and AT.FinishKrolNativeProbe then
            AT.FinishKrolNativeProbe(tonumber(nativeIcon),tonumber(nativePlan),tonumber(nativeSlot))
            return
        end
        if AT.ReserveBossMark then
            local index,plan,advance=command:match("^k([0-8]):(%d+)(f?)$")
            if index then
                AT.ReserveBossMark(tonumber(index),tonumber(plan),advance=="f")
                if advance=="f" and AT.AdvanceBossSearch then AT.AdvanceBossSearch() end
                return
            end
            if command:match("^k[0-8]$") then AT.ReserveBossMark(tonumber(command:sub(2))); return end
        end
        if command == "f" and AT.AdvanceBossSearch then AT.AdvanceBossSearch(); return end
        if command == "b" then
            say("Boss mode: target an unmarked boss or turn on enemy nameplates, then press again.")
            return
        end
        if command == "a" then
            if enabled() and unlocked() and AT.ShowNextMobHint then pcall(AT.ShowNextMobHint, AT.GetTargetName()) end
            return
        end
        if command == "s" then
            -- Reuse the game's read-only secure conditional evaluator in
            -- the same hardware macro. This does not execute a protected action.
            if not SecureCmdOptionParse then return end
            local known, shift = pcall(SecureCmdOptionParse,"[mod:shift] r;c")
            if not known or private(shift) or shift ~= "c" then return end
            command = "c"
        end
        if command == "recall" or command == "r" or not enabled() then return end
        if command ~= "capture" and command ~= "c" then return end
        local combat = not unlocked()
        if AT.IsTargetNameLocked() or AT.char and AT.char.targetQuestMob~=nil then return end
        local captured, corpse = selectedHostile(combat, true)
        if combat and not corpse then return end
        if not captured then return end
        captureVersion = captureVersion + 1
        local version = captureVersion
        if combat then rememberAfterCombat(captured, corpse); return end
        if not corpse and AT.ShowNextMobHint then pcall(AT.ShowNextMobHint, captured) end
        pendingEnemy = nil
        if matchesSaved(captured) then return end
        local function save()
            if version ~= captureVersion or not enabled() or AT.IsTargetNameLocked() then return end
            if not unlocked() then rememberAfterCombat(captured, corpse); return end
            local ok, err = setName(captured)
            if not ok then say(err) end
        end
        if C_Timer and type(C_Timer.After)=="function" then nativeAfter(0,save) else save() end
    end
    local watch = CreateFrame("Frame")
    watch:RegisterEvent("PLAYER_REGEN_ENABLED")
    watch:RegisterEvent("PLAYER_ENTERING_WORLD")
    watch:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_ENTERING_WORLD" then
            self:UnregisterEvent(event)
            local ok, why = AT.RefreshTargetMacro()
            if not ok and unlocked() then say(why) end
        else
            local queued, queuedCorpse = pendingEnemy, pendingCorpse
            pendingEnemy = nil
            if queued and enabled() and AT.db and queuedCorpse and not AT.IsTargetNameLocked() then
                local ok, why = setName(queued)
                if not ok then say(why) end
            end
            if needsRefresh then AT.RefreshTargetMacro() end
        end
    end)
    AT.RefreshTargetMacro()
end