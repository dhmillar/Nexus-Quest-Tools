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
local purposes
local badgeObserverCurrent
local visibleButtons, layoutHooks=setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"})
local badgeLayout=setmetatable({},{__mode="k"})
local painted=setmetatable({},{__mode="k"})
local turninLimit=250
-- Forever 1.60.1.71619 native Item, ItemXItemEffect and ItemEffect
-- rows: quest-class items with a positive trigger-0 spell and shipped
-- objective backlinks, not otherwise covered by the reward/source guard.
-- Exact table export blobs (ATT public native DB export) c070e0a635,
-- e044383e15, b2ebbce2a0. These are numeric factual protections only.
local knownQuestUse={
    [737]=3591,[6684]=8283,[6931]=8712,[6997]=8712,[7308]=9095,
    [8526]=6727,[8683]=7737,[9189]=11402,[9472]=11792,[13180]=17291,
    [17696]=21885,[256061]=1260031,[258296]=1265776,[266148]=1277874,[278078]=1303509,
    [280331]=1308246,
}
-- The summon registry is loaded after this file. Index its immutable
-- positive relationships lazily once per table identity, not once per bag
-- button. A prior completed objective cannot prove a later encounter item
-- is discardable; this protection does not grant any usage or quest credit.
local summonIndex,summonTyped,summonStages
local function summonRefs(item)
    local typed,stages=AT.ForeverSummonItemSteps,AT.ForeverSummonStageSteps
    if not summonIndex or typed~=summonTyped or stages~=summonStages then
        summonIndex,summonTyped,summonStages={},typed,stages
        for _,pack in ipairs({{typed,"typed"},{stages,"stage"}}) do
            for q,step in pairs(pack[1] or {}) do
                if id(q) and isa(step,"table") and isa(step.items,"table") then
                    for _,entry in ipairs(step.items) do
                        local i=field(entry,1)
                        if id(i) then
                            local refs=summonIndex[i] or {};summonIndex[i]=refs
                            refs[q]={step=step,kind=pack[2]}
                        end
                    end
                end
            end
        end
    end
    return summonIndex[item]
end
local function itemUse(item)
    local spell,spellID=call(C_Item and C_Item.GetItemSpell or GetItemSpell,item)
    -- Positive ordinary spell identity is useful even if the localized
    -- display string is not ready. No inference from nil or denied calls.
    local live=id(spellID)
    return live or knownQuestUse[item]~=nil,live and isa(spell,"string") and spell~="" and spell or nil
end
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
    if not id(item) or active[item] or item==3898 or knownQuestUse[item] or summonRefs(item)
        or AT.ForeverProtectedQuestItems and AT.ForeverProtectedQuestItems[item]
        or purposes and purposes[item] and purposes[item].functional then return end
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
    -- A completed objective does not make a usable item trash. Query the
    -- ordinary native on-use receipt only on a possible badge candidate.
    if itemUse(item) then return end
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
local function backdropWrite(fn,...)
    if not isa(fn,"function") then return false end
    local ok,result=pcall(fn,...)
    return ok and clean(result) and (result==nil or result==true)
end
local function backdropShown(texture)
    local shown=call(texture.IsShown,texture)
    if isa(shown,"boolean") then return shown end
end
local function hideQuestItemBackdrop(state)
    local texture=state.texture
    -- An unreadable own visibility is not treated as a positive receipt.
    if texture and backdropShown(texture)~=false then backdropWrite(texture.Hide,texture) end
end
local function backdropClock()
    local now=call(GetTime)
    if isa(now,"number") and now>=0 and now<math.huge then return now end
end
-- Install each native lifecycle listener separately. A refused second
-- listener must not accumulate the already accepted first one every hover.
local function backdropListener(tip,state,event)
    local receipt=state[event]
    if receipt and receipt.accepted then return true end
    local provider=tip.HookScript
    if not isa(provider,"function") then return false end
    if not receipt or not rawequal(receipt.provider,provider) then
        receipt={provider=provider,attempts=0};state[event]=receipt
    end
    -- A rejected native call can have partially installed its callback.
    -- Bound retries on the same provider and ignore unaccepted callbacks.
    if receipt.attempts>=3 then return false end
    receipt.attempts=receipt.attempts+1
    local ticket={};receipt.ticket=ticket
    local accepted=backdropWrite(provider,tip,event,function()
        if state[event]==receipt and receipt.accepted and receipt.ticket==ticket then
            pcall(hideQuestItemBackdrop,state)
        end
    end)
    receipt.accepted=accepted
    return accepted
end
local function showQuestItemBackdrop(tip)
    local state=questItemBackdrops[tip]
    if not state then state={};questItemBackdrops[tip]=state end
    if not backdropListener(tip,state,"OnTooltipCleared")
        or not backdropListener(tip,state,"OnHide") then return end
    if not state.texture then
        local provider=tip.CreateTexture
        if not isa(provider,"function") then return end
        if not rawequal(state.allocator,provider) then state.allocator=provider;state.allocations=0 end
        if state.allocations>=3 then return end
        state.allocations=state.allocations+1
        local texture=call(provider,tip,nil,"BACKGROUND",nil,-7)
        if not clean(texture) or not texture then return end
        -- Retain the exact owned region before any fallible layout call.
        state.texture=texture
    end
    local texture=state.texture
    if not state.ready then
        local now=backdropClock()
        if state.retryBlocked and not now or state.retryAt and (not now
            or now>=state.retryStart and now<state.retryAt) then return end
        hideQuestItemBackdrop(state)
        if backdropShown(texture)==false and backdropWrite(texture.ClearAllPoints,texture)
            and backdropWrite(texture.SetPoint,texture,"TOPLEFT",tip,"TOPLEFT",3,-3)
            and backdropWrite(texture.SetPoint,texture,"BOTTOMRIGHT",tip,"BOTTOMRIGHT",-3,3)
            and backdropWrite(texture.SetColorTexture,texture,.035,.027,.022,.98) then
            -- Native Texture anchoring exposes exact ordinary geometry.
            -- Legacy mocks/regions may omit both read methods, but an
            -- explicitly refused, partial or opaque read is not success.
            local point,count=texture.GetPoint,texture.GetNumPoints
            if clean(point) and clean(count) then
                if point==nil and count==nil then state.ready=true
                elseif isa(point,"function") and isa(count,"function") then
                    local n=call(count,texture)
                    if isa(n,"number") and n==2 then
                        local ready=true
                        for i,edge in ipairs({"TOPLEFT","BOTTOMRIGHT"}) do
                            local a,parent,b,x,y=call(point,texture,i)
                            local offset=i==1 and 3 or -3
                            ready=ready and clean(a) and clean(parent) and clean(b) and clean(x) and clean(y)
                                and a==edge and parent==tip and b==edge and x==offset and y==-offset
                        end
                        state.ready=ready
                    end
                end
            end
        end
        if not state.ready then
            state.retryDelay=math.min(2,(state.retryDelay or .1)*2)
            state.retryBlocked=not now
            state.retryStart=now
            state.retryAt=now and now+state.retryDelay
            return
        end
        state.retryAt,state.retryStart,state.retryDelay,state.retryBlocked=nil,nil,nil,nil
    end
    local shown=backdropShown(texture)
    if shown==false then backdropWrite(texture.Show,texture)
    elseif shown==nil then hideQuestItemBackdrop(state) end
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
purposes={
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
    -- Exact Forever native items and alternative quest reward origins.
    -- Item classes 13 (key) and 4 (attunement neck/equip-effect trinkets).
    -- Positive use evidence: current native 71619 reward rows and client
    -- item effects, prior observed 71139 alternatives corroborated by
    -- live Forever quest pages. No assumption that ordinary gear is a key.
    -- https://www.wowhead.com/forever/guide/scholomance-dungeon-overview-location-rewards
    -- https://www.wowhead.com/forever/guide/raids/onyxias-lair-attunement-guide
    -- https://www.wowhead.com/forever/quest=5401/argent-dawn-commission
    -- https://www.wowhead.com/forever/item=13209/seal-of-the-dawn
    -- https://www.wowhead.com/forever/item=19812/rune-of-the-dawn
    [13704]={qid=5505,rewardOrigins={5505,5511},role=1,text="Opens the entrance to Scholomance.",functional=true},
    [16309]={qid=6502,rewardOrigins={6502,6602},role=1,text="Keep for attunement and access to Onyxia's Lair.",functional=true},
    [12846]={qid=5401,rewardOrigins={5401,5405,5503},role=1,text="Equip when collecting Scourgestones for the Argent Dawn.",functional=true},
    [13209]={qid=5213,rewardOrigins={5213},role=1,text="Equip for Scourgestones and melee bonuses against undead.",functional=true},
    [19812]={qid=5213,rewardOrigins={5213},role=1,text="Equip for Scourgestones and spell damage against undead.",functional=true},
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
-- Exact 71619 titles and seven archived 71139 titles (live identity
-- must agree), plus 78681's current authored stage. See summon registry
-- provenance in ForeverQuestFacts. The title is only an identity guard.
local summonQuestTitles={
    [63]="Call of Water",[172]="Children's Week",[348]="Stranglethorn Fever",[618]="Facing Negolash",
    [656]="Summoning the Princess",[717]="Tremors of the Earth",[772]="Rite of Vision",[793]="Broken Alliances",
    [881]="Echeyakee",[882]="Ishamuhale",[1136]="Frostmaw",[1221]="Blueleaf Tubers",
    [1468]="Children's Week",[1471]="The Binding",[1474]="The Binding",[1504]="The Binding",
    [1513]="The Binding",[1689]="The Binding",[1739]="The Binding",[1795]="The Binding",
    [2770]="Gahz'rilla",[2937]="Summoning Shadra",[3062]="Dark Heart",[3520]="Screecher Spirits",
    [3528]="The God Hakkar",[3628]="You Are Rakh'likh, Demon",[4005]="Aquementas",[4292]="The Bait for Lar'korwi",
    [4506]="Corrupted Sabers",[4507]="Pawn Captures Queen",[4642]="Melding of Influences",[4726]="Broodling Essence",
    [4763]="The Blackwood Corrupted",[4771]="Dawn's Gambit",[4867]="Urok Doomhowl",[4971]="A Matter of Time",
    [5056]="Shy-Rotam",[5088]="Arikara",[5163]="Are We There, Yeti?",[5282]="The Restless Souls",
    [5384]="Kirtonos the Herald",[5721]="The Battle of Darrowshire",[6001]="Body and Heart",[6002]="Body and Heart",
    [6027]="Book of the Ancients",[6134]="Ghost-o-plasm Round Up",[6481]="Earthen Arise",[6621]="King of the Foulweald",
    [7029]="Vyletongue Corruption",[7041]="Vyletongue Corruption",[7067]="The Pariah's Instructions",[7603]="Kroshius' Infernal Core",
    [7629]="Imp Delivery",[7631]="Dreadsteed of Xoroth",[7640]="Exorcising Terrordale",[7647]="Judgment and Redemption",
    [7668]="The Darkreaver Menace",[8258]="The Darkreaver Menace",[8315]="The Calling",[8481]="The Root of All Evil",
    [8554]="Facing Negolash",[8966]="The Left Piece of Lord Valthalak's Amulet",[8967]="The Left Piece of Lord Valthalak's Amulet",[8968]="The Left Piece of Lord Valthalak's Amulet",
    [8969]="The Left Piece of Lord Valthalak's Amulet",[8989]="The Right Piece of Lord Valthalak's Amulet",[8990]="The Right Piece of Lord Valthalak's Amulet",[8991]="The Right Piece of Lord Valthalak's Amulet",
    [8992]="The Right Piece of Lord Valthalak's Amulet",[8995]="Mea Culpa, Lord Valthalak",[9015]="The Challenge",[9364]="Fragmented Magic",
    [65597]="The Binding",[65603]="The Binding",[65604]="The Binding",[78681]="The Conjuring",
    [78830]="Terror of the Desert Skies",[79366]="Heed My Call",[84213]="Rift Away",[84318]="Oi!",
    [86585]="Banner of the Fallen",[86814]="Blackmaw Counter-Offensive",[89013]="Gettin' Buzzed",[91500]="An Explosive Gambit",
    [91548]="Vek'zol",[91608]="Gettin' Buzzed",[92102]="Praise",[92446]="Head Scratcher",
    [92591]="Final Death",[92592]="Final Death",[92873]="Proof of Concept",[92894]="Bone Raising",
    [93196]="Khan Jehn",[93444]="Bait the Beast",[93551]="Praise",[94502]="Call of Water",
    [94843]="From Seed to Sprout",[95267]="The Monster Surfaces",[95885]="The Offering of Blood",[95986]="King of the Wild Plains",
    [96105]="King of the Wild Plains",[96222]="Khan Hratha",[96550]="Battle Recall",[97169]="The Darkreaver Menace",
    [97176]="Exorcising Terrordale",[97185]="Justice and Retribution",[98067]="Eyes of the Sentinels",[98216]="Understanding Our Present",
    [98283]="Carnage",[98310]="Gleaning Our Future",
}
local function currentSummonBuild()
    local version,build=call(GetBuildInfo)
    local locale=call(GetLocale)
    return isa(version,"string") and version=="1.60.1"
        and (isa(build,"string") and build=="71619" or isa(build,"number") and build==71619)
        and isa(locale,"string") and (locale=="enUS" or locale=="enGB")
end
local function summonStatus(q,ref)
    local title=summonQuestTitles[q]
    if not title then return "Status unavailable","unknown" end
    local label,state=questStatus(q)
    local native=call(C_QuestLog.GetTitleForQuestID,q)
    if not clean(native) or native~=nil and (not isa(native,"string") or native~="" and native~=title) then
        return "Status unavailable","unknown"
    end
    if state~="active" then return label,state end
    local index=call(C_QuestLog.GetLogIndexForQuestID,q)
    local info=id(index) and call(C_QuestLog.GetInfo,index)
    if field(info,"questID")~=q or field(info,"title")~=title
        or field(info,"isHeader")~=false or field(info,"isHidden")~=false then
        return "Status unavailable","unknown"
    end
    local paid=call(C_QuestLog.IsQuestFlaggedCompleted,q)
    if not isa(paid,"boolean") or paid~=false then return "Status unavailable","unknown" end
    local complete=call(C_QuestLog.IsComplete,q)
    local ok,ready=false,nil
    if type(C_QuestLog.ReadyForTurnIn)=="function" then ok,ready=pcall(C_QuestLog.ReadyForTurnIn,q) end
    local failed=call(C_QuestLog.IsFailed,q)
    local disabled=call(C_QuestLog.IsQuestDisabledForSession,q)
    if not isa(complete,"boolean") or complete or not ok or not clean(ready)
        or ready~=nil and ready~=false or not isa(failed,"boolean") or failed
        or not isa(disabled,"boolean") or disabled then return label,state end
    local rows
    if ref.kind=="typed" then
        rows=call(AT.GetRankQuestSummonItemLines,q,call(C_QuestLog.GetQuestObjectives,q))
    else
        rows=call(AT.GetRankQuestSummonStageLines,q,false)
    end
    return label,state,isa(rows,"table") and #rows>0 or nil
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
-- Current exact source-item association, not proof that the item starts or
-- is consumed by a quest. Intersection with shipped role-2 origins only.
-- Efficient Games Forever quests.enUS.json 1.60.1.71619, CC BY 4.0:
-- SHA256 9dd84094ea7ad4b9d9e1ab779e3b4811ce177de8e8ce80f1652b0bf6a928df9b.
-- 1164 exact numeric links; 145 absent/changed legacy links are excluded.
-- Compact positive pair string avoids duplicating the full origin tables.
local currentSourcePairs=[=[
|735:71|745:54|748:59|889:68|916:74|921:78|938:79|939:80|957:61|962:84|1083:94|1083:248|1208:106|1252:107|1283:118|1284:119|
|1294:121|1325:131|1327:132|1327:135|1353:141|1358:138|1361:139|1362:140|1407:143|1408:144|1410:146|1451:159|1453:149|1518:154|1596:157|1637:160|
|1637:251|1656:252|1922:164|1956:178|1971:184|1987:622|2113:223|2161:230|2161:262|2161:265|2161:453|2187:233|2188:234|2223:123|2252:198|2548:310|
|2563:161|2563:199|2609:274|2610:280|2619:282|2619:420|2625:286|2628:291|2637:298|2637:301|2639:306|2696:320|2712:322|2713:531|2720:329|2722:332|
|2724:333|2760:334|2794:337|2795:346|2806:353|2832:36|2874:373|2885:383|2944:293|2999:400|3016:366|3017:405|3035:407|3081:411|3085:413|3117:417|
|3165:430|3234:439|3234:440|3234:441|3237:444|3238:445|3250:446|3317:460|3318:461|3339:465|3347:469|3353:478|3353:481|3425:491|3460:492|3468:493|
|3495:499|3497:502|3498:508|3506:513|3508:515|3518:525|3521:511|3521:514|3554:521|3660:542|3668:522|3701:550|3706:551|3710:553|3717:560|3718:510|
|3721:563|3898:578|3912:592|3922:607|3985:620|3985:8552|4028:623|4085:210|4429:632|4432:637|4441:647|4453:641|4467:645|4468:646|4472:656|4491:666|
|4502:669|4526:674|4528:702|4529:695|4533:697|4613:708|4614:635|4622:725|4635:723|4635:724|4640:717|4640:793|4647:737|4648:727|4648:728|4649:735|
|4650:736|4654:741|4654:942|4783:763|4823:772|4834:751|4846:777|4850:781|4854:770|4883:830|4883:831|4903:832|4926:819|4995:842|5021:849|5027:853|
|5054:902|5059:868|5060:2282|5068:877|5072:906|5080:890|5080:892|5088:894|5103:885|5138:897|5179:927|5185:921|5186:928|5188:935|5189:930|5190:931|
|5217:941|5219:940|5272:950|5338:957|5352:968|5354:967|5387:993|5388:1046|5391:997|5411:754|5415:758|5416:760|5456:1016|5460:1020|5462:1029|5462:1030|
|5462:1045|5463:1024|5505:1023|5534:129|5539:1052|5547:1028|5588:1067|5594:1060|5619:929|5623:934|5628:1065|5638:1086|5717:1091|5731:1077|5732:1074|5733:1092|
|5738:1079|5738:1080|5799:1111|5800:1112|5802:1114|5804:1117|5806:1119|5806:1120|5807:1122|5826:1118|5827:1106|5838:1136|5846:1145|5849:1179|5850:1146|5852:1183|
|5862:1188|5865:1189|5868:1196|5868:1197|5877:1148|5917:1219|5917:1220|5917:1238|5918:1239|5918:1240|5919:1251|5919:1253|5919:1276|5919:1319|5919:1321|5942:1262|
|5946:1242|5947:1245|5948:1241|5950:1252|5960:1243|5998:1338|6016:1358|6064:2279|6064:2280|6064:2946|6064:2966|6064:2967|6086:1388|6089:1391|6091:1395|6145:264|
|6167:1420|6172:1423|6178:1425|6196:1392|6245:1457|6253:1467|6284:1471|6286:1474|6287:1469|6436:1435|6462:1492|6479:1465|6488:3065|6624:1511|6624:1515|6625:1512|
|6626:1513|6635:1517|6635:1520|6635:92467|6635:94374|6653:1524|6653:1526|6653:94465|6653:94467|6653:97243|6654:1527|6654:94468|6656:1518|6656:1521|6656:94375|6658:829|
|6812:1692|6842:1701|6843:1702|6866:1779|6866:1781|6913:1739|6926:1700|6926:1703|6926:1704|6928:1689|6929:1712|6996:1654|6999:1795|7006:1805|7207:1861|7209:1858|
|7231:1898|7269:1944|7294:1978|7297:55|7297:325|7442:2078|7464:1504|7516:1948|7586:2118|7587:1838|7626:1656|7627:2159|7628:8|7629:2161|7646:2160|7666:2198|
|7667:2200|7668:2201|7668:2339|7674:2205|7715:2239|7735:2241|7766:1535|7767:1534|7768:1536|7811:63|7811:94502|7813:96|7813:94505|7870:2203|7870:2501|7886:2318|
|7886:2338|7887:2340|8046:2359|8051:2458|8070:2439|8070:2440|8149:2561|8155:2520|8523:238|8523:243|8527:864|8528:2661|8584:992|8594:32|8603:2606|8623:351|
|8663:2757|8663:2759|8685:81|8686:2760|8687:392|8687:393|8704:485|8705:2766|8724:2782|9235:2853|9243:2868|9245:2874|9248:2871|9250:2876|9263:2879|9266:2903|
|9283:2926|9306:2942|9321:2933|9323:2937|9326:2945|9328:2944|9329:2941|9331:2943|9362:2947|9362:2948|9362:2949|9364:2962|9368:2972|9370:2978|9371:3002|9436:2938|
|9462:2976|9466:2987|9468:2990|9507:3022|9542:3100|9543:3106|9544:3112|9545:3116|9547:3091|9548:3103|9550:3109|9551:3118|9552:3093|9553:3087|9555:3102|9557:3119|
|9558:3113|9559:3096|9560:3088|9562:3084|9565:3092|9566:3108|9568:3089|9569:3097|9570:3101|9571:3104|9573:3114|9574:3098|9576:3105|9577:3115|9578:3099|9580:3120|
|9581:3094|9606:3126|9618:3123|9620:3125|9621:3127|9628:3122|9978:3161|10005:3181|10005:3182|10022:3201|10283:1359|10327:881|10414:3301|10439:3364|10440:3365|10441:3366|
|10441:6981|10443:3368|10445:3449|10454:3373|10465:3528|10466:3446|10539:3541|10540:3542|10541:3561|10589:3374|10597:91531|10610:3511|10621:3513|10642:3522|10649:3369|10649:3370|
|10678:3562|10679:3564|10680:3563|10681:3565|10682:3523|10695:3568|10699:3520|10738:3621|10757:3628|10789:3629|10789:3630|10789:3632|10789:3633|10789:3634|10789:3635|10789:3637|
|10789:4181|10792:3638|10793:3640|10834:3602|11020:3785|11020:3786|11020:3791|11079:3825|11102:3841|11103:3782|11107:3845|11116:3884|11125:3905|11132:3883|11133:3908|11136:3912|
|11136:3913|11142:3921|11146:3923|11162:3914|11231:4024|11267:4062|11286:4122|11319:4146|11368:4186|11412:4201|11446:4264|11462:4127|11463:4281|11466:4267|11471:3843|11473:4299|
|11522:3961|11522:3962|11568:4292|11617:4005|11668:939|11682:4441|11818:4451|11833:4507|11843:4510|11843:4511|11844:4508|11844:4509|11886:4542|11912:4512|11955:4513|12060:4581|
|12242:4723|12242:4728|12242:4730|12242:4733|12262:4729|12284:4726|12286:4734|12287:4735|12288:4642|12289:4722|12289:4727|12289:4732|12292:4725|12292:4731|12301:2969|12339:4743|
|12346:4763|12350:4762|12368:4771|12437:4765|12438:4808|12445:4810|12472:974|12558:4882|12558:4883|12565:4506|12566:4505|12627:4971|12635:2383|12646:4963|12652:4983|12663:4987|
|12710:5047|12721:5050|12721:5051|12724:5022|12724:5049|12730:4867|12770:5002|12771:5083|12780:5089|12807:5096|12813:5085|12815:5097|12815:5098|12842:5123|12842:5128|12848:5127|
|12891:5245|12906:5165|12907:5158|12922:5157|12923:5160|12928:5163|12942:5151|13140:5202|13156:5206|13186:5216|13186:5229|13187:5219|13187:5231|13188:5222|13188:5233|13189:5225|
|13189:5235|13190:5230|13191:5220|13191:5232|13192:5223|13192:5234|13193:5226|13193:5236|13202:5210|13250:5262|13289:5282|13347:5248|13347:5252|13347:5253|13507:5361|13523:5384|
|13536:5321|13543:5383|13562:5385|13585:5462|13585:5463|13624:5464|13624:5465|13752:5466|13892:5561|13920:5582|14338:4812|14381:5724|14523:5381|14542:5762|14546:5763|14547:5581|
|14628:5514|14628:5538|14644:5801|14644:5802|14649:5843|14650:5844|14651:5847|14872:5861|14872:5862|15042:5901|15042:5903|15044:5902|15044:5904|15044:6389|15208:6001|15209:5721|
|15314:5941|15454:6022|15710:6002|15722:4492|15736:6041|15766:6027|15788:6028|15788:6029|15790:6030|15826:6124|15826:6129|15842:6127|15844:6122|15848:6134|15876:6146|15885:31|
|15885:5061|15908:6085|15911:6064|15913:6084|15914:6061|15916:6088|15917:6062|15919:6083|15920:6082|15921:6063|15922:6101|15923:6102|15998:6181|15998:6281|16114:5441|16115:6261|
|16115:6285|16189:5881|16208:6381|16209:6321|16210:6324|16262:6341|16262:6342|16263:6343|16282:6361|16282:6362|16283:6363|16283:6364|16303:23|16304:24|16305:2|16306:6365|
|16306:6384|16307:6385|16307:6386|16310:6387|16310:6391|16311:6388|16311:6392|16408:824|16408:1918|16603:6481|16662:6501|16782:909|16782:6922|16783:6543|16785:6568|16787:6570|
|16790:6564|16888:6601|16972:6621|16974:5247|16991:6622|16991:6624|17008:6522|17117:6661|17118:6662|17125:6681|17346:6844|17355:1124|17626:7001|17693:7029|17693:7041|17760:7066|
|17781:7067|18152:7383|18356:7498|18357:7499|18358:7500|18359:7501|18360:7502|18361:7503|18362:7504|18363:7505|18364:7506|18401:7507|18422:7490|18423:7495|18489:7509|18513:7508|
|18539:5526|18597:172|18601:7583|18626:7603|18628:7604|18688:7629|18703:7632|18706:7810|18706:7908|18746:7668|18746:8258|18746:97169|18752:7640|18752:97176|18753:7643|18753:7648|
|18753:97180|18753:97182|18769:7649|18770:7650|18792:7644|18804:7647|18818:7631|18819:7639|18904:7003|18950:7704|18972:7738|19003:7781|19016:7785|19016:85442|19020:7732|19036:7843|
|19338:7926|19802:8183|19850:8149|19851:8150|20310:1480|20401:8285|20461:8308|20463:8314|20464:8315|20467:8313|20604:8373|20605:8322|20644:8446|20741:8470|20742:8471|21144:8481|
|21220:8791|21221:8801|21315:8746|21315:8762|21315:79492|21315:79495|21533:8859|21534:8857|21535:8858|21545:8860|21545:8861|21920:8898|21921:8897|21925:8899|21926:8900|21946:8924|
|21983:8948|21984:8970|21985:8922|21986:9015|21986:9018|21986:84189|22047:8952|22047:8953|22047:8955|22047:8956|22047:8957|22047:8959|22047:9016|22047:9017|22047:9019|22047:9020|
|22047:9021|22047:9022|22047:9030|22047:84179|22047:84180|22047:84181|22047:84182|22047:84183|22047:84185|22047:84187|22047:84188|22047:84190|22047:84191|22047:84192|22047:84193|22047:84194|
|22047:97413|22047:97449|22048:8994|22049:8966|22049:8989|22050:8967|22050:8990|22051:8968|22051:8991|22052:8969|22056:8995|22115:8929|22115:8930|22115:8977|22115:8978|22139:8946|
|22264:8901|22265:8902|22382:8923|22432:9051|22520:9120|22595:9154|22723:9247|22727:9250|22932:9295|22944:9302|22945:9299|22948:9304|22949:9292|22950:9310|23180:9325|23181:9326|
|23182:9330|23183:9331|23250:9364|190186:65603|190187:65604|206159:76156|206176:76160|206344:76240|209693:78916|209748:78089|209748:78090|209748:78092|209800:78093|209836:78088|210713:95885|211272:78830|
|211452:78917|211814:79090|212792:79442|212792:96016|212982:79365|213565:93176|215441:79939|216610:79945|217350:80324|217351:80325|217609:80453|217737:80454|219929:81766|220170:81790|220216:81919|221363:82083|
|221519:82135|226698:84211|227285:84212|227687:84318|227911:84377|228680:84555|228692:84550|228693:84549|235472:86927|235509:86812|235510:86813|235518:86814|238449:88812|238501:89013|238501:91608|239609:89470|
|246683:91568|246770:91538|246770:91547|246778:91548|247238:91685|247826:91740|247857:91741|247862:91746|247963:91770|247970:91772|248975:92959|250725:92009|251522:92415|251522:95161|251780:92446|251941:92479|
|251942:92480|251961:92459|251961:97287|253152:92579|253152:92701|253247:86585|253666:92683|254545:92742|254552:92751|254553:92752|254553:92753|254584:92840|255155:92910|255403:92894|255941:93041|256057:93045|
|257685:93226|257685:93227|257685:94873|257808:93197|257809:93269|258661:93062|259229:93546|259268:93547|260237:93606|260518:93678|263029:93830|263491:93948|263930:93971|263931:95147|263973:93976|264163:94013|
|265065:94480|265066:94481|265476:94490|265732:94497|265747:94499|265750:95418|265750:95420|265772:94500|265782:94491|265810:94737|265837:94891|265837:94894|266158:94792|266161:94843|266253:94863|266254:94864|
|266426:94884|266428:94892|266428:94893|266891:94929|267079:90647|267079:92169|267079:92833|267137:94973|267138:94980|267178:94618|267244:94999|267256:94887|267263:94928|267272:94978|267298:94979|268035:94997|
|268036:94998|268359:95126|268421:95148|268505:95165|268516:95181|268518:97289|268521:95163|268540:95195|268579:95189|268582:79366|268646:94907|268647:95267|268705:95278|268805:95472|268810:95327|268816:95330|
|268824:95293|269000:95198|269718:95495|269944:93747|269990:95642|269997:95615|269998:95611|270301:93521|270339:95798|270340:95786|270436:95803|270896:95816|270896:95819|270901:95809|271639:95955|271770:95925|
|271777:95983|271777:96103|271779:95986|271779:96105|271822:95957|271879:96003|271882:96018|271992:96060|272126:96082|272313:93161|272925:92612|272977:94479|272977:96796|273015:96241|273296:96435|273323:95316|
|273659:96294|273798:94832|273799:96077|273801:96302|273845:96131|273845:96321|273852:92644|273857:96303|274077:96337|274162:96301|274268:96391|274373:95273|274411:92591|274411:92592|274414:95379|274483:79358|
|274483:79361|274725:96529|274795:92101|274795:92102|274795:93510|274795:93551|274795:93567|274795:96550|274795:96561|274981:95066|275019:96628|275019:96659|275022:96652|275521:95204|275646:96676|275706:96784|
|275706:96785|275722:96876|275723:96877|275730:96603|275903:92020|275957:96971|275991:96979|275994:95315|275998:96991|276064:96998|276064:96999|276065:95144|276066:95059|276066:95062|276067:93443|276067:94841|
|276067:94895|276067:94930|276068:95219|276099:97001|276099:97007|276101:95988|276145:97010|276614:97177|276782:84213|276785:97185|277119:97220|277154:96265|277158:97234|277198:97222|277329:97257|277505:97263|
|277507:92458|277507:96984|277556:97270|277557:99233|277558:99234|277566:97275|277915:86574|277973:86611|277973:86612|277974:97332|278051:86614|278194:97536|278398:86613|278543:92872|278836:97883|279020:97891|
|279045:97914|279274:98027|279275:98028|279291:98046|279331:98065|279378:98067|279380:86667|279386:98059|279390:98071|279394:98094|279395:98095|279469:92434|279481:98156|279589:98189|279595:98190|279924:98209|
|279935:91775|279937:86784|279996:98216|280042:98223|280099:98240|280390:87451|280392:98300|280394:98310|280403:98313|280430:98323|280438:97288|281030:98423|281139:98435|281142:96138|281143:96137|281145:79363|
|281147:79362|281229:96084|281240:98459|281243:98461|281327:97292|281330:98471|281371:98477|282065:98545|282338:98574|282346:98575|282380:98576|282400:98581|282416:92481|282418:92484|282419:92532|282420:92485|
|282421:92482|282422:92483|282423:98601|283389:79677|284660:98830|286069:99073|286104:99101|286176:99134|286355:99158|287958:98823|287959:98824|287992:95599|
]=]
local function currentSourceAssociation(item,qid)
    return id(item) and id(qid)
        and currentSourcePairs:find("|"..item..":"..qid.."|",1,true)~=nil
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
    local links,sourceOnly={},{}
    for qid in pairs(refs or {}) do if id(qid) then links[qid]=true end end
    if id(oldQuest) then links[oldQuest]=true end
    if purpose then
        links[purpose.qid]=true
        for _,qid in ipairs(purpose.rewardOrigins or {}) do links[qid]=true end
        -- An ordinary conflicting instant item identity is not proof of
        -- the selected bag item. Exact bag/tooltip IDs remain sufficient
        -- while the optional item metadata is merely unavailable.
        if purpose.rewardOrigins and (not clean(reported) or id(reported) and reported~=item) then return end
    end
    local starter=field(info,"questID")
    if id(starter) and (questItem or isa(field(info,"isActive"),"boolean")) then links[starter]=true end
    local origins=AT.ForeverQuestItemOrigins and AT.ForeverQuestItemOrigins[item]
    -- Some native source/tool items are not flagged as quest-class items.
    -- Import only exact current positive associations for display; never
    -- expand reward-only items or change native bag gesture eligibility.
    if isa(origins,"table") then
        for qid,role in pairs(origins) do
            if clean(role) and role==2 and not links[qid] and currentSourceAssociation(item,qid) then
                links[qid]=true;sourceOnly[qid]=true
            end
        end
    end
    local summonOnly,summonState={},{}
    local summon=summonRefs(item)
    -- This is display-only: no gesture link is added, and ordinary crafting
    -- commodities remain unannotated unless a real matching quest is held.
    if summon and currentSummonBuild() then
        for q,ref in pairs(summon) do
            local label,state,pending=summonStatus(q,ref)
            if questItem or sameClass or purpose or state=="active" or links[q] then
                summonState[q]={label=label,state=state,pending=pending,ref=ref}
                if not links[q] then links[q]=true;summonOnly[q]=true end
            end
        end
    end
    if not (questItem or sameClass or purpose or next(links)) then return end
    local direct=AT.GetForeverObjectiveQuests and AT.GetForeverObjectiveQuests(item)
    local rows,active,unfinished,unknown,associatedHeld={ },false,false,false,false
    local summonPending,summonHeld,summonAction,summonGroupOnly
    for qid in pairs(links) do
        local role=origins and origins[qid]
        if purpose and qid==purpose.qid and purpose.role then role=purpose.role end
        if purpose and purpose.rewardOrigins then
            for _,origin in ipairs(purpose.rewardOrigins) do if qid==origin then role=1;break end end
        end
        local required=direct and direct[qid]==true or role==3
        local ss=summonState[qid]
        local label,state=questStatus(qid)
        if summonOnly[qid] and ss then label,state=ss.label,ss.state end
        if ss and ss.state=="active" then
            summonHeld=true
            if ss.pending then
                summonPending=true
                local group=ss.ref.step.group==true or ss.ref.step.mode=="ritual"
                if summonGroupOnly~=false then summonGroupOnly=group end
                if not summonAction or qid<summonAction.qid then
                    summonAction={qid=qid,text=ss.ref.step.action}
                end
            end
        end
        if state=="active" and (required or role==2 and not sourceOnly[qid] or selectedRef(selected,qid) and role~=1 or
                field(info,"isActive")==true and starter==qid) then
            active=true
        elseif state=="active" and sourceOnly[qid] then associatedHeld=true
        elseif state=="future" and role~=1 then unfinished=true
        elseif state=="unknown" then unknown=true end
        local relation=required and "Required for " or summonOnly[qid] and "Encounter item for " or sourceOnly[qid] and "Quest item for "
            or role==1 and "Reward from " or role==2 and "Provided by "
            or id(starter) and starter==qid and field(info,"isActive")==false and "Starts " or "Quest: "
        rows[#rows+1]={qid=qid,state=state,text=relation..(summonOnly[qid] and summonQuestTitles[qid] or tooltipTitle(qid,item)).." (#"..qid.."): "..label}
    end
    local priority={active=1,future=2,unknown=3,done=4}
    table.sort(rows,function(a,b)
        if priority[a.state]~=priority[b.state] then return priority[a.state]<priority[b.state] end
        return a.qid<b.qid
    end)
    local hasUse,spell=itemUse(item)
    local finishedMallet=purpose and purpose.mallet and call(AT.GetGahzrillaMalletStage)=="finished"
    local state,reason="Maybe","Keep until its remaining use is known."
    if active or field(info,"isActive")==true then
        state,reason="Yep!","Keep: you have an active use for this item."
    elseif purpose and purpose.functional and not finishedMallet then
        state,reason="Yep!","Keep: remains useful even after the quest is turned in."
    elseif finishedMallet then
        reason="You already carry the finished mallet; keep this precursor only if you want a spare."
    elseif summonPending then
        if summonGroupOnly then
            reason="Keep until the group encounter is resolved; another member may supply the item."
        else
            state,reason="Yep!","Keep for the pending quest encounter. If already activated, finish the encounter before deciding."
        end
    elseif summonHeld then
        reason="Keep while the linked encounter quest is in your log; this item may still be needed."
    elseif associatedHeld then
        reason="Keep while the linked quest is in your log; its remaining use is not known."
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
    local detail=purpose and purpose.text or summonAction and ("If needed: "..summonAction.text) or spell and ("Use: "..spell)
    return item,state,reason,detail,rows,selected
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
-- Current stock bags allocate every live button in Items and the exact
-- BaseContainerFrameMixin iterator yields indices 1..GetBagSize(). Only
-- this positive ordinary current receipt can omit legacy global probes.
local function stockItemsReceipt(frame)
    local base=_G.BaseContainerFrameMixin
    if not isa(base,"table") or type(issecurevariable)~="function" then return end
    local ok,receipt=pcall(function()
        local provider=base.EnumerateValidItems
        if not isa(provider,"function") or not clean(frame.EnumerateValidItems) or frame.EnumerateValidItems~=provider
            or call(frame.IsForbidden,frame)~=false or call(frame.CanBeAccessedInContext,frame)~=true then return end
        local name=call(frame.GetName,frame)
        if not isa(name,"string") or name~="ContainerFrameCombinedBags" and not name:match("^ContainerFrame%d+$")
            or not clean(_G[name]) or _G[name]~=frame or call(issecurevariable,base,"EnumerateValidItems")~=true
            or call(issecurevariable,frame,"EnumerateValidItems")~=true then return end
        local items,sizeGetter=frame.Items,frame.GetBagSize
        if not isa(items,"table") or not isa(sizeGetter,"function") then return end
        local count=call(sizeGetter,frame)
        if not isa(count,"number") or count<=0 or count>=160 or count%1~=0 then return end
        return {base=base,provider=provider,name=name,items=items,sizeGetter=sizeGetter,count=count,seen={}}
    end)
    if ok then return receipt end
end
local function stockItemsComplete(frame,receipt,count,valid,finished)
    if not receipt or not valid or not finished or count~=receipt.count
        or call(frame.IsForbidden,frame)~=false or call(frame.CanBeAccessedInContext,frame)~=true then return false end
    local ok,complete=pcall(function()
        if not clean(frame.Items) or frame.Items~=receipt.items or not clean(frame.GetBagSize) or frame.GetBagSize~=receipt.sizeGetter
            or call(receipt.sizeGetter,frame)~=count or not clean(frame.EnumerateValidItems) or frame.EnumerateValidItems~=receipt.provider
            or not clean(_G.BaseContainerFrameMixin) or _G.BaseContainerFrameMixin~=receipt.base
            or not clean(receipt.base.EnumerateValidItems) or receipt.base.EnumerateValidItems~=receipt.provider
            or call(frame.GetName,frame)~=receipt.name or not clean(_G[receipt.name]) or _G[receipt.name]~=frame
            or call(issecurevariable,receipt.base,"EnumerateValidItems")~=true or call(issecurevariable,frame,"EnumerateValidItems")~=true then return false end
        -- A native cache read can synchronously recycle a row. Do not
        -- suppress the legacy fallback unless all current members were
        -- actually witnessed in this single ordinary native iteration.
        for i=1,count do
            local button=receipt.items[i]
            if not isa(button,"table") or not receipt.seen[button] then return false end
        end
        return true
    end)
    return ok and complete==true
end
local function refreshButtons()
    visibleButtons=setmetatable({},{__mode="k"})
    if enabled() then
        local function visit(button)
            if not clean(button) or not button then return end
            if visibleButtons[button] then return true end
            if not positivelyVisible(button) then return end
            visibleButtons[button]=true;paint(button)
            return true
        end
        local function each(frame)
            if not frame or not positivelyVisible(frame) then return end
            local receipt=stockItemsReceipt(frame)
            if receipt then
                local ok,iter,state,key=pcall(receipt.provider,frame)
                if ok and isa(iter,"function") and clean(state) and clean(key) then
                    local count,proof,finished=0,state==frame and key==0,false
                    for _=1,160 do
                        local valid,nextKey,button=pcall(iter,state,key)
                        if not valid or not clean(nextKey) then break end
                        if nextKey==nil then finished=clean(button) and button==nil;break end
                        local visited
                        if clean(button) then
                            local safe,result=pcall(visit,button)
                            if not safe then break end
                            visited=result
                        end
                        count=count+1
                        if proof and nextKey==count and isa(button,"table") and visited==true then receipt.seen[button]=true else proof=false end
                        key=nextKey
                    end
                    if stockItemsComplete(frame,receipt,count,proof,finished) then return end
                end
            elseif type(frame.EnumerateValidItems)=="function" then
                -- Legacy or adapter-specific iterators retain their current
                -- ordinary scan and fallback; no foreign completeness guess.
                pcall(function() for _,item in frame:EnumerateValidItems() do visit(item) end end)
            end
            local name
            if receipt and (call(frame.IsForbidden,frame)~=false or call(frame.CanBeAccessedInContext,frame)~=true) then
                if clean(_G[receipt.name]) and _G[receipt.name]==frame then name=receipt.name end
            else name=call(frame.GetName,frame) end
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

-- Inspect one ordinary current native objective packet. The exact
-- explicit/link identity still wins across the entire packet; only the
-- existing localized name fallback may use a name-only row. Never read a
-- second potentially changed packet or cache a native row across hovers.
-- These hints never feed the discard classifier.
local function matchNativeObjective(item,itemName,objectives)
    if not kind(objectives,"table") then return false,false end
    local canName=kind(itemName,"string") and itemName~=""
    local named=false
    for _,obj in pairs(objectives) do
        if field(obj,"type")=="item" then
            local explicit=field(obj,"itemID") or field(obj,"itemId")
            if id(explicit) and explicit==item then return true,false end
            local label=field(obj,"text")
            if kind(label,"string") then
                if label:find("|Hitem:",1,true) then
                    for raw in label:gmatch("|Hitem:(%d+)") do
                        if tonumber(raw)==item then return true,false end
                    end
                elseif canName and not named and not id(field(obj,"itemID")) then
                    label=label:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
                    label=label:gsub("^%s*%d+%s*/%s*%d+%s+","")
                        :gsub("%s*[:(]?%s+%d+%s*/%s*%d+%)?%s*$","")
                        :gsub("^%s+",""):gsub("%s+$","")
                    if label==itemName then named=true end
                end
            end
        end
    end
    return false,named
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
        local explicit,named=matchNativeObjective(item,itemName,call(C_QuestLog.GetQuestObjectives,qid))
        if explicit then register(qid)
        elseif named then textMatches[qid]=true end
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
