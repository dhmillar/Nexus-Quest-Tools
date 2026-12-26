-- Read-only Dungeon Browse evidence. Use the same source, progression
-- and XP providers as Quest Search, without granting a new Pin action.
local _,AT=...
local floor,abs=math.floor,math.abs
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function get(t,k) if plain(t) and type(t)=="table" and plain(t[k]) then return t[k] end end
local function call(f,...)
    if type(f)=="function" then
        local ok,v=pcall(f,...)
        if ok and plain(v) then return v end
    end
end
local function id(n) return plain(n) and type(n)=="number" and n>0 and n<2147483648 and n%1==0 and n end
local function text(v) return plain(v) and type(v)=="string" and #v<=280 and v:find("%S") and v or nil end
local function xy(v) return plain(v) and type(v)=="number" and v>0 and v<1 end
local function showXP(n)
    return tostring(floor(n)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
end
local stateText={completed="Completed",ready="Ready to turn in",failed="Failed",
    in_progress="Accepted · In progress",unavailable="In log · unavailable",not_completed="Not completed",unknown="Progress unknown"}
local paths={hard_all="Required",hard_any="One of these",sequence="Recorded order",breadcrumb="Breadcrumb"}
local importance={hard_all=1,hard_any=2,sequence=3,breadcrumb=4}
local function chart(n) return id(n) and text(get(call(C_Map and C_Map.GetMapInfo,n),"name")) end
local priority={current=1,recorded=2,npc_offer_area=3,object_offer_area=3,item_source_area=4,area=5,lead=6}
local function addPickup(out,x)
    if not x then return end
    for _,g in ipairs(out) do
        if g.map==x.map and g.x and x.x and (g.npc and g.npc==x.npc or g.name==x.name) and abs(g.x-x.x)+abs(g.y-x.y)<.004 then return end
    end
    out[#out+1]=x
end
function AT.GetDungeonDossierPickups(quest,live,allowPreview,allowRecordedContact)
    local locations={}
    if not id(quest) then return locations,"missing" end
    local map,kind=get(live,"map"),get(live,"kind")
    local area=chart(map)
    local name=text(get(live,"actor"))
    if area and kind=="point" and name and xy(get(live,"x")) and xy(get(live,"y")) then
        addPickup(locations,{map=map,name=name,area=area,x=live.x,y=live.y,source="current"})
    elseif area and (kind=="area" or kind=="lead") then
        addPickup(locations,{map=map,name=name,area=area,source=kind})
        -- An exact current repeat dialog authenticates the pickup area.
        -- Do not decorate it with a historical contact's coordinates.
        if get(live,"repeatPickup") then return locations end
    end
    local proof=call(AT.GetLevelGuideQuestSearchGivers,quest,allowPreview==true,allowRecordedContact==true)
    local current=call(UnitGUID,"player")
    if current and get(proof,"owner")==current then
        for _,g in ipairs(get(proof,"options") or {}) do
            local gm,gn,x,y=get(g,"map"),text(get(g,"name")),get(g,"x"),get(g,"y")
            local title=chart(gm)
            if title and gn and id(get(g,"npc")) and xy(x) and xy(y) then
                addPickup(locations,{map=gm,name=gn,area=title,npc=g.npc,x=x,y=y,
                    source=get(g,"source")=="current" and "current" or "recorded"})
            end
        end
    end
    table.sort(locations,function(a,b)
        if a.source~=b.source then return priority[a.source]<priority[b.source] end
        if a.area~=b.area then return a.area<b.area end
        if a.name~=b.name then return (a.name or "")<(b.name or "") end
        if a.map~=b.map then return a.map<b.map end
        if a.x~=b.x then return (a.x or 0)<(b.x or 0) end
        return (a.y or 0)<(b.y or 0)
    end)
    local preview=allowPreview and #locations==0 and current and get(proof,"owner")==current and get(proof,"npcOfferPreview")
    local localProof=#locations==0 and current and get(proof,"owner")==current
    return locations,get(proof,"reason") or "missing",preview,
        localProof and allowPreview and get(proof,"objectPreview"),
        localProof and allowRecordedContact and get(proof,"recordedMissingContact")
end
-- Item-start evidence is distinct from NPC offers and loot objectives.
-- The packed table alone is not authority: a declared item has to agree
-- with the exact Forever starter witness or the live-only witness set.
local function itemStarter(q,result,liveRow,reason,who)
    if reason~="item" or not id(q) or not who or get(liveRow,"dungeonCatalogState")=="restricted" then return end
    local faction=call(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    local version,build
    if type(GetBuildInfo)=="function" then
        local ok
        ok,version,build=pcall(GetBuildInfo)
        if not (ok and plain(version) and plain(build)) then return end
        build=tonumber(build)
    end
    local locale=call(GetLocale)
    local currentOnly=build==71542 or build==71619
    if not (side and version=="1.60.1" and (currentOnly or build==71139 or build==71309 or build==71346)
        and (locale=="enUS" or locale=="enGB")) then return end
    local raw=get(AT.LevelGuideItemStarts,q)
    local witness=get(get(AT.NQTDB,"ItemStarterWitnesses"),q)
    local camp=get(get(AT.NQTDB,"QuestSearchTradeCampEvidence"),q)
    local signed=id(get(witness,1)) or id(get(camp,2))
    local rawItem=id(get(raw,1))
    local sideOnly=get(raw,3)
    if sideOnly and sideOnly~=side then return end
    if (q==2198 or q==4264 or q==92752 or q==92753) and side~=1
        or q==6564 and side~=2 then return end
    if not signed and rawItem and get(AT.LiveOnlyItemStarterWitnesses,rawItem)==q then signed=rawItem end

    -- A verified carried phase may settle an intentionally shared item,
    -- without giving other phases any historical or NPC-source authority.
    local stamp=get(result,"levelingOfferIdentity")
    local reported=get(get(result,"carriedStarts"),q)
    local carried=liveRow and get(liveRow,"confirmed")==true and get(liveRow,"status")=="Pick up"
        and get(liveRow,"eligible")==true and not (liveRow.held or liveRow.locked or liveRow.journeyUnavailable
            or liveRow.journeyFailed or get(get(result,"pendingAccepted"),q) or get(get(result,"hiddenQuestIDs"),q))
        and get(stamp,"owner")==AT.char and get(stamp,"guid")==who and get(stamp,"faction")==faction
        and get(stamp,"level")==get(result,"level") and get(stamp,"level")==call(UnitLevel,"player")
        and id(get(stamp,"rawMapID")) and get(stamp,"rawMapID")==call(C_Map and C_Map.GetBestMapForUnit,"player")
        and id(reported) and reported==get(liveRow,"journeyCarriedStartItem")
        and (not signed or reported==signed) and (not rawItem or reported==rawItem)
        and call(AT.RecheckLevelGuideCarriedStarter,q,reported)==true
    -- The current build can prove an exact starter in a bag now. It does
    -- not authenticate historical drops, coordinates, or known non-carried items.
    -- 71619 restores the exact current carried-item path. A positively
    -- archived witness may also describe the historical item, not a live
    -- start, acquisition route, or evidence that startItemId means pickup.
    local priorItem=build==71619 and not carried and signed~=nil
    if currentOnly and not carried and not priorItem then return end
    if not signed and carried then signed=reported end
    if not signed or rawItem and signed~=rawItem then return end
    local displayName=text(call(C_Item and C_Item.GetItemNameByID,signed))
        or (currentOnly and text(call(GetItemInfo,signed))) or text(get(AT.ForeverQuestItemNames,signed))
    local name=displayName or ("Item #%d"):format(signed)
    local sources={}
    if currentOnly and carried then
        local slots=call(AT.GetLevelGuideFreeSlots,C_QuestLog,result)
        return {id=signed,name=name,sources=sources,carried=true,space=not not id(slots),
            missingName=not displayName}
    end
    local label=text(get(witness,4))
    local area=text(get(witness,5))
    local points={}
    local typedWitness=id(get(witness,1))==signed and (get(witness,2)==1 or get(witness,2)==2)
        and id(get(witness,3)) and label
    local creatures=get(AT.QuestMobData,"creatures")
    -- Source coordinates are recorded loot-window interaction samples,
    -- not a fixed mob or spawn. Only exact source IDs, names, faction and
    -- chart are admitted; the in-panel marker is always approximate.
    if priorItem and rawItem==signed then
        for _,r in ipairs(get(raw,2) or {}) do
            local map,x,y,kind,entity,n,territory=get(r,1),get(r,2),get(r,3),get(r,5),
                get(r,6),text(get(r,7)),get(r,9)
            local confirmed=kind==1 and id(entity) and n and get(get(creatures,entity),1)==n
                or typedWitness and kind==get(witness,2) and entity==get(witness,3) and n==label
            local name=chart(map)
            if confirmed and name and xy(x) and xy(y)
                and (territory==nil or territory==0 or territory==side) and #points<8 then
                addPickup(points,{map=map,x=x,y=y,name=n,area=name,npc=kind==1 and entity or nil,
                    source="item_source_area",sourceBuild=71139})
            end
        end
    end
    if id(get(witness,1))==signed and (get(witness,2)==1 or get(witness,2)==2) and label then
        sources[1]=label..(area and (" · "..area) or "")
    else
        local creatures=get(AT.QuestMobData,"creatures")
        local seen={}
        for _,r in ipairs(get(raw,2) or {}) do
            local unit,n=get(r,6),text(get(r,7))
            local where=text(get(r,8))
            local territory=get(r,9)
            -- Only exact creature identities. Do not guess points, a
            -- generic map, or an entity from a vague descriptive source.
            local value=n and (n..(where and (" · "..where) or ""))
            if value and get(r,5)==1 and id(unit) and get(get(creatures,unit),1)==n
                and (territory==nil or territory==0 or territory==side) and not seen[value] and #sources<3 then
                seen[value]=true;sources[#sources+1]=value
            end
        end
    end
    if q==4264 and signed==11446 and side==1 and #sources==0 then
        -- Same Blizzard Forever attunement witness used by the picker.
        -- It reports only an enemy family and the dungeon.
        sources[1]="Anvilrage dwarves · Blackrock Depths"
    end
    table.sort(sources)
    local slots=carried and call(AT.GetLevelGuideFreeSlots,C_QuestLog,result)
    return {id=signed,name=name,sources=sources,carried=carried==true,space=not not (carried and id(slots)),
        priorItem=priorItem,points=points,starterRoleUnverified=priorItem and not typedWitness and #points==0 or nil}
end

function AT.GetDungeonDossierPickupText(g,reason,item)
    if g and g.source=="object_offer_area" then
        return "Object area (approx.)\nObject: "..g.name.." · "..g.area..". Pickup unconfirmed."
    elseif g and g.source=="npc_offer_area" then
        return "Quest giver area (approx.)".."\n"
            ..g.name.." · "..g.area..". Check availability."
    elseif g and g.source=="item_source_area" then
        return "Item area (approx.)\n"..g.name.." · "..g.area
            ..(item and ("\nItem: "..item.name) or "")..". Not an exact spawn or live pickup."
    elseif g and g.x then
        return ("%s: %s\n%s (%.1f, %.1f)"):format(g.source=="current" and "Current pickup" or "Pickup location",
            g.name,g.area,100*g.x,100*g.y)
    elseif g then
        return (g.source=="lead" and "Possible pickup: " or "Pickup area: ")..g.area
            ..(g.name and (" · "..g.name) or "").."\nExact location unavailable"
    elseif item then
        local lines={(item.starterRoleUnverified and "Possible quest-start item: "
            or item.priorItem and "Starting item: " or "Starting item: ")..item.name}
        if item.carried then
            lines[#lines+1]=item.space and "In your bags. Open it to review the quest offer."
                or "In your bags. Check quest-log space before taking it."
        elseif #item.sources>0 then
            lines[#lines+1]="Item location: "..table.concat(item.sources," / ")
        else
            lines[#lines+1]="Item location unavailable."
        end
        return table.concat(lines,"\n")
    elseif reason=="checkingLog" then return "Checking quest log"
    elseif reason=="associated_item" then return "Related quest item. Pickup unknown."
    elseif reason=="item" then return "This quest starts from an item."
    elseif reason=="object" then return "This quest starts at an object. Location unavailable."
    elseif reason=="faction" or reason=="restricted" then return "Pickup unavailable for this character."
    else return "Pickup location unavailable." end
end
local function prepare(cache,result,who,place)
    if cache.result~=result or cache.owner~=AT.char or cache.guid~=who or cache.place~=place then
        cache.result,cache.owner,cache.guid,cache.place=result,AT.char,who,place
        cache.snapshot=call(AT.GetLevelGuideQuestSearchSnapshot)
        cache.xp,cache.xpPrepared=nil,nil
        cache.root,cache.chain,cache.picked,cache.livePhase=nil,nil,nil,nil
    end
end
local function scopedPhase(row)
    local status=text(get(row,"dungeonCatalogText"))
    if status=="In progress" and get(row,"held")==true then return "Accepted · In progress" end
    return status
end
-- Display-only progress annotations. The planning state remains the
-- existing dungeon census; unknown history does not become Not completed.
function AT.GetDungeonDossierProgressBadge(q,phase,captionText,place,result)
    if not q then return end
    if get(q,"held")==true then
        if get(q,"journeyFailed")==true or captionText=="Quest failed" then return "Held · Failed"
        elseif get(q,"journeyUnavailable")==true or captionText=="In log · unavailable" then return "Held · Unavailable" end
        if phase=="ready" then return "Held · Ready"
        elseif phase=="inProgress" then
            return captionText and captionText:find("gated",1,true) and "Held · Gated" or "Held · In log"
        elseif phase=="failed" then return "Held · Failed"
        elseif phase=="restricted" or phase=="unavailable" then return "Held · Unavailable" end
        return "Held · Check status"
    elseif phase=="completed" then return "Completed" end
    local quest=id(get(q,"id"))
    local stamp=get(result,"levelingOfferIdentity")
    local current=quest and rawequal(get(stamp,"owner"),AT.char) and get(stamp,"guid")==call(UnitGUID,"player")
        and get(stamp,"faction")==call(UnitFactionGroup,"player") and get(stamp,"level")==call(UnitLevel,"player")
    local notStarted=phase=="available" or phase=="waiting"
        or get(q,"dungeonHistoryKnown")==true
        or current and (get(get(result,"completed"),quest)==false
            or get(get(get(place,"dungeonCatalogFacts"),quest),"done")==false)
    if notStarted then
        if phase=="available" then return "Not started · Ready"
        elseif phase=="waiting" then return "Not started · Log"
        elseif phase=="locked" then return "Not started · Locked"
        elseif phase=="restricted" or phase=="ineligible" then return "Not started · Gated" end
        return "Not started"
    end
    return "Progress unknown"
end
local function displayProgress(node,scoped,status)
    -- The chain may be redrawn while a different step has focus.
    -- A stale Quest Search snapshot cannot overrule the dossier check.
    if status=="Current phase not verified" then return "In log · Quest progress unavailable" end
    if get(scoped,"held")==true then
        if status=="Ready to turn in" then return "Held · Ready to turn in"
        elseif status=="Failed" or status=="Quest failed" then return "Held · Failed"
        elseif status=="In log · unavailable" or status=="Unavailable" then return "Held · Unavailable" end
        return "Held · In progress"
    end
    if status=="Completed" then return "Completed" end
    if node and (node.status=="ready" or node.status=="in_progress" or node.status=="failed" or node.status=="unavailable") then
        local labels={ready="Ready to turn in",in_progress="In progress",failed="Failed",unavailable="Unavailable"}
        return "Held · "..(labels[node.status] or status or "Progress unknown")
    end
    if node and node.status=="not_completed" then
        return status=="Not completed" and "Not started" or "Not started · "..(status or "Offer unconfirmed")
    elseif node and node.status=="unknown" then
        return status=="Progress unknown" and status or "Progress unknown · "..(status or "Offer unconfirmed")
    end
    return status
end
local function historicalObjectPickup(q,node,place,reason,who)
    -- Only the exact source-backed, already reviewed giver tuple may
    -- supply a historical approximate point. No quest-item conflation.
    local version,build
    if type(GetBuildInfo)=="function" then local ok;ok,version,build=pcall(GetBuildInfo);if not ok then return end end
    if not (reason=="object" and plain(version) and version=="1.60.1" and plain(build)
        and tonumber(build)==71619 and call(UnitGUID,"player")==who and text(node.title)) then return end
    local faction=call(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    local definition=get(AT.ForeverLevelGuideQuests,q)
    if not (side and get(definition,9)==node.title and call(AT.QuestCatalogRaceAllows,get(definition,5),nil,side)==true) then return end
    local base=AT.NQTDB
    local rows={}
    for _,set in ipairs({AT.LevelGuideQuestGivers or {},AT.LevelGuideMoreOffers or {},get(base,"Starts") or {}}) do
        for _,r in ipairs(get(set,q) or {}) do
            local map,x,y,sideOf,entity,n,kind=get(r,1),get(r,2),get(r,3),get(r,4),get(r,5),text(get(r,6)),get(r,7)
            local area=chart(map)
            if kind==1 and (sideOf==0 or sideOf==side) and area and id(entity) and n and xy(x) and xy(y)
                and call(AT.MatchLevelGuideRecordedObject,q,node.title,{map=map,x=x,y=y,entity=entity,name=n},side)==entity then
                addPickup(rows,{map=map,x=x,y=y,name=n,area=area,source="object_offer_area"})
            end
        end
    end
    if #rows==0 then
        -- Authored multiple-site record intentionally has no coordinates.
        local w=get(AT.LevelGuideWorldStartAreas,q)
        local area=chart(get(w,1))
        if area and (get(w,2)==0 or get(w,2)==side) and text(get(w,3)) then
            addPickup(rows,{map=w[1],area=area,name=w[3],source="object_offer_area"})
        end
    end
    if #rows>0 then return rows end
end
local function priorNpcOffer(q,node,who)
    local g=call(AT.GetDungeonDossierPriorRecordedOffer,q)
    if not (get(g,"priorPreview")==true and get(g,"sourceBuild")==71542 and get(g,"quest")==q
        and get(g,"title")==node.title and get(g,"owner")==who and rawequal(get(g,"character"),AT.char)
        and get(g,"recordedDungeon")==true and id(get(g,"actor")) and id(get(g,"map"))
        and chart(g.map)==get(g,"area") and xy(get(g,"x")) and xy(get(g,"y")) and text(get(g,"name"))) then return end
    return {{map=g.map,x=g.x,y=g.y,name=g.name,area=g.area,npc=g.actor,source="npc_offer_area",sourceBuild=71542}}
end
local function buildChain(q,cache,place)
    if cache.root==q and cache.chain then return cache.chain end
    local chain=call(AT.GetLevelGuideQuestSearchChain,q,cache.snapshot)
    local filtered={list={},byID={},incoming={},coverage=get(chain,"chainCoverage"),cycle=get(chain,"hasCycle"),
        characterSide=get(chain,"characterSide")}
    for _,row in ipairs(get(chain,"nodes") or {}) do
        local n=id(get(row,"id"))
        if n and get(row,"source")~="internal" then
            local t={id=n,title=text(row.title) or ("Quest #"..n),status=stateText[row.status] and row.status or "unknown",
                depth=id(get(row,"depth")) or 0,zone=text(get(row,"zoneLabel")),source=get(row,"source")}
            -- The same graph may include unrelated zones, classes, or
            -- another dungeon. Only this dungeon's own census owns a
            -- phase override; a generic chain edge grants no availability.
            local scoped=call(AT.GetDungeonBrowseCatalogRow,place,n)
            t.dungeonScopeStatus=scopedPhase(scoped)
            filtered.byID[n]=t;filtered.list[#filtered.list+1]=t
        end
    end
    for _,edge in ipairs(get(chain,"edges") or {}) do
        if paths[edge.kind] and filtered.byID[edge.from] and filtered.byID[edge.to] then
            local t=filtered.incoming[edge.to] or {};filtered.incoming[edge.to]=t
            t[#t+1]={from=edge.from,kind=edge.kind,group=edge.group,
                optionSide=get(edge,"optionSide"),targetSide=get(edge,"targetSide")}
            if edge.kind=="hard_any" then
                filtered.byID[edge.from].earnedAlternative=true
                filtered.byID[edge.to].earnedAlternative=true
            end
        end
    end
    for _,t in pairs(filtered.incoming) do
        table.sort(t,function(a,b) if a.kind~=b.kind then return importance[a.kind]<importance[b.kind] end;return a.from<b.from end)
    end
    cache.root,cache.chain=q,filtered
    return filtered
end
function AT.GetDungeonDossierXP(row,cache,visibleEarned)
    local paid=call(AT.SummarizeLevelGuideQuestSearchEarned,{row},cache.snapshot,visibleEarned)
    if get(paid,"recorded")==1 and type(get(paid,"xp"))=="number" then return showXP(paid.xp).." XP earned" end
    if row.status=="completed" then return "Earned XP unrecorded" end
    -- Earned captions do not use live forecasts or their map evidence.
    -- An unpaid chain step can still request this scope's forecast later.
    if not cache.xpPrepared then
        cache.xpPrepared=true
        cache.xp=call(AT.PrepareLevelGuideQuestSearchXP,cache.result,cache.snapshot)
    end
    local picked=call(AT.SummarizeLevelGuideQuestSearchXP,{row},nil,cache.xp)
    if get(picked,"reportedCount")==1 then return showXP(picked.reportedXP).." XP · game reported" end
    if get(picked,"estimatedCount")==1 then return showXP(picked.estimatedXP).." XP · estimate" end
    if get(picked,"referenceCount")==1 then return showXP(picked.referenceXP).." XP · current-level reference" end
    if get(picked,"completedCount")==1 then return "Earned XP unrecorded" end
    if get(picked,"capped")==true then return "No leveling XP at cap" end
    return "XP unavailable"
end
-- No current phase is inferred from an archived chain relation. Inspect
-- only the exact same-dungeon owned step. Unreadable or conflicting
-- live evidence may hide a map, but never sends the player to a starter.
-- The stock QuestInfo structure does not publish isComplete on these
-- Forever builds. For this small independently signed set of linked
-- follow-ups, report only the exact incomplete single objective. A
-- current objective caption is not a location or a new action.
local linkedStockWork={
    [1200]={1198,"dungeon:blackfathom deeps","Alliance","item",5881,"Head of Kelris","Head of Twilight Lord Kelris"},
    [6565]={6564,"dungeon:blackfathom deeps","Horde","monster",12902,"Lorgus Jett"},
    [4768]={4769,"dungeon:blackrock spire","Horde","item",12358,"Darkstone Tablet"},
}
local stockObjectiveFields={text=true,type=true,finished=true,numFulfilled=true,numRequired=true,objectiveType=true}
local function linkedStockPending(q,root,place,result,stamp,row,index)
    local witness=linkedStockWork[q.id]
    if not (witness and get(root,"id")==witness[1] and get(place,"id")==witness[2]
        and get(stamp,"faction")==witness[3] and get(root,"dungeonCatalogState")=="completed"
        and get(get(result,"completed"),witness[1])==true and get(get(result,"completed"),q.id)==false
        and get(stamp,"rawMapID")==get(result,"rawPlayerMap") and get(stamp,"level")==get(result,"level")
        and get(row,"questLogIndex")==index and get(row,"isTask")==false
        and plain(row.isComplete) and row.isComplete==nil) then return end
    local proof=get(get(AT.ForeverLevelGuideQuests,q.id),10)
    local objective=get(proof,1)
    if not (objective and #proof==1 and get(objective,1)==(witness[4]=="item" and 2 or 1)
        and get(objective,2)==witness[5] and get(objective,3)==1
        and get(get(AT.ForeverLevelGuideQuests,q.id),9)==q.name
        and get(get(AT.ForeverLevelGuideQuests,witness[1]),9)==get(root,"name")) then return end
    if type(GetBuildInfo)~="function" then return end
    local ok,version,build=pcall(GetBuildInfo)
    if not (ok and plain(version) and version=="1.60.1" and plain(build)) then return end
    build=tonumber(build)
    if build~=71139 and build~=71309 and build~=71346 then return end
    local locale=call(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local name,kind=witness[6],witness[4]
    local authored
    if kind=="item" then authored=get(AT.ForeverQuestItemNames,witness[5])
    else authored=get(get(get(AT.QuestMobData,"creatures"),witness[5]),1) end
    if authored~=name then return end
    local rows=call(C_QuestLog and C_QuestLog.GetQuestObjectives,q.id)
    local one=get(rows,1)
    if not (type(one)=="table" and getmetatable(rows)==nil and getmetatable(one)==nil and next(rows)==1 and next(rows,1)==nil) then return end
    for key in pairs(one) do if not (plain(key) and stockObjectiveFields[key]) then return end end
    if get(one,"type")~=kind or get(one,"finished")~=false or get(one,"numRequired")~=1
        or get(one,"numFulfilled")~=0 or not plain(one.objectiveType)
        or one.objectiveType~=nil and one.objectiveType~=(kind=="item" and 1 or 0) then return end
    local caption=get(one,"text")
    local tail=kind=="monster" and " slain: 0/1" or ": 0/1"
    local alias=witness[7]
    if caption~=name..tail and not (kind=="item" and (caption=="0/1 "..name
        or alias and (caption==alias..tail or caption=="0/1 "..alias))) then return end
    return {phase="objectives",text="Current objective: "..(kind=="monster" and ("Defeat "..name) or name)..
        " (0/1).\nObjective location unavailable."}
end

-- This two-quest receipt only names an existing current item objective.
-- The 71542 QuestInfo struct has no isComplete member.
local currentStockLinkedWork={
    [5515]={5382,"dungeon:scholomance",1422,13725,"Krastinov's Bag of Horrors"},
    [5263]={5262,"dungeon:stratholme",1423,13251,"Head of Baron Rivendare"},
}
local function currentStockLinkedItem(q,root,place,result,stamp,row,index,who)
    local witness=currentStockLinkedWork[q.id]
    if not (witness and get(root,"id")==witness[1] and get(place,"id")==witness[2]
        and get(stamp,"rawMapID")==witness[3] and get(result,"rawPlayerMap")==witness[3]
        and get(result,"historyLoaded")==true and get(get(result,"listedQuestIDs"),q.id)==true
        and get(root,"dungeonCatalogState")=="completed" and get(get(result,"completed"),witness[1])==true
        and get(get(result,"completed"),q.id)==false and get(row,"questLogIndex")==index
        and get(row,"isTask")==false and plain(row.isComplete) and row.isComplete==nil) then return end
    local catalog=AT.ForeverLevelGuideQuests
    local proof=get(get(catalog,q.id),10)
    local objective=get(proof,1)
    local item,name=witness[4],witness[5]
    if not (objective and #proof==1 and get(objective,1)==2 and get(objective,2)==item
        and get(objective,3)==1 and get(get(catalog,q.id),9)==q.name
        and get(get(catalog,witness[1]),9)==get(root,"name") and get(AT.ForeverQuestItemNames,item)==name
        and type(GetBuildInfo)=="function") then return end
    local ok,version,build=pcall(GetBuildInfo)
    if not (ok and plain(version) and version=="1.60.1" and plain(build)
        and (build=="71542" or build==71542) and call(GetLocale)=="enUS") then return end
    local Q,M=C_QuestLog,C_Map
    local read=get(Q,"GetQuestObjectives")
    local rows=call(read,q.id)
    local one=get(rows,1)
    if not (type(one)=="table" and getmetatable(rows)==nil and getmetatable(one)==nil
        and next(rows)==1 and next(rows,1)==nil) then return end
    for key in pairs(one) do if not (plain(key) and stockObjectiveFields[key]) then return end end
    local caption=get(one,"text")
    if not (get(one,"type")=="item" and get(one,"finished")==false and get(one,"numRequired")==1
        and get(one,"numFulfilled")==0 and plain(one.objectiveType)
        and (one.objectiveType==nil or one.objectiveType==1)
        and (caption==name..": 0/1" or caption=="0/1 "..name)
        and get(stamp,"owner")==AT.char and get(stamp,"guid")==who and call(UnitGUID,"player")==who
        and rawequal(C_Map,M) and call(get(M,"GetBestMapForUnit"),"player")==witness[3]
        and rawequal(C_QuestLog,Q) and rawequal(get(Q,"GetQuestObjectives"),read)
        and call(get(Q,"ReadyForTurnIn"),q.id)==false) then return end
    return {phase="objectives",text="Collect "..name.." (0/1).\nObjective location unavailable."}
end

local function focusedLivePhase(cache,q,place,result,who,root)
    local quest=id(get(q,"id"))
    local state=get(q,"dungeonCatalogState")
    if not (quest and get(q,"held")==true and state~="restricted") then return end
    local claimed
    for _,d in ipairs(call(AT.ForeverDungeonsForQuest,quest) or {}) do
        if d==place.name then claimed=true;break end
    end
    if not claimed then return end
    local stamp=get(result,"levelingOfferIdentity")
    if not (get(stamp,"owner")==AT.char and get(stamp,"guid")==who and get(stamp,"faction")==call(UnitFactionGroup,"player")
        and get(stamp,"level")==call(UnitLevel,"player") and id(get(stamp,"rawMapID"))
        and get(stamp,"rawMapID")==call(C_Map and C_Map.GetBestMapForUnit,"player")) then
        return {phase="unknown",text="Quest progress unavailable."}
    end
    local phase=state=="ready" and get(q,"status")=="Turn in" and "turn_in"
        or state=="inProgress" and get(q,"status")=="In log" and "objectives"
    local Q=C_QuestLog
    local index=call(Q and Q.GetLogIndexForQuestID,quest)
    local row=id(index) and index<=512 and call(Q.GetInfo,index)
    local native=call(Q and Q.ReadyForTurnIn,quest)
    local live=phase and get(row,"questID")==quest and text(get(row,"title"))==text(get(q,"name"))
        and get(row,"isHeader")==false and get(row,"isHidden")==false and call(Q.IsOnQuest,quest)==true
        and call(Q.IsQuestDisabledForSession,quest)==false and call(Q.IsFailed,quest)==false
        and call(Q.IsQuestFlaggedCompleted,quest)==false and not (get(get(result,"retiredPending"),quest)
            or get(get(result,"hiddenQuestIDs"),quest) or get(q,"journeyUnavailable") or get(q,"journeyFailed"))
    if live and phase=="objectives" and native==false then
        local pending=linkedStockPending(q,root,place,result,stamp,row,index)
        -- Don't retain the new result across paints or derive a map from
        -- this caption. Revalidate only the already-visible linked child.
        if pending then return pending end
        local current=currentStockLinkedItem(q,root,place,result,stamp,row,index,who)
        if current then return current end
    end
    if not (live and (phase=="turn_in" and (native==true or native==1)
        or phase=="objectives" and (native==false or native==0)
            and (get(row,"isComplete")==false or get(row,"isComplete")==0))) then
        cache.livePhase=nil
        return {phase="unknown",text="Quest progress unavailable."}
    end
    -- Reuse expensive location proof only after checking the selected
    -- quest's current native phase. A snapshot can outlive an abandon,
    -- turn-in, failure or disabled marker before the next quest event.
    local cached=cache.livePhase
    if cached and cached.row==q and cached.phase==phase then
        local point=cached.view.point
        if not (point and point.nativeExterior) or call(AT.GetLevelGuideVisibleExteriorRecipient,q)==point then return cached.view end
    end
    local proof=call(AT.GetLevelGuideDungeonDossierLocation,q)
    local map=id(get(proof,"map"))
    local name=map and chart(map)
    local point=get(proof,"point")
    local exact=name and get(point,"map")==map and get(point,"phase")==phase
        and xy(get(point,"x")) and xy(get(point,"y")) and text(get(point,"name"))
    local textHint=text(get(proof,"text")) or (phase=="turn_in" and "Turn-in location unavailable." or "Objective location unavailable.")
    local view={phase=phase,map=name and map or nil,point=exact and point or nil,text=textHint}
    cache.livePhase={row=q,phase=phase,view=view}
    return view
end
-- A selected hard prerequisite can be outside this dungeon's census.
-- Use only the current Browse Review's exact quest and character context.
local function externalReviewMatches(q,node,place,result,who,review)
    local stamp=get(result,"levelingOfferIdentity")
    local faction=call(UnitFactionGroup,"player")
    local level=get(stamp,"level")
    local raw=get(stamp,"rawMapID")
    return get(review,"priorID")==node.id and text(node.title)==get(review,"priorName")
        and get(review,"blockedID")==q.id and text(q.name)==get(review,"blockedName")
        and get(review,"place")==place.id and get(review,"owner")==AT.char and get(stamp,"owner")==AT.char
        and get(review,"guid")==who and get(stamp,"guid")==who and (faction=="Alliance" or faction=="Horde")
        and get(review,"faction")==faction and get(stamp,"faction")==faction
        and id(level) and level==get(review,"level") and level==get(result,"level") and level==call(UnitLevel,"player")
        and id(raw) and raw==get(review,"raw") and raw==call(C_Map and C_Map.GetBestMapForUnit,"player")
end
local function externalObjectivePhase(q,node,place,result,who,review)
    if not (get(node,"status")=="in_progress" and get(review,"phase")=="objectives"
        and externalReviewMatches(q,node,place,result,who,review)) then return end
    local lead=text(get(review,"label")) or ("Finish the objectives for "..node.title..".")
    local proof=get(review,"objective")
    local map=id(get(proof,"map"))
    local area=text(get(proof,"area"))
    local x,y=get(proof,"x"),get(proof,"y")
    if map and area and xy(x) and xy(y) then
        return {phase="objectives",map=map,point={phase="objectives",map=map,x=x,y=y,name="Current prerequisite objective"},
            text=lead.."\n"..(text(get(proof,"objective")) or ("Current objective in "..area..".")),passiveExternal=true}
    end
    -- The past pickup may be inspected explicitly, but must not stand in
    -- for a missing current objective location.
    return {phase="objectives",text=lead.."\nObjective location unavailable. Check your quest log.",passiveExternal=true}
end
local function externalReadyPhase(q,node,place,result,who,review)
    local map=id(get(review,"recipientMap"))
    local actor=text(get(review,"actor"))
    local area=text(get(review,"area"))
    local x,y=get(review,"recipientX"),get(review,"recipientY")
    if not (get(node,"status")=="ready" and get(review,"phase")=="ready"
        and externalReviewMatches(q,node,place,result,who,review) and map and actor and area and xy(x) and xy(y)) then return end
    local same
    if map==get(review,"raw") then
        same=call(AT.HasCurrentDungeonPrerequisiteReadyMarker,result,review)
    else
        -- Preserve the previous verified named preview on other charts.
        -- Anonymous stock proof is admitted only in the player's own zone.
        local rows=call(get(result,"capturedReadyPOIs"),map,node.id)
        if type(rows)~="table" or #rows>256 then return end
        for _,r in ipairs(rows) do
            if get(r,"questID")==node.id then
                if get(r,"mapID")~=map or get(r,"questGiverName")~=actor or get(r,"x")~=x or get(r,"y")~=y
                    or get(r,"isQuestStart")~=false or get(r,"inProgress")~=false
                    or get(r,"isMapIndicatorQuest")~=false or get(r,"childDepth")~=0 then return end
                same=true
            end
        end
    end
    if not same or call(C_QuestLog and C_QuestLog.GetQuestUiMapID,node.id,false)~=map then return end
    return {phase="turn_in",map=map,point={phase="turn_in",map=map,x=x,y=y,name=actor},
        text=("Turn in to %s in %s (%.1f, %.1f)."):format(actor,area,x*100,y*100),passiveExternal=true}
end
-- These passive cues use existing Search witnesses, not a live pickup or
-- an archived chain link as authority. Only the dungeon's actual catalog
-- owns the selected root. The linked outdoor note requires a directed,
-- positively recorded sequence from that root.
local function ownsDungeonMember(quest,place)
    for _,name in ipairs(call(AT.ForeverDungeonsForQuest,quest) or {}) do
        if name==place.name then return true end
    end
end
local function hasRecordedSequence(chain,root,target)
    if chain.cycle~=false then return end
    local visited,budget={},8
    local function walk(n,depth)
        if n==root then return true end
        if depth<=0 or budget<=0 or visited[n] then return end
        visited[n],budget=true,budget-1
        local edges=chain.incoming[n]
        if not edges or #edges>4 then return end
        for _,edge in ipairs(edges) do
            if edge.kind=="sequence" and walk(edge.from,depth-1) then return true end
        end
    end
    return walk(target,4)
end
local function recordedPickupScope(cache,result,who,quest)
    local snapshot,stamp=cache.snapshot,get(result,"levelingOfferIdentity")
    local level,raw,side=get(stamp,"level"),get(stamp,"rawMapID"),get(stamp,"faction")
    local definition=get(AT.ForeverLevelGuideQuests,quest)
    local minimum=id(get(definition,1))
    if not (who and get(stamp,"guid")==who and rawequal(get(stamp,"owner"),AT.char)
        and get(snapshot,"guid")==who and rawequal(get(snapshot,"owner"),AT.char)
        and id(raw) and raw==get(result,"rawPlayerMap") and raw==get(result,"currentMap")
        and id(level) and level==get(result,"level") and minimum and level>=minimum
        and (side=="Alliance" or side=="Horde")
        and get(snapshot,"historyAvailable")==true and get(snapshot,"logComplete")==true and get(result,"historyLoaded")==true
        and get(get(result,"completed"),quest)==false and get(get(snapshot,"completed"),quest)==nil
        and get(get(snapshot,"logged"),quest)==nil and get(get(snapshot,"hiddenLogged"),quest)~=true
        and not (get(get(result,"listedQuestIDs"),quest) or get(get(result,"pendingAccepted"),quest)
            or get(get(result,"retiredPending"),quest) or get(get(result,"hiddenQuestIDs"),quest)
            or get(get(result,"carriedStarts"),quest) or get(get(AT.char,"levelGuideTurnIns"),quest))) then return end
    return stamp
end
local function matchesRecordedPickup(g,stamp,who,node)
    local map=get(g,"map")
    local side=get(stamp,"faction")
    -- The signed Search provider already authenticated the tuple and chart.
    -- Recheck only this display candidate's current character and chart.
    return stamp and get(g,"quest")==node.id and get(g,"owner")==who and rawequal(get(g,"character"),AT.char)
        and map==get(stamp,"rawMapID") and get(g,"side")== (side=="Alliance" and 1 or 2)
        and text(get(g,"name")) and text(get(g,"area")) and xy(get(g,"x")) and xy(get(g,"y"))
        and call(C_Map and C_Map.GetBestMapForUnit,"player")==map
        and call(UnitFactionGroup,"player")==side and call(UnitLevel,"player")==get(stamp,"level")
        and call(C_QuestLog and C_QuestLog.IsOnQuest,node.id)==false
        and call(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted,node.id)==false
end
-- The selected root is not a read-only alternate chain node. Its native
-- map and general dungeon preparation controls remain intact on valid
-- evidence, but its old census cannot authorize a stale active phase.
-- Keep the existing combined Ready semantics: a native log may report
-- isComplete before the dedicated ReadyForTurnIn API catches up.
local function selectedRootPhaseUnknown(q,result,who)
    if not (get(q,"held")==true and get(q,"confirmed")==true
        and not (get(q,"journeyFailed") or get(q,"journeyUnavailable") or get(q,"dungeonRepeatCycle")
            or get(q,"journeyActiveRepeat"))
        and (get(q,"status")=="Turn in" or get(q,"status")=="In log")) then return false end
    local quest=id(get(q,"id"))
    local stamp=get(result,"levelingOfferIdentity")
    if not (quest and get(stamp,"owner")==AT.char and get(stamp,"guid")==who
        and get(stamp,"faction")==call(UnitFactionGroup,"player")
        and get(stamp,"level")==call(UnitLevel,"player")
        and id(get(stamp,"rawMapID")) and get(stamp,"rawMapID")==call(C_Map and C_Map.GetBestMapForUnit,"player")) then return true end
    local Q=C_QuestLog
    local index=call(Q and Q.GetLogIndexForQuestID,quest)
    local row=id(index) and index<=512 and call(Q.GetInfo,index)
    if not (get(row,"questID")==quest and text(get(row,"title"))==text(get(q,"name"))
        and get(row,"isHeader")==false and get(row,"isHidden")==false
        and call(Q.IsOnQuest,quest)==true
        and call(Q.IsQuestDisabledForSession,quest)~=true and call(Q.IsFailed,quest)~=true
        and call(Q.IsQuestFlaggedCompleted,quest)~=true
        and not (get(get(result,"retiredPending"),quest) or get(get(result,"hiddenQuestIDs"),quest))) then return true end
    if get(q,"status")=="In log" and (get(q,"journeyLiveIncomplete") or get(q,"dungeonCombatPhaseCheck")) then return false end
    local native=call(Q.ReadyForTurnIn,quest)
    local complete=call(Q.IsComplete,quest)
    local indexed=get(row,"isComplete")
    local ready=native==true or native==1 or complete==true or complete==1 or indexed==true or indexed==1
    -- A missing answer is not evidence that the previously observed
    -- turn-in is still actionable. Keep the existing positive witnesses
    -- and the separately verified partial-objective overrides above.
    if get(q,"status")=="Turn in" then return not ready end
    local incomplete=native==false or native==0 or complete==false or complete==0
        or indexed==false or indexed==0
    return ready or not incomplete
end

function AT.GetLevelGuideDungeonQuestDossier(cache,q,place,result,live,focus,review,earnedPage)
    local who=call(UnitGUID,"player")
    local quest=id(get(q,"id"))
    if not (who and quest and get(place,"kind")=="dungeon" and get(place,"id")) then return end
    prepare(cache,result,who,place)
    local chain=buildChain(quest,cache,place)
    local root=chain.byID[quest] or {id=quest,title=text(get(q,"name")) or ("Quest #"..quest),status="unknown"}
    local node=chain.byID[focus] or root
    local scoped=node.id==quest and q or call(AT.GetDungeonBrowseCatalogRow,place,node.id)
    local restricted=get(scoped,"dungeonCatalogState")=="restricted"
    local liveKey=node.id==quest and live and table.concat({live.kind or "",live.map or "",live.actor or "",live.x or "",live.y or ""},":")
    local passive=node.id==quest and not live and q.dungeonReference and not q.held
        and (q.dungeonCatalogState=="unknown" or q.dungeonCatalogState=="locked")
    local inactive=node.status=="not_completed" and q.dungeonReference and not (q.held or q.confirmed
        or q.journeyFailed or q.journeyUnavailable or q.waitingForSpace or q.journeyCarriedStartItem)
    local stamp=inactive and recordedPickupScope(cache,result,who,node.id)
    local contact=not not (stamp and focus==node.id and node.id~=quest and not scoped
        and ownsDungeonMember(quest,place) and hasRecordedSequence(chain,quest,node.id)
        and get(get(AT.ForeverObservedOfferContacts,node.id),2)==get(stamp,"rawMapID"))
    if cache.picked~=node.id or cache.liveKey~=liveKey or cache.giverRoot~=quest
        or cache.restricted~=restricted or cache.contactScope~=contact then
        cache.picked,cache.liveKey,cache.giverRoot,cache.restricted,cache.contactScope=node.id,liveKey,quest,restricted,contact
        if restricted or node.id==quest and q.dungeonBrowseCheckingLog then
            cache.places,cache.reason,cache.offerArea,cache.objectArea,cache.recordedContact={},
                restricted and "restricted" or "checkingLog",nil,nil,nil
        else
            cache.places,cache.reason,cache.offerArea,cache.objectArea,cache.recordedContact=
                AT.GetDungeonDossierPickups(node.id,node.id==quest and live or nil,passive,contact)
        end
    end
    root.dungeonScopeStatus=scopedPhase(q)
    local scopedStatus=scopedPhase(scoped) or node.dungeonScopeStatus
    local status=scopedStatus or stateText[node.status]
    if node.id==quest and not scopedStatus and (node.status=="unknown" or node.status=="not_completed") then
        status=(q.journeyFailed and "Failed") or (q.status=="Turn in" and q.held and "Ready to turn in")
            or (q.status=="In log" and q.held and "Accepted · In progress")
            or (get(live,"kind")=="point" and "Pickup shown by the game") or status
    end
    local item
    if not restricted and not (node.id==quest and q.dungeonBrowseCheckingLog) and #(cache.places or {})==0 then
        item=itemStarter(node.id,result,scoped,cache.reason,who)
    end
    local phase=node.id~=quest and focusedLivePhase(cache,scoped,place,result,who,q) or nil
    if not phase and node.id~=quest and not scoped and review then
        phase=externalObjectivePhase(q,node,place,result,who,review)
        -- A proved current recipient does not depend on an old pickup map.
        if not phase then phase=externalReadyPhase(q,node,place,result,who,review) end
    end
    if phase and phase.phase=="unknown" and (status=="Ready to turn in" or status=="Accepted · In progress") then
        status="Current phase not verified"
    end
    local rootPhaseUnknown=node.id==quest and selectedRootPhaseUnknown(q,result,who)
    if rootPhaseUnknown then
        status="Current phase not verified"
        root.dungeonScopeStatus=status
    end
    if scoped and node.id~=quest and phase then
        -- Keep the focused chain row consistent with the detailed view.
        -- Other steps retain their census state; a later valid read
        -- restores the actual scoped status without rebuilding the graph.
        node.dungeonScopeStatus=status
    end
    -- Quest Search has already reviewed the apparent item/NPC conflict.
    -- Reuse only its passive area, never a starter, waypoint or live offer.
    local places,g=cache.places,cache.offerArea
    local priorPlaces
    if not restricted and #places==0 and not (node.id==quest and live) and not (node.id==quest and q.dungeonBrowseCheckingLog) then
        -- The new prior-source layer is only in Dungeon Browse display, so
        -- it cannot change native pickup proof, track, route or chain gates.
        if cache.reason=="missing" or cache.reason=="item" then
            priorPlaces=priorNpcOffer(node.id,node,who)
            if priorPlaces then item=nil end -- associated item alone is not a starter
        elseif cache.reason=="object" then priorPlaces=historicalObjectPickup(node.id,node,place,cache.reason,who) end
        if not priorPlaces and item and item.points and #item.points>0 then priorPlaces=item.points end
    end
    local recorded=not (item or live or restricted or priorPlaces) and #places==0 and call(AT.GetDungeonRecordedOffer,node.id)
    if g and g.recordedDungeon then g=recorded end
    if g and not item and not live and not restricted and #places==0
        and (cache.reason=="item" or cache.reason=="missing" and g==recorded and not g.item)
        and node.id==quest and node.status=="not_completed" and q.dungeonReference and not q.held
        and (q.dungeonCatalogState=="unknown" or q.dungeonCatalogState=="locked")
        and not (q.confirmed or q.journeyUnavailable or q.journeyFailed or q.journeyCarriedStartItem
            or get(get(result,"carriedStarts"),quest) or get(get(result,"pendingAccepted"),quest)) then
        local stamp=get(result,"levelingOfferIdentity")
        local faction=get(stamp,"faction")
        local side=faction=="Alliance" and 1 or faction=="Horde" and 2
        if side and faction==call(UnitFactionGroup,"player") and get(stamp,"level")==call(UnitLevel,"player")
            and side==get(g,"side") and get(g,"quest")==quest and get(g,"owner")==who
            and get(stamp,"guid")==who and rawequal(get(stamp,"owner"),AT.char) and rawequal(get(g,"character"),AT.char)
            and id(get(g,"actor")) and (id(get(g,"item")) or g==recorded and cache.reason=="missing")
            and id(get(g,"map"))
            and text(get(g,"name")) and text(get(g,"area")) and chart(g.map)==g.area and xy(get(g,"x")) and xy(get(g,"y")) then
            places={{source="npc_offer_area",recordedDungeon=g.recordedDungeon,map=g.map,name=g.name,area=g.area,x=g.x,y=g.y}}
        end
    end
    if priorPlaces and #places==0 then places=priorPlaces end
    local contactText
    if stamp and #places==0 and not (item or phase or restricted or live or review) then
        local object=cache.objectArea
        if passive and cache.reason=="object" and q.dungeonCatalogState=="unknown"
            and q.dungeonCatalogText=="Recorded lead" and ownsDungeonMember(quest,place) and id(get(object,"object"))
            and matchesRecordedPickup(object,stamp,who,node) then
            places={{source="object_offer_area",map=object.map,name=object.name,area=object.area,x=object.x,y=object.y}}
        else
            local g=cache.recordedContact
            if contact and cache.reason=="missing" and id(get(g,"actor")) and matchesRecordedPickup(g,stamp,who,node) then
                contactText="Recorded contact: "..g.name.." · "..g.area..". Pickup unconfirmed."
            end
        end
    end
    local earned
    if id(earnedPage) and #chain.list>=2 and not chain.cycle then
        local stamp=get(result,"levelingOfferIdentity")
        local snapshot=cache.snapshot
        if rawequal(get(stamp,"owner"),AT.char) and get(stamp,"guid")==who
            and rawequal(get(snapshot,"owner"),AT.char) and get(snapshot,"guid")==who
            and id(get(stamp,"level")) and get(stamp,"level")==get(result,"level")
            and (get(stamp,"faction")=="Alliance" or get(stamp,"faction")=="Horde")
            and get(result,"historyLoaded")==true
            and get(snapshot,"typedOpenLog")==true and get(snapshot,"historyAvailable")==true then
            local pageSize=12
            local page=math.min(earnedPage,math.ceil(#chain.list/pageSize))
            local candidates={}
            for i=(page-1)*pageSize+1,math.min(page*pageSize,#chain.list) do
                local step=chain.list[i]
                local k=step.id
                if k~=node.id and step.source=="catalog" and step.status=="completed" and not step.earnedAlternative
                    and step.zone and not step.zone:find("[%c|]") and #step.zone<=80
                    and (not step.dungeonScopeStatus or step.dungeonScopeStatus=="Completed")
                    and get(get(result,"completed"),k)~=false and not (get(get(result,"listedQuestIDs"),k)
                        or get(get(result,"pendingAccepted"),k) or get(get(result,"retiredPending"),k)
                        or get(get(result,"hiddenQuestIDs"),k)) then
                    candidates[#candidates+1]=step
                end
            end
            if #candidates>0 and #candidates<=12 then earned={page=page,candidates=candidates,amounts={}} end
        end
    end
    -- A linked held step can lose its current phase independently of
    -- the selected root. Do not attach cached XP to an unverified step.
    local xp=(rootPhaseUnknown or phase and phase.phase=="unknown") and "XP not rechecked"
        or AT.GetDungeonDossierXP(node,cache,earned)
    local chainEarned=earned and earned.amounts
    if chainEarned then
        for k,amount in pairs(chainEarned) do chainEarned[k]=showXP(amount).." XP earned" end
    end
    local variant=get(place,"id")=="dungeon:blackmaw hold" and get(node,"source")~="archive" and not restricted
        and call(AT.GetQuestCatalogVariantLabel,node.id,node.title) or nil
    return {id=quest,focus=node.id,node=node,root=root,chain=chain,places=places,variantLabel=variant,
        reason=recorded and recorded.item and cache.reason=="item" and "associated_item" or cache.reason,
        itemStarter=item,recordedContact=contactText,status=status,displayStatus=displayProgress(node,scoped,status),
        focusPhase=phase,xp=xp,rootPhaseUnknown=rootPhaseUnknown,
        chainEarned=chainEarned,chainEarnedPage=earned and earned.page}
end
-- Exact historical continuation context only. The client templates in
-- the retained 71139 observations identify the quests but omit the
-- controlling links. They must never become unlock or route evidence.
-- Forever quest reference: https://www.wowhead.com/forever/quest=3444
-- Windsor recorded progression: https://foreverdb.net/de/quest/4322-jail-break
local recordedChainDefinitions={
    [3444]={"The Stone Circle",46,51,440,0,{10556}},
    [3446]={"Into the Depths",46,51,1417,81,{10466}},
    [3447]={"Secret of the Circle",46,51,1417,81,{}},
    [4282]={"A Shred of Hope",50,58,1584,81,{11464,11465}},
    [4322]={"Jail Break!",50,58,1584,81,{}},
}
local recordedChainContext={
    [3446]={3444,3446,"dungeon:sunken temple","Sunken Temple",7771},
    [3447]={3444,3447,"dungeon:sunken temple","Sunken Temple",7771},
    [4282]={4282,4322,"dungeon:blackrock depths","Blackrock Depths",nil,"Alliance"},
    [4322]={4282,4322,"dungeon:blackrock depths","Blackrock Depths",nil,"Alliance"},
}
local function recordedChainDefinition(quest,actor)
    local record=recordedChainDefinitions[quest]
    local template=get(AT.ForeverLevelGuideQuests,quest)
    local req=get(template,10)
    if not (record and get(template,9)==record[1] and get(template,1)==record[2]
        and get(template,2)==record[3] and get(template,3)==record[4] and get(template,4)==record[5]
        and type(req)=="table" and #req==#record[6]) then return end
    for i,item in ipairs(record[6]) do
        if get(req[i],1)~=2 or get(req[i],2)~=item or get(req[i],3)~=1 then return end
    end
    if actor then
        local found
        for _,row in ipairs(get(AT.LevelGuideQuestGivers,quest) or {}) do
            if get(row,1)==1446 and get(row,4)==0 and get(row,5)==actor
                and get(row,6)=="Marvon Rivetseeker" then found=true;break end
        end
        if not found then return end
    end
    return record[1]
end
function AT.GetDungeonDossierRecordedSequence(dossier,place,result)
    local quest=id(get(dossier,"id"))
    local record=quest and recordedChainContext[quest]
    if not (record and get(dossier,"focus")==quest and get(place,"kind")=="dungeon"
        and get(place,"id")==record[3] and get(place,"name")==record[4]
        and get(dossier,"status")~="Different faction") then return end
    local chain=get(dossier,"chain")
    local nodes=get(chain,"byID")
    local other=quest==record[1] and record[2] or record[1]
    if not (nodes and get(nodes,quest) and not get(nodes,other) and get(chain,"cycle")==false) then return end
    local stamp=get(result,"levelingOfferIdentity")
    local who,faction=call(UnitGUID,"player"),call(UnitFactionGroup,"player")
    local level=get(result,"level")
    local locale=call(GetLocale)
    if not (who and type(AT.char)=="table" and get(stamp,"guid")==who and get(stamp,"owner")==AT.char
        and get(stamp,"faction")==faction and (faction=="Horde" or faction=="Alliance")
        and (not record[6] or record[6]==faction) and id(level)
        and level==get(stamp,"level") and level==call(UnitLevel,"player")
        and level>=recordedChainDefinitions[quest][2] and (locale=="enUS" or locale=="enGB")
        and call(AT.ForeverDungeonForQuest,quest,record[4])==record[4]) then return end
    local api=C_QuestLog
    for _,n in ipairs({record[1],record[2]}) do
        if call(api and api.IsRepeatableQuest,n)==true or call(api and api.IsQuestReplayable,n)==true then return end
    end
    local from,to=recordedChainDefinition(record[1],record[5]),recordedChainDefinition(record[2],record[5])
    if from and to then
        return ("Story order\n#%d %s, then #%d %s\nThis does not confirm pickup or prerequisites."):format(
            record[1],from,record[2],to)
    end
end
local chainFactionName={[1]="Alliance",[2]="Horde"}
local function dungeonAlternativeText(options,characterSide)
    local scoped,target,mixed=false,nil,false
    for _,v in ipairs(options) do
        local e=v.edge
        if e.optionSide~=nil or e.targetSide~=nil then scoped=true end
        if e.targetSide~=nil then
            if target~=nil and target~=e.targetSide then mixed=true end
            target=e.targetSide
        end
    end
    local character=chainFactionName[characterSide]
    local foreign=not mixed and character and chainFactionName[target] and target~=characterSide
    local prefix="One of these: "
    local names={}
    local matches=false
    for _,v in ipairs(options) do
        local side=v.edge.optionSide
        local label=chainFactionName[side]
        matches=matches or side==nil or side==0 or (character and side==characterSide)
        local unavailable=not mixed and character and not foreign and label and side~=characterSide
        names[#names+1]=label and (v.name.." ("..label..(unavailable and ", not applicable" or "")..")") or v.name
    end
    if scoped then
        if foreign then prefix=chainFactionName[target].." only. Recorded options: "
        elseif mixed or not character then prefix="Faction unknown. Quest options: "
        elseif not matches then prefix="No option for "..character.." shown: "
        else prefix="Options for "..character..": " end
    end
    return prefix..table.concat(names," / ")
end
function AT.GetDungeonDossierChainText(chain,node)
    if not (chain and node) then return end
    local context={}
    local alternative={}
    for _,e in ipairs(chain.incoming[node.id] or {}) do
        local name=("#%d %s"):format(e.from,chain.byID[e.from].title)
        if e.kind=="hard_any" then
            local key=e.group or tostring(node.id)
            local list=alternative[key] or {};alternative[key]=list;list[#list+1]={name=name,edge=e}
        else context[#context+1]=paths[e.kind]..": "..name end
    end
    local keys={}
    for k in pairs(alternative) do keys[#keys+1]=k end
    table.sort(keys,function(a,b)return tostring(a)<tostring(b)end)
    for _,k in ipairs(keys) do context[#context+1]=dungeonAlternativeText(alternative[k],chain.characterSide) end
    local status=node.dungeonScopeStatus or stateText[node.status] or stateText.unknown
    return displayProgress(node,nil,status), #context>0 and table.concat(context,"\n") or nil
end
