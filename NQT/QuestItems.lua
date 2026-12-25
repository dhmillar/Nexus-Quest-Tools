local _,AT=...
local pool,targets={},{}
local viewport,verify,observer
local syncItemActivity
local suspended,preparedItems=false,false
local pendingButton,pendingDriverRetry,pendingDriverDelay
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

local function clear(button)
    button.bound=nil
    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(button) then GameTooltip:Hide() end
    button:Hide()
    button:SetAttribute("type1",nil)
    button:SetAttribute("item1",nil)
    button:SetAttribute("macrotext1",nil)
    button:SetAttribute("unit",nil)
    button:SetAttribute("nqtIdentity1",nil)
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
    if vendor then
        -- Neutral NPCs may be neither assistable nor attackable. Test
        -- that the new target exists, is alive, and is not hostile.
        local condition="[@target,exists,noharm,nodead]"
        return "/cleartarget\n/targetexact "..name.."\n/tm "..condition.." !3\n/ping "..condition.." Assist\n/targetlasttarget [noexists][harm]"
    end
    return "/cleartarget".."\n/targetexact "..name.."\n/tm [@target,exists,nodead] !3\n/ping [@target,exists,nodead] 4\n/targetlasttarget [noexists]"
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
            or not C_QuestLog or call(C_QuestLog.IsOnQuest,b.qid)~=true then return false end
        local _,_,_,name,npcOnly=call(AT.GetReadyQuestTurnInPoint,b.qid)
        return npcOnly==true and npcMacro(name)==b.token
    end
    return b.tile.link==b.link and itemToken(call(verify,b.qid,b.index,b.token))==b.token
end
local function newButton()
    if locked() or not UIParent or type(RegisterStateDriver)~="function" then return end
    local btn=pendingButton
    if btn then
        local now=call(GetTime)
        if not finite(now) or pendingDriverRetry and now<pendingDriverRetry then return end
    else
        btn=call(CreateFrame,"Button",nil,UIParent,"SecureActionButtonTemplate,SecureHandlerStateTemplate")
        if not btn then return end
        pendingButton=btn
        btn:Hide()
        btn:SetFrameStrata("MEDIUM")
        if btn.EnableMouse then btn:EnableMouse(true) end
        btn:RegisterForClicks("LeftButtonUp")
        btn:SetAttribute("useOnKeyDown",false)
        btn:SetAttribute("_onstate-rankquestcombat",[[
            if newstate == "locked" and self:GetAttribute("type1") ~= "item" then
                self:SetAttribute("type1", nil)
                self:SetAttribute("item1", nil)
                self:SetAttribute("macrotext1", nil)
                self:SetAttribute("nqtIdentity1", nil)
                self:SetAttribute("unit", nil)
                self:Hide()
            end
        ]])
    end
    if locked() then return end
    local ok,result=pcall(RegisterStateDriver,btn,"rankquestcombat","[combat] locked; free")
    if not ok or (issecretvalue and issecretvalue(result)) or result==false then
        -- Retain this single hidden owned button; no secure item binding can
        -- be published until its native restricted-state driver is accepted.
        pendingDriverDelay=math.min(4,(pendingDriverDelay or .25)*2)
        local now=call(GetTime)
        pendingDriverRetry=finite(now) and now+pendingDriverDelay or nil
        return
    end
    pendingButton,pendingDriverRetry,pendingDriverDelay=nil,nil,nil
    btn:SetScript("PreClick",function(self)
        if locked() then return end
        local b=self.bound
        local l,y,w,h
        if b and not suspended then l,y,w,h=matchingRect(b) end
        if not (l and b.l==l and b.y==y and b.w==w and b.h==h and call(validate,b)==true) then
            clear(self);return
        end
        if b.kind=="target" then
            local unit=verifiedNearbyUnit(b.npcID)
            self:SetAttribute("unit",unit)
            self:SetAttribute("type1",unit and "target" or nil)
        end
    end)
    btn:SetScript("PostClick",function(self)
        local b=self.bound
        if not locked() and b and b.kind=="target" then
            self:SetAttribute("type1",nil)
            self:SetAttribute("unit",nil)
        end
    end)
    btn:SetScript("OnEnter",tooltip)
    btn:SetScript("OnLeave",function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    return btn
end
function AT.InvalidateRankQuestItems()
    if locked() then return end
    preparedItems=false
    for _,btn in ipairs(pool) do if btn.bound then clear(btn) end end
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
            if not btn then used=used-1;break end -- preserve a contiguous pool while native registration waits
            if btn then
                local active=btn.bound
                local attr=b.kind=="target" and "nqtIdentity1" or b.kind=="macro" and "macrotext1" or "item1"
                if active~=b or b.l~=l or b.y~=y or b.w~=w or b.h~=h
                    or not btn:IsShown() or btn:GetAttribute(attr)~=b.token then
                    clear(btn)
                    if call(validate,b)==true then
                        b.l,b.y,b.w,b.h=l,y,w,h
                        btn:ClearAllPoints()
                        btn:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",l,y)
                        btn:SetSize(w,h)
                        local level=call(b.tile.GetFrameLevel,b.tile) or call(b.row.GetFrameLevel,b.row)
                        if finite(level) then btn:SetFrameLevel(level+2) end
                        if b.kind~="target" then btn:SetAttribute("type1",b.kind or "item") end
                        btn:SetAttribute(attr,b.token)
                        btn.bound=b
                        btn:Show()
                    end
                end
                if btn.bound==b and not b.kind and btn:IsShown() then preparedItems=true end
            end
        end
    end
    for i=used+1,#pool do if pool[i].bound then clear(pool[i]) end end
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
                                name=tile.mobName,qid=row.qid,vendorItem=tile.vendorItem,vendorProof=tile.vendorProof,
                                npcObjective=tile.npcObjective,npcID=tile.npcID,objectiveAction=tile.objectiveAction}
                        end
                    end
                end
            end
            npcTargets(row.objectiveMobHits)
        end
        if not row.partyOnly and row.qid and row.turnInLabel then
            local token=npcMacro(row.turnInName)
            if token then targets[#targets+1]={row=row,tile=row.turnInLabel,token=token,kind="macro",name=row.turnInName,qid=row.qid} end
        end
    end
    AT.SyncRankQuestItemButtons()
    AT.RefreshRankQuestItemCooldowns()
    if syncItemActivity then syncItemActivity() end
end

-- Stock merchant UI only. These are passive art regions, never click targets.
local merchantArt={}
local merchantHook,merchantBuybackHook,merchantFrameHook
local merchantEvents,merchantActive
local merchantJobs={}
local merchantEventNames={"MERCHANT_SHOW","MERCHANT_CLOSED","MERCHANT_UPDATE",
    "QUEST_LOG_UPDATE","BAG_UPDATE_DELAYED","GET_ITEM_INFO_RECEIVED"}
local function cancelMerchantJob(key)
    local job=merchantJobs[key]
    if not job then return end
    merchantJobs[key]=nil
    if job.timer then call(job.timer.Cancel,job.timer) end
end
local function queueMerchantJob(key,action)
    if not rankEnabled() or merchantJobs[key] or not C_Timer then return end
    local function arm(fn,needsCancel)
        if type(fn)~="function" then return false end
        local job,arming={},true
        merchantJobs[key]=job
        local function run()
            if merchantJobs[key]~=job then return end
            merchantJobs[key]=nil
            if not arming and rankEnabled() then action() end
        end
        local ok,result=pcall(fn,0,run)
        arming=false
        if merchantJobs[key]~=job then return true end
        if ok and (not issecretvalue or not issecretvalue(result)) and result~=false then
            if not needsCancel then return true end
            local valid,canCancel=pcall(function()return result and type(result.Cancel)=="function" end)
            if valid and canCancel then job.timer=result;return true end
        end
        merchantJobs[key]=nil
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
local function refreshMerchantActivity()
    if not merchantEvents then return end
    local want=rankEnabled() and true or false
    if want==merchantActive then return end
    merchantActive=want
    for _,event in ipairs(merchantEventNames) do
        if want then merchantEvents:RegisterEvent(event)
        else merchantEvents:UnregisterEvent(event) end
    end
    if not want then
        cancelMerchantJob("scan");cancelMerchantJob("hud")
        clearMerchantArt()
    elseif _G.MerchantFrame and call(_G.MerchantFrame.IsShown,_G.MerchantFrame) then
        bindMerchantArt()
        queueMerchantJob("scan",refreshMerchantArt)
    end
end
function AT.InitRankQuestMerchantHighlights()
    if merchantEvents or not rankEnabled()
        or type(CreateFrame)~="function" or type(hooksecurefunc)~="function" then return end
    merchantEvents=CreateFrame("Frame")
    merchantEvents:SetScript("OnEvent",function(_,event)
        if not rankEnabled() then return end
        if event=="MERCHANT_CLOSED" then cancelMerchantJob("scan");clearMerchantArt();return end
        if event=="MERCHANT_SHOW" then
            bindMerchantArt()
        elseif not _G.MerchantFrame or not call(_G.MerchantFrame.IsShown,_G.MerchantFrame) then
            return
        end
        queueMerchantJob("scan",refreshMerchantArt)
    end)
    refreshMerchantActivity()
end

local updating,cleanupOnRegen
local function itemTick(_,dt)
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
    local want=rankEnabled() and not AT.db.questHUDCollapsed and not suspended and #targets>0 or false
    if want==updating then return end
    updating=want
    elapsed,cooldownElapsed=0,0
    observer:SetScript("OnUpdate",want and itemTick or nil)
end
local function finishItemCleanup()
    local deferred=cleanupOnRegen
    if deferred then
        observer:UnregisterEvent("PLAYER_REGEN_ENABLED")
        cleanupOnRegen=nil
    end
    -- The outer HUD may already have dropped its tiles in combat, when a
    -- pooled button is still protected and cannot release its bound row.
    if deferred or #targets>0 or viewport or verify or preparedItems then AT.SetRankQuestItemTargets() end
end
function AT.RefreshRankQuestItemsLifecycle()
    if not observer then return end
    syncItemActivity()
    refreshMerchantActivity()
    if rankEnabled() then
        AT.InitRankQuestMerchantHighlights()
        return
    end
    if locked() then
        -- Do not write or recycle protected combat bindings. A one-shot
        -- cleanup event is not a poll and does not re-arm disabled features.
        if not cleanupOnRegen and (#targets>0 or preparedItems or viewport or verify) then
            observer:RegisterEvent("PLAYER_REGEN_ENABLED")
            cleanupOnRegen=true
        end
        return
    end
    finishItemCleanup()
end

function AT.InitRankQuestItems()
    if observer or not CreateFrame or not rankEnabled() then return end
    observer=CreateFrame("Frame")
    observer:SetScript("OnEvent",function(_,event)
        if event~="PLAYER_REGEN_ENABLED" or not cleanupOnRegen or locked() then return end
        if rankEnabled() then
            -- Nexus Quest's active lifecycle will rebuild its bindings.
            observer:UnregisterEvent("PLAYER_REGEN_ENABLED")
            cleanupOnRegen=nil
        else finishItemCleanup() end
    end)
    AT.RefreshRankQuestItemsLifecycle()
end
