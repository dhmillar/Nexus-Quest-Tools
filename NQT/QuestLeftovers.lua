local _,AT=...
local function clean(v) return not issecretvalue or not issecretvalue(v) end
local function isa(v,t) return clean(v) and type(v)==t end
local function id(v) return isa(v,"number") and v>0 and v%1==0 end
local function field(v,k)
    if not isa(v,"table") then return end
    local a=v[k]; if clean(a) then return a end
end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f=pcall(fn,...)
    if ok then return a,b,c,d,e,f end
end
local pending, active, completeLog, scanned={}, {}, false, false
local scanOwner
local badgeObserverCurrent
local visibleButtons, layoutHooks=setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"})
local badgeLayout=setmetatable({},{__mode="k"})
local painted=setmetatable({},{__mode="k"})
local turninLimit=250
local function enabled()
    return AT.db and AT.db.enabled~=false and AT.db.questLeftoverMarks==true and isa(AT.char,"table")
end
local function add(set,v) if id(v) then set[v]=true end end
local function nativeObjectiveIDs(qid,set)
    local objectives=call(C_QuestLog and C_QuestLog.GetQuestObjectives,qid)
    -- The client may return an empty table before objective details arrive.
    -- It cannot prove a held quest has no undisclosed use for a carried item.
    if not isa(objectives,"table") or next(objectives)==nil then return false end
    local known=true
    for _,o in pairs(objectives) do
        if not isa(o,"table") or not isa(field(o,"type"),"string") then known=false end
        if field(o,"type")=="item" then
            local explicit=field(o,"itemID") or field(o,"itemId")
            add(set,explicit)
            local linkedItem=false
            local label=field(o,"text")
            if isa(label,"string") then
                for linked in label:gmatch("|Hitem:(%d+)") do add(set,tonumber(linked)); linkedItem=true end
            end
            if not id(explicit) and not linkedItem then known=false end
        end
    end
    return known
end
local function eachCustomBagButton(fn)
    local q=_G.EnhanceQoL
    local bags=q and q.Bags
    local states=bags and bags.variables and bags.variables.state
    local grid=states and states.itemButtonsByBag
    if type(grid)~="table" then return end
    for bag=0,(NUM_BAG_SLOTS or 4) do
        if type(grid[bag])=="table" then
            for slot,button in pairs(grid[bag]) do
                -- Match EnhanceQoL's owned button to its real carried bag.
                if id(slot) and button and call(button.GetBagID,button)==bag and call(button.GetID,button)==slot then fn(button) end
            end
        end
    end
end
local function objectiveIDs(qid,index)
    local set={}
    local special=call(GetQuestLogSpecialItemInfo,index)
    if isa(special,"string") then add(set,tonumber(special:match("|Hitem:(%d+)"))) end
    local known=nativeObjectiveIDs(qid,set)
    local facts=AT.ForeverQuestFacts and AT.ForeverQuestFacts[qid]
    for i=3,#(facts or {}) do add(set,facts[i][1]) end
    return set,known==true
end
local function scan()
    active,completeLog,scanned={},false,false
    if not enabled() or not C_QuestLog then pending={};scanOwner=nil;return end
    if not rawequal(scanOwner,AT.char) then pending={};scanOwner=AT.char end
    local shown,total=call(C_QuestLog.GetNumQuestLogEntries)
    if not isa(shown,"number") or shown<0 or shown>1000 or shown%1~=0
        or not isa(total,"number") or total<0 or total>1000 or total%1~=0 then return end
    local count,covered=0,true
    local observed={}
    for i=1,shown do
        local row=call(C_QuestLog.GetInfo,i)
        local header=field(row,"isHeader")
        local qid=field(row,"questID")
        -- An unreadable header/quest classification is not full
        -- character quest-log coverage for a ledger-only item.
        if not isa(row,"table") or not isa(header,"boolean") or header==false and not id(qid) then covered=false end
        if id(qid) and header==false then
            count=count+1
            local items,known=objectiveIDs(qid,i)
            if observed[qid] or not known then covered=false end
            observed[qid]=items
            for item in pairs(items) do active[item]=true end
        end
    end
    -- Count mismatch includes collapsed/hidden quests. Never expand, guess,
    -- or use a partial log to tell a player an item can be discarded.
    completeLog=count==total and covered
    scanned=true
    local timestamp=call(GetTime)
    if isa(timestamp,"number") then
        for qid,entry in pairs(pending) do
            if not observed[qid] and timestamp-entry.time<=10 then observed[qid]=entry end
        end
        for qid,items in pairs(observed) do
            if not items.time then observed[qid]={items=items,time=timestamp} end
        end
        pending=observed
    else pending={} end
end
local function releasedQuest(item)
    local saved=AT.char and AT.char.leftoverQuestReleases
    return isa(saved,"table") and saved[item] or nil
end

local function remember(qid,removed)
    if not enabled() or not id(qid) then return end
    local entry=rawequal(scanOwner,AT.char) and pending[qid]
    local items={}
    for item in pairs(entry and entry.items or {}) do items[item]=true end
    local facts=AT.ForeverQuestFacts and AT.ForeverQuestFacts[qid]
    for i=3,#(facts or {}) do items[facts[i][1]]=true end
    if not next(items) then return end
    if removed then
        if not isa(AT.char.leftoverQuestReleases,"table") then AT.char.leftoverQuestReleases={} end
        local saved=AT.char.leftoverQuestReleases
        for item in pairs(items) do
            if saved[item] or (saved.count or 0)<turninLimit then
                if not saved[item] then saved.count=(saved.count or 0)+1 end
                saved[item]=qid
            end
        end
        return
    end
    if not isa(AT.char.leftoverQuestTurnins,"table") then AT.char.leftoverQuestTurnins={} end
    local ledger=AT.char.leftoverQuestTurnins
    for item in pairs(items) do
        if not ledger[item] and (ledger.count or 0)<turninLimit then
            ledger[item]=qid;ledger.count=(ledger.count or 0)+1
        end
    end
end
local function inactiveBagQuestInfo(bag,slot)
    local info=call(C_Container.GetContainerItemQuestInfo,bag,slot)
    if not isa(info,"table") then return false end
    local starter=info.questID
    return clean(starter) and (starter==nil or starter==0) and field(info,"isActive")==false
end
function AT.GetLeftoverQuestBagHint(bag,slot)
    if not enabled() or not scanned or not rawequal(scanOwner,AT.char) or not C_Container or not C_QuestLog or not C_Item
        or not isa(bag,"number") or bag<0 or bag>(NUM_BAG_SLOTS or 4) or bag%1~=0 or not id(slot) then return end
    local item=call(C_Container.GetContainerItemID,bag,slot)
    if not id(item) or active[item] or item==3898
        or AT.ForeverProtectedQuestItems and AT.ForeverProtectedQuestItems[item] then return end
    if not inactiveBagQuestInfo(bag,slot) then return end
    local ledger=AT.char.leftoverQuestTurnins
    local quest=isa(ledger,"table") and ledger[item]
    local direct=AT.GetForeverObjectiveQuests and AT.GetForeverObjectiveQuests(item)
    local removed=releasedQuest(item)
    local review
    -- Some Forever clients do not report repeatability for a removed quest.
    -- A positive removal record can still support amber review, never trash.
    if id(removed) and call(C_QuestLog.IsOnQuest,removed)==false
        and call(C_QuestLog.IsQuestFlaggedCompleted,removed)==false then
        local repeatable=call(C_QuestLog.IsRepeatableQuest,removed)
        if clean(repeatable) and repeatable~=true then review=removed end
    end
    for qid in pairs(direct or {}) do
        local on=call(C_QuestLog.IsOnQuest,qid)
        local repeatable=call(C_QuestLog.IsRepeatableQuest,qid)
        local done=call(C_QuestLog.IsQuestFlaggedCompleted,qid)
        local replayable=call(C_QuestLog.IsQuestReplayable,qid)
        if not clean(on) or on~=false or not clean(repeatable) or not clean(done)
            or repeatable~=false and not (review==qid and repeatable==nil)
            or not clean(replayable) or replayable==true then return end
        if done==true then
            if not id(quest) or qid<quest then quest=qid end
        elseif done~=false or review~=qid then return end
    end
    -- A partial log requires an exact known objective or explicit quest removal.
    if not completeLog and not review and not (direct and next(direct)) then return end
    local reviewOnly=id(review)
    if reviewOnly then quest=review end
    if not id(quest) then return end
    local done=call(C_QuestLog.IsQuestFlaggedCompleted,quest)
    local isOn=call(C_QuestLog.IsOnQuest,quest)
    local repeatable=call(C_QuestLog.IsRepeatableQuest,quest)
    local replayable=call(C_QuestLog.IsQuestReplayable,quest)
    if not clean(done) or (reviewOnly and done~=false or not reviewOnly and done~=true)
        or not clean(isOn) or isOn~=false or not clean(repeatable)
        or repeatable~=false and not (reviewOnly and repeatable==nil)
        or not clean(replayable) or replayable==true then return end
    local reported,_,_,_,_,class=call(C_Item.GetItemInfoInstant,item)
    local questClass=Enum and Enum.ItemClass and Enum.ItemClass.Questitem or 12
    if not id(reported) or reported~=item or not clean(class) or class~=questClass then return end
    -- Native data can settle or the bag position can change across these
    -- reads. Rebind the same item and its inactive status before showing
    -- any discard-related marker or hint; never transfer it to a new slot.
    local current=call(C_Container.GetContainerItemID,bag,slot)
    if not id(current) or current~=item or not inactiveBagQuestInfo(bag,slot) then return end
    current=call(C_Container.GetContainerItemID,bag,slot)
    if not id(current) or current~=item or not enabled() or not scanned
        or not rawequal(scanOwner,AT.char) or active[item]
        or not badgeObserverCurrent or not badgeObserverCurrent() then return end
    return quest,item,reviewOnly and "review" or "turned-in"
end
-- Verified item relationship only. Do not feed this into the trash classifier:
-- a provided quest item is not evidence that every later use is known.
local verifiedQuestRefs={
    [5505]={[1023]="Raene's Cleansing"},
    -- Independently checked factual item requirements; see README.
    [723]={[22]="Goretusk Liver Pie"},
    [730]={[38]="Westfall Stew"},
}
local bagQuestLinks
local questItemBackdrops=setmetatable({},{__mode="k"})
local function showQuestItemBackdrop(tip)
    local texture=questItemBackdrops[tip]
    if not texture and type(tip.CreateTexture)=="function" and type(tip.HookScript)=="function" then
        local function hide()
            if texture then texture:Hide() end
        end
        local clears=pcall(tip.HookScript,tip,"OnTooltipCleared",hide)
        local closes=pcall(tip.HookScript,tip,"OnHide",hide)
        if clears and closes then
            texture=tip:CreateTexture(nil,"BACKGROUND",nil,-7)
            texture:SetPoint("TOPLEFT",tip,"TOPLEFT",3,-3)
            texture:SetPoint("BOTTOMRIGHT",tip,"BOTTOMRIGHT",-3,3)
            texture:SetColorTexture(.035,.027,.022,.98)
            questItemBackdrops[tip]=texture
        end
    end
    if texture then texture:Show() end
end

-- Positive purpose records only. No record asserts that an item has no
-- other possible use. Exact quest/item IDs correspond to the bundled
-- Forever facts, rewards and Level Guide data (Efficient Games, CC BY 4.0).
-- Current Forever item/spell and quest pages corroborate these purposes:
-- https://www.wowhead.com/forever/item=9241/sacred-mallet
-- https://www.wowhead.com/forever/spell=11435/create-mallet-of-zulfarrak
-- https://www.wowhead.com/forever/quest=2843/gnomer-gooooone
-- https://www.wowhead.com/forever/quest=78143/secrets-of-the-dreamers
-- https://www.wowhead.com/forever/item=270312/translated-tale-of-ilalai
-- https://www.wowhead.com/forever/item=272124/translated-tale-of-ilalai
local purposes={
    [11107]={qid=3845,role=2,text="Contains the items needed for It's a Secret to Everybody."},
    [209846]={qid=78143,role=3,text="Library book turned in for Secrets of the Dreamers."},
    [9241]={qid=2770,text="Used at the altar atop Jintha'Alor to make the Mallet of Zul'Farrak.",functional=true,mallet=true},
    [9240]={qid=2770,text="Rings the gong at the sacred pool in Zul'Farrak.",functional=true},
    [9173]={qid=2843,role=1,text="Keep for teleport access to Gnomeregan from Booty Bay.",functional=true},
    -- Current Forever item IDs and their shipped reward relationships.
    [17191]={qid=7046,role=1,text="Opens the portal at Earth Song Falls in Maraudon.",functional=true},
    [13544]={qid=5384,role=1,text="See the spirits of Caer Darrow and use its healing effect.",functional=true},
    [11000]={qid=3802,role=1,text="Opens doors and shortcuts in Blackrock Depths.",functional=true},
    [12344]={qid=4743,role=1,text="Useful for Upper Blackrock Spire access and its resistance bonuses.",functional=true},
    [270312]={qid=96078,role=1,text="Lore reward from A Tale Spun Around the Fire.",loreVendor="Kin'weelay",faction="Horde"},
    [270313]={qid=96078,role=1,text="Lore reward from A Tale Spun Around the Fire.",loreVendor="Kin'weelay",faction="Horde"},
    [272124]={qid=95799,role=1,text="Lore reward from Findings for the Explorer's League.",loreVendor="Loremaster Dibbs",faction="Alliance"},
}
-- Only authoritative positive evidence covering all remaining uses may
-- populate this table. Completed quests or missing spell data never suffice.
local confirmedNoRemainingUse={}
local function questStatus(qid)
    local on=call(C_QuestLog and C_QuestLog.IsOnQuest,qid)
    local done=call(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted,qid)
    if not isa(on,"boolean") then return "Status unavailable","unknown" end
    if on then return "In your quest log","active" end
    if clean(done) and done==true then return "Turned in","done" end
    if clean(done) and done==false then return "Not in your quest log","future" end
    return "Status unavailable","unknown"
end
local function tooltipTitle(qid,item)
    local title=call(C_QuestLog and C_QuestLog.GetTitleForQuestID,qid)
    if isa(title,"string") and title~="" then return title end
    local record=AT.ForeverLevelGuideEquipmentRewards and AT.ForeverLevelGuideEquipmentRewards[qid]
    if isa(record,"table") and isa(record[2],"string") and record[2]~="" then return record[2] end
    local english=call(GetLocale)
    local knownTitle=item==3248 and qid==252 and (english=="enUS" or english=="enGB") and "Translation to Ello"
    return verifiedQuestRefs[item] and verifiedQuestRefs[item][qid] or knownTitle or ("Quest #"..qid)
end
local function selectedRef(selected,qid)
    return selected==qid or isa(selected,"table") and selected[qid]==true
end
local function sameBagItem(bag,slot,item)
    local current=call(C_Container and C_Container.GetContainerItemID,bag,slot)
    return id(current) and current==item
end
-- Optional lore advice is deliberately separate from discard, bag-mark and
-- gesture eligibility. The three named vendors provide replacement copies;
-- a missing native receipt or unrelated objective must remain amber.
local function loreCanBeReplaced(bag,slot,item,purpose,info,rows,origins,direct)
    if not purpose or not purpose.loreVendor or #rows~=1 or rows[1].qid~=purpose.qid or rows[1].state~="done"
        or call(UnitFactionGroup,"player")~=purpose.faction or field(info,"isQuestItem")~=false
        or field(info,"isActive")~=false then return false end
    if not isa(info,"table") or not clean(info.questID) or id(info.questID) then return false end
    if not isa(origins,"table") or origins[purpose.qid]~=1 then return false end
    for qid in pairs(origins) do if qid~=purpose.qid then return false end end
    if direct~=nil and (not isa(direct,"table") or next(direct)~=nil) then return false end
    if not C_Item or type(C_Item.GetItemInfoInstant)~="function" or type(AT.GetForeverObjectiveQuests)~="function" then return false end
    local ok,reported,_,_,_,_,class,subclass=pcall(C_Item.GetItemInfoInstant,item)
    if not ok or not id(reported) or reported~=item or not clean(class) or not clean(subclass) or class~=15 or subclass~=0 then return false end
    local spellFn=C_Item and C_Item.GetItemSpell or GetItemSpell
    if type(spellFn)~="function" then return false end
    local spellOK,spell,spellID=pcall(spellFn,item)
    if not spellOK or not clean(spell) or not clean(spellID) or spell~=nil or spellID~=nil then return false end
    -- Read an ordinary complete quest-log census for this rare tooltip only.
    local shown,total=call(C_QuestLog.GetNumQuestLogEntries)
    if not isa(shown,"number") or shown<0 or shown>1000 or shown%1~=0
        or not isa(total,"number") or total<0 or total>1000 or total%1~=0 then return false end
    local count,seen=0,{}
    for i=1,shown do
        local row=call(C_QuestLog.GetInfo,i);local header=field(row,"isHeader")
        if not isa(header,"boolean") then return false end
        if not header then
            local qid=field(row,"questID")
            if not id(qid) or seen[qid] then return false end
            seen[qid]=true;count=count+1
            if qid==purpose.qid then return false end
            local items,known=objectiveIDs(qid,i)
            if not known or items[item] then return false end
            if type(GetQuestLogSpecialItemInfo)~="function" then return false end
            local specialOK,special=pcall(GetQuestLogSpecialItemInfo,i)
            if not specialOK or not clean(special) or special~=nil and not isa(special,"string") then return false end
            if isa(special,"string") and tonumber(special:match("|Hitem:(%d+)"))==item then return false end
        end
    end
    local current=call(C_Container.GetContainerItemQuestInfo,bag,slot)
    return count==total and sameBagItem(bag,slot,item) and field(current,"isQuestItem")==false
        and field(current,"isActive")==false and isa(current,"table") and clean(current.questID) and not id(current.questID)
end
local function recommendation(bag,slot)
    if not C_Container or not C_QuestLog then return end
    local item=call(C_Container.GetContainerItemID,bag,slot)
    if not id(item) then return end
    local info=call(C_Container.GetContainerItemQuestInfo,bag,slot)
    local purpose=purposes[item]
    local questItem=field(info,"isQuestItem")==true
    local reported,_,_,_,_,class=call(C_Item and C_Item.GetItemInfoInstant,item)
    local sameClass=id(reported) and reported==item and clean(class) and class==(Enum and Enum.ItemClass and Enum.ItemClass.Questitem or 12)
    local oldQuest,oldItem,category=AT.GetLeftoverQuestBagHint(bag,slot)
    local writ=call(AT.IsCompletedWritItem,item)
    if oldItem~=item or not clean(writ) or writ==true then oldQuest,category=nil,nil end
    local selected,refs,linkedItem
    if bagQuestLinks then selected,refs,linkedItem=bagQuestLinks(bag,slot) end
    if linkedItem and linkedItem~=item then return end
    -- Only copy/augment tooltip evidence. The gesture/mark classifiers are
    -- intentionally left untouched, including reward-only link behavior.
    local links={}
    for qid in pairs(refs or {}) do if id(qid) then links[qid]=true end end
    if id(oldQuest) then links[oldQuest]=true end
    if purpose then links[purpose.qid]=true end
    local starter=field(info,"questID")
    if id(starter) and (questItem or isa(field(info,"isActive"),"boolean")) then links[starter]=true end
    if not (questItem or sameClass or purpose or next(links)) then return end
    local direct=AT.GetForeverObjectiveQuests and AT.GetForeverObjectiveQuests(item)
    local origins=AT.ForeverQuestItemOrigins and AT.ForeverQuestItemOrigins[item]
    local rows,active,unfinished,unknown={ },false,false,false
    for qid in pairs(links) do
        local role=origins and origins[qid]
        if purpose and qid==purpose.qid and purpose.role then role=purpose.role end
        local required=direct and direct[qid]==true or role==3
        local label,state=questStatus(qid)
        if state=="active" and (required or role==2 or selectedRef(selected,qid) and role~=1 or
                field(info,"isActive")==true and starter==qid) then
            active=true
        elseif state=="future" and role~=1 then unfinished=true
        elseif state=="unknown" then unknown=true end
        local relation=required and "Required for " or role==1 and "Reward from " or role==2 and "Provided by "
            or id(starter) and starter==qid and field(info,"isActive")==false and "Starts " or "Quest: "
        rows[#rows+1]={qid=qid,state=state,text=relation..tooltipTitle(qid,item).." (#"..qid.."): "..label}
    end
    local priority={active=1,future=2,unknown=3,done=4}
    table.sort(rows,function(a,b)
        if priority[a.state]~=priority[b.state] then return priority[a.state]<priority[b.state] end
        return a.qid<b.qid
    end)
    local spell,spellID=call(C_Item and C_Item.GetItemSpell or GetItemSpell,item)
    local hasUse=isa(spell,"string") and spell~="" and id(spellID)
    local finishedMallet=purpose and purpose.mallet and call(AT.GetGahzrillaMalletStage)=="finished"
    local state,reason="Maybe","Keep until its remaining use is known."
    if active or field(info,"isActive")==true then
        state,reason="Yep!","Keep: you have an active use for this item."
    elseif purpose and purpose.functional and not finishedMallet then
        state,reason="Yep!","Keep: remains useful even after the quest is turned in."
    elseif finishedMallet then
        reason="You already carry the finished mallet; keep this precursor only if you want a spare."
    elseif unfinished then
        reason="Keep for a possible future quest or if you plan to accept it again."
    elseif hasUse then
        state,reason="Yep!","Keep: the item has an on-use effect."
    elseif not unknown and not unfinished and not active and loreCanBeReplaced(bag,slot,item,purpose,info,rows,origins,direct) then
        state,reason="Nope!","Optional lore copy. Can be replaced from "..purpose.loreVendor.."; keep if you want the lore."
    elseif confirmedNoRemainingUse[item] and not unknown and not unfinished and not active
        and field(info,"isActive")==false and id(reported) and reported==item and sameClass
        and not (AT.ForeverProtectedQuestItems and AT.ForeverProtectedQuestItems[item])
        and not id(starter) and #rows>0 then
        state,reason="Nope!",confirmedNoRemainingUse[item]
    elseif category=="review" then
        reason="Quest was removed. Keep this item if you plan to accept it again."
    elseif category=="turned-in" or #rows>0 and not unknown then
        reason="No remaining quest use confirmed; a future quest may still need it."
    end
    if purpose and purpose.loreVendor and state=="Maybe" and not unknown then
        reason="Lore reward; no remaining quest use confirmed. Keep if you want the lore."
    end
    if not sameBagItem(bag,slot,item) then return end
    return item,state,reason,purpose and purpose.text or hasUse and ("Use: "..spell),rows,selected
end
local function tooltipItem(tip,item)
    if type(tip.GetItem)~="function" then return type(tip.GetName)~="function" and type(tip.NumLines)~="function" end -- older tooltip adapter
    local _,link=call(tip.GetItem,tip)
    return isa(link,"string") and tonumber(link:match("|Hitem:(%d+)[:|]") or link:match("^item:(%d+)[:]?"))==item
end
local function lineText(name,i)
    local region=rawget(_G,name.."TextLeft"..i)
    if not clean(region) or not region then return nil,false end
    local ok,label=pcall(function() return region:GetText() end)
    if not ok or not clean(label) or label~=nil and type(label)~="string" then return nil,false end
    return label,true
end
local pendingTooltip=setmetatable({},{__mode="k"})
local function renderHint(tip,bag,slot)
    if not tip or tip~=GameTooltip or not tip.AddLine or not AT.db or AT.db.enabled==false or not C_Container
        or not isa(bag,"number") or bag<0 or bag>(NUM_BAG_SLOTS or 4) or bag%1~=0 or not id(slot)
        then return end
    if type(tip.IsForbidden)=="function" then
        local forbidden=call(tip.IsForbidden,tip)
        if not isa(forbidden,"boolean") or forbidden then return end
    end
    local item,state,reason,purpose,rows,selected=recommendation(bag,slot)
    if not item or not tooltipItem(tip,item) then return end
    local lines={}
    local function add(text,r,g,b) lines[#lines+1]={text,r,g,b} end
    if state=="Yep!" then add("Do I need this?  Yep!",.28,.95,.48)
    elseif state=="Nope!" then add("Do I need this?  Nope!",1,.32,.32)
    else add("Do I need this?  Maybe",1,.75,.29) end
    if purpose then add(purpose,.90,.92,.95) end
    for i=1,math.min(#rows,4) do
        local row=rows[i]
        if row.state=="active" then add(row.text,.49,.92,.61)
        elseif row.state=="done" then add(row.text,.68,.74,.78)
        else add(row.text,.91,.88,.80) end
    end
    if #rows>4 then add(("Plus %d more quest links."):format(#rows-4),.68,.74,.78) end
    add(reason,.91,.89,.83)
    if selected and AT.SearchRankQuestItem then add("Shift-right-click to find linked quests in Nexus Quest.",.67,.85,.83) end
    -- Stock tooltips expose rendered native lines. Never append a duplicate
    -- recommendation onto an existing layout, or use a stale bag identity.
    local name=call(tip.GetName,tip)
    local count=call(tip.NumLines,tip)
    local native=type(tip.NumLines)=="function" or type(tip.GetName)=="function"
    local snapshot={}
    if native then
        if not isa(name,"string") or not isa(count,"number") or count<1 or count>200 or count%1~=0 then return end
        for i=1,count do
            local label,known=lineText(name,i)
            if not known or label and label:find("^Do I need this%?") then return end
            snapshot[i]=label or false
        end
        local pending=pendingTooltip[tip]
        if pending then
            local same=item==pending.item and count>pending.before
            if same then
                for i=1,pending.before do if snapshot[i]~=pending.prefix[i] then same=false;break end end
            end
            if same then return end -- a failed native append remains; await stock rebuild
            pendingTooltip[tip]=nil
        end
    end
    local added=false
    for _,line in ipairs(lines) do
        if not tooltipItem(tip,item) or not sameBagItem(bag,slot,item) then break end
        local ok,result=pcall(tip.AddLine,tip,line[1],line[2],line[3],line[4],true)
        local accepted=ok and clean(result) and result~=false
        if native then
            local after=call(tip.NumLines,tip)
            local actual,known=lineText(name,count+1)
            if not accepted or not isa(after,"number") or after~=count+1 or not known or actual~=line[1] then
                if not isa(after,"number") or after>count then
                    pendingTooltip[tip]={item=item,before=count,prefix=snapshot}
                end
                break
            end
            count=after;snapshot[count]=actual
        elseif not accepted then break end
        added=true
    end
    if added and tooltipItem(tip,item) and sameBagItem(bag,slot,item) then
        -- Reuse existing owned background only outside lockdown. The native
        -- tooltip still carries the visible text during an ordinary combat hover.
        local combat=call(InCombatLockdown)
        if isa(combat,"boolean") and not combat then pcall(showQuestItemBackdrop,tip) end
        if tip.Show then pcall(tip.Show,tip) end
    end
end
local renderingHint
local function hint(tip,bag,slot)
    if renderingHint then return end
    renderingHint=true
    pcall(renderHint,tip,bag,slot)
    renderingHint=false
end
local function unlocked()
    local v=call(InCombatLockdown)
    return isa(v,"boolean") and v==false
end
local function positivelyVisible(frame)
    local v=call(frame and frame.IsVisible,frame)
    return isa(v,"boolean") and v==true
end
local function sized(v)
    return isa(v,"number") and v>0 and v<=512
end
-- Discard-related artwork is only a presentation of the native item
-- evidence above. Never keep an unconfirmed own texture/geometry visible.
local badgeArt=setmetatable({},{__mode="k"})
local trashArt="Interface/AddOns/NQT/LeftoverTrash.tga"
local function ownWrite(fn,...)
    if type(fn)~="function" then return false end
    local ok,value=pcall(fn,...)
    return ok and clean(value) and value~=false
end
local function hideMark(mark)
    if mark then ownWrite(mark.Hide,mark) end
end
local function artReady(mark,prior)
    if type(mark.GetTexture)~="function" then return prior==true,true end
    local value=call(mark.GetTexture,mark)
    if isa(value,"string") then return value:lower():gsub("\\","/")==trashArt:lower(),value end
    if id(value) and value<math.huge then return prior==nil or prior==value,value end
    return false
end
local function layoutReady(mark,host,size)
    if type(mark.GetSize)=="function" then
        local w,h=call(mark.GetSize,mark)
        if not sized(w) or not sized(h) or math.abs(w-size)>.01 or math.abs(h-size)>.01 then return false end
    end
    if type(mark.GetPoint)=="function" or type(mark.GetNumPoints)=="function" then
        local n=call(mark.GetNumPoints,mark)
        if not isa(n,"number") or n~=1 then return false end
        local p,r,q,x,y=call(mark.GetPoint,mark,1)
        if not isa(p,"string") or not clean(r) or not isa(q,"string") or not isa(x,"number") or not isa(y,"number")
            or p~="CENTER" or r~=host or q~="CENTER" or x~=0 or y~=0 then return false end
    end
    return true
end
local function paint(button)
    if not button then return end
    local mark=painted[button]
    if not enabled() or not visibleButtons[button] or not positivelyVisible(button) then
        hideMark(mark);return
    end
    local forbidden=call(button.IsForbidden,button)
    if not isa(forbidden,"boolean") or forbidden then hideMark(mark);return end
    local bag,slot=call(button.GetBagID,button),call(button.GetID,button)
    local quest,item,category=AT.GetLeftoverQuestBagHint(bag,slot)
    if not quest or category~="turned-in" then hideMark(mark);return end
    local writ=call(AT.IsCompletedWritItem,item)
    if not clean(writ) or writ==true then hideMark(mark);return end
    local name=call(button.GetName,button)
    local icon=button.icon or button.Icon or (isa(name,"string") and _G[name.."IconTexture"])
    if not clean(icon) then hideMark(mark);return end
    local parent=icon and call(icon.GetParent,icon)
    local host=icon and clean(parent) and rawequal(parent,button) and icon or button
    local w,h=call(host.GetWidth,host),call(host.GetHeight,host)
    if not sized(w) or not sized(h) then hideMark(mark);return end
    local size=math.min(w,h)*.30
    if not mark then
        if not button.CreateTexture or not unlocked() then return end
        mark=call(button.CreateTexture,button,nil,"OVERLAY",nil,7)
        if not clean(mark) or not mark then return end
        painted[button]=mark
        hideMark(mark)
    end
    local art=badgeArt[button]
    if not art or not artReady(mark,art) then
        if not unlocked() or not ownWrite(mark.SetTexture,mark,trashArt) then hideMark(mark);return end
        local ok,witness=artReady(mark,art)
        if type(mark.GetTexture)~="function" then ok,witness=true,true end
        if not ok or (mark.SetVertexColor and not ownWrite(mark.SetVertexColor,mark,1,.15,.15)) then hideMark(mark);return end
        badgeArt[button]=witness
    end
    local prior=badgeLayout[button]
    if not prior or prior.host~=host or prior.size~=size or not layoutReady(mark,host,size) then
        -- Do not reanchor an owned marker to a recycled/protected bag
        -- button while the native combat lockdown state is not readable.
        if not unlocked() then hideMark(mark);return end
        if not (ownWrite(mark.ClearAllPoints,mark) and ownWrite(mark.SetPoint,mark,"CENTER",host,"CENTER",0,0)
            and ownWrite(mark.SetSize,mark,size,size) and layoutReady(mark,host,size)) then hideMark(mark);return end
        badgeLayout[button]={host=host,size=size}
    end
    -- Resize in place without re-reading the whole log or adding hitboxes.
    for _,region in ipairs({button,host}) do
        if not layoutHooks[region] and unlocked() then
            local callback=function() paint(button) end
            local hooked=type(region.HookScript)=="function" and pcall(region.HookScript,region,"OnSizeChanged",callback)
            -- Texture regions need not expose frame scripts. Track their
            -- own native size setters with secure post-hooks instead.
            if not hooked and region~=button and type(hooksecurefunc)=="function" then
                for _,method in ipairs({"SetSize","SetWidth","SetHeight"}) do
                    if type(region[method])=="function" and pcall(hooksecurefunc,region,method,callback) then hooked=true end
                end
            end
            if hooked then layoutHooks[region]=true end
        end
    end
    if not ownWrite(mark.Show,mark) then hideMark(mark) end
end
local function refreshButtons()
    visibleButtons=setmetatable({},{__mode="k"})
    if enabled() then
        local function visit(button)
            if not button or visibleButtons[button] or not positivelyVisible(button) then return end
            visibleButtons[button]=true;paint(button)
        end
        local function each(frame)
            if not frame or not positivelyVisible(frame) then return end
            if type(frame.EnumerateValidItems)=="function" then
                pcall(function() for _,item in frame:EnumerateValidItems() do visit(item) end end)
            end
            local name=call(frame.GetName,frame)
            if isa(name,"string") then for i=1,160 do
                local item=_G[name.."Item"..i]
                if item then visit(item) end
            end end
        end
        eachCustomBagButton(visit)
        each(_G.ContainerFrameCombinedBags)
        for i=1,(NUM_CONTAINER_FRAMES or 13) do each(_G["ContainerFrame"..i]) end
        -- The existing public adapter admits only visible live backpack
        -- pools, not cached alts, banks or dummy buttons.
        if AT.VisitBaganatorBagButtons then AT.VisitBaganatorBagButtons(visit) end
    end
    for button,mark in pairs(painted) do if not visibleButtons[button] then hideMark(mark) end end
end
-- Writ toggle may change only which visual cue owns an item. Reuse
-- the existing owner-validated census; never scan the log for a setting repaint.
function AT.RefreshQuestLeftoverBadges()
    refreshButtons()
end
local hookedFrames=setmetatable({},{__mode="k"})
local methodHooks=setmetatable({},{__mode="k"})
-- Hook a late native or adapter method when the actual function appears
-- or changes, independently of the frame's show/hide scripts. Ignore
-- superseded post-hooks if an addon wraps the previously hooked method.
local function hookCurrent(host,method,callback,tooltip)
    -- The stock tooltip already used a read-only secure post-hook in combat.
    -- Only bag layout hooks require an ordinary unlocked state.
    if not clean(host) or not host or (not tooltip and not unlocked())
        or type(hooksecurefunc)~="function" then return end
    local function readMethod()
        local fn=call(function() return host[method] end)
        if isa(fn,"function") then return fn end
    end
    local fn=readMethod()
    if not fn then return end
    local methods=methodHooks[host]
    if not methods then methods={};methodHooks[host]=methods end
    local prior=methods[method]
    if prior and rawequal(prior.method,fn) then return true end
    local token={}
    local function after(...)
        local current=methods[method]
        if current and current.token==token and current.method and rawequal(readMethod(),current.method) then callback(...) end
    end
    local ok,result=pcall(hooksecurefunc,host,method,after)
    if ok and clean(result) and (result==nil or result==true) then
        local current=readMethod()
        if current then
            methods[method]={token=token,method=current}
            return true
        end
    end
end
local function hookBagFrame(frame)
    if not frame or not unlocked() then return end
    hookCurrent(frame,"UpdateItems",refreshButtons)
    if not hookedFrames[frame] and type(frame.HookScript)=="function"
        and pcall(frame.HookScript,frame,"OnShow",refreshButtons) then hookedFrames[frame]=true end
end
local hookedLayouts=setmetatable({},{__mode="k"})
local function hookLayout(host,method)
    if not host or not unlocked() then return end
    hookCurrent(host,method,refreshButtons)
    if type(host.HookScript)=="function" then
        local events=hookedLayouts[host]
        if not events then events={};hookedLayouts[host]=events end
        for _,event in ipairs({"OnHide","OnShow"}) do
            if not events[event] and pcall(host.HookScript,host,event,refreshButtons) then events[event]=true end
        end
    end
end
local function installHooks()
    if not AT.db or AT.db.enabled==false then return end
    local tip=GameTooltip
    if tip then hookCurrent(tip,"SetBagItem",hint,true) end
    if not enabled() then return end
    hookBagFrame(_G.ContainerFrameCombinedBags)
    for i=1,(NUM_CONTAINER_FRAMES or 13) do hookBagFrame(_G["ContainerFrame"..i]) end
    if AT.VisitBaganatorBackpacks then
        AT.VisitBaganatorBackpacks(function(frame)hookLayout(frame,"OnFinished")end)
    end
    local q=_G.EnhanceQoL
    local bags=q and q.Bags
    hookLayout(bags and bags.Core,"AssignStableButtonsToLayout")
    local mixin=ContainerFrameItemButtonMixin
    if mixin then
        hookCurrent(mixin,"Update",function(button)
            if rawequal(mixin,ContainerFrameItemButtonMixin) then paint(button) end
        end)
    end
end
local observer,eventMode,scheduled,settlement
local generation=0
local observerHandler,pump,stopPump
local eventReceipts={}
local handlerReceipt=false
local badgeEvents={"QUEST_LOG_UPDATE","QUEST_ACCEPTED","QUEST_REMOVED","QUEST_TURNED_IN","BAG_UPDATE_DELAYED"}
local tooltipEvents={"BAG_OPEN","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD","ADDON_LOADED"}
local function acceptedWrite(fn,...)
    if type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and clean(result) and (result==nil or result==true)
end
local function registered(event)
    if type(observer.IsEventRegistered)~="function" then return eventReceipts[event],false end
    local result=call(observer.IsEventRegistered,observer,event)
    if isa(result,"boolean") then return result,true end
    return nil,true
end
local function handlerCurrent()
    if type(observer.GetScript)~="function" then return handlerReceipt end
    local fn=call(observer.GetScript,observer,"OnEvent")
    return clean(fn) and fn==observerHandler
end
badgeObserverCurrent=function()
    if not observer or eventMode~="marks" or not handlerCurrent() then
        completeLog,scanned=false,false
        return false
    end
    -- Check only potential discard-related classifications. A dropped
    -- subscription cannot make a previously scanned census authoritative.
    for _,event in ipairs(badgeEvents) do
        if registered(event)~=true then completeLog,scanned=false,false;return false end
    end
    return true
end
local function setRegistration(event,want)
    local current,readback=registered(event)
    if current==want then eventReceipts[event]=want;return end
    local accepted=acceptedWrite(want and observer.RegisterEvent or observer.UnregisterEvent,observer,event)
    if readback then
        current=registered(event)
        if current==want then eventReceipts[event]=want else eventReceipts[event]=nil end
    elseif accepted then eventReceipts[event]=want
    else eventReceipts[event]=nil end
end
local function observe()
    if not observer then return end
    local mode=enabled() and "marks" or AT.db and AT.db.enabled~=false and "links" or "off"
    if mode~=eventMode then
        eventMode=mode
        scheduled,settlement=nil,nil
        generation=generation+1
        if stopPump then stopPump() end
    end
    if not handlerCurrent() and observerHandler then
        handlerReceipt=acceptedWrite(observer.SetScript,observer,"OnEvent",observerHandler)
    end
    for _,event in ipairs(badgeEvents) do setRegistration(event,mode=="marks") end
    for _,event in ipairs(tooltipEvents) do setRegistration(event,mode~="off") end
    if stopPump then stopPump() end
end
function AT.RefreshQuestLeftovers()
    observe()
    scan();installHooks();refreshButtons()
end
function AT.GetQuestBagMarkStatus()
    local shown=0
    for button,mark in pairs(painted) do
        if call(button.IsVisible,button)==true and call(mark.IsShown,mark)==true then shown=shown+1 end
    end
    local covered=completeLog and "quest-log coverage verified" or "quest-log coverage not verified"
    return "Bag marks: "..(enabled() and "enabled" or "disabled").."; "..covered.."; "..shown.." visible badges."
end
local function ordinaryClock()
    local t=call(GetTime)
    if isa(t,"number") and t>=0 and t<math.huge then return t end
end
local function getTicket(settle)if settle then return settlement end;return scheduled end
local function setTicket(settle,ticket)if settle then settlement=ticket else scheduled=ticket end end
local pumpElapsed=0
stopPump=function()
    if scheduled or settlement or not observer or not pump then return end
    if type(observer.GetScript)=="function" then
        local ok,current=pcall(observer.GetScript,observer,"OnUpdate")
        if ok and clean(current) and current==pump then acceptedWrite(observer.SetScript,observer,"OnUpdate",nil) end
    end
    pumpElapsed=0
end
local function refreshFromEvent()
    if not pcall(AT.RefreshQuestLeftovers) then
        completeLog,scanned=false,false
        for _,mark in pairs(painted) do hideMark(mark) end
    end
end
local function deliver(settle,ticket)
    if getTicket(settle)~=ticket then return end
    setTicket(settle,nil)
    if generation==ticket.generation and enabled() and rawequal(AT.char,ticket.owner) then
        refreshFromEvent()
    end
    stopPump()
end
pump=function(_,elapsed)
    if not scheduled and not settlement then return end
    local current=call(observer.GetScript,observer,"OnUpdate")
    if not clean(current) or current~=pump then return end
    if not enabled() then scheduled,settlement=nil,nil;stopPump();return end
    if not isa(elapsed,"number") or elapsed<0 or elapsed>=math.huge then return end
    pumpElapsed=pumpElapsed+elapsed
    if pumpElapsed<.1 then return end
    pumpElapsed=0
    local now=ordinaryClock()
    for _,settle in ipairs({false,true})do
        local ticket=getTicket(settle)
        if ticket then
            if generation~=ticket.generation or not rawequal(AT.char,ticket.owner) or not now or not ticket.started or now<ticket.started then
                setTicket(settle,nil)
            elseif now>=ticket.due+(ticket.native and .25 or 0) then deliver(settle,ticket) end
        end
    end
    stopPump()
end
local function armPump()
    if not observer or type(observer.GetScript)~="function" then return false end
    local ok,current=pcall(observer.GetScript,observer,"OnUpdate")
    if not ok or not clean(current) or current~=nil and current~=pump then return false end
    if current~=pump then acceptedWrite(observer.SetScript,observer,"OnUpdate",pump) end
    ok,current=pcall(observer.GetScript,observer,"OnUpdate")
    return ok and clean(current) and current==pump
end
local lastImmediate
local function queueBadgeRefresh(settle)
    local now=ordinaryClock()
    local prior=getTicket(settle)
    if prior then
        -- If the optional frame watchdog was lost, an ordinary event can
        -- still retire an overdue receipt. Never reset an in-flight scan.
        if now and prior.started and (now<prior.started or now-prior.started>=(settle and .9 or .6)) then
            setTicket(settle,nil)
        else return end
    end
    local function newTicket()
        return {generation=generation,owner=AT.char,started=now,due=now and now+(settle and .3 or 0)}
    end
    local function arm(fn,needsCancel)
        if type(fn)~="function" then return false end
        local ticket=newTicket()
        setTicket(settle,ticket)
        local ok,result=pcall(fn,settle and .3 or 0,function()
            if getTicket(settle)~=ticket then return end
            if ticket.native==nil then ticket.premature=true;return end
            if ticket.native~=true then return end
            local t=ordinaryClock()
            if ticket.due and (not t or t<ticket.started or t<ticket.due) then return end
            deliver(settle,ticket)
        end)
        local valid,canCancel=pcall(function()
            return ok and clean(result) and result and type(result.Cancel)=="function"
        end)
        ticket.native=ok and clean(result) and not ticket.premature and
            (needsCancel and valid and canCancel==true or not needsCancel and (result==nil or result==true))
        if ticket.native then if now then armPump() end;return true end
        setTicket(settle,nil)
        if needsCancel and valid and canCancel==true then pcall(result.Cancel,result) end
        return false
    end
    if C_Timer and (arm(C_Timer.After,false) or arm(C_Timer.NewTimer,true)) then return end
    local ticket=newTicket();ticket.native=false
    if now then
        setTicket(settle,ticket)
        if armPump() then return end
        setTicket(settle,nil)
    end
    -- Both timer providers and the owned frame can be unavailable. A
    -- bounded immediate census is safe for the generic invalidation;
    -- a delayed turn-in is never guessed when native data is still active.
    if not settle and enabled() and (not lastImmediate or now and (now<lastImmediate or now-lastImmediate>=.2)) then
        lastImmediate=now or lastImmediate or 0
        refreshFromEvent()
    end
    stopPump()
end
function AT.InitQuestLeftovers()
    if observer then return end
    if type(SlashCmdList)=="table" then
        SLASH_NEXUSQUESTBAGDIAGNOSTICS1="/nqtbag"
        SlashCmdList.NEXUSQUESTBAGDIAGNOSTICS=function()
            AT.RefreshQuestLeftovers()
            if AT.Say then AT.Say(AT.GetQuestBagMarkStatus()) end
        end
    end
    observer=CreateFrame("Frame")
    observerHandler=function(_,event,qid,isReplay)
        if eventMode=="off" or not AT.db or AT.db.enabled==false
            or not handlerCurrent() or registered(event)~=true then return end
        if not enabled() then
            observe()
            -- Quest links in bag tooltips are independent of badge checks.
            -- Discover a late tooltip without running a census or painting.
            if event=="BAG_OPEN" or event=="PLAYER_REGEN_ENABLED"
                or event=="PLAYER_ENTERING_WORLD" or event=="ADDON_LOADED" then installHooks() end
            return
        end
        if event=="QUEST_TURNED_IN" then remember(qid)
        elseif event=="QUEST_REMOVED" and clean(isReplay) and (isReplay==nil or isReplay==false) then remember(qid,true) end
        for _,mark in pairs(painted) do hideMark(mark) end
        completeLog,scanned=false,false
        queueBadgeRefresh(false)
        -- A turn-in/removal can arrive after a generic zero-delay scan
        -- is already queued, while native bag metadata still says active.
        -- Coalesce a separate bounded settlement regardless of that scan.
        if event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN" then queueBadgeRefresh(true) end
    end
    AT.RefreshQuestLeftovers()
end

-- Shift-right-click quest links through the bag input shield.
do
local _,AT=...
local function clean(v) return not issecretvalue or not issecretvalue(v) end
local function kind(v,t) return clean(v) and type(v)==t end
local function id(v) return kind(v,"number") and v>0 and v%1==0 end
local function field(t,k)
    if not kind(t,"table") then return end
    local v=t[k]
    if clean(v) then return v end
end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok and clean(a) then return a,clean(b) and b or nil end
end

-- Use localized live item/objective labels only when the objective has no
-- explicit ID or item link. These hints never feed the discard classifier.
local function matchesNativeLabel(itemName,qid)
    if not kind(itemName,"string") or itemName=="" then return end
    local objectives=call(C_QuestLog.GetQuestObjectives,qid)
    if not kind(objectives,"table") then return end
    for _,obj in pairs(objectives) do
        local label=field(obj,"text")
        if field(obj,"type")=="item" and not id(field(obj,"itemID"))
            and kind(label,"string") and not label:find("|Hitem:",1,true) then
            label=label:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
            label=label:gsub("^%s*%d+%s*/%s*%d+%s+","")
                :gsub("%s*[:(]?%s+%d+%s*/%s*%d+%)?%s*$","")
                :gsub("^%s+",""):gsub("%s+$","")
            if label==itemName then return true end
        end
    end
end


local function associatedQuest(bag,slot)
    if not C_Container or not C_QuestLog or not kind(bag,"number") or bag%1~=0 or bag<0
        or bag>(NUM_BAG_SLOTS or 4) or not id(slot) then return end
    local item=call(C_Container.GetContainerItemID,bag,slot)
    if not id(item) then return end
    local matched,seen=nil,{}
    local refs,heldRefs={},{}
    local info=call(C_Container.GetContainerItemQuestInfo,bag,slot)
    local questItem=field(info,"isQuestItem")==true
    local itemName=questItem and call(C_Item and C_Item.GetItemNameByID,item)
    local textMatches={}
    local function register(qid)
        refs[qid]=true
        heldRefs[qid]=true
        matched=qid
    end
    local function inspect(qid,index)
        if not id(qid) or seen[qid] or call(C_QuestLog.IsOnQuest,qid)~=true then return end
        seen[qid]=true
        if not id(index) then index=call(C_QuestLog.GetLogIndexForQuestID,qid) end
        if id(index) and field(call(C_QuestLog.GetInfo,index),"questID")==qid then
            local link=call(GetQuestLogSpecialItemInfo,index)
            if kind(link,"string") and tonumber(link:match("|Hitem:(%d+)"))==item then register(qid) end
        end
        local native={}
        nativeObjectiveIDs(qid,native)
        if native[item] then register(qid)
        elseif matchesNativeLabel(itemName,qid) then textMatches[qid]=true end
    end
    local shown,total=call(C_QuestLog.GetNumQuestLogEntries)
    if not kind(shown,"number") or shown<0 or shown>1000 then shown=0 end
    for i=1,shown do
        local row=call(C_QuestLog.GetInfo,i)
        if field(row,"isHeader")==false and field(row,"isHidden")~=true then inspect(field(row,"questID"),i) end
    end
    -- A bag quest ID alone can be an item that starts a quest. Require both
    -- native active-item evidence and a quest actually in the player log.
    local linked=field(info,"questID")
    if questItem and field(info,"isActive")==true and id(linked)
        and call(C_QuestLog.IsOnQuest,linked)==true then register(linked) end
    local inspected=0
    for _ in pairs(seen) do inspected=inspected+1 end
    if kind(total,"number") and total==inspected and not matched then
        local nameOnly=next(textMatches)
        if nameOnly and not next(textMatches,nameOnly) then register(nameOnly) end
    end
    -- Exact backlinks also let us inspect held quests beneath collapsed headings.
    -- A backlink alone (especially a starter/reward) never authorizes opening.
    -- Standalone typed objectives are positive backlinks, including quests
    -- under collapsed headers. They do not authorize any discard marker.
    for qid in pairs(AT.GetForeverObjectiveQuests and AT.GetForeverObjectiveQuests(item) or {}) do
        refs[qid]=true
        if call(C_QuestLog.IsOnQuest,qid)==true then register(qid) end
    end
    -- Native-only endgame details are positive backlinks for confirmed held
    -- quests. Keep them out of the discard index and never let a cold-cache
    -- reference replace a complete, conflicting set of native objectives.
    local nativeFacts=AT.NQTDB and AT.NQTDB.NativeQuestItemFacts
    for qid,row in pairs(nativeFacts or {}) do
        local on=call(C_QuestLog.IsOnQuest,qid)
        if isa(on,"boolean") and on then
            for i=3,#row do
                if row[i][1]==item then
                    local live=call(C_QuestLog.GetQuestObjectives,qid)
                    local native={}
                    if not isa(live,"table") or not next(live)
                        or not nativeObjectiveIDs(qid,native) or native[item] then
                        register(qid)
                    end
                    break
                end
            end
        end
    end
    for qid in pairs(verifiedQuestRefs[item] or {}) do
        refs[qid]=true
        if call(C_QuestLog.IsOnQuest,qid)==true then register(qid) end
    end
    local origins=AT.ForeverQuestItemOrigins and AT.ForeverQuestItemOrigins[item]
    if questItem and kind(origins,"table") then
        for qid in pairs(origins) do
            refs[qid]=true
            if call(C_QuestLog.IsOnQuest,qid)==true then register(qid) end
        end
    end
    local firstHeld=next(heldRefs)
    if firstHeld and next(heldRefs,firstHeld) then return heldRefs,refs,item end
    return matched,refs,item
end

bagQuestLinks=associatedQuest
-- This only owns the interactive Nexus Quest shortcut. Reading tooltip
-- links and painting leftover-item marks are independent features.
function AT.IsBagQuestLinkEnabled()
    return AT.db and AT.db.enabled~=false and AT.db.questHUDEnabled==true
        and type(AT.SearchRankQuestItem)=="function"
end
function AT.IsBagQuestLinkGesture(mouse,down)
    return mouse=="RightButton" and down~=true and AT.IsBagQuestLinkEnabled()
        and call(IsShiftKeyDown)==true and call(IsControlKeyDown)==false and call(IsAltKeyDown)==false
        and call(InCombatLockdown)==false
        and call(CursorHasItem)==false and call(SpellIsTargeting)==false
end
function AT.CanOpenBagQuestLink(bag,slot)
    if not AT.IsBagQuestLinkEnabled() then return false end
    local quest,refs=associatedQuest(bag,slot)
    return quest~=nil or (refs and next(refs)~=nil)
end
function AT.OpenBagQuestLink(button,mouse,down)
    if not AT.IsBagQuestLinkGesture(mouse,down) then return end
    local bag,slot=call(button.GetBagID,button),call(button.GetID,button)
    local quest,refs,item=associatedQuest(bag,slot)
    if quest then
        AT.SearchRankQuestItem(quest,call(C_Item and C_Item.GetItemNameByID,item))
        return true
    elseif refs and next(refs) then
        if AT.Say then AT.Say("No linked quest is in your log. Hover the item to see the known quest links.") end
        return true
    end
end
end
