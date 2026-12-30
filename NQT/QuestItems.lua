local _,AT=...
local pool,targets={},{}
local viewport,verify,observer
local syncItemActivity
local suspended,preparedItems=false,false
local pendingButton,pendingDriverRetry,pendingDriverDelay
local ensureReceiver,bindingReady
local elapsed,cooldownElapsed=0,0

local function rankEnabled()
    return AT.db and AT.db.enabled~=false and AT.db.questHUDEnabled==true
end
local function locked()
    if type(InCombatLockdown)~="function" then return true end
    local ok,state=pcall(InCombatLockdown)
    -- Secure attributes and geometry are writable only on an ordinary,
    -- affirmative native out-of-combat result, not a failed/restricted read.
    return not ok or (issecretvalue and issecretvalue(state)) or state~=false
end
-- Keep pre-bound item buttons on the exact icons the user could see when
-- entering combat. Secure actions and geometry are not rewritten in combat.
function AT.IsRankQuestItemLayoutLocked()
    return preparedItems and locked() or false
end
local function readable(v,t)
    return (not issecretvalue or not issecretvalue(v)) and type(v)==t
end
local function finite(v)
    return readable(v,"number") and v==v and math.abs(v)<math.huge
end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e=pcall(fn,...)
    if ok then return a,b,c,d,e end
end
local function rect(frame)
    if not frame then return end
    if type(frame.IsForbidden)=="function" then
        local forbidden=call(frame.IsForbidden,frame)
        if not readable(forbidden,"boolean") or forbidden then return end
    end
    local visible=call(frame.IsVisible,frame)
    if not readable(visible,"boolean") or visible~=true then return end
    local l,b,w,h=call(frame.GetRect,frame)
    local scale=call(frame.GetEffectiveScale,frame)
    local rootScale=UIParent and call(UIParent.GetEffectiveScale,UIParent)
    if not (finite(l) and finite(b) and finite(w) and finite(h) and w>0 and h>0
        and finite(scale) and scale>0 and finite(rootScale) and rootScale>0) then return end
    local ratio=scale/rootScale
    return l*ratio,b*ratio,w*ratio,h*ratio
end
local function itemToken(link)
    if not readable(link,"string") then return end
    local number=link:match("|Hitem:(%d+)[:|]") or link:match("^item:(%d+)$")
    if number and #number<12 and tonumber(number)>0 then return "item:"..number end
end
AT.GetRankQuestItemToken=itemToken

local function method(object,key)
    if not object or issecretvalue and issecretvalue(object) then return end
    return call(function()return object[key]end)
end
local function observed(object,key,...)
    local fn=method(object,key)
    if not readable(fn,"function") then return end
    local value=call(fn,object,...)
    if not issecretvalue or not issecretvalue(value) then return value end
end
local function writable(button)
    return not locked() and button and observed(button,"IsForbidden")==false
        and observed(button,"CanChangeProtectedState")==true and observed(button,"GetParent")==UIParent
end
local function nativeWrite(button,key,...)
    if not writable(button) then return false end
    local fn=method(button,key)
    if not readable(fn,"function") then return false end
    local ok,result=pcall(fn,button,...)
    return ok and (not issecretvalue or not issecretvalue(result)) and result~=false
end
local function attributeMatches(button,key,value)
    local fn=method(button,"GetAttribute")
    if not readable(fn,"function") then return false end
    local ok,actual=pcall(fn,button,key)
    return ok and (not issecretvalue or not issecretvalue(actual)) and actual==value
end
local function setAttribute(button,key,value)
    return nativeWrite(button,"SetAttribute",key,value) and attributeMatches(button,key,value)
end
local function scriptMatches(button,key,fn)
    local getter=method(button,"GetScript")
    if not readable(getter,"function") then return false end
    local ok,actual=pcall(getter,button,key)
    return ok and (not issecretvalue or not issecretvalue(actual)) and actual==fn
end
local function nativeScript(button,key,fn)
    return scriptMatches(button,key,fn) or nativeWrite(button,"SetScript",key,fn) and scriptMatches(button,key,fn)
end
local function disabled(button)
    return observed(button,"IsEnabled")==false or nativeWrite(button,"Disable") and observed(button,"IsEnabled")==false
end
-- A named quest action must have ordinary native click input, not just
-- general mouse input. Recover only an explicit false on our own writable
-- receiver; unreadable/refused native state remains disarmed.
local function ensureNamedReceiverClick(button,binding)
    if observed(button,"IsMouseEnabled")~=true then return false end
    local clicking=observed(button,"IsMouseClickEnabled")
    if clicking==true then button.nqtNamedClickAttempt=nil;return true end
    if not binding.kind or clicking~=false then return false end
    local attempt=button.nqtNamedClickAttempt
    if not attempt or attempt.tile~=binding.tile or attempt.qid~=binding.qid or attempt.owner~=binding.owner
        or attempt.settings~=binding.settings or attempt.token~=binding.token or attempt.kind~=binding.kind then
        attempt={tile=binding.tile,qid=binding.qid,owner=binding.owner,settings=binding.settings,
            token=binding.token,kind=binding.kind,count=0}
        button.nqtNamedClickAttempt=attempt
    end
    local now=call(GetTime)
    if attempt.blocked or attempt.count>=2 or attempt.count>0
        and (not finite(now) or not finite(attempt.at) or now<attempt.at or now-attempt.at<1) then return false end
    attempt.count,attempt.at=attempt.count+1,finite(now) and now or nil
    if not nativeWrite(button,"SetMouseClickEnabled",true) then attempt.blocked=true;return false end
    local mouse,click=observed(button,"IsMouseEnabled"),observed(button,"IsMouseClickEnabled")
    if mouse==true and click==true then button.nqtNamedClickAttempt=nil;return true end
    if mouse~=true or click~=false then attempt.blocked=true end
    return false
end
local function clear(button)
    local old=button.bound
    if old and not old.kind or attributeMatches(button,"type1","item") then button.nqtPriorItem=true end
    button.bound=nil;button.nqtNeedsClear=true
    if not writable(button) then return false end
    local tooltipOwned=GameTooltip and GameTooltip.IsOwned and call(GameTooltip.IsOwned,GameTooltip,button)
    if readable(tooltipOwned,"boolean") and tooltipOwned then call(GameTooltip.Hide,GameTooltip) end
    -- These are our own receiver controls. Independent native Disable
    -- receipt matters even if Hide or action attribute cleanup is refused.
    local off=disabled(button)
    local hidden=observed(button,"IsShown")==false or nativeWrite(button,"Hide") and observed(button,"IsShown")==false
    local clean=true
    for _,key in ipairs({"type1","item1","macrotext1","unit","nqtIdentity1"}) do
        if not attributeMatches(button,key,nil) and not setAttribute(button,key,nil) then clean=false end
    end
    if clean and off and hidden then button.nqtNeedsClear=nil;button.nqtPriorItem=nil;return true end
    return false
end
local function pendingClear()
    if pendingButton and pendingButton.nqtNeedsClear then return true end
    for _,btn in ipairs(pool)do if btn.nqtNeedsClear then return true end end
    return false
end
local function sameNumber(a,b)
    return finite(a) and finite(b) and math.abs(a-b)<=.05
end
local function geometry(button,l,y,w,h)
    if not writable(button) or observed(button,"GetNumPoints")~=1 then return false end
    local point,relative,relativePoint,x,offset=call(method(button,"GetPoint"),button,1)
    return readable(point,"string") and point=="BOTTOMLEFT"
        and (not issecretvalue or not issecretvalue(relative)) and relative==UIParent
        and readable(relativePoint,"string") and relativePoint=="BOTTOMLEFT"
        and sameNumber(x,l) and sameNumber(offset,y) and sameNumber(observed(button,"GetWidth"),w)
        and sameNumber(observed(button,"GetHeight"),h)
end
local identityActions={soul="Egan's Blaster target",exact="Verified quest NPC"}
local function verifiedNearbyUnit(npc)
    -- Query visible units only on hardware click, never scan world units on a timer.
    if call(SpellIsTargeting)~=false or call(CursorHasItem)~=false then return end
    local function verified(unit)
        if call(UnitExists,unit)~=true or call(UnitIsDeadOrGhost,unit)~=false then return end
        local guid=call(UnitGUID,unit)
        local id=readable(guid,"string") and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
        if id==npc then return unit end
    end
    for _,unit in ipairs({"target","focus","mouseover"}) do
        if verified(unit) then return unit end
    end
    local plates=call(C_NamePlate and C_NamePlate.GetNamePlates)
    if not readable(plates,"table") then return end
    for i=1,math.min(#plates,64) do
        local plate=plates[i]
        local ok,unit=pcall(function() return plate.namePlateUnitToken end)
        if ok and readable(unit,"string") and unit:match("^nameplate%d+$") and verified(unit) then return unit end
    end
end
local targetOnlyActions={capture="Capture target",recruit="Recruitment target",heal="Healing target",corpse="Quest remains"}
-- Living objective creatures use the same save-then-keypress workflow as
-- combat mobs. Keep corpse, exact dialogue, vendors and soul choices native.
local objectiveMacroActions={heal=true,capture=true,recruit=true}
function AT.IsQuestObjectiveMacroAction(action)
    return readable(action,"string") and objectiveMacroActions[action]==true
end
local function currentVendorBinding(b)
    local t=b.tile
    return not suspended and b.row and not b.row.partyOnly and b.row.qid==b.qid
        and t and t.questId==b.qid and t.vendorItem==b.vendorItem and t.vendorProof==b.vendorProof
        and t.npcID==b.npcID and t.mobName==b.name and call(t.IsVisible,t)==true
        and call(AT.IsRankQuestVendorActionCurrent,b.qid,t)==true
end
local function tooltip(button)
    local binding=button.bound
    if not binding or not GameTooltip then return end
    if binding.vendorItem and not currentVendorBinding(binding) then
        if GameTooltip.IsOwned and GameTooltip:IsOwned(button) then GameTooltip:Hide() end
        return
    end
    GameTooltip:SetOwner(button,"ANCHOR_LEFT")
    if binding.kind then
        GameTooltip:SetText(binding.name)
        local actionLabel=identityActions[binding.objectiveAction] or targetOnlyActions[binding.objectiveAction]
        GameTooltip:AddLine(actionLabel and (actionLabel..(binding.kind=="target" and " - Click to select a verified nearby unit out of combat" or " - Click to select out of combat")) or binding.vendorItem and "Vendor (NPC) · Click to target, mark, and ping" or "Click to target, mark with a diamond, and ping",.54,.95,.73)
        GameTooltip:Show()
        return
    end
    if GameTooltip.SetHyperlink then pcall(GameTooltip.SetHyperlink,GameTooltip,binding.link) end
    if not suspended and binding.row and binding.tile and not binding.row.partyOnly and binding.row.qid==binding.qid
        and binding.tile.link==binding.link and call(binding.tile.IsVisible,binding.tile)==true then
        local item=readable(binding.token,"string") and tonumber(binding.token:match("^item:(%d+)$"))
        local hint=item and call(AT.GetRankQuestToolTileHint,binding.qid,item)
        if readable(hint,"string") and hint~="" then GameTooltip:AddLine(hint,.67,.86,.91,true) end
    end
    GameTooltip:AddLine("Click to use",.54,.95,.73)
    GameTooltip:Show()
end
local function matchingRect(b)
    local l,y,w,h=rect(b.tile)
    local vl,vy,vw,vh=rect(viewport)
    if not (l and vl) then return end
    if b.kind then
        local left,bottom=math.max(l,vl),math.max(y,vy)
        local right,top=math.min(l+w,vl+vw),math.min(y+h,vy+vh)
        if right>left and top>bottom then return left,bottom,right-left,top-bottom end
        return
    end
    if l>=vl-.01 and l+w<=vl+vw+.01 and y>=vy-.01 and y+h<=vy+vh+.01 then return l,y,w,h end
end
local function paintCooldown(tile,label)
    if not tile.cooldownText or tile.cooldownLabel==label then return end
    tile.cooldownLabel=label
    tile.cooldownText:SetText(label or "")
    tile.cooldownText:SetShown(label~=nil)
    tile.cooldownShade:SetShown(label~=nil)
end
local function remainingCooldown(now,start,duration,enabled)
    if not finite(start) or not finite(duration) or start<=0 or duration<=0
        or not readable(enabled,"number") and not readable(enabled,"boolean")
        or enabled==0 or enabled==false then return end
    local left=start+duration-now
    if finite(left) and left>0 then return math.ceil(left) end
end
local function cooldownFor(b,now)
    if b.row.qid~=b.qid or b.row.partyOnly or b.tile.link~=b.link then return end
    local q=C_QuestLog
    local index=q and call(q.GetLogIndexForQuestID,b.qid)
    if finite(index) and index>0 then
        local info=call(q.GetInfo,index)
        local id=readable(info,"table") and info.questID
        if finite(id) and id==b.qid and itemToken(call(GetQuestLogSpecialItemInfo,index))==b.token then
            -- Blizzard's indexed quest timer is authoritative for this tool.
            -- Ready, expired, disabled and unavailable are not bag fallbacks.
            return remainingCooldown(now,call(GetQuestLogSpecialItemCooldown,index))
        end
    end
    -- Keep a recycled or temporarily unreadable quest slot from inheriting a
    -- generic carried-item cooldown before the next native item paint.
    if b.native then return end
    local item=tonumber(b.token:match("^item:(%d+)$"))
    local fn=C_Item and C_Item.GetItemCooldown or GetItemCooldown
    return remainingCooldown(now,call(fn,item))
end
function AT.RefreshRankQuestItemCooldowns()
    local now=call(GetTime)
    for _,b in ipairs(targets) do
        if not b.kind and b.tile.cooldownText then
            local left
            if not suspended and finite(now) and matchingRect(b) then left=cooldownFor(b,now) end
            local label
            if left then
                if left>=3600 then label=math.ceil(left/3600).."h"
                elseif left>=60 then label=("%d:%02d"):format(math.floor(left/60),left%60)
                else label=tostring(left) end
            end
            paintCooldown(b.tile,label)
        end
    end
end
local function npcMacro(name,vendor,action)
    if not readable(name,"string") or #name==0 or #name>80 or name:match("^%s") or name:match("%s$")
        or name:find("[%c%[%];/|]") then return end
    -- Clear first so an unsuccessful lookup cannot mark the previous target.
    -- Let WoW enforce its own targeting, distance, and marker permissions.
    if targetOnlyActions[action] then
        return "/cleartarget\n/targetexact "..name.."\n/targetlasttarget [noexists]"..(action=="corpse" and "" or "[dead]")
    end
    -- Vendors, dialogue NPCs and ready hand-in recipients use the same
    -- native friendly action. Neutral NPCs need not be assistable either.
    local condition="[@target,exists,noharm,nodead]"
    return "/cleartarget\n/targetexact "..name.."\n/tm "..condition.." !3\n/ping "..condition.." Assist\n/targetlasttarget [noexists][harm]"
end
AT.GetRankQuestNPCMacro=npcMacro

local inactiveObjectiveStates={"ReadyForTurnIn","IsFailed","IsQuestDisabledForSession","IsComplete"}
local function liveObjectiveQuest(qid)
    local q=C_QuestLog
    local active=q and call(q.IsOnQuest,qid)
    if not readable(active,"boolean") or active~=true then return end
    -- Reject only invalid live snapshots, not a repeatable quest's historical
    -- completion on an earlier run. Unsupported optional readers are harmless.
    for _,key in ipairs(inactiveObjectiveStates) do
        local reader=q[key]
        if type(reader)=="function" then
            local ok,state=pcall(reader,qid)
            if not ok or not (readable(state,"nil") or readable(state,"boolean") and state==false
                or readable(state,"number") and state==0) then return end
        end
    end
    return true
end

-- The current quest list is the authority, not a cached portrait or a
-- name-only heuristic. Recheck on both portrait click and Smart Target press.
function AT.ValidateQuestObjectiveMacroTarget(qid,index,name,npc,action)
    if not (finite(qid) and qid>0 and qid%1==0 and finite(index) and index>=1 and index<=64 and index%1==0
        and finite(npc) and npc>0 and npc%1==0 and npc<2147483648 and readable(name,"string")
        and AT.IsQuestObjectiveMacroAction(action) and liveObjectiveQuest(qid)) then return false end
    local objectives=call(C_QuestLog.GetQuestObjectives,qid)
    if not readable(objectives,"table") then return false end
    local o=objectives[index]
    if not readable(o,"table") or not readable(o.finished,"boolean") or o.finished or not readable(o.text,"string") then return false end
    local have,need=o.numFulfilled,o.numRequired
    if not (readable(have,"nil") or finite(have) and have>=0 and have%1==0)
        or not (readable(need,"nil") or finite(need) and need>0 and need%1==0)
        or have~=nil and need~=nil and have>=need then return false end
    local liveName,liveNPC,_,liveAction=call(AT.GetRankQuestObjectiveNPC or AT.GetQuestObjectiveNPC,qid,o,o.text,objectives)
    return readable(liveName,"string") and liveName==name and finite(liveNPC) and liveNPC==npc
        and readable(liveAction,"string") and liveAction==action
end

local function validate(b)
    if not b or not b.row or b.row.partyOnly or b.row.qid~=b.qid then return false end
    if b.kind then
        if not rankEnabled() or AT.db.questHUDCollapsed or suspended
            or not rawequal(AT.char,b.owner) or not rawequal(AT.db,b.settings) then return false end
        if b.vendorItem then
            return currentVendorBinding(b) and npcMacro(b.name,true)==b.token
        end
        if b.npcObjective then
            if not liveObjectiveQuest(b.qid) or b.tile.questId~=b.qid
                or b.tile.npcObjective~=b.npcObjective or b.tile.objectiveAction~=b.objectiveAction or b.tile.npcID~=b.npcID or b.tile.mobName~=b.name then return false end
            local objectives=call(C_QuestLog.GetQuestObjectives,b.qid)
            local o=readable(objectives,"table") and objectives[b.npcObjective]
            if not readable(o,"table") or not readable(o.finished,"boolean") or o.finished then return false end
            if b.objectiveAction=="soul" then
                local choices=call(AT.GetQuestObjectiveTargetChoices,b.qid,o,o.text)
                for _,choice in ipairs(choices or {}) do
                    if choice.name==b.name and choice.npc==b.npcID and choice.action=="soul" then
                        return b.kind=="target" and b.token==choice.npc
                    end
                end
                return false
            end
            -- The Aamelia follow action depends on a different native row
            -- already being credited; revalidate the same list the HUD uses.
            local name,npc,_,action=call(AT.GetRankQuestObjectiveNPC or AT.GetQuestObjectiveNPC,b.qid,o,o.text,objectives)
            if npc~=b.npcID or name~=b.name or action~=b.objectiveAction then return false end
            if action=="exact" then return b.kind=="target" and b.token==npc end
            return npcMacro(name,true,action)==b.token
        end
        if b.row.turnInLabel~=b.tile or b.row.turnInName~=b.name
            or not C_QuestLog then return false end
        local held=call(C_QuestLog.IsOnQuest,b.qid)
        local ready=call(AT.IsQuestReadyForTurnIn,b.qid)
        if not readable(held,"boolean") or held~=true or not readable(ready,"boolean") or ready~=true then return false end
        for _,key in ipairs({"IsFailed","IsQuestDisabledForSession"}) do
            local reader=C_QuestLog[key]
            if reader~=nil then
                local ok,state=pcall(reader,b.qid)
                if not ok or not (readable(state,"boolean") and state==false or finite(state) and state==0) then return false end
            end
        end
        -- Match the HUD's ordinary named hand-in, including its verified
        -- no-coordinate area fallback (e.g. moving or summoned NPCs).
        -- Never turn a contradictory point or an unknown read into a fallback.
        if type(AT.GetReadyQuestTurnInPoint)~="function" then return false end
        local ok,map,x,y,name,npcOnly=pcall(AT.GetReadyQuestTurnInPoint,b.qid,nil,nil,true)
        if not ok then return false end
        if readable(map,"nil") and readable(x,"nil") and readable(y,"nil")
            and (readable(name,"nil") or readable(name,"string") and name=="")
            and (readable(npcOnly,"nil") or readable(npcOnly,"boolean") and not npcOnly) then
            if type(AT.GetReadyQuestTurnInArea)~="function" then return false end
            local area
            ok,area,name,npcOnly=pcall(AT.GetReadyQuestTurnInArea,b.qid)
            if not ok or not readable(area,"string") or area=="" then return false end
        elseif not (finite(map) and map>0 and map%1==0 and finite(x) and x>=0 and x<=1 and finite(y) and y>=0 and y<=1) then
            return false
        end
        return readable(npcOnly,"boolean") and npcOnly==true and readable(name,"string")
            and name==b.name and npcMacro(name)==b.token
    end
    return b.tile.link==b.link and itemToken(call(verify,b.qid,b.index,b.token))==b.token
end
local stateSnippet=[[
    if newstate == "locked" and self:GetAttribute("type1") ~= "item" then
        self:SetAttribute("type1", nil)
        self:SetAttribute("item1", nil)
        self:SetAttribute("macrotext1", nil)
        self:SetAttribute("nqtIdentity1", nil)
        self:SetAttribute("unit", nil)
        self:Hide()
    end
]]
local function configured(button)
    local scripts=button.nqtScripts
    return writable(button) and scripts and attributeMatches(button,"useOnKeyDown",false)
        and attributeMatches(button,"_onstate-rankquestcombat",stateSnippet)
        and attributeMatches(button,"state-rankquestcombat","free")
        and scriptMatches(button,"PreClick",scripts.pre) and scriptMatches(button,"PostClick",scripts.post)
        and scriptMatches(button,"OnEnter",tooltip) and scriptMatches(button,"OnLeave",scripts.leave)
end
bindingReady=function(button,b,l,y,w,h)
    if not configured(button) or not geometry(button,l,y,w,h) or observed(button,"IsShown")~=true
        or observed(button,"IsEnabled")~=true or observed(button,"IsMouseEnabled")~=true
        or observed(button,"IsMouseClickEnabled")~=true or button.nqtNeedsClear then return false end
    if b.kind=="target" then
        return attributeMatches(button,"type1",nil) and attributeMatches(button,"unit",nil)
            and attributeMatches(button,"nqtIdentity1",b.token) and attributeMatches(button,"item1",nil)
            and attributeMatches(button,"macrotext1",nil)
    end
    return attributeMatches(button,"type1",b.kind or "item")
        and attributeMatches(button,b.kind=="macro" and "macrotext1" or "item1",b.token)
        and attributeMatches(button,b.kind=="macro" and "item1" or "macrotext1",nil)
        and attributeMatches(button,"unit",nil) and attributeMatches(button,"nqtIdentity1",nil)
end
ensureReceiver=function(btn)
    if not writable(btn) or not clear(btn) then return false end
    -- Only an ordinary stale free state from our draft may be cleared.
    -- Do not reset unknown, restricted or contradictory locked state.
    local getter=method(btn,"GetAttribute")
    if not readable(getter,"function") then return false end
    local known,state=pcall(getter,btn,"state-rankquestcombat")
    if not known or (issecretvalue and issecretvalue(state)) or (state~=nil and state~="free") then return false end
    if state=="free" and not setAttribute(btn,"state-rankquestcombat",nil) then return false end
    if not nativeWrite(btn,"SetFrameStrata","MEDIUM")
        or not nativeWrite(btn,"EnableMouse",true)
        or not nativeWrite(btn,"RegisterForClicks","LeftButtonUp")
        or not setAttribute(btn,"useOnKeyDown",false) or not setAttribute(btn,"_onstate-rankquestcombat",stateSnippet) then return false end
    if not writable(btn) then return false end
    -- A failed earlier draft may have partially populated the state's
    -- native attribute. Require a fresh immediate driver resolution.
    if not attributeMatches(btn,"state-rankquestcombat",nil) then return false end
    local ok,result=pcall(RegisterStateDriver,btn,"rankquestcombat","[combat] locked; free")
    if not ok or (issecretvalue and issecretvalue(result)) or result==false
        or not attributeMatches(btn,"state-rankquestcombat","free") then return false end
    if not btn.nqtScripts then
        btn.nqtScripts={}
        btn.nqtScripts.pre=function(self)
            if locked() then return end
            local bound=self.bound
            local l,y,w,h
            if bound and not suspended then l,y,w,h=matchingRect(bound) end
            if not (l and bound.l==l and bound.y==y and bound.w==w and bound.h==h
                and bindingReady(self,bound,l,y,w,h) and call(validate,bound)==true) then
                clear(self);return
            end
            if bound.kind=="target" then
                local unit=verifiedNearbyUnit(bound.npcID)
                if not setAttribute(self,"unit",unit) or not setAttribute(self,"type1",unit and "target" or nil) then clear(self) end
            end
        end
        btn.nqtScripts.post=function(self)
            local b=self.bound
            if not locked() and b and b.kind=="target" then
                local t=setAttribute(self,"type1",nil)
                local u=setAttribute(self,"unit",nil)
                if not t or not u then clear(self) end
            end
        end
        btn.nqtScripts.leave=function(self)
            local owned=GameTooltip and call(GameTooltip.IsOwned,GameTooltip,self)
            if readable(owned,"boolean") and owned then call(GameTooltip.Hide,GameTooltip) end
        end
    end
    local scripts=btn.nqtScripts
    return nativeScript(btn,"PreClick",scripts.pre) and nativeScript(btn,"PostClick",scripts.post)
        and nativeScript(btn,"OnEnter",tooltip) and nativeScript(btn,"OnLeave",scripts.leave) and configured(btn)
end
local function newButton()
    if locked() or not UIParent or type(RegisterStateDriver)~="function" then return end
    local btn=pendingButton
    if btn then
        local now=call(GetTime)
        if not finite(now) or pendingDriverRetry and now<pendingDriverRetry then return end
    else
        btn=call(CreateFrame,"Button",nil,UIParent,"SecureActionButtonTemplate,SecureHandlerStateTemplate")
        if (issecretvalue and issecretvalue(btn)) or not btn then return end
        pendingButton=btn
    end
    if not ensureReceiver(btn) then
        -- Retain one hidden/disabled draft, never arm before exact current
        -- native scripts and restricted-state driver receipts.
        pendingDriverDelay=math.min(4,(pendingDriverDelay or .25)*2)
        local now=call(GetTime)
        pendingDriverRetry=finite(now) and now+pendingDriverDelay or nil
        return
    end
    pendingButton,pendingDriverRetry,pendingDriverDelay=nil,nil,nil
    return btn
end
function AT.InvalidateRankQuestItems()
    if locked() then return end
    preparedItems=false
    if pendingButton and pendingButton.nqtNeedsClear then clear(pendingButton) end
    for _,btn in ipairs(pool) do
        if btn.bound or btn.nqtNeedsClear then clear(btn) end
        if btn.nqtNeedsClear and btn.nqtPriorItem then preparedItems=true end
    end
end
function AT.SuspendRankQuestItems(state)
    if AT.IsRankQuestItemLayoutLocked() then return end
    suspended=state and true or false
    if suspended then AT.InvalidateRankQuestItems() end
    AT.RefreshRankQuestItemCooldowns()
    if syncItemActivity then syncItemActivity() end
end
function AT.SyncRankQuestItemButtons()
    if locked() then return end
    if suspended or not viewport then AT.InvalidateRankQuestItems();return end
    local used=0
    preparedItems=false
    for _,b in ipairs(targets) do
        local l,y,w,h=matchingRect(b)
        if l then
            used=used+1
            local btn=pool[used]
            if not btn then btn=newButton();pool[used]=btn end
            if not btn then used=used-1;break end
            local attr=b.kind=="target" and "nqtIdentity1" or b.kind=="macro" and "macrotext1" or "item1"
            if btn.bound~=b or b.l~=l or b.y~=y or b.w~=w or b.h~=h or not bindingReady(btn,b,l,y,w,h) then
                if clear(btn) and call(validate,b)==true and (configured(btn) or ensureReceiver(btn)) then
                    b.l,b.y,b.w,b.h=l,y,w,h
                    if nativeWrite(btn,"ClearAllPoints") and nativeWrite(btn,"SetPoint","BOTTOMLEFT",UIParent,"BOTTOMLEFT",l,y)
                        and nativeWrite(btn,"SetSize",w,h) and geometry(btn,l,y,w,h) then
                        local level=call(b.tile.GetFrameLevel,b.tile) or call(b.row.GetFrameLevel,b.row)
                        if not finite(level) or nativeWrite(btn,"SetFrameLevel",level+2) then
                            -- Record a conditional item receipt before the
                            -- native type setter, even if it partially mutates.
                            btn.nqtPriorItem=not b.kind and true or nil
                            if setAttribute(btn,attr,b.token)
                                and (b.kind=="target" or setAttribute(btn,"type1",b.kind or "item"))
                                and nativeWrite(btn,"EnableMouse",true) and nativeWrite(btn,"Enable") and observed(btn,"IsEnabled")==true
                                and (not b.kind or ensureNamedReceiverClick(btn,b))
                                and observed(btn,"IsMouseEnabled")==true and observed(btn,"IsMouseClickEnabled")==true
                                and geometry(btn,l,y,w,h) and call(validate,b)==true
                                and nativeWrite(btn,"Show") and observed(btn,"IsShown")==true
                                and bindingReady(btn,b,l,y,w,h) and call(validate,b)==true then
                                btn.bound=b;btn.nqtPriorItem=nil
                            else clear(btn) end
                        else clear(btn) end
                    else clear(btn) end
                end
            end
            if btn.bound==b and not b.kind and observed(btn,"IsShown")==true then preparedItems=true end
        end
    end
    for i=used+1,#pool do if pool[i].bound or pool[i].nqtNeedsClear then clear(pool[i]) end end
    -- A denied native cleanup may still legally remain frozen through
    -- combat; do not recycle its row geometry until existing native
    -- permission allows the exact owned receipt to retire.
    for _,btn in ipairs(pool)do if btn.nqtNeedsClear and btn.nqtPriorItem then preparedItems=true end end
end

function AT.SetRankQuestItemTargets(rows,scroll,callback)
    if AT.IsRankQuestItemLayoutLocked() then return end
    AT.InvalidateRankQuestItems()
    for _,b in ipairs(targets) do if not b.kind then paintCooldown(b.tile,nil) end end
    targets={}
    viewport,verify=scroll,callback
    for _,row in ipairs(rows or {}) do
        if not row.partyOnly and row.qid then
            for _,tile in ipairs(row.itemTiles or {row.item}) do
                if tile.link then
                    local token=itemToken(tile.link)
                    if token then targets[#targets+1]={row=row,tile=tile,token=token,link=tile.link,qid=row.qid,
                        index=tile.rankQuestIndex,native=tile.rankQuestNative==true} end
                end
            end
        end
        if not row.partyOnly and row.qid then
            local function npcTargets(buttons)
                for _,tile in ipairs(buttons or {}) do
                    if tile.questId==row.qid and (tile.vendorItem or tile.npcObjective) and not AT.IsQuestObjectiveMacroAction(tile.objectiveAction) then
                        local identity=identityActions[tile.objectiveAction] and tile.npcID
                        local token=identity or npcMacro(tile.mobName,true,tile.objectiveAction)
                        if token then
                            targets[#targets+1]={row=row,tile=tile,token=token,kind=identity and "target" or "macro",
                                name=tile.mobName,qid=row.qid,owner=AT.char,settings=AT.db,vendorItem=tile.vendorItem,vendorProof=tile.vendorProof,
                                npcObjective=tile.npcObjective,npcID=tile.npcID,objectiveAction=tile.objectiveAction}
                        end
                    end
                end
            end
            npcTargets(row.objectiveMobHits)
        end
        if not row.partyOnly and row.qid and row.turnInLabel then
            local token=npcMacro(row.turnInName)
            if token then targets[#targets+1]={row=row,tile=row.turnInLabel,token=token,kind="macro",name=row.turnInName,qid=row.qid,
                owner=AT.char,settings=AT.db} end
        end
    end
    AT.SyncRankQuestItemButtons()
    AT.RefreshRankQuestItemCooldowns()
    if syncItemActivity then syncItemActivity() end
end

-- Stock merchant UI only. These are passive art regions, never click targets.
local merchantArt={}
local merchantHook,merchantBuybackHook,merchantFrameHook
local merchantEvents,merchantActive,merchantHandler
local merchantJobs={}
local merchantEventNames={"MERCHANT_SHOW","MERCHANT_CLOSED","MERCHANT_UPDATE",
    "QUEST_LOG_UPDATE","BAG_UPDATE_DELAYED"}
local function cancelMerchantJob(key)
    local job=merchantJobs[key]
    if not job then return end
    merchantJobs[key]=nil
    if job.timer then call(method(job.timer,"Cancel"),job.timer) end
end
local function queueMerchantJob(key,action)
    if not rankEnabled() or not C_Timer then return end
    local now=call(GetTime)
    if not finite(now) or now<0 then now=nil end
    local existing=merchantJobs[key]
    if existing then
        if now and existing.at and (now<existing.at or now-existing.at>=.5) then cancelMerchantJob(key)
        else if now and not existing.at then existing.at=now end;return end
    end
    local function arm(fn,needsCancel)
        if not readable(fn,"function") then return false end
        local job,arming,premature={at=now},true,false
        merchantJobs[key]=job
        local function run()
            if arming then premature=true;return end
            if merchantJobs[key]~=job then return end
            merchantJobs[key]=nil
            if rankEnabled() then action() end
        end
        local ok,result=pcall(fn,0,run)
        arming=false
        if ok and not premature and (not issecretvalue or not issecretvalue(result)) and result~=false then
            if not needsCancel then return true end
            local valid,canCancel=pcall(function()return result and type(result.Cancel)=="function" end)
            if valid and canCancel then job.timer=result;return true end
        end
        if merchantJobs[key]==job then merchantJobs[key]=nil end
        return false
    end
    if not arm(C_Timer.NewTimer,true) then arm(C_Timer.After,false) end
end
local function merchantAccessible(frame)
    if not readable(frame,"table") then return false end
    if frame.IsForbidden then
        local forbidden=call(frame.IsForbidden,frame)
        if not readable(forbidden,"boolean") or forbidden~=false then return false end
    end
    if frame.CanBeAccessedInContext then
        local allowed=call(frame.CanBeAccessedInContext,frame)
        if not readable(allowed,"boolean") or allowed~=true then return false end
    end
    return true
end
local function merchantWritable(frame)
    if not merchantAccessible(frame) then return false end
    local combat=call(InCombatLockdown)
    if not readable(combat,"boolean") then return false end
    if combat and frame.IsProtected then
        local protected=call(frame.IsProtected,frame)
        if not readable(protected,"boolean") or protected~=false then return false end
    end
    return true
end
local function writeArt(region,method,...)
    if not merchantWritable(region) or type(region[method])~="function" then return false end
    local ok,result=pcall(region[method],region,...)
    return ok and (not issecretvalue or not issecretvalue(result)) and result~=false
end
local function clearMerchantArt()
    local refused={}
    for button,regions in pairs(merchantArt) do
        if not merchantWritable(button) then refused[button]=true
        else
            for index=1,6 do
                local r=regions[index]
                if r and not writeArt(r,"Hide") then refused[button]=true end
            end
        end
    end
    return refused
end
local function drawMerchantBox(button)
    if not merchantWritable(button) then return end
    local art=merchantArt[button]
    if not art then art={};merchantArt[button]=art end
    local function ensure(index,creator,...)
        local r=art[index]
        if not r then
            if type(button[creator])~="function" then return end
            local ok,new=pcall(button[creator],button,...)
            if not ok or not readable(new,"table") then return end
            art[index]=new;r=new -- retain partial owns, never allocate repeatedly
        end
        if writeArt(r,"Hide") then return r end
    end
    local function clear()
        for i=1,6 do if art[i] then writeArt(art[i],"Hide") end end
    end
    if not art.ready then
        local function edge(index,a,b,dimension)
            local t=ensure(index,"CreateTexture",nil,"OVERLAY",nil,6)
            return t and writeArt(t,"SetColorTexture",1,.75,.21,1)
                and writeArt(t,"SetPoint",a,button,a) and writeArt(t,"SetPoint",b,button,b)
                and writeArt(t,dimension=="height" and "SetHeight" or "SetWidth",2)
        end
        if not (edge(1,"TOPLEFT","TOPRIGHT","height") and edge(2,"BOTTOMLEFT","BOTTOMRIGHT","height")
            and edge(3,"TOPLEFT","BOTTOMLEFT","width") and edge(4,"TOPRIGHT","BOTTOMRIGHT","width")) then clear();return end
        local bg=ensure(5,"CreateTexture",nil,"OVERLAY",nil,6)
        local bang=ensure(6,"CreateFontString",nil,"OVERLAY","GameFontNormal")
        if not (bg and bang and writeArt(bg,"SetColorTexture",.17,.11,.035,1)
            and writeArt(bg,"SetPoint","BOTTOMRIGHT",button,"BOTTOMRIGHT",-1,1)
            and writeArt(bg,"SetSize",12,15) and writeArt(bang,"SetDrawLayer","OVERLAY",7)
            and writeArt(bang,"SetPoint","CENTER",bg,"CENTER",0,0)
            and writeArt(bang,"SetTextColor",1,.83,.27) and writeArt(bang,"SetText","!")) then clear();return end
        art.ready=true
    end
    for i=1,6 do
        if not writeArt(art[i],"Show") then clear();return end
    end
end
local function merchantItemID(link)
    local token=itemToken(link)
    local id=token and tonumber(token:match("%d+"))
    if finite(id) and id>0 and id<=2147483647 and id%1==0 then return id end
end
local function validMerchantButton(button,page,slot,perPage,item)
    if not merchantAccessible(button) or not readable(button.hasItem,"boolean") or button.hasItem~=true then return end
    local visible=call(button.IsVisible,button)
    if not readable(visible,"boolean") or visible~=true then return end
    if locked() and button.IsProtected then
        local protected=call(button.IsProtected,button)
        if not readable(protected,"boolean") or protected~=false then return end
    end
    local index=call(button.GetID,button)
    if not finite(index) or index~=(page-1)*perPage+slot then return end
    -- Native stock index and the visible recycled item button must agree.
    -- A cold or stale row never receives passive quest-requirement artwork.
    local ok,link=pcall(function()return button.link end)
    return ok and merchantItemID(link)==item
end
local function refreshMerchantArt()
    if not rankEnabled() then return end
    local refused=clearMerchantArt()
    local frame=_G.MerchantFrame
    if not merchantAccessible(frame) or not finite(frame.selectedTab) or frame.selectedTab~=1
        or not AT.db or AT.db.enabled==false then return end
    local shown=call(frame.IsShown,frame)
    if not readable(shown,"boolean") or shown~=true then return end
    local count=call(GetMerchantNumItems)
    if not finite(count) or count<1 or count>500 or count%1~=0 then return end
    local stock,byIndex={},{}
    for index=1,count do
        local item=call(GetMerchantItemID,index)
        local linkItem=merchantItemID(call(GetMerchantItemLink,index))
        if not finite(item) or item<=0 or item>2147483647 or item%1~=0 then item=linkItem
        elseif linkItem and linkItem~=item then item=nil end
        if item then stock[item],byIndex[index]=true,item end
    end
    local guid=call(UnitGUID,"npc")
    local npc=readable(guid,"string") and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
    local needed,changed=call(AT.GetNeededQuestVendorItems,stock,npc,call(UnitName,"npc"))
    if not readable(needed,"table") or not next(needed) then return end
    local perPage,page=MERCHANT_ITEMS_PER_PAGE,frame.page
    if finite(perPage) and perPage>=1 and perPage<=50 and perPage%1==0
        and finite(page) and page>=1 and page%1==0 then
        for slot=1,perPage do
            local button=_G["MerchantItem"..slot.."ItemButton"]
            local index=(page-1)*perPage+slot
            local item=byIndex[index]
            if item and not refused[button] and readable(needed[item],"boolean") and needed[item]==true
                and validMerchantButton(button,page,slot,perPage,item) then drawMerchantBox(button) end
        end
    end
    if readable(changed,"boolean") and changed and AT.RefreshQuestHUD then queueMerchantJob("hud",AT.RefreshQuestHUD) end
end
local function bindMerchantArt()
    if not merchantHook and type(_G.MerchantFrame_UpdateMerchantInfo)=="function" then
        local ok,result=pcall(hooksecurefunc,"MerchantFrame_UpdateMerchantInfo",refreshMerchantArt)
        merchantHook=ok and (not issecretvalue or not issecretvalue(result)) and result~=false or nil
    end
    if not merchantBuybackHook and type(_G.MerchantFrame_UpdateBuybackInfo)=="function" then
        local ok,result=pcall(hooksecurefunc,"MerchantFrame_UpdateBuybackInfo",clearMerchantArt)
        merchantBuybackHook=ok and (not issecretvalue or not issecretvalue(result)) and result~=false or nil
    end
    local host=_G.MerchantFrame
    if host and merchantFrameHook~=host and type(host.HookScript)=="function" then
        local ok,result=pcall(host.HookScript,host,"OnHide",function()
            if _G.MerchantFrame==host then clearMerchantArt() end
        end)
        if ok and (not issecretvalue or not issecretvalue(result)) and result~=false then merchantFrameHook=host end
    end
end
local function merchantWrite(key,...)
    if not merchantEvents or observed(merchantEvents,"IsForbidden")~=false then return false end
    local fn=method(merchantEvents,key)
    if not readable(fn,"function") then return false end
    local ok,result=pcall(fn,merchantEvents,...)
    return ok and (not issecretvalue or not issecretvalue(result)) and result~=false
end
-- Keep the native show/close hooks live. A closed merchant has no item
-- art to refresh and should not receive every auction item cache event.
local function merchantItemEvents(want)
    local event="GET_ITEM_INFO_RECEIVED"
    if observed(merchantEvents,"IsForbidden")~=false then return false end
    local current=observed(merchantEvents,"IsEventRegistered",event)
    if not readable(current,"boolean") then return false end
    if current==want then return true end
    return merchantWrite(want and "RegisterEvent" or "UnregisterEvent",event)
        and observed(merchantEvents,"IsEventRegistered",event)==want
end
local function refreshMerchantActivity()
    if not merchantEvents then return end
    local want=rankEnabled() and true or false
    if want==merchantActive and scriptMatches(merchantEvents,"OnEvent",merchantHandler) then return end
    local complete=scriptMatches(merchantEvents,"OnEvent",merchantHandler) or
        merchantWrite("SetScript","OnEvent",merchantHandler) and scriptMatches(merchantEvents,"OnEvent",merchantHandler)
    for _,event in ipairs(merchantEventNames) do
        if observed(merchantEvents,"IsEventRegistered",event)~=want then
            if not merchantWrite(want and "RegisterEvent" or "UnregisterEvent",event)
                or observed(merchantEvents,"IsEventRegistered",event)~=want then complete=false end
        end
    end
    local host=_G.MerchantFrame
    local watchItems=want and (not complete or (host and observed(host,"IsShown")~=false)) or false
    if not merchantItemEvents(watchItems) then complete=false end
    if complete then merchantActive=want else merchantActive=nil end
    if not want then
        cancelMerchantJob("scan");cancelMerchantJob("hud")
        clearMerchantArt()
    elseif _G.MerchantFrame and observed(_G.MerchantFrame,"IsShown")==true then
        bindMerchantArt()
        queueMerchantJob("scan",refreshMerchantArt)
    end
end
function AT.InitRankQuestMerchantHighlights()
    if merchantEvents then refreshMerchantActivity();return end
    if not rankEnabled() or type(CreateFrame)~="function" or type(hooksecurefunc)~="function" then return end
    merchantEvents=call(CreateFrame,"Frame")
    if not merchantEvents then return end
    merchantHandler=function(_,event)
        if merchantActive==nil then refreshMerchantActivity() end
        if not rankEnabled() then return end
        if event=="MERCHANT_CLOSED" then
            if merchantActive and not merchantItemEvents(false) then merchantActive=nil end
            cancelMerchantJob("scan");clearMerchantArt();return
        end
        if event=="MERCHANT_SHOW" then
            if not merchantItemEvents(true) then merchantActive=nil end
            bindMerchantArt()
        elseif not _G.MerchantFrame or observed(_G.MerchantFrame,"IsShown")~=true then
            return
        end
        queueMerchantJob("scan",refreshMerchantArt)
    end
    refreshMerchantActivity()
end

local updating,cleanupOnRegen,observerHandler
local function observerWrite(key,...)
    if not observer or observed(observer,"IsForbidden")~=false then return false end
    local fn=method(observer,key)
    if not readable(fn,"function") then return false end
    local ok,result=pcall(fn,observer,...)
    return ok and (not issecretvalue or not issecretvalue(result)) and result~=false
end
local function itemTick(_,dt)
    if not updating or not rankEnabled() then return end
    cooldownElapsed=cooldownElapsed+dt
    if cooldownElapsed>=.20 then
        cooldownElapsed=0
        AT.RefreshRankQuestItemCooldowns()
    end
    elapsed=elapsed+dt
    if elapsed<.075 then return end
    elapsed=0
    AT.SyncRankQuestItemButtons()
end
syncItemActivity=function()
    if not observer then return end
    if observerHandler and not scriptMatches(observer,"OnEvent",observerHandler) then
        observerWrite("SetScript","OnEvent",observerHandler)
    end
    local want=rankEnabled() and not AT.db.questHUDCollapsed and not suspended and #targets>0 or false
    local handler=want and itemTick or nil
    if want==updating and scriptMatches(observer,"OnUpdate",handler) then return end
    if not want then updating=false end -- an inaccessible stale callback must be inert
    elapsed,cooldownElapsed=0,0
    if observerWrite("SetScript","OnUpdate",handler) and scriptMatches(observer,"OnUpdate",handler) then updating=want end
end
local function requestCleanup()
    cleanupOnRegen=true
    if not observerHandler or not scriptMatches(observer,"OnEvent",observerHandler) then
        if observerHandler then observerWrite("SetScript","OnEvent",observerHandler) end
    end
    if observed(observer,"IsEventRegistered","PLAYER_REGEN_ENABLED")~=true then
        observerWrite("RegisterEvent","PLAYER_REGEN_ENABLED")
    end
end
local function finishItemCleanup()
    local deferred=cleanupOnRegen
    if deferred or #targets>0 or viewport or verify or preparedItems or pendingClear() then AT.SetRankQuestItemTargets() end
    if pendingClear() then requestCleanup();return end
    if deferred and (observed(observer,"IsEventRegistered","PLAYER_REGEN_ENABLED")==false
        or observerWrite("UnregisterEvent","PLAYER_REGEN_ENABLED") and observed(observer,"IsEventRegistered","PLAYER_REGEN_ENABLED")==false) then
        cleanupOnRegen=nil
    end
end
function AT.RefreshRankQuestItemsLifecycle()
    if not observer then
        -- The HUD may have been disabled at login. Re-enabling it must also
        -- create its observer, not leave a draft native click receiver idle.
        if rankEnabled() then AT.InitRankQuestItems() end
        return
    end
    syncItemActivity()
    refreshMerchantActivity()
    if rankEnabled() then
        AT.InitRankQuestMerchantHighlights()
        return
    end
    if locked() then
        -- No native secure mutation during combat. Keep only the existing
        -- narrow cleanup event, retry a rejected native event receipt.
        if cleanupOnRegen or #targets>0 or preparedItems or viewport or verify or pendingClear() then requestCleanup() end
        return
    end
    finishItemCleanup()
end

function AT.InitRankQuestItems()
    if observer or not CreateFrame or not rankEnabled() then return end
    local frame=call(CreateFrame,"Frame")
    if not readable(frame,"table") or observed(frame,"IsForbidden")~=false then return end
    observer=frame
    observerHandler=function(_,event)
        if event~="PLAYER_REGEN_ENABLED" or not cleanupOnRegen or locked() then return end
        if rankEnabled() then
            -- Nexus Quest's active lifecycle will rebuild its bindings.
            if observed(observer,"IsEventRegistered","PLAYER_REGEN_ENABLED")==false
                or observerWrite("UnregisterEvent","PLAYER_REGEN_ENABLED") and observed(observer,"IsEventRegistered","PLAYER_REGEN_ENABLED")==false then cleanupOnRegen=nil end
        else finishItemCleanup() end
    end
    AT.RefreshRankQuestItemsLifecycle()
end
