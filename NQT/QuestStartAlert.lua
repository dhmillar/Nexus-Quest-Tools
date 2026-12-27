local _, AT = ...
local bags, quests = C_Container, C_QuestLog
local pending, offers, seen, accepted = {}, {}, {}, {}
-- Acquisition receipts survive the short polling budget while the exact
-- item remains carried. Only real bag/data events may revisit dormant ones.
local acquired,metadataWoken,expected={},{},{}
-- A cached native quest bang can be readable before the quest's ordinary
-- eligibility bits. Preserve the exact acquired item/quest/title for one
-- real quest-log status wake inside its existing finite acquisition receipt.
local waitingStatus={}
local removedAccepted={} -- exact prior acceptance, deferred native removal settlement
local countsOwner,countsDB
local counts, button, observer, active, scheduled
local eventMode
local alertAccepted,alertRetry={},{}
local alertEvents={"BAG_UPDATE_DELAYED","QUEST_ACCEPTED","QUEST_LOG_UPDATE","QUEST_DETAIL",
    "PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","UI_SCALE_CHANGED","ITEM_DATA_LOAD_RESULT","GET_ITEM_INFO_RECEIVED","QUEST_REMOVED","QUEST_TURNED_IN"}
local SIZE = 76

local function readable(v, kind)
    return (not issecretvalue or not issecretvalue(v)) and type(v) == kind
end
local function positive(v)
    return readable(v,"number") and v > 0 and v < math.huge and v % 1 == 0
end
local function call(fn,...)
    if type(fn) ~= "function" then return end
    local ok, result = pcall(fn,...)
    if ok and (not issecretvalue or not issecretvalue(result)) then return result end
end
local function field(t,k)
    if readable(t,"table") then
        local v=t[k]
        if not issecretvalue or not issecretvalue(v) then return v end
    end
end
-- Forever: A Crumpled-Up Note starts the Alliance Onyxia chain.
-- An older Horde copy is not evidence that this quest can be offered.
-- Both Deadmines phases name the same quest item in 71139 native records.
local nativePhases={[254553]={[92752]=true,[92753]=true}}
-- Uldaman expansion is guide-only. Opening/accepting items or alerts
-- is unchanged. Item 7668 is shared; 7666 is a Horde objective instead.
local guideNativePhases={
    [254553]=nativePhases[254553],
    [7668]={[2201]="Alliance",[2339]="Horde"},
    [7666]={[2198]="Alliance"},
    -- Forever 71139 exact unused bag items; the native quest ID must match.
    -- This does not change ordinary alerts or the required standing to pay.
    [20741]={[8470]=true},[20742]={[8471]=true},
}
local function canOfferItemStarter(item)
    return (item~=11446 and not nativePhases[item]) or call(UnitFactionGroup,"player")=="Alliance"
end
-- A false native result explicitly permits a secure layout change.
-- Unavailable/secret native combat state must leave the current binding alone.
local function locked() return call(InCombatLockdown)~=false end
-- Native secure state-driver registration is a receipt, not merely a Lua
-- call that happened not to throw. Keep a single hidden pending control and
-- retry only on existing lifecycle/bag events with bounded backoff.
local function registerDriver(frame,state,retry)
    if locked() or type(RegisterStateDriver)~="function" then return false end
    local now=call(GetTime)
    local clock=readable(now,"number") and now==now and now>=0 and now<math.huge
    if retry.delay and (not clock or retry.at and now<retry.at) then return false end
    local ok,result=pcall(RegisterStateDriver,frame,state,"[combat] locked; free")
    if ok and (not issecretvalue or not issecretvalue(result)) and result~=false then
        retry.delay,retry.at=nil,nil
        return true
    end
    retry.delay=math.min(4,(retry.delay or .25)*2)
    retry.at=clock and now+retry.delay or nil
    return false
end
local function enabled() return AT.db and AT.db.enabled and AT.db.questStartItemAlert ~= false end
local starterIndex, indexedWitnesses, indexedLiveOnly
local function witnessIndex()
    local witnesses=AT.NQTDB and AT.NQTDB.ItemStarterWitnesses
    local liveOnly=AT.LiveOnlyItemStarterWitnesses
    if witnesses~=indexedWitnesses or liveOnly~=indexedLiveOnly or not starterIndex then
        starterIndex,indexedWitnesses,indexedLiveOnly={},witnesses,liveOnly
        for q,row in pairs(witnesses or {}) do
            local id=field(row,1)
            if positive(q) and positive(id) then
                local prior=starterIndex[id]
                starterIndex[id]=(prior==nil or prior==q) and q or false
            end
        end
        for item,q in pairs(liveOnly or {}) do starterIndex[item]=q end
        -- Never expose an ambiguous item through the generic single-ID fallback.
        for item in pairs(nativePhases) do starterIndex[item]=false end
    end
    return starterIndex
end
local function verifiedQuestForItem(item)
    return witnessIndex()[item] or nil
end
-- Level Guide observes current starter items independently of the optional
-- secure alert. Reuse the exact item-start witnesses, not all quest-use items.
-- Cache bag positions (not offers); each census rechecks exact slot metadata.
local guideSlots,guideSlotIndex,guideSlotOwner,guidePhaseCounts
function AT.InvalidateLevelGuideBagStarts()
    guideSlots,guideSlotIndex,guideSlotOwner,guidePhaseCounts=nil,nil,nil,nil
end
local function itemAt(bag,slot)
    return call(bags.GetContainerItemID,bag,slot)
        or field(call(bags.GetContainerItemInfo,bag,slot),"itemID")
end
local function possibleGuideStarter(index)
    local count=C_Item and C_Item.GetItemCount
    if type(count)~="function" then return next(index)~=nil or next(guideNativePhases)~=nil end
    local function mightCarry(item)
        local n=call(count,item,false,false,false,false)
        return not readable(n,"number") or n~=0
    end
    for item in pairs(guideNativePhases) do if mightCarry(item) then return true end end
    for item,q in pairs(index) do
        if not guideNativePhases[item] and positive(q) and mightCarry(item) then return true end
    end
    return false
end
local function currentNativeOffer(info,q)
    return positive(q) and field(info,"questID")==q and field(info,"isQuestItem")==true and field(info,"isActive")==false
        and call(quests.IsOnQuest,q)==false and call(quests.IsQuestFlaggedCompleted,q)==false
        and call(quests.IsQuestDisabledForSession,q)==false
end
-- Current exact Yeti rare repeat may have a previous paid flag while
-- a new, unused native slot exists. This is read-only Guide evidence;
-- the secure starter alert continues to use currentNativeOffer alone.
local function guideRepeatNativeOffer(info,q,item)
    if q~=7735 and q~=7738 then return false end
    if type(GetBuildInfo)~="function" then return false end
    local ok,version,build=pcall(GetBuildInfo)
    if not ok or not readable(version,"string") or version~="1.60.1"
        or not (readable(build,"string") and build=="71619" or readable(build,"number") and build==71619) then return false end
    local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q]
    local r=call(AT.GetLevelGuideYetiRepeatRule,q,d,71619)
    local side,title,level=field(r,"side"),field(r,"title"),field(r,"level")
    return (side==1 or side==2) and readable(title,"string") and title~="" and positive(level)
        and positive(item) and field(r,"item")==item and field(info,"questID")==q
        and field(info,"isQuestItem")==true and field(info,"isActive")==false
        and call(UnitFactionGroup,"player")== (side==1 and "Alliance" or "Horde")
        and call(quests.GetTitleForQuestID,q)==title
        and call(quests.GetQuestDifficultyLevel,q)==level
        and call(quests.IsOnQuest,q)==false and call(quests.IsQuestDisabledForSession,q)==false
        and call(quests.IsQuestFlaggedCompleted,q)==true and call(quests.IsRepeatableQuest,q)==true
end
local function guideSlotOffer(r,index,wanted)
    local phases=guideNativePhases[r.item]
    if not canOfferItemStarter(r.item) or phases and guidePhaseCounts[r.item]~=1
        or itemAt(r.bag,r.slot)~=r.item then return end
    local info=call(bags.GetContainerItemQuestInfo,r.bag,r.slot)
    local q=phases and field(info,"questID") or index[r.item]
    local phase=phases and positive(q) and phases[q]
    if (not wanted or q==wanted) and (not phases or phase==true
        or type(phase)=="string" and phase==call(UnitFactionGroup,"player"))
        and (currentNativeOffer(info,q) or guideRepeatNativeOffer(info,q,r.item)) then return q end
end
function AT.RecheckLevelGuideCarriedStarter(q,item)
    if not bags or not quests or type(bags.GetContainerItemQuestInfo)~="function" or not guideSlots
        or not positive(q) or not positive(item) or guideSlotOwner~=AT.char then return false end
    local index=witnessIndex()
    local phases=guideNativePhases[item]
    if guideSlotIndex~=index or (index[item]~=q and not (phases and phases[q])) then return false end
    for _,r in ipairs(guideSlots) do
        if r.item==item and guideSlotOffer(r,index,q)==q then return true end
    end
    return false
end
function AT.GetLevelGuideCarriedStarts()
    if not bags or not quests or type(bags.GetContainerItemQuestInfo)~="function" then return end
    local index=witnessIndex()
    if not guideSlots or guideSlotIndex~=index or guideSlotOwner~=AT.char then
        -- A partially loaded bag layout is not an empty bag census. Don't
        -- cache it or authorize a single-copy phase while another bag is
        -- unreadable. A later ordinary Guide refresh can recover without
        -- requiring a bag move or a reload.
        AT.InvalidateLevelGuideBagStarts()
        local slots,phaseCounts={},{}
        if possibleGuideStarter(index) then
            local last=positive(NUM_BAG_SLOTS) and math.min(4,NUM_BAG_SLOTS) or 4
            for bag=0,last do
                local size=call(bags.GetContainerNumSlots,bag)
                if not readable(size,"number") or size<0 or size>100 or size%1~=0 then
                    return {}
                end
                for slot=1,size do
                    local item=itemAt(bag,slot)
                    if positive(item) and (positive(index[item]) or guideNativePhases[item]) then
                        slots[#slots+1]={bag=bag,slot=slot,item=item}
                        if guideNativePhases[item] then phaseCounts[item]=(phaseCounts[item] or 0)+1 end
                    end
                end
            end
        end
        guideSlots,guideSlotIndex,guideSlotOwner,guidePhaseCounts=slots,index,AT.char,phaseCounts
    end
    local found={}
    for _,r in ipairs(guideSlots) do
        if not found[index[r.item]] then
            local q=guideSlotOffer(r,index)
            if q then found[q]=r.item end
        end
    end
    return found
end
local function nativeEligibility(q)
    if accepted[q] then return false,false end
    local on=call(quests.IsOnQuest,q)
    local paid=call(quests.IsQuestFlaggedCompleted,q)
    local disabled=call(quests.IsQuestDisabledForSession,q)
    if on==true or paid==true or disabled==true then return false,false end
    if on==false and paid==false and disabled==false then return true,false end
    return false,true,on~=false and "IsOnQuest" or paid~=false and "IsQuestFlaggedCompleted" or "IsQuestDisabledForSession" -- unknown, never bind
end
local function alertNativeOffer(info,q,item)
    -- Native ContainerFrame's quest-bang uses questID + inactive,
    -- not isQuestItem=true (the latter may be false for starters).
    if not (positive(q) and field(info,"questID")==q and field(info,"isActive")==false
        and readable(field(info,"isQuestItem"),"boolean")) then return end
    if accepted[q] then
        -- QUEST_REMOVED can precede ordinary unheld/unpaid data. Only a
        -- genuinely new carried acquisition and this exact current native
        -- inactive offer may retire the earlier acceptance suppression.
        if not removedAccepted[q] or countsOwner~=AT.char or countsDB~=AT.db
            or not counts or seen[item] or counts[item] and not acquired[item] then return end
        if call(quests.IsOnQuest,q)~=false or call(quests.IsQuestFlaggedCompleted,q)~=false
            or call(quests.IsQuestDisabledForSession,q)~=false then return end
        accepted[q],removedAccepted[q]=nil,nil
        return q
    end
    local eligible,unknown,missing=nativeEligibility(q)
    if eligible then return q end
    if unknown then return nil,nil,q,missing end
end
local function questFor(bag,slot,item)
    if not canOfferItemStarter(item) then return end
    local info
    if type(bags.GetContainerItemQuestInfo)=="function" then
        local ok,raw=pcall(bags.GetContainerItemQuestInfo,bag,slot)
        if not ok or issecretvalue and issecretvalue(raw) then return end
        info=raw
        if readable(info,"table") and issecretvalue and
            (issecretvalue(info.questID) or issecretvalue(info.isActive) or issecretvalue(info.isQuestItem)) then return end
    end
    local quest=field(info,"questID")
    -- Once shown/queued, an acquisition owns exactly the original native
    -- quest. Contradictory ordinary slot data retires it; cold data does not.
    local prior=expected[item]
    if prior and (positive(quest) and quest~=prior or field(info,"isActive")==true) then return nil,true end
    local phases=nativePhases[item]
    if phases then
        if positive(quest) and phases[quest] then return alertNativeOffer(info,quest,item) end
        return
    end
    local required=AT.LiveOnlyItemStarterWitnesses and AT.LiveOnlyItemStarterWitnesses[item]
    if required then
        if quest==required then return alertNativeOffer(info,quest,item) end
        return
    end
    -- The supplied journal is an objective item, not a second starter.
    if item==5790 and quest==1100 then return end
    if field(info,"isActive")==true then return end
    if positive(quest) then return alertNativeOffer(info,quest,item) end
    -- An acquisition captured from an ordinary native bang may only
    -- settle through the same current native bang, not a cold fallback.
    if waitingStatus[item] then return end
    -- Use only independently proven item-start links, not generic quest
    -- objectives or Level Guide leads. Missing status is not permission.
    quest=verifiedQuestForItem(item)
    if quest and not accepted[quest] and call(quests.IsOnQuest,quest)==false
        and call(quests.IsQuestFlaggedCompleted,quest)==false
        and call(quests.IsQuestDisabledForSession,quest)==false then return quest end
end
-- Never interpret a rejected or incomplete native bag census as the
-- player having lost every existing item. That would make old quest-start
-- items look newly acquired when the client finishes loading their bags.
local function snapshot(check)
    local totals,starters,phaseCounts,blocked,deferred = {},{},{},{},{} ,{}
    for bag=0,NUM_BAG_SLOTS or 4 do
        local size=call(bags.GetContainerNumSlots,bag)
        if not readable(size,"number") or size<0 or size>100 or size%1~=0 then return nil,{} end
        for slot=1,size do
            local ok,info=pcall(bags.GetContainerItemInfo,bag,slot)
            if not ok or issecretvalue and issecretvalue(info) or info~=nil and not readable(info,"table") then return nil,{} end
            local item=field(info,"itemID")
            if not positive(item) and type(bags.GetContainerItemID)=="function" then
                local got,v=pcall(bags.GetContainerItemID,bag,slot)
                if not got or issecretvalue and issecretvalue(v) or v~=nil and not positive(v) then return nil,{} end
                item=v
            end
            if positive(item) then
                local qty=field(info,"stackCount")
                if not positive(qty) then
                    -- Exact ID without a readable stack is not proof of
                    -- a carried item unless the bag-only native count agrees.
                    local count=call(C_Item and C_Item.GetItemCount,item,false,false,false,false)
                    if not positive(count) then return nil,{} end
                    qty=1 -- existence only; phase uniqueness is counted by slot
                end
                totals[item]=(totals[item] or 0)+qty
                if check and nativePhases[item] then phaseCounts[item]=(phaseCounts[item] or 0)+1 end
                if check and check(item) then
                    -- Do not bind stale slot info to a newly moved item.
                    if type(bags.GetContainerItemID)=="function" and call(bags.GetContainerItemID,bag,slot)~=item then return nil,{} end
                    local quest,conflict,waiting,missing=questFor(bag,slot,item)
                    if conflict or quest and starters[item] and starters[item].quest~=quest
                        or quest and deferred[item] and deferred[item].quest~=quest
                        or waiting and starters[item] and starters[item].quest~=waiting then blocked[item]=true end
                    if waiting and call(C_Item and C_Item.IsItemDataCachedByID,item)==true then
                        local title=call(quests.GetTitleForQuestID,waiting)
                        if readable(title,"string") and title~="" then
                            local old=deferred[item]
                            if old and (old.quest~=waiting or old.title~=title) then blocked[item]=true
                            else deferred[item]={quest=waiting,title=title,missing=missing} end
                        end
                    end
                    if quest and not starters[item] then
                        starters[item]={item=item,quest=quest,texture=field(info,"iconFileID"),
                            link=field(info,"hyperlink"),bag=bag,slot=slot}
                    end
                end
            elseif info~=nil then return nil,{} end -- occupied slot, unreadable identity
        end
    end
    for item,n in pairs(phaseCounts) do if n~=1 then starters[item],deferred[item]=nil,nil end end
    for item in pairs(blocked)do starters[item],deferred[item]=nil,nil end
    return totals,starters,blocked,deferred
end
local function starterMember(key)
    if not button then return nil,false end
    local ok,v=pcall(function()return button[key]end)
    if not ok or issecretvalue and issecretvalue(v) then return nil,false end
    return v,true
end
local function starterReadable(key,want)
    local method,known=starterMember(key)
    return known and type(method)=="function" and call(method,button)==want
end
local function starterWritable()
    return button and not locked() and starterReadable("GetParent",UIParent)
        and starterReadable("IsForbidden",false) and starterReadable("CanChangeProtectedState",true)
end
local function starterWrite(key,...)
    if not starterWritable() or key=="SetAttribute" and not starterReadable("CanChangeAttribute",true) then return false end
    local method,known=starterMember(key)
    if not known or type(method)~="function" then return false end
    local ok,result=pcall(method,button,...)
    return ok and (not issecretvalue or not issecretvalue(result)) and result~=false
end
local function starterAttribute(key,wanted)
    local getter,known=starterMember("GetAttribute")
    if not known or type(getter)~="function" then return false end
    local ok,actual=pcall(getter,button,key)
    if not ok or issecretvalue and issecretvalue(actual) then return false end
    return actual==wanted,true
end
local function starterSetAttribute(key,value)
    local same,known=starterAttribute(key,value)
    if same then return true end
    if not known or not starterWrite("SetAttribute",key,value) then return false end
    return starterAttribute(key,value)
end
local function starterShown(wanted)
    return starterReadable("IsShown",wanted)
end
local function starterEnabled()
    local getter,known=starterMember("IsEnabled")
    if not known or type(getter)~="function" then return false end
    local value=call(getter,button)
    return value==true or value==false and starterWrite("Enable") and call(getter,button)==true
end
local function starterAction(entry)
    return entry and starterAttribute("type1","item")
        and starterAttribute("item1","item:"..entry.item) and starterShown(true)
end
local function hide()
    active=nil
    local t=starterSetAttribute("type1",nil)
    local i=starterSetAttribute("item1",nil)
    local h=starterShown(false) or starterWrite("Hide") and starterShown(false)
    if not (t and i and h) then starterWrite("Disable") end
    if GameTooltip and call(GameTooltip.IsOwned,GameTooltip,button) then GameTooltip:Hide() end
    return t and i and h
end
local function playerPlatePoint()
    local p=C_NamePlate and call(C_NamePlate.GetNamePlateForUnit,"player")
    if not p and C_NamePlate then p=call(C_NamePlate.GetNamePlateForUnit,"nameplateplayer") end
    if not p or call(p.IsForbidden,p)==true or call(p.IsVisible,p)~=true then return end
    local x,y,scale=p:GetCenter(),p:GetTop(),p:GetEffectiveScale()
    local ratio=scale/UIParent:GetEffectiveScale()
    return x*ratio,y*ratio+9
end
local function sameOwnPoint(frame,x,y)
    if type(frame.GetPoint)~="function" then return false end
    local ok,a,b,c,d,e=pcall(frame.GetPoint,frame,1)
    return ok and readable(a,"string") and a=="BOTTOM" and (not issecretvalue or not issecretvalue(b)) and rawequal(b,UIParent)
        and readable(c,"string") and c=="BOTTOMLEFT" and readable(d,"number") and readable(e,"number")
        and math.abs(d-x)<.01 and math.abs(e-y)<.01
end
local function position()
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local ok,x,y=pcall(playerPlatePoint)
    if not ok or not readable(x,"number") or not readable(y,"number") or x<0 or x>w or y<0 or y>h then
        x,y=w/2,h*.62
    end
    x,y=math.max(SIZE/2,math.min(w-SIZE/2,x)),math.max(0,math.min(h-SIZE,y))
    if sameOwnPoint(button,x,y) then return end
    button:ClearAllPoints()
    button:SetPoint("BOTTOM",UIParent,"BOTTOMLEFT",x,y)
end
local refresh
local bindingRetry
local function starterRetry(entry,accepted)
    if not accepted or not C_Timer or type(C_Timer.After)~="function" then return end
    local r=bindingRetry
    if not r or r.item~=entry.item or r.quest~=entry.quest or r.owner~=AT.char or r.db~=AT.db or r.queue~=offers
        or r.attempts~=1 or r.armed then return end
    local arming,premature=true,false
    local ok,result=pcall(C_Timer.After,.5,function()
        if arming then premature=true;return end
        if bindingRetry~=r or not r.armed then return end
        r.armed=nil
        local now=call(GetTime)
        if not readable(now,"number") or now~=now or now<0 or now>=math.huge
            or not r.at or now<r.at or now-r.at>2 then return end
        if not locked() and enabled() and countsOwner==r.owner and countsDB==r.db
            and AT.char==r.owner and AT.db==r.db and offers==r.queue
            and offers[1] and offers[1].item==r.item and offers[1].quest==r.quest
            and expected[r.item]==r.quest then refresh() end
    end)
    arming=false
    if not premature and ok and (not issecretvalue or not issecretvalue(result)) and result~=false then r.armed=true end
end
local function render(starters)
    if locked() then return end
    while #offers>0 do
        local offer=offers[1]
        local entry=starters[offer.item]
        if entry and entry.quest==offer.quest and expected[offer.item]==offer.quest then
            if not active or active.item~=entry.item or not starterAction(entry) then
                if not starterWritable() or not starterReadable("CanChangeAttribute",true) then return end
                if active or not starterShown(false) or not starterAttribute("type1",nil) or not starterAttribute("item1",nil) then
                    if not hide() then return end
                end
                local now=call(GetTime)
                if not readable(now,"number") or now~=now or now<0 or now>=math.huge then return end
                local r=bindingRetry
                if not r or r.item~=entry.item or r.quest~=entry.quest or r.owner~=AT.char or r.db~=AT.db or r.queue~=offers then
                    r={item=entry.item,quest=entry.quest,owner=AT.char,db=AT.db,queue=offers,attempts=0,at=now}
                    bindingRetry=r
                end
                if r.attempts>=2 or now<r.at or now-r.at>2 or r.attempts==1 and now-r.at<.5 then return end
                r.attempts=r.attempts+1
                local itemOK,itemAccepted=starterSetAttribute("item1","item:"..entry.item)
                local typeOK,typeAccepted
                if itemOK then typeOK,typeAccepted=starterSetAttribute("type1","item") end
                if not itemOK or not typeOK then
                    if hide() then starterRetry(entry,not itemOK and itemAccepted or not typeOK and typeAccepted) end
                    return
                end
                local texture=entry.texture or (C_Item and call(C_Item.GetItemIconByID,entry.item)) or 134400
                local painted,result=pcall(button.icon.SetTexture,button.icon,texture)
                if not painted or issecretvalue and issecretvalue(result) or result==false or not pcall(position)
                    or not starterEnabled() or not starterWrite("Show") or not starterAction(entry) then hide();return end
                bindingRetry=nil
            end
            active=entry
            return
        end
        table.remove(offers,1)
    end
    bindingRetry=nil
    if active or starterShown(true) then hide() end
end
local function scheduleRetry()
    local work,owner=pending,AT.char
    if not C_Timer then return end
    local now=call(GetTime)
    local clock=readable(now,"number") and now==now and now>=0 and now<math.huge
    if scheduled and scheduled.work==work then
        if not clock then return end
        if not scheduled.at then scheduled.at=now;return end
        if now>=scheduled.at and now-scheduled.at<1.1 then return end
        -- A silently lost accepted timer cannot block a later real item.
        -- The former callback checks its ticket and becomes inert.
        scheduled=nil
    end
    local function arm(fn,needsCancel)
        if type(fn)~="function" then return false end
        local ticket,arming={work=work,at=clock and now or nil},true
        scheduled=ticket
        local ok,result=pcall(fn,.5,function()
            if scheduled~=ticket then return end
            scheduled=nil
            if not arming and pending==work and AT.char==owner and next(work) then refresh() end
        end)
        arming=false
        if scheduled~=ticket then return true end
        if ok and (not issecretvalue or not issecretvalue(result)) and result~=false then
            if not needsCancel then return true end
            local valid,canCancel=pcall(function()return result and type(result.Cancel)=="function" end)
            if valid and canCancel then return true end
        end
        scheduled=nil
        return false
    end
    if not arm(C_Timer.After,false) then arm(C_Timer.NewTimer,true) end
end
refresh=function(reset,wakeItem,realBag,questWake)
    if not button then return end
    if reset or not counts or not enabled() or countsOwner~=AT.char or countsDB~=AT.db then
        if countsOwner~=AT.char then seen,accepted={},{} end
        removedAccepted={}
        countsOwner,countsDB=AT.char,AT.db
        bindingRetry=nil
        counts,pending,offers,acquired,metadataWoken,expected,waitingStatus=enabled() and snapshot() or nil,{},{},{},{},{},{}
        if not enabled() then seen={} end
        if not locked() then hide() end
        return
    end
    local queued={}
    for _,offer in ipairs(offers) do queued[offer.item]=true end
    local totals,starters,blocked,deferred=snapshot(function(item)
        return queued[item] or pending[item] or acquired[item] and (realBag or wakeItem==item or questWake and questWake[item]) or not counts[item] and not seen[item]
    end)
    local now=call(GetTime)
    if not readable(now,"number") or now~=now or now<0 or now>=math.huge then return end
    if not totals then
        -- Preserve the last complete baseline across a partial census.
        -- Existing finite retry receipts may settle, but never renew them.
        for item,expires in pairs(pending) do if now>=expires then pending[item]=nil end end
        -- No authoritative slot census: immediately hide the stale
        -- clickable offer. Keep its queue and one bounded settle window.
        if not locked() then
            for item in pairs(queued)do
                if expected[item] and not acquired[item] then acquired[item]=now+60;pending[item]=now+4 end
            end
            if active or starterShown(true) then hide() end
        end
        if next(pending) then scheduleRetry() end
        return
    end
    local requests={}
    for item in pairs(totals) do
        if not seen[item] and not counts[item] then
            pending[item]=now+4;acquired[item]=now+60
            if not starters[item] and call(C_Item and C_Item.IsItemDataCachedByID,item)==false then
                requests[#requests+1]=item
            end
        end
    end
    for item in pairs(seen) do
        if not totals[item] then seen[item],expected[item],acquired[item],pending[item],metadataWoken[item],waitingStatus[item]=nil,nil,nil,nil,nil,nil end
    end
    counts=totals
    for item,q in pairs(expected) do
        local waiting=waitingStatus[item]
        local changedTitle
        if waiting then
            local title=call(quests.GetTitleForQuestID,q)
            changedTitle=readable(title,"string") and title~="" and title~=waiting.title
            if title~=waiting.title or questWake and questWake[item] and call(C_Item and C_Item.IsItemDataCachedByID,item)~=true then starters[item]=nil end
        end
        if blocked[item] or changedTitle or accepted[q] or call(quests.IsOnQuest,q)==true
            or call(quests.IsQuestFlaggedCompleted,q)==true or call(quests.IsQuestDisabledForSession,q)==true then
            starters[item],expected[item],acquired[item],pending[item],metadataWoken[item],waitingStatus[item]=nil,nil,nil,nil,nil,nil
        elseif queued[item] and not starters[item] and not locked() and not acquired[item] then
            -- Temporary cold after an already validated offer. Hide the
            -- old binding via render; retry only its original quest.
            acquired[item],pending[item]=now+60,now+4
        end
    end
    local found={}
    for item,deadline in pairs(acquired) do
        local entry=starters[item]
        if not totals[item] or now>=deadline or blocked[item] then
            pending[item],acquired[item],metadataWoken[item],expected[item],waitingStatus[item]=nil,nil,nil,nil,nil
            if blocked[item] then seen[item]=true end
            -- A queued stale receipt must not render after expiring.
            if queued[item] then starters[item]=nil end
        elseif entry and (not expected[item] or expected[item]==entry.quest) then
            expected[item]=entry.quest
            if not queued[item] then found[#found+1]=entry end
            seen[item],pending[item],acquired[item],metadataWoken[item],waitingStatus[item]=true,nil,nil,nil,nil
        else
            local waiting=deferred[item]
            if waiting and (not expected[item] or expected[item]==waiting.quest) then
                expected[item]=waiting.quest
                if not waitingStatus[item] then waitingStatus[item]=waiting
                elseif waitingStatus[item].title==waiting.title then waitingStatus[item].missing=waiting.missing end
            end
            if pending[item] and now>=pending[item] then pending[item]=nil end
        end
    end
    table.sort(found,function(a,b)
        return a.bag==b.bag and a.slot<b.slot or a.bag<b.bag
    end)
    for _,entry in ipairs(found) do offers[#offers+1]=entry end
    if next(pending) then scheduleRetry() end
    render(starters)
    -- Request metadata once per newly witnessed cold acquisition; no
    -- movement/use/click and no indefinite polling. State is committed
    -- first because native data events may be synchronous.
    for _,item in ipairs(requests)do
        if acquired[item] then call(C_Item and C_Item.RequestLoadItemDataByID,item) end
    end
end
local function updateAlertEvents()
    if not observer then return end
    local mode=enabled() and "active" or locked() and "settle" or "off"
    eventMode=mode
    for _,event in ipairs(alertEvents) do
        local desired=mode=="active" or mode=="settle" and event=="PLAYER_REGEN_ENABLED" or false
        local getter=observer.IsEventRegistered
        local actual
        if type(getter)=="function" then actual=call(getter,observer,event) end
        if actual==desired or getter==nil and (alertAccepted[event]==true)==desired then
            alertAccepted[event]=desired or nil;alertRetry[event]=nil
        else
            local now=call(GetTime)
            local clock=readable(now,"number") and now==now and now>=0 and now<math.huge
            local retry=alertRetry[event]
            if not retry or retry.want~=desired or clock and (not retry.at or now>=retry.at) then
                local fn=desired and observer.RegisterEvent or observer.UnregisterEvent
                local ok,result=pcall(fn,observer,event)
                if type(getter)=="function" then actual=call(getter,observer,event) end
                if actual==desired or getter==nil and ok and (not issecretvalue or not issecretvalue(result)) and result~=false then
                    alertAccepted[event]=desired or nil;alertRetry[event]=nil
                else alertRetry[event]={want=desired,at=clock and now+.5 or nil} end
            end
        end
    end
end
local pendingStarter,bootstrap
local starterDriverRetry={}
local startupEvents={"PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","BAG_UPDATE_DELAYED","UI_SCALE_CHANGED"}
local function waitForStarter()
    if bootstrap then return end
    bootstrap=CreateFrame("Frame")
    bootstrap:SetScript("OnEvent",function() AT.InitQuestStartItemAlert() end)
    for _,event in ipairs(startupEvents) do bootstrap:RegisterEvent(event) end
end
local function finishStarterBootstrap()
    if not bootstrap then return end
    bootstrap:SetScript("OnEvent",nil)
    for _,event in ipairs(startupEvents) do bootstrap:UnregisterEvent(event) end
    bootstrap=nil
end
function AT.RefreshQuestStartItemAlert()
    -- The global enable toggle also refreshes the independent clam shortcut.
    if AT.RefreshClamButton then AT.RefreshClamButton() end
    if not observer and enabled() and AT.InitQuestStartItemAlert then AT.InitQuestStartItemAlert() end
    if not enabled() then
        if not observer then finishStarterBootstrap() end
        accepted,scheduled,removedAccepted={},nil,{}
    end
    updateAlertEvents()
    refresh()
end
function AT.InitQuestStartItemAlert()
    if observer or not bags or not quests or not UIParent or type(CreateFrame)~="function" then return end
    if not enabled() then finishStarterBootstrap();return end
    if locked() or type(RegisterStateDriver)~="function" then waitForStarter();return end
    if not pendingStarter then
        pendingStarter=CreateFrame("Button",nil,UIParent,"SecureActionButtonTemplate,SecureHandlerStateTemplate")
        pendingStarter:Hide()
        pendingStarter:SetSize(SIZE,SIZE)
        pendingStarter:SetFrameStrata("HIGH")
        pendingStarter:RegisterForClicks("LeftButtonUp","RightButtonUp")
        pendingStarter:SetAttribute("useOnKeyDown",false)
        pendingStarter.icon=pendingStarter:CreateTexture(nil,"ARTWORK")
        pendingStarter.icon:SetPoint("TOPLEFT",2,-2)
        pendingStarter.icon:SetPoint("BOTTOMRIGHT",-2,2)
        pendingStarter.icon:SetTexCoord(.06,.94,.06,.94)
        local rim=pendingStarter:CreateTexture(nil,"BACKGROUND")
        rim:SetAllPoints()
        rim:SetColorTexture(.92,.71,.23,1)
        pendingStarter:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD")
        pendingStarter:SetAttribute("_onstate-startercombat",[[
            if newstate == "locked" then
                self:SetAttribute("type1",nil)
                self:SetAttribute("item1",nil)
                self:Hide()
            end
        ]])
    end
    if not registerDriver(pendingStarter,"startercombat",starterDriverRetry) then waitForStarter();return end
    button,pendingStarter=pendingStarter,nil
    finishStarterBootstrap()
    -- A rejected manual click can leave a verified queued offer behind the
    -- old popup. Recover only the two independently signed native starters.
    local queueWitness={[11446]=4264,[5791]=1100}
    local rejected
    local function sameRecovery(r)
        return r and enabled() and active==nil and starterShown(false)
            and AT.db==r.db and AT.char==r.character and offers==r.queue
            and offers[1]==r.head and offers[2]==r.next
    end
    local function stillRetired(head)
        return call(C_Item and C_Item.GetItemCount,head.item,false,false,false,false)==0
            or call(quests.IsOnQuest,head.quest)==true
            or call(quests.IsQuestFlaggedCompleted,head.quest)==true
    end
    button:SetScript("PreClick",function(_,key)
        rejected=nil
        if locked() then return end
        local offer=active
        if not offer then hide(); return end
        if key=="RightButton" then
            bindingRetry=nil
            expected[offer.item],acquired[offer.item],pending[offer.item],metadataWoken[offer.item],waitingStatus[offer.item]=nil,nil,nil,nil,nil
            table.remove(offers,1)
            hide()
            return
        end
        local _,starters=snapshot(function(item) return item==offer.item end)
        local entry=starters[offer.item]
        if key~="LeftButton" or not starterAction(offer) or not starterWritable()
            or not enabled() or countsOwner~=AT.char or countsDB~=AT.db or expected[offer.item]~=offer.quest
            or not entry or entry.quest~=offer.quest then
            local head,nextOffer=offers[1],offers[2]
            if key=="LeftButton" and enabled() and readable(AT.char,"table")
                and head and nextOffer and head.item==offer.item and head.quest==offer.quest
                and queueWitness[head.item]==head.quest and queueWitness[nextOffer.item]==nextOffer.quest then
                rejected={db=AT.db,character=AT.char,queue=offers,head=head,next=nextOffer}
            end
            hide()
        end
    end)
    button:SetScript("PostClick",function(_,key)
        local r=rejected
        rejected=nil
        if key=="RightButton" and not locked() then refresh();return end
        if key~="LeftButton" or not sameRecovery(r) or call(InCombatLockdown)~=false
            or call(UnitFactionGroup,"player")~="Alliance" or not stillRetired(r.head) then return end
        local _,starters=snapshot(function(item) return item==r.head.item or item==r.next.item end)
        local head,nextOffer=starters[r.head.item],starters[r.next.item]
        if head and head.quest==r.head.quest or not nextOffer or nextOffer.quest~=r.next.quest then return end
        local info=call(bags.GetContainerItemQuestInfo,nextOffer.bag,nextOffer.slot)
        if not currentNativeOffer(info,nextOffer.quest) or itemAt(nextOffer.bag,nextOffer.slot)~=nextOffer.item
            or not sameRecovery(r) or call(InCombatLockdown)~=false then return end
        table.remove(offers,1)
        -- Set up only the next popup. The native action phase of this
        -- click has already passed; another hardware click is required.
        render(starters)
    end)
    button:SetScript("OnEnter",function(self)
        if not active or not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_TOP")
        if not active.link or type(GameTooltip.SetHyperlink)~="function"
            or not pcall(GameTooltip.SetHyperlink,GameTooltip,active.link) then
            GameTooltip:SetText("Quest-starting item")
        end
        GameTooltip:AddLine("Click to open the quest offer. Right-click to dismiss.",1,.85,.52,true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function(self)
        if GameTooltip and call(GameTooltip.IsOwned,GameTooltip,self) then GameTooltip:Hide() end
    end)
    local elapsed=0
    button:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=.12 and not locked() then elapsed=0;position() end
    end)
    observer=CreateFrame("Frame")
    observer:SetScript("OnEvent",function(_,event,initial,reloaded)
        if not enabled() then
            -- Leave the secure button alone in combat. On exit, clear
            -- it once and remove this last event subscription too.
            if event=="PLAYER_REGEN_ENABLED" then AT.RefreshQuestStartItemAlert()
            else updateAlertEvents() end
            return
        end
        local data=event=="ITEM_DATA_LOAD_RESULT" or event=="GET_ITEM_INFO_RECEIVED"
        if data then
            if not positive(initial) or not readable(reloaded,"boolean") or reloaded~=true
                or not acquired[initial] or metadataWoken[initial] or countsOwner~=AT.char or countsDB~=AT.db then return end
            local now=call(GetTime)
            if not readable(now,"number") or now~=now or now<0 or now>=math.huge then return end
            if now>=acquired[initial] then
                acquired[initial],pending[initial],metadataWoken[initial],expected[initial],waitingStatus[initial]=nil,nil,nil,nil,nil
                return
            end
            metadataWoken[initial]=true
            -- One success receipt may arrive before its quest metadata.
            -- Allow one final finite settle window, never an endless poll.
            pending[initial]=math.max(pending[initial] or 0,now+2)
        end
        updateAlertEvents()
        if event=="QUEST_REMOVED" and positive(initial) then
            if countsOwner==AT.char and countsDB==AT.db then
                local held,paid=call(quests.IsOnQuest,initial),call(quests.IsQuestFlaggedCompleted,initial)
                if held==false and paid==false then
                    accepted[initial],removedAccepted[initial]=nil,nil
                elseif accepted[initial] and readable(reloaded,"boolean") and reloaded==false and paid~=true and readable(AT.char,"table") and readable(AT.db,"table") then
                    removedAccepted[initial]=true
                else removedAccepted[initial]=nil end
            end
        elseif event=="QUEST_TURNED_IN" and positive(initial) then
            accepted[initial],removedAccepted[initial]=true,nil
        elseif event=="QUEST_ACCEPTED" then
            local quest=positive(reloaded) and reloaded or initial
            if positive(quest) then accepted[quest],removedAccepted[quest]=true,nil end
        end
        if event=="UI_SCALE_CHANGED" then
            if active and starterShown(true) and starterWritable() then pcall(position) end
            return
        end
        local questWake
        if event=="QUEST_LOG_UPDATE" and countsOwner==AT.char and countsDB==AT.db and next(waitingStatus) then
            local now=call(GetTime)
            if readable(now,"number") and now==now and now>=0 and now<math.huge then
                for item,waiting in pairs(waitingStatus) do
                    local q=waiting.quest
                    if not acquired[item] or now>=acquired[item] or expected[item]~=q then
                        waitingStatus[item],acquired[item],pending[item],metadataWoken[item],expected[item]=nil,nil,nil,nil,nil
                    elseif not pending[item] and not waiting.woken then
                        -- Only re-read the exact bit that was unavailable.
                        -- An unrelated/log storm cannot trigger another bag
                        -- census or a full eligibility read while it is cold.
                        local value=waiting.missing and call(quests[waiting.missing],q)
                        if accepted[q] or value==true then
                            waitingStatus[item],acquired[item],pending[item],metadataWoken[item],expected[item]=nil,nil,nil,nil,nil
                        elseif value==false then
                            local eligible,unknown,missing=nativeEligibility(q)
                            local title=call(quests.GetTitleForQuestID,q)
                            if unknown then waiting.missing=missing end
                            if not eligible and not unknown or readable(title,"string") and title~="" and title~=waiting.title then
                                waitingStatus[item],acquired[item],pending[item],metadataWoken[item],expected[item]=nil,nil,nil,nil,nil
                            elseif eligible and title==waiting.title and call(C_Item and C_Item.IsItemDataCachedByID,item)==true then
                                waiting.woken=true
                                questWake=questWake or {};questWake[item]=true
                            end
                        end
                    end
                end
            end
        end
        if event=="QUEST_LOG_UPDATE" or event=="QUEST_DETAIL" or event=="QUEST_ACCEPTED" or event=="QUEST_REMOVED"
            or event=="QUEST_TURNED_IN" or event=="PLAYER_REGEN_ENABLED" then
            if not next(pending) and #offers==0 and not questWake then return end
        end
        refresh(event=="PLAYER_ENTERING_WORLD" and (initial or reloaded),data and initial or nil,event=="BAG_UPDATE_DELAYED",questWake)
    end)
    updateAlertEvents()
    refresh(true)
end

-- Persistent, manual clam opening shortcut. Only known Forever bag-openable
-- clam item IDs are eligible; neither clam meat nor other containers qualify.
-- Current Forever item witnesses: wowhead.com/forever/item=5523, =5524,
-- =7973, =15874 (each has the native "Right Click to Open" tooltip).
-- Native secure item handler: Gethe/wow-ui-source forever SecureTemplates.lua
-- blob 66f203e31a819f383ea3c6920be8d4f6556848eb, SECURE_ACTIONS.item.
do
    local clamArt={
        [5523]="Interface\\Icons\\INV_Misc_Shell_01",
        [5524]="Interface\\Icons\\INV_Misc_Shell_02",
        [7973]="Interface\\Icons\\INV_Misc_Shell_03",
        [15874]="Interface\\Icons\\INV_Misc_Shell_03",
    }
    local CLAM_SIZE=60
    local clam,observer,shown,lootOpen,pendingClam,createClam
    local clamEventsAccepted,clamEventsRetry={},{}
    local clamEvents={"BAG_UPDATE_DELAYED","ITEM_LOCK_CHANGED","PLAYER_REGEN_ENABLED",
        "PLAYER_ENTERING_WORLD","UI_SCALE_CHANGED","CURSOR_CHANGED","LOOT_OPENED","LOOT_CLOSED",
        "MERCHANT_SHOW","MERCHANT_CLOSED","BANKFRAME_OPENED","BANKFRAME_CLOSED",
        "GUILDBANKFRAME_OPENED","GUILDBANKFRAME_CLOSED","TRADE_SHOW","TRADE_CLOSED",
        "MAIL_SHOW","MAIL_CLOSED","AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED"}
    local clamCleanup={PLAYER_REGEN_ENABLED=true,PLAYER_ENTERING_WORLD=true,BAG_UPDATE_DELAYED=true}
    local cleanupPending=false
    local clamDriverRetry={}
    local function active() return AT.db and AT.db.enabled==true end
    local function safeCombat() return call(InCombatLockdown)==false end
    local function bagCount()
        local n=positive(NUM_TOTAL_EQUIPPED_BAG_SLOTS) and NUM_TOTAL_EQUIPPED_BAG_SLOTS
            or positive(NUM_BAG_SLOTS) and NUM_BAG_SLOTS or 4
        return math.min(5,n) -- backpack and carried bags only, never bank storage
    end
    local function sameBagSource(reader,slots)
        return readable(bags,"table") and readable(C_Container,"table") and rawequal(bags,C_Container)
            and readable(reader,"function") and readable(slots,"function")
            and rawequal(bags.GetContainerItemInfo,reader) and rawequal(bags.GetContainerNumSlots,slots)
    end
    local function snapshotClams(wanted)
        local reader,slots=bags and bags.GetContainerItemInfo,bags and bags.GetContainerNumSlots
        if not sameBagSource(reader,slots) then return end
        local total,first,usable,matching=0
        for bag=0,bagCount() do
            local n=call(slots,bag)
            if not readable(n,"number") or n~=n or n<0 or n>100 or n%1~=0 then return end
            for slot=1,n do
                local ok,info=pcall(reader,bag,slot)
                if not ok or issecretvalue and issecretvalue(info) then return end
                if info==nil and type(bags.HasContainerItem)=="function" then
                    local occupied=call(bags.HasContainerItem,bag,slot)
                    if occupied~=false then return end
                elseif info~=nil and not readable(info,"table") then return end
                local id=field(info,"itemID")
                local count=field(info,"stackCount")
                if info~=nil and not positive(id) then return end
                if positive(id) and clamArt[id] and not positive(count) then return end
                if positive(id) and clamArt[id] and positive(count) then
                    total=total+count
                    local row={id=id,bag=bag,slot=slot,icon=field(info,"iconFileID"),link=field(info,"hyperlink")}
                    first=first or row
                    if field(info,"isLocked")==false then
                        usable=usable or row
                        if id==wanted then matching=matching or row end
                    end
                end
            end
        end
        if not sameBagSource(reader,slots) then return end
        return total,usable or first,usable~=nil,matching,reader,slots
    end
    local function blockedInteraction()
        if lootOpen then return true end
        -- Do not hand a bag-slot use action to merchant, mail, bank, trade
        -- or other item-interaction modes which can redirect ordinary clicks.
        for _,frame in ipairs({"MerchantFrame","BankFrame","GuildBankFrame","TradeFrame",
            "MailFrame","OpenMailFrame","AuctionHouseFrame","AuctionFrame","LootFrame",
            "ItemSocketingFrame","ItemUpgradeFrame","ScrappingMachineFrame"}) do
            local f=_G[frame]
            if issecretvalue and issecretvalue(f) then return true end
            if f then
                -- A loaded interaction surface must positively report that
                -- it is hidden. An opaque, errored, or not-yet-ready frame
                -- cannot establish that a normal bag use is safe.
                local ok,readShown=pcall(function()return f.IsShown end)
                if not ok or not readable(readShown,"function") or call(readShown,f)~=false then return true end
            end
        end
        if not readable(GetCursorInfo,"function") then return true end
        local ok,kind=pcall(GetCursorInfo)
        if not ok or issecretvalue and issecretvalue(kind) or kind~=nil then return true end
        return false
    end
    local function clearAction()
        clam:SetAttribute("type1",nil)
        clam:SetAttribute("item1",nil)
    end
    local function clamRetired()
        if not clam then return true end
        if call(clam.IsShown,clam)~=false or type(clam.GetAttribute)~="function" then return false end
        local ok,a=pcall(clam.GetAttribute,clam,"type1")
        local ok2,b=pcall(clam.GetAttribute,clam,"item1")
        return ok and ok2 and (not issecretvalue or not issecretvalue(a) and not issecretvalue(b))
            and a==nil and b==nil
    end
    local function hideClam()
        shown=nil
        if not safeCombat() then cleanupPending=not clamRetired();return end
        if not clamRetired() then
            pcall(clearAction)
            if call(clam.IsShown,clam)~=false then pcall(clam.Hide,clam) end
        end
        cleanupPending=not clamRetired()
        if GameTooltip and call(GameTooltip.IsOwned,GameTooltip,clam) then GameTooltip:Hide() end
    end
    local function syncClamEvents()
        if not observer then return end
        local wanted=active()
        cleanupPending=not wanted and clam~=nil and not clamRetired()
        for _,event in ipairs(clamEvents) do
            local desired=wanted or cleanupPending and clamCleanup[event]==true
                or lootOpen==true and (event=="LOOT_CLOSED" or event=="PLAYER_ENTERING_WORLD") or false
            local getter=observer.IsEventRegistered
            local actual
            if type(getter)=="function" then actual=call(getter,observer,event) end
            if actual==desired or getter==nil and (clamEventsAccepted[event]==true)==desired then
                clamEventsAccepted[event]=desired or nil;clamEventsRetry[event]=nil
            else
                local now=call(GetTime)
                local clock=readable(now,"number") and now==now and now>=0 and now<math.huge
                local retry=clamEventsRetry[event]
                if not retry or retry.want~=desired or clock and (not retry.at or now>=retry.at) then
                    local fn=desired and observer.RegisterEvent or observer.UnregisterEvent
                    local ok,result=pcall(fn,observer,event)
                    if type(getter)=="function" then actual=call(getter,observer,event) end
                    if actual==desired or getter==nil and ok and (not issecretvalue or not issecretvalue(result)) and result~=false then
                        clamEventsAccepted[event]=desired or nil;clamEventsRetry[event]=nil
                    else clamEventsRetry[event]={want=desired,at=clock and now+.5 or nil} end
                end
            end
        end
    end
    local function positionClam()
        if not clam or not safeCombat() then return end
        local w,h=call(UIParent.GetWidth,UIParent),call(UIParent.GetHeight,UIParent)
        if not readable(w,"number") or not readable(h,"number") or w<CLAM_SIZE or h<CLAM_SIZE
            or w>=math.huge or h>=math.huge or w~=w or h~=h then return end
        local ok,x,y=pcall(playerPlatePoint)
        if not ok or not readable(x,"number") or not readable(y,"number") or x~=x or y~=y
            or x<0 or x>w or y<0 or y>h then
            x,y=w/2,h*.62
        end
        -- Preserve the existing quest-starting item alert when both are present.
        if button and call(button.IsShown,button)==true then
            -- Use the same clamped center as the larger starter popup.
            x=math.max(SIZE/2,math.min(w-SIZE/2,x))
            x=x+CLAM_SIZE/2+SIZE/2+6
            if x>w-CLAM_SIZE/2 then x=x-CLAM_SIZE-SIZE-12 end
        end
        x,y=math.max(CLAM_SIZE/2,math.min(w-CLAM_SIZE/2,x)),
            math.max(0,math.min(h-CLAM_SIZE,y))
        if sameOwnPoint(clam,x,y) then return end
        clam:ClearAllPoints()
        clam:SetPoint("BOTTOM",UIParent,"BOTTOMLEFT",x,y)
    end
    local function setClamAction(entry)
        -- SecureCmdItemParse supports the exact carried bag and slot. Revalidate
        -- that location immediately before the one native hardware-click action.
        clam:SetAttribute("item1",entry.bag.." "..entry.slot)
        clam:SetAttribute("type1","item")
    end
    local function refreshClam()
        if not clam or not safeCombat() then return end
        if not active() then hideClam();return end
        local total,row,usable,_,reader,slots=snapshotClams()
        if total==nil then
            clearAction()
            if shown then
                shown.ready,shown.unknown=false,true
                clam.icon:SetDesaturated(true)
                clam.count:SetText("?")
                clam:Show()
            end
            return
        end
        if not row or total==0 then hideClam();return end
        local icon=row.icon
        if not positive(icon) and not (readable(icon,"string") and icon~="") then
            icon=C_Item and call(C_Item.GetItemIconByID,row.id)
        end
        if not positive(icon) and not (readable(icon,"string") and icon~="") then icon=clamArt[row.id] end
        local ready=usable and not blockedInteraction() and sameBagSource(reader,slots)
        shown=row
        shown.total,shown.ready=total,ready
        clam.icon:SetTexture(icon)
        clam.icon:SetDesaturated(not ready)
        clam.count:SetText(tostring(total))
        if ready then setClamAction(row) else clearAction() end
        positionClam()
        clam:Show()
    end
    function AT.RefreshClamButton()
        if observer and not clam and active() and safeCombat() then
            local total,row=snapshotClams()
            if positive(total) and row then createClam() end
        end
        if clam then
            if active() then refreshClam()
            else hideClam() end
        end
        syncClamEvents()
    end
    createClam=function()
        if clam or not active() or not safeCombat() or type(RegisterStateDriver)~="function" then return end
        if not pendingClam then
            pendingClam=CreateFrame("Button",nil,UIParent,"SecureActionButtonTemplate,SecureHandlerStateTemplate")
            pendingClam:Hide()
            pendingClam:SetSize(CLAM_SIZE,CLAM_SIZE)
            pendingClam:SetFrameStrata("HIGH")
            pendingClam:RegisterForClicks("LeftButtonUp")
            pendingClam:SetAttribute("useOnKeyDown",false)
            local rim=pendingClam:CreateTexture(nil,"BACKGROUND")
            rim:SetAllPoints()
            rim:SetColorTexture(.92,.71,.23,1)
            pendingClam.icon=pendingClam:CreateTexture(nil,"ARTWORK")
            pendingClam.icon:SetPoint("TOPLEFT",3,-3)
            pendingClam.icon:SetPoint("BOTTOMRIGHT",-3,3)
            pendingClam.icon:SetTexCoord(.06,.94,.06,.94)
            pendingClam.count=pendingClam:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
            pendingClam.count:SetPoint("BOTTOMRIGHT",-4,4)
            pendingClam.count:SetTextColor(1,1,1)
            pendingClam.count:SetShadowColor(0,0,0,1)
            pendingClam.count:SetShadowOffset(1,-1)
            pendingClam:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD")
            pendingClam:SetAttribute("_onstate-clamcombat",[[
                if newstate == "locked" then
                    self:SetAttribute("type1",nil)
                    self:SetAttribute("item1",nil)
                    self:Hide()
                end
            ]])
        end
        if not registerDriver(pendingClam,"clamcombat",clamDriverRetry) then return end
        clam,pendingClam=pendingClam,nil
        clam:SetScript("PreClick",function(_,key)
            if not safeCombat() then return end
            -- Never open a different item than the icon the player clicked.
            local id=shown and shown.id
            if key~="LeftButton" or not active() or not id or blockedInteraction() then clearAction();return end
            local _,_,_,row,reader,slots=snapshotClams(id)
            if not row or not sameBagSource(reader,slots) then clearAction();return end
            local exact=call(reader,row.bag,row.slot)
            if field(exact,"itemID")~=id or not positive(field(exact,"stackCount"))
                or field(exact,"isLocked")~=false or blockedInteraction() or not sameBagSource(reader,slots)
                then clearAction();return end
            setClamAction(row)
        end)
        clam:SetScript("PostClick",function()
            -- Only repaint; never use a second item or call Click ourselves.
            refreshClam()
        end)
        clam:SetScript("OnEnter",function(self)
            if not shown or not GameTooltip then return end
            GameTooltip:SetOwner(self,"ANCHOR_TOP")
            if not (readable(shown.link,"string") and type(GameTooltip.SetHyperlink)=="function"
                and pcall(GameTooltip.SetHyperlink,GameTooltip,shown.link)) then
                GameTooltip:SetText("Openable clam")
            end
            GameTooltip:AddLine(shown.unknown and "Bag count temporarily unavailable." or shown.total.." clams in your bags",1,.85,.52,true)
            GameTooltip:AddLine(shown.ready and "Left-click to open one clam."
                or "Clam opening unavailable while items are locked or another item interaction is open.",1,.85,.52,true)
            GameTooltip:Show()
        end)
        clam:SetScript("OnLeave",function(self)
            if GameTooltip and call(GameTooltip.IsOwned,GameTooltip,self) then GameTooltip:Hide() end
        end)
        local elapsed=0
        clam:SetScript("OnUpdate",function(_,dt)
            elapsed=elapsed+dt
            if elapsed>=.15 and safeCombat() then elapsed=0;positionClam() end
        end)
        clam:Hide()
    end
    function AT.InitClamButton()
        if observer or not bags or not UIParent or type(CreateFrame)~="function" then return end
        observer=CreateFrame("Frame")
        observer:SetScript("OnEvent",function(_,event)
            if event=="LOOT_OPENED" then lootOpen=true
            elseif event=="LOOT_CLOSED" or event=="PLAYER_ENTERING_WORLD" then lootOpen=false end
            if not active() then AT.RefreshClamButton();return end
            if event=="UI_SCALE_CHANGED" then
                if shown then positionClam() end
                syncClamEvents();return
            end
            AT.RefreshClamButton()
        end)
        AT.RefreshClamButton()
    end
end
