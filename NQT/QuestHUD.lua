local _, AT = ...
local Q,M=C_QuestLog,C_Map
local hud, refreshPending, currentZone, currentDungeon, viewedZone, model
local initialPaintPending
local lifecycle={orderClick=AT.TakeOrderClick and AT.TakeOrderClick("hud")}
function lifecycle.wants()
    return AT.db and AT.db.enabled~=false and AT.db.questHUDEnabled==true
end
local ALL_ZONES,ALL_DUNGEONS,QUEST_ITEMS,CLASS_QUESTS={},{},{},{}
local popupOpen,toolbarOpen=false,false
local visibleAutoTurnIn,renderedNavigationID
local selectedDungeon,selectedDungeonOwner
local shareOpen,shareJob
local searchWords,searchOpen={},false
local itemSearchQuestID,settingItemSearch,itemSearchCollapsed
local observedObjectives, highlights={},{}
local partyRetained,partyTurnedIn={},{}
local removedQuests={}
local inlineParty=true
local questTooltip,tooltipTicker,hover
local themes={
    { name="Map", map=true, accent={.95,.76,.40}, ink={.90,.83,.64}, row={.20,.13,.067,.40},
      rail={.13,.085,.045,.92}, font="GameFontNormalLarge" },
    { name="Minimal", accent={1,.82,0}, ink={.95,.95,.95}, row={0,0,0,0},
      rail={0,0,0,.62}, font="GameFontNormal", minimal=true },
}
function AT.NormalizeQuestHUDTheme(db)
    -- In the old six-theme palette, 2 meant Astral and only 6 was Questie.
    -- Remember migration so a user's new Map/Minimal choice survives reload.
    if db.questHUDThemeSchema~=2 then
        local old=db.questHUDTheme
        db.questHUDTheme=(type(old)~="number" or old==6) and 2 or 1
        db.questHUDThemeSchema=2
    elseif db.questHUDTheme~=1 and db.questHUDTheme~=2 then
        db.questHUDTheme=2
    end
end
local function ordinary(v) return not issecretvalue or not issecretvalue(v) end
local function is(v,t) return ordinary(v) and type(v)==t end
local function id(v) return is(v,"number") and v>0 and v<math.huge and v%1==0 end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f=pcall(fn,...); if ok then return a,b,c,d,e,f end
end
local function field(row,k)
    if is(row,"table") and ordinary(row[k]) then return row[k] end
end
-- Match the native tracker: Ready takes precedence, otherwise only the
-- client's affirmative failure bit can retire a Nexus Quest checklist.
function lifecycle.nativeFailed(qid,ready)
    if ready==true or not id(qid) then return false end
    local failed=call(Q and Q.IsFailed,qid)
    if not is(failed,"boolean") or not failed then return false end
    if ready==nil then
        local completion=call(AT.IsQuestReadyForTurnIn or Q and Q.ReadyForTurnIn,qid)
        if not ordinary(completion) or completion==true or completion==1 then return false end
    end
    return true
end

function lifecycle.failedCaption()
    return is(FAILED,"string") and FAILED~="" and FAILED or "Failed"
end
-- The stock client can expose a capital as City instead of Zone.
-- Limit new admission to the attested 71542 city chart; neither the chart
-- name nor a similarly typed unrelated UIMAP is authority.
local displayCityCharts={[1453]=71542}
function lifecycle.verifiedDisplayCity(map,info)
    if not id(map) then return false end
    local known=displayCityCharts[map]
    local types=Enum and Enum.UIMapType
    if not known or field(info,"mapID")~=map
        or field(info,"mapType")~=(types and types.City or 2) then return false end
    local v,b=call(GetBuildInfo)
    return is(v,"string") and v=="1.60.1"
        and (is(b,"number") and b==known or is(b,"string") and b==tostring(known))
end
local function zone(map,allowVerifiedCity)
    for _=1,8 do
        if not id(map) then return end
        local info=call(M and M.GetMapInfo,map)
        if field(info,"mapType")==3 or allowVerifiedCity and lifecycle.verifiedDisplayCity(map,info) then
            return map,field(info,"name")
        end
        if allowVerifiedCity and field(info,"mapType")==((Enum and Enum.UIMapType and Enum.UIMapType.Dungeon) or 4) then return end
        local parent=field(info,"parentMapID")
        if not id(parent) or parent==map then return end
        map=parent
    end
end
-- A dungeon floor can have an outdoor zone as its map parent. The
-- parent is useful for browsing, not proof that an objective is outside.
local function outdoorPointInZone(map,x,y,zoneID,allowVerifiedCity)
    if not id(map) or not id(zoneID) or not is(x,"number") or not is(y,"number")
        or not (x>=0 and x<=1 and y>=0 and y<=1) or (x==0 and y==0) then return false end
    local types=Enum and Enum.UIMapType
    local chart=map
    for _=1,8 do
        local info=call(M and M.GetMapInfo,map)
        local kind=field(info,"mapType")
        if kind==(types and types.Dungeon or 4) then return false end
        if kind==(types and types.Zone or 3) then return map==zoneID end
        if allowVerifiedCity and lifecycle.verifiedDisplayCity(map,info) then
            -- Do not attribute coordinates reported in a different chart
            -- merely because its parent is this city.
            return chart==map and map==zoneID
        end
        local parent=field(info,"parentMapID")
        if not id(parent) or parent==map then return false end
        map=parent
    end
    return false
end
local function playerZone(allowVerifiedCity)
    local map=call(M and M.GetBestMapForUnit,"player")
    local area,name=zone(map,allowVerifiedCity)
    return area,name,map
end
local function mapName(map)
    return field(call(M and M.GetMapInfo,map),"name")
end
local function bundledOrigin(qid)
    local faction=call(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or -1
    local found
    local verified=AT.LevelGuideQuestGivers and AT.LevelGuideQuestGivers[qid]
    local extra=AT.LevelGuideMoreOffers and AT.LevelGuideMoreOffers[qid]
    local function scan(rows)
        for _,p in ipairs(rows or {}) do
            if p[4]==0 or p[4]==side then
                local map=zone(p[1])
                if not map or found and found~=map then return false end
                found=map
            end
        end
        return true
    end
    if not scan(verified) then return end
    if not found and not scan(extra) then return end
    return found
end
local function nearbyPOIs(zoneID,legacyView)
    local ids={}
    if not zoneID then return ids end
    local source=call(Q and Q.GetQuestsOnMap,zoneID)
    local knownCity=not legacyView and id(zoneID) and displayCityCharts[zoneID]~=nil
        and lifecycle.verifiedDisplayCity(zoneID,call(M and M.GetMapInfo,zoneID))
    if is(source,"table") then
        for _,p in ipairs(source) do
            local qid,x,y=field(p,"questID"),field(p,"x"),field(p,"y")
            local map=field(p,"uiMapID") or field(p,"mapID")
            -- City map queries can contain projected/offer-only POIs.
            -- Newly admitted City scope may not import any such record.
            local belongs=field(p,"isMapTransition")~=true and
                (knownCity and map==zoneID and field(p,"inProgress")==true
                    or not knownCity and (not id(map) or map==zoneID or zone(map)==zoneID))
            if belongs and field(p,"isQuestStart")~=true
                and id(qid) and is(x,"number") and is(y,"number") and x>=0 and x<=1 and y>=0 and y<=1
                and (x~=0 or y~=0) then ids[qid]=p end
        end
    end
    return ids
end
-- A native map root can legitimately have no child rows while a party
-- instance/UI chart is settling. Only an ordinary empty native response
-- earns a short negative cache; never retain a failed/opaque/nil result.
-- This is bounded to one receipt for each requested native index.
function lifecycle.readNativeIndexChildren(root,kind,auxiliary)
    if not is(M,"table") or not is(M.GetMapChildrenInfo,"function") then return end
    local reader,info,clock=M.GetMapChildrenInfo,M.GetMapInfo,GetTime
    local now=is(clock,"function") and call(clock)
    local timed=is(now,"number") and now==now and now>=0 and now<math.huge
        and ordinary(C_Map) and ordinary(info) and ordinary(auxiliary)
    local epoch=lifecycle.emptyNativeEpoch
    local bank=lifecycle.emptyNativeIndices
    local old=bank and bank[kind]
    if timed and old and root==old.root and M==C_Map and M==old.maps
        and rawequal(reader,old.reader) and rawequal(info,old.info)
        and rawequal(clock,old.clock) and rawequal(auxiliary,old.auxiliary)
        and now>=old.at and now-old.at<5 then return old.rows end
    if old then bank[kind]=nil end
    local ok,rows=pcall(reader,root,kind,true)
    if not ok or not ordinary(rows) then return end
    if timed and is(rows,"table") and next(rows)==nil and ordinary(C_Map) and M==C_Map
        and epoch==lifecycle.emptyNativeEpoch and bank==lifecycle.emptyNativeIndices
        and ordinary(M.GetMapChildrenInfo) and ordinary(M.GetMapInfo) and ordinary(GetTime)
        and rawequal(reader,M.GetMapChildrenInfo) and rawequal(info,M.GetMapInfo)
        and rawequal(clock,GetTime) then
        if not bank then bank={};lifecycle.emptyNativeIndices=bank end
        bank[kind]={root=root,maps=M,reader=reader,info=info,clock=clock,
            auxiliary=auxiliary,at=now,rows=rows}
    end
    return rows
end
local dungeonIndex={}
local function nativeDungeon(map)
    local resolved,name
    local mapTypes=Enum and Enum.UIMapType
    local dungeonType=mapTypes and mapTypes.Dungeon or 4
    for _=1,9 do
        if not id(map) then break end
        local info=call(M and M.GetMapInfo,map)
        if field(info,"mapType")==dungeonType then
            local label=field(info,"name")
            if is(label,"string") and label~="" then resolved,name=map,label end
        elseif resolved then break end
        local parent=field(info,"parentMapID")
        if not id(parent) or parent==map then break end
        map=parent
    end
    return resolved,name
end
local function playerDungeon(rawMap,poll)
    local inside,kind=call(IsInInstance)
    if poll and not (ordinary(inside) and inside==false and ordinary(kind) and (kind==nil or kind=="none")) then
        rawMap=call(M and M.GetBestMapForUnit,"player")
    end
    if ordinary(kind) and kind~=nil and kind~="party" then return end
    if ordinary(inside) and inside==false then return end
    local root,name=nativeDungeon(rawMap)
    if kind=="party" then
        local ok,label,_,_,_,_,_,_,instanceID
        if type(GetInstanceInfo)=="function" then
            ok,label,_,_,_,_,_,_,instanceID=pcall(GetInstanceInfo)
        end
        if ok then
            local official=call(AT.ForeverDungeonName,instanceID,label)
            if official then return root,official,true end
            if not name and is(label,"string") and label~="" then name=label end
        end
        return root,call(AT.ForeverDungeonName,nil,name) or name,true
    end
    if root then return root,call(AT.ForeverDungeonName,nil,name) or name,true end
end
local function nativeDungeonIndex()
    local map=call(M and M.GetBestMapForUnit,"player")
    local root
    for _=1,9 do
        if not id(map) then break end
        root=map
        local parent=field(call(M and M.GetMapInfo,map),"parentMapID")
        if not id(parent) or parent==map then break end
        map=parent
    end
    if not root then return {} end
    if dungeonIndex[root] then return dungeonIndex[root] end
    local names,raidNames={},{}
    local mapTypes=Enum and Enum.UIMapType
    local children=lifecycle.readNativeIndexChildren(root,mapTypes and mapTypes.Dungeon or 4,EJ_GetInstanceByIndex)
    if is(children,"table") then
        for i=1,math.min(1500,#children) do
            local item=children[i]
            local name,uiMapID=field(item,"name"),field(item,"mapID")
            local canonical,preferred=nativeDungeon(uiMapID)
            if canonical and is(name,"string") then
                local previous=names[name]
                if previous and previous.map~=canonical then names[name]=false
                elseif previous==nil then names[name]={map=canonical,name=preferred} end
            end
        end
    end
    -- The optional raid catalogue can only exclude an existing dungeon
    -- label. With no admitted labels there is nothing to compare.
    if not next(names) then return names end
    -- An optional Encounter Journal (where available) identifies exact raid
    -- names without trying to infer raid status from size or difficulty.
    if type(EJ_GetInstanceByIndex)=="function" then
        for i=1,180 do
            local raidID,raidName=call(EJ_GetInstanceByIndex,i,true)
            if not id(raidID) then break end
            if is(raidName,"string") then raidNames[raidName]=true end
        end
    end
    for label,loc in pairs(names) do
        if loc and (raidNames[label] or raidNames[loc.name]) then names[label]=false end
    end
    if next(names) then dungeonIndex[root]=names end
    return names
end
local function dungeonFor(row,index,poiName,currentName)
    if call(AT.IsForeverOutdoorQuest,row.id)==true then return end
    -- Exact Forever quest IDs outrank generic client tags and pickup headers.
    local verified=call(AT.ForeverDungeonsForQuest,row.id)
    if is(verified,"table") and #verified>0 then
        local preferred=call(AT.ForeverDungeonName,nil,currentName) or currentName
        return call(AT.ForeverDungeonForQuest,row.id,preferred),verified
    end
    local legacy=call(AT.ForeverDungeonForQuest,row.id)
    if legacy then return legacy end
    local tag=field(call(Q.GetQuestTagInfo,row.id),"tagID")
    local tags=Enum and Enum.QuestTag
    if tags and (tag~=nil and (tag==tags.Raid or tag==tags.Raid10 or tag==tags.Raid25 or tag==tags.HeroicRaid)) then return end
    local function canonical(n) return call(AT.ForeverDungeonName,nil,n) or n end
    local known=is(row.header,"string") and index[row.header]
    if known then return canonical(known.name) end
    if currentName and canonical(row.header)==currentName and known~=false then return currentName end
    local _,destination=nativeDungeon(row.targetMap)
    if destination and index[destination]~=false then return canonical(destination) end
    -- Exact dungeon-map POIs are valid evidence; a generic dungeon tag is not.
    if poiName and index[poiName]~=false then return canonical(poiName) end
    -- New instances can be absent from the native Dungeon UI-map index.
    -- An exact, known quest-log header still identifies the instance.
    if known~=false then return call(AT.ForeverDungeonName,nil,row.header) end
end

local logCache,logDirty
function AT.GetCachedRankQuestIDs()
    return logCache and logCache.rows
end
local function visibleQuestLog(capture,watchMissingIndex)
    local all,headers={},{}
    local owner,settings
    if capture then owner,settings=AT.char,AT.db end
    local shown,total=call(Q.GetNumQuestLogEntries)
    if not is(shown,"number") or shown<0 then return all,headers,nil,false end
    local knownTotal=is(total,"number") and total>=0 and total<math.huge and total%1==0 and total or nil
    local outdoorExtent=watchMissingIndex=="outdoor" and Q==C_QuestLog and knownTotal and knownTotal>0
        and knownTotal<=shown and shown<=500 and shown%1==0
    -- A merged/cached, hidden, or collapsed log cannot prove absence.
    -- Capture only the original decoded full packet of this HUD build.
    local exact=capture and type(owner)=="table" and Q==C_QuestLog
        and knownTotal and knownTotal<=shown and shown<=500 and shown%1==0
    local header,found=nil,0
    local missingIndex
    for i=1,math.min(shown,500) do
        local info,read
        if watchMissingIndex and type(Q.GetInfo)=="function" then
            read,info=pcall(Q.GetInfo,i)
            if not read then info=nil end
        else info=call(Q.GetInfo,i) end
        local isHeader,readable
        if watchMissingIndex=="outdoor" then
            -- Same protection checks as field(info,"isHeader"), also used
            -- to distinguish a successful unusable row from a thrown read.
            readable=ordinary(info)
            if readable and type(info)=="table" then
                local value=info.isHeader
                if ordinary(value) then isHeader=value end
            end
        else isHeader=field(info,"isHeader") end
        if read and isHeader==nil then
            if watchMissingIndex=="outdoor" then
                if outdoorExtent and (not readable or info==nil) then missingIndex=true end
            elseif ordinary(info) then
                if info==nil then missingIndex=true end
            elseif Q==C_QuestLog and knownTotal and knownTotal>0 and shown%1==0
                and knownTotal<=shown and shown<=500 then
                -- A protected (successfully read) slot can only leave the
                -- explicit named view pending; it cannot supply a quest row.
                missingIndex=true
            end
        end
        if isHeader==true then
            header=field(info,"title")
            local collapsed=field(info,"isCollapsed")
            if collapsed==true then
                headers[#headers+1]=field(info,"questLogIndex") or i
            end
            if exact and (collapsed~=false or field(info,"questLogIndex")~=i) then exact=false end
        else
            local qid=field(info,"questID")
            local valid=id(qid)
            local hidden=valid and field(info,"isHidden")
            if exact then
                if isHeader~=false or not valid or hidden~=false or all[qid]
                    or field(info,"questLogIndex")~=i then exact=false
                else found=found+1 end
            end
            if valid and hidden~=true then all[qid]={info=info,header=header,index=i} end
        end
    end
    local proof=exact and found==knownTotal and rawequal(owner,AT.char) and rawequal(settings,AT.db)
        and Q==C_QuestLog and {owner=owner,settings=settings,active=all} or nil
    return all,headers,knownTotal,true,proof,missingIndex
end

local function allQuestLog(capture,watchMissingIndex)
    local visible,headers,total,ready,proof,missingIndex=visibleQuestLog(capture,watchMissingIndex)
    if not ready then return logCache and logCache.rows or visible,logCache and logCache.total end
    local found=0
    for _ in pairs(visible) do found=found+1 end
    if #headers==0 then
        local full=not total or found>=total
        -- A successful unreadable index with a known remaining row is not an empty dungeon.
        -- Do not bridge explicit accept/removal invalidation or any collapsed/merged packet.
        local pending=missingIndex and total and not full and not logDirty
        logCache={rows=visible,total=total,full=full,attempted=full};logDirty=nil
        return visible,total,proof,pending
    end
    local missing=not total or found<total
    local scan=missing and (not logCache or not logCache.attempted or logDirty or logCache.total~=total)
        and type(ExpandQuestHeader)=="function" and type(CollapseQuestHeader)=="function"
        and not (InCombatLockdown and InCombatLockdown())
    if scan then
        local native=QuestMapFrame
        local prior=native and native.ignoreQuestLogUpdate
        local opened={}
        -- Match Blizzard's own quest-log search: suppress redraw while
        -- inspecting collapsed sections, and restore in the same call.
        if native then native.ignoreQuestLogUpdate=true end
        local ok,rows,remaining=pcall(function()
            for i=#headers,1,-1 do
                local index=headers[i]
                if pcall(ExpandQuestHeader,index) then opened[index]=true end
            end
            return visibleQuestLog()
        end)
        local restored=pcall(function()
            -- Re-collapse ascending: earlier expansions have already been
            -- restored, so each original displayed index is exact again.
            for _,index in ipairs(headers) do
                if opened[index] then CollapseQuestHeader(index) end
            end
        end)
        if native then native.ignoreQuestLogUpdate=prior end
        if ok and restored and is(rows,"table") then
            local full=is(remaining,"table") and #remaining==0
            logCache={rows=rows,total=total,full=full,attempted=true}
            logDirty=nil
        end
    end
    if logCache then
        for qid,item in pairs(logCache.rows) do
            if not visible[qid] and call(Q.IsOnQuest,qid)~=false then visible[qid]=item end
        end
    end
    return visible,total
end

local namedZoneCache={}
local function nativeZoneNames()
    local root,map
    map=call(M and M.GetBestMapForUnit,"player")
    for _=1,9 do
        if not id(map) then break end
        root=map
        local parent=field(call(M.GetMapInfo,map),"parentMapID")
        if not id(parent) or parent==map then break end
        map=parent
    end
    if not root then return {} end
    if namedZoneCache[root] then return namedZoneCache[root] end
    local names={}
    local maps=Enum and Enum.UIMapType
    local rows=lifecycle.readNativeIndexChildren(root,maps and maps.Zone or 3)
    if is(rows,"table") then
        for i=1,math.min(#rows,1600) do
            local n,k=field(rows[i],"name"),field(rows[i],"mapID")
            if is(n,"string") and id(k) then
                if names[n]==nil then names[n]=k elseif names[n]~=k then names[n]=false end
            end
        end
    end
    if next(names) then namedZoneCache[root]=names end
    return names
end

local function dungeonStageInZone(row,zoneID)
    if row.partyOnly then return false end
    if row.complete then
        local m,x,y,_,_,referenceOnly=call(AT.GetReadyQuestTurnInPoint,row.id,zoneID)
        return ordinary(referenceOnly) and referenceOnly~=true and outdoorPointInZone(m,x,y,zoneID)
    end
    -- The next waypoint may just point to the dungeon's entrance.
    local points=call(AT.GetObservedQuestObjectiveSpots,row.id,zoneID)
    if is(points,"table") then
        for _,p in ipairs(points) do
            if outdoorPointInZone(field(p,1),field(p,2),field(p,3),zoneID) then return true end
        end
    end
    return false
end

-- Keep raw memberships for All Zones grouping and quest discovery, but never
-- use them directly to display a single named outdoor zone.
local function browseZoneBucket(snapshot,key)
    if snapshot.currentOutdoor and key==snapshot.currentOutdoor.key then return snapshot.currentOutdoor end
    local raw=snapshot.zones[key]
    if not id(key) then return raw end
    local ready=snapshot.remoteReadyZones[key]
    if not raw and not ready then return end
    snapshot.browseZones=snapshot.browseZones or {}
    local scoped=snapshot.browseZones[key]
    if not scoped then
        scoped={key=key,name=(raw or ready).name,rows={}}
        if raw then
            for qid,entry in pairs(raw.rows) do
                if not entry.row.dungeon or ready and ready.rows[qid] or dungeonStageInZone(entry.row,key) then
                    scoped.rows[qid]=entry
                end
            end
        end
        if ready then
            for qid,entry in pairs(ready.rows) do
                if not scoped.rows[qid] then scoped.rows[qid]=entry end
            end
        end
        snapshot.browseZones[key]=scoped
    end
    return scoped
end

-- Rank's older indexed Ready bit can lag behind a new collection count.
-- Reuse the exact Dungeon Guide evidence for this already visible held row.
-- A hint from bags, an unreported readiness bit, or an open same-quest
-- game turn-in never grants this display-only retreat.
function lifecycle.dungeonCollectionDialogClear(q)
    local popup=call(AT.HasLevelGuideReadyPopup,q)
    if not ordinary(popup) or popup~=false then return false end
    local reward,complete=_G.QuestFrameRewardPanel,_G.QuestFrameCompleteQuestButton
    local rewardShown,completeShown=call(reward and reward.IsVisible,reward),call(complete and complete.IsVisible,complete)
    if not (ordinary(rewardShown) and ordinary(completeShown)) then return false end
    if rewardShown==true and completeShown==true then
        local current=call(GetQuestID)
        -- A visible reward with unreadable ownership is not a negative.
        return id(current) and current~=q
    end
    return true
end
function lifecycle.dungeonCollectionRetreated(row,entry,dungeon)
    local q=row.id
    local logBit=field(entry,"isComplete")
    if not row.complete or (logBit~=true and logBit~=1)
        or type(AT.HasVerifiedDungeonCollectionRemaining)~="function"
        or type(AT.HasLevelGuideReadyPopup)~="function" then return false end
    local record=field(AT.ForeverLevelGuideQuests,q)
    local objectives=field(record,10)
    if field(record,4)~=81 or not is(objectives,"table") or #objectives<1 or #objectives>6 then return false end
    local collection
    for _,objective in ipairs(objectives) do
        local need=field(objective,3)
        if field(objective,1)==2 and (#objectives>1 or id(need) and need>=2) then collection=true;break end
    end
    if not collection or Q~=C_QuestLog then return false end
    local ready=call(Q.ReadyForTurnIn,q)
    if not ordinary(ready) or ready~=false and ready~=0 then return false end
    local owner,settings,guid=AT.char,AT.db,call(UnitGUID,"player")
    if not is(owner,"table") or not is(guid,"string") or not guid:match("^Player%-%d+%-%x+$")
        or field(field(owner,"levelGuideTurnIns"),q)==true then return false end
    if type(Q.IsQuestReplayable)=="function" then
        local replay=call(Q.IsQuestReplayable,q)
        if not ordinary(replay) or replay~=false then return false end
    end
    if not lifecycle.dungeonCollectionDialogClear(q) then return false end
    local remaining=call(AT.HasVerifiedDungeonCollectionRemaining,q,dungeon)
    if not ordinary(remaining) or remaining~=true or not lifecycle.dungeonCollectionDialogClear(q) then return false end
    local currentReady,currentGUID=call(Q.ReadyForTurnIn,q),call(UnitGUID,"player")
    return ordinary(currentReady) and currentReady==ready and is(currentGUID,"string") and currentGUID==guid
        and rawequal(AT.char,owner) and rawequal(AT.db,settings) and Q==C_QuestLog and lifecycle.wants()
end
-- A map for the current quest step is not necessarily its log category.
-- Audited Alliance routes have positive evidence for a local step.
-- The Redridge NPC Reference rows are only eligible for native-ready
-- delivery turn-ins. This affects zone membership, never pins or GPS.
lifecycle.verifiedDisplayStages={
    [4183]={map=1433,npc=344,access=1,faction="Alliance",readyReference=true},
    [4186]={map=1433,npc=344,access=1,faction="Alliance",readyReference=true},
    [4184]={map=1453,npc=1748,access=1,faction="Alliance",supplemental=true}, -- delivery
    [4185]={map=1453,npc=1748,access=1,faction="Alliance",supplemental=true}, -- dialogue and hand-in in the same zone
}
-- Exact Riverglades current-objective display reconciliation (71619).
-- The authored area 16591 and map 2548 are different ID namespaces.
-- Catalog, giver, and observed objective records agree; a conflicting
-- native global waypoint can be a stale cross-chart result. This helper
-- only supplies display membership/wording. Never rewrite targetMap,
-- native waypoint coordinates, routing ownership, or ready/hand-in stages.
lifecycle.rivergladesWorkIDs={[93786]=true,[93787]=true,[93788]=true,[95121]=true,
    [95951]=true,[96104]=true,[96107]=true,[96067]=true}
function lifecycle.verifiedRivergladesWork(row,target,x,y,legacyView,localPOI)
    if legacyView or not lifecycle.rivergladesWorkIDs[row.id] or row.failed or row.partyOnly
        or row.dungeon or row.complete or row.destination==2548 or Q~=C_QuestLog or M~=C_Map then return end
    local version,build=call(GetBuildInfo)
    if not is(version,"string") or version~="1.60.1" or not (is(build,"number") and build==71619 or is(build,"string") and build=="71619") then return end
    local side=call(UnitFactionGroup,"player")
    local faction=is(side,"string") and (side=="Alliance" and 1 or side=="Horde" and 2)
    local function heldWork()
        local held,ready=call(Q.IsOnQuest,row.id),call(Q.ReadyForTurnIn,row.id)
        return is(held,"boolean") and held==true and is(ready,"boolean") and ready==false
    end
    if not faction or not heldWork() then return end
    local info=call(M and M.GetMapInfo,2548)
    if field(info,"mapID")~=2548 or field(info,"mapType")~=3 or field(info,"parentMapID")~=1415 then return end
    local definition=field(AT.ForeverLevelGuideQuests,row.id)
    if not is(definition,"table") or field(definition,3)~=16591 or field(definition,9)~=row.title then return end
    local givers=field(AT.LevelGuideQuestGivers,row.id)
    if not is(givers,"table") or #givers~=1 then return end
    local giver=field(givers,1)
    if field(giver,1)~=2548 or not (field(giver,4)==0 or field(giver,4)==faction)
        or not id(field(giver,5)) then return end
    -- Sleebo's event has no authored objective-location tuple. Only an
    -- explicit current, local, in-progress native POI proves its display.
    if row.id==96067 then
        local localMap=field(localPOI,"uiMapID") or field(localPOI,"mapID")
        local got,transition,start,ui,legacy=pcall(function()return localPOI.isMapTransition,localPOI.isQuestStart,localPOI.uiMapID,localPOI.mapID end)
        local localPoint=field(localPOI,"questID")==row.id and localMap==2548 and field(localPOI,"inProgress")==true
            and got and ordinary(transition) and ordinary(start) and ordinary(ui) and ordinary(legacy)
            and (transition==nil or transition==false) and (start==nil or start==false)
            and outdoorPointInZone(localMap,field(localPOI,"x"),field(localPOI,"y"),2548)
        if not localPoint then
            local ux,uy=call(Q.GetNextWaypointForMap,row.id,2548)
            local nativeMap=call(Q.GetQuestUiMapID,row.id,false)
            localPoint=id(nativeMap) and nativeMap==2548 and outdoorPointInZone(2548,ux,uy,2548)
        end
        local currentSide=call(UnitFactionGroup,"player")
        if localPoint and Q==C_QuestLog and M==C_Map and heldWork()
            and is(currentSide,"string") and currentSide==side then return 2548 end
        return
    end
    local authored=field(definition,10)
    local refs=field(field(AT.NQTDB,"ObjectiveSpots"),row.id)
    local live=call(Q.GetQuestObjectives,row.id)
    if not (is(authored,"table") and #authored>0 and #authored<=8 and is(refs,"table")
        and is(live,"table") and #live==#authored and type(AT.GetObservedQuestObjectiveSpots)=="function") then return end
    -- Require every authored objective's actual reference, not its area
    -- label alone. All recorded points must be on this exact chart.
    local kinds={[1]="monster",[2]="item"}
    for i,tuple in ipairs(authored) do
        local ref=field(refs,i)
        local kind=kinds[field(tuple,1)]
        if not kind or field(ref,1)~=kind or field(ref,2)~=field(tuple,2) or field(ref,3)~=field(tuple,3) then return end
        local points=field(ref,4)
        if not is(points,"table") or #points==0 then return end
        for _,p in ipairs(points) do
            local px,py=field(p,2),field(p,3)
            if field(p,1)~=2548 or not is(px,"number") or not is(py,"number")
                or not (px>=0 and px<=1 and py>=0 and py<=1) or px==0 and py==0 then return end
        end
    end
    for k in pairs(refs) do if not id(k) or k>#authored then return end end
    local pending=false
    for _,o in ipairs(live) do
        local done,need,finished=field(o,"numFulfilled"),field(o,"numRequired"),field(o,"finished")
        if not is(done,"number") or not id(need) or done<0 or done>need or done%1~=0
            or not is(finished,"boolean") or finished~=(done==need) then return end
        if not finished then pending=true end
    end
    if not pending then return end
    for k in pairs(live) do if not id(k) or k>#authored then return end end
    -- The existing identity matcher handles exact item/NPC IDs and its
    -- verified English identity resolver, never matching a count alone.
    local points,off,matched=call(AT.GetObservedQuestObjectiveSpots,row.id,2548,true,true,true,live,true)
    if not (is(points,"table") and #points>0 and is(off,"table") and #off==0 and is(matched,"table")) then return end
    for i=1,#live do
        local m=field(matched,i)
        if not is(m,"table") or #m==0 then return end
        for _,p in ipairs(m) do if field(p,1)~=2548 then return end end
    end
    local currentSide=call(UnitFactionGroup,"player")
    if Q==C_QuestLog and M==C_Map and heldWork()
        and is(currentSide,"string") and currentSide==side then return 2548 end
end
function lifecycle.verifiedDisplayDestination(row,target,x,y,legacyView,localPOI)
    local localWork=lifecycle.verifiedRivergladesWork(row,target,x,y,legacyView,localPOI)
    if localWork then row.nativeDestination=row.destination;return localWork end
    local stage=lifecycle.verifiedDisplayStages[row.id]
    if not stage or row.failed or row.partyOnly or row.dungeon then return end
    local version,build=call(GetBuildInfo)
    if not is(version,"string") or version~="1.60.1"
        or not (is(build,"string") and build=="71542" or is(build,"number") and build==71542)
        then return end
    local side,active=call(UnitFactionGroup,"player"),call(Q.IsOnQuest,row.id)
    if not is(side,"string") or side~=stage.faction or not is(active,"boolean") or active~=true then return end
    -- A contradictory real waypoint wins over historical data. A coarse
    -- category or incomplete packet, by itself, does not describe a step.
    local native=zone(target,not legacyView)
    if native and native~=stage.map and outdoorPointInZone(target,x,y,native,not legacyView) then return end
    if stage.readyReference then
        local ready=call(Q.ReadyForTurnIn,row.id)
        if row.complete~=true or not is(ready,"boolean") or ready~=true then return end
    end
    local data=AT.ForeverVerifiedEndpointReferences
    if stage.readyReference then data=AT.ForeverQuestNPCReferences end
    local refs=field(data,row.id)
    -- The authored current Stormwind stages rely on two exact supplemental
    -- records. Never replace a conflicting stronger record, and never extend
    -- the supplemental source to arbitrary quests (including similar titles).
    if not legacyView and refs==nil and stage.supplemental then
        refs=field(AT.ForeverSupplementalTurnInReferences,row.id)
    end
    local point=field(refs,1)
    if not is(refs,"table") or #refs~=1 or field(point,1)~=stage.map
        or field(point,4)~=1 or field(point,5)~=stage.npc or field(point,6)~=stage.access
        or not outdoorPointInZone(stage.map,field(point,2),field(point,3),stage.map,not legacyView) then return end
    return stage.map
end

-- Class status comes from a real held log row, never from a title keyword.
-- Blizzard's QuestTag.Class is 21; the exact localized class header and
-- independently sourced class-specific catalog identities cover untagged
-- Classic/Forever training quests.
function lifecycle.heldClassQuest(qid,title,header,info,tag,localClass,token,classID,build)
    if not id(qid) or field(info,"isHidden")==true or field(info,"isHeader")==true then return false end
    local cls=Enum and Enum.QuestTag and Enum.QuestTag.Class
    local classTag=id(cls) and cls or 21
    local native=field(tag,"tagID")
    local questType=call(Q and Q.GetQuestType,qid)
    if native==classTag or is(questType,"number") and questType==classTag then return true end
    if is(header,"string") and header~="" then
        if is(localClass,"string") and localClass~="" and header==localClass then return true end
        if is(token,"string") then
            for _,names in ipairs({LOCALIZED_CLASS_NAMES_MALE or {},LOCALIZED_CLASS_NAMES_FEMALE or {}}) do
                local name=field(names,token)
                if is(name,"string") and name~="" and name==header then return true end
            end
        end
    end
    if call(AT.IsLevelGuideHeldClassQuestIdentity,qid,title,build,classID)==true then return true end
    -- The current 71619 quest cache categorizes the Human Hunter trainer's
    -- Scribbled Letter under Warrior. Blizzard Game Data API class data
    -- and the authored current quest/item agree on Hunter, not the category.
    -- Display an already held exact Human Hunter quest only; no offer,
    -- eligibility, normal class tag or Guide forecast is inferred here.
    -- https://legacyofwarcraft.com/db/forever/quest/92479.html
    if qid==92479 and id(classID) and classID==3
        and (is(build,"number") and build==71619 or is(build,"string") and build=="71619")
        and title=="A Scribbled Letter" and field(info,"title")==title
        and field(info,"questID")==qid and field(info,"isHeader")==false and field(info,"isHidden")==false
        and Q==C_QuestLog then
        local _,_,race=call(UnitRace,"player")
        local side=call(UnitFactionGroup,"player")
        local held=call(Q.IsOnQuest,qid)
        local paid=call(Q.IsQuestFlaggedCompleted,qid)
        local disabled=call(Q.IsQuestDisabledForSession,qid)
        return id(race) and race==1 and is(side,"string") and side=="Alliance"
            and is(held,"boolean") and held==true and is(paid,"boolean") and paid==false
            and is(disabled,"boolean") and disabled==false
    end
    return false
end
-- Only an acceptance event can enrol a quest. Keep the reload receipt in
-- per-character storage, never the account profile or quest completion history.
do
    local owner,session,seen,waiting,entered
    local function bind(reload)
        if not is(AT.char,"table") then return end
        owner,session,seen,waiting=AT.char,{arrived={}}, {},{}
        local saved=reload and owner.rankQuestRecentSession
        if is(saved,"table") then
            for i=1,math.min(#saved,500) do
                local q=saved[i]
                if id(q) and not seen[q] then
                    session[#session+1]=q;seen[q]=true;waiting[q]=true
                    local at=field(saved.arrived,q)
                    if at==true or id(at) then session.arrived[q]=at end
                end
            end
        end
        owner.rankQuestRecentSession=session
        if Q then
            local rows=visibleQuestLog()
            for q in pairs(rows) do seen[q]=true end
        end
    end
    local function retire(q)
        if not waiting[q] then return end
        waiting[q]=nil;session.arrived[q]=nil
        for i=#session,1,-1 do
            if session[i]==q then table.remove(session,i);return end
        end
    end
    -- The HUD can be created after login or temporarily disabled. This listener
    -- only records identity. No map work, polling or layout per acceptance.
    local listener=CreateFrame and CreateFrame("Frame")
    if listener then
        listener:SetScript("OnEvent",function(_,event,a,b)
            if event=="PLAYER_ENTERING_WORLD" then
                if not entered or not rawequal(owner,AT.char) or is(a,"boolean") and a then
                    bind(not entered and is(a,"boolean") and not a and is(b,"boolean") and b)
                    entered=owner~=nil
                end
                return
            end
            if not entered or not rawequal(owner,AT.char) then return end
            if event=="QUEST_ACCEPTED" then
                if not ordinary(a) or not ordinary(b) or b~=nil and not id(b) then return end
                local q=b or a
                if id(q) and not seen[q] and #session<500 then
                    seen[q]=true;waiting[q]=true;session[#session+1]=q
                    removedQuests[q]=nil
                end
            elseif id(a) then
                retire(a);seen[a]=nil
            end
        end)
        for _,event in ipairs({"PLAYER_ENTERING_WORLD","QUEST_ACCEPTED","QUEST_REMOVED","QUEST_TURNED_IN"}) do
            call(listener.RegisterEvent,listener,event)
        end
    end
    function lifecycle.updateRecent(data,poi)
        if not entered or not rawequal(owner,AT.char) or not rawequal(data.orderOwner,owner) or #session==0 then return end
        local outdoor,dungeon=data.currentOutdoor,data.currentDungeon
        local z=outdoor and outdoor.key
        local recent={}
        data.recent=recent
        for i=#session,1,-1 do
            local q=session[i]
            local row=data.rows[q]
            if row and not row.partyOnly and not removedQuests[q] then
                local held=call(Q.IsOnQuest,q)
                if is(held,"boolean") and held or type(Q.IsOnQuest)~="function"
                    and field(call(Q.GetInfo,row.logIndex),"questID")==q then
                    local arrived=dungeon and dungeon.rows[q]~=nil
                    if z and (not session.arrived[q] or not outdoor.rows[q] or row.origin==z) then
                        -- Pickup origin and quest-log category alone are not objectives.
                        local p=poi[q]
                        local pm=field(p,"uiMapID") or field(p,"mapID")
                        arrived=row.verifiedDisplayDestination==z
                            or field(p,"inProgress")==true and id(pm) and zone(pm,true)==z
                            or row.dungeon and outdoor.rows[q]~=nil
                        if not arrived and not row.dungeon and not (row.destination and row.destination~=z and row.complete) then
                            if not row.complete then
                                arrived=zone(row.targetMap,true)==z or not row.destination and zone(call(Q.GetQuestUiMapID,q,false),true)==z
                            end
                            if not arrived and (not session.arrived[q] or session.arrived[q]==z) then
                                arrived=dungeonStageInZone(row,z)
                            end
                        end
                        if not arrived and session.arrived[q] and row.recorded and row.origin==z
                            and session.arrived[q]~=z and not row.complete then
                            outdoor.rows[q]=nil
                        end
                        if arrived and not outdoor.rows[q] then
                            local e={row=row,kind="destination"}
                            outdoor.rows[q]=e;data.zones[z].rows[q]=e
                        end
                    end
                    if arrived then session.arrived[q]=z or true
                    elseif not session.arrived[q] then recent[#recent+1]={row=row,kind="unassigned"} end
                end
            end
        end
    end
    function lifecycle.partitionRecent(data,ordered,classOnly,filtered,entries)
        local rows={}
        if not data.recent or not rawequal(data.orderOwner,AT.char) or not rawequal(owner,AT.char) then return rows end
        local matching
        if filtered then
            matching={}
            for _,e in ipairs(entries) do matching[e.row.id]=true end
        end
        for _,e in ipairs(data.recent) do
            local q=e.row.id
            if waiting[q] and not session.arrived[q] and not ordered[q] and not removedQuests[q] then
                ordered[q]=true
                if (not classOnly or e.row.classQuest) and (not matching or matching[q]) then rows[#rows+1]=e end
            end
        end
        return rows
    end
end

local function build(zoneID,zoneName,playerMap,captureZoneLog,watchOutdoorIndex,legacyView,renderHUD)
    local result={zones={},rows={},dungeons={},classQuests={key=CLASS_QUESTS,name="Class Quests",rows={}},
        remoteReadyZones={},current=zoneID,total=0,orderOwner=AT.char}
    if not Q then return result end
    local zonesByName,associated={},{}
    local party=call(AT.IsQuestPartyProgressActive)==true
    if not party then
        if next(partyRetained) and AT.ClearRankQuestPartyProgress then AT.ClearRankQuestPartyProgress() end
        partyRetained,partyTurnedIn={},{}
    end
    -- The native name index is immutable after publication. Keep just
    -- this model's overrides and ambiguity markers; never clone or
    -- mutate the full index on every quest-log rebuild. An empty index
    -- needs no metatable or additional allocation.
    local nativeNames=nativeZoneNames()
    if next(nativeNames) then setmetatable(zonesByName,{__index=nativeNames}) end
    local poi=nearbyPOIs(zoneID,legacyView)
    local nameIndex=nativeDungeonIndex()
    local rawMap=playerMap or call(M and M.GetBestMapForUnit,"player")
    local instanceMap,instanceName,insideDungeon=playerDungeon(rawMap)
    local insidePOI=instanceMap and nearbyPOIs(instanceMap) or {}
    if instanceMap and id(rawMap) and rawMap~=instanceMap then
        for qid,point in pairs(nearbyPOIs(rawMap)) do insidePOI[qid]=point end
    end
    local origins=AT.char and AT.char.zoneQuestOrigins
    if not is(origins,"table") then origins={} end
    local function group(z,name)
        local existing=result.zones[z]
        if not existing then
            existing={key=z,name=name or mapName(z) or "Zone",rows={}}
            result.zones[z]=existing
        end
        return existing
    end
    if zoneID then group(zoneID,zoneName); if zoneName then zonesByName[zoneName]=zoneID end end
    local function associate(z,name,row,kind)
        if not z then return end
        associated[row.id]=true
        local bucket=group(z,name)
        local existing=bucket.rows[row.id]
        if not existing then
            bucket.rows[row.id]={row=row,kind=kind}
        elseif kind=="origin" or (kind=="recorded" and existing.kind=="category") then
            existing.kind=kind
        end
    end
    local function associateDungeon(name,row)
        local bucket=result.dungeons[name]
        if not bucket then bucket={key=name,name=name,rows={}};result.dungeons[name]=bucket end
        bucket.rows[row.id]={row=row,kind="dungeon"}
    end
    local named=type(selectedDungeon)=="string" and rawequal(selectedDungeonOwner,AT.char)
    local outdoorOwner=watchOutdoorIndex and type(AT.char)=="table" and AT.char or nil
    local ownLog,nativeTotal,zoneLog,missingIndex=allQuestLog(captureZoneLog,named or outdoorOwner and "outdoor")
    result.namedDungeonLogIncomplete=named and missingIndex or nil
    if missingIndex and outdoorOwner and rawequal(outdoorOwner,AT.char) then
        result.outdoorLogPendingOwner=outdoorOwner
    end
    local localizedClass,classToken,classID=call(UnitClass,"player")
    if not id(classID) then classID=call(AT.ReadLevelGuideClassIdentity) end
    local version,buildID=call(GetBuildInfo)
    if not is(version,"string") or version~="1.60.1" or not (is(buildID,"number") or is(buildID,"string")) then buildID=nil end
    for qid,source in pairs(ownLog) do
        local entry,header,i=source.info,source.header,source.index
        local title=field(entry,"title") or call(Q.GetTitleForQuestID,qid)
        if id(qid) and not removedQuests[qid] then
            if not is(title,"string") or title=="" then title="Quest #"..qid end
                local row={id=qid,title=title,header=header,
                    complete=call(AT.IsQuestReadyForTurnIn or Q.ReadyForTurnIn,qid), logIndex=i,
                    level=field(entry,"level")}
                row.failed=ordinary(row.complete) and lifecycle.nativeFailed(qid,row.complete==true) or false
                row.complete=ordinary(row.complete) and row.complete==true
                if party then
                    row.party=call(AT.GetQuestPartySnapshot,qid)
                    row.partyPending=row.party and row.party.pending or false
                end
                if not id(row.level) then row.level=call(Q.GetQuestDifficultyLevel,qid) end
                if not id(row.level) then
                    local facts=AT.ForeverQuestFacts and AT.ForeverQuestFacts[qid]
                    if facts and id(facts[2]) then row.level=facts[2] end
                end
                local tag=call(Q.GetQuestTagInfo,qid)
                row.classQuest=lifecycle.heldClassQuest(qid,title,header,entry,tag,localizedClass,classToken,classID,buildID)
                if row.classQuest then result.classQuests.rows[qid]={row=row,kind="unassigned"} end
                local suggested=field(entry,"suggestedGroup")
                if not id(suggested) or suggested<=1 then suggested=call(Q.GetSuggestedGroupSize,qid) end
                if id(suggested) and suggested>1 then
                    row.group=true; row.groupSize=suggested
                else
                    local tags=Enum and Enum.QuestTag
                    row.group=tags and tags.Group~=nil and field(tag,"tagID")==tags.Group or false
                end
                local target,targetX,targetY=call(Q.GetNextWaypoint,qid)
                row.destination=zone(target)
                row.targetMap=target
                local instance,memberships=dungeonFor(row,nameIndex,insidePOI[qid] and instanceName or nil,instanceName)
                if instance then
                    if lifecycle.dungeonCollectionRetreated(row,entry,instance) then row.complete=false end
                    row.dungeon=instance
                    row.dungeons=memberships or {instance}
                    for _,name in ipairs(row.dungeons) do associateDungeon(name,row) end
                end
                row.verifiedDisplayDestination=lifecycle.verifiedDisplayDestination(row,target,targetX,targetY,legacyView,poi[qid])
                if row.verifiedDisplayDestination then row.destination=row.verifiedDisplayDestination end
                local accepted=origins[qid]
                local origin=not id(accepted) and bundledOrigin(qid)
                if id(origin) then row.origin=origin
                elseif id(accepted) then row.origin=accepted; row.recorded=true end
                result.rows[qid]=row
                result.total=result.total+1
                if row.origin then associate(row.origin,nil,row,row.recorded and "recorded" or "origin") end
                if row.destination then associate(row.destination,nil,row,"destination") end
                if zoneID and poi[qid] then associate(zoneID,zoneName,row,"destination") end
        end
    end
    -- The native total accounts for quests under collapsed log headers.
    -- Fall back to unique player-owned rows if the API omits the total.
    result.total=math.max(result.total,nativeTotal or 0)
    for key,bucket in pairs(result.zones) do
        if is(bucket.name,"string") and bucket.name~="Zone" then
            local previous=zonesByName[bucket.name]
            if previous==nil then zonesByName[bucket.name]=key
            elseif previous~=key then zonesByName[bucket.name]=false end
        end
    end
    for _,row in pairs(result.rows) do
        -- Exact, unambiguous native zone section is membership evidence, not proof of start NPC.
        if is(row.header,"string") and zonesByName[row.header] then
            associate(zonesByName[row.header],row.header,row,"category")
        end
        if not associated[row.id] and not row.dungeon then associate("at-other","Other quests",row,"unassigned") end
    end
    if party then
        local nextRetention,keep={},{}
        for qid,row in pairs(result.rows) do
            keep[qid]=true
            if row.partyPending then
                local memberships={}
                for key,bucket in pairs(result.zones) do
                    if bucket.rows[qid] then memberships[key]={name=bucket.name,kind=bucket.rows[qid].kind} end
                end
                nextRetention[qid]={row=row,memberships=memberships,instances=row.dungeons}
            end
        end
        for qid,held in pairs(partyRetained) do
            if not result.rows[qid] and partyTurnedIn[qid] and (removedQuests[qid] or call(Q.IsOnQuest,qid)==false) then
                local status=call(AT.GetQuestPartySnapshot,qid)
                if status and status.pending then
                    local row={}
                    for k,v in pairs(held.row) do row[k]=v end
                    row.partyOnly=true;row.partyPending=true;row.party=status
                    row.turnedIn=partyTurnedIn[qid]==true
                    result.rows[qid]=row
                    for key,membership in pairs(held.memberships) do associate(key,membership.name,row,membership.kind) end
                    for _,name in ipairs(held.instances or {}) do associateDungeon(name,row) end
                    keep[qid]=true
                    nextRetention[qid]=held
                end
            end
        end
        partyRetained=nextRetention
        for qid in pairs(partyTurnedIn) do if not keep[qid] then partyTurnedIn[qid]=nil end end
        if AT.TrimRankQuestPartyProgress then AT.TrimRankQuestPartyProgress(keep) end
    end
    -- A ready dungeon quest can still report its old header/waypoint.
    -- Discover its actual outdoor hand-in once per refresh, independently
    -- of raw category membership. Keep All Zones grouping unchanged.
    for qid in pairs(ownLog) do
        local quest=result.rows[qid]
        if quest and quest.dungeon and quest.complete and not quest.partyOnly then
            local m,x,y,_,_,referenceOnly=call(AT.GetReadyQuestTurnInPoint,qid)
            local z,name=zone(m)
            if z and z~=zoneID and ordinary(referenceOnly) and referenceOnly~=true
                and outdoorPointInZone(m,x,y,z) then
                local bucket=result.remoteReadyZones[z]
                if not bucket then
                    bucket={name=name or mapName(z) or "Zone",rows={}}
                    result.remoteReadyZones[z]=bucket
                end
                bucket.rows[qid]={row=quest,kind="destination"}
            end
        end
    end
    if insideDungeon then
        result.currentDungeon=(instanceName and result.dungeons[instanceName]) or {name=instanceName or "Dungeon",rows={}}
    elseif zoneID then
        -- Unlike the explicit browsing buckets, Current must not import a
        -- foreign log section through an acceptance history or a projected POI.
        local localRows={key=zoneID,name=zoneName or mapName(zoneID) or "Zone",rows={}}
        result.currentOutdoor=localRows
        local outdoorBucket=result.zones[zoneID].rows
        for qid,row in pairs(result.rows) do
            local membership=outdoorBucket[qid]
            if row.dungeon then
                if dungeonStageInZone(row,zoneID) then
                    localRows.rows[qid]=membership or {row=row,kind="destination"}
                end
            elseif membership then
                local category=is(row.header,"string") and zonesByName[row.header]
                local nativeMap=zone(call(Q.GetQuestUiMapID,qid,false))
                local foreign=category and category~=zoneID
                    or nativeMap and nativeMap~=zoneID
                    or row.destination and row.destination~=zoneID and category~=zoneID and row.origin~=zoneID
                local exactLocal=not row.partyOnly and row.verifiedDisplayDestination==zoneID
                if foreign and not row.partyOnly and not exactLocal then
                    if row.complete then
                        local m,x,y=call(AT.GetReadyQuestTurnInPoint,qid,zoneID)
                        exactLocal=outdoorPointInZone(m,x,y,zoneID)
                    else
                        local m,x,y=call(Q.GetNextWaypoint,qid)
                        exactLocal=outdoorPointInZone(m,x,y,zoneID)
                        -- A POI returned for a requested map may be projected from
                        -- the active world map. Only an explicit local record
                        -- can override a known foreign category.
                        local p=poi[qid]
                        local pm=field(p,"uiMapID") or field(p,"mapID")
                        if not exactLocal and id(pm) and zone(pm)==zoneID and field(p,"inProgress")==true then
                            exactLocal=true
                        end
                    end
                end
                if not foreign or exactLocal then localRows.rows[qid]=membership end
            end
        end
    end
    if renderHUD then lifecycle.updateRecent(result,poi) end
    if zoneLog then return result,zoneLog end
    return result
end
AT.BuildQuestHUDModel=build
function AT.GetLevelGuideQuestLog() return model and model.rows end

local function shareNotice(message)
    local chat=DEFAULT_CHAT_FRAME
    if chat and chat.AddMessage then chat:AddMessage("Nexus Quest: "..message)
    elseif print then print("Nexus Quest: "..message) end
end

local function stopSharing(reason)
    local job=shareJob
    if not job then return end
    shareJob=nil
    if reason then shareNotice(reason.." ("..job.attempted.." attempted).")
    elseif job.attempted==0 then shareNotice("No shareable quests in that selection.")
    else
        shareNotice("Tried to share "..job.attempted..(job.attempted==1 and " quest." or " quests.")
            .." Party members must accept in WoW.")
    end
end

local Share={rejected={},pending={}}

function Share.value(fn,...)
    local result=call(fn,...)
    if ordinary(result) then return result end
end

-- Read members once per synchronous HUD paint. A reentrant roster
-- event invalidates that snapshot. Share actions always read live data.
Share.rosterRevision=0
function Share.roster(keysOnly)
    local members={}
    if Share.value(IsInGroup)~=true or Share.value(IsInRaid)==true then return members end
    local n=Share.value(GetNumSubgroupMembers)
    for i=1,id(n) and math.min(n,4) or 0 do
        local unit="party"..i
        local guid=Share.value(UnitGUID,unit)
        local name=Share.value(GetUnitName,unit,true)
        if not is(name,"string") then name=Share.value(UnitName,unit) end
        if is(guid,"string") and is(name,"string") and name~="" then
            members[#members+1]=keysOnly and guid or {unit=unit,guid=guid,name=name}
        end
    end
    return members
end

function Share.key(roster)
    local keys={}
    for _,m in ipairs(roster) do keys[#keys+1]=m.guid end
    table.sort(keys)
    return table.concat(keys,"|")
end

function Share.missing(q,members)
    local missing,unknown,offered={},false,{}
    local rejected=Share.rejected[q]
    local pending=Share.pending[q]
    local now=Share.value(GetTime)
    if pending and is(now,"number") and now>=pending.expires then
        Share.pending[q]=nil;pending=nil
    end
    for _,m in ipairs(members) do
        if not rejected or not rejected[m.guid] then
            local has=Share.value(Q.IsUnitOnQuest,m.unit,q)
            if not ordinary(has) then has=nil end
            if has==true then
                if pending then pending.members[m.guid]=nil end
            elseif pending and pending.members[m.guid] then
                offered[#offered+1]=m
            elseif has==false and Share.value(UnitIsVisible,m.unit)==true and Share.value(UnitIsConnected,m.unit)==true then
                missing[#missing+1]=m
            else
                unknown=true
            end
        end
    end
    if pending and not next(pending.members) then Share.pending[q]=nil end
    return missing,unknown,offered
end

function Share.lookup(message,template,members)
    if not is(message,"string") or not is(template,"string") then return end
    local first,last=template:find("%%1%$s")
    if not first then first,last=template:find("%%s") end
    if not first then return end
    local function literal(str) return (str:gsub("([^%w])","%%%1")) end
    local name=message:match("^"..literal(template:sub(1,first-1)).."(.+)"..literal(template:sub(last+1)).."$")
    if not name then return end
    name=name:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    name=name:match("|h%[([^%]]+)%]|h") or name
    name=name:gsub("^%[",""):gsub("%]$","")
    local result
    for _,m in ipairs(members) do
        local exact=m.name==name
        local short=not name:find("-",1,true) and m.name:match("^[^-]+")==name
        if exact or short then
            if result then return end -- do not guess between identical short names
            result=m
        end
    end
    return result
end

function Share.feedback(message)
    local f=Share.feedbackFor
    if not f then return end
    local now=Share.value(GetTime)
    if not is(now,"number") or now>f.untilAt then return end
    local match=Share.lookup(message,ERR_QUEST_PUSH_ALREADY_DONE_S,f.roster)
    local reason=match and "already completed this quest."
    if not match then
        match=Share.lookup(message,ERR_QUEST_PUSH_INVALID_S,f.roster)
        reason=match and "is not eligible for this quest."
    end
    if not match or not f.recipients[match.guid] then return end
    local rejects=Share.rejected[f.q] or {}
    if rejects[match.guid] then return end
    Share.rejected[f.q]=rejects;rejects[match.guid]=true
    f.recipients[match.guid]=nil
    shareNotice(f.title..": "..match.name.." "..reason)
    if Share.refresh then Share.refresh() end
    if AT.RefreshQuestHUD then AT.RefreshQuestHUD() end
end

function Share.attempt(q,title,memberGUID)
    if not Q or not (AT.db and AT.db.enabled and AT.db.questHUDEnabled)
        or Share.value(IsInGroup)~=true or Share.value(InCombatLockdown)==true then return "stopped" end
    local push=QuestLogPushQuest or Q.QuestLogPushQuest
    local prior=Share.value(Q.GetSelectedQuest)
    if not push or not (id(prior) or prior==0) or removedQuests[q] or Share.value(Q.IsOnQuest,q)==false
        or Share.value(Q.IsPushableQuest,q)~=true then return end
    local roster=Share.roster()
    local key=Share.key(roster)
    if Share.groupKey and key~=Share.groupKey then
        Share.groupKey=key;Share.pending={};Share.rejected={};Share.feedbackFor=nil
        return "stopped"
    end
    Share.groupKey=key
    local missing,_,offered=Share.missing(q,roster)
    if #offered>0 then return "pending" end -- WoW can only make a group offer
    if #missing==0 then return end
    if memberGUID then
        local stillMissing=false
        for _,m in ipairs(missing) do if m.guid==memberGUID then stillMissing=true;break end end
        if not stillMissing then return end
    end
    local now=Share.value(GetTime)
    if not is(now,"number") then return end
    if Share.lastOffer and now<Share.lastOffer+4 then return "wait" end
    Share.value(Q.SetSelectedQuest,q)
    if Share.value(Q.GetSelectedQuest)~=q then return end
    local recipients={}
    for _,m in ipairs(missing) do recipients[m.guid]=true end
    Share.feedbackFor={q=q,title=title,untilAt=now+2.5,roster=roster,recipients=recipients}
    Share.pending[q]={members=recipients,expires=now+20}
    Share.lastOffer=now
    local intent=call(AT.AdvertiseNexusQuestShare,q,recipients)
    if Share.value(Q.GetSelectedQuest)~=q then
        call(AT.CancelNexusQuestShareIntent,intent)
        Share.pending[q],Share.feedbackFor=nil,nil
        return "blocked"
    end
    local ok,result=pcall(push)
    if not ok or ordinary(result) and result==false then call(AT.CancelNexusQuestShareIntent,intent) end
    if prior~=q and Share.value(Q.GetSelectedQuest)==q then Share.value(Q.SetSelectedQuest,prior) end
    if not ok or ordinary(result) and result==false then
        Share.pending[q],Share.feedbackFor=nil,nil
        return "blocked"
    end
    return "attempted"
end

function Share.snapshot(scope,includePending)
    local z,name,map=playerZone()
    if logCache and not logCache.full then logDirty=true end
    -- Keep the new display witness out of bulk sharing eligibility.
    local snapshot=build(z,name,map,nil,nil,true)
    local bucket=snapshot.currentDungeon or snapshot.currentOutdoor
    local roster,rows,unknown=Share.roster(),{},false
    for q,row in pairs(snapshot.rows) do
        local matches=scope=="all" or scope=="dungeons" and row.dungeon or scope=="zone" and bucket and bucket.rows[q]
        if matches and not row.partyOnly and Share.value(Q.IsPushableQuest,q)==true then
            local missing,uncertain,offered=Share.missing(q,roster)
            unknown=unknown or uncertain
            if (#missing>0 and #offered==0) or (includePending and #offered>0) then
                rows[#rows+1]={qid=q,title=row.title,order=row.logIndex or 0,missing=missing,offered=offered,
                    level=row.level,origin=row.origin,recorded=row.recorded,dungeon=row.dungeon,header=row.header,
                    destination=row.destination}
            end
        end
    end
    table.sort(rows,function(a,b) return a.order==b.order and a.qid<b.qid or a.order<b.order end)
    return rows,unknown,#roster
end

local function shareQuests(scope)
    if shareJob then shareNotice("A share batch is already running.");return end
    if Share.value(IsInGroup)~=true or Share.value(IsInRaid)==true then shareNotice("Join a party to share quests.");return end
    if Share.value(InCombatLockdown)==true then shareNotice("Share quests after combat.");return end
    if not (Q and Q.IsUnitOnQuest and Q.IsPushableQuest and C_Timer and C_Timer.After) then
        shareNotice("Bulk quest verification is unavailable on this client.");return
    end
    local rows=Share.snapshot(scope)
    local job={attempted=0,next=1}
    shareJob=job
    local function step()
        if shareJob~=job then return end
        while job.next<=#rows do
            local row=rows[job.next]
            local result=Share.attempt(row.qid,row.title)
            if result=="wait" then C_Timer.After(4,step);return end
            job.next=job.next+1
            if result=="stopped" then stopSharing("Sharing stopped");return end
            if result=="blocked" then stopSharing("WoW blocked a share; the rest of the batch was stopped");return end
            if result=="attempted" then
                job.attempted=job.attempted+1
                if Share.refresh then Share.refresh() end
                if job.next<=#rows then C_Timer.After(4,step) else stopSharing() end
                return
            end
        end
        stopSharing()
    end
    step()
end


local function progressChanged(qid)
    local current=Q and call(Q.GetQuestObjectives,qid)
    if not is(current,"table") then return false end
    local before=observedObjectives[qid]
    local after,changed={},false
    for index=1,math.min(#current,24) do
        local o=current[index]
        local description=field(o,"text")
        local count=field(o,"numFulfilled")
        local required=field(o,"numRequired")
        local finished=field(o,"finished")
        if is(description,"string") or is(count,"number") or is(finished,"boolean") then
            local old=before and before[index]
            -- The observed objective row is internal and immutable.
            -- Reuse it only when every ordinary field is identical;
            -- still read the native objective and publish the full new
            -- index so unknown/disappearing rows have the same behavior.
            if old and type(description)=="string" and type(count)=="number"
                and type(required)=="number" and type(finished)=="boolean"
                and rawequal(old.description,description) and rawequal(old.count,count)
                and rawequal(old.required,required) and rawequal(old.finished,finished) then
                after[index]=old
            else
                after[index]={description=description,count=count,required=required,finished=finished}
            end
            if old then
                if finished==true and old.finished==false then changed=true
                elseif is(count,"number") and is(old.count,"number") and count~=old.count then changed=true
                elseif not (is(count,"number") and is(old.count,"number")) and is(description,"string")
                    and is(old.description,"string") and description~=old.description then changed=true end
            end
        end
    end
    -- Don't reset a known baseline just because objectives are loading.
    if next(after) then observedObjectives[qid]=after end
    return changed
end

local function refreshHighlights(inspectProgress)
    if not model then return false end
    local zone=model.current
    local ids,previous,progress={},{},{}
    -- Zone assignment describes where the quest was picked up or grouped,
    -- not necessarily where the player can work on its current objective.
    for qid,row in pairs(model.rows) do
        if not row.partyOnly and call(AT.IsQuestExcluded,qid)~=true then
            ids[qid]=true
        end
    end
    for qid,state in pairs(highlights) do
        ids[qid]=true; previous[qid]=state.area
    end
    if inspectProgress then
        for qid,row in pairs(model.rows) do
            if not row.partyOnly and not row.complete and call(AT.IsQuestExcluded,qid)~=true and progressChanged(qid) then
                ids[qid]=true; progress[qid]=true
            end
        end
        for qid in pairs(observedObjectives) do
            if not model.rows[qid] or model.rows[qid].complete then observedObjectives[qid]=nil end
        end
    end
    -- Taxi transit cannot provide a ground objective/turn-in proximity
    -- receipt. Keep ordinary quest progress and navigation labels live,
    -- but stop repeatedly projecting the entire held quest set beneath
    -- a confirmed passenger. Do not treat an unknown taxi read as travel.
    local taxi=call(UnitOnTaxi,"player")==true
    local sample=AT.SampleQuestAreas
    local pause=lifecycle.taxiAreaPause
    local areas
    if taxi then
        if not pause or pause.owner~=AT.char or pause.db~=AT.db or pause.provider~=sample then
            -- This visual proximity cache belongs to the HUD alone.
            -- An empty sample retires the previous exact inside points
            -- once, rather than keeping a stale preflight ground receipt.
            local reset=call(sample,{}, {})
            lifecycle.taxiAreaPause={owner=AT.char,db=AT.db,provider=sample,reset=is(reset,"table")}
        end
        areas={}
    else
        lifecycle.taxiAreaPause=nil
        if pause and not pause.reset and pause.owner==AT.char and pause.db==AT.db
            and pause.provider==sample then call(sample,{}, {}) end
        areas=call(sample,ids,previous) or {}
    end
    local changed=false
    for qid in pairs(ids) do
        local row=model.rows[qid]
        local old=highlights[qid]
        local area=areas[qid]
        local watch=old and old.progress
        local missed
        if not row or row.partyOnly or call(AT.IsQuestExcluded,qid)==true then
            area,watch=nil,nil
        elseif row.complete then
            area,watch=not taxi and area=="near" and "near" or nil,nil
        elseif taxi then
            -- Never carry a preflight nearby/inside/missed cue forward.
            -- Native objective progress can still arrive from the party;
            -- keep its ordinary same-zone receipt independently.
            area=nil
            if progress[qid] then watch=zone or true end
            if watch and watch~=(zone or true) then watch=nil end
        elseif area=="inside" or area=="near" then
            if progress[qid] then watch=zone or true end
        elseif area=="outside" then
            area,watch=nil,nil
        elseif area=="possible_exit" and old and old.zone==zone and not old.missed then
            missed=true
            area=old.area
        elseif area=="possible_exit" then
            area,watch=nil,nil
        else
            -- Location can disappear briefly. Keep established state in the
            -- same zone, but do not label an unverified update “in area.”
            if old and old.zone==zone then area=old.area end
            if progress[qid] then watch=zone or true end
            if watch and watch~=(zone or true) then watch=nil end
        end
        if area or watch then
            -- Ordinary identical visual state already owns this row.
            -- Reuse it rather than allocating a replacement every poll.
            if not old or old.area~=area or old.progress~=watch or old.zone~=zone or old.missed~=missed then
                highlights[qid]={area=area,progress=watch,zone=zone,missed=missed}
            end
        else highlights[qid]=nil end
        if area~=(old and old.area) or watch~=(old and old.progress) then changed=true end
    end
    return changed
end

function AT.GetRankQuestHighlight(qid)
    local state=highlights[qid]
    return state and state.area, state and state.progress~=nil
end

local function color(region,r,g,b,a) region:SetColorTexture(r,g,b,a or 1) end
local function text(parent,template)
    local f=parent:CreateFontString(nil,"OVERLAY",template or "GameFontHighlight")
    f:SetJustifyH("LEFT")
    return f
end
local function box(parent,layer)
    local r=parent:CreateTexture(nil,layer or "BACKGROUND")
    return r
end
local function button(parent,value,x,y,w,h,onclick)
    local b=CreateFrame("Button",nil,parent)
    b:SetSize(w,h); b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    b.fill=box(b);b.fill:SetAllPoints(b); color(b.fill,.11,.17,.21,.9)
    b.label=text(b,"GameFontHighlightSmall");b.label:SetPoint("CENTER");b.label:SetText(value)
    b:SetScript("OnEnter",function() b.fill:SetAlpha(.63) end)
    b:SetScript("OnLeave",function() b.fill:SetAlpha(1) end)
    b:SetScript("OnClick",onclick)
    return b
end
local function wheelFrame(parent,step,questItems)
    -- Use the native scroll viewport, not UIPanelScrollFrameTemplate:
    -- the latter creates a visible slider and arrow buttons.
    local f=CreateFrame("ScrollFrame",nil,parent)
    f:EnableMouse(true)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function(self,delta)
        if questItems and call(AT.IsRankQuestItemLayoutLocked) then return end
        if not is(delta,"number") or delta~=delta then return end
        local height=self:GetHeight()
        if not is(height,"number") or height<1 then return end
        local range=math.max(0,(self.contentHeight or 0)-height)
        local current=self:GetVerticalScroll()
        self:SetVerticalScroll(math.max(0,math.min(range,current-delta*step)))
    end)
    return f
end
local function setExtent(scroll,child,height)
    local extent=math.max(2,height)
    child:SetHeight(extent)
    scroll.contentHeight=extent
    local visible=scroll:GetHeight()
    if not is(visible,"number") or visible<1 then return end
    local current=scroll:GetVerticalScroll()
    local limit=math.max(0,extent-visible)
    if current>limit then scroll:SetVerticalScroll(limit) end
end

function Share.source(data)
    local known=call(AT.GetShareQuestStart,data.qid,data.origin,data.dungeon)
    if is(known,"string") and known~="" then return known end
    local origin=id(data.origin) and mapName(data.origin)
    if is(origin,"string") and origin~="" then
        return (data.recorded and "Accepted in: " or "Starts in: ")..origin
    end
    -- A dungeon, objective waypoint or quest-log header is context, not a
    -- verified origin. Never relabel a destination as the pickup location.
    local context=data.dungeon and ("Dungeon: "..data.dungeon)
    if not context and id(data.destination) then
        local destination=mapName(data.destination)
        if destination then context="Objective: "..destination end
    end
    if not context and is(data.header,"string") and data.header~="" then context="Quest log: "..data.header end
    return "Start location unknown"..(context and ("  |  "..context) or "")
end

function Share.refresh()
    local f=Share.window
    if not f or not f:IsShown() then return end
    local rows,unknown,members=Share.snapshot("all",true)
    local status
    if members==0 then status="Join a party to verify quests."
    elseif #rows==0 then status="No verified quests to share right now."
    else
        local available=0
        for _,data in ipairs(rows) do if #data.offered==0 then available=available+1 end end
        status=available.." ready to share  |  "..(#rows-available).." pending"
    end
    if unknown then status=status.." Some party progress is unavailable." end
    f.summary:SetText(status)
    local offset=0
    for i,data in ipairs(rows) do
        local row=f.rows[i]
        if not row then
            row=CreateFrame("Frame",nil,f.content)
            row:SetSize(438,62)
            local fill=box(row);fill:SetAllPoints(row);color(fill,.14,.19,.18,.50)
            row.title=text(row,"GameFontNormal");row.title:SetPoint("TOPLEFT",10,-7);row.title:SetWidth(347)
            row.title:SetJustifyH("LEFT");row.title:SetWordWrap(false)
            row.source=text(row,"GameFontHighlightSmall");row.source:SetPoint("TOPLEFT",10,-25)
            row.source:SetWidth(347);row.source:SetJustifyH("LEFT");row.source:SetWordWrap(true)
            row.source:SetTextColor(.87,.83,.66)
            row.detail=text(row,"GameFontHighlightSmall");row.detail:SetWidth(347)
            row.detail:SetJustifyH("LEFT");row.detail:SetWordWrap(true)
            row.action=button(row,"Share",0,0,58,25,function()
                if not row.qid or row.offerPending or not f:IsShown() then return end
                if shareJob then shareNotice("Stop or finish the bulk share first.");return end
                local chosen,title=row.qid,row.questTitle
                local result=Share.attempt(chosen,title)
                if result=="attempted" then shareNotice("Offer attempted: "..title)
                elseif result=="wait" then shareNotice("Wait a moment before sending another offer.")
                elseif result=="pending" then shareNotice("A group offer for this quest is still pending.")
                elseif result=="stopped" then shareNotice("Sharing is unavailable during combat or outside a party.")
                elseif result=="blocked" then shareNotice("WoW blocked that share.")
                else shareNotice("No verified recipient still needs that quest.") end
                Share.refresh()
            end)
            row.action:ClearAllPoints();row.action:SetPoint("RIGHT",row,"RIGHT",-8,0)
            row.action:RegisterForClicks("LeftButtonUp")
            f.rows[i]=row
        end
        local names,pendingNames={},{}
        for _,m in ipairs(data.missing) do names[#names+1]=m.name end
        for _,m in ipairs(data.offered) do pendingNames[#pendingNames+1]=m.name end
        row.qid,row.questTitle=data.qid,data.title
        row.title:SetText(id(data.level) and ("["..data.level.."] "..data.title) or data.title)
        row.source:SetText(Share.source(data))
        local detail=#names>0 and ("Not in log: "..table.concat(names,", ")) or ""
        if #pendingNames>0 then detail=detail..(#names>0 and "\n" or "").."Offer pending: "..table.concat(pendingNames,", ") end
        row.detail:SetText(detail)
        row.offerPending=#pendingNames>0
        row.action.label:SetText(row.offerPending and "Pending" or "Share")
        if row.action.SetEnabled then row.action:SetEnabled(not row.offerPending) end
        local sourceH=math.max(12,call(row.source.GetStringHeight,row.source) or 12)
        local detailH=math.max(12,call(row.detail.GetStringHeight,row.detail) or 12)
        row.detail:ClearAllPoints();row.detail:SetPoint("TOPLEFT",10,-29-sourceH)
        row:SetHeight(math.max(61,38+sourceH+detailH))
        row:ClearAllPoints();row:SetPoint("TOPLEFT",f.content,"TOPLEFT",0,-offset)
        offset=offset+row:GetHeight()+3
        row:Show()
    end
    for i=#rows+1,#f.rows do f.rows[i].qid=nil; f.rows[i]:Hide() end
    setExtent(f.scroll,f.content,offset)
end

function Share.open()
    if not Share.window then
        local f=CreateFrame("Frame","NQTShareVerify",UIParent)
        f:SetSize(474,407);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG")
        f:SetClampedToScreen(true);f:EnableMouse(true);f:SetMovable(true)
        local back=box(f);back:SetAllPoints(f);color(back,.042,.065,.061,.99)
        local rule=box(f,"ARTWORK");rule:SetHeight(2);rule:SetPoint("TOPLEFT",12,-36)
        rule:SetPoint("TOPRIGHT",-12,-36);color(rule,.34,.68,.40,.8)
        local title=text(f,"GameFontNormalLarge");title:SetPoint("TOPLEFT",16,-12);title:SetText("Share Verify")
        f.summary=text(f,"GameFontHighlightSmall");f.summary:SetPoint("TOPLEFT",16,-47)
        f.summary:SetWidth(442);f.summary:SetHeight(31);f.summary:SetWordWrap(true);f.summary:SetJustifyH("LEFT")
        local close=button(f,"X",0,0,24,22,function() f:Hide() end)
        close:ClearAllPoints();close:SetPoint("TOPRIGHT",-10,-9);close:RegisterForClicks("LeftButtonUp")
        local drag=CreateFrame("Frame",nil,f);drag:SetPoint("TOPLEFT");drag:SetPoint("TOPRIGHT",-44,0);drag:SetHeight(36)
        drag:EnableMouse(true);drag:SetScript("OnMouseDown",function(_,key)
            if key=="LeftButton" and f.StartMoving then f:StartMoving() end
        end)
        drag:SetScript("OnMouseUp",function() if f.StopMovingOrSizing then f:StopMovingOrSizing() end end)
        f.scroll=wheelFrame(f,65);f.scroll:SetPoint("TOPLEFT",16,-83);f.scroll:SetPoint("BOTTOMRIGHT",-16,16)
        f.content=CreateFrame("Frame",nil,f.scroll);f.content:SetSize(438,2)
        f.scroll:SetScrollChild(f.content)
        f.rows={}
        Share.window=f
        if type(UISpecialFrames)=="table" then UISpecialFrames[#UISpecialFrames+1]="NQTShareVerify" end
    end
    Share.window:Show()
    Share.refresh()
end



function lifecycle.timerClock()
    local now=call(GetTime)
    if is(now,"number") and now==now and now>=0 and now<math.huge then return now end
end
function lifecycle.timerExpired(ticket)
    local now=lifecycle.timerClock()
    if now and ticket then
        if ticket.at==nil then ticket.at=now
        else return now<ticket.at or now-ticket.at>=.5 end
    end
    return false
end
function lifecycle.accepted(fn,...)
    if not is(fn,"function") then return false end
    local ok,result=pcall(fn,...)
    return ok and ordinary(result) and result~=false
end
function lifecycle.timerCancel(timer)
    if ordinary(timer) and timer then
        local method=call(function()return timer.Cancel end)
        if is(method,"function") then lifecycle.accepted(method,timer) end
    end
end
function lifecycle.armTimer(fn,delay,callback,needsCancel)
    if not is(fn,"function") then return false end
    local accepted,premature,consumed
    local ok,result=pcall(fn,delay,function()
        if accepted==nil then premature=true;return end
        if not accepted or consumed then return end
        consumed=true;callback()
    end)
    accepted=ok and not premature and ordinary(result) and result~=false
    if accepted and needsCancel then
        local cancel=call(function()return result and result.Cancel end)
        accepted=is(cancel,"function")
    end
    return accepted,accepted and needsCancel and result or nil
end
-- Clock and hover are optional display observers, not core quest
-- state. Accept only a cancellable ordinary ticker, do not let a
-- synchronous or retired callback paint a newly assigned row, and
-- recover a missing callback from the existing HUD event/poll path.
function lifecycle.armRepeater(delay,callback)
    local fn=C_Timer and C_Timer.NewTicker
    if not is(fn,"function") then return end
    local ticket={at=lifecycle.timerClock()}
    local arming,premature=true,false
    local ok,result=pcall(fn,delay,function()
        if arming then premature=true;return end
        if not ticket.active then return end
        ticket.at=lifecycle.timerClock()
        callback()
    end)
    arming=false
    local cancel=ok and ordinary(result) and call(function()return result and result.Cancel end)
    if ok and ordinary(result) and is(cancel,"function") then
        if premature then lifecycle.timerCancel(result);return end
        ticket.active,ticket.handle=true,result
        return ticket
    end
end
function lifecycle.retireRepeater(ticket)
    if not ticket then return end
    ticket.active=false
    lifecycle.timerCancel(ticket.handle)
end
function lifecycle.repeaterStale(ticket)
    if not ticket or not ticket.active then return true end
    local now=lifecycle.timerClock()
    if not now then return false end
    if not ticket.at then ticket.at=now;return false end
    return now<ticket.at or now-ticket.at>=3.2
end
local function pushRefresh()
    if not lifecycle.wants() then return end
    if refreshPending then
        if not lifecycle.timerExpired(refreshPending) then
            refreshPending.revision=refreshPending.revision+1
            return true
        end
        refreshPending=nil
        lifecycle.timerCancel(lifecycle.timer);lifecycle.timer=nil
    end
    local token={at=lifecycle.timerClock(),revision=0,owner=AT.char,profile=AT.db,clock=GetTime};refreshPending=token
    local function run()
        if refreshPending~=token then return end
        refreshPending,initialPaintPending,lifecycle.timer=nil,nil,nil
        if lifecycle.wants() then
            if token.verifyShare and token.verifyOwner==AT.char and token.verifyDB==AT.db then call(Share.refresh) end
            AT.RefreshQuestHUD()
        end
    end
    local new,after=C_Timer and C_Timer.NewTimer,C_Timer and C_Timer.After
    if not is(new,"function") and not is(after,"function") then run();return true end
    local accepted,timer=lifecycle.armTimer(new,.12,run,true)
    if not accepted then accepted=lifecycle.armTimer(after,.12,run,false) end
    if accepted then lifecycle.timer=timer
    elseif refreshPending==token then refreshPending=nil end
    return accepted
end
-- Party progress has already invalidated the exact affected snapshots.
-- Join the existing HUD paint ticket instead of rebuilding the entire
-- quest model synchronously and again on the pending quest/bag timer.
function AT.QueueQuestHUDPartyRefresh()
    if not hud or not lifecycle.wants() then return false end
    return pushRefresh()==true
end
-- Tracking-order edits are user/UI events, not a new poll or watch.
function AT.RefreshTrackingOrderHUD()
    if hud and lifecycle.wants() and not AT.db.questHUDCollapsed then pushRefresh() end
end
local function noteRemoval(qid)
    removedQuests[qid]=true
    if lifecycle.pruneItemDataReceipts then lifecycle.pruneItemDataReceipts(qid,false) end
    if logCache then logCache.rows[qid]=nil end
    logDirty=true
end
function AT.RefreshRankQuestAfterAbandon(qid)
    local function reconcile()
        if call(Q.IsOnQuest,qid)==false then
            noteRemoval(qid)
            if AT.ForgetRemovedQuest then AT.ForgetRemovedQuest(qid) end
        end
        pushRefresh()
    end
    reconcile()
    if not removedQuests[qid] and C_Timer and C_Timer.After then C_Timer.After(.35,reconcile) end
end
local function openQuest(qid)
    if type(QuestMapFrame_OpenToQuestDetails)=="function" then call(QuestMapFrame_OpenToQuestDetails,qid)
    elseif QuestUtil then call(QuestUtil.OpenQuestDetails,qid) end
end
local function stopQuestHover()
    hover=nil
    local ticket=tooltipTicker;tooltipTicker=nil
    lifecycle.retireRepeater(ticket)
    if questTooltip then questTooltip:Hide() end
end
local function addPartyTooltip(tip,snapshot,stock)
    if not snapshot or #snapshot.members==0 then return end
    if not stock then tip:AddLine("Party progress",.48,.91,.82) end
    for _,member in ipairs(snapshot.members) do
        local counts=member.lastCounts or member.counts
        if not stock or not member.counts then
            tip:AddLine(member.name .. (member.status and (": "..member.status) or ""),.78,.92,.91,true)
        end
        if counts and (not stock or member.lastCounts) then
            for _,o in ipairs(counts) do
                local summary=o.current.."/"..o.total
                local desc=o.desc
                if is(desc,"string") and desc~="" and not desc:find(summary,1,true) then summary=desc.."  |  "..summary
                elseif is(desc,"string") and desc~="" then summary=desc end
                local left=o.total-o.current
                if left>0 then summary=summary.."  ("..left.." remaining)" end
                tip:AddLine(summary,.86,.90,.96,true)
            end
        end
    end
end
local partySnapshotChanged
local function drawQuestHover()
    local state=hover
    local row=state and state.row
    if not (row and state.qid==row.qid and (not row.IsVisible or row:IsVisible())
        and (not row.IsMouseOver or row:IsMouseOver())) then stopQuestHover();return end
    if not questTooltip then
        questTooltip=call(CreateFrame,"GameTooltip","AutoTrackRankQuestTooltip",UIParent,"GameTooltipTemplate")
        if not questTooltip then return end
        questTooltip:Hide()
    end
    local tip=questTooltip
    tip:SetOwner(row,"ANCHOR_LEFT")
    if tip.ClearLines then tip:ClearLines() end
    if not row.partyOnly and lifecycle.nativeFailed(state.qid) then
        tip:SetText(row.title:GetText())
        tip:AddLine(lifecycle.failedCaption(),1,.55,.47,true)
        tip:Show()
        return
    end
    local snapshot=call(AT.GetQuestPartySnapshot,state.qid,true)
    local rendered=model and model.rows[state.qid]
    if rendered and partySnapshotChanged(rendered.party,snapshot) then pushRefresh() end
    local usingStock=false
    if snapshot and not snapshot.hasSharedResolution and not row.partyOnly and tip.SetQuestPartyProgress and C_TooltipInfo
        and C_TooltipInfo.GetQuestPartyProgress then
        usingStock=call(tip.SetQuestPartyProgress,tip,state.qid,false,false)==true
    end
    if not usingStock then
        tip:SetText(row.title:GetText())
        if not row.partyOnly then
            local objectives=Q and call(Q.GetQuestObjectives,state.qid)
            if is(objectives,"table") then
                for _,o in ipairs(objectives) do
                    local line=field(o,"text")
                    if is(line,"string") then tip:AddLine(line,.8,.88,.91,true) end
                end
            end
        end
    end
    if row.isGroupQuest then
        local description=row.groupSize and ("Group quest  |  "..row.groupSize.." players recommended") or "Group quest"
        tip:AddLine(description,1,.76,.38,true)
    end
    if row.clockShown and row.clockSeconds and not row.partyOnly then
        tip:AddLine("Time left: "..row.clock:GetText().."  |  Live quest timer",1,.78,.41,true)
    end
    if row.feeText and not row.partyOnly then
        tip:AddLine(row.feeText,1,row.feeShort and .52 or .78,.40,true)
    end
    addPartyTooltip(tip,snapshot,usingStock)
    if not row.partyOnly then
        tip:AddLine("Click: open on map  |  Ctrl-click: queue  |  Right-click: exclude",.48,.91,.82,true)
    end
    tip:Show()
end
function lifecycle.refreshHoverTicker(repaint)
    if not hover or call(AT.IsQuestPartyProgressActive)~=true
        or not lifecycle.repeaterStale(tooltipTicker) then return end
    local old=tooltipTicker;tooltipTicker=nil
    lifecycle.retireRepeater(old)
    if repaint then drawQuestHover() end
    if hover then tooltipTicker=lifecycle.armRepeater(.55,drawQuestHover) end
end
local function startQuestHover(row)
    stopQuestHover()
    if not row.qid then return end
    hover={row=row,qid=row.qid}
    drawQuestHover()
    lifecycle.refreshHoverTicker(false)
end

local function openRowMenu(row)
    local qid=row.qid
    if not qid or row.partyOnly or not AT.char or not AT.OpenRankQuestMenu then return end
    stopQuestHover()
    AT.OpenRankQuestMenu(row,qid,{
        minimized=AT.char.rankQuestMinimized and AT.char.rankQuestMinimized[qid],
        locked=AT.db.rankQuestLocked,
        failed=function() return lifecycle.nativeFailed(qid) end,
        refresh=pushRefresh,
        toggleMinimized=function()
            local state=AT.char.rankQuestMinimized or {}
            state[qid]=not state[qid] or nil
            AT.char.rankQuestMinimized=state
            pushRefresh()
        end,
        toggleLock=function()
            AT.db.rankQuestLocked=not AT.db.rankQuestLocked
            if AT.OnRankQuestLockChanged then AT.OnRankQuestLockChanged() end
        end,
    })
end

local function makeQuestItemTile(b,n)
    local item=CreateFrame("Button",nil,b)
    item:SetSize(30,30);item:SetPoint("TOPRIGHT",-12,-28-(n-1)*33)
    item.icon=box(item,"ARTWORK");item.icon:SetAllPoints(item)
    item.border=box(item,"BACKGROUND");item.border:SetPoint("TOPLEFT",-1,1);item.border:SetPoint("BOTTOMRIGHT",1,-1)
    item.count=text(item,"GameFontNormalSmall");item.count:SetPoint("BOTTOMRIGHT",-2,0)
    item.cooldownShade=box(item,"OVERLAY")
    item.cooldownShade:SetAllPoints(item);color(item.cooldownShade,0,0,0,.64);item.cooldownShade:Hide()
    item.cooldownText=text(item,"GameFontNormal")
    item.cooldownText:SetPoint("CENTER",item,"CENTER",0,1)
    item.cooldownText:SetFont(STANDARD_TEXT_FONT or "Fonts/FRIZQT__.TTF",11,"OUTLINE")
    item.cooldownText:SetTextColor(1,.93,.66);item.cooldownText:Hide()
    if item.cooldownText.SetDrawLayer then item.cooldownText:SetDrawLayer("OVERLAY",3) end
    if item.count.SetDrawLayer then item.count:SetDrawLayer("OVERLAY",2) end
    item:SetScript("OnEnter",function(self)
        if GameTooltip and self.link then
            GameTooltip:SetOwner(self,"ANCHOR_LEFT")
            if GameTooltip.SetHyperlink then pcall(GameTooltip.SetHyperlink,GameTooltip,self.link) end
            if InCombatLockdown and InCombatLockdown() then GameTooltip:AddLine("If this item was not visible before combat, use it from your bags.",1,.79,.39,true) end
            GameTooltip:Show()
        end
    end)
    item:SetScript("OnLeave",function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    item:Hide()
    return item
end

local function addRow(n)
    local b=CreateFrame("Button",nil,hud.content)
    b:RegisterForClicks("RightButtonUp")
    b.fill=box(b);b.fill:SetAllPoints(b)
    b.mark=box(b,"ARTWORK");b.mark:SetPoint("TOPLEFT");b.mark:SetPoint("BOTTOMLEFT");b.mark:SetWidth(2)
    b.title=text(b);b.title:SetPoint("TOPLEFT",12,-9);b.title:SetWordWrap(false)
    b.xp=text(b,"GameFontNormalSmall");b.xp:SetPoint("TOPRIGHT",-12,-9);b.xp:SetJustifyH("RIGHT");b.xp:SetWordWrap(false);b.xp:Hide()
    b.detail=text(b,"GameFontHighlightSmall");b.detail:SetPoint("TOPLEFT",12,-29);b.detail:SetWordWrap(false)
    b.objectives={}
    b.objectiveMobIcons,b.objectiveMobHits={},{}
    -- Use actual mouse-enabled frames. A FontString has no frame level and
    -- cannot reliably act as a secure overlay's geometry/input target.
    local titleHit=CreateFrame("Button",nil,b)
    titleHit:RegisterForClicks("LeftButtonUp","RightButtonUp")
    titleHit:EnableMouse(true)
    b.titleHit=titleHit
    local npcHit=CreateFrame("Button",nil,b)
    npcHit:RegisterForClicks("LeftButtonUp")
    npcHit:EnableMouse(true)
    -- Absorb clicks when the secure layer is unavailable, without opening
    -- the quest, invoking a protected Lua call, or changing the target.
    npcHit:SetScript("OnClick",function() end)
    npcHit:Hide()
    b.npcHit=npcHit
    local item=makeQuestItemTile(b,1)
    b.itemTiles={item}
    b.item=item
    b.badge=text(b,"GameFontNormalSmall");b.badge:SetPoint("TOPLEFT",11,-9)
    b.groupIcon=box(b,"ARTWORK")
    b.groupIcon:SetTexture("Interface/TargetingFrame/UI-RaidTargetingIcon_8")
    b.groupIcon:Hide()
    local circle=CreateFrame("Button",nil,b)
    circle:SetSize(21,21);circle:SetPoint("TOPLEFT",b,"TOPLEFT",9,-7)
    circle:RegisterForClicks("LeftButtonUp","RightButtonUp")
    circle.icon=box(circle,"ARTWORK")
    circle.icon:SetAllPoints(circle)
    circle.icon:SetTexture("Interface/AddOns/NQT/QueueBadge.tga")
    circle.dot=text(circle,"GameFontNormalSmall");circle.dot:SetPoint("CENTER");circle.dot:SetText("•")
    circle:SetScript("OnClick",function(self,key)
        if key=="RightButton" then openRowMenu(b);return end
        if not self.available or not b.qid or not AT.ToggleQuestHUDManualFocus
            or lifecycle.nativeFailed(b.qid) and call(AT.GetQuestHUDManualFocus)~=b.qid then return end
        AT.ToggleQuestHUDManualFocus(b.qid)
        pushRefresh()
    end)
    circle:SetScript("OnEnter",function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_LEFT")
        GameTooltip:SetText(self.available and (self.pinned and "Resume automatic tracking" or (self.turnin and "Track turn-in location" or "Track this quest")) or "This quest cannot be tracked")
        GameTooltip:Show()
    end)
    circle:SetScript("OnLeave",function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    b.circle=circle
    b:SetScript("OnClick",function(self,key)
        if key=="RightButton" then openRowMenu(self) end
    end)
    titleHit:SetScript("OnClick",function(_,key)
        local qid=b.qid
        if not qid or b.partyOnly then return end
        if key=="RightButton" then openRowMenu(b);return end
        if IsControlKeyDown and IsControlKeyDown() and AT.ToggleQuestTrackingOrder then
            if lifecycle.nativeFailed(qid) and not call(AT.GetQuestOrderPosition,qid) then return end
            local ok,msg=(lifecycle.orderClick or AT.ToggleQuestTrackingOrder)(qid)
            if not ok and msg then AT.Say(msg) end
        else
            openQuest(qid)
        end
        pushRefresh()
    end)
    local function onQuestEnter()
        b.fill:SetAlpha(.55)
        startQuestHover(b)
    end
    local function onQuestLeave()
        b.fill:SetAlpha(1)
        if hover and hover.row==b then stopQuestHover() end
    end
    b:SetScript("OnEnter",onQuestEnter)
    b:SetScript("OnLeave",onQuestLeave)
    titleHit:SetScript("OnEnter",onQuestEnter)
    titleHit:SetScript("OnLeave",onQuestLeave)
    hud.rows[n]=b
    return b
end
local function describe(e)
    local row=e.row
    if row.failed and not row.partyOnly then return lifecycle.failedCaption() end
    if row.complete and not row.partyOnly then return "Ready to turn in" end
    if row.partyOnly then return row.turnedIn and "Turned in by you" or "Not in your quest log" end

    local kind=e.kind
    if kind=="dungeon" or kind=="unassigned" then return nil end
    if kind=="origin" or kind=="recorded" or kind=="category" then
        local zoneHere=hud.shownZone
        if id(row.destination) and row.destination~=zoneHere then
            local name=mapName(row.destination)
            return name and ("Leads to " .. name) or "Leads outside this zone"
        end
        return nil
    end
end
local function questItemID(link)
    if not is(link,"string") then return end
    return tonumber(link:match("|Hitem:(%d+)") or link:match("^item:(%d+)$"))
end


local questBagActions, pendingItemData, bagQuestItems
-- Legacy GET_ITEM_INFO_RECEIVED broadcasts every item cached by the client,
-- not just a quest item. Keep a character/profile-owned set of actual HUD
-- reads, invalidated by the same bag/log events as the bag indexes.
function lifecycle.retireItemDataReceipts()
    local old=lifecycle.itemDataRecovery
    if old then lifecycle.itemDataRecovery=nil;lifecycle.timerCancel(old.handle) end
    pendingItemData=nil
end
function lifecycle.metadataScope(reset)
    if not lifecycle.wants() or not is(AT.char,"table") or not is(AT.db,"table") then return end
    local scope=lifecycle.metadataInterest
    if scope and (scope.owner~=AT.char or scope.db~=AT.db) then
        lifecycle.retireItemDataReceipts();scope=nil
    end
    if reset and scope and not next(scope.ids) and not next(scope.labels) and not next(scope.wakes) then return scope end
    if reset or not scope then
        scope={owner=AT.char,db=AT.db,ids={},labels={},wakes={}}
        lifecycle.metadataInterest=scope
    end
    return scope
end
-- Cache broadcasts include items unrelated to this character. Arm both
-- receipts before a cold read can issue a synchronous request. Only the
-- normal watcher reconciliation can retire them after the last interest.
function lifecycle.setMetadataEvents(want)
    if lifecycle.metadataListening==want then return end
    local watcher=lifecycle.watcher
    if not watcher then return end
    local forbidden=call(watcher.IsForbidden,watcher)
    if not is(forbidden,"boolean") or forbidden~=false then lifecycle.eventsPending=true;return end
    lifecycle.baseEventRetry=lifecycle.baseEventRetry or {}
    local legacy=lifecycle.eventReceipt(watcher,"GET_ITEM_INFO_RECEIVED",want,lifecycle.baseEventRetry)
    local modern=lifecycle.eventReceipt(watcher,"ITEM_DATA_LOAD_RESULT",want,lifecycle.baseEventRetry)
    if legacy and modern then lifecycle.metadataListening=want
    else lifecycle.metadataListening=nil;lifecycle.eventsPending=true end
end
function lifecycle.noteMetadataItem(item,force)
    if not id(item) or not lifecycle.wants() then return end
    if not force then
        local cached=call(C_Item and C_Item.IsItemDataCachedByID,item)
        if is(cached,"boolean") and cached then return end
    end
    local scope=lifecycle.metadataScope()
    if scope then scope.ids[item]=true;lifecycle.setMetadataEvents(true) end
end
function lifecycle.noteMetadataLabel(label,qid)
    if not is(label,"string") or label=="" or not id(qid) then return end
    local scope=lifecycle.metadataScope()
    if scope then
        local refs=scope.labels[label] or {};scope.labels[label]=refs;refs[qid]=true
        lifecycle.setMetadataEvents(true)
    end
end
function lifecycle.resolveMetadataLabel(label,qid)
    local scope=lifecycle.metadataInterest
    local refs=scope and scope.owner==AT.char and scope.db==AT.db and scope.labels[label]
    if refs then refs[qid]=nil;if not next(refs) then scope.labels[label]=nil end end
end
function lifecycle.removeItemDataReceipt(item)
    if not pendingItemData or not pendingItemData[item] then return end
    pendingItemData[item]=nil
    local old=lifecycle.itemDataRecovery
    if old and old.work==pendingItemData then
        old.items[item]=nil
        if not next(old.items) then lifecycle.itemDataRecovery=nil;lifecycle.timerCancel(old.handle) end
    end
end
function lifecycle.pruneItemDataReceipts(qid,checkNative)
    if not pendingItemData then return end
    for item,receipt in pairs(pendingItemData) do
        if receipt.owner~=AT.char or receipt.db~=AT.db then lifecycle.removeItemDataReceipt(item)
        elseif is(receipt.quests,"table") then
            for q in pairs(receipt.quests) do
                local active=checkNative and call(Q and Q.IsOnQuest,q)
                if q==qid or checkNative and is(active,"boolean") and active==false then
                    receipt.quests[q]=nil
                    if receipt.verifiedOwners then receipt.verifiedOwners[q]=nil end
                end
            end
            if not next(receipt.quests) then lifecycle.removeItemDataReceipt(item) end
        end
    end
end
function lifecycle.metadataWake(item,legacy)
    if not id(item) then return false end
    local scope=lifecycle.metadataScope()
    if not scope then return false end
    local receipt=pendingItemData and pendingItemData[item]
    local pending=receipt and receipt.owner==AT.char and receipt.db==AT.db
    if not legacy and not pending then return false end
    if scope.ids[item] then scope.wakes[item]=true;return true end
    -- A bag/log invalidation may be waiting for its repaint when an exact
    -- native item request finishes. Keep positively held pending owners.
    if pending then
        local unknown=false
        for q in pairs(receipt.quests or {}) do
            local held=call(Q and Q.IsOnQuest,q)
            if is(held,"boolean") and held then scope.wakes[item]=true;return true end
            if not is(held,"boolean") then unknown=true end
        end
        -- No affirmative removal: preserve this exact current receipt
        -- while native ownership is opaque. Repaint still re-validates
        -- all actual row and secure item ownership before display.
        if unknown then scope.wakes[item]=true;return true end
    end
    -- The old name-only drop lookup can have no itemID until metadata
    -- arrives. An ordinary exact name match is a wake, not an identity.
    if legacy and next(scope.labels) then
        local name=call(C_Item and C_Item.GetItemNameByID,item)
        if is(name,"string") and scope.labels[name] then scope.wakes[item]=true;return true end
    end
    return false
end
-- Cold metadata can fail to load even when the native request returned
-- normally. One shared, bounded recovery wake asks the existing HUD paint to
-- re-read ordinary metadata. No item is used and no extra polling is added.
local function rankQuestItemDataReady(item)
    local cached=call(C_Item and C_Item.IsItemDataCachedByID,item)
    return is(cached,"boolean") and cached
end
-- A cached item does not necessarily have its on-use spell hydrated.
-- Only source-backed exact on-use roles may distinguish an ordinary missing spell from
-- a generic cached collection item; never use the signed spell itself as
-- permission to create a secure item button.
function lifecycle.readVerifiedItemSpell(item)
    local fn
    if not ordinary(C_Item) then return false end
    if C_Item~=nil then
        if not is(C_Item,"table") then return false end
        local ok,native=pcall(function() return C_Item.GetItemSpell end)
        if not ok or not ordinary(native) then return false end
        fn=native
    end
    -- Existing ordinary legacy provider only when the modern member is
    -- genuinely absent, not when it throws or withholds a result.
    if fn==nil then fn=GetItemSpell end
    if not is(fn,"function") then return false end
    local ok,name,spell=pcall(fn,item)
    if not ok or not ordinary(name) or not ordinary(spell)
        or name~=nil and not is(name,"string") or spell~=nil and not id(spell) then return false end
    return true,spell
end
function lifecycle.signedSummonIdentity(qid,info,role)
    if not role or not is(info,"table") or field(info,"questID")~=qid then return false end
    local version,build=call(GetBuildInfo)
    local locale=call(GetLocale)
    return is(version,"string") and version=="1.60.1" and (is(build,"number") or is(build,"string"))
        and tonumber(build)==71619 and is(locale,"string") and (locale=="enUS" or locale=="enGB")
        and field(info,"title")==role.title
end
function lifecycle.signedSummonBagItem(qid,item)
    local role=AT.ForeverSummonVerifiedUses and AT.ForeverSummonVerifiedUses[qid]
    if not role then return false end
    for _,record in ipairs(role.items) do
        if record[1]==item then
            local ix=call(Q.GetLogIndexForQuestID,qid)
            local info=id(ix) and call(Q.GetInfo,ix)
            return lifecycle.signedSummonIdentity(qid,info,role)
        end
    end
    return false
end
function lifecycle.summonUsePending(qid,info,role)
    if not lifecycle.signedSummonIdentity(qid,info,role) then return end
    local read=lifecycle.summonStageRead
    local ra,active=read(Q.IsOnQuest,qid)
    local rc,complete=read(Q.IsComplete,qid)
    local rr,ready=read(Q.ReadyForTurnIn,qid)
    local rf,failed=read(Q.IsFailed,qid)
    local rd,disabled=read(Q.IsQuestDisabledForSession,qid)
    if not ra or active~=true or not rc or complete~=false
        or not rr or (ready~=nil and ready~=false) or not rf or failed~=false or not rd or disabled~=false
        or not lifecycle.supplementalToolStillActive(qid,info) then return end
    if AT.ForeverSummonItemSteps and AT.ForeverSummonItemSteps[qid] then
        return call(AT.GetRankQuestSummonItemLines,qid,call(Q.GetQuestObjectives,qid))
    elseif AT.ForeverSummonStageSteps and AT.ForeverSummonStageSteps[qid]
        and AT.ForeverSummonStageSteps[qid].mode=="event" then
        return call(AT.GetRankQuestSummonStageLines,qid,false)
    end
end
function lifecycle.knownItemUseRelation(qid,item,expectedSpell)
    local matched
    for _,pack in ipairs({AT.ForeverObservedQuestUses or {},AT.ForeverProvidedQuestUses or {},
        AT.ForeverInstructedQuestUses or {},AT.NQTDB and AT.NQTDB.QuestUses or {}}) do
        for _,record in ipairs(pack[qid] or {}) do
            if record[1]==item and id(record[2]) then
                if expectedSpell and record[2]~=expectedSpell then return false end
                matched=true
            end
        end
    end
    return matched==true
end
function lifecycle.knownItemUseIdentity(qid,item,info)
    if not lifecycle.knownItemUseRelation(qid,item) then return false end
    local version,build=call(GetBuildInfo)
    if not is(version,"string") or version~="1.60.1"
        or not (is(build,"number") or is(build,"string")) or tonumber(build)~=71619 then return false end
    if not info then
        local ix=call(Q.GetLogIndexForQuestID,qid)
        info=id(ix) and call(Q.GetInfo,ix)
    end
    return is(info,"table") and field(info,"questID")==qid and is(field(info,"title"),"string") and info.title~=""
end
function lifecycle.currentVerifiedItemUse(qid,item,expectedSpell)
    if not id(qid) or not id(item) or not id(expectedSpell) or not Q
        or not lifecycle.knownItemUseRelation(qid,item,expectedSpell) then return false end
    local read=lifecycle.summonStageRead
    local ix,index=read(Q.GetLogIndexForQuestID,qid)
    if not ix or not id(index) then return false end
    local ri,info=read(Q.GetInfo,index)
    if not ri or not is(info,"table") or not lifecycle.knownItemUseIdentity(qid,item,info) then return false end
    if not ordinary(info.isHeader) or info.isHeader~=nil and info.isHeader~=false
        or not ordinary(info.questLogIndex) or info.questLogIndex~=nil and info.questLogIndex~=index then return false end
    local ra,active=read(Q.IsOnQuest,qid)
    local rc,complete=read(Q.IsComplete,qid)
    local rr,ready=read(Q.ReadyForTurnIn,qid)
    local rf,failed=read(Q.IsFailed,qid)
    local rd,disabled=read(Q.IsQuestDisabledForSession,qid)
    if not ra or active~=true or not rc or complete~=false or not rr or ready~=nil and ready~=false
        or not rf or failed~=false or not rd or disabled~=false
        or not lifecycle.supplementalToolStillActive(qid,info) then return false end
    return true
end
function lifecycle.verifiedItemMetadataRelevant(item,receipt)
    if not receipt.verifiedExpected or receipt.generic then return true end
    local readable,actual=lifecycle.readVerifiedItemSpell(item)
    if not readable or actual~=nil and actual~=receipt.verifiedExpected then return false end
    local count=call(C_Item and C_Item.GetItemCount or GetItemCount,item,false,false,false,false)
    if not id(count) then return false end
    for qid,owner in pairs(receipt.verifiedOwners or {}) do
        if count>=owner.required then
            if owner.kind=="summon" then
                local ix=call(Q and Q.GetLogIndexForQuestID,qid)
                local info=id(ix) and call(Q.GetInfo,ix)
                local role=AT.ForeverSummonVerifiedUses and AT.ForeverSummonVerifiedUses[qid]
                local pending=lifecycle.summonUsePending(qid,info,role)
                if is(pending,"table") and #pending>0 then return true end
            elseif owner.kind=="known" and lifecycle.currentVerifiedItemUse(qid,item,receipt.verifiedExpected) then
                return true
            end
        end
    end
    return false
end
function lifecycle.settleVerifiedItemMetadata(item,expectedSpell)
    local receipt=pendingItemData and pendingItemData[item]
    if receipt and receipt.verifiedExpected==expectedSpell then lifecycle.removeItemDataReceipt(item) end
end
function lifecycle.retireVerifiedItemMetadataOwner(item,qid)
    local receipt=pendingItemData and pendingItemData[item]
    if not receipt or not receipt.verifiedOwners or not receipt.verifiedOwners[qid] then return end
    receipt.verifiedOwners[qid]=nil
    if not receipt.generic and receipt.quests then receipt.quests[qid]=nil end
    if not next(receipt.verifiedOwners) then
        if receipt.generic then receipt.verifiedExpected=nil;receipt.verifiedOwners=nil
        else lifecycle.removeItemDataReceipt(item) end
    end
end
function lifecycle.armQuestItemDataRecovery(item,receipt)
    local newTimer,after=C_Timer and C_Timer.NewTimer,C_Timer and C_Timer.After
    if not is(newTimer,"function") and not is(after,"function") then return end
    local now=lifecycle.timerClock()
    if not now or not receipt.at or receipt.attempts>=3 or not lifecycle.wants()
        or AT.db.questHUDCollapsed
        or not receipt.verifiedExpected and rankQuestItemDataReady(item) then return end
    local deadline=receipt.at+.5*2^(receipt.attempts-1)
    local old=lifecycle.itemDataRecovery
    local same=old and old.work==pendingItemData and old.owner==AT.char and old.db==AT.db
    if same and now>=old.started and now<=old.deadline+.75 and old.deadline<=deadline then
        old.items[item]=receipt;return
    end
    local ticket={work=pendingItemData,owner=AT.char,db=AT.db,started=now,deadline=deadline,items=same and old.items or {}}
    ticket.items[item]=receipt
    lifecycle.itemDataRecovery=ticket
    if old then lifecycle.timerCancel(old.handle) end
    local function wake()
        if lifecycle.itemDataRecovery~=ticket then return end
        lifecycle.itemDataRecovery=nil
        if pendingItemData~=ticket.work or AT.char~=ticket.owner or AT.db~=ticket.db
            or not lifecycle.wants() or AT.db.questHUDCollapsed then return end
        for id,r in pairs(ticket.items) do
            -- The cache may have filled without ITEM_DATA_LOAD_RESULT.
            -- Rebuild the stale bag index once even when no request is needed.
            if pendingItemData[id]==r and r.attempts<3 and lifecycle.verifiedItemMetadataRelevant(id,r) then
                questBagActions=nil
                pushRefresh()
                return
            end
        end
    end
    local delay=math.max(.1,deadline-now)
    local accepted,handle=lifecycle.armTimer(newTimer,delay,wake,true)
    if not accepted then accepted=lifecycle.armTimer(after,delay,wake,false) end
    if accepted then ticket.handle=handle
    elseif lifecycle.itemDataRecovery==ticket then lifecycle.itemDataRecovery=nil end
end
local function requestRankQuestItemData(item,qid,expectedSpell,required,kind)
    if not id(item) then return end
    lifecycle.noteMetadataItem(item,true)
    local request
    if expectedSpell then
        if not is(C_Item,"table") then return end
        local ok,fn=pcall(function() return C_Item.RequestLoadItemDataByID end)
        if not ok or not is(fn,"function") then return end
        request=fn
    else
        request=C_Item and C_Item.RequestLoadItemDataByID
        if not request then return end
    end
    local prior=pendingItemData and pendingItemData[item]
    if prior and (prior.owner~=AT.char or prior.db~=AT.db) then prior=nil end
    if expectedSpell then
        local readable,actual=lifecycle.readVerifiedItemSpell(item)
        if not readable then return end
        if actual~=nil then
            if actual==expectedSpell then lifecycle.removeItemDataReceipt(item) end
            return actual
        end
        if prior and prior.verifiedExpected and prior.verifiedExpected~=expectedSpell then return end
    elseif rankQuestItemDataReady(item) then
        -- A generic bag scan must not retire an exact on-use retry just
        -- because native item details are cached but its spell is not.
        if not (prior and prior.verifiedExpected) then lifecycle.removeItemDataReceipt(item) end
        local _,spell=call(C_Item.GetItemSpell or GetItemSpell,item)
        return id(spell) and spell or nil
    end
    pendingItemData=pendingItemData or {}
    local now=lifecycle.timerClock()
    if prior then
        if id(qid) then prior.quests=prior.quests or {};prior.quests[qid]=true end
        if expectedSpell then
            prior.verifiedExpected=expectedSpell
            prior.verifiedOwners=prior.verifiedOwners or {};prior.verifiedOwners[qid]={required=required,kind=kind}
        else prior.generic=true end
        if prior.attempts>=3 or not now then return end
        if not prior.at then prior.at=now end
        if now>=prior.at and now-prior.at<.5*2^(prior.attempts-1) then lifecycle.armQuestItemDataRecovery(item,prior);return end
    end
    -- Publish the receipt before the native call; synchronous item events
    -- must not create another request, even when the call throws or is opaque.
    local receipt={attempts=prior and prior.attempts+1 or 1,at=now,owner=AT.char,db=AT.db,quests=prior and prior.quests or {},
        verifiedExpected=expectedSpell or prior and prior.verifiedExpected,
        verifiedOwners=prior and prior.verifiedOwners or {},generic=not expectedSpell or prior and prior.generic}
    if id(qid) then receipt.quests[qid]=true end
    if expectedSpell then receipt.verifiedOwners[qid]={required=required,kind=kind} end
    pendingItemData[item]=receipt
    call(request,item)
    local spell
    if expectedSpell then
        local readable,actual=lifecycle.readVerifiedItemSpell(item)
        if not readable then return end
        spell=actual
        if spell==expectedSpell then lifecycle.removeItemDataReceipt(item) end
    else
        local _,actual=call(C_Item.GetItemSpell or GetItemSpell,item)
        spell=actual
    end
    if id(spell) then return spell end
    if pendingItemData and pendingItemData[item]==receipt then lifecycle.armQuestItemDataRecovery(item,receipt) end
end

-- Build the live index once per bag/log invalidation, not once per quest row.
-- An item must be owned, explicitly linked to an active quest by the game,
-- and have an on-use spell. Collection items and quest starters do not count
-- from a matching name, a generic quest flag or an item-source backlink.
local function liveQuestBagActions()
    -- A native bag/item read can synchronously deliver an invalidating event.
    -- Do not expose a half-built index to a nested refresh or revive it after invalidation.
    if lifecycle.bagActionScan then return end
    if questBagActions then return questBagActions end
    local snapshot={}
    questBagActions=snapshot
    local bags=C_Container
    if not (bags and bags.GetContainerItemQuestInfo and bags.GetContainerItemID and bags.GetContainerNumSlots) then return snapshot end
    lifecycle.bagActionScan=true
    for bag=0,NUM_BAG_SLOTS or 4 do
        local slots=call(bags.GetContainerNumSlots,bag)
        if id(slots) and slots<=200 then
            for slot=1,slots do
                if questBagActions~=snapshot then lifecycle.bagActionScan=nil;return end
                local info=call(bags.GetContainerItemQuestInfo,bag,slot)
                local quest=field(info,"questID")
                if id(quest) and field(info,"isQuestItem")==true and field(info,"isActive")==true then
                    local item=call(bags.GetContainerItemID,bag,slot)
                    -- Exact signed summon items use their own pending
                    -- objective + expected native spell authority. A
                    -- generic active bag linkage cannot bypass it.
                    if id(item) and not lifecycle.signedSummonBagItem(quest,item)
                        and not lifecycle.knownItemUseIdentity(quest,item) then
                        local _,spell=call(C_Item and C_Item.GetItemSpell or GetItemSpell,item)
                        if not id(spell) then spell=requestRankQuestItemData(item,quest) end
                        if questBagActions~=snapshot then lifecycle.bagActionScan=nil;return end
                        if id(spell) then
                            local list=snapshot[quest] or {}
                            snapshot[quest]=list
                            if not list[item] then
                                list[item]=call(bags.GetContainerItemLink,bag,slot) or ("item:"..item)
                            end
                        end
                    end
                end
            end
        end
    end
    lifecycle.bagActionScan=nil
    return questBagActions
end

lifecycle.supplementalToolStatuses={"ReadyForTurnIn","IsFailed","IsQuestDisabledForSession","IsComplete"}
function lifecycle.supplementalToolStatusClear(state)
    return ordinary(state) and (state==nil or state==false or state==0)
end
function lifecycle.supplementalLogCompletion(info)
    return info.isComplete
end
function lifecycle.supplementalToolStillActive(qid,info)
    local reader=Q.IsOnQuest
    if type(reader)=="function" then
        local ok,active=pcall(reader,qid)
        if not ok or not ordinary(active) or (active~=true and (active~=nil or not info)) then return end
    elseif reader~=nil or not info then return end
    for _,key in ipairs(lifecycle.supplementalToolStatuses) do
        local read=Q[key]
        if type(read)=="function" then
            local ok,state=pcall(read,qid)
            if not ok or not lifecycle.supplementalToolStatusClear(state) then return end
        elseif read~=nil then return end
    end
    -- A current log row can report Ready before either native status query.
    -- Keep an unreadable log bit distinct from a legitimately absent bit.
    if info then
        local ok,state=pcall(lifecycle.supplementalLogCompletion,info)
        if not ok or not lifecycle.supplementalToolStatusClear(state) then return end
    end
    return true
end

-- Exact English Forever b71346 authored quest roles, retrieved from the
-- Efficient Games native quest export (CC BY 4.0, quest blob 6870e125...).
-- The possession backlink and an on-use spell do not say "use on this quest".
-- No automatic actions. The client-supplied quest slot always wins.
lifecycle.carryOnlyTools={
    [8952]={22047,"Anthion's Parting Words","55155555b1354c4d",1537,1},
    [8953]={22047,"Anthion's Parting Words","55155555b1354c4d",1537,1},
    [8954]={22047,"Anthion's Parting Words","55155555b1354c4d",1537,1},
    [8959]={22047,"Anthion's Parting Words","55155555b1354c4d",1537,1},
    [9017]={22047,"Anthion's Parting Words","aa2aaaaa4e0ab3b2",1637,2},
    [9019]={22047,"Anthion's Parting Words","aa2aaaaa4e0ab3b2",1637,2},
    [9020]={22047,"Anthion's Parting Words","aa2aaaaa4e0ab3b2",1637,2},
    [9021]={22047,"Anthion's Parting Words","aa2aaaaa4e0ab3b2",1637,2},
    [9022]={22047,"Anthion's Parting Words","aa2aaaaa4e0ab3b2",1637,2},
    [9030]={22047,"Anthion's Parting Words","55155555b1354c4d",2557,1},
    [84179]={22047,"Anthion's Parting Words","55155555b1354c4d",1537,1},
    [84181]={22047,"Anthion's Parting Words","55155555b1354c4d",1537,1},
    [84182]={22047,"Anthion's Parting Words","55155555b1354c4d",1537,1},
    [84186]={22047,"Anthion's Parting Words","55155555b1354c4d",1537,1},
    [84187]={22047,"Anthion's Parting Words","aa2aaaaa4e0ab3b2",1637,2},
    [84188]={22047,"Anthion's Parting Words","aa2aaaaa4e0ab3b2",1637,2},
    [84190]={22047,"Anthion's Parting Words","aa2aaaaa4e0ab3b2",1637,2},
    [84191]={22047,"Anthion's Parting Words","aa2aaaaa4e0ab3b2",1637,2},
    [84192]={22047,"Anthion's Parting Words","aa2aaaaa4e0ab3b2",1637,2},
    [84193]={22047,"Anthion's Parting Words","aa2aaaaa4e0ab3b2",1637,2},
    [84194]={22047,"Anthion's Parting Words","aa2aaaaa4e0ab3b2",1637,2},
    [97413]={22047,"Anthion's Parting Words","aa2aaaaa4e0ab3b2",1637,2},
    [97449]={22047,"Anthion's Parting Words","55155555b1354c4d",1537,1},
    [9018]={21986,"Anthion's Parting Words","aa2aaaaa4e0ab3b2",1637,2},
    [92684]={253666,"Ornery Ornery Galestriders","ffffffffffffffff",16593,0},
    [95162]={268521,"Paletusk Harvesting","aa2aaaaa4e0ab3b2",16591,2},
    [1029]={5462,"Raene's Cleansing","ffffffffffffffff",331,0},
    [1196]={5868,"The Sacred Flame","ffffffffffffffff",1638,0},
    [3461]={10445,"Return to Tymor","ffffffffffffffff",1537,0},
    [5159]={12906,"Cleansed Water Returns to Felwood","ffffffffffffffff",361,0},
    [8977]={22115,"Return to Deliana","55155555b1354c4d",1537,1},
    [8978]={22115,"Return to Mokvar","aa2aaaaa4e0ab3b2",1637,2},
    [92752]={254553,"Explosive Consultation","55155555b1354c4d",40,1},
}

function lifecycle.carryOnlyTool(qid,info)
    local role=lifecycle.carryOnlyTools[qid]
    if not role or not is(info,"table") or field(info,"questID")~=qid or field(info,"title")~=role[2] then return end
    local title,held=call(Q and Q.GetTitleForQuestID,qid),call(Q and Q.IsOnQuest,qid)
    if not is(title,"string") or title~=role[2] or not is(held,"boolean") or not held then return end
    for _,k in ipairs({"isHeader","isHidden","isBounty","isTask","isAutoComplete"}) do
        local v=info[k]
        if not ordinary(v) or v~=nil and v~=false then return end
    end
    local locale=call(GetLocale)
    local version,build=call(GetBuildInfo)
    if not is(locale,"string") or locale~="enUS" and locale~="enGB"
        or not is(version,"string") or version~="1.60.1"
        or not (is(build,"number") or is(build,"string")) or tonumber(build)~=71346 then return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if def and (def[3]~=role[4] or def[5]~=role[3] or def[9]~=role[2]) then return end
    local faction=call(UnitFactionGroup,"player")
    if not is(faction,"string") then return end
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    local _,_,race=call(UnitRace,"player")
    if not side or role[5]~=0 and side~=role[5] or not id(race) or (race>64 and race~=95 and race~=96)
        or call(AT.QuestCatalogRaceAllows,role[3],race,side)~=true then return end
    return role[1]
end

local function questItemList(qid,index,assemblyState,landmarkSuppression)
    local results,seen={},{}
    if not Q then return results end
    local liveIndex=call(Q.GetLogIndexForQuestID,qid)
    local info=id(liveIndex) and call(Q.GetInfo,liveIndex)
    if field(info,"questID")~=qid then
        liveIndex=index
        info=id(liveIndex) and call(Q.GetInfo,liveIndex)
    end
    if field(info,"questID")~=qid then info=nil end
    local function add(link,icon,count,native)
        local item=questItemID(link)
        if not id(item) or seen[item] then return end
        lifecycle.noteMetadataItem(item)
        if not is(icon,"number") and not is(icon,"string") then
            icon=call(C_Item and C_Item.GetItemIconByID or GetItemIcon,item)
        end
        if not is(icon,"number") and not is(icon,"string") then icon=134400 end
        seen[item]=true
        results[#results+1]={link=link,icon=icon,count=count,token="item:"..item,native=native}
    end
    if info then
        local link,icon,count=call(GetQuestLogSpecialItemInfo,liveIndex)
        add(link,icon,count,true)
    end
    -- Blizzard's explicit item slot is authoritative and can remain useful at
    -- hand-in. Filter only our optional item candidates, including at PreClick.
    if not lifecycle.supplementalToolStillActive(qid,info) then return results end
    if landmarkSuppression==nil then
        local _,item=call(AT.GetRankQuestHeldLandmark,qid)
        landmarkSuppression=item
    end
    local carryOnlyTool=lifecycle.carryOnlyTool(qid,info)
    local retiredTool=call(AT.GetRankQuestRetiredToolTile,qid)
    local finishedTool=call(AT.GetRankQuestToolPhaseHandoff,qid)
    local chainSuppression=call(AT.GetRankQuestChainTileSuppression,qid)
    local _,staffRetired=call(AT.GetRankQuestMountainStaffPhase,qid)
    if staffRetired then chainSuppression={[267079]=true} end
    local seaLion=qid==30 or qid==272
    local assemblyFirst=qid==6504 and 16645 or seaLion and 15882
    local assemblyLast=qid==6504 and 16656 or seaLion and 15883
    local summonUse=AT.ForeverSummonVerifiedUses and AT.ForeverSummonVerifiedUses[qid]
    local signedSummonItems
    if lifecycle.signedSummonIdentity(qid,info,summonUse) then
        signedSummonItems={}
        for _,record in ipairs(summonUse.items) do signedSummonItems[record[1]]=true end
    end
    local function addVerifiedUses(pack)
        for _,record in ipairs(pack and pack[qid] or {}) do
            local item,expectedSpell=unpack(record)
            if not (signedSummonItems and signedSummonItems[item]) and item~=carryOnlyTool and item~=landmarkSuppression and item~=retiredTool and item~=finishedTool and not (chainSuppression and chainSuppression[item]) and not seen[item] and not (assemblyFirst and item>=assemblyFirst and item<=assemblyLast) then
                local count=call(C_Item and C_Item.GetItemCount or GetItemCount,item,false,false)
                if id(count) then
                    local readable,spell=lifecycle.readVerifiedItemSpell(item)
                    if readable and spell==nil then
                        local bagCount=call(C_Item and C_Item.GetItemCount or GetItemCount,item,false,false,false,false)
                        if id(bagCount) and lifecycle.currentVerifiedItemUse(qid,item,expectedSpell) then
                            spell=requestRankQuestItemData(item,qid,expectedSpell,1,"known")
                        else
                            spell=requestRankQuestItemData(item,qid)
                        end
                    end
                    if id(spell) and spell==expectedSpell then
                        lifecycle.settleVerifiedItemMetadata(item,expectedSpell)
                        add("item:"..item,nil,count)
                    end
                elseif is(count,"number") and count==0 then
                    lifecycle.retireVerifiedItemMetadataOwner(item,qid)
                end
            end
        end
    end
    addVerifiedUses(AT.ForeverObservedQuestUses)
    addVerifiedUses(AT.ForeverProvidedQuestUses)
    addVerifiedUses(AT.ForeverInstructedQuestUses)
    addVerifiedUses(AT.NQTDB and AT.NQTDB.QuestUses)
    -- These extra tiles are independently verified 71619 item-on-use
    -- spells for explicit summon actions, not inferred from collection
    -- backlinks. Keep native special slots and other existing tiles in
    -- control. Pending objective/stage proof is re-read on user pre-click.
    if signedSummonItems then
        local pending=lifecycle.summonUsePending(qid,info,summonUse)
        if is(pending,"table") and #pending>0 then
            for _,record in ipairs(summonUse.items)do
                local item,expectedSpell,required=unpack(record)
                if item~=carryOnlyTool and item~=landmarkSuppression and item~=retiredTool and item~=finishedTool
                    and not (chainSuppression and chainSuppression[item]) and not seen[item]
                    and not (assemblyFirst and item>=assemblyFirst and item<=assemblyLast) then
                    local count=call(C_Item and C_Item.GetItemCount or GetItemCount,item,false,false,false,false)
                    if id(count) and count>=required then
                        local readable,spell=lifecycle.readVerifiedItemSpell(item)
                        if readable and spell==nil then spell=requestRankQuestItemData(item,qid,expectedSpell,required,"summon") end
                        if readable and spell==expectedSpell then
                            lifecycle.settleVerifiedItemMetadata(item,expectedSpell)
                            add("item:"..item,nil,count)
                        end
                    elseif is(count,"number") and count>=0 and count<required and count%1==0 then
                        -- Reacquiring an ordinarily observed missing item
                        -- gets a fresh bounded metadata budget.
                        lifecycle.retireVerifiedItemMetadataOwner(item,qid)
                    end
                end
            end
        end
    end
    if qid==3962 then
        local _,item,expectedSpell=call(AT.GetRankQuestHeldItemStep,qid,call(Q.GetQuestObjectives,qid))
        if id(item) and id(expectedSpell) and not seen[item] then
            local count=call(C_Item and C_Item.GetItemCount or GetItemCount,item,false,false)
            local _,actual=call(C_Item and C_Item.GetItemSpell or GetItemSpell,item)
            if id(count) and not id(actual) then actual=requestRankQuestItemData(item,qid) end
            if id(count) and id(actual) and actual==expectedSpell then add("item:"..item,nil,count) end
        end
    end
    if qid==6504 or seaLion then
        if assemblyState==nil then
            assemblyState=call(AT.GetRankQuestHeldAssembly,qid,call(Q.GetQuestObjectives,qid))
        end
        for _,item in ipairs(assemblyState and assemblyState.tiles or {}) do add("item:"..item,nil,1) end
        for _,item in ipairs(assemblyState and assemblyState.requests or {}) do requestRankQuestItemData(item,qid) end
    end
    local bagActions=liveQuestBagActions()
    local held=bagActions and bagActions[qid]
    if held then
        local ids={}
        for item in pairs(held) do ids[#ids+1]=item end
        table.sort(ids)
        for _,item in ipairs(ids) do
            if not (signedSummonItems and signedSummonItems[item]) and not lifecycle.knownItemUseIdentity(qid,item,info)
                and item~=carryOnlyTool and item~=landmarkSuppression and item~=retiredTool and item~=finishedTool and not (chainSuppression and chainSuppression[item]) and not seen[item] and not (assemblyFirst and item>=assemblyFirst and item<=assemblyLast) then
                local count=call(C_Item and C_Item.GetItemCount or GetItemCount,item,false,false)
                if id(count) then add(held[item],nil,count) end
            end
        end
    end
    return results
end

local function verifiedQuestItem(qid,index,token)
    if lifecycle.nativeFailed(qid) then return end
    for _,r in ipairs(questItemList(qid,index)) do
        if not token or r.token==token then return r.link,r.icon,r.count end
    end
end

local function fontOffset()
    local n=AT.db.questHUDFontOffset
    if not is(n,"number") or n~=n then return 0 end
    return math.max(-2,math.min(5,math.floor(n)))
end
local function applyTypography(region,theme,size,template,useRequestedSize)
    if not region or not region.SetFont then return end
    local offset=fontOffset()
    local style=(theme.minimal and "Minimal" or template)..":"..size..":"..offset..(useRequestedSize and ":fixed" or "")
    if region.autoTrackFontStyle==style then return end
    local file,flags
    local base=_G[template]
    if theme.minimal then file=STANDARD_TEXT_FONT or "Fonts/FRIZQT__.TTF"; flags=""
    elseif base and base.GetFont then
        local name,points,outline=base:GetFont()
        file,flags=name,outline
        if not useRequestedSize and is(points,"number") and points>0 then size=points end
    end
    region:SetFont(file or STANDARD_TEXT_FONT or "Fonts/FRIZQT__.TTF",math.max(8,size+offset),flags or "")
    region.autoTrackFontStyle=style
end
local function dropName(text)
    if not is(text,"string") then return end
    text=text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    text=text:gsub("^%s*%d+%s*/%s*%d+[%s:]+",""):gsub("%s*[(:]?%s*%d+%s*/%s*%d+%)?%s*$","")
    return text:gsub("%s+"," "):match("^%s*(.-)%s*$")
end
local function observedDropItem(qid,label)
    local items=AT.ObservedQuestDrops and AT.ObservedQuestDrops.items
    if not items then return end
    lifecycle.noteMetadataLabel(label,qid)
    local name,link=call(C_Item and C_Item.GetItemInfo,label)
    if not is(name,"string") then name,link=call(GetItemInfo,label) end
    if is(name,"string") and name==label and is(link,"string") then
        local item=tonumber(link:match("|Hitem:(%d+)"))
        if id(item) then
            lifecycle.noteMetadataItem(item)
            lifecycle.resolveMetadataLabel(label,qid)
            return item
        end
    end
    -- For cold item caches, two exact Forever quest/item mappings are verified.
    local known=(qid==22 and 723) or (qid==38 and 730)
    if known and items[known] then
        lifecycle.noteMetadataItem(known)
        local client=call(C_Item and C_Item.GetItemNameByID,known)
        if is(client,"string") and client==label or call(GetLocale)=="enUS" and
            ((known==723 and label=="Goretusk Liver") or (known==730 and label=="Murloc Eye")) then
            lifecycle.resolveMetadataLabel(label,qid);return known
        end
    end

end



local function factDropItem(qid,objective,wanted)
    local facts=AT.ForeverQuestFacts and AT.ForeverQuestFacts[qid]
    if not facts and call(Q and Q.IsOnQuest,qid)==true then
        local native=AT.NQTDB and AT.NQTDB.NativeQuestItemFacts
        facts=native and native[qid]
    end
    if not facts then return end
    local required=field(objective,"numRequired")
    local named,possible,unresolved
    local locale=call(GetLocale)
    local enUS=locale=="enUS" or locale=="enGB"
    local bundled=enUS and AT.ForeverQuestItemNames
    local cold=enUS and AT.NQTDB and AT.NQTDB.CurrentColdQuestItemNames
    for i=3,#facts do
        local item,amount=unpack(facts[i])
        local name=call(C_Item and C_Item.GetItemNameByID,item)
        if not is(name,"string") or name=="" then lifecycle.noteMetadataItem(item,true) end
        local known=bundled and bundled[item]
        if not known and (not is(name,"string") or name=="") and cold then known=cold[item] end
        if is(name,"string") and name~="" or is(known,"string") then
            if dropName(name)==wanted or dropName(known)==wanted then
                if named and named~=item then return nil,true end
                named=item
            end
        elseif id(required) and required==amount then
            requestRankQuestItemData(item,qid)
            if possible and possible~=item then unresolved=true end
            possible=item
        end
    end
    if named then return named end
    -- Cold cache: only map by quantity when the quest has one known item
    -- objective. Never guess a mapping among multiple same-count items.
    if #facts==3 and not unresolved then return possible end
end

-- These exact enUS native captions in the 71139 quest cache are not the
-- inventory names. Resolve only verified objective/item pairs, never by
-- quest-log position or quantity alone (both Windsor items share a name).
-- Source: Efficient Games observed Forever cache (CC BY 4.0), pinned build 71139.
local coldCollectionCaptions={
    [3128]={["Resilient Sinew"]={382282,9591,20}},
    [4282]={
        ["Marshal Windsor's Lost Information from General Angerforge"]={383461,11464,1},
        ["Marshal Windsor's Lost Information from Golem Lord Argelmach"]={383462,11465,1},
    },
    -- Client riddle caption for the already bundled Plugger vendor item.
    [81790]={["An elixir of fire..."]={448966,220168,1}},
    [93406]={["Pieces of Missing Mail"]={466500,258323,4}},
    -- World-object pickups: resolve the exact inventory item, not the container ID.
    [93737]={
        ["Obtain Crystallized lightning from the Shriekling Cave"]={467281,260881,1},
        ["Obtain Enchanted Gyrozephyr from Windsong Lake"]={467282,260883,1},
        ["Obtain Air Construct Core from the Bandit Camp"]={467283,260880,1},
    },
    [93927]={["Raani's Favorite Feather"]={467962,263415,1}},
    [94486]={["Pristine Shriekling Feathers"]={468817,265140,20}},
    [94615]={["Find Clues"]={469543,267223,1}},
    [90702]={["Object recovered"]={472705,273642,1}},
    [95621]={["Learn why the Kul Tirans are here"]={471121,270151,1}},
    [96772]={["Recover the Journal"]={475392,276890,1}},
    -- The current native caption is longer than the inventory name "Ti'ik's Head".
    [98203]={["Witch Doctor Ti'ik's Head"]={476999,279913,1}},
}
local function exactColdCollection(qid,objective,label)
    local quest=id(qid) and coldCollectionCaptions[qid]
    if not quest then return end
    local locale=call(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local caption=dropName(label)
    local expected=caption and quest[caption]
    if not expected then return end
    for _,key in ipairs({"objectiveID","objectiveId","itemID","itemId","objectID","objectId","numRequired"}) do
        local v=objective[key]
        local want=key=="numRequired" and expected[3]
            or (key=="objectiveID" or key=="objectiveId") and expected[1] or expected[2]
        if not ordinary(v) or (v~=nil and v~=want) then return nil,true end
    end
    local count=tonumber(label:match("%d+%s*/%s*(%d+)"))
    if count and count~=expected[3] then return nil,true end
    if not (count or objective.numRequired or objective.objectiveID or objective.objectiveId) then return nil,true end
    return expected[2],true
end
local function objectiveDropItem(qid,objective,label)
    if field(objective,"type")~="item" then return end
    local coldItem,coldMatch=exactColdCollection(qid,objective,label)
    if coldMatch then lifecycle.noteMetadataItem(coldItem);return coldItem end
    local exact=field(objective,"itemID")
    if not id(exact) then exact=field(objective,"itemId") end
    if id(exact) then lifecycle.noteMetadataItem(exact);return exact end
    local linked
    for raw in label:gmatch("|Hitem:(%d+)") do
        local item=tonumber(raw)
        if linked and linked~=item then return end
        linked=item
    end
    if id(linked) then lifecycle.noteMetadataItem(linked);return linked end
    -- Exact native objective records also work with an uncached localized
    -- item name. Use only bundled item/count/record matches (never slot order).
    if is(objective,"table") then
        local primary,alias=objective.objectiveID,objective.objectiveId
        if ordinary(primary) and ordinary(alias) and (primary==nil or id(primary))
            and (alias==nil or id(alias)) and (primary==nil or alias==nil or primary==alias) then
            local record=primary or alias
            local required=field(objective,"numRequired")
            local db=AT.NQTDB
            local exactRows=db and db.ExactDuplicateApproaches and db.ExactDuplicateApproaches[qid]
            if id(record) and id(required) and exactRows then
                local item
                for _,r in pairs(exactRows) do
                    if r[6]==record and r[1]=="item" and r[3]==required and id(r[2]) then
                        if item and item~=r[2] then return end
                        item=r[2]
                    end
                end
                if item then lifecycle.noteMetadataItem(item);return item end
            end
        end
    end
    -- Match localized text against exact item names rather than objective order.
    local wanted=dropName(label)
    if not wanted or wanted=="" then return end
    local fact,uncertain=factDropItem(qid,objective,wanted)
    if uncertain then return end
    if fact then lifecycle.noteMetadataItem(fact);return fact end
    local item=observedDropItem(qid,wanted) or call(AT.GetKnownQuestDropItem,qid,wanted)
    lifecycle.noteMetadataItem(item)
    if item then lifecycle.resolveMetadataLabel(wanted,qid) end
    return item
end
AT.ResolveRankQuestObjectiveItem=objectiveDropItem
-- Summon prerequisites are informational bag state, not native quest credit.
-- Read only exact active quests and ordinary values. A consumed/missing item
-- never proves a successful summon, and a group may activate shared events.
lifecycle.summonObjectiveKeys={"objectiveID","objectiveId","itemID","itemId","objectID","objectId","monsterID","monsterId","npcID","npcId","gameObjectID","gameObjectId"}
function lifecycle.summonObjectiveMatch(o,record,entity,kind,required,caption)
    if not is(o,"table") then return end
    local actual=field(o,"type")
    if kind=="talkTo" or kind=="gameObject" then
        local typ=o.objectiveType
        if not ordinary(typ) then return end
        if kind=="talkTo" then
            if typ~=nil and typ~=3 or not (actual=="talkTo" or actual=="talk" or actual=="monster" and typ==3) then return end
        else
            if typ~=nil and typ~=2 or (actual~="gameObject" and actual~="object") then return end
        end
    elseif actual~=kind then return end
    local hasIdentity=false
    for _,k in ipairs(lifecycle.summonObjectiveKeys) do
        local v=o[k]
        local applies=k=="objectiveID" or k=="objectiveId" or kind=="item" and (k=="itemID" or k=="itemId")
            or (kind=="monster" or kind=="talkTo") and (k=="monsterID" or k=="monsterId" or k=="npcID" or k=="npcId")
            or kind=="gameObject" and (k=="gameObjectID" or k=="gameObjectId") or k=="objectID" or k=="objectId"
        if applies then
            local want=entity
            if k=="objectiveID" or k=="objectiveId" then want=record end
            if not ordinary(v) or v~=nil and want~=nil and v~=want then return end
            if v~=nil and want~=nil then hasIdentity=true end
        end
    end
    local need=field(o,"numRequired")
    if need~=required then return end
    if not hasIdentity then
        local locale=call(GetLocale)
        local name=kind=="item" and call(C_Item and C_Item.GetItemNameByID,entity) or nil
        if kind=="item" and (not is(name,"string") or name=="") then lifecycle.noteMetadataItem(entity,true) end
        if not is(name,"string") or name=="" then
            if not is(locale,"string") or locale~="enUS" and locale~="enGB" then return end
            name=caption
        end
        local label=dropName(field(o,"text"))
        if not is(label,"string") or not is(name,"string") then return end
        label=label:lower()
        name=name:lower()
        if label~=name and (kind~="monster" or label~=name.." slain" and label~=name.." defeated" and label~=name.." killed" and label~="slay "..name and label~="slain "..name and label~="defeat "..name) then return end
    end
    local n,done=field(o,"numFulfilled"),field(o,"finished")
    if not is(n,"number") or n<0 or n%1~=0 or n>need or not is(done,"boolean")
        or done~=(n>=need) then return end
    return true,done
end

function lifecycle.summonFindObjective(list,record,entity,kind,required,caption)
    local found,done
    for _,o in ipairs(list) do
        local match,complete=lifecycle.summonObjectiveMatch(o,record,entity,kind,required,caption)
        if match then
            if found then return nil,nil,true end -- conflicting/duplicate native rows
            found,done=true,complete
        end
    end
    return found,done
end

function AT.GetRankQuestSummonItemLines(qid,list)
    local step=id(qid) and AT.ForeverSummonItemSteps and AT.ForeverSummonItemSteps[qid]
    if not step or not Q or not is(list,"table") then return end
    local active=call(Q.IsOnQuest,qid)
    if not is(active,"boolean") or not active then return end
    local idx=call(Q.GetLogIndexForQuestID,qid)
    local info=id(idx) and call(Q.GetInfo,idx)
    if not is(info,"table") or field(info,"questID")~=qid or not lifecycle.supplementalToolStillActive(qid,info) then return end
    local pending=false
    for _,target in ipairs(step.targets) do
        local found,done=lifecycle.summonFindObjective(list,unpack(target))
        if not found then return end
        if not done then pending=true end
    end
    if not pending then return end
    local reader=C_Item and C_Item.GetItemCount or GetItemCount
    if type(reader)~="function" then return end
    local rows,allHeld={},true
    for _,item in ipairs(step.items) do
        local itemID,name,required,nativeRecord=unpack(item)
        local count=call(reader,itemID,false,false,false,false)
        if not is(count,"number") or count<0 or count>=math.huge or count%1~=0 then return end
        local liveName=call(C_Item and C_Item.GetItemNameByID,itemID)
        if not is(liveName,"string") or liveName=="" then lifecycle.noteMetadataItem(itemID,true) end
        if is(liveName,"string") and liveName~="" then name=liveName end
        local native,_,ambiguous=lifecycle.summonFindObjective(list,nativeRecord,itemID,"item",required,name)
        if ambiguous or nativeRecord and not native then return end
        if required>0 and count<required then
            allHeld=false
            local source=step.sources and step.sources[itemID]
            if source then rows[#rows+1]="If not already used: "..source end
        end
        if required==0 then
            rows[#rows+1]=("%s %d in bags · encounter item"):format(name,count)
        elseif not native then
            rows[#rows+1]=("%s %d/%d in bags · %s"):format(name,math.min(count,required),required,step.group and "group summon item" or "summon item")
        end
    end
    if allHeld then
        rows[#rows+1]="Summon: Listed items ready to use. "..step.action
    elseif step.group then
        rows[#rows+1]="Summon: A group member may activate the encounter. "..step.action
    else
        rows[#rows+1]="Summon: "..step.action.." If already used, finish the encounter; otherwise reacquire the missing items."
    end
    return rows
end

-- Inventory preparation for native event-only, shared ritual, passive-carry,
-- and item-offering stages. Never synthesize quest credit from a bag delta.
-- A successful nil GetQuestObjectives is documented; a refused/secret read
-- is not the same thing. Current quest state remains the native authority.
function lifecycle.summonStageRead(fn,...)
    if type(fn)~="function" then return false end
    local ok,value=pcall(fn,...)
    if not ok or not ordinary(value) then return false end
    return true,value
end

function lifecycle.summonStageNative(qid,step)
    if not Q then return end
    local read=lifecycle.summonStageRead
    local ok,active=read(Q.IsOnQuest,qid)
    if not ok or active~=true then return end
    local ix,index=read(Q.GetLogIndexForQuestID,qid)
    if not ix or not id(index) then return end
    local ri,info=read(Q.GetInfo,index)
    if not ri or not is(info,"table") or field(info,"questID")~=qid
        or not is(field(info,"title"),"string") or info.title=="" then return end
    if not ordinary(info.isHeader) or info.isHeader~=nil and info.isHeader~=false then return end
    if not ordinary(info.questLogIndex) or info.questLogIndex~=nil and info.questLogIndex~=index then return end
    local loc,locale=read(GetLocale)
    if not loc or not is(locale,"string") or locale=="" then return end
    if (locale=="enUS" or locale=="enGB") and info.title~=step.title then return end
    local rc,complete=read(Q.IsComplete,qid)
    local rr,ready=read(Q.ReadyForTurnIn,qid)
    local rf,failed=read(Q.IsFailed,qid)
    local rd,disabled=read(Q.IsQuestDisabledForSession,qid)
    if not rc or not is(complete,"boolean") or not rr or ready~=nil and not is(ready,"boolean")
        or not rf or failed~=false or not rd or disabled~=false then return end
    local ro,list=read(Q.GetQuestObjectives,qid)
    if not ro or list~=nil and not is(list,"table") then return end
    if list then
        local seen=0
        for k,o in pairs(list) do
            if not id(k) or k>#list then return end
            seen=seen+1
            if not is(o,"table") or not ordinary(o.type) or not ordinary(o.text)
                or not ordinary(o.finished) or not ordinary(o.numRequired) or not ordinary(o.numFulfilled) then return end
            for _,key in ipairs(lifecycle.summonObjectiveKeys) do
                if not ordinary(o[key]) then return end
            end
        end
        if seen~=#list then return end
    end
    return true,complete or ready==true,list
end

function AT.GetRankQuestSummonStageLines(qid,displayReady)
    local step=id(qid) and AT.ForeverSummonStageSteps and AT.ForeverSummonStageSteps[qid]
    if not step then return end
    local valid,finished,list=lifecycle.summonStageNative(qid,step)
    if not valid then return end
    if step.mode~="offering" and step.mode~="handoff" and (finished or displayReady==true) then return end
    if step.mode=="event" and step.target then
        if not is(list,"table") or not lifecycle.summonFindObjective(list,unpack(step.target)) then return end
    elseif step.mode=="handoff" and step.target and list and next(list)~=nil then
        if not lifecycle.summonFindObjective(list,unpack(step.target)) then return end
    end
    if step.mode=="carry" then
        if not is(list,"table") then return end
        local found,done=lifecycle.summonFindObjective(list,unpack(step.target))
        if not found or done then return end
    end
    local reader=C_Item and C_Item.GetItemCount or GetItemCount
    if type(reader)~="function" then return end
    local rows,allHeld={},true
    for _,item in ipairs(step.items) do
        local itemID,name,required,nativeRecord=unpack(item)
        local read,count=lifecycle.summonStageRead(reader,itemID,false,false,false,false)
        if not read or not is(count,"number") or count<0 or count>=math.huge or count%1~=0 then return end
        local liveName=call(C_Item and C_Item.GetItemNameByID,itemID)
        if not is(liveName,"string") or liveName=="" then lifecycle.noteMetadataItem(itemID,true) end
        if is(liveName,"string") and liveName~="" then name=liveName end
        local native,done,ambiguous
        if list then native,done,ambiguous=lifecycle.summonFindObjective(list,nativeRecord,itemID,"item",required,name) end
        if ambiguous then return end
        -- Structured collection/kill quests must retain their exact native
        -- rows where available. Only an ordinary empty/no-result objective
        -- list on a still-held offering may display conditional bag facts.
        if nativeRecord and not native and (step.mode=="carry" or list and next(list)~=nil) then return end
        local capped=required>0 and math.min(count,required) or count
        if required>0 and count<required then allHeld=false end
        -- Native non-ready row already shows its own collection counter.
        -- A discrepant bag count or a Ready row needs explicit bag detail.
        local nativeCount
        if native and list then
            for _,o in ipairs(list) do
                if lifecycle.summonObjectiveMatch(o,nativeRecord,itemID,"item",required,name) then
                    nativeCount=field(o,"numFulfilled");break
                end
            end
        end
        if not native or displayReady==true or nativeCount~=capped then
            local label=step.mode=="ritual" and "personal ritual stock"
                or step.mode=="carry" and "carry item"
                or step.mode=="offering" and "offering ingredient" or step.mode=="handoff" and "interaction item" or "summon item"
            if required>0 then
                rows[#rows+1]=("%s %d/%d in bags · %s"):format(name,capped,required,label)
            else
                rows[#rows+1]=("%s %d in bags · variable ritual use"):format(name,count)
            end
        end
    end
    if step.mode=="offering" then
        rows[#rows+1]="Offering step: "..step.action
        if not allHeld then rows[#rows+1]="If already offered, follow the remaining quest interaction; otherwise check the missing ingredients." end
    elseif step.mode=="handoff" then
        rows[#rows+1]="Interaction: "..(allHeld and step.action or step.after)
    elseif step.mode=="carry" then
        rows[#rows+1]="Carry item: "..step.action
        if not allHeld then rows[#rows+1]="Check your bags for the required carried item." end
    elseif step.mode=="ritual" then
        rows[#rows+1]="Ritual: "..step.action
        rows[#rows+1]="Ritual tools may be supplied by another warlock in the group; personal bag counts do not show the group's supplies or ritual progress."
    else
        rows[#rows+1]="Summon step: "..(allHeld and step.action or step.after)
    end
    return rows
end

local function fmtDrop(value) return ("%d%%"):format(math.ceil(value-1e-10)) end

local function observedRecord(item)
    local pack=AT.ObservedQuestDrops
    local rows=pack and pack.items[item]
    if not rows then return end
    local low,high
    for _,e in ipairs(rows) do
        local pct=e[2]/e[3]*100
        low=not low and pct or math.min(low,pct)
        high=not high and pct or math.max(high,pct)
    end
    if low then return low,high end
end

-- Show the denominator as recorded (item slots/opened loots), never a
-- kill percentage. A sparse observation is a source lead, not an estimate.
function AT.GetRankQuestOpenedLootSample(qid,item,objective,npc,includeHistory,otherMode)
    if not id(qid) or not id(item) or npc~=nil and not id(npc)
        or not AT.db or AT.db.rankQuestDropRates==false then return end
    local evidence,history=call(AT.GetForeverPublishedLootEvidence,qid,item,includeHistory)
    if not evidence then return end
    if objective~=nil then
        if not is(objective,"table") or field(objective,"type")~="item" then return nil,nil,true end
        local checks={"objectiveID","objectiveId","numRequired","itemID","itemId","objectID","objectId"}
        for i,k in ipairs(checks) do
            local v=objective[k]
            local want=i<=2 and evidence.record or i==3 and evidence.count or item
            if not ordinary(v) or v~=nil and v~=want then return nil,nil,true end
        end
    end
    local group=call(IsInGroup)
    local version,client=call(GetBuildInfo)
    local liveBuild=(is(client,"string") or is(client,"number")) and tonumber(client)
    -- Incomplete client context is not Solo. Keep this distinct from a
    -- rejected objective identity, which also guards existing target rows.
    if not is(group,"boolean") or version~="1.60.1"
        or (liveBuild~=71139 and liveBuild~=71309 and liveBuild~=71346 and liveBuild~=71542) then return end
    if liveBuild==71542 then
        -- Current limited observations must never inherit historical objective
        -- or source identity. Require a matching held, unfinished live item.
        if evidence.current71542~=true or not objective
            or not call(lifecycle.currentOpenedLootObjective,qid,item,objective,evidence) then return end
    end
    local mode=group and 1 or 0
    if otherMode==true then mode=1-mode end
    local best
    local function compare(rows)
        for _,r in ipairs(rows or {}) do
            if (not npc or r[1]==npc) and r[5]<=liveBuild then
                -- Prefer qualified or newer evidence; do not pool outcomes
                -- across builds, modes or different creatures.
                if not best or r[6]>best[6] or r[6]==best[6] and
                    (r[5]>best[5] or r[5]==best[5] and (r[3]>best[3] or r[3]==best[3] and r[1]<best[1])) then
                    best=r
                end
            end
        end
    end
    compare(evidence[mode])
    if history then compare(history[mode]) end
    return best,mode
end
local function openedLootText(row,mode,compact)
    local state=row[6]==1 and "Loot sample" or "Limited sample"
    local kind=mode==1 and "party" or "solo"
    if compact then
        local actor=call(AT.GetForeverDropSampleSourceName,row[1]) or state
        local qualifier=row[6]==1 and "sample" or "limited sample"
        return ("%s: %d slots / %d %s loots (%s, b%d)"):format(actor,row[2],row[3],kind,qualifier,row[5])
    end
    local witnesses=id(row[4]) and (" · %d contributor%s"):format(row[4],row[4]==1 and "" or "s") or ""
    return ("%s: %d item slots / %d opened %s loots\nForever build %d%s\nNot a per-kill chance."):format(
        state,row[2],row[3],kind,row[5],witnesses)
end

function lifecycle.otherModeOpenedSample(qid,item,objective,npc)
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local faction=call(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or nil
    if not def or not side or type(UnitRace)~="function" then return end
    local ok,_,_,race=pcall(UnitRace,"player")
    if not ok or not id(race) or (race>64 and race~=95 and race~=96)
        or call(AT.QuestCatalogRaceAllows,def[5],race,side)~=true then return end
    return AT.GetRankQuestOpenedLootSample(qid,item,objective,npc,true,true)
end

local function otherModeLootText(row,mode)
    local tag=mode==1 and "party" or "solo"
    return "Other mode only: "..tag.."\n"..openedLootText(row,mode,false)
end

local function objectiveDropSuffix(qid,item)
    if not id(item) then return "" end
    local containers=AT.NQTDB and AT.NQTDB.ContainerOnlyQuestItems
    if containers and containers[qid] and containers[qid][item] then return "" end
    local grouped=call(IsInGroup)==true
    local pack=AT.ForeverQuestDropSamples
    if grouped then pack=AT.ForeverGroupedQuestDropSamples end
    local samples=pack and pack[qid]
    local rows=samples and samples[item]
    local openedWindows=grouped
    if not rows and not grouped then
        local solo=AT.ForeverSoloQuestWindowSamples and AT.ForeverSoloQuestWindowSamples[qid]
        rows=solo and solo[item]
        openedWindows=rows~=nil
    end
    if rows then
        local low,high
        for _,row in ipairs(rows) do
            local rate=openedWindows and row[2]/row[3]*100 or row[2]/100
            low=not low and rate or math.min(low,rate)
            high=not high and rate or math.max(high,rate)
        end
        if low then
            local a,b=fmtDrop(low),fmtDrop(high)
            return " ("..(a==b and a or a.."\226\128\147"..b)..")",rows,grouped and "eg-group" or (openedWindows and "eg-solo-window" or "eg"),"exact-window"
        end
    end
    local early=AT.ForeverEarlyDropSamples and AT.ForeverEarlyDropSamples[qid]
    local function earlyRate(mode,comparison)
        local best
        for _,e in ipairs(early or {}) do
            if e[1]==item and e[7]==mode and (not best or e[4]>best[4]
                or e[4]==best[4] and e[2]<best[2]) then best=e end
        end
        if best then
            local percent=fmtDrop(best[3]/best[4]*100)
            if not comparison then return " ("..percent..")",nil,nil,"exact-early",best end
            return " ("..percent..", "..(mode==1 and "party" or "solo").." sample: "..best[4].." loots)",nil,nil,
                "early-comparison",best
        end
    end
    local currentMode=grouped and 1 or 0
    local estimate,_,_,basis,source=earlyRate(currentMode)
    if not estimate then
        local localRates=AT.ForeverPublicDropWindows and AT.ForeverPublicDropWindows[qid]
        local record=localRates and localRates[item]
        local window=record and record[currentMode]
        if window then
            local a,b=fmtDrop(window[1]*100),fmtDrop(window[2]*100)
            estimate=" ("..(a==b and a or a.."\226\128\147"..b)..")"
            basis,source="archive-window",window
        end
    end
    if estimate then return estimate,nil,nil,basis,source end
    if AT.ForeverRivergladesDropComparison and AT.ForeverRivergladesDropComparison[qid] then
        local other
        if grouped then other=AT.ForeverQuestDropSamples else other=AT.ForeverGroupedQuestDropSamples end
        local list=other and other[qid] and other[qid][item]
        if list then
            local low,high
            for _,e in ipairs(list) do
                local rate=grouped and e[2]/100 or e[2]/e[3]*100
                low=not low and rate or math.min(low,rate)
                high=not high and rate or math.max(high,rate)
            end
            if low then
                local a,b=fmtDrop(low),fmtDrop(high)
                return " ("..(grouped and "solo: " or "party: ")..(a==b and a or a.."\226\128\147"..b)..")",nil,nil,grouped and "solo-comparison" or "party-comparison",list
            end
        end
    end
    local low,high=observedRecord(item)
    if not low then
        local exact=AT.NQTDB and AT.NQTDB.ExactQuestCorpseRates
        local quest=exact and exact[qid]
        local itemRows=quest and quest[item]
        local sources=itemRows and itemRows[currentMode]
        if sources then
            local minRate,maxRate
            for _,r in ipairs(sources) do
                -- Expected per kill: chance the corpse has loot times slots per window.
                local rate=100*r[2]*r[4]/(r[3]*r[5])
                minRate=not minRate and rate or math.min(minRate,rate)
                maxRate=not maxRate and rate or math.max(maxRate,rate)
            end
            if minRate then
                local a,b=fmtDrop(minRate),fmtDrop(maxRate)
                return " ("..(a==b and a or a.."\226\128\147"..b)..")",nil,nil,"exact-corpse",sources
            end
        end
        local estimate,_,_,kind,earlySource=earlyRate(1-currentMode,true)
        if estimate then return estimate,nil,nil,kind,earlySource end
        local ref=AT.ForeverReportedQuestDropReferences and AT.ForeverReportedQuestDropReferences[qid]
        local row=ref and ref[item]
        if row then return " ("..fmtDrop(row[2]/100)..")",nil,nil,"published-reference",row end
        local classic=AT.db.rankQuestLegacyDropRates~=false and AT.ClassicQuestDropReferences
        local ref=classic and classic[qid]
        local rate=ref and ref[item]
        if rate then
            local a,b=fmtDrop(rate[1]),fmtDrop(rate[2])
            return " ("..(a==b and a or a.."\226\128\147"..b)..")",nil,nil,"classic",rate
        end
        return ""
    end
    local a,b=fmtDrop(low),fmtDrop(high)
    return " ("..(a==b and a or a.."\226\128\147"..b)..")",nil,nil,"everloot"
end

AT.GetRankQuestDropRateSuffix=objectiveDropSuffix

-- Exact native objective identities for fallback rates actually shown by .1641.
-- Derived from CC BY 4.0 Efficient Games 71139/71309/71346, see README.md.
AT.RankQuestFallbackLootProof={
 [6]="182:380121:1:71139",
 [10]="8593:380049:1:71139",
 [11]="782:380027:8:71139",
 [16]="159:380012:1:71139",
 [17]="8047:380140:12:71139",
 [18]="752:381191:12:71139",
 [19]="1260:379944:1:71139",
 [22]="723:380107:8:71139",
 [33]="750:380016:8:71139",
 [34]="3631:379967:1:71139",
 [38]="729:380058:3:71139,730:380059:3:71139,731:380060:3:71139,732:380061:3:71139",
 [46]="780:381283:8:71139",
 [47]="773:380018:10:71139",
 [48]="737:380050:1:71139",
 [49]="738:380013:1:71139,739:380014:1:71139,740:380015:1:71139",
 [50]="6037:379949:1:71139",
 [51]="742:381281:1:71139",
 [53]="743:380080:1:71139",
 [60]="772:380129:8:71139",
 [63]="7812:381514:1:71139",
 [64]="841:379995:1:71139",
 [70]="910:379983:1:71139",
 [77]="8684:380096:10:71139",
 [82]="8587:379952:5:71139",
 [83]="1019:379953:6:71139",
 [86]="769:380127:4:71139",
 [87]="981:380146:1:71139",
 [88]="1006:380912:1:71139",
 [89]="1013:380093:5:71139,2856:380092:5:71139",
 [90]="1015:379981:10:71139",
 [92]="1080:380897:5:71139,1081:380898:5:71139,2296:380896:5:71139",
 [93]="2251:380143:6:71139",
 [98]="3629:380114:1:71139",
 [99]="3218:380029:6:71139",
 [101]="1130:381502:5:71139",
 [102]="725:380088:8:71139",
 [103]="814:379975:5:71139",
 [104]="3636:381303:1:71139",
 [105]="17114:380083:1:71139",
 [112]="1256:380094:4:71139",
 [115]="1261:380123:3:71139",
 [117]="1274:380131:5:71139",
 [122]="1221:379997:6:71139",
 [125]="1309:380007:1:71139",
 [126]="3614:379990:1:71139",
 [127]="1467:380037:10:71139",
 [133]="884:380112:7:71309",
 [134]="1349:380144:1:71139",
 [142]="1381:380019:1:71139",
 [147]="2239:381064:1:71139",
 [150]="1468:380125:8:71139",
 [151]="1528:381110:8:71139",
 [156]="1598:380959:8:71139",
 [166]="3637:379991:1:71139",
 [167]="1875:381014:1:71139",
 [168]="1894:380036:4:71139",
 [169]="3633:380104:1:71139",
 [174]="4371:381296:1:71139",
 [176]="1931:380006:1:71139",
 [177]="1946:380105:1:71139",
 [179]="750:380100:8:71139",
 [180]="3632:379966:1:71139",
 [181]="1968:381141:1:71139",
 [188]="3879:380309:1:71139",
 [193]="3876:380078:1:71139",
 [197]="3877:379992:1:71139",
 [202]="3615:380026:1:71139",
 [204]="2633:381028:7:71139,2634:381029:1:71139",
 [205]="2466:380106:4:71139",
 [206]="3616:380259:1:71139",
 [207]="2005:379938:1:71139,2006:379939:1:71139,2007:379940:1:71139,2008:379941:1:71139",
 [208]="3880:379965:1:71139",
 [209]="1524:380022:18:71139",
 [211]="17114:380042:1:71139",
 [212]="2476:380174:1:71139",
 [214]="915:380017:10:71139",
 [218]="2004:381341:1:71139",
 [228]="3514:380038:1:71139",
 [249]="3617:380994:1:71139",
 [253]="2382:381043:1:71139",
 [256]="2561:380056:1:71139",
 [267]="2536:381216:8:71139",
 [271]="2713:380326:1:71139",
 [277]="2611:380211:9:71139",
 [278]="2606:380101:1:71139,2607:380102:1:71139,2939:380103:1:71139",
 [279]="3618:380138:1:71139",
 [289]="3619:379937:1:71139",
 [290]="2629:380011:1:71139",
 [296]="3638:380034:1:71139",
 [297]="2636:380382:8:71139",
 [299]="2658:380084:1:71139,2659:380085:1:71139,2660:380086:1:71139,2661:380087:1:71139",
 [304]="3639:380264:1:71139",
 [307]="2640:379974:4:71139",
 [312]="2667:380188:1:71139",
 [313]="2671:380285:8:71139",
 [314]="3627:380248:1:71139",
 [315]="2676:381240:6:71139",
 [317]="769:380195:4:71139,6952:380196:2:71139",
 [324]="2702:380252:5:71139",
 [335]="2779:380170:1:71139,2784:380171:1:71139",
 [339]="2725:381181:1:71139,2728:381182:1:71139,2730:381183:1:71139,2732:381184:1:71139",
 [340]="2734:380337:1:71139,2735:380338:1:71139,2738:380339:1:71139,2740:380340:1:71139",
 [341]="2742:380068:1:71139,2744:380069:1:71139,2745:380070:1:71139,2748:380071:1:71139",
 [342]="2749:380378:1:71139,2750:380379:1:71139,2751:380380:1:71139",
 [347]="2798:380279:5:71139",
 [348]="2797:380249:1:71139",
 [349]="2799:380213:10:71139",
 [354]="2828:381473:1:71139,2829:381472:1:71139,2830:381474:1:71139",
 [357]="2833:380173:1:71139",
 [365]="2846:380354:10:71139",
 [377]="3628:380320:1:71139",
 [378]="3640:380362:1:71139",
 [379]="8483:380197:5:71139",
 [382]="2885:380335:1:71139",
 [384]="2886:380295:6:71139",
 [385]="2924:380167:5:71139,2925:380168:6:71139",
 [386]="3630:380166:1:71139",
 [388]="2909:381266:10:71139",
 [391]="2926:380208:1:71139",
 [398]="3635:380308:1:71139",
 [399]="2998:381061:1:71139",
 [408]="3082:380400:1:71139",
 [412]="3083:380190:8:71139,3084:380191:8:71139",
 [416]="3110:380385:12:71139",
 [417]="3183:381553:1:71139",
 [418]="3172:380291:3:71139,3173:380292:3:71139,3174:380293:3:71139",
 [422]="3155:380186:1:71139",
 [423]="3156:380183:6:71139,3157:380184:3:71139",
 [424]="3634:380536:1:71139",
 [425]="3621:380270:1:71139",
 [429]="3164:380369:3:71139",
 [437]="3622:381342:1:71139",
 [442]="3623:380147:1:71139",
 [443]="3236:380437:8:71139",
 [447]="3253:380257:6:71139,3254:380258:6:71139",
 [450]="3255:380241:1:71139",
 [451]="3256:380355:6:71139,3257:380356:6:71139,3258:380357:1:71139",
 [459]="3297:380235:8:71139",
 [464]="3337:381179:8:71139",
 [466]="3340:380413:6:71139",
 [470]="3349:380636:1:71139",
 [471]="3348:380205:6:71139",
 [474]="3625:381180:1:71139",
 [479]="3354:380306:8:71139",
 [480]="3515:380347:1:71139",
 [488]="3409:380604:3:71309,3411:380605:3:71309,3412:380606:3:71309",
 [489]="3418:381249:3:71139",
 [496]="3476:380599:10:71139,3477:380600:1:71139",
 [500]="2843:380187:9:71139",
 [503]="3704:380595:1:71139",
 [509]="3502:380571:6:71139",
 [512]="3505:380694:7:71139",
 [515]="3509:380394:5:71139,3510:380395:5:71139",
 [517]="3517:380438:1:71139",
 [519]="3550:380508:1:71139,3551:380509:1:71139,3552:380510:1:71139",
 [520]="3553:380887:1:71139,3554:380888:1:71139",
 [523]="3626:380596:1:71139",
 [526]="2702:380631:5:71139",
 [529]="3564:380628:1:71139",
 [530]="3613:381401:1:71139",
 [532]="3657:380564:1:71139",
 [533]="3601:380662:1:71139",
 [535]="3703:380721:1:71139",
 [537]="3672:380762:1:71139",
 [540]="3658:381243:5:71139,3659:381244:1:71139",
 [543]="3684:380245:1:71139",
 [544]="3688:380532:1:71139,3689:380530:1:71139,3690:380531:1:71139,3691:380529:1:71139",
 [547]="3693:380526:1:71139",
 [552]="3708:380523:1:71139",
 [555]="3712:380611:10:71139",
 [557]="3715:380565:4:71139",
 [559]="3716:381400:10:71139",
 [565]="2997:380658:1:71139,3720:380661:10:71139",
 [566]="3626:380819:1:71139",
 [570]="3839:380592:1:71139",
 [571]="3862:381284:1:71139",
 [572]="3863:380458:10:71139",
 [573]="737:380461:1:71139",
 [575]="4053:380490:2:71139",
 [576]="3897:380540:1:71139",
 [580]="3900:380447:12:71139",
 [581]="3901:380575:9:71139",
 [584]="3904:380524:1:71139,3905:380525:1:71139",
 [586]="3909:380750:1:71139",
 [587]="3910:381086:15:71139",
 [589]="3911:380674:3:71139",
 [591]="3616:380502:1:71139",
 [598]="3916:380290:25:71139",
 [600]="3917:381268:10:71139",
 [601]="3923:380412:6:71139",
 [604]="3920:381236:1:71139,3921:381237:1:71139",
 [609]="3924:380313:1:71139,3925:380314:1:71139,3926:380315:1:71139",
 [610]="4027:380396:1:71139",
 [611]="4034:380255:1:71139",
 [613]="3930:381333:1:71139",
 [614]="3932:380391:1:71139",
 [618]="3935:380471:1:71139",
 [627]="4278:380457:4:71139",
 [628]="4105:381231:1:71139",
 [629]="4094:380189:1:71139",
 [630]="4103:380491:1:71139",
 [639]="4440:380403:1:71139",
 [640]="4450:380869:11:71139",
 [643]="4458:380418:1:71139",
 [644]="4466:380693:1:71139",
 [651]="4483:380408:1:71139,4484:380409:1:71139,4485:380410:1:71139",
 [652]="4469:380489:1:71139",
 [656]="4473:380463:1:71139",
 [658]="4482:380625:1:71139",
 [662]="4487:380613:1:71139,4488:380615:1:71139,4489:380614:1:71139,4490:380616:1:71139",
 [666]="4492:380638:10:71139",
 [672]="4512:381087:10:71139",
 [673]="4510:380469:1:71139",
 [680]="4551:380493:1:71139",
 [682]="4506:380868:15:71139",
 [684]="4515:380607:1:71139",
 [685]="4516:380222:1:71139,4517:380223:1:71139",
 [689]="4521:380593:5:71139",
 [691]="4522:381170:4:71139,5040:381171:1:71139",
 [692]="4518:380663:1:71139,4519:380664:1:71139,4520:380665:1:71139",
 [693]="4525:380470:1:71139",
 [694]="4527:380488:1:71139",
 [696]="4530:380991:1:71139,4531:380992:1:71139,4532:380993:1:71139",
 [698]="6169:381158:8:71139",
 [699]="6168:381332:6:71139",
 [701]="4513:380541:12:71139",
 [703]="3404:380517:4:71139",
 [704]="4610:380370:4:71139",
 [705]="4611:380219:9:71139",
 [706]="4612:381130:1:71139",
 [709]="4631:380371:1:71139",
 [710]="4626:381324:10:71139",
 [711]="4627:380542:3:71139",
 [712]="4628:380204:5:71139",
 [713]="3829:381264:1:71139",
 [714]="4389:380485:1:71139",
 [715]="929:380859:1:71139",
 [717]="4615:380449:1:71139,4645:380450:1:71139",
 [718]="4629:380494:1:71139",
 [719]="4616:380654:1:71139",
 [722]="4635:380435:1:71139",
 [732]="4640:380417:1:71139",
 [733]="4630:381428:7:71139",
 [735]="4641:380842:1:71139,4644:380843:1:71139,4646:380841:1:71139",
 [736]="4641:380652:1:71139,4644:380653:1:71139,4646:380651:1:71139",
 [743]="4751:380733:8:71139",
 [744]="4752:380827:6:71139,4753:380828:6:71139",
 [748]="4758:380973:6:71139,4759:380974:4:71139",
 [753]="4755:381223:1:71139",
 [756]="4801:380907:6:71139,4802:380908:6:71139",
 [757]="4770:381444:12:71139",
 [759]="4803:380796:8:71139",
 [761]="4769:381115:8:71139",
 [762]="4621:380975:1:71139",
 [765]="4819:380482:1:71139",
 [766]="4804:381163:1:71139,4805:381164:1:71139,4806:381165:1:71139,4807:381166:1:71139",
 [768]="2318:380719:12:71139",
 [769]="2318:380753:4:71139",
 [771]="4808:380780:2:71139,4809:380781:2:71139",
 [776]="4841:381149:1:71139",
 [778]="4847:380804:1:71139",
 [782]="4640:380706:1:71139",
 [789]="4862:380649:10:71139",
 [790]="4905:380806:1:71139",
 [791]="4870:381150:8:71139",
 [793]="4615:380736:1:71139,4645:380737:1:71139",
 [794]="4859:381383:1:71139",
 [806]="4869:380972:1:71139",
 [808]="4864:380961:1:71139",
 [813]="4886:380953:4:71139",
 [815]="4890:381247:3:71139",
 [816]="4891:380707:1:71139",
 [817]="4892:381213:4:71139",
 [818]="4887:380770:4:71139,4888:380771:8:71139",
 [821]="4894:381057:5:71139,4895:381058:1:71139",
 [822]="4896:380857:1:71139,4897:380856:1:71139",
 [825]="4863:380544:3:71139",
 [826]="4866:380784:1:71139",
 [827]="4871:380845:6:71139",
 [834]="4918:380769:5:71139",
 [841]="8483:380883:10:71139",
 [843]="5006:380800:1:71139",
 [848]="5012:380742:4:71139",
 [850]="5022:381010:1:71139",
 [851]="5023:380795:1:71139",
 [852]="5025:380808:1:71139",
 [857]="5038:380768:1:71139",
 [858]="5050:380702:1:71139",
 [861]="5203:380970:4:71139",
 [865]="5055:380724:5:71139",
 [866]="5056:380637:8:71139",
 [867]="5064:380967:8:71139",
 [868]="5058:380744:12:71139",
 [872]="5063:380878:1:71139",
 [873]="5104:381312:1:71139",
 [875]="5065:380657:6:71139",
 [876]="5067:381019:1:71139",
 [879]="5072:380697:1:71139,5073:380696:1:71139,5074:380695:1:71139",
 [881]="5100:380925:1:71139",
 [882]="5101:380478:1:71139",
 [888]="5076:380480:1:71139,5077:380481:1:71139",
 [893]="5092:380699:1:71139,5093:380698:1:71139,5094:380700:1:71139",
 [895]="5084:380511:1:71139",
 [896]="5097:380720:1:71139",
 [901]="5089:380854:1:71139",
 [907]="5143:381220:3:71139",
 [908]="16762:380459:1:71139",
 [913]="5164:380786:1:71139",
 [914]="9738:381454:1:71139,9739:381455:1:71139,9740:381456:1:71139,9741:381457:1:71139",
 [916]="5166:380861:10:71139",
 [917]="5167:381429:1:71139",
 [918]="5168:380858:8:71139",
 [919]="5169:380774:12:71139",
 [923]="5170:380940:5:71139",
 [932]="5221:381302:1:71139",
 [937]="5204:381159:6:71139",
 [939]="11674:380933:5:71139",
 [943]="5233:381313:1:71139,5234:381314:1:71139",
 [947]="5271:381214:5:71139",
 [951]="5273:380492:6:71139",
 [955]="5336:380446:8:71139",
 [956]="5338:380434:1:71139",
 [958]="5360:380884:7:71139",
 [959]="5334:380999:1:71139",
 [962]="5339:380704:10:71139",
 [963]="5382:380826:1:71139",
 [964]="14619:381054:15:71139",
 [966]="5348:380962:4:71139",
 [969]="12334:380928:10:71139",
 [970]="5366:381151:1:71139",
 [971]="5359:380712:1:71139",
 [973]="5533:381095:1:71139",
 [977]="12367:381049:2:71139",
 [978]="12383:380964:10:71139",
 [983]="5385:381048:6:71139",
 [986]="5386:381210:5:71139",
 [1001]="5412:381212:3:71139",
 [1002]="5413:381218:6:71139",
 [1003]="5414:380986:4:71139",
 [1007]="5424:381030:1:71139",
 [1008]="5490:381111:20:71139",
 [1009]="5445:381255:1:71139",
 [1010]="5437:381031:5:71139",
 [1011]="5440:380648:1:71139",
 [1013]="6283:381306:1:71139",
 [1014]="5442:380886:1:71139",
 [1017]="5537:381292:1:71139",
 [1023]="5463:381301:1:71139",
 [1026]="5464:381094:1:71139",
 [1027]="5519:380904:1:71139",
 [1031]="5461:381112:1:71139",
 [1032]="5481:380758:16:71139",
 [1033]="5493:381309:1:71139",
 [1034]="5494:380889:5:71139",
 [1035]="5508:381097:1:71139",
 [1038]="5520:381003:1:71139",
 [1050]="5536:381122:1:71139",
 [1051]="5538:381217:1:71139",
 [1054]="5544:381009:1:71139",
 [1058]="5582:380918:5:71139,5583:380921:1:71139,5584:380919:5:71139,5585:380920:30:71139",
 [1066]="5620:381198:5:71139",
 [1069]="5570:381044:15:71139",
 [1073]="2455:380690:4:71139",
 [1076]="5669:380885:1:71139",
 [1078]="5675:380811:8:71139",
 [1079]="5718:381211:1:71139",
 [1080]="5717:380924:1:71139",
 [1083]="5659:381069:8:71139",
 [1084]="5664:381547:1:71139",
 [1088]="5686:381559:1:71139",
 [1089]="5689:380726:1:71139,5690:380727:1:71139,5691:380728:1:71139",
 [1093]="5734:381544:1:71139",
 [1096]="5736:381090:1:71139",
 [1101]="5792:381549:1:71139",
 [1102]="5793:380703:1:71139",
 [1109]="5801:380926:1:71139",
 [1110]="5798:381053:30:71139",
 [1113]="5805:381015:20:71139",
 [1116]="5803:380829:10:71139",
 [1126]="17346:381204:1:71139",
 [1131]="5837:381432:1:71139",
 [1134]="5808:380968:12:71139",
 [1135]="5809:381042:10:71139",
 [1136]="5811:380977:1:71139",
 [1138]="12237:381320:6:71139",
 [1139]="5824:381059:1:71139",
 [1142]="5825:381123:1:71139",
 [1143]="5383:381007:1:71139",
 [1148]="5853:381507:3:71139,5855:381505:1:71139",
 [1150]="5843:381430:1:71139",
 [1151]="5844:381108:1:71139",
 [1153]="5842:381089:1:71139",
 [1154]="5860:380939:1:71139",
 [1160]="5861:381518:1:71139",
 [1164]="5830:380950:1:71139,5831:380952:1:71139,5832:380951:1:71139",
 [1169]="5840:381120:15:71139,5841:381121:15:71139",
 [1176]="5848:381378:10:71139",
 [1177]="5847:381000:12:71139",
 [1182]="5852:381520:1:71139",
 [1187]="5862:381500:1:71139",
 [1193]="3829:381119:1:71139,15994:381118:1:71139",
 [1197]="5869:381104:1:71139",
 [1199]="5879:381279:10:71139",
 [1200]="5881:380963:1:71139",
 [1202]="5882:381626:1:71139",
 [1204]="5883:381478:8:71139",
 [1205]="5945:381287:1:71139",
 [1206]="5884:381381:40:71139",
 [1221]="5876:381458:6:71139,5880:381459:1:71139,5897:381460:1:71139,6684:381461:1:71139",
 [1244]="5947:381188:1:71139",
 [1258]="5938:381305:12:71139",
 [1261]="5942:381490:1:71139",
 [1275]="5952:381491:8:71139",
 [1318]="18336:381702:1:71139",
 [1322]="5959:381386:6:71139",
 [1360]="8027:381404:1:71139",
 [1364]="6065:381242:1:71139",
 [1365]="6066:381399:1:71139",
 [1366]="6067:381234:15:71139",
 [1369]="6083:381561:3:71139",
 [1370]="6069:381628:6:71139",
 [1373]="6190:381229:1:71139",
 [1383]="6080:381462:5:71139,6081:381463:1:71139,6082:381464:1:71139",
 [1384]="6079:381347:10:71139",
 [1387]="6067:381331:15:71139",
 [1389]="6071:381365:6:71139",
 [1398]="6146:381805:8:71139",
 [1419]="6166:381583:30:71139",
 [1421]="6170:381722:1:71139",
 [1424]="6175:381541:10:71139",
 [1430]="6184:381385:10:71139",
 [1439]="6767:381508:1:71139",
 [1442]="6995:381175:1:71139",
 [1445]="6181:381339:20:71139",
 [1446]="6212:381343:1:71139",
 [1452]="6257:381434:3:71139,6258:381435:3:71139,6259:381436:3:71139",
 [1456]="6245:381688:1:71139",
 [1458]="6246:381797:10:71139,6247:381798:10:71139",
 [1459]="6248:381610:7:71139,6249:381611:3:71139",
 [1466]="6250:381756:10:71139,6251:381757:10:71139,6252:381758:10:71139",
 [1470]="6281:381825:3:71139",
 [1473]="6285:381612:1:71139",
 [1475]="6288:381519:10:71139",
 [1476]="6312:381371:1:71139,6313:381372:1:71139",
 [1481]="6441:381379:1:71139",
 [1482]="6442:381545:1:71139",
 [1485]="6487:381426:6:71309",
 [1486]="6443:381767:20:71139",
 [1491]="6464:381552:6:71139",
 [1498]="6486:381578:5:71139",
 [1501]="6535:381642:1:71139",
 [1503]="6534:381346:1:71139",
 [1516]="6640:381393:2:71139",
 [1519]="6634:381551:2:71139",
 [1525]="5026:381744:1:71139,6652:381745:1:71139",
 [1526]="6655:381494:1:71139",
 [1598]="6785:381001:1:71139",
 [1599]="6753:380366:3:71139",
 [1644]="2589:380427:10:71139",
 [1648]="2589:380538:10:71139",
 [1654]="6895:380824:1:71139,6994:380822:1:71139",
 [1655]="6992:380880:1:71139",
 [1678]="6799:381619:1:71139",
 [1681]="6800:381652:1:71139",
 [1683]="6805:381774:1:71139",
 [1686]="6808:381603:8:71139,6809:381604:1:71139",
 [1688]="6810:381573:1:71139",
 [1701]="6838:381613:50:71139,6839:381614:12:71139,6840:381615:1:71139,6841:381616:1:71139",
 [1705]="6844:381683:20:71309,6845:381684:1:71309",
 [1707]="8483:381697:5:71139",
 [1708]="6848:381617:20:71139",
 [1710]="6849:381780:20:71139",
 [1712]="3357:381705:8:71139,3901:381706:30:71139",
 [1713]="6894:381796:1:71139",
 [1738]="6912:381696:1:71139",
 [1740]="6914:381678:3:71139,6915:381679:1:71139",
 [1784]="6847:381623:1:71139",
 [1787]="6846:381437:1:71139",
 [1799]="7291:381418:1:71139",
 [1802]="6931:381694:1:71139,6997:381695:1:71139",
 [1803]="6931:381752:1:71139,6997:381753:1:71139",
 [1804]="6930:381673:3:71139",
 [1805]="6930:381470:3:71139",
 [1821]="7566:380227:1:71139,7567:380224:1:71139,7568:380225:1:71139,7569:380226:1:71139",
 [1824]="7119:381725:5:71139",
 [1838]="6841:381701:1:71139,7126:381698:15:71139,7127:381699:10:71139",
 [1842]="7128:382046:7:71139",
 [1844]="6840:381860:1:71309",
 [1880]="7226:381924:1:71139",
 [1882]="7227:381946:1:71139",
 [1886]="7231:381641:1:71139",
 [1899]="7294:381919:1:71139",
 [1920]="7247:381961:1:71139,7292:381960:3:71139,7308:381962:1:71139",
 [1921]="2589:381769:10:71139,7249:381770:6:71139",
 [1938]="7266:381636:1:71139",
 [1940]="7267:381916:8:71139",
 [1945]="7270:382067:12:71309",
 [1948]="1529:381681:1:71139,7272:381682:1:71139",
 [1954]="7291:381779:1:71139",
 [1956]="8053:381599:1:71139",
 [1960]="7247:382048:1:71139,7292:382047:3:71139,7308:382049:1:71139",
 [1961]="2589:381746:10:71139,7293:381747:6:71139",
 [1963]="7209:381925:1:71139",
 [1998]="7306:381990:1:71139",
 [1999]="7309:381996:1:71139",
 [2040]="7365:381849:1:71139",
 [2098]="7498:381893:1:71139,7499:381894:1:71139,7500:381895:1:71139",
 [2178]="5469:382002:5:71139",
 [2199]="2842:381620:5:71139",
 [2201]="7669:381790:1:71139,7670:381791:1:71139,7671:381792:1:71139",
 [2202]="8047:381608:12:71139",
 [2204]="7672:381621:1:71139",
 [2206]="7675:381726:1:71139",
 [2258]="7846:381831:10:71139,7847:381830:5:71139,7848:381832:5:71139",
 [2282]="7871:381847:1:71139",
 [2339]="7669:382022:1:71139,7670:382023:1:71139,7671:382024:1:71139,7672:382025:1:71139",
 [2342]="8026:381865:1:71139",
 [2359]="7908:381889:1:71139,7923:381890:1:71139",
 [2381]="7968:381826:1:71139",
 [2418]="8009:382055:8:71139,8052:382056:8:71139",
 [2438]="8048:381976:1:71139",
 [2478]="8073:381944:1:71139,8074:381942:1:71139",
 [2499]="8136:381921:1:71139",
 [2500]="7846:381646:10:71139,7847:381645:5:71139,7848:381647:5:71139",
 [2518]="8344:382027:1:71139",
 [2541]="8363:381586:1:71139",
 [2581]="8391:380474:3:71139,8392:380475:2:71139,8393:380476:1:71139",
 [2582]="8391:380601:3:71139,8392:380602:2:71139,8393:380603:1:71139",
 [2583]="8392:380801:3:71139,8393:380802:2:71139,8394:380803:1:71139",
 [2584]="8392:380730:3:71139,8393:380731:2:71139,8394:380732:1:71139",
 [2585]="8392:381018:1:71139,8393:381016:3:71139,8396:381017:2:71139",
 [2586]="8392:380230:1:71139,8393:380228:3:71139,8396:380229:2:71139",
 [2601]="8394:380349:10:71139,8396:380350:2:71139",
 [2603]="8391:380556:2:71139,8396:380555:10:71139",
 [2605]="8428:380348:1:71139",
 [2609]="4371:380267:1:71139,8431:380268:1:71139",
 [2623]="8463:382026:1:71139",
 [2641]="8526:381954:1:71139",
 [2741]="8564:381060:1:71139",
 [2746]="4306:381799:3:71139,8683:381800:2:71139",
 [2751]="5635:381319:2:71139",
 [2762]="6037:381878:5:71309",
 [2763]="3864:381625:4:71139",
 [2768]="8548:381618:1:71139",
 [2770]="8707:381708:1:71139",
 [2781]="8723:381930:1:71139",
 [2821]="8973:382163:10:71139",
 [2822]="8973:382119:10:71139",
 [2841]="9153:381898:1:71139,9299:381899:1:71139",
 [2845]="9189:381979:1:71139",
 [2846]="9234:381891:1:71139",
 [2847]="4304:381922:10:71139",
 [2848]="8153:382251:1:71139",
 [2849]="8153:382040:1:71139",
 [2850]="8153:381952:1:71139",
 [2851]="8153:382174:2:71139",
 [2852]="8153:381883:2:71139",
 [2854]="4304:381936:10:71139",
 [2855]="8153:382064:1:71139",
 [2856]="8153:381872:1:71139",
 [2857]="8153:382316:1:71139",
 [2858]="8153:382395:2:71139",
 [2859]="8153:381935:2:71139",
 [2865]="9238:382371:5:71139",
 [2869]="9247:382058:10:71139",
 [2870]="9248:382206:1:71139",
 [2873]="9244:382285:1:71139",
 [2875]="9246:382295:1:71139",
 [2880]="9259:382218:5:71139",
 [2882]="9275:382210:1:71139",
 [2922]="9277:381932:1:71139",
 [2924]="9278:382215:12:71139",
 [2928]="9309:381923:24:71139",
 [2934]="9322:382089:1:71139",
 [2937]="9324:382148:1:71139",
 [2948]="1206:382320:1:71139,2842:382319:1:71139",
 [2950]="1206:382170:1:71139,2842:382169:1:71139",
 [2951]="9308:382105:1:71139",
 [2953]="9308:382106:1:71139",
 [2973]="9369:382126:10:71139",
 [2974]="9460:382225:20:71139",
 [2979]="9371:382226:1:71139",
 [2987]="9463:382175:12:71139",
 [2991]="9471:382166:1:71139",
 [3042]="9523:382123:20:71139",
 [3062]="9528:381981:1:71139",
 [3128]="9589:382281:6:71139,9590:382280:2:71139,9591:382282:20:71139",
 [3161]="8443:382197:30:71139",
 [3281]="5061:382340:1:71139",
 [3341]="10420:382762:1:71139",
 [3372]="10442:382354:1:71139",
 [3375]="1708:382843:1:71139,3827:382841:1:71139,3857:382842:1:71139",
 [3376]="10459:382566:1:71139",
 [3378]="10458:382304:1:71139",
 [3385]="10467:379973:1:71139",
 [3442]="10509:383603:4:71139,10511:383604:4:71139",
 [3443]="10551:382664:8:71139",
 [3444]="10556:382202:1:71139",
 [3449]="10563:382494:1:71139,10564:382495:1:71139,10565:382496:1:71139,10566:382497:1:71139",
 [3452]="10552:382134:1:71139",
 [3501]="10593:382478:1:71139",
 [3510]="10598:382538:1:71139,10599:382537:1:71139,10600:382539:1:71139",
 [3517]="10538:382150:1:71139,10539:382151:1:71139,10540:382152:1:71139,10541:382153:1:71139",
 [3521]="10639:382368:7:71139,10640:382370:1:71139,10641:382369:4:71139",
 [3524]="12242:382392:1:71139",
 [3527]="10660:382458:1:71139,10661:382459:1:71139",
 [3566]="10446:382447:1:71139,10447:382446:1:71139",
 [3601]="10715:382704:1:71139,10717:382703:1:71139,10718:382706:1:71139,10722:382705:1:71139",
 [3627]="10753:382790:1:71139,10754:382791:1:71139,10755:382789:1:71139",
 [3628]="10759:382859:1:71139",
 [3661]="10819:382331:15:71139",
 [3741]="10958:380364:1:71139",
 [3761]="11018:380578:20:71139",
 [3764]="11018:380640:20:71139",
 [3783]="12366:380368:10:71139",
 [3802]="10999:382146:1:71139",
 [3822]="11058:381499:1:71139",
 [3824]="11080:381593:1:71139",
 [3881]="11112:382970:1:71139,11113:382969:1:71139",
 [3902]="11127:383276:6:71139",
 [3904]="11119:382933:8:71139",
 [3907]="11126:383197:1:71139",
 [3922]="11143:383051:15:71139",
 [4021]="11227:383087:1:71139",
 [4022]="10575:382108:1:71139",
 [4023]="10575:382220:1:71139",
 [4041]="11242:382227:1:71309",
 [4063]="11268:383356:1:71139,11269:383357:10:71139",
 [4083]="3577:381039:20:71139,6037:381040:10:71139,7910:381038:2:71139",
 [4084]="11172:380772:11:71139,11173:380773:1:71139",
 [4101]="11503:380779:15:71139",
 [4102]="11503:381325:15:71139",
 [4123]="11309:383232:1:71139",
 [4126]="11312:382774:1:71139",
 [4134]="11312:383315:1:71139",
 [4136]="11313:383507:1:71139",
 [4141]="11316:383445:15:71139",
 [4143]="11318:383241:5:71139",
 [4144]="11315:383382:3:71139",
 [4146]="11318:383374:5:71139",
 [4148]="11315:383195:1:71139",
 [4161]="5465:382372:7:71139",
 [4201]="8846:383264:4:71139,11405:383265:10:71139",
 [4244]="10561:383640:1:71139",
 [4282]="11464:383461:1:71139,11465:383462:1:71139",
 [4283]="11467:383607:50:71139",
 [4284]="11185:383624:7:71139,11186:383622:7:71139,11188:383623:7:71139",
 [4286]="11468:383610:20:71139",
 [4289]="11478:383253:2:71139,11480:383255:2:71139",
 [4290]="11504:383350:1:71139",
 [4291]="11509:383293:2:71139",
 [4292]="11510:383244:1:71139",
 [4297]="11472:383236:5:71139",
 [4300]="11477:383392:8:71139",
 [4301]="11476:383316:1:71139",
 [4381]="11185:383632:10:71139,11188:383631:10:71139",
 [4402]="11583:383296:10:71139",
 [4449]="4306:382716:15:71139",
 [4450]="11723:382103:1:71139,11724:382102:1:71139,11725:382101:20:71139,11727:382100:1:71139",
 [4496]="11018:382787:5:71139,11837:382786:1:71139",
 [4507]="11835:383159:1:71139",
 [4561]="12235:383243:1:71309",
 [4601]="9308:383242:1:71139",
 [4602]="9308:383212:1:71139",
 [4603]="9308:383213:1:71139",
 [4604]="9308:382960:1:71139",
 [4642]="12291:383413:1:71139",
 [4661]="12230:382643:1:71139",
 [4681]="12289:382968:1:71139",
 [4726]="12283:383361:8:71139",
 [4742]="12219:383552:1:71139,12335:383550:1:71139,12336:383549:1:71139,12337:383551:1:71139",
 [4743]="12324:383672:1:71139",
 [4764]="12352:380376:1:71139",
 [4767]="12356:383544:10:71139",
 [4768]="12358:383437:1:71139",
 [4781]="3577:383602:1:71139",
 [4783]="6989:383270:10:71139,6990:383271:1:71139",
 [4784]="6991:383370:2:71139",
 [4787]="12402:383439:1:71139",
 [4788]="12740:383297:1:71139,12741:383298:1:71139",
 [4809]="12444:382761:8:71139",
 [4821]="12467:383567:1:71139",
 [4862]="12530:383218:15:71139",
 [4864]="12524:382893:1:71139,12525:382892:1:71139",
 [4867]="12712:383366:1:71139",
 [4903]="12562:383259:1:71139",
 [4970]="12622:382336:5:71139,12623:382337:5:71139",
 [4972]="12638:382585:5:71139",
 [4973]="12638:382577:5:71139",
 [4974]="12630:382162:1:71139",
 [4982]="12345:382588:1:71139",
 [5001]="12345:382556:1:71139",
 [5052]="5075:382750:1:71139",
 [5060]="12739:382763:1:71139",
 [5062]="12732:382339:10:71139",
 [5065]="12411:382707:1:71139,12412:382708:1:71139",
 [5086]="12822:382929:3:71139",
 [5087]="12829:382962:1:71139",
 [5088]="12925:382793:1:71139",
 [5122]="12845:382878:1:71139",
 [5124]="7078:382418:2:71139,7910:382419:4:71139,12812:382416:1:71139",
 [5127]="12806:382241:1:71139",
 [5141]="8165:382224:10:71139",
 [5144]="7075:382114:2:71139,7077:382112:2:71139,7079:382113:2:71139,7081:382115:2:71139",
 [5145]="8165:381607:10:71139",
 [5146]="7075:381788:2:71139,7077:381786:2:71139,7079:381787:2:71139,7081:381789:2:71139",
 [5147]="12884:382278:1:71139",
 [5150]="11315:382208:15:71139",
 [5151]="12946:382530:1:71139",
 [5153]="12894:382467:1:71139",
 [5154]="12900:381750:1:71139",
 [5166]="12607:382743:10:71139,12735:382745:10:71139,12871:382742:1:71139,12938:382744:10:71139",
 [5167]="12607:382615:10:71139,12753:382617:5:71139,12871:382614:1:71139,12938:382616:10:71139",
 [5168]="12954:382657:1:71139,12955:382658:1:71139",
 [5181]="12956:382822:1:71139,12957:382823:1:71139",
 [5212]="13174:382779:20:71139",
 [5214]="13172:382378:1:71139",
 [5216]="13194:382376:1:71139",
 [5219]="13195:382610:1:71139",
 [5222]="13197:382767:1:71139",
 [5225]="13196:382633:1:71139",
 [5229]="13194:382624:1:71139",
 [5231]="13195:382686:1:71139",
 [5233]="13197:382579:1:71139",
 [5235]="13196:382490:1:71139",
 [5242]="13207:383209:1:71139",
 [5245]="12896:383388:1:71139,12897:383389:1:71139,12898:383390:1:71139,12899:383391:1:71139",
 [5246]="13313:383038:1:71139",
 [5263]="13251:383277:1:71139",
 [5305]="13351:382216:1:71139",
 [5306]="13352:381929:1:71139",
 [5307]="13350:381879:1:71139",
 [5341]="13448:381669:1:71139,13450:381670:1:71139,13451:381671:1:71139,13471:381668:1:71139",
 [5342]="13469:381380:1:71139",
 [5343]="13448:383341:1:71139,13450:383342:1:71139,13451:383343:1:71139,13471:383340:1:71139",
 [5344]="13470:381662:1:71139",
 [5381]="13542:383299:1:71139",
 [5421]="13545:383267:5:71139",
 [5461]="13585:381650:1:71139",
 [5466]="13626:381440:1:71139",
 [5481]="12737:381582:3:71139",
 [5482]="13702:381387:10:71139",
 [5501]="13703:381376:10:71139",
 [5515]="13725:381594:1:71139",
 [5518]="14048:381690:4:71139,18240:381693:1:71139",
 [5525]="18250:381654:1:71139",
 [5527]="22201:382973:1:71139",
 [5534]="13815:382908:1:71139",
 [5537]="14619:382734:15:71139",
 [5541]="13850:382659:1:71139",
 [5544]="13853:383219:15:71139",
 [5545]="13872:383405:8:71139",
 [5725]="14395:383842:1:71139,14396:383843:1:71139",
 [5726]="14544:383869:1:71139",
 [5741]="15750:382814:1:71139",
 [5761]="14540:383681:1:71139",
 [5781]="14613:383705:1:71139",
 [5803]="14610:383701:1:71139",
 [5804]="14610:383483:1:71139",
 [5845]="14625:383615:1:71139",
 [5848]="14679:383488:1:71139",
 [5893]="17542:383214:10:71139",
 [5901]="15043:382895:100:71139",
 [5903]="15043:383057:100:71139",
 [6021]="15785:381567:1:71139",
 [6024]="15767:381674:1:71139",
 [6027]="15803:383451:1:71139",
 [6031]="14047:383749:30:71139",
 [6128]="15852:383679:5:71139",
 [6133]="15847:381853:1:71139",
 [6134]="15849:382287:8:71139",
 [6135]="15850:383449:1:71139",
 [6142]="15924:381907:10:71139",
 [6145]="15868:383700:1:71139",
 [6161]="15878:383684:1:71139,15881:383685:1:71139",
 [6162]="15879:383463:1:71139",
 [6163]="15880:383861:1:71139",
 [6164]="15884:383596:1:71139",
 [6185]="16001:383589:1:71139,16002:383590:1:71139,16003:383588:1:71139",
 [6283]="16190:384034:1:71139",
 [6284]="16192:383862:1:71139",
 [6301]="16205:383687:10:71139",
 [6394]="16332:383764:1:71139",
 [6421]="16581:382632:10:71139",
 [6441]="5481:382543:16:71139",
 [6442]="5490:382963:20:71139",
 [6462]="16602:383609:8:71139",
 [6502]="16663:383849:1:71139",
 [6521]="17009:383467:1:71139",
 [6561]="5881:383222:1:71139",
 [6563]="16784:382201:20:71139",
 [6569]="16786:382488:20:71139",
 [6571]="16743:382576:1:71139,16744:382575:1:71139,16745:382574:1:71139",
 [6582]="16869:382560:1:71139",
 [6583]="16870:382353:1:71139",
 [6584]="16871:382437:1:71139",
 [6585]="16872:383082:1:71139",
 [6602]="16663:382571:1:71139",
 [6610]="8932:382884:20:71139,12207:382882:12:71139",
 [6621]="16976:382592:1:71139",
 [6921]="16762:383873:1:71139",
 [6962]="1179:382776:1:71139",
 [6985]="17522:382891:10:71139",
 [7003]="18956:383268:15:71139",
 [7025]="1179:383930:1:71139",
 [7028]="17684:383740:25:71139",
 [7044]="17702:383744:1:71139,17703:383743:1:71139",
 [7068]="17756:384055:10:71139",
 [7070]="17756:384275:10:71139",
 [7161]="17850:384045:1:71139",
 [7162]="17849:384178:1:71139",
 [7201]="11129:383799:10:71139",
 [7223]="17422:384130:20:71139",
 [7224]="17422:384035:20:71139",
 [7321]="3712:383779:10:71139",
 [7441]="18261:383750:1:71139",
 [7463]="18299:381297:1:71139",
 [7483]="12938:382196:2:71139,18332:382193:1:71139,18335:382194:1:71139",
 [7484]="12753:383042:2:71139,18333:383039:1:71139,18335:383040:1:71139",
 [7485]="12735:383694:1:71139,18334:383691:1:71139,18335:383692:1:71139",
 [7488]="18426:383521:1:71139",
 [7489]="18426:383539:1:71139",
 [7563]="18590:383446:30:71139",
 [7581]="18603:383713:15:71139",
 [7582]="18604:383561:5:71139",
 [7583]="18605:384114:1:71139",
 [7602]="18622:383557:1:71139,18623:383558:1:71139,18624:383556:1:71139",
 [7603]="18625:383611:1:71139",
 [7604]="17203:380498:1:71139",
 [7624]="18719:383531:1:71139",
 [7627]="11370:383721:25:71139",
 [7628]="15416:384097:35:71139",
 [7642]="8836:383924:10:71139,13180:383923:5:71139,14047:383925:40:71139",
 [7646]="12800:383729:1:71139,18335:383730:1:71139",
 [7647]="18792:383858:1:71139",
 [7667]="12800:384040:1:71139,18335:384041:1:71139",
 [7701]="18946:383910:1:71139",
 [7703]="18336:383662:1:71139",
 [7721]="18958:384151:10:71139",
 [7722]="18922:383951:1:71139",
 [7725]="18956:383953:10:71139",
 [7726]="18958:383813:6:71139",
 [7728]="18959:384090:1:71139,18960:384091:1:71139",
 [7730]="18961:383939:20:71139",
 [7731]="18962:383975:1:71139",
 [7733]="18947:384072:10:71139",
 [7734]="18947:384157:10:71139",
 [7791]="2592:384071:60:71139",
 [7792]="2592:383879:60:71139",
 [7793]="4306:381168:60:71139",
 [7794]="4338:384137:60:71139",
 [7795]="14047:381659:60:71139",
 [7798]="4306:382946:60:71139",
 [7799]="4338:383109:60:71139",
 [7800]="14047:384203:60:71139",
 [7802]="2592:383806:60:71139",
 [7803]="4306:383510:60:71139",
 [7804]="4338:380879:60:71139",
 [7805]="14047:380807:60:71139",
 [7807]="2592:384039:60:71139",
 [7808]="4306:384241:60:71139",
 [7809]="4338:383916:60:71139",
 [7811]="14047:384676:60:71139",
 [7813]="2592:383981:60:71139",
 [7814]="4306:383867:60:71139",
 [7816]="19023:384271:1:71139",
 [7817]="4338:384325:60:71139",
 [7818]="14047:384316:60:71139",
 [7820]="2592:384262:60:71139",
 [7821]="4306:384226:60:71139",
 [7822]="4338:383956:60:71139",
 [7823]="14047:384147:60:71139",
 [7824]="14047:384181:60:71139",
 [7826]="2592:384422:60:71139",
 [7827]="4306:384098:60:71139",
 [7830]="19025:384075:1:71139",
 [7831]="4338:384281:60:71139",
 [7833]="2592:384081:60:71139",
 [7834]="4306:384036:60:71139",
 [7835]="4338:384082:60:71139",
 [7836]="14047:383915:60:71139",
 [7839]="19033:384324:1:71139",
 [7840]="19034:384159:1:71139",
 [7842]="4589:383969:10:71139",
 [7846]="19064:384010:1:71139",
 [7849]="19069:383844:1:71139,19070:383845:1:71139",
 [7850]="19071:383874:10:71139",
 [7885]="15564:383994:8:71139",
 [7894]="4363:384112:5:71309",
 [7895]="4375:384783:7:71309",
 [7899]="5134:384493:5:71309",
 [7900]="11407:383854:5:71139",
 [7901]="4582:384069:5:71309",
 [7902]="5117:384292:5:71309",
 [7946]="11325:384323:1:71309",
 [8153]="20017:383636:2:71139",
 [8231]="20087:382167:6:71139",
 [8232]="20019:382147:1:71139",
 [8234]="19775:382373:1:71139",
 [8235]="20023:382584:10:71139",
 [8236]="20022:382805:1:71139",
 [8249]="16885:381719:5:71139",
 [8251]="20028:384526:10:71139",
 [8252]="20029:384714:6:71139",
 [8253]="20085:384062:1:71139",
 [8255]="20027:384154:4:71139",
 [8256]="7972:384158:1:71139",
 [8257]="20025:384022:1:71139",
 [8258]="18880:384008:1:71139",
 [8277]="20373:382581:8:71139,20376:382582:8:71139",
 [8278]="20374:382563:3:71139,20375:382562:3:71139,20377:382564:3:71139",
 [8279]="20394:382074:1:71139,20395:382075:1:71139,20396:382076:1:71139",
 [8282]="20379:382709:1:71139",
 [8283]="20385:383043:1:71139",
 [8284]="20378:382959:8:71139",
 [8310]="20457:381908:1:71139,20458:381909:1:71139,20459:381910:1:71139",
 [8315]="20465:383959:1:71139",
 [8318]="20404:381817:10:71139",
 [8321]="20466:381427:1:71139",
 [8323]="20404:381880:10:71139",
 [8332]="20513:382007:3:71139",
 [8410]="7067:384287:1:71139,7068:384286:1:71139,7069:384285:1:71139,7070:384288:1:71139",
 [8411]="7067:382619:1:71139,7068:382620:1:71139,7069:382618:1:71139,7070:382621:1:71139",
 [8412]="20610:380549:8:71139,20611:380550:8:71139",
 [8413]="20606:380512:2:71139,20607:380513:2:71139,20608:380514:2:71139",
 [8418]="20606:380618:2:71139,20607:380619:2:71139,20608:380620:2:71139",
 [8419]="14256:380254:1:71139",
 [8420]="14256:380464:1:71139",
 [8421]="20613:380553:10:71139,20614:380554:4:71139",
 [8422]="20606:382853:2:71139,20607:382854:2:71139,20608:382855:2:71139",
 [8425]="20606:382831:2:71139,20607:382832:2:71139,20608:382833:2:71139",
 [8481]="21145:381713:1:71139",
 [8505]="8831:380440:20:71139",
 [8509]="8836:382217:20:71139",
 [8511]="2318:383699:10:71139",
 [8513]="2319:383447:10:71139",
 [8515]="4304:384068:10:71139",
 [8528]="6887:382271:20:71139",
 [8551]="3932:384811:1:71139",
 [8554]="3935:384310:1:71139",
 [8579]="21229:382520:1:71139",
 [8580]="4625:382558:20:71139",
 [8582]="8831:383769:20:71346",
 [8588]="4234:383868:10:71139",
 [8590]="4304:384027:10:71139",
 [8613]="6887:384355:20:71139",
 [8746]="21211:384765:1:71139",
 [8762]="21211:381590:1:71139",
 [8869]="13351:385106:1:71139",
 [8905]="16714:381496:1:71139,21928:381495:15:71139",
 [8906]="16681:381468:1:71139,21928:381467:15:71139",
 [8907]="16683:382184:1:71139,21928:382183:15:71139",
 [8908]="16722:382297:1:71139,21928:382296:15:71139",
 [8909]="16697:382801:1:71139,21928:382800:15:71139",
 [8910]="16710:381914:1:71139,21928:381913:15:71139",
 [8911]="16703:382313:1:71139,21928:382312:15:71139",
 [8912]="16735:382309:1:71139,21928:382308:15:71139",
 [8913]="16714:382426:1:71139,22381:382425:15:71139",
 [8914]="16681:382678:1:71139,22381:382677:15:71139",
 [8915]="16683:382852:1:71139,22381:382851:15:71139",
 [8916]="16697:382493:1:71139,22381:382492:15:71139",
 [8917]="16710:382399:1:71139,22381:382398:15:71139",
 [8918]="16671:382663:1:71139,22381:382662:15:71139",
 [8919]="16703:383332:1:71139,22381:383331:15:71139",
 [8920]="16735:383395:1:71139,22381:383394:15:71139",
 [8921]="22338:383379:25:71139",
 [8925]="21938:383880:1:71139",
 [8926]="16716:383863:1:71139,16717:383864:1:71139",
 [8927]="16716:383706:1:71139,16717:383707:1:71139",
 [8931]="16680:384194:1:71139",
 [8932]="16684:383808:1:71139,16685:383807:1:71139",
 [8933]="16723:383688:1:71139",
 [8934]="16696:383653:1:71139",
 [8935]="16713:384172:1:71139",
 [8936]="16702:383770:1:71139,16705:383771:1:71139",
 [8937]="16736:384455:1:71309",
 [8938]="16680:384144:1:71139",
 [8939]="16684:384329:1:71139,16685:384328:1:71139",
 [8940]="16696:384239:1:71139",
 [8941]="16713:384244:1:71139",
 [8942]="16673:384085:1:71139",
 [8943]="16702:384116:1:71139,16705:384117:1:71139",
 [8944]="16736:384762:1:71139",
 [8949]="21982:381816:25:71139",
 [8950]="20520:382012:4:71139,22224:382011:1:71139",
 [8961]="21987:384642:1:71139,21988:384643:1:71139",
 [8962]="22226:380875:1:71139",
 [8963]="22227:384985:1:71139",
 [8964]="22228:384930:1:71139",
 [8965]="22229:385116:1:71139",
 [8966]="21984:384920:1:71139",
 [8967]="21984:384699:1:71139",
 [8968]="21984:384406:1:71139",
 [8969]="21984:385060:1:71139",
 [8970]="22094:384689:20:71139",
 [8985]="22227:384594:1:71139",
 [8986]="22226:384314:1:71139",
 [8987]="22228:384582:1:71139",
 [8988]="22229:379969:1:71139",
 [8994]="22138:385078:40:71139",
 [9015]="22047:381117:1:71139",
 [9023]="22216:383937:1:71139,22217:383938:1:71139",
 [9052]="22434:384449:8:71139,22435:384448:8:71139",
 [9053]="22444:384888:1:71139",
 [9121]="12363:382514:5:71139,12811:382516:1:71139",
 [9122]="12363:382872:2:71139",
 [9124]="22525:382871:30:71139",
 [9126]="22526:382462:30:71139",
 [9128]="22527:382589:30:71139",
 [9131]="22528:383528:30:71139",
 [9136]="22529:383564:30:71139",
 [9153]="22484:383273:10:71139",
 [9260]="22892:384499:3:71309",
 [9261]="22892:384063:3:71139",
 [9262]="22892:384356:3:71309",
 [9263]="22892:384593:3:71139",
 [9264]="22892:384908:3:71139",
 [9265]="22892:384411:3:71139",
 [9362]="23250:384925:1:71139",
 [78823]="211269:477006:1:71139",
 [79095]="208185:445449:1:71139",
 [79096]="210177:445450:1:71139",
 [79360]="274463:472435:1:71139",
 [82656]="8153:450168:1:71139",
 [82657]="8153:450171:1:71139",
 [91743]="247839:463359:8:71139",
 [91755]="247892:463378:12:71139",
 [91920]="730:463689:3:71139",
 [92110]="730:464216:3:71139",
 [92421]="268580:473553:25:71139",
 [92458]="251961:464809:1:71139",
 [92551]="252760:465048:10:71139",
 [92553]="5469:465052:8:71139,6889:465053:3:71139",
 [92609]="253341:465205:9:71139",
 [92706]="253710:465433:1:71139",
 [92811]="254432:465571:5:71139",
 [92812]="254432:465574:5:71139",
 [92960]="271220:471580:6:71139",
 [93224]="254432:466320:5:71139",
 [93225]="254432:466323:5:71139",
 [93319]="257945:466421:10:71139",
 [93740]="255658:467270:10:71139",
 [93788]="263972:467479:10:71139",
 [94213]="3385:468134:1:71139",
 [94262]="3827:468236:1:71139",
 [94434]="2589:468578:10:71139",
 [94680]="265745:469086:3:71139",
 [94734]="265806:469096:12:71139",
 [94829]="266148:476247:5:71139",
 [94858]="266252:469540:1:71139",
 [94881]="266425:469295:25:71139",
 [94925]="266888:469337:8:71139",
 [94975]="267091:469490:15:71139",
 [95065]="6530:474594:3:71139",
 [95121]="268345:469860:6:71139",
 [95162]="769:470094:10:71139",
 [95216]="275443:474185:1:71139",
 [95317]="274396:473176:12:71139",
 [95380]="273008:470469:8:71139",
 [95773]="270305:471244:10:71139",
 [95788]="270343:471385:5:71139",
 [95789]="270333:471326:10:71139",
 [95818]="3821:471444:5:71139,4234:471443:15:71139",
 [95821]="3821:471458:5:71139,4234:471456:30:71139",
 [95984]="271778:471752:1:71139",
 [96063]="272004:471899:8:71139",
 [96081]="4338:472118:20:71139",
 [96104]="271778:472307:1:71139",
 [96107]="271793:472319:6:71139",
 [96109]="266888:472325:6:71139",
 [96264]="274463:473215:1:71139",
 [96984]="251961:474656:1:71139",
 [96988]="275997:474659:6:71139",
 [97003]="276070:474697:1:71139",
 [97005]="276070:474706:1:71139",
 [97009]="276100:474726:12:71139",
 [97291]="281300:475748:1:71139",
 [97558]="278242:476113:8:71139",
 [97663]="278515:476287:1:71139",
 [98072]="279385:476845:8:71139",
 [98245]="280103:477104:10:71139",
 [98407]="280911:477582:5:71139",
 [99050]="159:479312:1:71139",
 [99051]="286008:479287:9:71139",
 [99130]="286215:479454:6:71139",
 [99152]="286259:479469:6:71139",
 [99191]="2592:479591:60:71139",
 [99192]="4306:479592:60:71139",
 [99193]="4338:479594:60:71139",
 [99196]="2592:479599:60:71139",
 [99197]="4306:479600:60:71139",
 [99198]="4338:479601:60:71139",
}

-- Exact 71619 item/record/count intersections of existing historical sources,
-- never new rates. Efficient Games CC BY 4.0, commit d342e7acbd9e20495b244eaaf2feb331f4a72f53,
-- data/wowf/1.60.1.71619/quests.enUS.json, SHA256 9dd84094ea7ad4b9d9e1ab779e3b4811ce177de8e8ce80f1652b0bf6a928df9b.
lifecycle.historicalLootProof71619={
 [6]="182:380121:1",
 [11]="782:380027:8",
 [16]="159:380012:1",
 [17]="8047:380140:12",
 [18]="752:381191:12",
 [19]="1260:379944:1",
 [20]="3014:380091:10",
 [22]="723:380107:8",
 [33]="750:380016:8",
 [34]="3631:379967:1",
 [38]="729:380058:3,730:380059:3,731:380060:3,732:380061:3",
 [46]="780:381283:8",
 [47]="773:380018:10",
 [48]="737:380050:1",
 [49]="738:380013:1,739:380014:1,740:380015:1",
 [50]="6037:379949:1",
 [53]="743:380080:1",
 [60]="772:380129:8",
 [63]="7812:381514:1",
 [64]="841:379995:1",
 [77]="8684:380096:10",
 [82]="8587:379952:5",
 [83]="1019:379953:6",
 [86]="769:380127:4",
 [87]="981:380146:1",
 [88]="1006:380912:1",
 [89]="1013:380093:5,2856:380092:5",
 [90]="1015:379981:10",
 [92]="1080:380897:5,1081:380898:5,2296:380896:5",
 [93]="2251:380143:6",
 [98]="3629:380114:1",
 [99]="3218:380029:6",
 [101]="1129:381501:10,1130:381502:5,2378:381503:10",
 [102]="725:380088:8",
 [103]="814:379975:5",
 [104]="3636:381303:1",
 [105]="17114:380083:1",
 [115]="1261:380123:3",
 [117]="1274:380131:5",
 [122]="1221:379997:6",
 [125]="1309:380007:1",
 [126]="3614:379990:1",
 [127]="1467:380037:10",
 [133]="884:380112:7",
 [134]="1349:380144:1",
 [142]="1381:380019:1",
 [150]="1468:380125:8",
 [151]="1528:381110:8",
 [153]="829:380111:15",
 [156]="1598:380959:8",
 [166]="3637:379991:1",
 [167]="1875:381014:1",
 [168]="1894:380036:4",
 [169]="3633:380104:1",
 [174]="4371:381296:1",
 [176]="1931:380006:1",
 [177]="1946:380105:1",
 [179]="750:380100:8",
 [188]="3879:380309:1",
 [189]="1519:380124:15",
 [193]="3876:380078:1",
 [197]="3877:379992:1",
 [202]="3615:380026:1",
 [204]="2633:381028:7,2634:381029:1",
 [205]="2466:380106:4",
 [206]="3616:380259:1",
 [207]="2005:379938:1,2006:379939:1,2007:379940:1,2008:379941:1",
 [208]="3880:379965:1",
 [209]="1524:380022:18",
 [211]="17114:380042:1",
 [212]="2476:380174:1",
 [213]="4106:379996:8",
 [214]="915:380017:10",
 [218]="2004:381341:1",
 [228]="3514:380038:1",
 [249]="3617:380994:1",
 [253]="2382:381043:1",
 [256]="2561:380056:1",
 [267]="2536:381216:8",
 [271]="2713:380326:1",
 [277]="2611:380211:9",
 [278]="2606:380101:1,2607:380102:1,2939:380103:1",
 [279]="3618:380138:1",
 [289]="3619:379937:1",
 [290]="2629:380011:1",
 [296]="3638:380034:1",
 [297]="2636:380382:8",
 [299]="2658:380084:1,2659:380085:1,2660:380086:1,2661:380087:1",
 [304]="3639:380264:1",
 [307]="2640:379974:4",
 [312]="2667:380188:1",
 [313]="2671:380285:8",
 [314]="3627:380248:1",
 [315]="2676:381240:6",
 [317]="769:380195:4,6952:380196:2",
 [335]="2779:380170:1,2784:380171:1",
 [339]="2725:381181:1,2728:381182:1,2730:381183:1,2732:381184:1",
 [340]="2734:380337:1,2735:380338:1,2738:380339:1,2740:380340:1",
 [341]="2742:380068:1,2744:380069:1,2745:380070:1,2748:380071:1",
 [342]="2749:380378:1,2750:380379:1,2751:380380:1",
 [347]="2798:380279:5",
 [348]="2797:380249:1",
 [354]="2828:381473:1,2829:381472:1,2830:381474:1",
 [357]="2833:380173:1",
 [358]="2834:380275:8",
 [367]="2858:380346:5",
 [368]="2859:381005:5",
 [369]="2872:380181:4",
 [374]="2875:380172:10",
 [376]="3264:380345:6,3265:380344:6",
 [377]="3628:380320:1",
 [378]="3640:380362:1",
 [379]="8483:380197:5",
 [381]="3266:380334:12",
 [384]="2886:380295:6",
 [385]="2924:380167:5,2925:380168:6",
 [386]="3630:380166:1",
 [388]="2909:381266:10",
 [391]="2926:380208:1",
 [398]="3635:380308:1",
 [399]="2998:381061:1",
 [404]="2855:380276:7",
 [408]="3082:380400:1",
 [412]="3083:380190:8,3084:380191:8",
 [416]="3110:380385:12",
 [417]="3183:381553:1",
 [418]="3172:380291:3,3173:380292:3,3174:380293:3",
 [422]="3155:380186:1",
 [423]="3156:380183:6,3157:380184:3",
 [424]="3634:380536:1",
 [426]="3162:380288:5,3163:380289:3",
 [429]="3164:380369:3",
 [443]="3236:380437:8",
 [450]="3255:380241:1",
 [451]="3256:380355:6,3257:380356:6,3258:380357:1",
 [459]="3297:380235:8",
 [464]="3337:381179:8",
 [466]="3340:380413:6",
 [470]="3349:380636:1",
 [471]="3348:380205:6",
 [474]="3625:381180:1",
 [479]="3354:380306:8",
 [480]="3515:380347:1",
 [484]="3397:380162:6",
 [488]="3409:380604:3,3411:380605:3,3412:380606:3",
 [489]="3418:381249:3",
 [496]="3476:380599:10,3477:380600:1",
 [500]="2843:380187:9",
 [501]="3496:380622:10",
 [503]="3704:380595:1",
 [509]="3502:380571:6",
 [512]="3505:380694:7",
 [515]="3509:380394:5,3510:380395:5",
 [517]="3517:380438:1",
 [519]="3550:380508:1,3551:380509:1,3552:380510:1",
 [520]="3553:380887:1,3554:380888:1",
 [526]="2702:380631:5",
 [529]="3564:380628:1",
 [530]="3613:381401:1",
 [532]="3657:380564:1",
 [533]="3601:380662:1",
 [535]="3703:380721:1",
 [540]="3658:381243:5,3659:381244:1",
 [543]="3684:380245:1",
 [544]="3688:380532:1,3689:380530:1,3690:380531:1,3691:380529:1",
 [546]="3692:380516:30",
 [547]="3693:380526:1",
 [552]="3708:380523:1",
 [555]="3712:380611:10",
 [556]="3714:380597:10",
 [557]="3715:380565:4",
 [559]="3716:381400:10",
 [565]="2997:380658:1,3720:380661:10",
 [566]="3626:380819:1",
 [571]="3862:381284:1",
 [572]="3863:380458:10",
 [575]="4053:380490:2",
 [576]="3897:380540:1",
 [577]="4104:381085:5",
 [580]="3900:380447:12",
 [582]="1532:380609:20",
 [586]="3909:380750:1",
 [587]="3910:381086:15",
 [591]="3616:380502:1",
 [596]="3915:381597:25",
 [598]="3916:380290:25",
 [600]="3917:381268:10",
 [601]="3923:380412:6",
 [604]="3920:381236:1,3921:381237:1",
 [605]="3918:380217:10",
 [609]="3924:380313:1,3925:380314:1,3926:380315:1",
 [613]="3930:381333:1",
 [617]="4029:381126:10",
 [618]="3935:380471:1",
 [621]="4016:381248:12",
 [627]="4278:380457:4",
 [628]="4105:381231:1",
 [630]="4103:380491:1",
 [639]="4440:380403:1",
 [640]="4450:380869:11",
 [642]="4435:380567:12",
 [643]="4458:380418:1",
 [651]="4483:380408:1,4484:380409:1,4485:380410:1",
 [652]="4469:380489:1",
 [656]="4473:380463:1",
 [658]="4482:380625:1",
 [666]="4492:380638:10",
 [671]="4495:380623:10",
 [672]="4512:381087:10",
 [680]="4551:380493:1",
 [682]="4506:380868:15",
 [684]="4515:380607:1",
 [685]="4516:380222:1,4517:380223:1",
 [689]="4521:380593:5",
 [691]="4503:381169:10,4522:381170:4,5040:381171:1",
 [692]="4518:380663:1,4519:380664:1,4520:380665:1",
 [693]="4525:380470:1",
 [694]="4527:380488:1",
 [696]="4530:380991:1,4531:380992:1,4532:380993:1",
 [698]="6169:381158:8",
 [701]="4513:380541:12",
 [703]="3404:380517:4",
 [704]="4610:380370:4",
 [705]="4611:380219:9",
 [706]="4612:381130:1",
 [709]="4631:380371:1",
 [710]="4626:381324:10",
 [711]="4627:380542:3",
 [712]="4628:380204:5",
 [713]="3829:381264:1",
 [714]="4389:380485:1",
 [715]="929:380859:1",
 [717]="4615:380449:1,4645:380450:1",
 [718]="4629:380494:1",
 [719]="4616:380654:1",
 [722]="4635:380435:1",
 [732]="4640:380417:1",
 [733]="4630:381428:7",
 [735]="4641:380842:1,4644:380843:1,4646:380841:1",
 [736]="4641:380652:1,4644:380653:1,4646:380651:1",
 [743]="4751:380733:8",
 [744]="4752:380827:6,4753:380828:6",
 [747]="4739:381199:7,4740:381200:7",
 [748]="4758:380973:6,4759:380974:4",
 [750]="4742:380809:10",
 [753]="4755:381223:1",
 [756]="4801:380907:6,4802:380908:6",
 [757]="4770:381444:12",
 [759]="4803:380796:8",
 [761]="4769:381115:8",
 [762]="4621:380975:1",
 [765]="4819:380482:1",
 [766]="4804:381163:1,4805:381164:1,4806:381165:1,4807:381166:1",
 [768]="2318:380719:12",
 [769]="2318:380753:4",
 [771]="4808:380780:2,4809:380781:2",
 [776]="4841:381149:1",
 [780]="4848:380629:8,4849:380630:8",
 [782]="4640:380706:1",
 [789]="4862:380649:10",
 [790]="4905:380806:1",
 [791]="4870:381150:8",
 [793]="4615:380736:1,4645:380737:1",
 [794]="4859:381383:1",
 [806]="4869:380972:1",
 [808]="4864:380961:1",
 [815]="4890:381247:3",
 [816]="4891:380707:1",
 [817]="4892:381213:4",
 [818]="4887:380770:4,4888:380771:8",
 [821]="4893:381056:5,4894:381057:5,4895:381058:1",
 [822]="4896:380857:1,4897:380856:1,4898:380855:5",
 [825]="4863:380544:3",
 [826]="4866:380784:1",
 [827]="4871:380845:6",
 [834]="4918:380769:5",
 [843]="5006:380800:1",
 [844]="5087:380805:7",
 [845]="5086:380610:4",
 [848]="5012:380742:4",
 [850]="5022:381010:1",
 [851]="5023:380795:1",
 [852]="5025:380808:1",
 [855]="5030:381045:15",
 [857]="5038:380768:1",
 [858]="5050:380702:1",
 [861]="5203:380970:4",
 [865]="5055:380724:5",
 [867]="5064:380967:8",
 [868]="5058:380744:12",
 [869]="5062:381221:12",
 [872]="5063:380878:1",
 [873]="5104:381312:1",
 [875]="5065:380657:6",
 [879]="5072:380697:1,5073:380696:1,5074:380695:1",
 [880]="5098:380787:8",
 [881]="5100:380925:1",
 [882]="5101:380478:1",
 [888]="5076:380480:1,5077:380481:1",
 [891]="5078:380867:10",
 [893]="5092:380699:1,5093:380698:1,5094:380700:1",
 [895]="5084:380511:1",
 [896]="5097:380720:1",
 [899]="5085:380760:60",
 [901]="5089:380854:1",
 [903]="5096:381269:7",
 [907]="5143:381220:3",
 [908]="16762:380459:1",
 [913]="5164:380786:1",
 [914]="9738:381454:1,9739:381455:1,9740:381456:1,9741:381457:1",
 [916]="5166:380861:10",
 [917]="5167:381429:1",
 [918]="5168:380858:8",
 [919]="5169:380774:12",
 [923]="5170:380940:5",
 [932]="5221:381302:1",
 [937]="5204:381159:6",
 [939]="11674:380933:5",
 [943]="5233:381313:1,5234:381314:1",
 [947]="5271:381214:5",
 [951]="5273:380492:6",
 [955]="5336:380446:8",
 [956]="5338:380434:1",
 [958]="5360:380884:7",
 [959]="5334:380999:1",
 [962]="5339:380704:10",
 [963]="5382:380826:1",
 [964]="14619:381054:15",
 [969]="12334:380928:10",
 [970]="5366:381151:1",
 [971]="5359:380712:1",
 [973]="5533:381095:1",
 [977]="12367:381049:2",
 [978]="12383:380964:10",
 [983]="5385:381048:6",
 [1001]="5412:381212:3",
 [1002]="5413:381218:6",
 [1003]="5414:380986:4",
 [1007]="5424:381030:1",
 [1008]="5490:381111:20",
 [1009]="5445:381255:1",
 [1010]="5437:381031:5",
 [1011]="5440:380648:1",
 [1013]="6283:381306:1",
 [1014]="5442:380886:1",
 [1017]="5537:381292:1",
 [1023]="5463:381301:1",
 [1026]="5464:381094:1",
 [1031]="5461:381112:1",
 [1033]="5493:381309:1",
 [1034]="5494:380889:5",
 [1035]="5508:381097:1",
 [1050]="5536:381122:1",
 [1051]="5538:381217:1",
 [1054]="5544:381009:1",
 [1058]="5582:380918:5,5583:380921:1,5584:380919:5,5585:380920:30",
 [1066]="5620:381198:5",
 [1069]="5570:381044:15",
 [1073]="2455:380690:4",
 [1076]="5669:380885:1",
 [1078]="5675:380811:8",
 [1079]="5718:381211:1",
 [1080]="5717:380924:1",
 [1083]="5659:381069:8",
 [1084]="5664:381547:1",
 [1088]="5686:381559:1",
 [1089]="5689:380726:1,5690:380727:1,5691:380728:1",
 [1093]="5734:381544:1",
 [1096]="5736:381090:1",
 [1101]="5792:381549:1",
 [1102]="5793:380703:1",
 [1104]="5794:380810:6",
 [1105]="5795:381254:9",
 [1107]="5796:381008:10",
 [1108]="5797:380881:10",
 [1109]="5801:380926:1",
 [1110]="5798:381053:30",
 [1113]="5805:381015:20",
 [1116]="5803:380829:10",
 [1126]="17346:381204:1",
 [1131]="5837:381432:1",
 [1134]="5808:380968:12",
 [1135]="5809:381042:10",
 [1136]="5811:380977:1",
 [1138]="12237:381320:6",
 [1139]="5824:381059:1",
 [1142]="5825:381123:1",
 [1143]="5383:381007:1",
 [1148]="5853:381507:3,5854:381506:5,5855:381505:1",
 [1150]="5843:381430:1",
 [1151]="5844:381108:1",
 [1154]="5860:380939:1",
 [1160]="5861:381518:1",
 [1164]="5830:380950:1,5831:380952:1,5832:380951:1",
 [1169]="5840:381120:15,5841:381121:15",
 [1176]="5848:381378:10",
 [1177]="5847:381000:12",
 [1187]="5862:381500:1",
 [1193]="3829:381119:1,15994:381118:1",
 [1197]="5869:381104:1",
 [1199]="5879:381279:10",
 [1200]="5881:380963:1",
 [1202]="5882:381626:1",
 [1204]="5883:381478:8",
 [1205]="5945:381287:1",
 [1206]="5884:381381:40",
 [1221]="5876:381458:6,5880:381459:1,5897:381460:1,6684:381461:1",
 [1244]="5947:381188:1",
 [1258]="5938:381305:12",
 [1261]="5942:381490:1",
 [1275]="5952:381491:8",
 [1318]="18336:381702:1",
 [1322]="5959:381386:6",
 [1360]="8027:381404:1",
 [1364]="6065:381242:1",
 [1365]="6066:381399:1",
 [1366]="6067:381234:15",
 [1369]="6083:381561:3",
 [1370]="6069:381628:6",
 [1383]="6080:381462:5,6081:381463:1,6082:381464:1",
 [1384]="6079:381347:10",
 [1387]="6067:381331:15",
 [1389]="6071:381365:6",
 [1398]="6146:381805:8",
 [1419]="6166:381583:30",
 [1421]="6170:381722:1",
 [1424]="6175:381541:10",
 [1439]="6767:381508:1",
 [1445]="6181:381339:20",
 [1446]="6212:381343:1",
 [1452]="6257:381434:3,6258:381435:3,6259:381436:3",
 [1456]="6245:381688:1",
 [1458]="6246:381797:10,6247:381798:10",
 [1459]="6248:381610:7,6249:381611:3",
 [1466]="6250:381756:10,6251:381757:10,6252:381758:10",
 [1470]="6281:381825:3",
 [1473]="6285:381612:1",
 [1476]="6312:381371:1,6313:381372:1",
 [1481]="6441:381379:1",
 [1482]="6442:381545:1",
 [1485]="6487:381426:6",
 [1486]="6443:381767:20",
 [1491]="6464:381552:6",
 [1501]="6535:381642:1",
 [1503]="6534:381346:1",
 [1516]="6640:381393:2",
 [1519]="6634:381551:2",
 [1525]="5026:381744:1,6652:381745:1",
 [1526]="6655:381494:1",
 [1598]="6785:381001:1",
 [1599]="6753:380366:3",
 [1644]="2589:380427:10",
 [1648]="2589:380538:10",
 [1654]="6895:380824:1,6994:380822:1",
 [1678]="6799:381619:1",
 [1681]="6800:381652:1",
 [1683]="6805:381774:1",
 [1686]="6808:381603:8,6809:381604:1",
 [1688]="6810:381573:1",
 [1701]="6838:381613:50,6839:381614:12,6840:381615:1,6841:381616:1",
 [1705]="6844:381683:20,6845:381684:1",
 [1707]="8483:381697:5",
 [1708]="6848:381617:20",
 [1712]="3357:381705:8,3901:381706:30",
 [1713]="6894:381796:1",
 [1740]="6914:381678:3,6915:381679:1",
 [1784]="6847:381623:1",
 [1799]="7291:381418:1",
 [1802]="6931:381694:1,6997:381695:1",
 [1805]="6930:381470:3",
 [1821]="7566:380227:1,7567:380224:1,7568:380225:1,7569:380226:1",
 [1824]="7119:381725:5",
 [1838]="6841:381701:1,7126:381698:15,7127:381699:10",
 [1842]="7128:382046:7",
 [1844]="6840:381860:1",
 [1880]="7226:381924:1",
 [1882]="7227:381946:1",
 [1899]="7294:381919:1",
 [1920]="7247:381961:1,7292:381960:3,7308:381962:1",
 [1921]="2589:381769:10,7249:381770:6",
 [1938]="7266:381636:1",
 [1940]="7267:381916:8",
 [1945]="7270:382067:12",
 [1948]="1529:381681:1,7272:381682:1",
 [1954]="7291:381779:1",
 [1956]="8053:381599:1",
 [1960]="7247:382048:1,7292:382047:3,7308:382049:1",
 [1961]="2589:381746:10,7293:381747:6",
 [1963]="7209:381925:1",
 [1998]="7306:381990:1",
 [2098]="7498:381893:1,7499:381894:1,7500:381895:1",
 [2178]="5469:382002:5",
 [2199]="2842:381620:5",
 [2201]="7669:381790:1,7670:381791:1,7671:381792:1",
 [2202]="8047:381608:12",
 [2204]="7672:381621:1",
 [2206]="7675:381726:1",
 [2258]="7846:381831:10,7847:381830:5,7848:381832:5",
 [2282]="7871:381847:1",
 [2339]="7669:382022:1,7670:382023:1,7671:382024:1,7672:382025:1",
 [2342]="8026:381865:1",
 [2359]="7908:381889:1,7923:381890:1",
 [2381]="7968:381826:1",
 [2418]="8009:382055:8,8052:382056:8",
 [2438]="8048:381976:1",
 [2478]="8073:381944:1,8074:381942:1",
 [2499]="8136:381921:1",
 [2500]="7846:381646:10,7847:381645:5,7848:381647:5",
 [2518]="8344:382027:1",
 [2541]="8363:381586:1",
 [2581]="8391:380474:3,8392:380475:2,8393:380476:1",
 [2582]="8391:380601:3,8392:380602:2,8393:380603:1",
 [2583]="8392:380801:3,8393:380802:2,8394:380803:1",
 [2584]="8392:380730:3,8393:380731:2,8394:380732:1",
 [2585]="8392:381018:1,8393:381016:3,8396:381017:2",
 [2586]="8392:380230:1,8393:380228:3,8396:380229:2",
 [2601]="8394:380349:10,8396:380350:2",
 [2603]="8391:380556:2,8396:380555:10",
 [2605]="8428:380348:1",
 [2609]="4371:380267:1,8431:380268:1",
 [2623]="8463:382026:1",
 [2641]="8526:381954:1",
 [2741]="8564:381060:1",
 [2746]="4306:381799:3,8683:381800:2",
 [2762]="6037:381878:5",
 [2763]="3864:381625:4",
 [2768]="8548:381618:1",
 [2770]="8707:381708:1",
 [2781]="8723:381930:1",
 [2821]="8973:382163:10",
 [2822]="8973:382119:10",
 [2841]="9153:381898:1,9299:381899:1",
 [2845]="9189:381979:1",
 [2846]="9234:381891:1",
 [2847]="4304:381922:10",
 [2848]="8153:382251:1",
 [2849]="8153:382040:1",
 [2850]="8153:381952:1",
 [2851]="8153:382174:2",
 [2854]="4304:381936:10",
 [2855]="8153:382064:1",
 [2856]="8153:381872:1",
 [2857]="8153:382316:1",
 [2858]="8153:382395:2",
 [2859]="8153:381935:2",
 [2862]="9237:382057:10",
 [2865]="9238:382371:5",
 [2870]="9248:382206:1",
 [2873]="9244:382285:1",
 [2875]="9246:382295:1",
 [2880]="9259:382218:5",
 [2882]="9275:382210:1",
 [2922]="9277:381932:1",
 [2924]="9278:382215:12",
 [2928]="9309:381923:24",
 [2934]="9322:382089:1",
 [2937]="9324:382148:1",
 [2948]="1206:382320:1,2842:382319:1",
 [2951]="9308:382105:1",
 [2953]="9308:382106:1",
 [2974]="9460:382225:20",
 [2979]="9371:382226:1",
 [2987]="9463:382175:12",
 [2991]="9471:382166:1",
 [3042]="9523:382123:20",
 [3062]="9528:381981:1",
 [3128]="9589:382281:6,9590:382280:2,9591:382282:20,9592:382283:40",
 [3161]="8443:382197:30",
 [3281]="5061:382340:1",
 [3341]="10420:382762:1",
 [3372]="10442:382354:1",
 [3375]="1708:382843:1,3827:382841:1,3857:382842:1",
 [3376]="10459:382566:1",
 [3378]="10458:382304:1",
 [3385]="10467:379973:1",
 [3443]="10551:382664:8",
 [3444]="10556:382202:1",
 [3449]="10563:382494:1,10564:382495:1,10565:382496:1,10566:382497:1",
 [3452]="10552:382134:1",
 [3501]="10593:382478:1",
 [3510]="10598:382538:1,10599:382537:1,10600:382539:1",
 [3517]="10538:382150:1,10539:382151:1,10540:382152:1,10541:382153:1",
 [3521]="10639:382368:7,10640:382370:1,10641:382369:4",
 [3524]="12242:382392:1",
 [3527]="10660:382458:1,10661:382459:1",
 [3566]="10446:382447:1,10447:382446:1",
 [3601]="10715:382704:1,10717:382703:1,10718:382706:1,10722:382705:1",
 [3627]="10753:382790:1,10754:382791:1,10755:382789:1",
 [3628]="10759:382859:1",
 [3661]="10819:382331:15",
 [3741]="10958:380364:1",
 [3761]="11018:380578:20",
 [3764]="11018:380640:20",
 [3783]="12366:380368:10",
 [3802]="10999:382146:1",
 [3822]="11058:381499:1",
 [3824]="11080:381593:1",
 [3881]="11112:382970:1,11113:382969:1",
 [3882]="11114:382923:8",
 [3902]="11127:383276:6",
 [3907]="11126:383197:1",
 [3922]="11143:383051:15",
 [4021]="11227:383087:1",
 [4022]="10575:382108:1",
 [4023]="10575:382220:1",
 [4061]="11266:383275:10",
 [4063]="11268:383356:1,11269:383357:10",
 [4083]="3577:381039:20,6037:381040:10,7910:381038:2",
 [4084]="11172:380772:11,11173:380773:1",
 [4101]="11503:380779:15",
 [4102]="11503:381325:15",
 [4123]="11309:383232:1",
 [4126]="11312:382774:1",
 [4134]="11312:383315:1",
 [4136]="11313:383507:1",
 [4143]="11318:383241:5",
 [4144]="11315:383382:3",
 [4146]="11318:383374:5",
 [4148]="11315:383195:1",
 [4161]="5465:382372:7",
 [4201]="8846:383264:4,11405:383265:10",
 [4244]="10561:383640:1",
 [4282]="11464:383461:1,11465:383462:1",
 [4283]="11467:383607:50",
 [4284]="11185:383624:7,11186:383622:7,11188:383623:7",
 [4286]="11468:383610:20",
 [4289]="11478:383253:2,11479:383254:2,11480:383255:2",
 [4290]="11504:383350:1",
 [4292]="11510:383244:1",
 [4297]="11472:383236:5",
 [4300]="11477:383392:8",
 [4301]="11476:383316:1",
 [4381]="11185:383632:10,11188:383631:10",
 [4402]="11583:383296:10",
 [4449]="4306:382716:15",
 [4450]="11723:382103:1,11724:382102:1,11725:382101:20,11727:382100:1",
 [4496]="11018:382787:5,11837:382786:1",
 [4502]="11829:382587:9",
 [4503]="11830:382683:8,11831:382684:8",
 [4504]="11834:383126:12",
 [4507]="11835:383159:1",
 [4601]="9308:383242:1",
 [4602]="9308:383212:1",
 [4603]="9308:383213:1",
 [4604]="9308:382960:1",
 [4642]="12291:383413:1",
 [4681]="12289:382968:1",
 [4726]="12283:383361:8",
 [4742]="12219:383552:1,12335:383550:1,12336:383549:1,12337:383551:1",
 [4743]="12324:383672:1",
 [4764]="12352:380376:1",
 [4767]="12356:383544:10",
 [4768]="12358:383437:1",
 [4781]="3577:383602:1",
 [4783]="6989:383270:10,6990:383271:1",
 [4784]="6991:383370:2",
 [4787]="12402:383439:1",
 [4788]="12740:383297:1,12741:383298:1",
 [4809]="12444:382761:8",
 [4821]="12467:383567:1",
 [4862]="12530:383218:15",
 [4864]="12524:382893:1,12525:382892:1",
 [4867]="12712:383366:1",
 [4903]="12562:383259:1",
 [4970]="12622:382336:5,12623:382337:5",
 [4972]="12638:382585:5",
 [4973]="12638:382577:5",
 [4974]="12630:382162:1",
 [4982]="12345:382588:1",
 [5001]="12345:382556:1",
 [5052]="5075:382750:1",
 [5060]="12739:382763:1",
 [5065]="12411:382707:1,12412:382708:1",
 [5086]="12822:382929:3",
 [5087]="12829:382962:1",
 [5122]="12845:382878:1",
 [5124]="7078:382418:2,7910:382419:4,12812:382416:1",
 [5127]="12806:382241:1",
 [5141]="8165:382224:10",
 [5144]="7075:382114:2,7077:382112:2,7079:382113:2,7081:382115:2",
 [5145]="8165:381607:10",
 [5147]="12884:382278:1",
 [5150]="11315:382208:15",
 [5151]="12946:382530:1",
 [5154]="12900:381750:1",
 [5166]="12607:382743:10,12735:382745:10,12871:382742:1,12938:382744:10",
 [5167]="12607:382615:10,12753:382617:5,12871:382614:1,12938:382616:10",
 [5168]="12954:382657:1,12955:382658:1",
 [5181]="12956:382822:1,12957:382823:1",
 [5212]="13174:382779:20",
 [5214]="13172:382378:1",
 [5216]="13194:382376:1",
 [5219]="13195:382610:1",
 [5222]="13197:382767:1",
 [5225]="13196:382633:1",
 [5229]="13194:382624:1",
 [5231]="13195:382686:1",
 [5233]="13197:382579:1",
 [5235]="13196:382490:1",
 [5242]="13207:383209:1",
 [5245]="12896:383388:1,12897:383389:1,12898:383390:1,12899:383391:1",
 [5246]="13313:383038:1",
 [5263]="13251:383277:1",
 [5305]="13351:382216:1",
 [5306]="13352:381929:1",
 [5307]="13350:381879:1",
 [5341]="13448:381669:1,13450:381670:1,13451:381671:1,13471:381668:1",
 [5342]="13469:381380:1",
 [5343]="13448:383341:1,13450:383342:1,13451:383343:1,13471:383340:1",
 [5344]="13470:381662:1",
 [5381]="13542:383299:1",
 [5421]="13545:383267:5",
 [5461]="13585:381650:1",
 [5466]="13626:381440:1",
 [5481]="12737:381582:3",
 [5482]="13702:381387:10",
 [5501]="13703:381376:10",
 [5515]="13725:381594:1",
 [5518]="14048:381690:4,18240:381693:1",
 [5525]="18250:381654:1",
 [5527]="22201:382973:1",
 [5534]="13815:382908:1",
 [5537]="14619:382734:15",
 [5541]="13850:382659:1",
 [5544]="13853:383219:15",
 [5545]="13872:383405:8",
 [5725]="14395:383842:1,14396:383843:1",
 [5726]="14544:383869:1",
 [5741]="15750:382814:1",
 [5761]="14540:383681:1",
 [5781]="14613:383705:1",
 [5803]="14610:383701:1",
 [5804]="14610:383483:1",
 [5845]="14625:383615:1",
 [5848]="14679:383488:1",
 [5893]="17542:383214:10",
 [5901]="15043:382895:100",
 [5903]="15043:383057:100",
 [6021]="15785:381567:1",
 [6024]="15767:381674:1",
 [6027]="15803:383451:1",
 [6031]="14047:383749:30",
 [6128]="15852:383679:5",
 [6133]="15847:381853:1",
 [6134]="15849:382287:8",
 [6135]="15850:383449:1",
 [6142]="15924:381907:10",
 [6145]="15868:383700:1",
 [6161]="15878:383684:1,15881:383685:1",
 [6162]="15879:383463:1",
 [6163]="15880:383861:1",
 [6164]="15884:383596:1",
 [6185]="16001:383589:1,16002:383590:1,16003:383588:1",
 [6284]="16192:383862:1",
 [6301]="16205:383687:10",
 [6393]="16312:382697:10",
 [6394]="16332:383764:1",
 [6441]="5481:382543:16",
 [6442]="5490:382963:20",
 [6462]="16602:383609:8",
 [6502]="16663:383849:1",
 [6521]="17009:383467:1",
 [6561]="5881:383222:1",
 [6563]="16784:382201:20",
 [6569]="16786:382488:20",
 [6571]="16743:382576:1,16744:382575:1,16745:382574:1",
 [6582]="16869:382560:1",
 [6583]="16870:382353:1",
 [6584]="16871:382437:1",
 [6585]="16872:383082:1",
 [6602]="16663:382571:1",
 [6621]="16976:382592:1",
 [6921]="16762:383873:1",
 [6962]="1179:382776:1",
 [6985]="17522:382891:10",
 [7003]="18956:383268:15",
 [7025]="1179:383930:1",
 [7028]="17684:383740:25",
 [7044]="17702:383744:1,17703:383743:1",
 [7068]="17756:384055:10",
 [7070]="17756:384275:10",
 [7161]="17850:384045:1",
 [7162]="17849:384178:1",
 [7201]="11129:383799:10",
 [7223]="17422:384130:20",
 [7224]="17422:384035:20",
 [7321]="3712:383779:10",
 [7441]="18261:383750:1",
 [7463]="18299:381297:1",
 [7483]="12938:382196:2,18332:382193:1,18335:382194:1",
 [7484]="12753:383042:2,18333:383039:1,18335:383040:1",
 [7485]="12735:383694:1,18334:383691:1,18335:383692:1",
 [7488]="18426:383521:1",
 [7489]="18426:383539:1",
 [7563]="18590:383446:30",
 [7581]="18603:383713:15",
 [7582]="18604:383561:5",
 [7583]="18605:384114:1",
 [7602]="18622:383557:1,18623:383558:1,18624:383556:1",
 [7603]="18625:383611:1",
 [7604]="17203:380498:1",
 [7624]="18719:383531:1",
 [7627]="11370:383721:25",
 [7628]="15416:384097:35",
 [7642]="8836:383924:10,13180:383923:5,14047:383925:40",
 [7646]="12800:383729:1,18335:383730:1",
 [7647]="18792:383858:1",
 [7667]="12800:384040:1,18335:384041:1",
 [7701]="18946:383910:1",
 [7703]="18336:383662:1",
 [7721]="18958:384151:10",
 [7722]="18922:383951:1",
 [7726]="18958:383813:6",
 [7728]="18959:384090:1,18960:384091:1",
 [7730]="18961:383939:20",
 [7731]="18962:383975:1",
 [7733]="18947:384072:10",
 [7734]="18947:384157:10",
 [7791]="2592:384071:60",
 [7792]="2592:383879:60",
 [7793]="4306:381168:60",
 [7794]="4338:384137:60",
 [7795]="14047:381659:60",
 [7798]="4306:382946:60",
 [7799]="4338:383109:60",
 [7800]="14047:384203:60",
 [7802]="2592:383806:60",
 [7803]="4306:383510:60",
 [7804]="4338:380879:60",
 [7805]="14047:380807:60",
 [7807]="2592:384039:60",
 [7808]="4306:384241:60",
 [7809]="4338:383916:60",
 [7811]="14047:384676:60",
 [7813]="2592:383981:60",
 [7814]="4306:383867:60",
 [7816]="19023:384271:1",
 [7817]="4338:384325:60",
 [7818]="14047:384316:60",
 [7820]="2592:384262:60",
 [7821]="4306:384226:60",
 [7822]="4338:383956:60",
 [7823]="14047:384147:60",
 [7826]="2592:384422:60",
 [7827]="4306:384098:60",
 [7830]="19025:384075:1",
 [7831]="4338:384281:60",
 [7833]="2592:384081:60",
 [7834]="4306:384036:60",
 [7835]="4338:384082:60",
 [7836]="14047:383915:60",
 [7839]="19033:384324:1",
 [7840]="19034:384159:1",
 [7842]="4589:383969:10",
 [7846]="19064:384010:1",
 [7849]="19069:383844:1,19070:383845:1",
 [7850]="19071:383874:10",
 [8153]="20017:383636:2",
 [8231]="20087:382167:6",
 [8232]="20019:382147:1",
 [8234]="19775:382373:1",
 [8236]="20022:382805:1",
 [8249]="16885:381719:5",
 [8251]="20028:384526:10",
 [8252]="20029:384714:6",
 [8253]="20085:384062:1",
 [8255]="20027:384154:4",
 [8257]="20025:384022:1",
 [8258]="18880:384008:1",
 [8277]="20373:382581:8,20376:382582:8",
 [8278]="20374:382563:3,20375:382562:3,20377:382564:3",
 [8279]="20394:382074:1,20395:382075:1,20396:382076:1",
 [8282]="20379:382709:1",
 [8283]="20385:383043:1",
 [8284]="20378:382959:8",
 [8315]="20465:383959:1",
 [8318]="20404:381817:10",
 [8321]="20466:381427:1",
 [8323]="20404:381880:10",
 [8332]="20513:382007:3",
 [8365]="20519:383948:20",
 [8410]="7067:384287:1,7068:384286:1,7069:384285:1,7070:384288:1",
 [8411]="7067:382619:1,7068:382620:1,7069:382618:1,7070:382621:1",
 [8412]="20610:380549:8,20611:380550:8",
 [8413]="20606:380512:2,20607:380513:2,20608:380514:2",
 [8420]="14256:380464:1",
 [8421]="20613:380553:10,20614:380554:4",
 [8422]="20606:382853:2,20607:382854:2,20608:382855:2",
 [8425]="20606:382831:2,20607:382832:2,20608:382833:2",
 [8481]="21145:381713:1",
 [8509]="8836:382217:20",
 [8511]="2318:383699:10",
 [8513]="2319:383447:10",
 [8528]="6887:382271:20",
 [8551]="3932:384811:1",
 [8554]="3935:384310:1",
 [8579]="21229:382520:1",
 [8580]="4625:382558:20",
 [8582]="8831:383769:20",
 [8590]="4304:384027:10",
 [8613]="6887:384355:20",
 [8746]="21211:384765:1",
 [8762]="21211:381590:1",
 [8869]="13351:385106:1",
 [8905]="16714:381496:1,21928:381495:15",
 [8906]="16681:381468:1,21928:381467:15",
 [8907]="16683:382184:1,21928:382183:15",
 [8908]="16722:382297:1,21928:382296:15",
 [8909]="16697:382801:1,21928:382800:15",
 [8910]="16710:381914:1,21928:381913:15",
 [8911]="16703:382313:1,21928:382312:15",
 [8912]="16735:382309:1,21928:382308:15",
 [8913]="16714:382426:1,22381:382425:15",
 [8914]="16681:382678:1,22381:382677:15",
 [8916]="16697:382493:1,22381:382492:15",
 [8918]="16671:382663:1,22381:382662:15",
 [8919]="16703:383332:1,22381:383331:15",
 [8920]="16735:383395:1,22381:383394:15",
 [8921]="22338:383379:25",
 [8924]="21935:383824:12,21936:383823:12,21937:383822:12",
 [8925]="21938:383880:1",
 [8926]="16716:383863:1,16717:383864:1",
 [8927]="16716:383706:1,16717:383707:1",
 [8931]="16680:384194:1",
 [8933]="16723:383688:1",
 [8934]="16696:383653:1",
 [8935]="16713:384172:1",
 [8936]="16702:383770:1,16705:383771:1",
 [8937]="16736:384455:1",
 [8938]="16680:384144:1",
 [8939]="16684:384329:1,16685:384328:1",
 [8941]="16713:384244:1",
 [8942]="16673:384085:1",
 [8943]="16702:384116:1,16705:384117:1",
 [8944]="16736:384762:1",
 [8949]="21982:381816:25",
 [8950]="20520:382012:4,22224:382011:1",
 [8961]="21987:384642:1,21988:384643:1",
 [8962]="22226:380875:1",
 [8963]="22227:384985:1",
 [8964]="22228:384930:1",
 [8965]="22229:385116:1",
 [8966]="21984:384920:1",
 [8967]="21984:384699:1",
 [8968]="21984:384406:1",
 [8969]="21984:385060:1",
 [8970]="22094:384689:20",
 [8985]="22227:384594:1",
 [8986]="22226:384314:1",
 [8988]="22229:379969:1",
 [8994]="22138:385078:40",
 [9015]="22047:381117:1",
 [9023]="22216:383937:1,22217:383938:1",
 [9052]="22434:384449:8,22435:384448:8",
 [9053]="22444:384888:1",
 [9121]="12363:382514:5,12811:382516:1",
 [9122]="12363:382872:2",
 [9124]="22525:382871:30",
 [9128]="22527:382589:30",
 [9131]="22528:383528:30",
 [9136]="22529:383564:30",
 [9153]="22484:383273:10",
 [9260]="22892:384499:3",
 [9261]="22892:384063:3",
 [9262]="22892:384356:3",
 [9263]="22892:384593:3",
 [9264]="22892:384908:3",
 [9265]="22892:384411:3",
 [9362]="23250:384925:1",
 [78823]="211269:477006:1",
 [79095]="208185:445449:1",
 [79096]="210177:445450:1",
 [79360]="274463:472435:1",
 [82656]="8153:450168:1",
 [82657]="8153:450171:1",
 [86576]="277936:475779:15",
 [86577]="277958:475820:8,277959:475821:10",
 [87288]="280087:477074:6",
 [90865]="273322:472683:8",
 [91743]="247839:463359:8",
 [91751]="247877:463372:7",
 [91755]="247892:463378:12",
 [91775]="248001:463426:6",
 [91920]="730:463689:3",
 [92017]="274287:463947:5",
 [92110]="730:464216:3",
 [92421]="268580:473553:25",
 [92458]="251961:464809:1",
 [92473]="251918:464786:6",
 [92551]="252760:465048:10",
 [92553]="5469:465052:8,6889:465053:3",
 [92609]="253341:465205:9",
 [92684]="253597:465409:7",
 [92685]="253596:465408:7",
 [92706]="253710:465433:1",
 [92741]="254378:465531:8",
 [92744]="254548:465710:7",
 [92811]="254432:465571:5",
 [92812]="254432:465574:5",
 [92909]="255010:465795:5",
 [92960]="271220:471580:6",
 [93224]="254432:466320:5",
 [93225]="254432:466323:5",
 [93317]="257941:466417:6",
 [93319]="257945:466421:10",
 [93406]="258323:466500:4",
 [93736]="262357:467317:10",
 [93788]="263972:467479:10",
 [93827]="263028:467538:16",
 [94213]="3385:468134:1",
 [94262]="3827:468236:1",
 [94486]="265140:468817:20",
 [94487]="265141:468818:10",
 [94535]="265358:468853:40",
 [94680]="265745:469086:3",
 [94734]="265806:469096:12",
 [94829]="266148:476247:5",
 [94842]="266157:469226:4,267266:469578:8",
 [94858]="266252:469540:1",
 [94881]="266425:469295:25",
 [94925]="266888:469337:8",
 [94961]="267073:469455:20",
 [94975]="267091:469490:15",
 [95065]="6530:474594:3",
 [95121]="268344:469859:12,268345:469860:6",
 [95162]="769:470094:10",
 [95212]="267414:470156:6",
 [95214]="267415:470162:16",
 [95216]="275443:474185:1",
 [95261]="268632:470197:15",
 [95288]="268796:470232:8",
 [95317]="274396:473176:12",
 [95494]="269715:470742:6",
 [95773]="270305:471244:10",
 [95774]="277277:475545:4",
 [95788]="270343:471385:5",
 [95789]="270333:471326:10",
 [95818]="3821:471444:5,4234:471443:15",
 [95821]="3821:471458:5,4234:471456:30",
 [95913]="271432:471660:3",
 [95984]="271778:471752:1",
 [96063]="272004:471899:8",
 [96081]="4338:472118:20",
 [96104]="271778:472307:1",
 [96107]="271793:472319:6",
 [96108]="271776:472324:4",
 [96109]="266888:472325:6",
 [96260]="273181:472632:3",
 [96264]="274463:473215:1",
 [96875]="275720:474490:5",
 [96898]="275851:474508:12",
 [96984]="251961:474656:1",
 [96988]="275997:474659:6",
 [97003]="276070:474697:1",
 [97005]="276070:474706:1",
 [97009]="276100:474726:12",
 [97282]="277665:475722:5",
 [97291]="281300:475748:1",
 [97539]="278225:476080:12",
 [97558]="278242:476113:8,278243:476114:6,278244:476115:3",
 [98072]="279385:476845:8",
 [98245]="280103:477104:10",
 [98298]="280375:477305:6",
 [98407]="280911:477582:5",
 [99050]="159:479312:1",
 [99051]="286008:479287:9",
 [99130]="286215:479454:6",
 [99152]="286259:479469:6",
 [99191]="2592:479591:60",
 [99192]="4306:479592:60",
 [99193]="4338:479594:60",
 [99196]="2592:479599:60",
 [99197]="4306:479600:60",
 [99198]="4338:479601:60",
}


-- Display-only historical evidence. This does not extend the creature
-- source, click, tooltip/target, or route eligibility of any old build.
function lifecycle.historicalLootIdentity71619(qid,item,o)
    if not id(qid) or not id(item) or not Q or Q~=C_QuestLog
        or not is(o,"table") or not AT.db or AT.db.rankQuestDropRates==false then return end
    local owner,settings=AT.char,AT.db
    local readers={}
    for _,key in ipairs({"GetTitleForQuestID","IsOnQuest","IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted",
        "ReadyForTurnIn","IsComplete","GetLogIndexForQuestID","GetInfo","GetQuestObjectives"}) do
        readers[key]=Q[key]
    end
    local buildReader,groupReader=GetBuildInfo,IsInGroup
    local packed=lifecycle.historicalLootProof71619[qid]
    if not packed then return end
    local record,need
    for i,r,n in packed:gmatch("(%d+):(%d+):(%d+)") do
        if tonumber(i)==item then record,need=tonumber(r),tonumber(n);break end
    end
    if not record then return end
    local version,raw=call(buildReader)
    if not is(version,"string") or version~="1.60.1" or not (is(raw,"number") or is(raw,"string")) or tonumber(raw)~=71619 then return end
    local group=call(groupReader)
    if not is(group,"boolean") then return end

    local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local title=d and d[9]
    -- Both 71619 readers can explicitly return nil. A failed call, an
    -- empty return list or an inaccessible value is never such a receipt.
    local function nullable(ok,...)
        if ok and select("#",...)==1 then
            local value=...
            if not ordinary(value) then return end
            if canaccessvalue then
                local read,allowed=pcall(canaccessvalue,value)
                if not read or not is(allowed,"boolean") or not allowed then return end
            end
            return true,value
        end
    end
    local titleRead,nativeTitle=nullable(pcall(readers.GetTitleForQuestID,qid))
    if not titleRead or not is(title,"string") or title=="" or nativeTitle~=nil and nativeTitle~=title then return end
    local function logMatch(required)
        local indexRead,index=pcall(readers.GetLogIndexForQuestID,qid)
        if not indexRead or not ordinary(index) then return end
        -- A collapsed header may have no index. In that case the
        -- dedicated title reader must have identified the quest.
        if index==nil then return not required end
        if not id(index) then return end
        local info=call(readers.GetInfo,index)
        if field(info,"questID")~=qid or field(info,"title")~=title then return end
        for _,key in ipairs({"isHeader","isTask","isBounty","isAutoComplete","isHidden"}) do
            local v=info[key]
            if not ordinary(v) or v~=nil and v~=false then return end
        end
        return true
    end
    local function statuses()
        local held=call(readers.IsOnQuest,qid)
        if not is(held,"boolean") or not held then return end
        for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted"}) do
            local state=call(readers[key],qid)
            if not is(state,"boolean") or state then return end
        end
        local ok,ready=nullable(pcall(readers.ReadyForTurnIn,qid))
        if not ok or ready~=nil and ready~=false then return end
        if ready==nil or nativeTitle==nil then
            local read,complete=nullable(pcall(readers.IsComplete,qid))
            if not read or complete~=false then return end
        end
        return true
    end
    if not statuses() or not logMatch(nativeTitle==nil) then return end

    local containers=AT.NQTDB and AT.NQTDB.ContainerOnlyQuestItems
    local origin=AT.ForeverQuestItemOrigins and AT.ForeverQuestItemOrigins[item]
    if containers and containers[qid] and containers[qid][item]
        or origin and origin[qid]==2 or call(AT.GetQuestCaptureCombatSources,qid,item) then return end
    local locale=call(GetLocale)
    local english=is(locale,"string") and (locale=="enUS" or locale=="enGB")
    local itemReader=C_Item and C_Item.GetItemNameByID
    local itemNames={}
    local function knownName(i)
        if itemNames[i]~=nil then return itemNames[i] or nil end
        local ok,name=pcall(itemReader,i)
        if not ok or not ordinary(name) or name~=nil and not is(name,"string") then itemNames[i]=false;return end
        if not name or name=="" then
            name=english and ((AT.ForeverQuestItemNames and AT.ForeverQuestItemNames[i])
                or (AT.NQTDB and AT.NQTDB.CurrentColdQuestItemNames and AT.NQTDB.CurrentColdQuestItemNames[i]))
        end
        itemNames[i]=dropName(name) or false
        return itemNames[i] or nil
    end
    local function match(row)
        if not is(row,"table") or field(row,"type")~="item" or field(row,"finished")~=false then return end
        local label=field(row,"text")
        if not is(label,"string") or #label>240 then return end
        local caption=dropName(label)
        if not caption or caption=="" then return end
        local cap,r,n,have=lifecycle.vendorObjectiveProof(qid,row,item,caption)
        if not cap or r and r~=record or n~=need then return end
        -- The documented current client often omits optional IDs. A
        -- matching item name, native hyperlink or attested objective
        -- caption may prove identity; a count alone never does.
        local exact=r==record
        for _,key in ipairs(lifecycle.overflowItemIDs) do
            if field(row,key)==item then exact=true end
        end
        for linked in label:gmatch("|Hitem:(%d+)") do if tonumber(linked)==item then exact=true end end
        if not exact then
            local explicit=english and coldCollectionCaptions[qid] and coldCollectionCaptions[qid][caption]
            if explicit and explicit[1]==record and explicit[2]==item and explicit[3]==need then exact=true end
            if not exact and knownName(item)==caption then
                -- A same-display-name sibling cannot borrow this evidence.
                -- The exact catalog lists its identity even if the native
                -- optional item IDs are absent or that sibling is fulfilled.
                for _,other in ipairs(d[10] or {}) do
                    if other[1]==2 and other[2]~=item then
                        local otherName=knownName(other[2])
                        if not otherName or otherName==caption then return end
                    end
                end
                exact=true
            end
        end
        if exact then return cap,have end
    end
    local caption,have=match(o)
    if not caption then return end
    local list=call(readers.GetQuestObjectives,qid)
    if not is(list,"table") or #list>32 then return end
    local matches=0
    for _,live in ipairs(list) do
        if not is(live,"table") or not ordinary(live.type) or not ordinary(live.finished) then return end
        local c,h=match(live)
        if c then
            if c~=caption or h~=have then return end
            matches=matches+1
        end
    end
    local function sameProviders()
        if Q~=C_QuestLog or AT.char~=owner or AT.db~=settings
            or settings.rankQuestDropRates==false or GetBuildInfo~=buildReader or IsInGroup~=groupReader
            or (C_Item and C_Item.GetItemNameByID)~=itemReader then return end
        for key,fn in pairs(readers) do if Q[key]~=fn then return end end
        return true
    end
    local function current()
        if not sameProviders() then return end
        local currentGroup=call(groupReader)
        if not is(currentGroup,"boolean") or currentGroup~=group or not statuses() then return end
        if nativeTitle==nil then
            local ok,now=nullable(pcall(readers.GetTitleForQuestID,qid))
            if not ok or now~=nil and now~=title or not logMatch(true) then return end
        end
        return sameProviders()
    end
    if matches~=1 or not current() then return end
    return {record=record,count=need,mode=group and 1 or 0,valid=current}
end

function lifecycle.historicalOpenedLoot71619(qid,item,current)
    local best
    for _,pack in ipairs({AT.ForeverPublishedLootEvidence or {},AT.ForeverHistoryLootEvidence or {},
        AT.ForeverCurrentOpenedLootEvidence or {}}) do
        local q=pack[qid]
        local e=q and q[item]
        if e and e.record==current.record and e.count==current.count then
            for _,r in ipairs(e[current.mode] or {}) do
                if id(r[1]) and id(r[2]) and id(r[3]) and id(r[4]) and id(r[5])
                    and r[5]<=71619 and (r[6]==0 or r[6]==1) and
                    (not best or r[6]>best[6] or r[6]==best[6] and
                    (r[5]>best[5] or r[5]==best[5] and (r[3]>best[3] or r[3]==best[3] and r[1]<best[1]))) then
                    best=r
                end
            end
        end
    end
    return best
end

-- Keep these checks in the visible fallback only. The legacy numerical
-- helper remains unchanged for callers that consume its percentage strings.
function lifecycle.describeRankQuestFallbackEvidence(qid,item,o,old,rows,kind,basis,source,current)
    local observed=AT.RankQuestFallbackLootProof[qid]
    if not observed or not is(o,"table") or field(o,"type")~="item" or field(o,"finished")~=false then return end
    local wantRecord,wantCount,firstBuild
    for id,record,count,build in observed:gmatch("(%d+):(%d+):(%d+):(%d+)") do
        if tonumber(id)==item then
            wantRecord,wantCount,firstBuild=tonumber(record),tonumber(count),tonumber(build)
            break
        end
    end
    if not wantRecord then return end
    local build
    if current then
        if current.record~=wantRecord or current.count~=wantCount then return end
        build=71619
    else
        if call(Q and Q.IsOnQuest,qid)~=true
            or call(Q and Q.IsFailed,qid)==true or call(Q and Q.IsQuestDisabledForSession,qid)==true
            or call(Q and Q.IsQuestFlaggedCompleted,qid)==true or call(Q and Q.ReadyForTurnIn,qid)==true then return end
        local version,raw=call(GetBuildInfo)
        build=(is(raw,"string") or is(raw,"number")) and tonumber(raw)
        if not is(version,"string") or version~="1.60.1" or (build~=71139 and build~=71309 and build~=71346) or build<firstBuild then return end
    end
    local fields={"objectiveID","objectiveId","itemID","itemId","objectID","objectId","numRequired"}
    for i,k in ipairs(fields) do
        local expected=i<=2 and wantRecord or i<=6 and item or wantCount
        local v=o[k]
        if not ordinary(v) or v~=nil and v~=expected then return end
    end
    local text,needed=field(o,"text"),field(o,"numRequired")
    if is(text,"string") then
        local rawNeed=text:match("%d+%s*/%s*(%d+)")
        local textNeed=rawNeed and tonumber(rawNeed)
        if textNeed then
            if textNeed~=wantCount then return end
            needed=needed or textNeed
        end
    end
    if needed~=wantCount then return end
    local party
    if current then party=current.mode
    else
        local grouped=call(IsInGroup)
        if not is(grouped,"boolean") then return end
        party=grouped and 1 or 0
    end
    local function selectSample(input,mode,schema,onlyComparison)
        local best
        for _,r in ipairs(input or {}) do
            local npc,slots,windows,b,users
            if schema=="corrected-solo" then npc,slots,windows,b,users=r[1],r[3],r[4],r[7],r[6]
            elseif schema=="legacy-corpse" then npc,slots,windows,b=r[1],r[2],r[3],r[6]
            elseif schema=="early" then npc,slots,windows,b,users=r[2],r[3],r[4],r[6],r[5]
            else npc,slots,windows,b,users=r[1],r[2],r[3],r[5],r[4] end
            if id(npc) and id(slots) and id(windows) and id(b) and b<=build
                and (not best or b>best[5] or b==best[5] and (windows>best[3] or windows==best[3] and npc<best[1])) then
                best={npc,slots,windows,users,b,(slots>=3 and windows>=12 and (schema=="legacy-corpse" or id(users) and users>=2)) and 1 or 0}
            end
        end
        if best then
            return (onlyComparison and "Other mode only · " or "")..openedLootText(best,mode,true)
        end
    end
    if basis=="exact-window" then
        return selectSample(rows,party,kind=="eg" and "corrected-solo" or nil)
    elseif basis=="exact-corpse" then
        return selectSample(source,party,"legacy-corpse")
    elseif basis=="exact-early" then
        return selectSample({source},party,"early")
    elseif basis=="early-comparison" then
        return selectSample({source},1-party,"early",true)
    elseif basis=="solo-comparison" or basis=="party-comparison" then
        local solo=basis=="solo-comparison"
        return selectSample(source,solo and 0 or 1,solo and "corrected-solo" or nil,true)
    elseif basis=="archive-window" then
        -- The preserved aggregate lacks raw denominators/build. Report its
        -- unit as slots per 100 opened windows, not percentage or per kill.
        local function rounded(r)
            local s=("%.1f"):format(r*100)
            return (s:gsub("%.0$",""))
        end
        local a,b=rounded(source[1]),rounded(source[2])
        return ("%s archive: ~%s slots / 100 opened loots"):format(party==1 and "Party" or "Solo",a==b and a or a.."–"..b)
    elseif basis=="published-reference" then
        local actor=call(AT.GetForeverDropSampleSourceName,source[1])
        return "Reported item ref: "..old:sub(3,-2)..(actor and (" · "..actor) or "").." (quest/mode unknown)"
    elseif basis=="classic" then
        return "Classic ref: "..old:sub(3,-2).." (not Forever)"
    elseif basis=="everloot" then
        local samples=AT.ObservedQuestDrops and AT.ObservedQuestDrops.items[item]
        local best
        for _,r in ipairs(samples or {}) do
            -- r[6] is an explicit object/corpse discriminator. Everloot
            -- records item presence, not slots, quests, or party mode.
            if r[6]==0 and id(r[1]) and id(r[2]) and id(r[3]) and r[2]<=r[3] and id(r[5])
                and (not best or r[5]>best[5] or r[5]==best[5] and (r[3]>best[3] or r[3]==best[3] and r[1]<best[1])) then
                best=r
            end
        end
        if best then
            return ("Item-only Everloot: %d/%d windows had item (mode unknown)"):format(best[2],best[3])
        end
        -- No source rate for gathering/containers. The normal inline
        -- acquisition label is left alone.
    end
end

function AT.DescribeRankQuestFallbackEvidence(qid,item,o,old,rows,kind,basis,source)
    return lifecycle.describeRankQuestFallbackEvidence(qid,item,o,old,rows,kind,basis,source)
end

-- Rendering entry point shared with the published sample regression gate.
-- Previous fallback remains compatible; only the additional exact NPC/mode
-- observations are shown as samples with their original denominators.
function AT.GetRankQuestLootAnnotation(qid,item,o)
    if not id(item) or not AT.db or AT.db.rankQuestDropRates==false then return "" end
    local version,build=call(GetBuildInfo)
    if not is(version,"string") or not (is(build,"number") or is(build,"string")) then return "" end
    if version=="1.60.1" and tonumber(build)==71619 then
        local current=lifecycle.historicalLootIdentity71619(qid,item,o)
        if not current then return "" end
        local known=lifecycle.historicalOpenedLoot71619(qid,item,current)
        local old,rows,kind,basis,source=objectiveDropSuffix(qid,item)
        local line=known and (known[5]==71542 or known[6]==1 or not kind)
            and openedLootText(known,current.mode,true)
        if not line and old~="" then
            line=lifecycle.describeRankQuestFallbackEvidence(qid,item,o,old,rows,kind,basis,source,current)
        end
        if not line and known then line=openedLootText(known,current.mode,true) end
        return line and current.valid() and ("  |cffb8c5d2Historical · "..line.."|r") or ""
    end
    local known,mode,rejected=AT.GetRankQuestOpenedLootSample(qid,item,o)
    if rejected then return "" end
    local old,rows,kind,basis,source=objectiveDropSuffix(qid,item)
    if known and (known[5]==71542 or known[6]==1 or not kind) then
        return "  |cffb8c5d2"..openedLootText(known,mode,true).."|r"
    end
    if old=="" then return "" end
    local line=AT.DescribeRankQuestFallbackEvidence(qid,item,o,old,rows,kind,basis,source)
    return line and ("  |cffb8c5d2"..line.."|r") or ""
end

local objectiveMobTip
local targetOnlyLabels={photo={"Photo","Photograph target"},soul={"Target","Egan's Blaster target"},exact={"NPC","Verified quest NPC"},capture={"Capture","Capture target"},recruit={"Recruit","Recruitment target"},heal={"Heal","Healing target"},corpse={"Find","Quest remains"}}
local function liveMobPortrait(owner,texture)
    if owner.sharedDropPortrait or not is(owner.mobName,"string") or not SetPortraitTexture then return false end
    local liveName=call(UnitName,"target")
    if not is(liveName,"string") or liveName~=owner.mobName then return false end
    local isPlayer=call(UnitIsPlayer,"target")
    if not is(isPlayer,"boolean") or isPlayer then return false end
    local matches
    if targetOnlyLabels[owner.objectiveAction] then
        matches=true -- exact creature GUID check below; reaction varies by action and phase
    elseif owner.vendorItem or owner.npcObjective then
        matches=call(UnitIsFriend,"player","target")
    else
        matches=call(UnitCanAttack,"player","target")
    end
    if not is(matches,"boolean") or not matches then return false end
    if owner.npcID then
        local guid=call(UnitGUID,"target")
        local npc=is(guid,"string") and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
        if (npc or owner.vendorItem or owner.npcObjective or owner.dropItem) and npc~=owner.npcID then return false end
    end
    local ok,result=pcall(SetPortraitTexture,texture,"target",true)
    return ok and ordinary(result) and result~=false
end
local function bundledMobPortrait(owner,texture)
    texture:SetTexture(132094)
    if id(owner.displayID) and SetPortraitTextureFromCreatureDisplayID then
        local ok,result=pcall(SetPortraitTextureFromCreatureDisplayID,texture,owner.displayID)
        if not ok or result==false then texture:SetTexture(132094) end
    end
end
local function paintMobIcon(icon,tryLive)
    if not icon.mobName or icon.overflow then return end
    local key=icon.questId..":"..icon.mobName..((icon.vendorItem or icon.npcObjective or icon.dropItem) and (":"..tostring(icon.vendorItem or icon.npcObjective or icon.dropItem)..":"..tostring(icon.npcID)) or "")
    local fixed=key..":"..tostring(icon.displayID)
    if (tryLive or icon.renderKey~=fixed and icon.renderKey~="live:"..key)
        and liveMobPortrait(icon,icon.image) then icon.renderKey="live:"..key;return end
    if icon.renderKey=="live:"..key then return end
    if icon.renderKey~=fixed then bundledMobPortrait(icon,icon.image);icon.renderKey=fixed end
end
function AT.RefreshRankQuestMobPortraits()
    if not hud or not hud.rows or not hud:IsShown() or AT.db.questHUDCollapsed then return end
    for _,row in ipairs(hud.rows) do
        if row.qid and row:IsShown() then
            for _,icon in ipairs(row.objectiveMobIcons) do
                if icon.questId==row.qid and icon:IsShown() then paintMobIcon(icon,true) end
            end
        end
    end
    local tip=objectiveMobTip
    if tip and tip.owner and tip:IsShown() then liveMobPortrait(tip.owner,tip.portrait) end
end
local function hideObjectiveMobTip(self)
    if objectiveMobTip and objectiveMobTip.owner==self then
        objectiveMobTip.owner=nil
        objectiveMobTip:Hide()
    end
    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end
function lifecycle.stopRankCombatArea()
    local tip=objectiveMobTip
    if tip and tip.combatAreaReceipt and tip.owner then hideObjectiveMobTip(tip.owner) end
end

-- Reuse the exact validated held objective of an existing combat portrait.
-- This is the previously witnessed area, not a position, pin or route.
function lifecycle.rankCombatAreaText(owner,live)
    local qid,npc=owner.questId,owner.npcID
    if not is(live,"table") or not id(qid) or not id(npc) or owner.sharedDropPortrait
        or owner.vendorItem or owner.npcObjective or owner.objectiveAction or owner.dropItem then return end
    local profile=AT.VerifiedNativeWorldKills and AT.VerifiedNativeWorldKills[qid]
    local chart=profile and profile[2]
    if not id(chart) then return end
    local title=call(Q and Q.GetTitleForQuestID,qid)
    local rows=call(AT.GetVerifiedNativeWorldKillRows,qid,live,live.text,chart,title)
    local row=is(rows,"table") and #rows==1 and rows[1]
    if not row or row[3]~=npc then return end
    local info=call(M and M.GetMapInfo,chart)
    local name=field(info,"name")
    local function safe(v,limit)
        return is(v,"string") and #v>0 and #v<=limit and not v:find("[|%c]")
    end
    if field(info,"mapType")~=3 or not safe(name,80) then return end
    return "Recorded combat area: "..name..(safe(row[9],140) and ("\n"..row[9]) or "")
end

function lifecycle.rankLootSampleArea(qid,item,o,npc,sample,mode,objectives)
    if not lifecycle.wants() or not AT.db or AT.db.rankQuestDropRates==false
        or AT.db.questHUDCollapsed then return end
    if objectives then
        -- Direct portrait already read its live log once; use that same
        -- list to exclude a duplicate shown counter. Overflow has already
        -- done the equivalent unique-objective validation.
        if not is(objectives,"table") or #objectives>32 then return end
        local count=0
        local caption=dropName(field(o,"text"))
        local record=lifecycle.overflowRecord(o)
        for _,other in ipairs(objectives) do
            if field(other,"type")=="item" and (other==o or record and lifecycle.overflowRecord(other)==record
                or caption and dropName(field(other,"text"))==caption) then
                count=count+1
                if count>1 then return end
            end
        end
        if count~=1 then return end
    end
    local chart=call(AT.GetRankQuestMatchedLootArea,qid,item,o,npc,sample,mode)
    local info=id(chart) and call(M and M.GetMapInfo,chart)
    local zoneType=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    local name=field(info,"name")
    if field(info,"mapType")~=zoneType or not is(name,"string") or #name==0 or #name>80
        or not name:find("%S") or name:find("[|%c]") then return end
    local actual=info.mapID
    if not ordinary(actual) or actual~=nil and actual~=chart then return end
    return "Recorded loot area: "..name
end

-- Efficient Games loot/kill exports b71139/b71309/b71346 (CC BY 4.0).
-- Quest-conditioned solo windows, item slots and inspected deaths. Admission
-- requires equal known non-empty corpses/opened windows, no unknown deaths,
-- unshared item slots, one contributor per aggregate and unchanged objective.
-- This is not number of kills that dropped the item or a live drop chance.
lifecycle.inspectedSoloCorpseRecords={
    [18]={[38]={752,381191,12,0,"Brotherhood of Thieves",9,"ffffffffffffffff",71139,12,19,19}},
    [101]={[1270]={1129,381501,10,0,"The Totem of Infliction",10,"ffffffffffffffff",71309,2,10,10},[203]={2378,381503,10,2,"The Totem of Infliction",10,"ffffffffffffffff",71309,4,19,19}},
    [156]={[202]={1598,380959,8,0,"Gather Rot Blossoms",10,"ffffffffffffffff",71309,8,19,19}},
    [789]={[3124]={4862,380649,10,0,"Sting of the Scorpid",363,"ffffffffffffffff",71346,9,13,13}},
    [867]={[3277]={5064,380967,8,0,"Harpy Raiders",17,"ffffffffffffffff",71139,4,12,12}},
    [964]={[1783]={14619,381054,15,0,"Skeletal Fragments",28,"ffffffffffffffff",71309,4,10,10}},
    [4084]={[8960]={11172,380772,11,0,"Silver Heart",490,"ffffffffffffffff",71309,5,13,15}},
    [84162]={[11735]={22381,451880,15,0,"An Earnest Proposition",1637,"aa2aaaaa4e0ab3b2",71309,5,24,27}},
    [92515]={[251245]={252670,465002,10,0,"The Problem With Prideclaws",16593,"ffffffffffffffff",71139,8,12,12}},
    [92551]={[252068]={252760,465048,10,0,"Stolen Supplies",16593,"ffffffffffffffff",71309,5,10,10}},
    [92684]={[251707]={253597,465409,7,1,"Ornery Ornery Galestriders",16593,"ffffffffffffffff",71346,7,17,17}},
    [92685]={[252820]={253596,465408,7,1,"The Hills Have Eyes",16593,"ffffffffffffffff",71346,7,13,13}},
    [93317]={[254588]={257941,466417,6,3,"Crab Season",16593,"ffffffffffffffff",71139,4,10,10}},
    [93319]={[251918]={257945,466421,10,1,"Pilfered Windstones",16593,"ffffffffffffffff",71139,10,18,18}},
    [95121]={[256807]={268345,469860,6,4,"A Taste of the Sea",16591,"ffffffffffffffff",71139,5,12,12}},
    [97282]={[3130]={277665,475722,5,0,"Stormy Potential",14,"ffffffffffffffff",71346,5,7,12}},
    [97558]={[1547]={278243,476114,6,1,"Hides for the Forsaken",85,"ffffffffffffffff",71139,4,9,10}},
    [98245]={[1018]={280103,477104,10,0,"Razormaw Needling",11,"55155555b1354c4d",71346,10,15,18}},
}

local function inspectedCorpseRecord(qid,item,npc)
    if not (id(qid) and id(item) and id(npc)) then return end
    local bucket=lifecycle.inspectedSoloCorpseRecords[qid]
    local r=bucket and bucket[npc]
    if r and r[1]==item then return r end
end

local function inspectedCorpseNote(qid,item,r,o,list)
    if not r or not Q or not lifecycle.wants() or AT.db.questHUDCollapsed or AT.db.rankQuestDropRates==false then return end
    local version,build=call(GetBuildInfo)
    local locale,group=call(GetLocale),call(IsInGroup)
    if not is(version,"string") or version~="1.60.1" or not (is(build,"string") or id(build))
        or tonumber(build)~=71346 or not is(locale,"string") or locale~="enUS" and locale~="enGB"
        or not is(group,"boolean") or group then return end
    if not is(list,"table") or #list<1 or #list>32 or field(o,"finished")~=false then return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not def or def[9]~=r[5] or def[3]~=r[6] or def[5]~=r[7] then return end
    local signed
    for _,rec in ipairs(def[10] or {}) do
        if rec[1]==2 and rec[2]==item and rec[3]==r[3] then
            if signed then return end
            signed=true
        end
    end
    if not signed then return end
    local side=call(UnitFactionGroup,"player")
    if not is(side,"string") or side~="Alliance" and side~="Horde" then return end
    if r[7]~="ffffffffffffffff" then
        local _,_,race=call(UnitRace,"player")
        if not id(race) or call(AT.QuestCatalogRaceAllows,r[7],race,side=="Alliance" and 1 or 2)~=true then return end
    end
    local title,paid,ready=call(Q.GetTitleForQuestID,qid),call(Q.IsQuestFlaggedCompleted,qid),call(Q.ReadyForTurnIn,qid)
    local index=call(Q.GetLogIndexForQuestID,qid)
    local info=id(index) and call(Q.GetInfo,index)
    if field(info,"questID")~=qid or field(info,"title")~=r[5] or not is(title,"string") or title~=r[5]
        or not is(paid,"boolean") or paid or not is(ready,"boolean") or ready
        or not ordinary(info.isHidden) or info.isHidden~=nil and info.isHidden~=false
        or not lifecycle.supplementalToolStillActive(qid,info) then return end
    local caption=AT.ForeverQuestItemNames and AT.ForeverQuestItemNames[item]
    local cap,record,need=lifecycle.vendorObjectiveProof(qid,o,item,caption,true)
    if not cap or not is(caption,"string") or need~=r[3] or record and record~=r[2] then return end
    for _,k in ipairs({"storageIndex","typeId","typeID"}) do
        local value=o[k]
        if not ordinary(value) or value~=nil and value~=(k=="storageIndex" and r[4] or 1) then return end
    end
    for _,k in ipairs({"hidden","isHidden","isLocked","isAvailable"}) do
        local value=o[k]
        if not ordinary(value) or value~=nil and value~=(k=="isAvailable") then return end
    end
    local unique
    for _,candidate in ipairs(list) do
        if candidate==o or field(candidate,"type")=="item" and (lifecycle.overflowRecord(candidate)==r[2]
            or dropName(field(candidate,"text"))==cap) then
            if unique then return end
            unique=candidate
        end
    end
    if unique~=o then return end
    return ("%s solo b%d: %d item slots in %d opened loots; %d inspected kills. Not a drop chance."):format(
        r[8]==71346 and "Recorded" or "Historical",r[8],r[9],r[10],r[11])
end


-- The existing scoped source pool and the original public Everloot row
-- must independently agree. No quest-conditioned or per-kill inference.
lifecycle.everlootScope={
    [209]={1524,380022,18,0,{[780]=true}},
    [496]={3476,380599,10,2,{[2354]=true}},
    [515]={3509,380394,5,2,{[2371]=true}},
    [748]={4758,380973,6,2,{[2959]=true}},
    [821]={4895,381058,1,2,{[3240]=true}},
    [1113]={5805,381015,20,2,{[4283]=true,[4287]=true}},
    [1366]={6067,381234,15,2,{[4640]=true,[4641]=true,[4642]=true}},
    [93224]={254432,466320,5,1,{[4640]=true,[4641]=true,[4642]=true}},
    [93225]={254432,466323,5,2,{[4640]=true,[4641]=true,[4642]=true}},
    [94925]={266888,469337,8,1,{[259055]=true}},
    [94975]={267091,469490,15,2,{[258042]=true}},
}
function lifecycle.everlootSourceNote(qid,item,o,list,npc,name)
    local e=lifecycle.everlootScope[qid]
    if not e or e[1]~=item or not id(npc) or not e[5][npc]
        or not AT.db or AT.db.rankQuestDropRates==false or AT.db.questHUDCollapsed
        or not lifecycle.wants() or not is(list,"table") or #list<1 or #list>32
        or not lifecycle.overflowSignature(o) or not Q then return end
    local version,raw=call(GetBuildInfo)
    local build=(is(raw,"number") or is(raw,"string")) and tonumber(raw)
    local locale,faction=call(GetLocale),call(UnitFactionGroup,"player")
    local side=is(faction,"string") and (faction=="Alliance" and 1 or faction=="Horde" and 2)
    local _,_,race=call(UnitRace,"player")
    if not is(version,"string") or version~="1.60.1" or (build~=71139 and build~=71309 and build~=71346)
        or not is(locale,"string") or (locale~="enUS" and locale~="enGB") or not side or e[4]~=0 and side~=e[4]
        or not id(race) or race>64 and race~=95 and race~=96
        or not is(call(IsInGroup),"boolean") then return end
    local native=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local title=call(Q.GetTitleForQuestID,qid)
    local active,paid,ready=call(Q.IsOnQuest,qid),call(Q.IsQuestFlaggedCompleted,qid),call(Q.ReadyForTurnIn,qid)
    if not native or not is(title,"string") or title~=native[9]
        or call(AT.QuestCatalogRaceAllows,native[5],race,side)~=true
        or not is(active,"boolean") or not active or not is(paid,"boolean") or paid
        or not is(ready,"boolean") or ready or not lifecycle.currentVendorQuest(qid,true) then return end
    local itemName=AT.ForeverQuestItemNames and AT.ForeverQuestItemNames[item]
    if not is(itemName,"string") then return end
    local label,record,need=lifecycle.vendorObjectiveProof(qid,o,item,itemName)
    if not label or record~=e[2] or need~=e[3]
        or field(o,"itemID")~=item and field(o,"itemId")~=item and field(o,"objectID")~=item and field(o,"objectId")~=item then return end
    for _,key in ipairs({"objectiveType","typeId","typeID","questId","questID",
        "hidden","isHidden","isLocked","isAvailable"}) do
        local value=o[key]
        local want=key=="isAvailable" and true or (key=="questId" or key=="questID") and qid
            or (key=="objectiveType" or key=="typeId" or key=="typeID") and 1 or false
        if not ordinary(value) or value~=nil and value~=want then return end
    end
    for _,key in ipairs(lifecycle.overflowForeignIDs) do
        if not ordinary(o[key]) or o[key]~=nil then return end
    end
    local matched
    for _,other in ipairs(list) do
        if not is(other,"table") then return end
        if other==o or field(other,"type")=="item"
            and (lifecycle.overflowRecord(other)==record or dropName(field(other,"text"))==label) then
            if matched then return end
            matched=other
        end
    end
    local origin=AT.ForeverQuestItemOrigins and AT.ForeverQuestItemOrigins[item]
    local only=AT.NQTDB and AT.NQTDB.ContainerOnlyQuestItems
    if matched~=o or origin and origin[qid]==2 or only and only[qid] and only[qid][item]
        or call(AT.IsRankQuestObservedLootActor,qid,item,npc,name)~=true then return end
    local pack=AT.ObservedQuestDrops
    local rows=pack and pack.items and pack.items[item]
    if not rows or #rows>64 then return end
    local sample
    for _,r in ipairs(rows) do
        if r[1]==npc and r[6]==0 then
            if sample then return end
            sample=r
        end
    end
    if not sample then return end
    local present,total=sample[2],sample[3]
    local date=id(sample[5]) and pack.dates and pack.dates[sample[5]]
    if not id(present) or present<3 or not id(total) or total<20 or present>total
        or not id(sample[4]) or sample[4]<3 or not is(date,"string")
        or (not date:match("^%d%d%d%d%-%d%d%-%d%d$") and not date:match("^%d%d%d%d%-%d%d%-%d%d %d%d:%d%d UTC$")) then return end
    return ("Everloot snapshot %s\nItem appeared in %d/%d opened loot windows (%.1f%%).\nQuest eligibility and group mode unknown. Not a drop chance per kill."):format(
        date,present,total,100*present/total)
end
local function showObjectiveMobTip(owner,liveCombat)
    local name=owner.mobName
    if not name then
        if GameTooltip then
            GameTooltip:SetOwner(owner,"ANCHOR_RIGHT")
            GameTooltip:SetText("More quest targets")
            GameTooltip:AddLine("Open the list and hover over a target to see any verified loot evidence available for it.",.80,.86,.88,true)
            GameTooltip:Show()
        end
        return
    end
    local qid,item,npc=owner.questId,owner.dropItem,owner.npcID
    local sample,mode,itemContext,alternateObjective,alternateContext,alternateList,sampleObjective,sampleList
    if owner.allowLootSample and id(npc) and not owner.sharedDropPortrait and AT.db.rankQuestDropRates~=false then
        local evidence=call(AT.GetForeverPublishedLootEvidence,qid,item,true)
        if evidence then
            local live,description,activeList=lifecycle.publishedLootHoverObjective(owner,evidence)
            if not live then hideObjectiveMobTip(owner);return end
            sample,mode=AT.GetRankQuestOpenedLootSample(qid,item,live,npc,true)
            if sample then itemContext,sampleObjective,sampleList=description,live,activeList
            else alternateObjective,alternateContext,alternateList=live,description,activeList end
        end
    end
    if not objectiveMobTip then
        local tip=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
        tip:SetFrameStrata("TOOLTIP")
        tip:SetClampedToScreen(true)
        tip:EnableMouse(false)
        if tip.SetBackdrop then
            tip:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",
                edgeSize=12,insets={left=3,right=3,top=3,bottom=3}})
            tip:SetBackdropColor(.035,.037,.042,.97)
            tip:SetBackdropBorderColor(.76,.64,.40,.95)
        end
        tip.portrait=box(tip,"ARTWORK")
        tip.portrait:SetSize(48,48);tip.portrait:SetPoint("TOPLEFT",tip,"TOPLEFT",9,-9)
        tip.mob=text(tip,"GameFontNormal")
        tip.mob:SetPoint("TOPLEFT",tip,"TOPLEFT",66,-15)
        tip.mob:SetWordWrap(true)
        tip.instruction=text(tip,"GameFontHighlightSmall")
        tip.instruction:SetPoint("TOPLEFT",tip.mob,"BOTTOMLEFT",0,-5)
        tip.instruction:SetWordWrap(true)
        tip.objective=text(tip,"GameFontHighlightSmall")
        tip.objective:SetPoint("TOPLEFT",tip.instruction,"BOTTOMLEFT",0,-5)
        tip.objective:SetWordWrap(true)
        tip.objective:SetTextColor(.88,.79,.52)
        tip.loot=text(tip,"GameFontHighlightSmall")
        tip.loot:SetWordWrap(true)
        tip.loot:SetTextColor(.72,.80,.87)
        tip.loot:SetPoint("TOPLEFT",tip.instruction,"BOTTOMLEFT",0,-5)
        tip.instruction:SetText("Click to set Auto Macro")
        objectiveMobTip=tip
    end
    local tip=objectiveMobTip
    tip.owner=owner
    tip:ClearAllPoints();tip:SetPoint("BOTTOMLEFT",owner,"TOPRIGHT",6,6)
    tip.mob:SetText(name)
    local actionLabel=targetOnlyLabels[owner.objectiveAction]
    tip.instruction:SetText(actionLabel and AT.IsQuestObjectiveMacroAction and AT.IsQuestObjectiveMacroAction(owner.objectiveAction) and (actionLabel[2].." - Click to set Auto Macro") or actionLabel and (actionLabel[2]..((owner.objectiveAction=="exact" or owner.objectiveAction=="soul") and " - Click to select a verified nearby unit out of combat" or " - Click to select out of combat")) or owner.vendorItem and "Vendor (NPC) · Click to target, mark, and ping out of combat" or owner.npcObjective and "Quest NPC - Click to target, mark, and ping out of combat" or "Click to set Auto Macro")
    local pixels=call(tip.mob.GetUnboundedStringWidth,tip.mob)
    local labelWidth=math.max(120,math.min(225,is(pixels,"number") and pixels or 175))
    local recorded,liveEvidence,liveEvidenceList
    local hasRecent=AT.db.rankQuestDropRates~=false and (not sample or sample[5]<71346)
        and lifecycle.hasRecentPortraitEvidence(qid,item)
    if owner.sparseLootSignature and id(npc) and not owner.sharedDropPortrait
        and (hasRecent or not sample and lifecycle.hasExactChoiceOpenedEvidence(qid,item)) then
        liveEvidence,liveEvidenceList=lifecycle.overflowObjective(qid,item,owner.sparseLootSignature,owner.sparseLootRecord)
        if not sample and liveEvidence then recorded=lifecycle.exactChoiceOpenedTip(qid,item,liveEvidence,npc) end
    end
    local source
    if not sample and not recorded and owner.lootWitnessObjective and id(npc) and not owner.sharedDropPortrait then
        local live=liveEvidence or lifecycle.overflowObjective(qid,item,owner.sparseLootSignature,owner.sparseLootRecord)
        local build,kind,map
        if live and lifecycle.vendorObjectiveProof(qid,live,item) then
            build,kind,map=call(AT.GetRankQuestSourceWitness,qid,item,live,npc)
        end
        local region=id(map) and mapName(map)
        if id(build) and (kind==0 or kind==1) and is(region,"string") and #region>0 and #region<=80
            and not region:find("[|%c]") then
            source=("Source recorded in %s\nForever build %d · %s observation\nNot a verified drop rate."):format(
                region,build,kind==1 and "party" or "solo")
        end
    end
    local sparse,sparseBuild
    if not sample and not recorded and not source and owner.sparseLootSignature and id(npc) and not owner.sharedDropPortrait then
        local live=liveEvidence or lifecycle.overflowObjective(qid,item,owner.sparseLootSignature,owner.sparseLootRecord)
        if live then sparse,sparseBuild=lifecycle.sparseOpenedTip(qid,item,live,npc) end
    end
    local recent=hasRecent and not recorded and sparseBuild~=71346 and liveEvidence
        and lifecycle.currentPortraitOpenedTip(qid,item,liveEvidence,npc)
    local loot=recent or (sample and openedLootText(sample,mode,false) or recorded or source or sparse)
    if sampleObjective and not recent then
        local area=lifecycle.rankLootSampleArea(qid,item,sampleObjective,npc,sample,mode,sampleList)
        if area then loot=loot.."\n"..area end
    end
    local alternate,alternateMode
    if loot==nil and alternateObjective then
        alternate,alternateMode=lifecycle.otherModeOpenedSample(qid,item,alternateObjective,npc)
    end
    local showComparison=alternate~=nil
    if showComparison then
        loot,itemContext=otherModeLootText(alternate,alternateMode),alternateContext
    end
    local inspected
    local r=not owner.sharedDropPortrait and not owner.vendorItem and not owner.npcObjective
        and not owner.objectiveAction and inspectedCorpseRecord(qid,item,npc)
    local observedGroup=r and call(IsInGroup)
    if r and AT.db.rankQuestDropRates~=false and is(observedGroup,"boolean") and not observedGroup then
        local live,list=sampleObjective or alternateObjective or liveEvidence,sampleList or alternateList or liveEvidenceList
        if not live then
            local ignored
            live,ignored,list=lifecycle.publishedLootHoverObjective(owner,{count=r[3],record=r[2]})
        end
        inspected=inspectedCorpseNote(qid,item,r,live,list)
        if inspected then loot=loot and (loot.."\n"..inspected) or inspected end
    end
    if not loot and owner.allowLootSample and id(npc) and not owner.sharedDropPortrait
        and not owner.vendorItem and not owner.npcObjective and not owner.objectiveAction
        and (lifecycle.hasRecentPortraitEvidence(qid,item) or lifecycle.hasExactChoiceOpenedEvidence(qid,item)) then
        local ok,live,list=lifecycle.lootClickCurrent(owner)
        if ok then
            loot=lifecycle.otherModeRecentCreatureTip(qid,item,live,list,npc,name)
            showComparison=loot~=nil
        end
    end
    local historical
    if not loot and owner.allowLootSample and not owner.sharedDropPortrait
        and not owner.vendorItem and not owner.npcObjective and not owner.objectiveAction
        and lifecycle.everlootScope[qid] and AT.db.rankQuestDropRates~=false then
        local current,live,list=lifecycle.lootClickCurrent(owner)
        if current then historical=lifecycle.everlootSourceNote(qid,item,live,list,npc,name) end
        if historical then loot=historical end
    end
    tip.sparseOpenedReceipt=not not recent or recorded~=nil or sparse~=nil
    tip.exactChoiceOpenedReceipt=not not recent or recorded~=nil
    tip.publishedLootReceipt=not not recent or sample~=nil or showComparison or source~=nil or inspected~=nil or historical~=nil
    local combatArea=lifecycle.rankCombatAreaText(owner,liveCombat)
    tip.combatAreaReceipt=combatArea~=nil
    local context=itemContext or combatArea
    local provenance
    if id(npc) and not owner.sharedDropPortrait and not owner.vendorItem and not owner.npcObjective
        and call(AT.HasRankQuestSourceProvenance,qid,item) then
        local current,live,list=lifecycle.lootClickCurrent(owner)
        if current then provenance=call(AT.GetRankQuestSourceProvenance,qid,item,live,list,npc,name) end
    end
    tip.nativeSourceProof=is(provenance,"string")
    if tip.nativeSourceProof then context=context and (context.."\n"..provenance) or provenance end
    if loot or combatArea or tip.nativeSourceProof then labelWidth=math.max(labelWidth,193) end
    tip.mob:SetWidth(labelWidth);tip.instruction:SetWidth(labelWidth);tip.loot:SetWidth(labelWidth)
    tip.objective:SetWidth(labelWidth)
    tip.objective:SetText(context or "")
    tip.objective:SetShown(context~=nil)
    tip.loot:ClearAllPoints()
    tip.loot:SetPoint("TOPLEFT",context and tip.objective or tip.instruction,"BOTTOMLEFT",0,-5)
    tip.loot:SetText(loot or "")
    tip.loot:SetShown(loot~=nil)
    local labelHeight=call(tip.mob.GetStringHeight,tip.mob)
    local instructionHeight=call(tip.instruction.GetStringHeight,tip.instruction)
    local lootHeight=loot and call(tip.loot.GetStringHeight,tip.loot)
    local objectiveHeight=context and (call(tip.objective.GetStringHeight,tip.objective) or 12)
    tip:SetSize(77+labelWidth,math.max(66,32+(is(labelHeight,"number") and labelHeight or 14)
        +(is(instructionHeight,"number") and instructionHeight or 12)+(is(objectiveHeight,"number") and objectiveHeight+5 or 0)
        +(is(lootHeight,"number") and lootHeight+5 or 0)))
    if not liveMobPortrait(owner,tip.portrait) then bundledMobPortrait(owner,tip.portrait) end
    tip:Show()
end
local function chooseQuestMob(name)
    if not AT.SetQuestMobTarget then return end
    local ok,why=AT.SetQuestMobTarget(name)
    if not ok and why and UIErrorsFrame and UIErrorsFrame.AddMessage then
        UIErrorsFrame:AddMessage(why,1,.3,.3,1)
    end
end
local function chooseQuestLivingObjective(tile)
    if not (AT.IsQuestObjectiveMacroAction and AT.IsQuestObjectiveMacroAction(tile.objectiveAction)
        and tile.npcObjective and not tile.vendorItem and AT.SetQuestObjectiveMacroTarget) then return false end
    local ok,why=AT.SetQuestObjectiveMacroTarget(tile.questId,tile.npcObjective,tile.mobName,tile.npcID,tile.objectiveAction)
    if not ok and why and UIErrorsFrame and UIErrorsFrame.AddMessage then UIErrorsFrame:AddMessage(why,1,.3,.3,1) end
    return true
end
local function objectiveMobIsCurrent(self,b)
    return self.questId and self.questId==b.qid and (not self.IsVisible or self:IsVisible())
        and not lifecycle.nativeFailed(b.qid)
end
-- The overflow menu has its own UI descriptions, not creature buttons.
-- Re-resolve only the hovered source; never reuse a different portrait's sample.
lifecycle.overflowItemIDs={"itemID","itemId","objectID","objectId"}
lifecycle.overflowForeignIDs={"npcID","npcId","creatureID","creatureId","monsterID","monsterId","gameObjectID","gameObjectId",
    "worldObjectID","worldObjectId","spellID","spellId","areaTriggerID","areaTriggerId"}

function lifecycle.overflowRecord(objective)
    if not is(objective,"table") then return nil,false end
    local a,b=objective.objectiveID,objective.objectiveId
    if not ordinary(a) or not ordinary(b) or a~=nil and not id(a)
        or b~=nil and not id(b) or a and b and a~=b then return nil,false end
    return a or b,true
end

-- A vendor portrait belongs to one unfinished native item counter, not the
-- entire quest. Snapshot who needs what at render, then check it at hover
-- and the existing secure click without relying on a later redraw.
function lifecycle.vendorObjectiveProof(qid,o,item,signedCaption,allowFulfilled)
    if not is(o,"table") or field(o,"type")~="item" then return end
    local finished=field(o,"finished")
    if finished~=false and not (allowFulfilled and finished==true) then return end
    local label=field(o,"text")
    if not is(label,"string") or #label>240 then return end
    local caption=dropName(allowFulfilled and label:gsub("|Hitem:[^|%s]+|h%[([^%]]+)%]|h","%1") or label)
    if not caption or caption=="" then return end
    local record,valid=lifecycle.overflowRecord(o)
    if not valid then return end
    for _,key in ipairs(lifecycle.overflowItemIDs) do
        local v=o[key]
        if not ordinary(v) or v~=nil and v~=item then return end
    end
    for _,key in ipairs(lifecycle.overflowForeignIDs) do
        local v=o[key]
        if not ordinary(v) or v~=nil then return end
    end
    for _,key in ipairs({"questID","questId","objectiveType"}) do
        local v=o[key]
        if not ordinary(v) or v~=nil and v~=(key=="objectiveType" and 1 or qid) then return end
    end
    for linked in label:gmatch("|Hitem:(%d+)") do
        if tonumber(linked)~=item then return end
    end
    if signedCaption then
        if caption:lower()~=signedCaption:lower() then return end
    elseif objectiveDropItem(qid,o,label)~=item then return end
    local have,need=o.numFulfilled,o.numRequired
    if not ordinary(have) or not ordinary(need)
        or have~=nil and (not is(have,"number") or have<0 or have%1~=0)
        or need~=nil and not id(need) then return end
    local plain=label:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    local h,n=plain:match("^%s*(%d+)%s*/%s*(%d+)[%s:]+")
    if not h then h,n=plain:match("[%s:(]+(%d+)%s*/%s*(%d+)%)?%s*$") end
    h,n=tonumber(h),tonumber(n)
    if have and h and have~=h or need and n and need~=n then return end
    have,need=have or h,need or n
    if not id(need) or not is(have,"number") or (finished and have<need) or (not finished and have>=need) then return end
    return caption,record,need,have
end

function lifecycle.currentVendorQuest(qid,requireVisible)
    local index=call(Q and Q.GetLogIndexForQuestID,qid)
    local info=id(index) and call(Q.GetInfo,index)
    if field(info,"questID")~=qid then info=nil end
    if requireVisible then
        local title=field(info,"title")
        if not info or not is(title,"string") or title~=call(Q.GetTitleForQuestID,qid) then return end
        for _,key in ipairs({"isHidden","isHeader","isTask","isBounty","isAutoComplete"}) do
            local v=info[key]
            if not ordinary(v) or v~=nil and v~=false then return end
        end
    end
    return Q and lifecycle.supplementalToolStillActive(qid,info)
end

-- Re-read only this visible portrait's current native counter on hover.
-- A persisted source receipt is historical and not evidence an objective is
-- still unfinished after the player loots or replaces the quest in the log.
function lifecycle.currentOpenedLootObjective(qid,item,o,evidence)
    if evidence.current71542~=true or call(Q and Q.IsOnQuest,qid)~=true
        or call(Q and Q.IsQuestFlaggedCompleted,qid)~=false then return end
    local index=call(Q.GetLogIndexForQuestID,qid)
    local info=id(index) and call(Q.GetInfo,index)
    local identity=evidence.identity
    if field(info,"questID")~=qid or field(info,"title")~=identity[1]
        or call(Q.GetTitleForQuestID,qid)~=identity[1]
        or (call(GetLocale)~="enUS" and call(GetLocale)~="enGB")
        or not lifecycle.supplementalToolStillActive(qid,info) then return end
    for _,k in ipairs({"isHidden","isHeader","isTask","isBounty","isAutoComplete"}) do
        local v=info[k]
        if not ordinary(v) or v~=nil and v~=false then return end
    end
    local faction=call(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    local raceOK,_,_,race=pcall(UnitRace,"player")
    if not side or not raceOK or not id(race) or (race>64 and race~=95 and race~=96)
        or call(AT.QuestCatalogRaceAllows,identity[5],race,side)~=true then return end
    local cap,record,need,have=lifecycle.vendorObjectiveProof(qid,o,item)
    if not cap or need~=evidence.count or record and record~=evidence.record then return end
    local list=call(Q.GetQuestObjectives,qid)
    if not is(list,"table") or #list>32 then return end
    local matches=0
    for _,live in ipairs(list) do
        local c,r,n,h=lifecycle.vendorObjectiveProof(qid,live,item)
        if c==cap and r==record and n==need and h==have then matches=matches+1 end
    end
    return matches==1
end

function lifecycle.publishedLootHoverObjective(owner,evidence)
    local qid,item,index=owner.questId,owner.dropItem,owner.lootClickIndex
    if not lifecycle.wants() or AT.db.questHUDCollapsed or not Q or not id(qid) or not id(item) or not id(index) then return end
    local held=call(Q.IsOnQuest,qid)
    if not is(held,"boolean") or not held or not is(call(IsInGroup),"boolean") then return end
    local v,b=call(GetBuildInfo)
    local build=(is(b,"number") or is(b,"string")) and tonumber(b)
    if not is(v,"string") or v~="1.60.1" or build~=71139 and build~=71309 and build~=71346
        and not (build==71542 and evidence.current71542==true) then return end
    local log=call(Q.GetLogIndexForQuestID,qid)
    local info=id(log) and call(Q.GetInfo,log)
    if field(info,"questID")~=qid or not lifecycle.supplementalToolStillActive(qid,info) then return end
    local title,locale=field(info,"title"),call(GetLocale)
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not is(title,"string") or not is(locale,"string") or not def or ((locale=="enUS" or locale=="enGB") and title~=def[9]) then return end
    local liveTitle=call(Q.GetTitleForQuestID,qid)
    if not is(liveTitle,"string") or liveTitle~=title then return end
    local list=call(Q.GetQuestObjectives,qid)
    local live=is(list,"table") and list[index]
    local cap,record,need,have=lifecycle.vendorObjectiveProof(qid,live,item)
    if not cap or cap~=owner.lootClickCaption or record~=owner.lootClickRecord
        or need~=evidence.count or record and record~=evidence.record then return end
    for _,key in ipairs({"typeId","typeID"}) do
        local kind=live[key]
        if not ordinary(kind) or kind~=nil and kind~=1 then return end
    end
    -- Use the actual rendered native item caption; a hyperlink carries its
    -- ID already checked above. Strip display formatting only.
    cap=cap:gsub("|Hitem:%d+[^|]*|h%[([^]]+)%]|h","%1")
    if cap=="" or #cap>180 or cap:find("[|%c]") then return live end
    return live,("Quest item: %s · %d/%d"):format(cap,have,need),list
end

function AT.IsRankQuestVendorActionCurrent(qid,owner)
    if not id(qid) or not owner or owner.questId~=qid or not id(owner.vendorItem)
        or not lifecycle.currentVendorQuest(qid) then return end
    local proof=owner.vendorProof
    local objectives=call(Q.GetQuestObjectives,qid)
    if proof then
        local o=is(objectives,"table") and objectives[proof.index]
        local caption,record,need=lifecycle.vendorObjectiveProof(qid,o,owner.vendorItem)
        if not caption or caption~=proof.caption or record~=proof.record or need~=proof.need then return end
    else
        -- A crafted quest's ingredients have no individual native item
        -- counters. Preserve only the existing exact, still-missing parts.
        local matched
        for _,p in ipairs(call(AT.GetMissingQuestVendorComponents,qid,objectives) or {}) do
            if p.item==owner.vendorItem and p.npc==owner.npcID and p.vendor==owner.mobName then matched=true;break end
        end
        if not matched then return end
    end
    local name,npc=call(AT.GetQuestObjectiveVendor,qid,owner.vendorItem)
    return name==owner.mobName and npc==owner.npcID
end

-- Native prepared-goods/cloth turn-ins only. Objective, exact item, amount,
-- and signed build mask (71139=1, 71309=2, 71346=4).
-- Efficient Games (CC BY 4.0) quest templates, fixed 4168be383450c5ffe20ee12fbcd751c2c7ba6c65.
-- This is not an eligibility rule, a bag readiness estimate, or an inventory scan.
lifecycle.bankTurnInProfiles={
    [7791]={384071,2592,60,7},
    [7792]={383879,2592,60,7},
    [7793]={381168,4306,60,7},
    [7794]={384137,4338,60,7},
    [7795]={381659,14047,60,5},
    [7798]={382946,4306,60,7},
    [7799]={383109,4338,60,7},
    [7800]={384203,14047,60,7},
    [7802]={383806,2592,60,7},
    [7803]={383510,4306,60,7},
    [7804]={380879,4338,60,7},
    [7805]={380807,14047,60,3},
    [7807]={384039,2592,60,7},
    [7808]={384241,4306,60,7},
    [7809]={383916,4338,60,7},
    [7811]={384676,14047,60,7},
    [7813]={383981,2592,60,7},
    [7814]={383867,4306,60,7},
    [7817]={384325,4338,60,7},
    [7818]={384316,14047,60,3},
    [7820]={384262,2592,60,7},
    [7821]={384226,4306,60,3},
    [7822]={383956,4338,60,7},
    [7823]={384147,14047,60,7},
    [7824]={384181,14047,60,3},
    [7826]={384422,2592,60,7},
    [7827]={384098,4306,60,7},
    [7831]={384281,4338,60,7},
    [7833]={384081,2592,60,7},
    [7834]={384036,4306,60,3},
    [7835]={384082,4338,60,7},
    [7836]={383915,14047,60,3},
    [94004]={468048,3391,1,7,"Elixir of Ogre Strength"},
    [94212]={468132,3383,1,7},
    [94213]={468134,3385,1,7},
    [94214]={468140,6048,1,7},
    [94215]={468142,5634,1,7},
    [94216]={468144,3390,1,7},
    [94217]={468146,3388,1,7},
    [94218]={468148,8951,1,7},
    [94219]={468150,5996,1,7},
    [94220]={468152,5540,1,7,"Pearl-handled Dagger"},
    [94221]={468154,11128,1,7},
    [94222]={468156,5541,1,7},
    [94223]={468158,15869,1,7},
    [94224]={468160,3491,1,7},
    [94225]={468162,2865,1,7},
    [94226]={468164,3485,1,7},
    [94227]={468166,3848,1,7},
    [94228]={468168,3484,1,7},
    [94229]={468170,5507,1,7},
    [94230]={468172,4384,1,7},
    [94231]={468174,4383,1,7},
    [94232]={468176,4381,1,7},
    [94233]={468178,6712,1,7},
    [94234]={468180,4373,1,7},
    [94235]={468182,7506,1,7},
    [94236]={468184,4380,1,7},
    [94237]={468186,8069,200,7},
    [94238]={468188,18662,1,7},
    [94239]={468190,5958,1,3},
    [94240]={468192,7349,1,7},
    [94241]={468194,2317,1,7},
    [94242]={468196,7358,1,3},
    [94243]={468198,7371,1,7},
    [94244]={468200,4252,1,7},
    [94245]={468202,4254,1,7},
    [94246]={468204,7284,1,7},
    [94247]={468206,5766,1,7},
    [94248]={468208,6263,1,7},
    [94249]={468210,7048,1,7},
    [94250]={468212,4245,1,7},
    [94251]={468214,4317,1,7},
    [94252]={468216,4313,1,7},
    [94253]={468218,10048,1,7},
    [94254]={468220,6264,1,7},
    [94255]={468222,4321,1,7},
    [94256]={468224,6050,1,7},
    [94257]={468226,3823,1,3},
    [94258]={468228,4623,1,7},
    [94259]={468230,6052,1,7},
    [94260]={468232,10592,1,3},
    [94261]={468234,5633,1,3},
    [94262]={468236,3827,1,7},
    [94263]={468238,6049,1,7},
    [94264]={468240,3824,1,7},
    [94265]={468242,9061,1,7},
    [94266]={468244,8949,1,7},
    [94267]={468246,9144,1,3},
    [94268]={468248,7922,1,7},
    [94269]={468250,9060,1,3},
    [94270]={468252,6041,1,7},
    [94271]={468254,7928,1,3},
    [94272]={468256,7942,1,7},
    [94273]={468258,3853,1,7},
    [94274]={468260,3837,1,3},
    [94275]={468262,7964,1,7},
    [94276]={468264,7943,1,3},
    [94277]={468266,11144,1,3},
    [94278]={468268,9366,1,7},
    [94279]={468270,7941,1,3},
    [94280]={468272,4396,1,7},
    [94281]={468274,4392,1,3},
    [94282]={468276,4393,1,7},
    [94283]={468278,4395,1,7},
    [94284]={468280,10501,1,7},
    [94285]={468282,10560,1,7},
    [94286]={468284,4852,1,7},
    [94287]={468286,10500,1,7},
    [94288]={468288,10514,1,3},
    [94289]={468290,10498,1,7,"Gyromatic Micro-Adjustor"},
    [94290]={468292,11590,1,3},
    [94291]={468294,16005,1,7},
    [94292]={468296,8174,1,7},
    [94293]={468298,5965,1,3},
    [94294]={468300,7378,1,7},
    [94295]={468302,8214,1,7},
    [94296]={468304,8210,1,7},
    [94297]={468306,8217,1,7},
    [94298]={468308,7391,1,3},
    [94299]={468310,8192,1,7},
    [94300]={468312,8201,1,7},
    [94301]={468314,8200,1,3},
    [94302]={468316,8189,1,3},
    [94303]={468318,8218,1,7},
    [94304]={468320,10050,1,7},
    [94305]={468322,10023,1,3},
    [94306]={468324,7063,1,6},
    [94307]={468326,10004,1,7},
    [94308]={468328,22246,1,3},
    [94309]={468330,4329,1,7},
    [94310]={468332,9998,1,7},
    [94311]={468334,10009,1,3},
    [94312]={468336,10052,1,3},
    [94313]={468338,10008,1,7},
    [94314]={468340,10042,1,3},
    [94315]={468342,7061,1,7},
    [94316]={468344,9224,1,3,"Potion of Demon Slaying"},
    [94317]={468346,12190,1,3},
    [94318]={468348,13457,1,7},
    [94319]={468350,9233,1,3},
    [94320]={468352,9088,1,3},
    [94321]={468354,13513,1,7},
    [94322]={468356,3387,1,3},
    [94323]={468358,18253,1,7},
    [94324]={468360,246948,1,3},
    [94325]={468362,12417,1,7},
    [94326]={468364,12416,1,7},
    [94327]={468366,7929,1,7},
    [94328]={468368,7969,1,3},
    [94329]={468370,12422,1,3},
    [94330]={468372,20549,1,7},
    [94331]={468374,12775,1,7},
    [94332]={468376,15872,1,7},
    [94333]={468378,7947,1,7},
    [94334]={468380,16023,1,3},
    [94335]={468382,10504,1,3},
    [94336]={468384,15996,1,7},
    [94337]={468386,18645,1,7},
    [94338]={468388,18587,1,3},
    [94339]={468390,18232,1,3},
    [94340]={468392,18631,1,7},
    [94341]={468394,10548,1,7},
    [94342]={468396,21277,1,7},
    [94343]={468398,15087,1,7},
    [94344]={468400,18258,1,3},
    [94345]={468402,15053,1,3},
    [94346]={468404,15094,1,7},
    [94347]={468406,15084,1,7},
    [94348]={468408,15075,1,7},
    [94349]={468410,15080,1,7},
    [94350]={468412,15092,1,7},
    [94351]={468414,15071,1,3},
    [94352]={468416,14130,1,7},
    [94353]={468418,14046,1,7},
    [94354]={468420,13864,1,7},
    [94355]={468422,10036,1,7},
    [94356]={468424,14108,1,3},
    [94357]={468426,22251,1,7},
    [94358]={468428,10025,1,3},
    [94359]={468430,14141,1,3},
    [94360]={468432,21340,1,7},
    [99191]={479591,2592,60,7},
    [99192]={479592,4306,60,7},
    [99193]={479594,4338,60,3},
    [99194]={479597,14047,60,3},
    [99196]={479599,2592,60,7},
    [99197]={479600,4306,60,3},
    [99198]={479601,4338,60,3},
    [99199]={479602,14047,60,7},
}
lifecycle.bankClothNames={[2592]="Wool Cloth",[4306]="Silk Cloth",[4338]="Mageweave Cloth",[14047]="Runecloth"}
lifecycle.bankBuildBits={[71139]=1,[71309]=2,[71346]=4}
-- Exact authored food, recipe and trade hand-ins, not generic drop odds or Writs.
-- Efficient Games Forever b71346 enUS quest templates (CC BY 4.0);
-- 6870e125d9e7f0b19f3a300e18d5bc9f1edea639. Native match never reserves stock.
lifecycle.bankOrdinaryProfiles={
    [22]={1,40,"Goretusk Liver Pie","ffffffffffffffff",{{380107,723,8,"Goretusk Liver",0}}},
    [38]={1,40,"Westfall Stew","ffffffffffffffff",{{380058,729,3,"Stringy Vulture Meat",0},{380059,730,3,"Murloc Eye",1},{380060,731,3,"Goretusk Snout",2},{380061,732,3,"Okra",3}}},
    [92]={1,44,"Redridge Goulash","ffffffffffffffff",{{380896,2296,5,"Great Goretusk Snout",0},{380897,1080,5,"Tough Condor Meat",1},{380898,1081,5,"Crisp Spider Meat",2}}},
    [93]={1,10,"Dusky Crab Cakes","ffffffffffffffff",{{380143,2251,6,"Gooey Spider Leg",0}}},
    [317]={1,1,"Stocking Jetsteam","ffffffffffffffff",{{380195,769,4,"Chunk of Boar Meat",0},{380196,6952,2,"Thick Bear Fur",1}}},
    [2758]={1,0,"The Origins of Smithing","ffffffffffffffff",{{381140,6040,6,"Golden Scale Bracers",0}}},
    [2761]={0,0,"Smelt On, Smelt Off","ffffffffffffffff",{{381710,3575,40,"Iron Bar",0},{381711,3860,40,"Mithril Bar",1}}},
    [2762]={0,0,"The Great Silver Deceiver","ffffffffffffffff",{{381877,3860,40,"Mithril Bar",0},{381878,6037,5,"Truesilver Bar",1}}},
    [2763]={0,0,"The Art of the Imbue","ffffffffffffffff",{{381624,3860,40,"Mithril Bar",0},{381625,3864,4,"Citrine",1}}},
    [2771]={0,0,"A Good Head On Your Shoulders","ffffffffffffffff",{{381723,7931,2,"Mithril Coif",0},{381724,7928,1,"Ornate Mithril Shoulders",1}}},
    [2772]={0,0,"The World At Your Feet","ffffffffffffffff",{{381809,7933,2,"Heavy Mithril Boots",0},{381810,7926,1,"Ornate Mithril Pants",1}}},
    [2773]={0,0,"The Mithril Kid","ffffffffffffffff",{{380074,7930,2,"Heavy Mithril Breastplate",0},{380075,7927,1,"Ornate Mithril Gloves",1}}},
    [4161]={1,0,"Recipe of the Kaldorei","ffffffffffffffff",{{382372,5465,7,"Small Spider Leg",0}}},
    [5141]={1,0,"Dragonscale Leatherworking","ffffffffffffffff",{{382222,8203,2,"Tough Scorpid Breastplate",0},{382223,8204,2,"Tough Scorpid Gloves",1},{382224,8165,10,"Worn Dragonscale",2}}},
    [5143]={1,0,"Tribal Leatherworking","ffffffffffffffff",{{381666,8211,1,"Wild Leather Vest",0},{381667,8214,1,"Wild Leather Helmet",1}}},
    [5144]={1,0,"Elemental Leatherworking","ffffffffffffffff",{{382112,7077,2,"Heart of Fire",0},{382113,7079,2,"Globe of Water",1},{382114,7075,2,"Core of Earth",2},{382115,7081,2,"Breath of Wind",3}}},
    [5145]={2,0,"Dragonscale Leatherworking","ffffffffffffffff",{{381605,8203,2,"Tough Scorpid Breastplate",0},{381606,8204,2,"Tough Scorpid Gloves",1},{381607,8165,10,"Worn Dragonscale",2}}},
    [5146]={2,0,"Elemental Leatherworking","ffffffffffffffff",{{381786,7077,2,"Heart of Fire",0},{381787,7079,2,"Globe of Water",1},{381788,7075,2,"Core of Earth",2},{381789,7081,2,"Breath of Wind",3}}},
    [5148]={2,0,"Tribal Leatherworking","ffffffffffffffff",{{381703,8211,1,"Wild Leather Vest",0},{381704,8214,1,"Wild Leather Helmet",1}}},
    [5283]={1,0,"The Art of the Armorsmith","ffffffffffffffff",{{381947,7937,4,"Ornate Mithril Helm",0},{381948,7936,2,"Ornate Mithril Boots",1},{381949,7935,1,"Ornate Mithril Breastplate",2}}},
    [5302]={2,0,"The Way of the Weaponsmith","ffffffffffffffff",{{383047,3853,4,"Moonsteel Broadsword",0},{383048,3855,4,"Massive Iron Axe",1},{383049,7941,2,"Heavy Mithril Axe",2},{383050,7945,2,"Big Black Mace",3}}},
    [80241]={1,0,"The Origins of Smithing","ffffffffffffffff",{{447568,6040,6,"Golden Scale Bracers",0}}},
    [86776]={1,38,"Ingredients for the Forge","55155555b1354c4d",{{476974,2841,10,"Bronze Bar",1}}},
    [92109]={1,40,"My First Alchemy Set","55155555b1354c4d",{{464212,3371,5,"Empty Vial",0},{464213,2447,5,"Peacebloom",1},{464214,765,5,"Silverleaf",2}}},
    [92433]={1,616,"Now We're Cooking","55155555b1354c4d",{{464701,250065,6,"Savory Stag Sliders",0}}},
    [94974]={2,16842,"Key Ingredients","aa2aaaaa4e0ab3b2",{{469488,4304,4,"Thick Leather",1},{469487,3575,12,"Iron Bar",0}}},
    [94981]={1,16842,"Key Ingredients","55155555b1354c4d",{{469516,4304,4,"Thick Leather",1},{469517,3575,12,"Iron Bar",0}}},
    [95982]={0,16591,"Not My Circus","ffffffffffffffff",{{471736,274971,10,"Briny Seafood Stew",1}}},
    [97119]={2,616,"Now We're Cooking","aa2aaaaa4e0ab3b2",{{475123,250065,6,"Savory Stag Sliders",0}}},
}
function lifecycle.bankReadQuantity(value)
    return is(value,"number") and value>=0 and value<2^53 and value%1==0 and value or nil
end
function lifecycle.bankTurnInHint(row,o,item)
    local p=lifecycle.bankTurnInProfiles[row.id]
    if not p or item and p[2]~=item or row.partyOnly or lifecycle.bankCountPass==nil then return end
    item=p[2]
    local locale=call(GetLocale)
    if not is(locale,"string") or locale~="enUS" and locale~="enGB" then return end
    local version,build=call(GetBuildInfo)
    local bit=(is(build,"string") or id(build)) and lifecycle.bankBuildBits[tonumber(build)]
    if not is(version,"string") or version~="1.60.1" or not bit or math.floor(p[4]/bit)%2~=1 then return end
    local q=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[row.id]
    local title=call(Q.GetTitleForQuestID,row.id)
    if not q or not is(title,"string") or q[9]~=row.title or title~=q[9] then return end
    if q[5]~="ffffffffffffffff" then
        local faction=call(UnitFactionGroup,"player")
        local _,_,race=call(UnitRace,"player")
        local side=is(faction,"string") and (faction=="Alliance" and 1 or faction=="Horde" and 2)
        if not side or not id(race) or call(AT.QuestCatalogRaceAllows,q[5],race,side)~=true then return end
    end
    local expected=p[5] or lifecycle.bankClothNames[item] or q[9]:match("^Craftsman's Writ: (.+)$")
    if not expected then return end
    local caption,record,need=lifecycle.vendorObjectiveProof(row.id,o,item,expected)
    if not caption or need~=p[3] or record and record~=p[1] then return end
    -- Bank is useful only when the native progress and carried counts agree.
    -- If the native snapshot is delayed, unknown, or counts a different
    -- storage scope, leave the original quest guidance entirely untouched.
    local have=lifecycle.bankReadQuantity(field(o,"numFulfilled"))
    if not have or have>=need or not lifecycle.currentVendorQuest(row.id) then return end
    local count,scope=lifecycle.bankStockForMissing(item,have)
    if count then return ("Bank stock: %d (%s) · retrieve first"):format(count,scope) end
end

function lifecycle.bankOrdinaryTurnInHint(row,o,item,list)
    local p=lifecycle.bankOrdinaryProfiles[row.id]
    if not p or row.partyOnly or lifecycle.bankCountPass==nil
        or not is(list,"table") or #list<1 or #list>16 or field(o,"finished")~=false then return end
    local locale=call(GetLocale)
    local version,build=call(GetBuildInfo)
    if (locale~="enUS" and locale~="enGB") or version~="1.60.1"
        or not (is(build,"string") or id(build)) or tonumber(build)~=71346 then return end
    local faction=call(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side or p[1]~=0 and p[1]~=side then return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[row.id]
    if not def or def[3]~=p[2] or def[5]~=p[4]
        or row.title~=p[3] or def[9]~=p[3] or call(Q.GetTitleForQuestID,row.id)~=p[3] then return end
    if p[4]~="ffffffffffffffff" then
        local _,_,race=call(UnitRace,"player")
        if not id(race) or call(AT.QuestCatalogRaceAllows,p[4],race,side)~=true then return end
    end
    local exact,have
    for _,r in ipairs(p[5]) do
        if not item or item==r[2] then
            local caption,record,need,count=lifecycle.vendorObjectiveProof(row.id,o,r[2],r[4],true)
            if caption and need==r[3] and (not record or record==r[1]) then
                if exact then return end
                exact,have=r,count
            end
        end
    end
    if not exact or not lifecycle.bankReadQuantity(field(o,"numFulfilled"))
        or not lifecycle.bankReadQuantity(field(o,"numRequired")) then return end
    for _,key in ipairs({"typeID","typeId","storageIndex"}) do
        local found=o[key]
        if not ordinary(found) or found~=nil and found~=(key=="storageIndex" and exact[5] or 1) then return end
    end
    local matches=0
    for _,other in ipairs(list) do
        if not is(other,"table") then return end
        local text=field(other,"text")
        local label=is(text,"string") and dropName(text:gsub("|Hitem:[^|%s]+|h%[([^%]]+)%]|h","%1"))
        local rec,valid=lifecycle.overflowRecord(other)
        if other==o or rec==exact[1] or label and label:lower()==exact[4]:lower()
            and field(other,"type")=="item" then
            if not valid then return end
            matches=matches+1
        end
    end
    if matches~=1 or call(Q.IsOnQuest,row.id)~=true or call(Q.ReadyForTurnIn,row.id)~=false then return end
    local index=call(Q.GetLogIndexForQuestID,row.id)
    local info=id(index) and call(Q.GetInfo,index)
    if field(info,"questID")~=row.id or field(info,"title")~=p[3]
        or not (ordinary(info.isHidden) and (info.isHidden==nil or info.isHidden==false))
        or not lifecycle.supplementalToolStillActive(row.id,info) then return end
    if type(Q.IsQuestFlaggedCompleted)~="function" then return end
    local ok,paid=pcall(Q.IsQuestFlaggedCompleted,row.id)
    if not ok or not ordinary(paid) or (paid~=false and paid~=0) then return end
    local stored,scope=lifecycle.bankStockForMissing(exact[2],have)
    if not stored then return end
    local left=exact[3]-have-stored
    return ("Bank stock: %d (%s) · retrieve first"):format(stored,scope)
        ..(left>0 and (" · %d still missing"):format(left) or "")
end

-- Keep one native bank/bag lookup per item per render across both display
-- layers. A different gear/material requirement cannot reserve shared stock.
function lifecycle.bankStockForMissing(item,have,verifiedCarried)
    lifecycle.bankInterest=true
    local getCount=C_Item and C_Item.GetItemCount
    if type(getCount)~="function" then return end
    local cache=lifecycle.bankCountPass
    if not cache then cache={};lifecycle.bankCountPass=cache end
    local state=cache[item]
    if not state then
        state={carried=lifecycle.bankReadQuantity(verifiedCarried)
            or lifecycle.bankReadQuantity(call(getCount,item,false,false,false,false))}
        cache[item]=state
    end
    if state.carried~=have then return end
    if not state.checkedBank then
        state.checkedBank=true
        local total=lifecycle.bankReadQuantity(call(getCount,item,true,false,false,false))
        if total and total>have then state.banked=total-have end
    end
    if state.banked then
        local scope=lifecycle.bankOpen and "shared" or "last known, shared"
        return state.banked,scope
    end
end

-- Native Forever b71346 two-item Craftsman's Writs. The exact original
-- document and the goods are separate requirements. These are not the
-- sealed packs or historical Argent Dawn writs.
lifecycle.writDeliveryProfiles={
    [94004]={468047,468048,3391,1},[94212]={468131,468132,3383,1},[94213]={468133,468134,3385,1},
    [94214]={468139,468140,6048,1},[94215]={468141,468142,5634,1},[94216]={468143,468144,3390,1},
    [94217]={468145,468146,3388,1},[94218]={468147,468148,8951,1},[94219]={468149,468150,5996,1},
    [94220]={468151,468152,5540,1},[94221]={468153,468154,11128,1},[94222]={468155,468156,5541,1},
    [94223]={468157,468158,15869,1},[94224]={468159,468160,3491,1},[94225]={468161,468162,2865,1},
    [94226]={468163,468164,3485,1},[94227]={468165,468166,3848,1},[94228]={468167,468168,3484,1},
    [94229]={468169,468170,5507,1},[94230]={468171,468172,4384,1},[94231]={468173,468174,4383,1},
    [94232]={468175,468176,4381,1},[94233]={468177,468178,6712,1},[94234]={468179,468180,4373,1},
    [94235]={468181,468182,7506,1},[94236]={468183,468184,4380,1},[94237]={468185,468186,8069,200},
    [94238]={468187,468188,18662,1},[94240]={468191,468192,7349,1},[94241]={468193,468194,2317,1},
    [94242]={468195,468196,7358,1},[94243]={468197,468198,7371,1},[94244]={468199,468200,4252,1},
    [94245]={468201,468202,4254,1},[94246]={468203,468204,7284,1},[94247]={468205,468206,5766,1},
    [94248]={468207,468208,6263,1},[94249]={468209,468210,7048,1},[94250]={468211,468212,4245,1},
    [94251]={468213,468214,4317,1},[94252]={468215,468216,4313,1},[94253]={468217,468218,10048,1},
    [94254]={468219,468220,6264,1},[94255]={468221,468222,4321,1},[94256]={468223,468224,6050,1},
    [94258]={468227,468228,4623,1},[94259]={468229,468230,6052,1},[94262]={468235,468236,3827,1},
    [94263]={468237,468238,6049,1},[94264]={468239,468240,3824,1},[94265]={468241,468242,9061,1},
    [94266]={468243,468244,8949,1},[94268]={468247,468248,7922,1},[94270]={468251,468252,6041,1},
    [94271]={468253,468254,7928,1},[94272]={468255,468256,7942,1},[94273]={468257,468258,3853,1},
    [94274]={468259,468260,3837,1},[94275]={468261,468262,7964,1},[94276]={468263,468264,7943,1},
    [94278]={468267,468268,9366,1},[94280]={468271,468272,4396,1},[94281]={468273,468274,4392,1},
    [94282]={468275,468276,4393,1},[94283]={468277,468278,4395,1},[94284]={468279,468280,10501,1},
    [94285]={468281,468282,10560,1},[94286]={468283,468284,4852,1},[94287]={468285,468286,10500,1},
    [94289]={468289,468290,10498,1},[94290]={468291,468292,11590,1},[94291]={468293,468294,16005,1},
    [94292]={468295,468296,8174,1},[94293]={468297,468298,5965,1},[94294]={468299,468300,7378,1},
    [94295]={468301,468302,8214,1},[94296]={468303,468304,8210,1},[94297]={468305,468306,8217,1},
    [94299]={468309,468310,8192,1},[94300]={468311,468312,8201,1},[94302]={468315,468316,8189,1},
    [94303]={468317,468318,8218,1},[94304]={468319,468320,10050,1},[94306]={468323,468324,7063,1},
    [94307]={468325,468326,10004,1},[94309]={468329,468330,4329,1},[94310]={468331,468332,9998,1},
    [94312]={468335,468336,10052,1},[94313]={468337,468338,10008,1},[94315]={468341,468342,7061,1},
    [94316]={468343,468344,9224,1},[94318]={468347,468348,13457,1},[94319]={468349,468350,9233,1},
    [94321]={468353,468354,13513,1},[94323]={468357,468358,18253,1},[94325]={468361,468362,12417,1},
    [94326]={468363,468364,12416,1},[94327]={468365,468366,7929,1},[94328]={468367,468368,7969,1},
    [94329]={468369,468370,12422,1},[94330]={468371,468372,20549,1},[94331]={468373,468374,12775,1},
    [94332]={468375,468376,15872,1},[94333]={468377,468378,7947,1},[94334]={468379,468380,16023,1},
    [94336]={468383,468384,15996,1},[94337]={468385,468386,18645,1},[94340]={468391,468392,18631,1},
    [94341]={468393,468394,10548,1},[94342]={468395,468396,21277,1},[94343]={468397,468398,15087,1},
    [94344]={468399,468400,18258,1},[94346]={468403,468404,15094,1},[94347]={468405,468406,15084,1},
    [94348]={468407,468408,15075,1},[94349]={468409,468410,15080,1},[94350]={468411,468412,15092,1},
    [94352]={468415,468416,14130,1},[94353]={468417,468418,14046,1},[94354]={468419,468420,13864,1},
    [94355]={468421,468422,10036,1},[94356]={468423,468424,14108,1},[94357]={468425,468426,22251,1},
    [94358]={468427,468428,10025,1},[94359]={468429,468430,14141,1},[94360]={468431,468432,21340,1},
}
function lifecycle.writDelivery(row,list)
    local qid=row.id
    local p=lifecycle.writDeliveryProfiles[qid]
    if not p or row.partyOnly or not Q then return end
    local version,build=call(GetBuildInfo)
    local locale=call(GetLocale)
    if not is(version,"string") or version~="1.60.1" or not (is(build,"string") or id(build))
        or tonumber(build)~=71346 or not is(locale,"string") or locale~="enUS" and locale~="enGB" then return end
    local prefix="Craftsman's Writ: "
    local q=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local title=call(Q.GetTitleForQuestID,qid)
    local owned=call(Q.IsOnQuest,qid)
    if not q or q[3]~=16941 or q[5]~="ffffffffffffffff" or not is(title,"string")
        or title~=row.title or title~=q[9] or title:sub(1,#prefix)~=prefix or #title>180
        or not is(owned,"boolean") or not owned then return end
    local side=call(UnitFactionGroup,"player")
    if not is(side,"string") or side~="Alliance" and side~="Horde" then return end
    local log=call(Q.GetLogIndexForQuestID,qid)
    local info=id(log) and call(Q.GetInfo,log)
    if field(info,"questID")~=qid or field(info,"title")~=title then return end
    for _,key in ipairs({"isHeader","isHidden"}) do
        local v=info[key]
        if not ordinary(v) or v~=nil and (not is(v,"boolean") or v) then return end
    end
    for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted"}) do
        local reader=Q[key]
        if type(reader)=="function" then
            local ok,v=pcall(reader,qid)
            if not ok or not ordinary(v) or v~=nil and v~=false and v~=0 then return end
        elseif reader~=nil then return end
    end

    local document=qid==94004 and 264011 or qid+169800
    local needs=q[10]
    if not is(needs,"table") or #needs~=2 then return end
    local seenDocument,seenGoods
    for _,r in ipairs(needs) do
        if not is(r,"table") or r[1]~=2 then return end
        if r[2]==document and r[3]==1 and not seenDocument then seenDocument=true
        elseif r[2]==p[3] and r[3]==p[4] and not seenGoods then seenGoods=true
        else return end
    end
    if not seenDocument or not seenGoods then return end
    if row.complete then list=call(Q.GetQuestObjectives,qid) end
    if not is(list,"table") or #list~=2 then return end
    local docHave,goodsHave,documentObjective
    local bankIdentity=true
    local firstSlot=qid==94004 and 2 or 0
    local goodsName=AT.ForeverQuestItemNames and AT.ForeverQuestItemNames[p[3]] or title:sub(#prefix+1)
    for _,o in ipairs(list) do
        if not is(o,"table") then return end
        for _,key in ipairs({"hidden","isHidden","isLocked","isAvailable"}) do
            local v=o[key]
            if not ordinary(v) or v~=nil and (not is(v,"boolean") or v==(key~="isAvailable")) then return end
        end
        for _,key in ipairs({"typeId","typeID"}) do
            local v=o[key]
            if not ordinary(v) or v~=nil and v~=1 then return end
        end
        local exact,record,need,have=lifecycle.vendorObjectiveProof(qid,o,document,title,true)
        local expectedSlot
        if exact and need==1 and (not record or record==p[1]) and docHave==nil then
            docHave,documentObjective=have,o
            expectedSlot=firstSlot
        else
            exact,record,need,have=lifecycle.vendorObjectiveProof(qid,o,p[3],goodsName,true)
            if not exact or need~=p[4] or record and record~=p[2] or goodsHave~=nil then return end
            goodsHave=have
            expectedSlot=firstSlot+1
        end
        for _,key in ipairs({"storageIndex","objectiveStorageIndex"}) do
            local slot=o[key]
            if not ordinary(slot) or slot~=nil and (not is(slot,"number") or slot~=expectedSlot) then
                bankIdentity=false
            end
        end
    end
    if docHave==nil or goodsHave==nil then return end
    local raw=call(C_Item and C_Item.GetItemCount,document,false,false,false,false)
    local bags=lifecycle.bankReadQuantity(raw)
    local missing=docHave==0 and bags==0
    -- The goods and the original document are separate item IDs. Do not infer
    -- that a writ is in the bank from cached progress or the goods' inventory.
    -- The native personal-bank count is live only while the bank is open.
    local bankHint
    if missing and bankIdentity and lifecycle.bankCountPass~=nil
        and field(documentObjective,"finished")==false
        and call(Q.IsFailed,qid)==false and call(Q.IsQuestDisabledForSession,qid)==false
        and call(Q.IsQuestFlaggedCompleted,qid)==false then
        local stored=lifecycle.bankStockForMissing(document,0,bags)
        if stored then
            bankHint=lifecycle.bankOpen and "Matching writ in your bank. Retrieve it for delivery."
                or "Matching writ last seen in your bank. Check there before replacing it."
        end
    end
    if row.complete then
        -- Preserve the stock Ready header and its normal turn-in marker.
        -- The checklist adds a caution only when both live reads agree.
        if missing then return bankHint or "Writ missing from bags. Bring the matching document for normal delivery." end
        return
    end
    local hint=bankHint or missing and "Writ missing from bags. Bring the matching document for normal delivery."
        or docHave>0 and bags and bags>0 and "Writ in bags. Keep it for delivery."
        or "Bring the matching writ for normal delivery."
    local m,x,y=call(Q.GetNextWaypoint,qid)
    if outdoorPointInZone(m,x,y,m) then
        local name=mapName(m)
        if is(name,"string") and #name>0 and #name<=96 and name:find("%S") and not name:find("[|%c]") then
            return hint,"WoW quest marker: "..name
        end
    end
    return hint
end

-- Exact current quest-objective landmarks from Efficient Games Forever
-- templates (CC BY 4.0), fixed revision 4168be383450c5ffe20ee12fbcd751c2c7ba6c65.
-- Only directions from the native Nightmare Incursion text; no coords, path,
-- drop estimates, source actor IDs, or assumptions about layer entry.
-- objective ID, item, required quantity, build mask (71139/71309/71346),
-- exact stock caption, native quest title, paraphrased local directions.
-- The last flag marks revalidated/added b71346 item work from current quest
-- templates (Efficient Games, CC BY 4.0, d74e924305bd6b602a99ee6973e0d3b0c6b6ea89).
-- Gathering text describes what the quest asks; it never checks skill or routes.
lifecycle.incursionLandmarkProfiles={
    [81733]={448719,219776,1,7,"Intelligence Report: Vul'gol Ogre Mound","Duskwood Mission IV: Ogre Intelligence","Speak to Dreamwarden Thalinar deep inside the Vul'gol Ogre Mound.",true},
    [81734]={448720,219778,1,7,"Intelligence Report: Rotting Orchard","Duskwood Mission V: Worgen Intelligence","Speak to Dreamwarden Dorilar in the Rotting Orchard barn.",true},
    [81735]={448722,219803,1,7,"Intelligence Report: Yorgen Farmstead","Duskwood Mission VI: Dragon Intelligence","Speak to Dreamwarden Amalia in the Yorgen Farmstead farmhouse.",true},
    [81736]={448723,219404,1,7,"Shadowscythe","Duskwood Mission VII: Recover Shadowscythe","Search upstairs in the Rotting Orchard farmhouse for the Shadowscythe."},
    [81737]={448725,219405,1,7,"Ogre Magi Text","Duskwood Mission VIII: Recover Ogre Magi text","Search inside the Vul'gol Ogre Mound for the Ogre Magi Text."},
    [81738]={448726,219406,1,7,"Unhatched Green Dragon Egg","Duskwood Mission IX: Recover Dragon Egg","Look by the large stump in the Yorgen Farmstead fields for the dragon egg."},
    [81771]={448806,219924,1,1,"Intelligence Report: Forest Song","Ashenvale Mission IV: Dragon Intelligence","Meet Dreamwarden Ellodar on the bridge to Forest Song's ancient tower."},
    [81772]={448807,219925,1,5,"Intelligence Report: Satyrnaar","Ashenvale Mission V: Satyr Intelligence","Meet Dreamwarden Mandoran at Satyrnaar's ritual circle.",true},
    [81773]={448808,219926,1,7,"Intelligence Report: Warsong Lumber Camp","Ashenvale Mission VI: Treant Intelligence","Find Dreamwarden Lanaria inside Kargathia Keep at the Warsong Lumber Camp."},
    [81774]={448809,219448,1,7,"Dreamengine","Ashenvale Mission VII: Recover Dreamengine","Recover the Dreamengine at the Warsong Lumber Camp forge.",true},
    [81775]={448810,219449,1,3,"Azsharan Prophecy","Ashenvale Mission VIII: Recover Azsharan Prophecy","Look in the small tent at Satyrnaar for the Azsharan Prophecy."},
    [81776]={448811,219447,1,3,"Dream-Touched Dragon Egg","Ashenvale Mission IX: Recover Dream-Touched Dragonegg","Look for the dragon egg at the central Forest Song ruin."},
    [81789]={448825,219928,1,7,"Intelligence Report: Agol'watha","Hinterlands Mission IV: Dragon Intelligence","Meet Dreamwarden Laninar at the Agol'watha archway."},
    [81817]={448855,219937,1,7,"Intelligence Report: Shaol'watha","Hinterlands Mission V: Turtle Intelligence","Find Dreamwarden Sanathel behind the drum in Shaol'watha."},
    [81820]={448857,219938,1,7,"Intelligence Report: Skulk Rock","Hinterlands Mission VI: Moonkin Intelligence","Find Dreamwarden Valori by the underground lake inside Skulk Rock."},
    [81826]={448864,219488,1,3,"Star-Touched Dragonegg","Hinterlands Mission VII: Recover Star-Touched Dragonegg","Look for the dragon egg in the central hut at Agol'wath."},
    [81830]={448869,219490,1,7,"Elunar Relic","Hinterlands Mission VIII: Recover Elunar Relic","Search the high ledge inside Skulk Rock for the Elunar Relic.",true},
    [81832]={448871,219491,1,3,"Dreampearl","Hinterlands Mission IX: Recover Dreampearl","Look for the Dreampearl at a snake fountain in Shaol'watha."},
    [81858]={448907,219957,1,7,"Intelligence Report: Oneiros","Feralas Mission IV: Dragon Intelligence","Find Dreamwarden Sheldryn at the southernmost ruins in Oneiros.",true},
    [81859]={448908,219958,1,7,"Intelligence Report: Twin Colossals","Feralas Mission V: Cenarion Intelligence","Meet Dreamwarden Gorlas near the Twin Colossals waterfall."},
    [81860]={448914,219959,1,7,"Intelligence Report: Ruins of Ravenwind","Feralas Mission VI: Harpy Intelligence","Find Dreamwarden Anadelle at the broken gazebo in the Ruins of Ravenwind."},
    [81861]={448916,219520,1,7,"Moonglow Dragonegg","Feralas Mission VII: Recover Moonglow Dragonegg","Look for the Moonglow Dragonegg at the Oneiros gazebo."},
    [81863]={448920,219519,1,7,"Mad Keeper's Notes","Feralas Mission VIII: Recover Keeper's Notes","Find the notes on the east slope of the western Twin Colossal.",true},
    [81864]={448923,219518,1,7,"Harpy Screed","Feralas Mission IX: Recover Harpy Screed","Search the southwestern gazebo in the Ruins of Ravenwind for the Harpy Screed."},
    [81739]={448727,219399,10,4,"Nightmare Moss","Duskwood Mission X: Nightmare Moss","Enter through the Twilight Grove portal. Ask an herbalist to help gather Nightmare Moss inside.",true},
    [81741]={448729,219402,10,4,"Dream-Touched Dragonscale","Duskwood Mission XII: Dream-Touched Dragonscale","Enter through the Twilight Grove portal. Ask a skinner to help gather scales from dragonkin inside.",true},
    [81779]={448814,219446,10,4,"Dream-Infused Dragonscale","Ashenvale Mission XII: Dream-Infused Dragonscale","Enter through the Bough Shadow portal. Ask a skinner to help gather scales from dragonkin inside.",true},
    [81833]={448872,219454,10,4,"Star Lotus","Hinterlands Mission X: Star Lotus","Enter through the Seradane portal. Ask an herbalist to help gather Star Lotus inside.",true},
    [81834]={448873,219486,10,4,"Starsilver Ore","Hinterlands Mission XI: Starsilver Ore","Enter through the Seradane portal. Ask a miner to help gather Starsilver Ore inside.",true},
    [81835]={448874,219487,10,4,"Starshell","Hinterlands Mission XII: Starshells","Enter through the Seradane portal. Ask a skinner to help gather shells from the giant turtles inside.",true},
    [81865]={448924,219514,10,4,"Moonroot","Feralas Mission X: Moonroot","Enter through the Dream Bough portal. Ask an herbalist to help gather Moonroot inside.",true},
}
lifecycle.incursionLandmarkBuildBits={[71139]=1,[71309]=2,[71346]=4}
function lifecycle.incursionItemLandmark(row,o,item,objectives)
    local p=lifecycle.incursionLandmarkProfiles[row.id]
    if not p or row.partyOnly or item and item~=p[2] or #objectives~=1 then return end
    local locale=call(GetLocale)
    if not is(locale,"string") or locale~="enUS" and locale~="enGB" then return end
    local version,build=call(GetBuildInfo)
    local bit=(is(build,"string") or id(build)) and lifecycle.incursionLandmarkBuildBits[tonumber(build)]
    if not is(version,"string") or version~="1.60.1" or not bit or math.floor(p[4]/bit)%2~=1 then return end
    if bit==4 and p[8] then
        local side,held=call(UnitFactionGroup,"player"),call(Q and Q.IsOnQuest,row.id)
        if not is(side,"string") or (side~="Alliance" and side~="Horde")
            or not is(held,"boolean") or not held or not is(o,"table") then return end
        local index=call(Q.GetLogIndexForQuestID,row.id)
        local info=id(index) and call(Q.GetInfo,index)
        if field(info,"questID")~=row.id or field(info,"title")~=p[6] then return end
        for _,k in ipairs({"isHidden","isHeader"}) do
            if not ordinary(info[k]) or (info[k]~=nil and info[k]~=false) then return end
        end
        for _,k in ipairs({"isHidden","hidden","isLocked","isAvailable"}) do
            local state=o[k]
            if not ordinary(state) or state~=nil and (not is(state,"boolean") or state==(k~="isAvailable")) then return end
        end
    end
    local title=call(Q and Q.GetTitleForQuestID,row.id)
    if row.title~=p[6] or not is(title,"string") or title~=p[6] then return end
    local caption,record,need=lifecycle.vendorObjectiveProof(row.id,o,p[2],p[5])
    if not caption or need~=p[3] or record and record~=p[1] then return end
    for _,key in ipairs({"typeID","typeId"}) do
        local v=o[key]
        if not ordinary(v) or v~=nil and v~=1 then return end
    end
    if not lifecycle.currentVendorQuest(row.id) then return end
    return "Nightmare Incursion · "..p[7]
end

-- Native dungeon collection roles from Efficient Games (CC BY 4.0) Forever
-- quest templates at revision 4168be383450c5ffe20ee12fbcd751c2c7ba6c65.
-- Soran'ruk uses the very same actors already verified by the existing
-- Nexus Quest source controls. Other encounter/wing wording follows the
-- exact native objective text. No new encounter IDs or route locations.
lifecycle.dungeonCollectionRoles={
    [1740]={title="The Orb of Soran'ruk",mask="ffffffffffffffff",rubbing=false,count=2,rows={
        ["Soran'ruk Fragment"]={381678,6914,3,"Source · Blackfathom Deeps · Twilight Acolytes."},
        ["Large Soran'ruk Fragment"]={381679,6915,1,"Source · Shadowfang Keep · Shadowfang Darksouls."},
    }},
    [95748]={title="The Gurubashi Legends of Old",mask="aa2aaaaa4e0ab3b2",rubbing=true,count=1,rows={
        ["The Third Troll Legend"]={471188,2007,1,"Rubbing · Use hide and charcoal on Fall of Gurubashi in the coastal ruins north of Vile Reef."},
    }},
    [95775]={title="The Drowned City",mask="aa2aaaaa4e0ab3b2",rubbing=true,count=4,rows={
        ["The First Tablet of I'lalai"]={471250,270308,1,"Rubbings · Use hide and charcoal on the remaining tablets in the Drowned City."},
        ["The Second Tablet of I'lalai"]={471251,270309,1,"Rubbings · Use hide and charcoal on the remaining tablets in the Drowned City."},
        ["The Third Tablet of I'lalai"]={471252,270310,1,"Rubbings · Use hide and charcoal on the remaining tablets in the Drowned City."},
        ["The Fourth Tablet of I'lalai"]={471253,270311,1,"Rubbings · Use hide and charcoal on the remaining tablets in the Drowned City."},
    }},
    [95787]={title="Take Two With Water",mask="55155555b1354c4d",rubbing=true,count=4,rows={
        ["The First Tablet of I'lalai"]={471355,270308,1,"Rubbings · Use hide and charcoal on the remaining tablets in the Drowned City."},
        ["The Second Tablet of I'lalai"]={471356,270309,1,"Rubbings · Use hide and charcoal on the remaining tablets in the Drowned City."},
        ["The Third Tablet of I'lalai"]={471357,270310,1,"Rubbings · Use hide and charcoal on the remaining tablets in the Drowned City."},
        ["The Fourth Tablet of I'lalai"]={471358,270311,1,"Rubbings · Use hide and charcoal on the remaining tablets in the Drowned City."},
    }},
    [96075]={title="In Demand - Blackrock Legal Records",mask="ffffffffffffffff",rubbing=false,count=3,rows={
        ["Nefarion's Remit"]={472093,272017,1,"Source · Upper Blackrock Spire · General Drakkisath."},
        ["Overseer's License"]={472094,272018,1,"Source · Lower Blackrock Spire · Overlord Wyrmthalak."},
        ["Bronzebeard Wedding Contract"]={472095,272019,1,"Source · Blackrock Depths · Emperor Thaurissan."},
    }},
    [96076]={title="In Demand - Ancient Elven Curiosities",mask="ffffffffffffffff",rubbing=false,count=3,rows={
        ["Felvine Seed"]={472097,272020,1,"Source · Dire Maul East · Alzzin the Wildshaper."},
        ["Ancient Memento"]={472099,272021,1,"Source · Dire Maul West · Prince Tortheldrin."},
        ["Earthstone Diamond Pinky Ring"]={472098,272022,1,"Source · Dire Maul North · King Gordok."},
    }},
    [96087]={title="In Demand - Plague Records",mask="ffffffffffffffff",rubbing=false,count=3,rows={
        ["Headmaster's Records"]={472147,272023,1,"Source · Scholomance · Darkmaster Gandling."},
        ["Grain Shipment Records"]={472148,272024,1,"Source · Stratholme · Baron Rivendare."},
        ["Dathrohan's Correspondence"]={472149,272025,1,"Wing · Scarlet Bastion, Stratholme."},
    }},
    [96088]={title="In Demand - Titan Relics",mask="ffffffffffffffff",rubbing=false,count=3,rows={
        ["Ysera's Tear"]={472150,272026,1,"Source · Sunken Temple · Shade of Eranikus."},
        ["Mark of Xavius"]={472151,272027,1,"Source · Blackmaw Hold · Varrox Bleakhoof."},
        ["Freya's Sigil"]={472152,272028,1,"Source · Shaper's Terrace · Nanaya."},
    }},
}
function lifecycle.dungeonCollectionRole(row,o,item,list)
    local p=lifecycle.dungeonCollectionRoles[row.id]
    if not p or row.partyOnly or #list~=p.count then return end
    local label=dropName(field(o,"text"))
    local match=label and p.rows[label]
    if not match or item and item~=match[2] then return end
    local l=call(GetLocale)
    if not is(l,"string") or l~="enUS" and l~="enGB" then return end
    local v,b=call(GetBuildInfo)
    local build=(is(b,"string") or id(b)) and tonumber(b)
    if not is(v,"string") or v~="1.60.1" or build~=71139 and build~=71309 and build~=71346 then return end
    local title=call(Q and Q.GetTitleForQuestID,row.id)
    if not is(title,"string") or title~=p.title or row.title~=p.title then return end
    if p.mask~="ffffffffffffffff" then
        local faction=call(UnitFactionGroup,"player")
        local _,_,race=call(UnitRace,"player")
        local side=is(faction,"string") and (faction=="Alliance" and 1 or faction=="Horde" and 2)
        if not side or not id(race) or call(AT.QuestCatalogRaceAllows,p.mask,race,side)~=true then return end
    end
    local signature,identity,need=lifecycle.vendorObjectiveProof(row.id,o,match[2],label)
    if not signature or identity and identity~=match[1] or need~=match[3] then return end
    for _,k in ipairs({"typeId","typeID"}) do
        local bit=o[k]
        if not ordinary(bit) or bit~=nil and bit~=1 then return end
    end
    local seen=0
    for _,other in ipairs(list) do
        if dropName(field(other,"text"))==label then
            seen=seen+1
            if seen>1 then return end
        end
    end
    if seen~=1 or not lifecycle.currentVendorQuest(row.id) then return end
    return match[4],p.rubbing
end

function lifecycle.overflowSignature(objective)
    if not is(objective,"table") or field(objective,"type")~="item" or field(objective,"finished")~=false then return end
    local label=dropName(field(objective,"text"))
    local need,have=field(objective,"numRequired"),field(objective,"numFulfilled")
    if not label or label=="" or not id(need) or not is(have,"number") or have<0 or have%1~=0 or have>=need then return end
    local record,valid=lifecycle.overflowRecord(objective)
    if valid then return label..":"..need,record end
end

function lifecycle.overflowObjective(qid,item,signature,record)
    if not Q or not id(qid) or not id(item) or not signature then return end
    local held=call(Q.IsOnQuest,qid)
    if not is(held,"boolean") or not held then return end
    local failed,disabled,ready,complete=call(Q.IsFailed,qid),call(Q.IsQuestDisabledForSession,qid),
        call(Q.ReadyForTurnIn,qid),call(Q.IsComplete,qid)
    if not (ordinary(failed) and ordinary(disabled) and ordinary(ready) and ordinary(complete))
        or failed==true or disabled==true or ready==true or ready==1 or complete==true or complete==1 then return end
    local objectives=call(Q.GetQuestObjectives,qid)
    if not is(objectives,"table") then return end
    local matched
    for i=1,math.min(32,#objectives) do
        local o=objectives[i]
        local key,identity=lifecycle.overflowSignature(o)
        if key==signature and call(AT.ResolveRankQuestObjectiveItem,qid,o,o.text)==item then
            if matched or record and identity and record~=identity then return end
            -- Reject exposed aliases in a different namespace or contradictory
            -- item IDs before calling either evidence resolver.
            local valid=true
            for _,k in ipairs(lifecycle.overflowItemIDs) do
                if not ordinary(o[k]) or (o[k]~=nil and o[k]~=item) then valid=false;break end
            end
            if valid then
                for _,k in ipairs(lifecycle.overflowForeignIDs) do
                    if not ordinary(o[k]) or o[k]~=nil then valid=false;break end
                end
            end
            if not valid then return end
            matched=o
        end
    end
    return matched,objectives
end

-- Only the existing manual combat buttons depend on this snapshot. Inspect
-- the native counter again on hover/click, never in an added timer or scan.
lifecycle.combatAliases={"npcID","npcId","creatureID","creatureId","monsterID","monsterId","objectID","objectId"}
lifecycle.combatOtherIDs={"itemID","itemId","worldObjectID","worldObjectId","gameObjectID","gameObjectId",
    "spellID","spellId","areaTriggerID","areaTriggerId"}
function lifecycle.combatSnapshot(o)
    if not is(o,"table") then return end
    local kind,label=o.type,o.text
    if not is(kind,"string") or (kind~="monster" and kind~="kill" and kind~="event")
        or not is(label,"string") or #label>240 or not ordinary(o.finished)
        or o.finished~=false and o.finished~=nil then return end
    local cap=dropName(label)
    if not cap or cap=="" then return end
    local record,valid=lifecycle.overflowRecord(o)
    if not valid then return end
    local native
    for _,key in ipairs(lifecycle.combatAliases) do
        local v=o[key]
        if not ordinary(v) or v~=nil and (not id(v) or native and native~=v) then return end
        if v~=nil then native=v end
    end
    for _,key in ipairs(lifecycle.combatOtherIDs) do
        if not ordinary(o[key]) or o[key]~=nil then return end
    end
    local have,need=o.numFulfilled,o.numRequired
    local h,n=label:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):match("(%d+)%s*/%s*(%d+)")
    h,n=tonumber(h),tonumber(n)
    if not ordinary(need) or need~=nil and (not id(need) or n and n~=need)
        or not ordinary(have) or have~=nil and (not is(have,"number") or have<0 or have%1~=0 or h and h~=have) then return end
    have,need=have or h,need or n
    if need and (not id(need) or have and have>=need) then return end
    return cap,record,native,need
end
function lifecycle.bindCombatClick(owner,item,objective,index,explicitNPC)
    owner.combatClickIndex,owner.combatClickCard,owner.combatClickRecord=nil,nil,nil
    owner.combatClickNative,owner.combatClickNeed,owner.combatClickNPC=nil,nil,nil
    local kind=field(objective,"type")
    if id(item) or not id(index) or (kind~="monster" and kind~="kill" and kind~="event") then return end
    owner.combatClickIndex=index
    owner.combatClickCard,owner.combatClickRecord,owner.combatClickNative,owner.combatClickNeed=lifecycle.combatSnapshot(objective)
    owner.combatClickNPC=id(explicitNPC) and explicitNPC or nil
end
function lifecycle.combatClickCurrent(owner,choice,includeObjective)
    local index,cap,qid=owner.combatClickIndex,owner.combatClickCard,owner.questId
    if not index then return true end -- vendor, loot, capture, dialogue unchanged
    if not cap or not lifecycle.wants() or not id(qid) then return end
    if type(Q and Q.IsOnQuest)=="function" and call(Q.IsOnQuest,qid)~=true then return end
    local function veto(v) return not ordinary(v) or v==true or v==1 end
    if veto(call(Q and Q.ReadyForTurnIn,qid)) or veto(call(Q and Q.IsFailed,qid))
        or veto(call(Q and Q.IsQuestDisabledForSession,qid)) or veto(call(Q and Q.IsComplete,qid)) then return end
    local list=call(Q and Q.GetQuestObjectives,qid)
    local o=is(list,"table") and list[index]
    local card,record,native,need=lifecycle.combatSnapshot(o)
    if card~=cap or record~=owner.combatClickRecord or native~=owner.combatClickNative
        or need~=owner.combatClickNeed then return end
    choice=choice or owner.mobName
    local expected=owner.combatClickNPC or (owner.overflowNPCs and choice and owner.overflowNPCs[choice])
    local names,ids=call(AT.GetQuestCombatSources,qid,o,o.text)
    if is(names,"table") then
        if not choice then return #names>0 end
        for _,name in ipairs(names) do
            if name==choice and (not expected or is(ids,"table") and ids[name]==expected) then
                return true,includeObjective and o or nil
            end
        end
        return
    end
    local name,npc=call(AT.GetQuestKillMobName,qid,o,o.text)
    local matched=is(name,"string") and (not choice or choice==name) and (not expected or npc==expected)
    return matched,matched and includeObjective and o or nil
end

-- The native counter and its completion bit are separate. Do not treat
-- unknown counts as fulfilled, but a source is not an active loot action
-- when the exact synchronized count is already met before the flag updates.
function lifecycle.lootClickQuota(o)
    local need,have=o.numRequired,o.numFulfilled
    if not ordinary(need) or not ordinary(have)
        or need~=nil and (not is(need,"number") or need<0 or need>=math.huge or need%1~=0)
        or have~=nil and (not is(have,"number") or have<0 or have>=math.huge or have%1~=0) then return end
    local text=field(o,"text")
    local h,n
    if is(text,"string") and #text<240 then
        h,n=text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):match("[%s:(](%d+)%s*/%s*(%d+)%)?%s*$")
        h,n=tonumber(h),tonumber(n)
        if n and n>0 then
            if need and need~=n or have and have~=h then return end
            need,have=need or n,have or h
        end
    end
    return id(need) and need or nil,true,id(need) and have~=nil and have>=need
end

-- A player can click just before the queued Quest Log redraw. Check the
-- same native row, without polling or touching their selected macro.
function lifecycle.bindLootClick(owner,item,objective,index)
    owner.lootClickIndex,owner.lootClickCaption,owner.lootClickRecord,owner.lootClickNeed=nil,nil,nil,nil
    if id(item) and id(index) and is(objective,"table") then
        local caption=dropName(field(objective,"text"))
        local record,valid=lifecycle.overflowRecord(objective)
        local need=field(objective,"numRequired")
        if valid and caption and caption~="" then
            owner.lootClickIndex,owner.lootClickCaption,owner.lootClickRecord,owner.lootClickNeed=index,caption,record,id(need) and need or nil
        end
    end
end

function lifecycle.mergeAuthoredItemMobs(qid,item,objective,names,ids,list)
    local authored,proof,dungeon=call(AT.GetRankQuestAuthoredItemSources,qid,item,objective,list)
    if not is(authored,"table") or not is(proof,"table") then return names,ids end
    local joined,chosen,seen,added={},{},{},{}
    for _,name in ipairs(names or {}) do joined[#joined+1]=name;seen[name]=true end
    for name,npc in pairs(ids or {}) do chosen[name]=npc end
    for _,name in ipairs(authored) do
        local actor=proof[name]
        -- Existing sample/source order and any shared-name decision are retained.
        if not seen[name] and id(actor) then
            joined[#joined+1]=name
            seen[name],chosen[name],added[name]=true,actor,actor
        end
    end
    if next(added) then return joined,chosen,added,dungeon end
    return names,ids
end

function lifecycle.lootClickCurrent(owner,choice)
    local qid,item,index=owner.questId,owner.dropItem,owner.lootClickIndex
    if not id(item) then return lifecycle.combatClickCurrent(owner) end
    if not lifecycle.wants() or not id(qid) or not id(index) then return end
    if type(Q and Q.IsOnQuest)=="function" and call(Q.IsOnQuest,qid)~=true then return end
    local function veto(v) return not ordinary(v) or v==true or v==1 end
    if veto(call(Q and Q.ReadyForTurnIn,qid)) or veto(call(Q and Q.IsFailed,qid))
        or veto(call(Q and Q.IsQuestDisabledForSession,qid)) or veto(call(Q and Q.IsComplete,qid)) then return end
    local list=call(Q and Q.GetQuestObjectives,qid)
    local o=is(list,"table") and list[index]
    if not is(o,"table") or field(o,"type")~="item" or field(o,"finished")~=false then return end
    local record,valid=lifecycle.overflowRecord(o)
    local need,readable,fulfilled=lifecycle.lootClickQuota(o)
    if not valid or not readable or fulfilled or need and owner.lootClickNeed and need~=owner.lootClickNeed
        or record~=owner.lootClickRecord or dropName(field(o,"text"))~=owner.lootClickCaption then return end
    for _,k in ipairs({"objectiveType","typeId","typeID"}) do
        local v=o[k]
        if not ordinary(v) or v~=nil and v~=1 then return end
    end
    for _,k in ipairs({"questID","questId"}) do
        local v=o[k]
        if not ordinary(v) or v~=nil and v~=qid then return end
    end
    for _,key in ipairs(lifecycle.overflowItemIDs) do
        local v=o[key]
        if not ordinary(v) or v~=nil and v~=item then return end
    end
    for _,key in ipairs(lifecycle.overflowForeignIDs) do
        if not ordinary(o[key]) or o[key]~=nil then return end
    end
    if call(AT.ResolveRankQuestObjectiveItem,qid,o,o.text)~=item then return end
    local authored,name=owner.authoredMobIDs,choice or owner.mobName
    if authored and (not name or authored[name]) then
        local _,allowed=call(AT.GetRankQuestAuthoredItemSources,qid,item,o,list)
        if not is(allowed,"table") then return end
        if name then
            if allowed[name]~=authored[name] then return end
        else
            for name,npc in pairs(authored) do if allowed[name]~=npc then return end end
        end
    end
    return true,o,list
end

function lifecycle.overflowCurrent(owner,row,qid,slot,name,item,signature,record)
    if not lifecycle.wants() or not objectiveMobIsCurrent(owner,row) or owner.questId~=qid
        or not owner.overflow or owner.overflow[slot]~=name or owner.dropItem~=item
        or owner.overflowSignature~=signature or not lifecycle.lootClickCurrent(owner,name) then return end
    if signature then
        local objective,list=lifecycle.overflowObjective(qid,item,signature,record)
        if objective then return true,objective,list end
    else
        -- Non-item choices must still name this live combat objective.
        return lifecycle.combatClickCurrent(owner,name)
    end
end

-- This is source evidence only. It deliberately does not alter the candidate
-- list, mob identity mapping, click handler, or what World Routes may target.
function lifecycle.objectReceiptPhase(qid,entry,rows)
    if not entry.after then return true end
    if not is(rows,"table") then return end
    local want=entry.after
    local found
    for i=1,math.min(32,#rows) do
        local o=rows[i]
        local text=field(o,"text")
        local caption=dropName(text)
        caption=caption and caption:lower()
        local rec,valid=lifecycle.overflowRecord(o)
        if rec==want[1] or caption==want[3] then
            if found or not valid or rec and rec~=want[1]
                or field(o,"type")~="monster" or caption~=want[3]
                or field(o,"finished")~=true then return end
            for _,k in ipairs({"questID","questId","numRequired","numFulfilled"}) do
                local expected=(k=="questID" or k=="questId") and qid or 1
                if not ordinary(o[k]) or o[k]~=nil and o[k]~=expected then return end
            end
            for _,k in ipairs({"npcID","npcId","creatureID","creatureId","objectID","objectId"}) do
                if not ordinary(o[k]) or o[k]~=nil and o[k]~=want[2] then return end
            end
            found=true
        end
    end
    return found
end

-- The latest ordinary-material witnesses also require the active stock row,
-- not a stale hand-in, a masked/locked counter, or a foreign quest alias.
function lifecycle.currentMaterialReceipt(qid,o,entry,exactCaption)
    for _,key in ipairs({"typeId","typeID","questId","questID"}) do
        local v=o[key]
        local want=(key=="typeId" or key=="typeID") and 1 or qid
        if not ordinary(v) or v~=nil and v~=want then return false end
    end
    for _,key in ipairs({"hidden","isHidden","isLocked","isAvailable"}) do
        local v=o[key]
        if not ordinary(v) or v~=nil and (not is(v,"boolean") or v==(key~="isAvailable")) then return false end
    end
    local cap=exactCaption or dropName(field(o,"text"))
    if not cap or not entry.caption or cap:lower()~=entry.caption:lower() then return false end
    if exactCaption then
        local index=call(Q and Q.GetLogIndexForQuestID,qid)
        local info=id(index) and call(Q.GetInfo,index)
        if not is(info,"table") or field(info,"questID")~=qid then return false end
        local hidden=info.isHidden
        if not ordinary(hidden) or hidden~=nil and hidden~=false then return false end
        return lifecycle.supplementalToolStillActive(qid,info)==true
    end
    return lifecycle.currentVendorQuest(qid)==true
end

local function professionReceiptCaption(o)
    local text=field(o,"text")
    if not is(text,"string") then return end
    -- The enclosing exact receipt check already validates this item's link ID.
    return dropName((text:gsub("|Hitem:[^|%s]+|h%[([^%]]+)%]|h","%1")))
end

function lifecycle.professionReceiptPhase(qid,o,entry,liveRows)
    local cap=professionReceiptCaption(o)
    if not cap or not lifecycle.currentMaterialReceipt(qid,o,entry,cap)
        or not is(liveRows,"table") or #liveRows>32 then return end
    if entry.class>0 then
        local _,_,class=call(UnitClass,"player")
        if not id(class) or class~=entry.class then return end
    end
    local matched=0
    for _,other in ipairs(liveRows) do
        local cap=professionReceiptCaption(other)
        local record,valid=lifecycle.overflowRecord(other)
        if record==entry.record or cap and cap:lower()==entry.caption:lower() then
            if not valid or other~=o then return end
            matched=matched+1
        end
    end
    return matched==1
end

function lifecycle.verifiedOpenedEvidence(bucket,qid,item,o,recentKind,liveRows,otherMode)
    local byItem=bucket and id(qid) and bucket[qid]
    local entry=byItem and id(item) and byItem[item]
    if not entry or not lifecycle.wants() or AT.db.rankQuestDropRates==false
        or not lifecycle.overflowSignature(o) or field(o,"numRequired")~=entry.count
        or call(AT.ResolveRankQuestObjectiveItem,qid,o,field(o,"text"))~=item then return end
    if call(Q and Q.IsOnQuest,qid)~=true then return end
    local function veto(v) return not ordinary(v) or v==true or v==1 end
    if veto(call(Q.IsFailed,qid)) or veto(call(Q.IsQuestDisabledForSession,qid))
        or veto(call(Q.ReadyForTurnIn,qid)) or veto(call(Q.IsComplete,qid))
        or veto(call(Q.IsQuestFlaggedCompleted,qid)) then return end
    local record,good=lifecycle.overflowRecord(o)
    if not good or record and record~=entry.record then return end
    for _,k in ipairs(lifecycle.overflowItemIDs) do
        if not ordinary(o[k]) or (o[k]~=nil and o[k]~=item) then return end
    end
    for _,k in ipairs(lifecycle.overflowForeignIDs) do
        if not ordinary(o[k]) or o[k]~=nil then return end
    end
    local label=field(o,"text")
    for linked in label:gmatch("|Hitem:(%d+)") do if tonumber(linked)~=item then return end end
    local done,total=label:match("(%d+)%s*/%s*(%d+)")
    if done and (tonumber(done)~=field(o,"numFulfilled") or tonumber(total)~=entry.count) then return end
    local locale,group=call(GetLocale),call(IsInGroup)
    if not ordinary(locale) or (locale~="enUS" and locale~="enGB") or not is(group,"boolean") then return end
    local v,raw=call(GetBuildInfo)
    local b=(is(raw,"number") or is(raw,"string")) and tonumber(raw)
    if not is(v,"string") or v~="1.60.1" or (b~=71139 and b~=71309 and b~=71346) then return end
    local faction=call(UnitFactionGroup,"player")
    if not ordinary(faction) then return end
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    local _,_,race=call(UnitRace,"player")
    if not side or not id(race) or call(AT.QuestCatalogRaceAllows,entry.mask,race,side)~=true then return end
    local origin=AT.ForeverQuestItemOrigins and AT.ForeverQuestItemOrigins[item]
    if origin and origin[qid]==2 then return end
    if recentKind then
        -- Current quest identity and faction also constrain ordinary material receipts.
        if (recentKind~="material" and b~=71346) or entry.side~=0 and entry.side~=side then return end
        local typ=o.objectiveType
        if not ordinary(typ) or typ~=nil and typ~=1 then return end
        local native=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
        local title=call(Q.GetTitleForQuestID,qid)
        if not native or native[9]~=entry.title or not is(title,"string") or title~=entry.title then return end
    end
    if recentKind~="object" then
        local containers=AT.NQTDB and AT.NQTDB.ContainerOnlyQuestItems
        if containers and containers[qid] and containers[qid][item] then return end
    end
    if recentKind=="creature" then
        if not lifecycle.currentVendorQuest(qid,otherMode==true) then return end
        for _,key in ipairs({"typeId","typeID","questId","questID"}) do
            local v=o[key]
            local want=(key=="typeId" or key=="typeID") and 1 or qid
            if not ordinary(v) or v~=nil and v~=want then return end
        end
    end
    if recentKind=="object" then
        if not lifecycle.currentVendorQuest(qid) then return end
        for _,key in ipairs({"typeId","typeID","questId","questID"}) do
            local v=o[key]
            local want=(key=="typeId" or key=="typeID") and 1 or qid
            if not ordinary(v) or v~=nil and v~=want then return end
        end
        for _,key in ipairs({"hidden","isHidden","isLocked","isAvailable"}) do
            local v=o[key]
            if not ordinary(v) or v~=nil and (not is(v,"boolean") or v==(key~="isAvailable")) then return end
        end
        if entry.class then
            local _,_,class=call(UnitClass,"player")
            if not id(class) or class~=entry.class then return end
        end
        if not lifecycle.objectReceiptPhase(qid,entry,liveRows) then return end
    end
    if recentKind=="profession" and not lifecycle.professionReceiptPhase(qid,o,entry,liveRows) then return end
    local mode=group and 1 or 0
    if otherMode==true then mode=1-mode end
    local rows=entry[mode]
    if recentKind=="material" then
        -- Keep each positive source in its original observed build and mode.
        -- The ledger is newest-first; show one per actor, never pool windows.
        local result,seen={},{}
        local latestOK
        for _,r in ipairs(rows or {}) do
            if r[8] and r[6]==b and latestOK==nil then
                latestOK=lifecycle.currentMaterialReceipt(qid,o,entry)
            end
            if r[6]<=b and not seen[r[1]] and (not r[8] or r[6]==b and latestOK) then
                seen[r[1]]=true
                result[#result+1]=r
            end
        end
        if #result==0 then return end
        return result,mode,b
    end
    if rows then return rows,mode,b end
end

-- One existing ledger serves both the full receipt and its exact source
-- hover. It never supplies a portrait ID, a macro choice, or a waypoint.
function lifecycle.hasRecentPortraitEvidence(qid,item)
    local data=AT.RankQuestRecentCreatureEvidence
    local q=data and id(qid) and data[qid]
    return q and id(item) and q[item]
end

function lifecycle.currentPortraitOpenedTip(qid,item,live,npc)
    if not id(npc) or not lifecycle.hasRecentPortraitEvidence(qid,item) then return end
    local rows,mode,build=lifecycle.verifiedOpenedEvidence(AT.RankQuestRecentCreatureEvidence,qid,item,live,"creature")
    local exact
    for _,r in ipairs(rows or {}) do
        if r[1]==npc then
            if exact then return end
            exact=r
        end
    end
    if exact then
        local region=mapName(exact[4])
        if not is(region,"string") or region=="" or #region>80 or region:find("[|%c]") then region=nil end
        return ("Recorded loot%s · Forever b%d · %s\n%d item slot%s / %d opened loot window%s\nDec 9–%d, 2026 · Not a drop chance."):format(
            region and (" in "..region) or "",build,mode==1 and "party" or "solo",
            exact[2],exact[2]==1 and "" or "s",exact[3],exact[3]==1 and "" or "s",exact[7] or 11)
    end
end

function lifecycle.hasExactChoiceOpenedEvidence(qid,item)
    local bucket=AT.RankQuestExactChoiceOpenedEvidence
    return bucket and id(qid) and id(item) and bucket[qid] and bucket[qid][item]
end

-- This is a read-only supplement for a source already admitted by Nexus Quest.
-- It must never manufacture a selectable source or move an observation to an alias.
function lifecycle.exactChoiceOpenedTip(qid,item,o,npc)
    if not id(npc) or not lifecycle.hasExactChoiceOpenedEvidence(qid,item) then return end
    local rows,mode,build=lifecycle.verifiedOpenedEvidence(AT.RankQuestExactChoiceOpenedEvidence,qid,item,o,"creature")
    for _,r in ipairs(rows or {}) do
        if r[1]==npc then
            local region=mapName(r[4])
            if not is(region,"string") or region=="" or #region>80 or region:find("[|%c]") then region=nil end
            return ("Recorded loot%s · Forever b%d · %s\n%d item slot%s / %d opened loot window%s\nDec 9–12, 2026 · Not a drop chance."):format(
                region and (" in "..region) or "",build,mode==1 and "party" or "solo",
                r[2],r[2]==1 and "" or "s",r[3],r[3]==1 and "" or "s")
        end
    end
end

-- A different group mode never supplies a current drop rate or a new target.
-- Read only the exact pending item and the already displayed creature.
function lifecycle.otherModeRecentCreatureTip(qid,item,live,list,npc,name)
    local recent=AT.RankQuestRecentCreatureEvidence
    local exact=AT.RankQuestExactChoiceOpenedEvidence
    if not AT.db or AT.db.questHUDCollapsed or not id(npc) or not is(name,"string") or not (lifecycle.hasRecentPortraitEvidence(qid,item)
        or lifecycle.hasExactChoiceOpenedEvidence(qid,item)) or not is(list,"table") or #list<1 or #list>32
        or not is(live,"table") then return end
    for _,key in ipairs({"hidden","isHidden","isLocked","isAvailable"}) do
        local v=live[key]
        if not ordinary(v) or v~=nil and v~=(key=="isAvailable") then return end
    end
    local signature,record=lifecycle.overflowSignature(live)
    if not signature then return end
    local count,member=0,false
    for i=1,#list do
        local o=list[i]
        if not is(o,"table") then return end
        if o==live then member=true end
        local sig,other=lifecycle.overflowSignature(o)
        if sig==signature or record and other==record then count=count+1 end
    end
    if not member or count~=1 then return end
    local best,bestMode
    local function consider(bucket,day)
        local rows,mode,build=lifecycle.verifiedOpenedEvidence(bucket,qid,item,live,"creature",nil,true)
        local sample
        for _,r in ipairs(rows or {}) do
            if r[1]==npc then
                if sample then return end
                sample=r
            end
        end
        if sample and build==71346 and sample[5]==name and id(sample[2]) and id(sample[3]) then
            local observedDay=sample[7] or day
            if not best or observedDay>best[1] then
                best,bestMode={observedDay,sample[2],sample[3]},mode
            end
        end
    end
    consider(exact,12)
    consider(recent,11)
    if best then
        -- Published observations record slots, not kills that dropped the item.
        -- Keep each sample separate and do not interpret a tiny sample as a rate.
        return ("Other mode only: %s · Forever b71346\n%d item slot%s / %d opened loot window%s\nRecorded sample, not a drop chance."):format(
            bestMode==1 and "party" or "solo",best[2],best[2]==1 and "" or "s",
            best[3],best[3]==1 and "" or "s")
    end
end

function lifecycle.sparseOpenedTip(qid,item,o,npc)
    local rows,mode,b=lifecycle.verifiedOpenedEvidence(AT.RankQuestSparseOpenedEvidence,qid,item,o)
    if not id(npc) then return end
    for _,r in ipairs(rows or {}) do
        if r[1]==npc and r[5]<=b then
            return ("Recorded source · Forever b%d\n%d item slot%s / %d opened %s loot%s\nToo little evidence for a drop-rate estimate."):format(
                r[5],r[2],r[2]==1 and "" or "s",r[3],mode==1 and "party" or "solo",r[3]==1 and "" or "s"),r[5]
        end
    end
    local archived,oldMode,newBuild=lifecycle.verifiedOpenedEvidence(AT.RankQuestArchivedOpenedEvidence,qid,item,o,"archived")
    if not archived then return end
    -- Do not compete with a newer exact, same-creature/mode receipt, even
    -- when the latter is shown in the separate recent-evidence line.
    local current=lifecycle.verifiedOpenedEvidence(AT.RankQuestRecentCreatureEvidence,qid,item,o,"creature")
    for _,r in ipairs(current or {}) do
        -- Current receipt admission already requires the exact live build.
        -- Its fifth field is the actor's name, not the archived row's build.
        if r[1]==npc then return end
    end
    for _,r in ipairs(archived) do
        if r[1]==npc and r[5]<newBuild then
            return ("Historical source · Forever b%d\n%d item slot%s / %d opened %s loot%s\nHistorical sample only. No verified drop rate."):format(
                r[5],r[2],r[2]==1 and "" or "s",r[3],oldMode==1 and "party" or "solo",r[3]==1 and "" or "s")
        end
    end
end

function lifecycle.hiddenEvidenceCount(qid,item,o)
    local rows,_,b=lifecycle.verifiedOpenedEvidence(AT.RankQuestHiddenOpenedEvidence,qid,item,o)
    local count=0
    for _,r in ipairs(rows or {}) do
        if r[5]<=b and call(AT.GetForeverDropSampleSourceName,r[1]) then count=count+1 end
    end
    return count
end

function lifecycle.recentOpenedCount(qid,item,o,kind,liveRows)
    local bucket
    if kind=="object" then bucket=AT.RankQuestObjectOpenedEvidence
    elseif kind=="material" then bucket=AT.RankQuestOrdinaryMaterialEvidence
    elseif kind=="profession" then bucket=AT.RankQuestProfessionOpenedEvidence
    else bucket=AT.RankQuestRecentCreatureEvidence end
    local rows,mode,build=lifecycle.verifiedOpenedEvidence(bucket,qid,item,o,kind,liveRows)
    local method=rows and kind=="profession" and bucket[qid][item].method
    return rows and #rows or 0,mode,build,method
end

function lifecycle.closeOpenedReceipt(anchor)
    local tip=GameTooltip
    if tip and type(tip.IsOwned)=="function" and tip:IsOwned(anchor) then tip:Hide() end
    if lifecycle.openedReceiptOwner==anchor then lifecycle.openedReceiptOwner=nil end
end

function lifecycle.closeOtherModeMenuTip()
    local current=lifecycle.otherModeMenuTip
    lifecycle.otherModeMenuTip=nil
    if current and call(current.tip.GetOwner,current.tip)==current.owner then
        call(current.tip.Hide,current.tip)
    end
end

function lifecycle.stopOpenedReceipts()
    lifecycle.closeOtherModeMenuTip()
    if lifecycle.openedReceiptOwner then lifecycle.closeOpenedReceipt(lifecycle.openedReceiptOwner) end
    if objectiveMobTip and (objectiveMobTip.sparseOpenedReceipt or objectiveMobTip.publishedLootReceipt) and objectiveMobTip.owner then
        hideObjectiveMobTip(objectiveMobTip.owner)
    end
end

function lifecycle.hideOpenedReceipts(b,first)
    local rows=b.lootEvidenceLinks
    if not rows then return end
    for i=first or 1,#rows do
        local a=rows[i]
        lifecycle.closeOpenedReceipt(a)
        a.qid,a.item,a.signature,a.record,a.objectSample,a.recentKind=nil,nil,nil,nil,nil,nil
        a.materialMode,a.materialBuild=nil,nil
        a:Hide()
    end
end

function lifecycle.openedReceiptAnchor(b,index,qid,item,o,label,y,h,recentKind,materialMode,materialBuild)
    local sig,record=lifecycle.overflowSignature(o)
    if not sig then return end
    b.lootEvidenceLinks=b.lootEvidenceLinks or {}
    local a=b.lootEvidenceLinks[index]
    if not a then
        a=CreateFrame("Frame",nil,b)
        a:EnableMouse(true)
        a:SetFrameLevel(b:GetFrameLevel()+2)
        a:SetScript("OnEnter",function(self)
            if self.qid~=b.qid or not GameTooltip or (self.IsVisible and not self:IsVisible()) then return end
            local kind=self.recentKind
            if kind=="material" or kind=="creature" or kind=="object" or kind=="profession" then lifecycle.closeOpenedReceipt(self) end
            local live,liveRows=lifecycle.overflowObjective(self.qid,self.item,self.signature,self.record)
            if not live then return end
            local bucket
            if kind=="object" then bucket=AT.RankQuestObjectOpenedEvidence
            elseif kind=="material" then bucket=AT.RankQuestOrdinaryMaterialEvidence
            elseif kind=="creature" then bucket=AT.RankQuestRecentCreatureEvidence
            elseif kind=="profession" then bucket=AT.RankQuestProfessionOpenedEvidence
            else bucket=AT.RankQuestHiddenOpenedEvidence end
            local rows,mode,build=lifecycle.verifiedOpenedEvidence(bucket,self.qid,self.item,live,kind,liveRows)
            if not rows or not kind and lifecycle.hiddenEvidenceCount(self.qid,self.item,live)==0 then return end
            if (kind=="material" or kind=="profession") and (mode~=self.materialMode or build~=self.materialBuild) then return end
            stopQuestHover()
            local tip=GameTooltip
            tip:SetOwner(self,"ANCHOR_RIGHT")
            if self.objectSample then
                tip:SetText("Recorded object sources")
                local day=rows[1][6] or 11
                for i=2,#rows do if (rows[i][6] or 11)~=day then day=nil;break end end
                tip:AddLine(("Forever b%d · %s%s"):format(build,mode==1 and "party" or "solo",
                    day and (" · Dec 9–%d, 2026"):format(day) or ""),.69,.82,.88,true)
                for _,r in ipairs(rows) do
                    if not day then tip:AddLine(("Recorded Dec 9–%d, 2026"):format(r[6] or 11),.69,.82,.88,true) end
                    local where=mapName(r[4])
                    if not is(where,"string") or where=="" or #where>80 or where:find("[|%c]") then where=nil end
                    tip:AddLine(("%s (object %d)%s"):format(r[5],r[1],where and " · "..where or ""),.88,.82,.66,true)
                    tip:AddLine(("%d item slot%s / %d opened object%s"):format(
                        r[2],r[2]==1 and "" or "s",r[3],r[3]==1 and "" or "s"),.69,.82,.88,true)
                end
                tip:AddLine("Recorded pickups only. Not a drop chance or a route.",.68,.74,.80,true)
            elseif kind=="profession" then
                local method=bucket[self.qid][self.item].method
                tip:SetText("Recorded "..method.." sources")
                tip:AddLine(("Forever b%d · %s · Dec 9–12, 2026"):format(build,mode==1 and "party" or "solo"),.69,.82,.88,true)
                for _,r in ipairs(rows) do
                    tip:AddLine(("%s (%s %d)"):format(r[4],method=="Mining" and "object" or "NPC",r[1]),.88,.82,.66,true)
                    tip:AddLine(("%d item slot%s / %d opened %s loot window%s"):format(
                        r[2],r[2]==1 and "" or "s",r[3],method:lower(),r[3]==1 and "" or "s"),.69,.82,.88,true)
                end
                tip:AddLine("Observed gathering only. Not a drop chance, route, or exclusive source.",.68,.74,.80,true)
            elseif kind=="material" then
                tip:SetText("Recorded material sources")
                local group=mode==1 and "party" or "solo"
                for _,r in ipairs(rows) do
                    local where=mapName(r[4])
                    if not is(where,"string") or where=="" or #where>80 or where:find("[|%c]") then where=nil end
                    tip:AddLine(("%s (NPC %d)%s"):format(r[5],r[1],where and " · "..where or ""),.88,.82,.66,true)
                    local period=r[8] and (" · Dec 9–%d, 2026"):format(r[8]) or ""
                    tip:AddLine(("Forever b%d%s · %s · %d item slot%s / %d opened loot window%s%s"):format(
                        r[6],r[6]~=build and " (older)" or "",group,r[2],r[2]==1 and "" or "s",
                        r[3],r[3]==1 and "" or "s",period),.69,.82,.88,true)
                end
                tip:AddLine("Ordinary materials from recorded loot. Not a drop chance, route, or exclusive source.",.68,.74,.80,true)
            elseif kind=="creature" then
                tip:SetText("Recent creature observations")
                local endDay=rows[1] and rows[1][7] or 11
                local mixed
                for _,r in ipairs(rows) do if (r[7] or 11)~=endDay then mixed=true;break end end
                local period=not mixed and (" · Dec 9–%d, 2026"):format(endDay) or ""
                tip:AddLine(("Forever b%d · %s%s"):format(build,mode==1 and "party" or "solo",period),.69,.82,.88,true)
                for _,r in ipairs(rows) do
                    local where=mapName(r[4])
                    if not is(where,"string") or where=="" or #where>80 or where:find("[|%c]") then where=nil end
                    tip:AddLine(("%s (NPC %d)%s"):format(r[5],r[1],where and " · "..where or ""),.88,.82,.66,true)
                    local capture=mixed and (" · Dec 9–%d, 2026"):format(r[7] or 11) or ""
                    tip:AddLine(("%d item slot%s / %d opened loot window%s%s"):format(
                        r[2],r[2]==1 and "" or "s",r[3],r[3]==1 and "" or "s",capture),.69,.82,.88,true)
                end
                tip:AddLine("Recorded loot only. Not a drop chance or a new target.",.68,.74,.80,true)
            else
                tip:SetText("Additional recorded loot sources")
                for _,r in ipairs(rows) do
                    local name=r[5]<=build and call(AT.GetForeverDropSampleSourceName,r[1])
                    if name then
                        tip:AddLine(name.." (NPC "..r[1]..")",.88,.82,.66,true)
                        tip:AddLine(openedLootText(r,mode,false),.69,.82,.88,true)
                    end
                end
                tip:AddLine("Historical observations only. This list does not change your target.",.68,.74,.80,true)
            end
            lifecycle.openedReceiptOwner=self
            tip:Show()
        end)
        a:SetScript("OnLeave",lifecycle.closeOpenedReceipt)
        a:SetScript("OnHide",lifecycle.closeOpenedReceipt)
        b.lootEvidenceLinks[index]=a
    else lifecycle.closeOpenedReceipt(a) end
    a.qid,a.item,a.signature,a.record,a.objectSample,a.recentKind=qid,item,sig,record,recentKind=="object" or nil,recentKind
    a.materialMode,a.materialBuild=materialMode,materialBuild
    a:ClearAllPoints();a:SetPoint("TOPLEFT",b,"TOPLEFT",12,-y)
    local tw=call(label.GetUnboundedStringWidth,label)
    a:SetSize(is(tw,"number") and math.max(24,math.min(label:GetWidth(),tw+3)) or label:GetWidth(),h)
    a:Show()
end

function lifecycle.readyDisplayPoint(qid)
    local fn=AT.GetReadyQuestTurnInPoint
    if type(fn)~="function" then return end
    local ok,map,x,y,npc,npcOnly,_,entity=pcall(fn,qid,nil,nil,true)
    if ok then return map,x,y,npc,npcOnly,entity end
end

function lifecycle.overflowMobInfo(qid,item,objective,name,explicitNPC)
    if not objective then return end
    local v,raw=call(GetBuildInfo)
    local build=(is(raw,"number") or is(raw,"string")) and tonumber(raw)
    local group=call(IsInGroup)
    if not is(v,"string") or v~="1.60.1" or (build~=71139 and build~=71309 and build~=71346)
        or not is(group,"boolean") then return end
    local _,npc,shared=call(AT.GetQuestMobDisplayID,name,true,qid,item,explicitNPC)
    if not id(npc) or shared then return end
    local sample,mode,rejected=AT.GetRankQuestOpenedLootSample(qid,item,objective,npc,true)
    if rejected then return end
    if sample and sample[5]>=build then
        return openedLootText(sample,mode,false),nil,lifecycle.rankLootSampleArea(qid,item,objective,npc,sample,mode)
    end
    local recorded=not sample and lifecycle.exactChoiceOpenedTip(qid,item,objective,npc)
    if recorded then return recorded end
    local seen,kind,map=call(AT.GetRankQuestSourceWitness,qid,item,objective,npc)
    local sparse,sparseBuild
    if not sample and not seen then sparse,sparseBuild=lifecycle.sparseOpenedTip(qid,item,objective,npc) end
    local recent=sparseBuild~=71346 and lifecycle.currentPortraitOpenedTip(qid,item,objective,npc)
    if recent then return recent,true end
    if sample then return openedLootText(sample,mode,false) end
    if sparse then return sparse end
    local region=id(map) and mapName(map)
    if id(seen) and (kind==0 or kind==1) and is(region,"string") and #region>0 and #region<=80
        and not region:find("[|%c]") then
        return ("Source recorded in %s\nForever build %d · %s observation\nNot a verified drop rate."):format(
            region,seen,kind==1 and "party" or "solo")
    end
    local other,otherMode=lifecycle.otherModeOpenedSample(qid,item,objective,npc)
    if other then return otherModeLootText(other,otherMode),true end
    return nil,nil,nil,npc
end

function lifecycle.openOverflow(owner,row)
    if not (owner.overflow and MenuUtil and MenuUtil.CreateContextMenu)
        or not lifecycle.lootClickCurrent(owner) then return end
    local qid,item,signature,record=owner.questId,owner.dropItem,owner.overflowSignature,owner.overflowRecord
    local names=owner.overflow
    MenuUtil.CreateContextMenu(owner,function(_,root)
        for i,mobName in ipairs(names) do
            local slot,name=i,mobName
            local option=root:CreateButton(name,function()
                if lifecycle.overflowCurrent(owner,row,qid,slot,name,item,signature,record) then chooseQuestMob(name) end
            end)
            if option and type(option.SetTooltip)=="function" then
                option:SetTooltip(function(tip)
                    if lifecycle.otherModeMenuTip and lifecycle.otherModeMenuTip.tip==tip then
                        lifecycle.otherModeMenuTip=nil
                    end
                    tip:SetText(name)
                    local alive,objective,list=lifecycle.overflowCurrent(owner,row,qid,slot,name,item,signature,record)
                    if not alive then
                        tip:AddLine("This objective changed. Open the source list again.",.76,.82,.86,true)
                        return
                    end
                    if objective then
                        local ids=owner.overflowNPCs
                        local note,comparison,area,npc=lifecycle.overflowMobInfo(qid,item,objective,name,ids and ids[name])
                        local inspected
                        if lifecycle.inspectedSoloCorpseRecords[qid] and AT.db.rankQuestDropRates~=false then
                            local _,npc,shared=call(AT.GetQuestMobDisplayID,name,true,qid,item,ids and ids[name])
                            local r=not shared and inspectedCorpseRecord(qid,item,npc)
                            inspected=inspectedCorpseNote(qid,item,r,objective,list)
                        end
                        local historical
                        if not note and not inspected and id(npc) then
                            historical=lifecycle.everlootSourceNote(qid,item,objective,list,npc,name)
                            if historical then note=historical end
                        end
                        if comparison or area or inspected or historical then
                            local anchor=call(tip.GetOwner,tip)
                            if anchor and type(tip.Hide)=="function" then
                                lifecycle.otherModeMenuTip={tip=tip,owner=anchor,qid=qid}
                            else
                                if comparison or historical then note=nil end
                                area,inspected=nil,nil
                            end
                        end
                        if note then
                            tip:AddLine(note,.88,.82,.66,true)
                            if area then tip:AddLine(area,.88,.82,.66,true) end
                        elseif AT.db.rankQuestDropRates==false then
                            tip:AddLine("Loot sample display is off.",.76,.82,.86,true)
                        elseif not inspected then
                            tip:AddLine("No exact loot observation available for this creature in this context.",.76,.82,.86,true)
                        end
                        if inspected then tip:AddLine(inspected,.88,.82,.66,true) end
                        local selected=ids and ids[name]
                        local source=id(selected) and call(AT.GetRankQuestSourceProvenance,qid,item,objective,list,selected,name)
                        local anchor=is(source,"string") and call(tip.GetOwner,tip)
                        if anchor and type(tip.Hide)=="function" then
                            lifecycle.otherModeMenuTip={tip=tip,owner=anchor,qid=qid}
                            tip:AddLine(source,.88,.82,.66,true)
                        end
                    end
                    tip:AddLine("Click to set Auto Macro",.55,.89,.80,true)
                end)
            end
        end
    end)
end

local function wireObjectiveMobHover(button,b)
    button:SetScript("OnEnter",function(self)
        if not objectiveMobIsCurrent(self,b) then hideObjectiveMobTip(self);return end
        local current,live=lifecycle.combatClickCurrent(self,nil,true)
        if not current or self.authoredMobIDs and self.mobName and self.authoredMobIDs[self.mobName]
                and not lifecycle.lootClickCurrent(self) then hideObjectiveMobTip(self);return end
        if self.vendorItem and not AT.IsRankQuestVendorActionCurrent(b.qid,self) then
            hideObjectiveMobTip(self);return
        end
        stopQuestHover()
        showObjectiveMobTip(self,live)
    end)
    button:SetScript("OnLeave",hideObjectiveMobTip)
    button:SetScript("OnHide",hideObjectiveMobTip)
end
local function setObjectiveMob(button,qid,name,overflow,vendor,sourceItem,explicitNPC,lootObjective)
    local display,npc,shared
    if vendor then display,npc=vendor.display,vendor.npc
    elseif name then display,npc,shared=call(AT.GetQuestMobDisplayID,name,true,qid,sourceItem,explicitNPC) end
    local _,_,rejected=AT.GetRankQuestOpenedLootSample(qid,sourceItem,lootObjective,nil,true)
    local allowLoot=id(sourceItem) and lootObjective~=nil and not rejected
    local witness=lootObjective and id(npc) and not shared
        and call(AT.GetRankQuestSourceWitness,qid,sourceItem,lootObjective,npc) and lootObjective or nil
    if button.questId~=qid or button.mobName~=name or button.displayID~=display or button.sharedDropPortrait~=shared
        or button.allowLootSample~=allowLoot or button.lootWitnessObjective~=witness
        or button.objectiveAction~=(vendor and vendor.action) or button.vendorItem~=(vendor and vendor.item) or button.npcObjective~=(vendor and vendor.objective) or button.npcID~=npc or button.dropItem~=sourceItem then
        hideObjectiveMobTip(button)
    end
    button.questId,button.mobName,button.overflow,button.displayID,button.npcID=qid,name,overflow,display,npc
    button.sharedDropPortrait=shared
    if objectiveMobTip and objectiveMobTip.owner==button and objectiveMobTip.sparseOpenedReceipt then hideObjectiveMobTip(button) end
    button.allowLootSample=allowLoot
    button.lootWitnessObjective=witness
    button.sparseLootSignature,button.sparseLootRecord=nil,nil
    local exact=AT.RankQuestSparseOpenedEvidence and AT.RankQuestSparseOpenedEvidence[qid]
    local archive=AT.RankQuestArchivedOpenedEvidence and AT.RankQuestArchivedOpenedEvidence[qid]
    if allowLoot and id(npc) and not shared
        and (witness or exact and exact[sourceItem] or archive and archive[sourceItem] or lifecycle.hasExactChoiceOpenedEvidence(qid,sourceItem)
            or lifecycle.hasRecentPortraitEvidence(qid,sourceItem)) then
        button.sparseLootSignature,button.sparseLootRecord=lifecycle.overflowSignature(lootObjective)
    end
    button.vendorItem,button.npcObjective,button.dropItem,button.objectiveAction=vendor and vendor.item,vendor and vendor.objective,sourceItem,vendor and vendor.action
    local before,after=button.vendorProof,vendor and vendor.proof
    if before and after and before.index==after.index and before.record==after.record
        and before.caption==after.caption and before.need==after.need then
        after=before
    end
    if before~=after then hideObjectiveMobTip(button) end
    button.vendorProof=after
end
local function resetObjectiveMobButtons(buttons,first)
    for i=first or 1,#buttons do
        local button=buttons[i]
        hideObjectiveMobTip(button)
        button.questId,button.mobName,button.overflow,button.displayID,button.npcID,button.vendorItem,button.npcObjective,button.dropItem,button.objectiveAction=nil,nil,nil,nil,nil,nil,nil,nil,nil
        button.sharedDropPortrait,button.vendorProof=nil,nil
        button.allowLootSample=nil;button.lootWitnessObjective=nil
        button.sparseLootSignature,button.sparseLootRecord=nil,nil
        button.overflowSignature,button.overflowRecord,button.overflowNPCs=nil,nil,nil
        button.lootClickIndex,button.lootClickCaption,button.lootClickRecord,button.lootClickNeed=nil,nil,nil,nil
        lifecycle.bindCombatClick(button)
        button.authoredMobIDs=nil
        button:Hide()
    end
end

-- Merge only a concurrently rendered action with its exact verified fallback.
-- Never hide a tool method merely because a bag item, spell or portrait exists.
lifecycle.rankVerifiedToolMerge={
    [91685]={246938,"Use the Mana-Siphoning Wand on the Leyline Rift in Lake Mennar","Use the Mana-Siphoning Wand on the rift above Lake Mennar."},
    [92592]={268573,"Use the Survivor's Torch on the bone pile in the ruins","Use the Survivor's Torch on the Bone Pile in the ruins to draw out the Scourge Reanimator.",true},
}
function lifecycle.mergeShownRankTool(qid,item,shown,list,rule)
    if rule[1]~=item or not is(shown,"string") or shown~=rule[2] then return shown end
    local methods=call(AT.GetRankQuestSuppliedToolMethods,qid,list)
    if is(methods,"table") and #methods==1 and methods[1]==rule[3] then
        return rule[4] and methods[1] or shown,methods[1],methods
    end
    return shown,nil,methods or false
end

-- Exact Dungeon Set hand-ins, not equipment or quest automation. Current
-- Forever 71346 quest objective records and names from Efficient Games (CC BY
-- 4.0): d74e924305bd6b602a99ee6973e0d3b0c6b6ea89 quests/item_hotfixes.enUS.
lifecycle.handInGearTitles={"An Earnest Proposition","Just Compensation","Saving the Best for Last"}
lifecycle.handInGearSlots={{"WristSlot","Wrists"},{"WaistSlot","Waist"},{"HandsSlot","Hands"},
    {"HeadSlot","Head"},{"ChestSlot","Chest"}}
lifecycle.handInGearItems={
    [16666]={5,"Vest of Elements",7},
    [16667]={4,"Coif of Elements",7},
    [16671]={1,"Bindings of Elements",7},
    [16672]={3,"Gauntlets of Elements",7},
    [16673]={2,"Cord of Elements",7},
    [16674]={5,"Beaststalker's Tunic",3},
    [16676]={3,"Beaststalker's Gloves",3},
    [16677]={4,"Beaststalker's Cap",3},
    [16680]={2,"Beaststalker's Belt",3},
    [16681]={1,"Beaststalker's Bindings",3},
    [16683]={1,"Magister's Bindings",8},
    [16686]={4,"Magister's Crown",8},
    [16688]={5,"Magister's Robes",8},
    [16690]={5,"Devout Robe",5},
    [16692]={3,"Devout Gloves",5},
    [16693]={4,"Devout Crown",5},
    [16696]={2,"Devout Belt",5},
    [16697]={1,"Devout Bracers",5},
    [16698]={4,"Dreadmist Mask",9},
    [16700]={5,"Dreadmist Robe",9},
    [16702]={2,"Dreadmist Belt",9},
    [16703]={1,"Dreadmist Bracers",9},
    [16705]={3,"Dreadmist Wraps",9},
    [16706]={5,"Wildheart Vest",11},
    [16707]={4,"Shadowcraft Cap",4},
    [16710]={1,"Shadowcraft Bracers",4},
    [16712]={3,"Shadowcraft Gloves",4},
    [16713]={2,"Shadowcraft Belt",4},
    [16714]={1,"Wildheart Bracers",11},
    [16716]={2,"Wildheart Belt",11},
    [16717]={3,"Wildheart Gloves",11},
    [16720]={4,"Wildheart Cowl",11},
    [16721]={5,"Shadowcraft Tunic",4},
    [16722]={1,"Lightforge Bracers",2},
    [16723]={2,"Lightforge Belt",2},
    [16724]={3,"Lightforge Gauntlets",2},
    [16726]={5,"Lightforge Breastplate",2},
    [16727]={4,"Lightforge Helm",2},
    [16730]={5,"Breastplate of Valor",1},
    [16731]={4,"Helm of Valor",1},
    [16735]={1,"Bracers of Valor",1},
    [16736]={2,"Belt of Valor",1},
    [16737]={3,"Gauntlets of Valor",1},
}
lifecycle.handInGearQuests={
    [8905]={1,1,381496,16714},
    [8906]={1,1,381468,16681},
    [8907]={1,1,382184,16683},
    [8909]={1,1,382801,16697},
    [8910]={1,1,381914,16710},
    [8912]={1,1,382309,16735},
    [8913]={1,2,382426,16714},
    [8914]={1,2,382678,16681},
    [8915]={1,2,382852,16683},
    [8916]={1,2,382493,16697},
    [8917]={1,2,382399,16710},
    [8918]={1,2,382663,16671},
    [8919]={1,2,383332,16703},
    [8920]={1,2,383395,16735},
    [8927]={2,2,383706,16716,383707,16717},
    [8931]={2,1,384194,16680,384195,16676},
    [8936]={2,1,383770,16702,383771,16705},
    [8937]={2,1,384455,16736,384456,16737},
    [8940]={2,2,384239,16696,384240,16692},
    [8942]={2,2,384085,16673,384086,16672},
    [8943]={2,2,384116,16702,384117,16705},
    [8944]={2,2,384762,16736,384763,16737},
    [8999]={3,1,384560,16720,384561,16706},
    [9003]={3,1,385134,16693,385135,16690},
    [9007]={3,2,384998,16720,384999,16706},
    [84147]={1,1,451791,16714},
    [84148]={1,1,451797,16681},
    [84149]={1,1,451803,16683},
    [84150]={1,1,451809,16722},
    [84151]={1,1,451815,16697},
    [84152]={1,1,451821,16710},
    [84154]={1,1,451833,16735},
    [84155]={1,2,451839,16714},
    [84156]={1,2,451845,16681},
    [84157]={1,2,451851,16683},
    [84158]={1,2,451857,16697},
    [84159]={1,2,451863,16710},
    [84160]={1,2,451869,16671},
    [84161]={1,2,451875,16703},
    [84162]={1,2,451881,16735},
    [84163]={2,1,451887,16716,451888,16717},
    [84164]={2,1,451891,16680,451892,16676},
    [84166]={2,1,451899,16723,451900,16724},
    [84167]={2,1,451903,16696,451904,16692},
    [84169]={2,1,451911,16702,451912,16705},
    [84172]={2,2,451923,16680,451924,16676},
    [84174]={2,2,451931,16696,451932,16692},
    [84175]={2,2,451935,16713,451936,16712},
    [84177]={2,2,451943,16702,451944,16705},
    [84178]={2,2,451947,16736,451948,16737},
    [84195]={3,1,452047,16720,452048,16706},
    [84197]={3,1,452055,16686,452056,16688},
    [84198]={3,1,452059,16727,452060,16726},
    [84199]={3,1,452063,16693,452064,16690},
    [84200]={3,1,452067,16707,452068,16721},
    [84202]={3,1,452075,16731,452076,16730},
    [84203]={3,2,452079,16720,452080,16706},
    [84204]={3,2,452083,16677,452084,16674},
    [84205]={3,2,452087,16686,452088,16688},
    [84206]={3,2,452091,16693,452092,16690},
    [84207]={3,2,452095,16707,452096,16721},
    [84208]={3,2,452099,16667,452100,16666},
    [84209]={3,2,452103,16698,452104,16700},
    [84210]={3,2,452107,16731,452108,16730},
    [97411]={1,2,475883,16722},
    [97412]={2,2,475885,16723,475886,16724},
    [97414]={3,2,475890,16727,475891,16726},
    [97447]={1,1,475912,16671},
    [97448]={2,1,475918,16673,475919,16672},
    [97450]={3,1,475933,16667,475934,16666},
}
function lifecycle.handInGearRead(slot)
    local ok,item=pcall(GetInventoryItemID,"player",slot)
    local known=ok and ordinary(item) and (item==nil or id(item))
    return known and item or false,known==true
end
function lifecycle.handInGear(row,list,add)
    local profile=lifecycle.handInGearQuests[row.id]
    local batch=lifecycle.handInGearView
    if not profile or not batch or row.partyOnly or type(GetInventoryItemID)~="function" then return end
    local version,build=call(GetBuildInfo)
    if not is(version,"string") or version~="1.60.1"
        or not (is(build,"string") or id(build)) or tonumber(build)~=71346 then return end
    local locale=call(GetLocale)
    if not is(locale,"string") or locale~="enUS" and locale~="enGB" then return end
    local title=lifecycle.handInGearTitles[profile[1]]
    local q=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[row.id]
    local faction=call(UnitFactionGroup,"player")
    local side=profile[2]
    if not q or q[9]~=title or row.title~=title
        or not is(faction,"string") or faction~=(side==1 and "Alliance" or "Horde") then return end
    local _,_,race=call(UnitRace,"player")
    if not id(race) or call(AT.QuestCatalogRaceAllows,q[5],race,side)~=true then return end
    local owned=call(Q.IsOnQuest,row.id)
    if not is(owned,"boolean") or not owned then return end
    for _,method in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted"}) do
        if type(Q[method])~="function" then return end
        local ok,value=pcall(Q[method],row.id)
        if not ok or not is(value,"boolean") or value then return end
    end
    local index=call(Q.GetLogIndexForQuestID,row.id)
    local info=id(index) and call(Q.GetInfo,index)
    if field(info,"questID")~=row.id or field(info,"title")~=title then return end
    local logTitle=call(Q.GetTitleForQuestID,row.id)
    if not is(logTitle,"string") or logTitle~=title then return end
    -- Stock still owns gear progress and readiness. Banks are an optional
    -- location clue for a specific missing piece, never part of bag progress.
    local class
    if not row.complete and lifecycle.bankCountPass~=nil then
        local _,_,classID=call(UnitClass,"player")
        if id(classID) and field(info,"isHidden")==false and field(info,"isHeader")==false
            and call(Q.ReadyForTurnIn,row.id)~=true then class=classID end
    end
    -- Ready cards do not normally render the checklist. Read it only for
    -- the exact personally held upgrades to identify currently worn gear.
    if row.complete then list=call(Q.GetQuestObjectives,row.id) end
    if not is(list,"table") then return end
    for i=3,#profile,2 do
        local criterion,item=profile[i],profile[i+1]
        local pieces=lifecycle.handInGearItems[item]
        local name=pieces[2]
        local matches,valid,bankProof=0,false
        for _,objective in ipairs(list) do
            local t=field(objective,"text")
            local caption=is(t,"string") and #t<=240 and dropName(t:gsub("|Hitem:[^|%s]+|h%[([^%]]+)%]|h","%1"))
            if caption and caption:lower()==name:lower() then
                matches=matches+1
                local exact,record,need,have=lifecycle.vendorObjectiveProof(row.id,objective,item,name,true)
                valid=exact and need==1 and (not record or record==criterion)
                bankProof=valid and class==pieces[3] and have==0 and field(objective,"numFulfilled")==0
                    and field(objective,"numRequired")==1 and field(objective,"finished")==false
                if bankProof then
                    for _,key in ipairs({"isHidden","hidden","isLocked","isAvailable","typeID","typeId"}) do
                        local v=objective[key]
                        if not ordinary(v) or v~=nil and v~=(key=="isAvailable" and true
                            or (key=="typeID" or key=="typeId") and 1 or false) then bankProof=false;break end
                    end
                end
            end
        end
        if matches==1 and valid then
            local slotKey=pieces[1]
            local slotInfo=lifecycle.handInGearSlots[slotKey]
            local slot=batch.indices[slotKey]
            if slot==nil then
                local value=call(C_PaperDollInfo and C_PaperDollInfo.GetInventorySlotInfo,slotInfo[1])
                slot=id(value) and value or false
                batch.indices[slotKey]=slot
            end
            if slot then
                local known=batch.slots[slot]
                if not known then
                    local equipped,proof=lifecycle.handInGearRead(slot)
                    known={item=equipped,proof=proof,required={}}
                    batch.slots[slot]=known
                end
                known.required[item]=true
                if known.item==item then
                    add("Equipped turn-in gear: "..name.." ("..slotInfo[2]..").",0,1,.78,.46)
                elseif bankProof then
                    known.bankPending=true
                    if known.proof then
                        local stored,scope=lifecycle.bankStockForMissing(item,0)
                        if stored then add(("Banked turn-in gear: %s · %d (%s) · retrieve first"):format(name,stored,scope),0,.72,.86,1) end
                    end
                end
            end
        end
    end
end

local function readReadyLogIndex(row)
    local qid=row.id
    local held,ready=call(Q.IsOnQuest,qid),call(Q.ReadyForTurnIn,qid)
    if not is(held,"boolean") or not held or not is(ready,"boolean") or not ready then return end
    for _,method in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted"}) do
        local reader=Q[method]
        if reader~=nil then
            if type(reader)~="function" then return end
            local ok,state=pcall(reader,qid)
            if not ok or not ordinary(state) or (state~=false and state~=0) then return end
        end
    end
    local index=call(Q.GetLogIndexForQuestID,qid)
    local info=id(index) and index<=500 and call(Q.GetInfo,index)
    local title=call(Q.GetTitleForQuestID,qid)
    if field(info,"questID")~=qid or not is(row.title,"string") or row.title==""
        or field(info,"title")~=row.title or not is(title,"string") or title~=row.title then return end
    for _,key in ipairs({"isHeader","isHidden","isTask","isBounty","isAutoComplete"}) do
        if not ordinary(info[key]) or (info[key]~=nil and info[key]~=false) then return end
    end
    local state=info.isComplete
    if not ordinary(state) or (state~=nil and state~=true and state~=1) then return end
    return index
end

-- The Blizzard Objective Tracker uses this same read for completed ordinary
-- quests. It's quest prose, not evidence that selects a new map/NPC or route.
function lifecycle.readyQuestLogNote(row)
    if row.partyOnly or row.failed or not row.complete or not Q
        or type(GetQuestLogCompletionText)~="function" then return end
    local version,build=call(GetBuildInfo)
    if not is(version,"string") or version~="1.60.1"
        or not (is(build,"string") or id(build)) or tonumber(build)~=71346 then return end
    local locale=call(GetLocale)
    if not is(locale,"string") or (locale~="enUS" and locale~="enGB") then return end
    local owner,settings=AT.char,AT.db
    local index=readReadyLogIndex(row)
    if not index then return end
    local note=call(GetQuestLogCompletionText,index)
    if not is(note,"string") or #note==0 or #note>480 or note:find("[|$]") then return end
    note=note:gsub("[\r\n\t]+"," ")
    if note:find("%c") then return end
    note=note:gsub("%s+"," "):match("^%s*(.-)%s*$")
    if note=="" or AT.char~=owner or AT.db~=settings or not lifecycle.wants()
        or settings.questHUDCollapsed
        or readReadyLogIndex(row)~=index then return end
    -- This exact Forever note still names Terry although the independently
    -- witnessed current recipient of Delivering Closure is Abigail Lawson.
    if row.id==94893 and note:find("Terry Lawrence",1,true) then return end
    -- The recorded ready note for this step repeats the already completed
    -- resurrection verbatim. Leave its independently known receiver intact.
    if row.id==94438 and note:find("use it to resurrect Deathguard Falgan",1,true) then return end
    return note
end

local function renderObjectives(b,row,width,theme,hasItem,hasDetail,assemblyState,landmarkHint,paintRoster,rosterRevision)
    local ready=row.complete and not row.partyOnly
    local list=not ready and not row.partyOnly and call(Q.GetQuestObjectives,row.id)
    local toolMerge=not ready and not row.partyOnly and lifecycle.rankVerifiedToolMerge[row.id]
    local fusedToolMethod,knownToolMethods
    local offset=math.max(0,fontOffset())
    local top=hasDetail and 42 or 24
    local used,height,iconsUsed,hitsUsed,lootLinks=0,top+2*offset,0,0,0
    local function add(label,indent,r,g,blue)
        used=used+1
        local f=b.objectives[used]
        if not f then f=text(b,"GameFontHighlightSmall"); f:SetWordWrap(true);b.objectives[used]=f end
        local lineTop=height
        f:ClearAllPoints()
        f:SetWordWrap(true)
        f:SetPoint("TOPLEFT",12+indent,-lineTop)
        f:SetWidth(math.max(90,width-(hasItem and 62 or 24)-indent))
        applyTypography(f,theme,10,"GameFontHighlightSmall")
        f:SetText(label)
        if r then f:SetTextColor(r,g,blue) else f:SetTextColor(unpack(theme.ink)) end
        f:Show()
        local rendered=f.GetStringHeight and f:GetStringHeight() or 12
        if not is(rendered,"number") or rendered<1 then rendered=12 end
        local lineHeight=math.max(12+fontOffset(),rendered)
        height=height+lineHeight+2
        return f,lineTop,lineHeight
    end
    if not row.partyOnly and lifecycle.standingView then
        local standing,status=call(AT.GetRankQuestStandingGate,row.id,list,ready,lifecycle.standingView)
        if is(standing,"string") then
            if status=="below" then add(standing,0,1,.68,.40)
            else add(standing,0,.56,.86,.83) end
        end
    end
    local inlineMobSize=18
    local function addObjectiveMobIcon(name,overflow,x,y,vendor,sourceItem,explicitNPC,lootObjective,sourceIndex,authored)
        iconsUsed=iconsUsed+1
        local icon=b.objectiveMobIcons[iconsUsed]
        if not icon then
            icon=CreateFrame("Button",nil,b)
            icon:SetSize(inlineMobSize,inlineMobSize)
            icon:RegisterForClicks("LeftButtonUp")
            icon:EnableMouse(true)
            icon:SetFrameLevel(b:GetFrameLevel()+2)
            icon.image=box(icon,"ARTWORK");icon.image:SetAllPoints(icon)
            icon.count=text(icon,"GameFontNormalSmall")
            icon.count:SetPoint("CENTER")
            wireObjectiveMobHover(icon,b)
            icon:SetScript("OnClick",function(self)
                if not objectiveMobIsCurrent(self,b) then return end
                hideObjectiveMobTip(self)
                if chooseQuestLivingObjective(self) then return end
                if self.mobName and not self.vendorItem and not self.npcObjective then
                    if lifecycle.lootClickCurrent(self) then chooseQuestMob(self.mobName) end
                elseif self.overflow then lifecycle.openOverflow(self,b)
                end
            end)
            b.objectiveMobIcons[iconsUsed]=icon
        end
        setObjectiveMob(icon,row.id,name,overflow,vendor,sourceItem,explicitNPC,lootObjective)
        lifecycle.bindLootClick(icon,sourceItem,lootObjective,sourceIndex)
        icon.authoredMobIDs=authored
        lifecycle.bindCombatClick(icon,sourceItem,lootObjective,sourceIndex,explicitNPC)
        icon.overflowSignature,icon.overflowRecord=nil,nil
        if overflow then icon.overflowSignature,icon.overflowRecord=lifecycle.overflowSignature(lootObjective) end
        icon.overflowNPCs=overflow and type(explicitNPC)=="table" and explicitNPC or nil
        icon:ClearAllPoints();icon:SetPoint("TOPLEFT",b,"TOPLEFT",x,-y)
        icon.count:SetShown(overflow~=nil)
        if overflow then
            icon.count:SetText("+"..#overflow)
            if icon.renderKey~="more" then icon.image:SetColorTexture(.17,.22,.24,.96);icon.renderKey="more" end
            icon:SetWidth(#overflow>=10 and 22 or 18)
        else
            icon:SetWidth(inlineMobSize)
            paintMobIcon(icon,false)
        end
        icon:Show()
    end
    local function addObjectiveMobHit(label,name,indent,y,h,vendor,sourceItem,explicitNPC,lootObjective,sourceIndex,authored)
        hitsUsed=hitsUsed+1
        local hit=b.objectiveMobHits[hitsUsed]
        if not hit then
            hit=CreateFrame("Button",nil,b)
            hit:RegisterForClicks("LeftButtonUp","RightButtonUp")
            hit:EnableMouse(true)
            hit:SetFrameLevel(b:GetFrameLevel()+2)
            wireObjectiveMobHover(hit,b)
            hit:SetScript("OnClick",function(self,key)
                if not objectiveMobIsCurrent(self,b) then return end
                hideObjectiveMobTip(self)
                if key=="RightButton" then
                    if lifecycle.combatClickCurrent(self) and (not self.authoredMobIDs
                        or not self.authoredMobIDs[self.mobName] or lifecycle.lootClickCurrent(self)) then openRowMenu(b) end
                elseif chooseQuestLivingObjective(self) then return
                elseif self.mobName and not self.vendorItem and not self.npcObjective
                    and lifecycle.lootClickCurrent(self) then chooseQuestMob(self.mobName) end
            end)
            b.objectiveMobHits[hitsUsed]=hit
        end
        -- Text and its first creature portrait must use the same exact held
        -- objective when rendering loot evidence. Keep click bindings below.
        setObjectiveMob(hit,row.id,name,nil,vendor,sourceItem,explicitNPC,lootObjective)
        lifecycle.bindLootClick(hit,sourceItem,lootObjective,sourceIndex)
        hit.authoredMobIDs=authored
        lifecycle.bindCombatClick(hit,sourceItem,lootObjective,sourceIndex,explicitNPC)
        local cap=label:GetWidth()
        local pixels=call(label.GetStringWidth,label) or call(label.GetUnboundedStringWidth,label)
        local hitWidth=is(pixels,"number") and pixels>0 and math.min(cap,pixels+3) or cap
        hit:ClearAllPoints()
        hit:SetPoint("TOPLEFT",b,"TOPLEFT",vendor and 12 or 12+indent,-y)
        hit:SetSize(vendor and cap+indent or hitWidth,vendor and math.max(h,inlineMobSize) or h)
        hit:Show()
    end
    local function addObjectiveWithMobs(label,names,done,sourceItem,explicitNPC,lootObjective,sourceIndex,authored)
        local function targetID(name)
            if type(explicitNPC)=="table" then return explicitNPC[name] end
            return explicitNPC
        end
        local stride=inlineMobSize+3
        local cap=math.max(90,width-(hasItem and 62 or 24))
        local cols=math.max(1,math.min(4,math.floor((cap-95)/stride)))
        local direct=#names
        local overflow
        if #names>math.min(3,cols) and cols>1 and MenuUtil and MenuUtil.CreateContextMenu then
            direct=math.min(3,cols-1)
            overflow={}
            for i=direct+1,#names do overflow[#overflow+1]=names[i] end
        end
        local units=direct+(overflow and 1 or 0)
        local indent=5+math.min(cols,units)*stride+(overflow and (#overflow>=10 and 7 or 3) or 0)
        local objective,y,h
        if done then objective,y,h=add(label,indent,.64,.78,.68)
        else objective,y,h=add(label,indent) end
        addObjectiveMobHit(objective,names[1],indent,y,h,nil,sourceItem,targetID(names[1]),lootObjective,sourceIndex,authored)
        for i=1,direct do
            addObjectiveMobIcon(names[i],nil,12+(i-1)%cols*stride,y+math.floor((i-1)/cols)*stride,nil,sourceItem,targetID(names[i]),lootObjective,sourceIndex,authored)
        end
        if overflow then addObjectiveMobIcon(nil,overflow,12+direct*stride,y,nil,sourceItem,explicitNPC,lootObjective,sourceIndex,authored) end
        height=math.max(height,y+math.ceil(units/cols)*stride+2)
    end
    local function addObjectiveWithNPC(label,name,npc,display,item,done,objectiveIndex,action,proof)
        local indent=inlineMobSize+7
        local f,y,h
        local actionLabel=targetOnlyLabels[action]
        label=(actionLabel and ("("..actionLabel[1]..")  ") or "(NPC)  ")..label
        if done then f,y,h=add(label,indent,.64,.78,.68)
        else f,y,h=add(label,indent) end
        local vendor={item=item,npc=npc,display=display,objective=objectiveIndex,action=action,proof=proof}
        addObjectiveMobIcon(name,nil,12,y,vendor)
        addObjectiveMobHit(f,name,indent,y,h,vendor)
        height=math.max(height,y+inlineMobSize+3)
    end
    local starterRecipient
    if ready then
        local note=lifecycle.readyQuestLogNote(row)
        if note then add("Game hand-in note: "..note,0,.56,.86,.83) end
        local map,x,y,npc,npcOnly,entity=lifecycle.readyDisplayPoint(row.id)
        local area,coords
        if id(map) and is(x,"number") and x>=0 and x<=1 and is(y,"number") and y>=0 and y<=1 then
            area=mapName(map)
            coords=string.format("%.1f, %.1f",x*100,y*100)
        end
        if not is(area,"string") or area=="" then area=nil end
        if not coords then area,npc,npcOnly=call(AT.GetReadyQuestTurnInArea,row.id) end
        if area or coords then add(area and coords and (area.."  |  "..coords) or area or coords,0) end
        local objectAction=not row.partyOnly and call(AT.GetRankQuestReadyObjectAction,row.id,map,area,npc,npcOnly)
        if is(objectAction,"string") then add(objectAction,0,.56,.86,.83) end
        if not row.partyOnly and (not is(npc,"string") or npc=="") then
            local recipient,recordedArea,landmark=call(AT.GetRankQuestRecordedReadyRecipient,row.id,map,area)
            if is(recipient,"nil") and not coords and is(npc,"nil") and is(npcOnly,"nil")
                and is(entity,"nil") and is(objectAction,"nil") and not row.failed and readReadyLogIndex(row) then
                recipient,recordedArea,landmark=call(AT.GetRankQuestLandmarkReference,row.id,map,area)
            end
            if is(recipient,"string") and recipient~="" then
                local where=not area and is(recordedArea,"string") and (" · "..recordedArea) or ""
                if not coords and is(landmark,"string") then where=" · "..landmark..where end
                add("Recorded hand-in: "..recipient..where,0,.93,.74,.38)
            end
        end
        if is(npc,"string") and npc~="" then
            starterRecipient=npc
            local token=npcOnly==true and call(AT.GetRankQuestNPCMacro,npc)
            local label,lineTop,lineHeight=add(npc,0,.93,.74,.38)
            if npcOnly==true then
                local cap=math.max(90,width-(hasItem and 62 or 24))
                local pixels=call(label.GetUnboundedStringWidth,label) or call(label.GetStringWidth,label)
                local hitWidth=is(pixels,"number") and pixels>0 and math.min(cap,pixels+4) or cap
                b.npcHit:ClearAllPoints()
                b.npcHit:SetPoint("TOPLEFT",b,"TOPLEFT",12,-lineTop)
                b.npcHit:SetSize(hitWidth,lineHeight)
                b.npcHit:Show()
                if token then b.turnInLabel,b.turnInName=b.npcHit,npc end
            end
        end
        if not row.partyOnly and not objectAction and npcOnly==true and coords then
            local landmark=call(AT.GetRankQuestReadyLandmark,row.id,map,area,npc,entity)
            if is(landmark,"string") then add("Hand-in landmark: "..landmark,0,.56,.86,.83) end
        end
    end
    local staffPhase=not row.partyOnly and call(AT.GetRankQuestMountainStaffPhase,row.id,list)
    if is(staffPhase,"string") then add(staffPhase,0,.56,.86,.83) end
    lifecycle.handInGear(row,list,add)
    local writ,marker=lifecycle.writDelivery(row,list)
    if is(marker,"string") then add(marker,0,.56,.86,.83) end
    if is(writ,"string") then add(writ,0,.93,.78,.45) end
    local correspondence=not row.partyOnly and call(AT.GetRankQuestOpeningLetterHint,row.id,list,not not ready,starterRecipient)
    if is(correspondence,"string") then add(correspondence,0,.56,.86,.83) end
    if b.feeText then
        local stockMoney,unpaidMoney
        for _,o in ipairs(is(list,"table") and list or {}) do
            local kind=field(o,"type")
            local typ=field(o,"objectiveType")
            local wording=field(o,"text")
            if (kind=="money" or typ==8) and is(wording,"string") and wording~="" then
                stockMoney=true
                if kind=="money" or is(kind,"nil") then
                    unpaidMoney=unpaidMoney or field(o,"finished")==false
                end
            end
        end
        if not stockMoney then add(b.feeText,0,1,b.feeShort and .52 or .78,.40)
        elseif unpaidMoney and b.feeShort then
            -- Keep the stock objective intact; show only the live carried-coin
            -- deficit for a native outstanding money objective on this quest.
            add("Quest cost shortfall: "..lifecycle.feeCoins(b.feeShort),0,1,.52,.40)
        end
    end
    local profession=not row.partyOnly and call(AT.GetRankQuestProfessionStep,row.id,list,ready)
    if is(profession,"string") then add(profession,0,.56,.86,.83) end
    if not row.partyOnly and not ready then
        local sequence=call(AT.GetRankQuestAuthoredSequence,row.id,list)
        if is(sequence,"string") then add(sequence,0,.56,.86,.83) end
    end
    local scripted=not ready and not row.partyOnly and call(AT.GetRankQuestScriptedFieldHint,row.id,list)
    if is(scripted,"string") then add(scripted,0,.56,.86,.83) end
    local lesson=not ready and not row.partyOnly and not scripted and call(AT.GetRankQuestHunterLesson,row.id,list)
    if is(lesson,"string") then add(lesson,0,.56,.86,.83) end
    if not ready and not row.partyOnly and not scripted and not lesson then
        local rite,other=call(AT.GetRankQuestNativeClassRite,row.id,list)
        if is(rite,"string") then add(rite,0,.56,.86,.83) end
        if is(other,"string") then add(other,0,.56,.86,.83) end
    end
    local mountPreview=not row.partyOnly and call(AT.GetRankQuestMountInspection,row.id,list,ready)
    if is(mountPreview,"string") then add(mountPreview,0,.56,.86,.83) end
    local binaryCriteria,criteriaNote,paintedCriterion
    if not ready and not row.partyOnly then
        binaryCriteria,criteriaNote=call(AT.GetRankQuestBinaryCriteriaPresentation,row.id,list)
    end
    local partyEnabled=AT.db.questPartyProgress~=false
    local showParty=partyEnabled and inlineParty
    local missing,missingGUIDs,offered={}, {}, {}
    if showParty and not row.partyOnly and Share.value(Q.IsPushableQuest,row.id)==true then
        local uncertain
        if not paintRoster or rosterRevision~=Share.rosterRevision then
            rosterRevision=Share.rosterRevision
            paintRoster=Share.roster()
        end
        missing,uncertain,offered=Share.missing(row.id,paintRoster)
        for _,member in ipairs(missing) do missingGUIDs[member.guid]=true end
        for _,member in ipairs(offered) do missingGUIDs[member.guid]=true end
    end
    local function partyLine(line,indent)
        if theme.minimal then add(line,indent,.56,.90,.87)
        else add(line,indent,.12,.35,.32) end
    end
    if is(list,"table") then
        local shownFieldHint,shownCreditHints,shownWitnessedField
        local vendorQuestActive,shownRubbing,shownHuntLandmarks,shownActionNote,shownCollectionPlace
        local shownNativeObjects,shownAccess
        if not ready and not row.partyOnly and lifecycle.campingView then
            local training,ranks,skills=call(AT.GetRankQuestSkillIssue,row.id,list,lifecycle.campingView)
            if is(training,"string") and is(ranks,"string") and is(skills,"table") then
                add(training,0,.56,.86,.83)
                add(ranks,0,.56,.86,.83)
                for _,skill in ipairs(skills) do
                    if id(skill) then lifecycle.campingView.shown[skill]=true end
                end
            end
        end
        for objectiveIndex,o in ipairs(list) do
            local label=field(o,"text")
            if is(label,"nil") or is(label,"string") and label=="" then
                local direction=not row.partyOnly and (call(AT.GetRankQuestExplorationHint,row.id,o,list)
                    or call(AT.GetRankQuestExactObjectWork,row.id,o))
                if is(direction,"string") then add(direction,0,.56,.86,.83) end
                if not row.partyOnly and not ready then
                    local name,have,need=call(AT.GetRankQuestHeldObjectName,row.id,o,list)
                    if is(name,"string") then
                        add(("Object: %s (%d/%d)"):format(name,have,need),0,.62,.85,.82)
                    end
                end
            elseif is(label,"string") then
                local done=field(o,"finished")==true
                local kill,killNpc
                if not done then kill,killNpc=call(AT.GetQuestKillMobName,row.id,o,label) end
                local item=objectiveDropItem(row.id,o,label)
                local dungeonRole,rubbing
                if not ready and not done and not row.partyOnly then
                    dungeonRole,rubbing=lifecycle.dungeonCollectionRole(row,o,item,list)
                end
                local findNpc,findId,findDisplay,objectiveAction,trainerPortrait
                if not done and (not item or call(AT.HasQuestDialogueItems,row.id)) then
                    findNpc,findId,findDisplay,objectiveAction,trainerPortrait=call(AT.GetRankQuestObjectiveNPC or AT.GetQuestObjectiveNPC,row.id,o,label,list)
                end
                local vendor,npc,display,vendorProof
                if not done and not ready and not row.partyOnly and not findNpc and id(item) then
                    vendor,npc,display=call(AT.GetQuestObjectiveVendor,row.id,item)
                    if vendor then
                        if vendorQuestActive==nil then vendorQuestActive=lifecycle.currentVendorQuest(row.id)==true end
                        local caption,record,need=lifecycle.vendorObjectiveProof(row.id,o,item)
                        if vendorQuestActive and caption then
                            vendorProof={index=objectiveIndex,caption=caption,record=record,need=need}
                        else vendor=nil end
                    end
                end
                local captureNames,captureIDs
                if item and not done then captureNames,captureIDs=call(AT.GetQuestCaptureCombatSources,row.id,item) end
                local objectWork=not row.partyOnly and not done and call(AT.GetRankQuestExactObjectWork,row.id,o)
                local objectItem=not row.partyOnly and not done and not item and not objectWork
                    and call(AT.GetRankQuestObjectItemState,row.id,o)
                local acquisition,unused,campingSkill
                if not done then
                    acquisition=objectWork or objectItem
                    if not acquisition then
                        acquisition,unused,campingSkill=call(AT.GetQuestObjectiveAcquisitionHint,row.id,item,o,
                            not row.partyOnly and lifecycle.campingView or nil)
                    end
                end
                local fieldHint=not row.partyOnly and not done and not acquisition
                    and (call(AT.GetRankQuestNativeFieldHint,row.id,o)
                        or call(AT.GetRankQuestExplorationHint,row.id,o,list))
                if is(fieldHint,"string") and fieldHint~=shownFieldHint then
                    shownFieldHint=fieldHint
                    if findNpc then label=label.."  |cff9bd6d4"..fieldHint.."|r"
                    else acquisition=fieldHint end
                end
                local creditHint=not row.partyOnly and not done and not acquisition and not fieldHint
                    and (call(AT.GetRankQuestCreditActionHint,row.id,o)
                        or call(AT.GetRankQuestItemFieldHint,row.id,item,o))
                if is(creditHint,"string") and not (shownCreditHints and shownCreditHints[creditHint]) then
                    shownCreditHints=shownCreditHints or {}
                    shownCreditHints[creditHint]=true
                    label=label.."  |cff9bd6d4"..creditHint.."|r"
                end
                local delivery,omitLoot
                if not done and not ready and not row.partyOnly and not acquisition and not creditHint
                    and not captureNames and not vendor and not findNpc then
                    delivery,omitLoot=call(AT.GetRankQuestDeliveryContext,row.id,o,item,list)
                end
                if not omitLoot and not done and not acquisition and not captureNames and not vendor and not findNpc and AT.db.rankQuestDropRates~=false and item then
                    label=label..AT.GetRankQuestLootAnnotation(row.id,item,o)
                end
                local bullet=done and not theme.minimal and "|cff8bd1a2+|r " or ""
                local names,sourceIDs,authored,dungeonSources
                -- A native completed item row is historical progress, not a
                -- target suggestion. Keep its counter, but don't show corpse
                -- buttons or an overflow menu for that fulfilled objective.
                -- The active sibling's sources and the chosen macro stay unchanged.
                if not omitLoot and not done and id(item) then
                    local _,_,differentObjective=AT.GetRankQuestOpenedLootSample(row.id,item,o)
                    if not differentObjective then
                        local sourceKey
                        names,sourceKey,sourceIDs=call(AT.GetQuestDropMobNames,item,row.id,o)
                        names,sourceIDs,authored,dungeonSources=lifecycle.mergeAuthoredItemMobs(row.id,item,o,names,sourceIDs,list)
                    end
                end
                local combatNames,combatIDs
                if not item and not done then
                    combatNames,combatIDs=call(AT.GetQuestCombatSources,row.id,o,label)
                    if not combatNames and not findNpc and is(creditHint,"string") then
                        local raw=field(o,"text")
                        local choices,ids=call(AT.GetQuestCombatSources,row.id,o,raw)
                        -- Read the verified actor from the unadorned native objective,
                        -- not its rank/quest instructions. Ambiguous display names
                        -- still cannot gain a new exact manual targeting option.
                        if is(choices,"table") and is(ids,"table") then
                            for _,name in ipairs(choices) do
                                if id(ids[name]) then
                                    combatNames=combatNames or {}
                                    combatNames[#combatNames+1]=name
                                end
                            end
                            if combatNames then combatIDs=ids end
                        end
                    end
                end
                local choices=not item and not done and call(AT.GetQuestObjectiveTargetChoices,row.id,o,label)
                local creditPending=not done and not ready and not item and not row.partyOnly
                    and (kill or combatNames) and not findNpc and not choices and not objectWork and not objectItem
                    and call(AT.IsRankQuestDungeonKillQuotaPending,row.id,o,list)
                if omitLoot then add(bullet..label,0)
                elseif creditPending then
                    -- This exact objective reached its kill count, not
                    -- necessarily its native completion or the hand-in.
                    if is(acquisition,"string") and acquisition~="" then label=label.."  |cff9bd6d4"..acquisition.."|r" end
                    add(bullet..label,0)
                    add("Kill count met; quest credit not yet confirmed.",16,.76,.71,.55)
                elseif objectWork then add(bullet..label.."  |cff9bd6d4"..objectWork.."|r",0)
                elseif vendor then addObjectiveWithNPC(label,vendor,npc,display,item,false,nil,nil,vendorProof)
                elseif captureNames then
                    local prep=call(AT.GetQuestLootPreparationHint,row.id,item,o)
                    if toolMerge and item==toolMerge[1] and knownToolMethods==nil then
                        prep,fusedToolMethod,knownToolMethods=lifecycle.mergeShownRankTool(row.id,item,prep,list,toolMerge)
                    end
                    if is(prep,"string") and prep~="" then label=label.."  |cff9bd6d4"..prep.."|r" end
                    addObjectiveWithMobs(bullet..label,captureNames,false,nil,captureIDs)
                elseif combatNames then
                    if is(acquisition,"string") and acquisition~="" then label=label.."  |cff9bd6d4"..acquisition.."|r" end
                    addObjectiveWithMobs(bullet..label,combatNames,false,nil,combatIDs,o,objectiveIndex)
                elseif choices then
                    add(bullet..label,0)
                    for _,choice in ipairs(choices) do
                        addObjectiveWithNPC(choice.name.." ("..choice.instruction..")",choice.name,choice.npc,choice.display,nil,done,objectiveIndex,choice.action)
                    end
                elseif findNpc then
                    if trainerPortrait and is(acquisition,"string") and acquisition~="" then
                        label=label.."  |cff9bd6d4"..acquisition.."|r"
                    end
                    addObjectiveWithNPC(label,findNpc,findId,findDisplay,nil,done,objectiveIndex,objectiveAction)
                elseif kill then addObjectiveWithMobs(bullet..label,{kill},false,nil,killNpc,o,objectiveIndex)
                elseif acquisition then
                    if toolMerge and item==toolMerge[1] and knownToolMethods==nil then
                        acquisition,fusedToolMethod,knownToolMethods=lifecycle.mergeShownRankTool(row.id,item,acquisition,list,toolMerge)
                    end
                    local withMethod=bullet..label.."  |cff9bd6d4"..acquisition.."|r"
                    if dungeonSources and not objectWork and not objectItem then
                        addObjectiveWithMobs(withMethod,names,false,item,sourceIDs,o,objectiveIndex,authored)
                    else add(withMethod,0) end
                    if id(campingSkill) and lifecycle.campingView then lifecycle.campingView.shown[campingSkill]=true end
                elseif names and #names>0 then
                    local prep=not done and call(AT.GetQuestLootPreparationHint,row.id,item,o)
                    if toolMerge and item==toolMerge[1] and knownToolMethods==nil then
                        prep,fusedToolMethod,knownToolMethods=lifecycle.mergeShownRankTool(row.id,item,prep,list,toolMerge)
                    end
                    if is(prep,"string") and prep~="" then label=label.."  |cff9bd6d4"..prep.."|r" end
                    -- A sourced collection can have both a clickable creature and a real world object.
                    local object=not done and not rubbing and call(AT.GetQuestLootObjectName,row.id,item,o)
                    if is(object,"string") and object~="" then
                        local detail=label:find(object,1,true) and "Also loot object" or "Also loot: "..object
                        label=label.."  |cff9bd6d4"..detail.."|r"
                    end
                    addObjectiveWithMobs(bullet..label,names,false,item,sourceIDs,o,objectiveIndex,authored)
                elseif binaryCriteria and binaryCriteria[o] then
                    -- Change only this existing non-interactive caption.
                    -- Native labels still drive all click/target classifiers above.
                    if done then add(bullet..binaryCriteria[o],0,.64,.78,.68)
                    else add(binaryCriteria[o],0) end
                    paintedCriterion=true
                elseif done then add(bullet..label,0,.64,.78,.68)
                else
                    local object=not rubbing and call(AT.GetQuestLootObjectName,row.id,item,o)
                    if is(object,"string") and object~="" then
                        -- The in-game item often shares its object's name.
                        local detail=label:find(object,1,true) and "Loot object" or "Loot: "..object
                        label=label.."  |cff9bd6d4"..detail.."|r"
                    end
                    add(bullet..label,0)
                end
                if not ready and not done and not row.partyOnly and not item and not omitLoot
                    and not acquisition and not creditHint and not fieldHint then
                    -- The note is a label only, below the original objective.
                    -- Do not widen an NPC/creature button's clickable area.
                    local note=call(AT.GetRankQuestVerifiedObjectiveDirection,row.id,o,list)
                    if is(note,"string") then add(note,16,.56,.86,.83) end
                end
                if not ready and not done and not row.partyOnly and not acquisition and not creditHint
                    and not fieldHint and not delivery and not omitLoot then
                    local action=call(AT.GetRankQuestNativeActionNote,row.id,o,list)
                    if is(action,"string") and not (shownActionNote and shownActionNote[action]) then
                        shownActionNote=shownActionNote or {}
                        shownActionNote[action]=true
                        add(action,16,.56,.86,.83)
                    end
                end
                if not ready and not done and not row.partyOnly and item and not acquisition and not fieldHint
                    and (not creditHint or row.id==540 or row.id==1089) and not delivery and not omitLoot then
                    local place=call(AT.GetRankQuestAuthoredCollectionPlace,row.id,item,o,list)
                    if is(place,"string") and not (shownCollectionPlace and shownCollectionPlace[place]) then
                        shownCollectionPlace=shownCollectionPlace or {}
                        shownCollectionPlace[place]=true
                        add(place,16,.56,.86,.83)
                    end
                end
                if not ready and not done and not row.partyOnly and not shownWitnessedField
                    and not acquisition and not creditHint and not fieldHint and not delivery
                    and not captureNames and not vendor and not findNpc and not omitLoot then
                    local direction=call(AT.GetRankQuestWitnessedFieldDirections,row.id,o,list)
                    if is(direction,"string") then
                        shownWitnessedField=true
                        add("Field directions: "..direction,16,.56,.86,.83)
                    end
                end
                if not ready and not done and not row.partyOnly and not omitLoot and not is(delivery,"string")
                    and not captureNames and not vendor and not findNpc and field(o,"type")=="item" then
                    local pickup=call(AT.GetRankQuestNamedPickupDirection,row.id,item,o,list)
                    if is(pickup,"string") then add("Pickup · "..pickup,16,.56,.86,.83) end
                end
                if is(delivery,"string") then add("Delivery step: "..delivery,0,.56,.86,.83) end
                if not ready and not row.partyOnly and not is(delivery,"string")
                    and field(o,"type")=="item" and not captureNames and not vendor and not findNpc and not objectWork and not objectItem then
                    local handOff=call(AT.GetRankQuestDirectedHandoff,row.id,item,o,list)
                    if is(handOff,"string") then add(handOff,16,.56,.86,.83) end
                end
                if not done and not ready and not row.partyOnly and not omitLoot
                    and not captureNames and not vendor and not findNpc and not objectWork and not objectItem
                    and not acquisition and not creditHint and not delivery and field(o,"type")=="item" then
                    local objectNote=call(AT.GetRankQuestNativeListedObjects,row.id,item,o,list)
                    if is(objectNote,"string") and not (shownNativeObjects and shownNativeObjects[objectNote]) then
                        shownNativeObjects=shownNativeObjects or {}
                        shownNativeObjects[objectNote]=true
                        add("Listed pickup: "..objectNote,16,.56,.86,.83)
                    end
                end
                if not done and not ready and not row.partyOnly and not omitLoot and field(o,"type")=="item" then
                    local note=call(AT.GetRankQuestRecordedDungeonMaterial,row.id,item,o,list)
                    if not note and not captureNames and not vendor and not findNpc and not objectWork and not objectItem then
                        note=call(AT.GetRankQuestAuthoredOutdoorSourceCue,row.id,item,o,list)
                            or call(AT.GetRankQuestNativeListedCreatures,row.id,item,o,list)
                    end
                    if is(note,"string") then add(note,16,.56,.86,.83) end
                end
                if not done and not ready and not row.partyOnly and not item
                    and (field(o,"type")=="gameObject" or field(o,"type")=="object") then
                    local name=call(AT.GetRankQuestHeldObjectName,row.id,o,list)
                    if is(name,"string") and not label:lower():find(name:lower(),1,true) then
                        add("Object: "..name,0,.62,.85,.82)
                    end
                end
                if not done and not ready and not row.partyOnly and not item
                    and not acquisition and not creditHint and not findNpc and not choices and not dungeonRole then
                    local where=call(AT.GetRankQuestVerifiedHuntLandmark,row.id,o)
                    if is(where,"string") and not (shownHuntLandmarks and shownHuntLandmarks[where]) then
                        shownHuntLandmarks=shownHuntLandmarks or {}
                        shownHuntLandmarks[where]=true
                        add(where,0,.56,.86,.83)
                    end
                end
                if dungeonRole and (not rubbing or not shownRubbing) then
                    add(dungeonRole,0,.56,.86,.83)
                    if rubbing then shownRubbing=true end
                end
                if not done and not ready and not row.partyOnly then
                    local setup=call(AT.GetRankQuestRecordedEncounterSetup,row.id,o,list,item)
                    if is(setup,"string") then add("Encounter setup: "..setup,16,.56,.86,.83) end
                    if not shownAccess then
                        local access=call(AT.GetRankQuestRecordedAccessHint,row.id,o,list,item)
                        if is(access,"string") then
                            add("Access clue: "..access,16,.56,.86,.83)
                            shownAccess=true
                        end
                    end
                    local bankNote=lifecycle.bankTurnInHint(row,o,item)
                        or lifecycle.bankOrdinaryTurnInHint(row,o,item,list)
                    if bankNote then add(bankNote,0,.72,.86,1) end
                    local landmark=lifecycle.incursionItemLandmark(row,o,item,list)
                    if landmark then add(landmark,0,.56,.86,.83) end
                end
                if not omitLoot and not done and not row.partyOnly and id(item) then
                    local count=lifecycle.recentOpenedCount(row.id,item,o,"object",list)
                    if count>0 then
                        local f,y,h=add(("Recorded object sources (%d)"):format(count),0,.58,.83,.87)
                        lootLinks=lootLinks+1
                        lifecycle.openedReceiptAnchor(b,lootLinks,row.id,item,o,f,y,h,"object")
                    end
                    if not acquisition and not captureNames and not vendor and not findNpc then
                        count=lifecycle.recentOpenedCount(row.id,item,o,"creature")
                        if count>0 then
                            local f,y,h=add(("Recent creature observations (%d)"):format(count),0,.58,.83,.87)
                            lootLinks=lootLinks+1
                            lifecycle.openedReceiptAnchor(b,lootLinks,row.id,item,o,f,y,h,"creature")
                        end
                    end
                    if not objectWork and not captureNames and not findNpc then
                        local count,mode,build=lifecycle.recentOpenedCount(row.id,item,o,"material")
                        if count>0 then
                            local f,y,h=add(("Recorded material sources (%d)"):format(count),0,.58,.83,.87)
                            lootLinks=lootLinks+1
                            lifecycle.openedReceiptAnchor(b,lootLinks,row.id,item,o,f,y,h,"material",mode,build)
                        end
                        local gathered,gatherMode,gatherBuild,method=lifecycle.recentOpenedCount(row.id,item,o,"profession",list)
                        if gathered>0 and method then
                            local f,y,h=add(("Recorded %s sources (%d)"):format(method,gathered),0,.58,.83,.87)
                            lootLinks=lootLinks+1
                            lifecycle.openedReceiptAnchor(b,lootLinks,row.id,item,o,f,y,h,"profession",gatherMode,gatherBuild)
                        end
                    end
                end
                if not omitLoot and not done and not acquisition and not captureNames and not vendor and not findNpc and id(item) then
                    local count=lifecycle.hiddenEvidenceCount(row.id,item,o)
                    if count>0 then
                        local f,y,h=add(("More recorded loot sources (%d)"):format(count),0,.58,.83,.87)
                        lootLinks=lootLinks+1
                        lifecycle.openedReceiptAnchor(b,lootLinks,row.id,item,o,f,y,h)
                    end
                end
            end
        end
    end
    if paintedCriterion and is(criteriaNote,"string") then add(criteriaNote,0,.56,.86,.83) end
    lifecycle.hideOpenedReceipts(b,lootLinks+1)
    if not row.partyOnly and not row.failed then
        for _,line in ipairs(call(AT.GetRankQuestSummonStageLines,row.id,ready==true) or {}) do
            add(line,0,.56,.86,.83)
        end
    end
    if not ready and not row.partyOnly then
        if not row.failed then
            for _,line in ipairs(call(AT.GetRankQuestSummonItemLines,row.id,list) or {}) do
                add(line,0,.56,.86,.83)
            end
        end
        local checklist=call(AT.GetRankQuestDungeonChecklist,row.id,list)
        if is(checklist,"string") then add(checklist,0,.56,.86,.83) end
        local missionStep=call(AT.GetRankQuestIncursionMissionStep,row.id,list)
        if is(missionStep,"string") then add(missionStep,0,.56,.86,.83) end
        local methods=knownToolMethods
        if methods==nil then methods=call(AT.GetRankQuestSuppliedToolMethods,row.id,list) end
        for _,method in ipairs(is(methods,"table") and methods or {}) do
            if method~=fusedToolMethod then add("Tool method: "..method,0,.56,.86,.83) end
        end
        local missingTool=call(AT.GetRankQuestMissingToolHint,row.id,list)
        if is(missingTool,"string") then add(missingTool,0,1,.68,.40) end
        local _,phaseAction=call(AT.GetRankQuestToolPhaseHandoff,row.id,list)
        local nextAction=phaseAction or call(AT.GetRankQuestHeldItemStep,row.id,list) or landmarkHint
        if is(nextAction,"string") and nextAction~="" then
            add("|cff9bd6d4Next: "..nextAction.."|r",0)
        end
        if assemblyState and assemblyState.hint then add("|cff9bd6d4"..assemblyState.hint.."|r",0) end
        for _,part in ipairs(call(AT.GetMissingQuestVendorComponents,row.id,list) or {}) do
            if not lifecycle.currentVendorQuest(row.id) then break end
            addObjectiveWithNPC("Buy "..part.name,part.vendor,part.npc,part.display,part.item,false)
        end
    end
    if showParty and row.partyPending then
        for _,member in ipairs(row.party and row.party.members or {}) do
            local counts=member.counts or member.lastCounts
            local current,total=0,0
            for _,o in ipairs(counts or {}) do current,total=current+o.current,total+o.total end
            if not missingGUIDs[member.guid] then
                if member.countedFullPending and total>0 then
                    partyLine(member.name.."  "..current.."/"..total.." reported; more quest progress pending",0)
                elseif total>current then
                    local qualifier=member.lastCounts and " (last reported)" or member.countsPartial and " (reported objectives)" or ""
                    partyLine(member.name.."  "..current.."/"..total..qualifier,0)
                end
            end
        end
    end
    for _,member in ipairs(offered) do partyLine(member.name.."  -  Offer pending",0) end
    if #offered>0 then
        for _,member in ipairs(missing) do add(member.name.."  -  Not on quest",0,1,.31,.29) end
        missing={} -- no group-wide retry while a prior recipient is deciding
    end
    b.partyShareButtons=b.partyShareButtons or {}
    for i,member in ipairs(missing) do
        local label,lineTop,lineHeight=add(member.name.."  -  Not on quest",0,1,.31,.29)
        if not theme.minimal then label:SetTextColor(.72,.16,.12) end
        label:SetWordWrap(false)
        local cap=math.max(70,label:GetWidth()-22)
        label:SetWidth(cap)
        local labelWidth=call(label.GetUnboundedStringWidth,label) or cap
        if not is(labelWidth,"number") then labelWidth=cap end
        local arrow=b.partyShareButtons[i]
        if not arrow then
            arrow=CreateFrame("Button",nil,b)
            arrow:RegisterForClicks("LeftButtonUp");arrow:EnableMouse(true)
            arrow:SetSize(18,18);arrow:SetFrameLevel(b:GetFrameLevel()+3)
            local icon=box(arrow,"ARTWORK");icon:SetAllPoints(arrow)
            icon:SetTexture("Interface\\AddOns\\NQT\\ShareArrow.tga")
            arrow:SetScript("OnEnter",function(self)
                if not self.memberName or not GameTooltip then return end
                GameTooltip:SetOwner(self,"ANCHOR_TOP");GameTooltip:SetText("Offer quest to "..self.memberName)
                GameTooltip:AddLine("WoW shares with eligible party members.",.8,.88,.85,true);GameTooltip:Show()
            end)
            arrow:SetScript("OnLeave",function(self)
                if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
            end)
            arrow:SetScript("OnClick",function(self)
                if not (inlineParty and AT.db and AT.db.questPartyProgress~=false and self.questID==b.qid
                    and self.memberGUID and self:IsVisible()) then return end
                if shareJob then shareNotice("Stop or finish the bulk share first.");return end
                local title,name=self.questTitle,self.memberName
                local result=Share.attempt(self.questID,title,self.memberGUID)
                if result=="attempted" then shareNotice("Group offer attempted: "..title)
                elseif result=="wait" then shareNotice("Wait a moment before sending another offer.")
                elseif result=="pending" then shareNotice("A group offer for this quest is still pending.")
                elseif result=="stopped" then shareNotice("Sharing is unavailable during combat or outside a party.")
                elseif result=="blocked" then shareNotice("WoW blocked that share.")
                else shareNotice(name.." is no longer a verified recipient.") end
                AT.RefreshQuestHUD()
                Share.refresh()
            end)
            b.partyShareButtons[i]=arrow
        end
        arrow.questID,arrow.questTitle,arrow.memberGUID,arrow.memberName=row.id,row.title,member.guid,member.name
        arrow:ClearAllPoints()
        arrow:SetPoint("LEFT",label,"LEFT",math.min(cap,labelWidth)+4,0)
        arrow:Show()
        height=math.max(height,lineTop+math.max(18,lineHeight)+2)
    end
    for i=#missing+1,#b.partyShareButtons do
        local arrow=b.partyShareButtons[i]
        arrow.questID,arrow.questTitle,arrow.memberGUID,arrow.memberName=nil,nil,nil,nil
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(arrow) then GameTooltip:Hide() end
        arrow:Hide()
    end
    for i=used+1,#b.objectives do
        b.objectives[i]:Hide()
        b.objectives[i]:SetText("")
    end
    resetObjectiveMobButtons(b.objectiveMobIcons,iconsUsed+1)
    resetObjectiveMobButtons(b.objectiveMobHits,hitsUsed+1)
    local minimum=hasItem and 66 or (hasDetail and 49 or 30+offset)
    return math.max(height+3,minimum),paintRoster,rosterRevision
end

local difficultyColors={
    {"Trivial",.60,.60,.60}, {"Easy",.34,.82,.38}, {"Fair",1,.89,.20},
    {"Difficult",1,.49,.19}, {"Impossible",1,.26,.22},
}
local function difficulty(row)
    local enum=Enum and Enum.RelativeContentDifficulty
    if enum and C_PlayerInfo and (not HaveQuestData or call(HaveQuestData,row.id)==true) then
        local kind=call(C_PlayerInfo.GetContentDifficultyQuestForPlayer,row.id)
        if is(kind,"number") then
            for _,info in ipairs(difficultyColors) do
                if enum[info[1]]==kind then return info[2],info[3],info[4] end
            end
        end
    end
    local native=call(GetQuestDifficultyColor,row.level)
    return field(native,"r"),field(native,"g"),field(native,"b")
end

local function rewardVisible(region)
    local visible=call(region and region.IsVisible,region)
    return is(visible,"boolean") and visible
end

local function liveRewardCreature()
    local exists,isPlayer=call(UnitExists,"questnpc"),call(UnitIsPlayer,"questnpc")
    return is(exists,"boolean") and exists and is(isPlayer,"boolean") and not isPlayer
end

local function readyRewardPane()
    local frame,panel,button=QuestFrame,QuestFrameRewardPanel,QuestFrameCompleteQuestButton
    local info,rewards=QuestInfoFrame,QuestInfoRewardsFrame
    if not rewardVisible(frame) or not rewardVisible(panel) or not rewardVisible(button)
        or field(info,"acceptButton")~=button or field(info,"rewardsFrame")~=rewards
        or not rewardVisible(rewards) then return end
    for _,key in ipairs({"questLog","mapView"}) do
        if not ordinary(info[key]) or (info[key]~=nil and info[key]~=false) then return end
    end
    return rewards
end

local function liveReadyRewardXP(row)
    if not row.complete or row.failed or not Q or type(GetRewardXP)~="function" then return end
    local version,build=call(GetBuildInfo)
    if not is(version,"string") or version~="1.60.1"
        or not (is(build,"string") or id(build)) or tonumber(build)~=71346 then return end
    local rewards=readyRewardPane()
    local frame=field(rewards,"XPFrame")
    local label=field(frame,"ValueText")
    if not rewardVisible(frame) or not rewardVisible(label) then return end
    local owner,settings,shown=AT.char,AT.db,call(label.GetText,label)
    local qid,title=call(GetQuestID),call(GetTitleText)
    if not id(qid) or qid~=row.id or not is(title,"string") or title~=row.title
        or not is(shown,"string") or shown=="" or #shown>40 then return end
    local index=readReadyLogIndex(row)
    if not index then return end
    local player,actor,level=call(UnitGUID,"player"),call(UnitGUID,"questnpc"),call(UnitLevel,"player")
    if not is(player,"string") or not player:match("^Player%-%d+%-%x+$")
        or not is(actor,"string") or not actor:match("^Creature%-%d+%-%d+%-%d+%-%d+%-%d+%-%x+$")
        or not id(level) or not liveRewardCreature() then return end

    -- This is the same query the native reward panel uses, not a quest-log
    -- selection. Match its visibly rendered number; ignore cold or zero XP.
    local xp=call(GetRewardXP)
    local formatted=id(xp) and xp<=2147483647 and call(BreakUpLargeNumbers,xp)
    if not is(formatted,"string") or formatted~=shown or AT.char~=owner or AT.db~=settings
        or not lifecycle.wants() or settings.questHUDCollapsed or readyRewardPane()~=rewards
        or field(rewards,"XPFrame")~=frame or field(frame,"ValueText")~=label then return end
    local q,t=call(GetQuestID),call(GetTitleText)
    local p,g,l=call(UnitGUID,"player"),call(UnitGUID,"questnpc"),call(UnitLevel,"player")
    local current=call(label.GetText,label)
    if not id(q) or q~=qid or not is(t,"string") or t~=title
        or not is(p,"string") or p~=player or not is(g,"string") or g~=actor
        or not id(l) or l~=level or not is(current,"string") or current~=shown
        or not rewardVisible(frame) or not rewardVisible(label) or not liveRewardCreature()
        or readReadyLogIndex(row)~=index then return end
    lifecycle.nativeReadyRewardPainted=true
    return xp
end

-- One ordinary reward receipt per owned quest per existing paint. The
-- same number supplies both its row label and all enclosing category
-- totals; never infer monster XP or sum the already-rounded labels.
function lifecycle.questRewardXP(row,cache)
    if row.partyOnly or not id(row.id) then return end
    local prior=cache[row.id]
    if prior~=nil then return prior~=false and prior or nil end
    local xp=liveReadyRewardXP(row) or call(GetQuestLogRewardXP,row.id)
    if not is(xp,"number") then xp=call(Q and Q.GetQuestRewardXP,row.id) end
    -- Known zero differs from absent/opaque/inconsistent reward evidence.
    if not (is(xp,"number") and xp>=0 and xp<=2147483647 and xp%1==0) then xp=nil end
    cache[row.id]=xp~=nil and xp or false
    return xp
end

local function questXPLabel(xp)
    if xp==nil then return end
    if xp<1000 then return tostring(xp).." XP" end
    local scale,suffix=1000,"k"
    if xp>=999500 then scale,suffix=1000000,"m" end
    local n=xp/scale
    local precision=n<99.95 and 10 or 1
    local rounded=math.floor(n*precision+.5)/precision
    return tostring(rounded)..suffix.." XP"
end

function lifecycle.branchRewardXP(entries,cache)
    local seen,known,unknown,sum={},0,0,0
    for _,entry in ipairs(entries) do
        local row=entry.row
        -- Party-only and synthetic tracking-chain placeholders cannot
        -- contribute a reward belonging to the current character.
        if row and not row.partyOnly and id(row.id) and not seen[row.id] then
            seen[row.id]=true
            local xp=lifecycle.questRewardXP(row,cache)
            if xp~=nil then known=known+1;sum=sum+xp
            else unknown=unknown+1 end
        end
    end
    if known==0 then return "— XP",false end
    local text=questXPLabel(sum)
    if unknown>0 then text=text:gsub(" XP$","+ XP") end
    return text,true
end

-- Native font metrics, not a fixed right gutter. Keep the count legible
-- even when a long localized zone name is clipped at minimum HUD width.
function lifecycle.branchRewardLayout(branch,branchWidth,chain)
    local function pixels(region)
        local w=call(region.GetUnboundedStringWidth,region) or call(region.GetStringWidth,region)
        if is(w,"number") and w>0 and w<math.huge then return math.ceil(w)+2 end
        return #(call(region.GetText,region) or "")*8+2
    end
    if chain then
        -- Keep the pre-existing synthetic tracking-slot layout/hint.
        branch.countText:Hide();branch.total:SetWidth(pixels(branch.total))
        branch.label:SetWidth(math.max(60,branchWidth-166));return
    end
    local rightWidth=math.max(1,math.min(branchWidth-24,pixels(branch.total)))
    branch.total:SetWidth(rightWidth)
    local leftBudget=math.max(1,branchWidth-9-8-rightWidth-8)
    local countWidth=math.max(1,math.min(leftBudget-5,pixels(branch.countText)))
    branch.countText:SetWidth(countWidth)
    branch.label:SetWidth(math.max(1,math.min(pixels(branch.label),leftBudget-countWidth-4)))
    branch.countText:ClearAllPoints()
    branch.countText:SetPoint("LEFT",branch.label,"RIGHT",4,0)
    branch.countText:Show()
end

local function displayTitle(label,row,theme)
    local r,g,b=unpack(theme.minimal and theme.accent or theme.ink)
    local title=row.title
    if id(row.level) then
        title=("["..row.level.."] ")..title
        local nr,ng,nb=difficulty(row)
        if is(nr,"number") and is(ng,"number") and is(nb,"number")
            and nr>=0 and nr<=1 and ng>=0 and ng<=1 and nb>=0 and nb<=1 then
            r,g,b=nr,ng,nb
        end
    end
    label:SetText(title)
    label:SetTextColor(r,g,b)
end

local function applyAtlas(region,atlas,useNativeSize)
    if not region.SetAtlas then return false end
    if C_Texture and C_Texture.GetAtlasInfo and not call(C_Texture.GetAtlasInfo,atlas) then return false end
    local ok,result=pcall(region.SetAtlas,region,atlas,useNativeSize)
    return ok and result~=false
end

local function questHasBagItem(row)
    if row.partyOnly or not Q or lifecycle.bagScopeScan then return false end
    if not bagQuestItems then
        local snapshot={held={},linked={}}
        bagQuestItems=snapshot
        lifecycle.bagScopeScan=true
        local c=C_Container
        if c then
            local function scan(bag)
                local n=call(c.GetContainerNumSlots,bag)
                if not id(n) or n>200 then return end
                for slot=1,n do
                    if bagQuestItems~=snapshot then return end
                    local item=call(c.GetContainerItemID,bag,slot)
                    if id(item) then
                        snapshot.held[item]=true
                        local info=call(c.GetContainerItemQuestInfo,bag,slot)
                        local q=field(info,"questID")
                        if id(q) and field(info,"isQuestItem")==true and field(info,"isActive")==true then
                            snapshot.linked[q]=true
                        end
                    end
                end
            end
            local last=NUM_BAG_SLOTS or 4
            for b=0,last do scan(b) end
            local reagent=Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag
            if id(reagent) and reagent>last then scan(reagent) end
        end
        lifecycle.bagScopeScan=nil
    end
    local q,bag=row.id,bagQuestItems
    if not bag then return false end
    if bag.linked[q] then return true end
    if not next(bag.held) then return false end
    local index=call(Q.GetLogIndexForQuestID,q) or row.logIndex
    if id(index) and field(call(Q.GetInfo,index),"questID")==q then
        local item=questItemID(call(GetQuestLogSpecialItemInfo,index))
        if item and bag.held[item] then return true end
    end
    local live=call(Q.GetQuestObjectives,q)
    local resolved=false
    if is(live,"table") and next(live) then
        resolved=true
        for _,o in pairs(live) do
            if field(o,"type")=="item" then
                local label=field(o,"text")
                local item=objectiveDropItem(q,o,is(label,"string") and label or "")
                if item and bag.held[item] then return true end
                if not item then resolved=false end
            end
        end
    end
    if not resolved then
        local data=AT.NQTDB
        local facts=(AT.ForeverQuestFacts and AT.ForeverQuestFacts[q])
            or (data and data.NativeQuestItemFacts and data.NativeQuestItemFacts[q])
        for i=3,#(facts or {}) do if bag.held[facts[i][1]] then return true end end
    end
    local function uses(pool)
        for _,record in ipairs(pool and pool[q] or {}) do
            if bag.held[record[1]] then return true end
        end
    end
    return uses(AT.NQTDB and AT.NQTDB.QuestUses) or uses(AT.ForeverObservedQuestUses)
        or uses(AT.ForeverProvidedQuestUses) or uses(AT.ForeverInstructedQuestUses) or false
end

lifecycle.completedScope={}
function lifecycle.readyToTurnIn(row)
    return row.complete and not row.partyOnly
end
local zoneMenuLayout={buttonFromTop=35,buttonHeight=20,gap=3,bottom=3}
local function arrangeZonesMenu(theme,offset,allZones,itemCount,readyCount)
    local menu=hud.zoneMenu
    menu:SetShown(popupOpen)
    if not popupOpen then
        for _,option in ipairs(hud.scopeRows) do option:Hide() end
        for _,option in ipairs(hud.zoneRows) do option:Hide() end
        return
    end
    local step=26+math.max(0,offset)
    local inner=214
    local function style(option,chosen,count)
        if not option.questCount then
            option.questCount=text(option,"GameFontNormalSmall")
            option.questCount:SetPoint("RIGHT",option,"RIGHT",-9,0)
            option.questCount:SetJustifyH("RIGHT")
            option.questCount:SetWordWrap(false)
        end
        applyTypography(option.questCount,theme,10,"GameFontHighlightSmall")
        option.questCount:SetTextColor(unpack(theme.accent))
        option.questCount:SetText(tostring(count))
        local measured=call(option.questCount.GetUnboundedStringWidth,option.questCount)
        local countWidth=math.max(28,is(measured,"number") and math.ceil(measured) or 0)
        option.questCount:SetWidth(countWidth)
        option.label:SetWidth(inner-26-countWidth)
        applyTypography(option.label,theme,10,"GameFontHighlightSmall")
        option.label:SetTextColor(unpack(theme.ink))
        color(option.fill,chosen and .28 or .13,chosen and .37 or .17,chosen and .31 or .21,.96)
        option:Show()
    end
    -- Match the quest-log total: count your held quests in both statuses,
    -- not party-only reminders. Deduplicate quest IDs across dungeon buckets.
    local function ownedCount(bucket,seen)
        local count=0
        for qid,entry in pairs(bucket and bucket.rows or {}) do
            if not entry.row.partyOnly and (not seen or not seen[qid]) then
                count=count+1
                if seen then seen[qid]=true end
            end
        end
        return count
    end
    local allDungeonCount,seenDungeons=0,{}
    for _,bucket in pairs(model.dungeons) do
        allDungeonCount=allDungeonCount+ownedCount(bucket,seenDungeons)
    end
    local counts={ownedCount(model.currentDungeon or model.currentOutdoor),model.total,allDungeonCount,ownedCount(model.classQuests),readyCount}
    local choices={not selectedDungeon and not viewedZone,allZones,selectedDungeon==ALL_DUNGEONS,not selectedDungeon and viewedZone==CLASS_QUESTS,not selectedDungeon and viewedZone==lifecycle.completedScope}
    for i,option in ipairs(hud.scopeRows) do
        option:ClearAllPoints()
        option:SetPoint("TOPLEFT",menu,"TOPLEFT",6,-6-(i-1)*step)
        option:SetSize(inner,step-3)
        style(option,choices[i],counts[i])
    end
    local zones,dungeons={},{}
    local function appendZone(key)
        if key~=model.current then
            local bucket=browseZoneBucket(model,key)
            if next(bucket.rows) then zones[#zones+1]={key=key,name=bucket.name,count=ownedCount(bucket)} end
        end
    end
    for key in pairs(model.zones) do appendZone(key) end
    for key in pairs(model.remoteReadyZones) do
        if not model.zones[key] then appendZone(key) end
    end
    for key,bucket in pairs(model.dungeons) do
        if next(bucket.rows) then dungeons[#dungeons+1]={key=key,name=bucket.name,count=ownedCount(bucket)} end
    end
    local function alphabetical(a,b) return a.name==b.name and tostring(a.key)<tostring(b.key) or a.name<b.name end
    table.sort(zones,alphabetical)
    table.sort(dungeons,alphabetical)
    local y,used=0,0
    local function section(title,list,dungeon)
        title:ClearAllPoints();title:SetPoint("TOPLEFT",hud.zoneMenuContent,"TOPLEFT",7,-y-2)
        applyTypography(title,theme,10,"GameFontNormalSmall")
        title:SetTextColor(unpack(theme.accent));title:Show()
        y=y+step
        if #list==0 then
            local empty=dungeon and hud.noDungeons or hud.noZones
            empty:ClearAllPoints();empty:SetPoint("TOPLEFT",hud.zoneMenuContent,"TOPLEFT",12,-y-1)
            applyTypography(empty,theme,10,"GameFontDisableSmall");empty:Show()
            y=y+step
        end
        for _,entry in ipairs(list) do
            used=used+1
            local option=hud.zoneRows[used]
            if not option then
                option=button(hud.zoneMenuContent,"",0,0,inner,step-3,function(self)
                    if not popupOpen or self.choice==nil then return end
                    if self.isDungeon then hud.selectDungeon(self.choice)
                    elseif AT.BrowseQuestHUD then AT.BrowseQuestHUD(self.choice) end
                end)
                option.label:ClearAllPoints()
                option.label:SetPoint("LEFT",9,0);option.label:SetWordWrap(false)
                hud.zoneRows[used]=option
            end
            option.choice,option.isDungeon=entry.key,dungeon
            option:ClearAllPoints();option:SetPoint("TOPLEFT",hud.zoneMenuContent,"TOPLEFT",0,-y)
            option:SetSize(inner,step-3)
            option.label:SetText(entry.name)
            style(option,(dungeon and selectedDungeon or viewedZone)==entry.key,entry.count)
            y=y+step
        end
    end
    hud.noZones:Hide();hud.noDungeons:Hide()
    section(hud.zonesHeading,zones,false)
    section(hud.dungeonsHeading,dungeons,true)
    used=used+1
    local items=hud.zoneRows[used]
    if not items then
        items=button(hud.zoneMenuContent,"",0,0,inner,step-3,function(self)
            if not popupOpen or not self.choice then return end
            if self.isDungeon then hud.selectDungeon(self.choice)
            elseif AT.BrowseQuestHUD then AT.BrowseQuestHUD(self.choice) end
        end)
        items.label:ClearAllPoints();items.label:SetPoint("LEFT",9,0);items.label:SetWordWrap(false)
        hud.zoneRows[used]=items
    end
    items.choice,items.isDungeon=QUEST_ITEMS,false
    items:ClearAllPoints();items:SetPoint("TOPLEFT",hud.zoneMenuContent,"TOPLEFT",0,-y)
    items:SetSize(inner,step-3);items.label:SetText("Quest Items")
    style(items,viewedZone==QUEST_ITEMS,itemCount)
    y=y+step
    for i=used+1,#hud.zoneRows do local row=hud.zoneRows[i];row.choice=nil;row:Hide() end
    local top=12+#hud.scopeRows*step
    -- The menu is anchored just below Zones. Use only the available panel
    -- height; short lists end at their last row instead of leaving empty space.
    local menuInset=zoneMenuLayout.buttonFromTop+zoneMenuLayout.buttonHeight+zoneMenuLayout.gap
    local available=hud:GetHeight()-menuInset-zoneMenuLayout.bottom-top-6
    local height=math.max(1,math.min(y,available))
    hud.zoneMenuScroll:ClearAllPoints()
    hud.zoneMenuScroll:SetPoint("TOPLEFT",menu,"TOPLEFT",6,-top)
    hud.zoneMenuScroll:SetSize(inner,height)
    menu:SetHeight(top+height+6)
    setExtent(hud.zoneMenuScroll,hud.zoneMenuContent,y)
end

local function lowerSearch(value)
    return (strlower or string.lower)(value)
end

local function questSearchIndex(result)
    if result.searchIndex then return result.searchIndex end
    local parts={}
    local function add(list,value)
        if is(value,"string") and value~="" then list[#list+1]=lowerSearch(value) end
    end
    for qid,row in pairs(result.rows) do
        if not row.partyOnly then
            local list={lowerSearch(row.title),tostring(qid),
                row.complete and "completed ready to turn in" or row.failed and ("failed "..lowerSearch(lifecycle.failedCaption())) or "in progress"}
            add(list,row.header)
            if row.classQuest then add(list,"Class Quests") end
            local objectives=call(Q and Q.GetQuestObjectives,qid)
            if is(objectives,"table") then
                for _,objective in ipairs(objectives) do add(list,field(objective,"text")) end
            end
            parts[qid]=list
        end
    end
    for _,buckets in ipairs({result.zones,result.dungeons}) do
        for _,bucket in pairs(buckets) do
            for qid in pairs(bucket.rows) do
                if parts[qid] then add(parts[qid],bucket.name) end
            end
        end
    end
    local index={}
    for qid,list in pairs(parts) do index[qid]=table.concat(list,"\n") end
    result.searchIndex=index
    return index
end

local function matchesSearch(haystack)
    for _,word in ipairs(searchWords) do
        if not haystack:find(word,1,true) then return false end
    end
    return true
end

local zoneBranchPriority={origin=40,recorded=30,category=20,destination=10,unassigned=0}
local function questSortPriority(row,activeID)
    if not row.partyOnly and row.id==activeID then return 0 end
    local state=highlights[row.id]
    return state and (state.area=="inside" or state.area=="near") and 1 or 2
end
local function questSortLevel(row)
    return id(row.level) and row.level or math.huge
end
local function groupQuestEntries(result,entries,scope)
    local best={}
    local function consider(bucket,prefix,priority)
        local name=bucket.name
        local key=prefix..":"..tostring(bucket.key)
        local hits=0
        if scope=="search" then
            local folded=lowerSearch(name)
            for _,term in ipairs(searchWords) do
                if folded:find(term,1,true) then hits=hits+1 end
            end
        end
        for qid,e in pairs(bucket.rows) do
            local rank=priority or (zoneBranchPriority[e.kind] or 0)
            local exactDungeon=prefix=="dungeon" and call(AT.ForeverDungeonForQuest,qid,name)==name
            local old=best[qid]
            if not old or exactDungeon and not old.exactDungeon
                or exactDungeon==old.exactDungeon and (hits>old.hits or (hits==old.hits and
                (rank>old.rank or (rank==old.rank and key<old.key)))) then
                best[qid]={key=key,name=name,hits=hits,rank=rank,exactDungeon=exactDungeon}
            end
        end
    end
    if scope~="all-dungeons" then
        for _,bucket in pairs(result.zones) do consider(bucket,"zone") end
    end
    for _,bucket in pairs(result.dungeons) do
        consider(bucket,"dungeon",50)
    end
    local byKey,groups={},{}
    for _,e in ipairs(entries) do
        local match=best[e.row.id]
        local key,name
        if match then key,name=match.key,match.name else key,name="zone:at-other","Other quests" end
        local group=byKey[key]
        if not group then
            group={key=key,name=name,entries={}}
            byKey[key]=group
            groups[#groups+1]=group
        end
        group.entries[#group.entries+1]=e
    end
    return groups
end

-- An automatic nearby hint must not import an unrelated quest while the
-- player chart is unavailable or while its hand-in is only a reference.
function lifecycle.localAutomaticTurnIn(activeID,source)
    local outdoor=model and model.currentOutdoor
    if source~="nearby-turn-in" or not outdoor or viewedZone or selectedDungeon
        or itemSearchQuestID or #searchWords>0 then return end
    local row=model.rows[activeID]
    if not row or not row.complete or row.partyOnly or outdoor.rows[activeID] or row.dungeon then return end
    local m,x,y,_,_,referenceOnly=call(AT.GetReadyQuestTurnInPoint,activeID,outdoor.key)
    if ordinary(referenceOnly) and referenceOnly~=true and outdoorPointInZone(m,x,y,outdoor.key) then
        return activeID
    end
end

-- Display only native elapsed time on the character's visible held quests.
-- The recorded Level Guide window can limit discovery when the timer index
-- is unavailable or missing a known row. It never supplies a duration.
function lifecycle.clockRunning()
    return lifecycle.wants() and hud and not AT.db.questHUDCollapsed
        and call(hud.IsShown,hud)==true and call(hud.body.IsShown,hud.body)==true
        and (not hud.IsVisible or call(hud.IsVisible,hud)==true)
end

function lifecycle.clockVisible(row,scrollTop,scrollBottom)
    return row.clockEligible and row.qid and row:IsShown() and row.clockTop
        and row.clockTop+8<scrollBottom and row.clockTop+24>scrollTop
end

function lifecycle.clockTitleSpace(row,timerWidth)
    if not row.clockTitleBase then return end
    local cap=math.max(1,row.clockTitleBase-timerWidth)
    row.title:SetWidth(cap)
    row.titleHit:SetWidth(row.clockTitleNatural and math.min(cap,row.clockTitleNatural) or cap)
end

function lifecycle.clockHide(row)
    if not row then return end
    row.clockUnlistedTitle=nil
    if not row.clockShown then return end
    row.clockShown,row.clockSeconds=nil,nil
    row.clock:Hide()
    row.clock:SetText("")
    lifecycle.clockTitleSpace(row,0)
end

function lifecycle.clockStop()
    local ticket=lifecycle.clockTicker;lifecycle.clockTicker=nil
    lifecycle.retireRepeater(ticket)
    if lifecycle.clockRows then
        for row in pairs(lifecycle.clockRows) do lifecycle.clockHide(row) end
        lifecycle.clockRows=nil
    end
end

function lifecycle.clockTime(qid,unlistedTitle)
    if not id(qid) or not Q then return end
    local owned=call(Q.IsOnQuest,qid)
    if not is(owned,"boolean") or not owned then return end
    if unlistedTitle then
        -- The current Blizzard objective tracker reads this per-quest clock
        -- directly. Do not mistake missing index membership for its absence,
        -- but require the current exact indexed quest and an underway clock.
        local idx=call(Q.GetLogIndexForQuestID,qid)
        local info=id(idx) and call(Q.GetInfo,idx)
        local title,ready=call(Q.GetTitleForQuestID,qid),call(Q.ReadyForTurnIn,qid)
        if field(info,"questID")~=qid or field(info,"title")~=unlistedTitle
            or not is(title,"string") or title~=unlistedTitle
            or not (ordinary(info.isHidden) and (info.isHidden==nil or info.isHidden==false))
            or not is(ready,"boolean") or ready
            or not lifecycle.supplementalToolStillActive(qid,info) then return end
    else
        local failed,ready,complete,disabled=call(Q.IsFailed,qid),call(Q.ReadyForTurnIn,qid),
            call(Q.IsComplete,qid),call(Q.IsQuestDisabledForSession,qid)
        if not (ordinary(failed) and ordinary(ready) and ordinary(complete) and ordinary(disabled))
            or failed==true or failed==1 or ready==true or ready==1 or complete==true or complete==1
            or disabled==true then return end
    end
    local total,elapsed=call(Q.GetTimeAllowed,qid)
    -- Native convention is total duration and elapsed seconds, not a
    -- persisted end timestamp. Invalid or completed native clocks vanish.
    if not is(total,"number") or not is(elapsed,"number")
        or not (total>0 and total<=86400 and elapsed>=0 and elapsed<total)
        or unlistedTitle and elapsed==0 then return end
    return math.ceil(total-elapsed)
end

function lifecycle.clockPaint(row,seconds)
    if not row.clock then
        row.clock=text(row,"GameFontHighlightSmall")
        row.clock:SetJustifyH("RIGHT")
        row.clock:SetWordWrap(false)
        row.clockDirty=true
    end
    if row.clockDirty or not row.clockShown then
        local timer=row.clock
        applyTypography(timer,row.clockTheme,10,"GameFontHighlightSmall")
        timer:ClearAllPoints()
        timer:SetPoint("TOPRIGHT",row,"TOPRIGHT",-12-row.clockRight,-9)
        -- Hold a fixed slot for the longest valid native timer (24:00:00).
        -- The quest title and XP do not move as the digits change.
        timer:SetText("88:88:88")
        local pixels=call(timer.GetUnboundedStringWidth,timer) or call(timer.GetStringWidth,timer)
        timer:SetWidth(is(pixels,"number") and pixels>0 and math.ceil(pixels) or 68)
        local reserve=timer:GetWidth()+8
        if row.clockTitleBase-reserve<30 then
            lifecycle.clockHide(row)
            timer:SetText("");timer:Hide()
            return
        end
        lifecycle.clockTitleSpace(row,reserve)
        row.clockDirty=false
        row.clockShown=true
        row.clockSeconds=nil
        timer:Show()
    end
    if seconds~=row.clockSeconds then
        local hours=math.floor(seconds/3600)
        local minutes=math.floor(seconds/60)%60
        row.clock:SetText(hours>0 and ("%d:%02d:%02d"):format(hours,minutes,seconds%60)
            or ("%d:%02d"):format(minutes,seconds%60))
        if seconds<=60 then row.clock:SetTextColor(1,.49,.36) else row.clock:SetTextColor(1,.79,.40) end
        row.clockSeconds=seconds
    end
    return true
end

function lifecycle.clockTick()
    if not lifecycle.clockRunning() then lifecycle.clockStop();return end
    local rows=lifecycle.clockRows
    if not rows then return end
    local top,height=call(hud.scroll.GetVerticalScroll,hud.scroll),call(hud.scroll.GetHeight,hud.scroll)
    if not is(top,"number") or not is(height,"number") or not (top>=0 and height>0) then
        lifecycle.clockStop();return
    end
    for row,qid in pairs(rows) do
        local seconds=row.qid==qid and lifecycle.clockVisible(row,top,top+height)
            and lifecycle.clockTime(qid,row.clockUnlistedTitle)
        if not seconds or not lifecycle.clockPaint(row,seconds) then
            lifecycle.clockHide(row);rows[row]=nil
        end
    end
    if not next(rows) then lifecycle.clockStop() end
end

function lifecycle.clockViewport()
    if not lifecycle.clockRunning() or type(Q and Q.GetTimeAllowed)~="function" then
        lifecycle.clockStop();return
    end
    local top,height=call(hud.scroll.GetVerticalScroll,hud.scroll),call(hud.scroll.GetHeight,hud.scroll)
    if not is(top,"number") or not is(height,"number") or not (top>=0 and height>0) then lifecycle.clockStop();return end
    local bottom=top+height
    local candidates
    for _,row in ipairs(hud.rows) do
        if lifecycle.clockVisible(row,top,bottom) then
            candidates=candidates or {};candidates[row.qid]=row
        end
    end
    if not candidates then lifecycle.clockStop();return end
    local listed=call(Q.GetQuestTimers)
    local possible={}
    local recorded=AT.ForeverLevelingCompletionWindows
    if is(listed,"table") then
        for i=1,math.min(#listed,40) do
            local qid=field(listed[i],"questID")
            if id(qid) and candidates[qid] then possible[qid]=true end
        end
        local version,build=call(GetBuildInfo)
        local locale=call(GetLocale)
        if is(version,"string") and version=="1.60.1" and (is(build,"string") or id(build)) and tonumber(build)==71346
            and is(locale,"string") and (locale=="enUS" or locale=="enGB") then
            for qid in pairs(candidates) do
                local known=recorded and recorded[qid]
                if not possible[qid] and known and is(known[5],"string") then possible[qid]=known[5] end
            end
        end
    else
        for qid in pairs(candidates) do if recorded and recorded[qid] then possible[qid]=true end end
    end
    local rows={}
    for qid,proof in pairs(possible) do
        local row=candidates[qid]
        local unlistedTitle=is(proof,"string") and proof or nil
        local seconds=lifecycle.clockTime(qid,unlistedTitle)
        if seconds and lifecycle.clockPaint(row,seconds) then
            rows[row]=qid
            row.clockUnlistedTitle=unlistedTitle
        end
    end
    for row in pairs(lifecycle.clockRows or {}) do
        if not rows[row] then lifecycle.clockHide(row) end
    end
    if not next(rows) then lifecycle.clockStop();return end
    lifecycle.clockRows=rows
    if lifecycle.repeaterStale(lifecycle.clockTicker) then
        local old=lifecycle.clockTicker;lifecycle.clockTicker=nil
        lifecycle.retireRepeater(old)
        lifecycle.clockTicker=lifecycle.armRepeater(1,lifecycle.clockTick)
    end
end

function lifecycle.feeBalance()
    local balance=call(GetMoney)
    if is(balance,"number") and balance>=0 and balance<2^53 and balance%1==0 then return balance end
end

function lifecycle.feeCoins(amount)
    local gold,silver,copper=math.floor(amount/10000),math.floor(amount/100)%100,amount%100
    local parts={}
    if gold>0 then parts[#parts+1]=gold.."g" end
    if silver>0 then parts[#parts+1]=silver.."s" end
    if copper>0 or #parts==0 then parts[#parts+1]=copper.."c" end
    return table.concat(parts," ")
end

function lifecycle.feeForQuest(batch,row)
    if row.partyOnly or not Q or not id(row.id) or type(Q.GetRequiredMoney)~="function" then return end
    -- Always supply the exact quest ID. The nil argument means the player's
    -- selected quest and would leak another quest's fee into this row.
    local required=call(Q.GetRequiredMoney,row.id)
    if not id(required) or required>=2^53 then return end
    local owned=call(Q.IsOnQuest,row.id)
    local failed=call(Q.IsFailed,row.id)
    local disabled=call(Q.IsQuestDisabledForSession,row.id)
    if not is(owned,"boolean") or not owned or not ordinary(failed) or failed==true
        or not ordinary(disabled) or disabled==true then return end
    if batch.maximum==0 then batch.balance=lifecycle.feeBalance() end
    batch.maximum=math.max(batch.maximum,required)
    local balance=batch.balance
    local short=balance and balance<required and (required-balance) or nil
    local label="Quest cost: "..lifecycle.feeCoins(required)
    if short then label=label.."  ·  "..lifecycle.feeCoins(short).." short" end
    return label,short
end

function lifecycle.feeMoneyChanged()
    if not lifecycle.wants() or AT.db.questHUDCollapsed or not hud or not hud:IsShown()
        or hud.IsVisible and not hud:IsVisible() then return end
    local batch=lifecycle.feeView
    if not batch or batch.maximum==0 then return end
    local now=lifecycle.feeBalance()
    if now==batch.balance then return end
    if now and batch.balance and now>=batch.maximum and batch.balance>=batch.maximum then
        -- All displayed costs are covered in both snapshots. No quest redraw.
        batch.balance=now;return
    end
    pushRefresh()
end

-- These are NQT's own watcher events, not Blizzard tracker hooks. Keep
-- intent distinct from a positive native registration readback; a silent
-- registration refusal cannot strand a live quest cost/skill/standing row.
lifecycle.dynamicEvents={standing="UPDATE_FACTION",camping="SKILL_LINES_CHANGED",handInGear="PLAYER_EQUIPMENT_CHANGED"}
lifecycle.dynamicWants={}
lifecycle.dynamicRetry={}
function lifecycle.eventState(watcher,event)
    local observed=call(watcher.IsEventRegistered,watcher,event)
    if is(observed,"boolean") then return observed end
end
function lifecycle.eventReceipt(watcher,event,wanted,retries)
    local observed=lifecycle.eventState(watcher,event)
    if observed==wanted then retries[event]=nil;return true end
    if observed==nil then return false end -- unreadable is not an authorization
    local now=lifecycle.timerClock()
    local retry=retries[event]
    if retry and retry.want==wanted then
        if not now or retry.at and retry.started and now>=retry.started and now<retry.at then return false end
    end
    -- Only this player's auras can wake the stock tracker mirror.
    -- Keep the normal registration audit and existing event-side unit guard.
    if wanted and event=="UNIT_AURA" and is(watcher.RegisterUnitEvent,"function") then
        lifecycle.accepted(watcher.RegisterUnitEvent,watcher,event,"player")
    else
        local method=wanted and watcher.RegisterEvent or watcher.UnregisterEvent
        lifecycle.accepted(method,watcher,event)
    end
    if lifecycle.eventState(watcher,event)==wanted then retries[event]=nil;return true end
    retries[event]={want=wanted,started=now,at=now and now+.5}
    return false
end
function lifecycle.dynamicEvent(key,wanted)
    wanted=wanted==true and lifecycle.wants() and not AT.db.questHUDCollapsed or false
    lifecycle.dynamicWants[key]=wanted
    local watcher=lifecycle.watcher
    local event=lifecycle.dynamicEvents[key]
    local forbidden=watcher and call(watcher.IsForbidden,watcher)
    if not watcher or not event or not is(forbidden,"boolean") or forbidden~=false then return false end
    local accepted=lifecycle.eventReceipt(watcher,event,wanted,lifecycle.dynamicRetry)
    if accepted then lifecycle[key.."Active"]=wanted else lifecycle[key.."Active"]=nil end
    return accepted
end
function lifecycle.standingSet(wanted)
    lifecycle.dynamicEvent("standing",wanted)
end

function lifecycle.standingStop()
    lifecycle.standingView=nil
    lifecycle.standingSet(false)
end

function lifecycle.standingChanged()
    if not lifecycle.wants() or AT.db.questHUDCollapsed or not hud or not hud:IsShown()
        or hud.IsVisible and not hud:IsVisible() then return end
    local batch=lifecycle.standingView
    if not batch or not next(batch.pointGoals) then return end
    for id,before in pairs(batch.snapshot) do
        local now=call(AT.ReadRankQuestFactionStanding,id) or false
        if (before and not now) or (now and not before) or before and now
            and (now[1]~=before[1] or now[2]~=before[2]
            or now[3]~=before[3] and (not now[3] or not before[3]
                or math.min(now[3],before[3])<batch.pointGoals[id])) then
            pushRefresh()
            return
        end
    end
end

function lifecycle.campingSet(wanted)
    lifecycle.dynamicEvent("camping",wanted)
end
function lifecycle.campingStop()
    lifecycle.campingView=nil
    lifecycle.campingSet(false)
end
function lifecycle.campingChanged()
    if not lifecycle.wants() or AT.db.questHUDCollapsed or not hud or not hud:IsShown()
        or hud.IsVisible and not hud:IsVisible() then return end
    local batch=lifecycle.campingView
    if not batch then return end
    for skill in pairs(batch.shown) do
        local now=call(AT.ReadRankCampingBaseSkill,skill) or false
        if now~=batch.ranks[skill] then pushRefresh();return end
    end
end

function lifecycle.handInGearSet(wanted)
    lifecycle.dynamicEvent("handInGear",wanted)
end
function lifecycle.handInGearStop()
    lifecycle.handInGearView=nil
    lifecycle.handInGearSet(false)
end
function lifecycle.handInGearChanged(slot)
    local batch=lifecycle.handInGearView
    local known=id(slot) and batch and batch.slots[slot]
    if not known or not lifecycle.wants() or AT.db.questHUDCollapsed or not hud or not hud:IsShown()
        or hud.IsVisible and not hud:IsVisible() then return end
    local now,proof=lifecycle.handInGearRead(slot)
    local previous,oldProof=known.item,known.proof
    if now==previous and proof==oldProof then return end
    known.item,known.proof=now,proof
    if known.required[previous] or known.required[now] or known.bankPending and proof~=oldProof then pushRefresh() end
end

-- Capture only the already resolved numbered families when the ordinary
-- HUD model is painted. Separate known active, earliest missing, other
-- unresolved and immediately contradictory rows so a long family cannot
-- starve an independently numbered quest. The visible poll reads at most
-- four exact IDs; it never walks the complete native log on idle frames.
function lifecycle.rememberPriorityRoster(data,slots)
    local owner=AT.char
    local guid=call(UnitGUID,"player")
    local order=field(owner,"trackingOrder")
    if not (is(owner,"table") and rawequal(owner,data.orderOwner) and is(guid,"string")
        and guid:match("^Player%-%d+%-%x+$") and is(order,"table") and #order>0 and #order<=10
        and #slots>0 and #slots<=10) then lifecycle.priorityRoster=nil;return end
    local groups,seen,anchors,parts={{},{},{},{}},{},{},{}
    for i,anchor in ipairs(order) do if not id(anchor) then lifecycle.priorityRoster=nil;return end;anchors[i]=anchor end
    for _,slot in ipairs(slots) do
        local first=false
        if is(slot.members,"table") and #slot.members<=32 then
            for _,m in ipairs(slot.members) do
                local q=m.id
                local row=id(q) and data.rows[q]
                local modeled=row and not row.partyOnly
                if id(q) and not seen[q] and not m.excluded and (modeled or not m.paid) then
                    seen[q]=true
                    local bucket
                    if m.held==true and not modeled or m.held==false and modeled then bucket=1
                    elseif modeled then bucket=2
                    elseif not first then first=true;bucket=3
                    else bucket=4 end
                    groups[bucket][#groups[bucket]+1]=q
                end
            end
        end
    end
    if not next(seen) then lifecycle.priorityRoster=nil;return end
    for i,g in ipairs(groups) do parts[i]=table.concat(g,",") end
    local signature=table.concat(anchors,",")..":"..table.concat(parts,";")
    local old=lifecycle.priorityRoster
    if old and old.data==data and old.owner==owner and old.guid==guid and old.order==order and old.signature==signature then return end
    lifecycle.priorityRoster={data=data,owner=owner,guid=guid,order=order,anchors=anchors,groups=groups,
        signature=signature,cursors={0,0,0,0},
        rejected=old and old.data==data and old.owner==owner and old.guid==guid and old.rejected or {},
        nextRetry=old and old.owner==owner and old.guid==guid and old.order==order and old.nextRetry or nil}
end

function lifecycle.priorityRosterCurrent(w)
    local guid=call(UnitGUID,"player")
    if not (w and w==lifecycle.priorityRoster and w.data==model and w.owner==AT.char
        and is(guid,"string") and w.guid==guid and Q==C_QuestLog and field(AT.char,"trackingOrder")==w.order
        and #w.order==#w.anchors) then return false end
    for i,anchor in ipairs(w.anchors) do if w.order[i]~=anchor then return false end end
    return true
end

function lifecycle.refreshPriorityRoster()
    local w=lifecycle.priorityRoster
    if not w or not lifecycle.wants() then return end
    local locked=call(InCombatLockdown)
    if not (w and hud and call(hud.IsVisible,hud)==true and not AT.db.questHUDCollapsed
        and is(locked,"boolean") and locked==false and call(AT.IsRankQuestItemLayoutLocked)~=true
        and lifecycle.priorityRosterCurrent(w)) then return end
    local checked,n={},0
    local function inspect(q)
        if call(AT.IsQuestExcluded,q)~=false then return end
        local heldReader,indexReader,infoReader,countReader=Q.IsOnQuest,Q.GetLogIndexForQuestID,Q.GetInfo,Q.GetNumQuestLogEntries
        local flagReader=Q.IsQuestFlaggedCompleted
        local held=call(heldReader,q)
        local row=model.rows[q]
        local previous=not not (row and not row.partyOnly)
        if not is(held,"boolean") then return end
        if held==previous then w.rejected[q]=nil;return end
        if type(indexReader)~="function" then return end
        -- A normally rejected early wake must not strand an accepted or
        -- removed family member forever when the native log hydrates later.
        -- Retry only with fresh identical public evidence on a bounded
        -- backoff; ordinary settled snapshots still perform no full reads.
        local rejected=w.rejected[q]
        local now=call(GetTime)
        local timed=is(now,"number") and now==now and now>=0 and now<math.huge
        local retry=rejected and rejected.held==held
        if retry then
            if not timed then return end
            if not rejected.nextAt then rejected.nextAt=now+6;return end
            if now<rejected.nextAt or w.nextRetry and now<w.nextRetry then return end
        end
        local ok,index=pcall(indexReader,q)
        if not ok or not ordinary(index) then return end
        if held then
            local info=id(index) and index<=1000 and call(infoReader,index)
            local title=field(info,"title")
            if not (field(info,"questID")==q and is(title,"string") and title~=""
                and field(info,"isHeader")==false and field(info,"isHidden")==false and field(info,"isTask")==false
                and (field(info,"questLogIndex")==nil or field(info,"questLogIndex")==index)) then return end
            local nativeTitle=call(Q.GetTitleForQuestID,q)
            if is(nativeTitle,"string") and nativeTitle~="" and nativeTitle~=title then return end
            local entries,count=call(countReader)
            if not (is(entries,"number") and entries%1==0 and entries>=index and entries<=1000
                and is(count,"number") and count%1==0 and count>0 and count<=entries and count<=50) then return end
        else
            if index~=nil and index~=0 or not is(call(flagReader,q),"boolean") then return end
        end
        local confirmed=call(heldReader,q)
        if not (lifecycle.priorityRosterCurrent(w) and heldReader==Q.IsOnQuest and indexReader==Q.GetLogIndexForQuestID
            and infoReader==Q.GetInfo and countReader==Q.GetNumQuestLogEntries and flagReader==Q.IsQuestFlaggedCompleted
            and is(confirmed,"boolean") and confirmed==held) then return end
        -- The same native evidence used by ordinary acceptance/removal
        -- can wake the normal producer without touching stock watches.
        if held then removedQuests[q],partyTurnedIn[q]=nil,nil end
        AT.RefreshQuestHUD()
        local fresh=model and model.rows[q]
        if not not (fresh and not fresh.partyOnly)~=held then
            local current=lifecycle.priorityRoster
            if current and current.owner==w.owner and current.guid==w.guid and current.order==w.order then
                local attempt=retry and math.min(rejected.attempt+1,5) or 1
                current.rejected[q]={held=held,attempt=attempt,
                    nextAt=timed and now+math.min(60,6*2^(attempt-1)) or nil}
                if retry and timed then current.nextRetry=now+3 end
            end
        end
        return true
    end
    -- One rotating choice from each nonempty class, then spend unused
    -- capacity fairly on the remaining queues; no more than four IDs.
    for _=1,4 do
        for i,g in ipairs(w.groups) do
            if n>=4 then return end
            for _=1,#g do
                w.cursors[i]=w.cursors[i]%#g+1
                local q=g[w.cursors[i]]
                if not checked[q] then
                    checked[q],n=true,n+1
                    if inspect(q) then return true end
                    break
                end
            end
        end
    end
end

-- Keep all explicitly ordered, active player quests in one fixed section,
-- even if the current zone, dungeon, bag-item view, or search excludes them.
function lifecycle.partitionTrackingOrder(data,entries,classOnly)
    local rows,selected={},{}
    if not (is(data.orderOwner,"table") and rawequal(data.orderOwner,AT.char)) then lifecycle.priorityRoster=nil;return rows,entries,0 end
    local slots,roster=call(AT.GetTrackingOrderSlots,true)
    if not is(slots,"table") or #slots>10 then lifecycle.priorityRoster=nil;return rows,entries,0 end
    -- Include completed slots only in the internal roster witness. Their
    -- old modeled active rows may still need removal; never draw them.
    lifecycle.rememberPriorityRoster(data,is(roster,"table") and roster or slots)
    local owned=0
    for _,slot in ipairs(slots) do
        local pos=slot.position
        if id(pos) and pos<=10 and id(slot.anchor) and is(slot.active,"table") then
            local any=false
            local progress=("%d/%d turned in"):format(slot.done,slot.total)
            for _,qid in ipairs(slot.active) do
                local row=id(qid) and data.rows[qid]
                if row and row.id==qid and (not classOnly or row.classQuest) and not (row.partyOnly or removedQuests[qid] or selected[qid]) then
                    rows[#rows+1]={row=row,kind="unassigned",indent=6,order=pos,orderProgress=progress}
                    selected[qid]=true;any=true;owned=owned+1
                end
            end
            if not any and not classOnly then
                local title=slot.nextID and call(Q.GetTitleForQuestID,slot.nextID)
                if not is(title,"string") or title=="" then title=slot.nextID and ("Quest #"..slot.nextID) or "Checking chain completion" end
                rows[#rows+1]={group={name=("#%d  %s"):format(pos,title),entries={}},
                    chainAnchor=slot.anchor,chainOwner=data.orderOwner,chainSlot=pos,chainProgress=progress,indent=6}
            end
        end
    end
    if owned==0 then return rows,entries,owned end
    local rest={}
    for _,entry in ipairs(entries) do
        if not selected[entry.row.id] then rest[#rest+1]=entry end
    end
    return rows,rest,owned
end

local function arrange(freshZoneLog)
    if not hud or not model or call(AT.IsRankQuestItemLayoutLocked) then return end
    lifecycle.bankInterest,lifecycle.bankCountPass=nil,nil
    if not AT.db.questHUDCollapsed then lifecycle.bankCountPass=false end
    local activeID,source=call(AT.GetQuestNavigationID)
    local automaticTurnIn=lifecycle.localAutomaticTurnIn(activeID,source)
    renderedNavigationID=activeID
    visibleAutoTurnIn=automaticTurnIn
    if AT.InvalidateRankQuestItems then AT.InvalidateRankQuestItems() end
    local a=themes[AT.db.questHUDTheme] or themes[2]

    local offset=math.max(0,fontOffset())
    local searching=itemSearchQuestID~=nil or #searchWords>0
    local nativeArt=false
    if a.map then
        -- Same client atlases as the actual Forever world-map quest-log pane.
        nativeArt=applyAtlas(hud.back,"QuestLog-main-background",false)
        if not nativeArt then color(hud.back,.16,.105,.057,.98) end
        local border=applyAtlas(hud.mapBorder,"questlog-frame",false)
        local trim=applyAtlas(hud.mapTrim,"questlog-frame-filigree",true)
        hud.mapBorder:SetShown(border);hud.mapTrim:SetShown(trim)
        hud.back:Show()
    else
        hud.back:Hide();hud.mapBorder:Hide();hud.mapTrim:Hide()
    end
    hud.rule:SetShown(a.map and not nativeArt or false)
    color(hud.rule,unpack(a.accent))
    hud.eyebrow:SetTextColor(unpack(a.accent))
    hud.eyebrow:SetText("Nexus Quest")
    applyTypography(hud.zoneName,a,12,a.font)
    applyTypography(hud.search,a,12,a.font)
    applyTypography(hud.searchHint,a,12,a.font)
    local _,headerPoints=call(hud.zoneName.GetFont,hud.zoneName)
    local searchPoints=is(headerPoints,"number") and headerPoints or 12+fontOffset()
    hud.search:SetHeight(math.max(28,math.ceil(searchPoints)+12))
    if a.minimal then hud.searchHint:SetTextColor(.68,.73,.76)
    else hud.searchHint:SetTextColor(.79,.70,.54) end
    hud.zoneName:SetTextColor(unpack(a.ink))


    local namedDungeonPending
    if type(selectedDungeon)=="string" then
        if not rawequal(selectedDungeonOwner,AT.char)
            or not model.dungeons[selectedDungeon] and not model.namedDungeonLogIncomplete then
            selectedDungeon,selectedDungeonOwner=nil,nil
        elseif not model.dungeons[selectedDungeon] then
            -- Retain only the explicit heading, not an old quest, action, or count.
            namedDungeonPending={key=selectedDungeon,name=selectedDungeon,rows={}}
        end
    end
    local allZones=not selectedDungeon and viewedZone==ALL_ZONES
    local currentDungeonView=not selectedDungeon and not viewedZone and model.currentDungeon
    local selected=selectedDungeon and model.dungeons[selectedDungeon] or namedDungeonPending or currentDungeonView
        or browseZoneBucket(model,viewedZone) or model.currentOutdoor
    if selectedDungeon==ALL_DUNGEONS then
        selected={key=ALL_DUNGEONS,name="All Dungeons",rows={}}
        for _,dungeon in pairs(model.dungeons) do
            for questID,entry in pairs(dungeon.rows) do selected.rows[questID]=entry end
        end
    end
    local completedView=not selectedDungeon and viewedZone==lifecycle.completedScope
    local classView=not selectedDungeon and viewedZone==CLASS_QUESTS
    if classView then selected=model.classQuests end
    local itemView=not selectedDungeon and viewedZone==QUEST_ITEMS
    local itemRows,itemCount,readyCount={},0,0
    if itemView or popupOpen then
        for qid,row in pairs(model.rows) do
            if popupOpen and lifecycle.readyToTurnIn(row) then readyCount=readyCount+1 end
            if questHasBagItem(row) then itemRows[qid]={row=row,kind="unassigned"};itemCount=itemCount+1 end
        end
    end
    if itemView then selected={key=QUEST_ITEMS,name="Quest Items",rows=itemRows} end
    hud.eyebrow:SetWordWrap(false)
    hud.palette.label:SetText(a.name)
    local hasText=(hud.search:GetText() or "")~=""
    hud.search:SetShown(searchOpen)
    hud.searchToggle:SetShown(not searchOpen)
    hud.searchToggle:SetHeight(hud.search:GetHeight())
    hud.resumeAuto:SetShown(not searchOpen)
    hud.resumeAuto:SetHeight(hud.search:GetHeight())
    hud.searchClear:SetShown(searchOpen and hasText)
    hud.searchHint:SetShown(not hasText)
    local r,g,b=unpack(a.ink)
    hud.searchToggle.icon:SetVertexColor(r,g,b)
    hud.resumeAuto.icon:SetVertexColor(.34,.96,.40)
    color(hud.searchToggle.fill,a.map and .22 or .10,a.map and .14 or .15,a.map and .075 or .18,.96)
    color(hud.resumeAuto.fill,a.map and .22 or .10,a.map and .14 or .15,a.map and .075 or .18,.96)
    color(hud.searchClear.fill,a.map and .22 or .10,a.map and .14 or .15,a.map and .075 or .18,.96)
    -- The label owns the header row. The expanded input gets its own row below.
    local searchSpace=searchOpen and (hud.search:GetHeight()+6) or 0
    local headerSpace=toolbarOpen and 0 or 22
    -- When search is closed, the shortcuts start 25 units above the
    -- counters' nominal anchor. Reserve the actual button height plus a
    -- small gap so text never touches the buttons, even at large font sizes.
    local actionGap=not searchOpen and math.max(0,hud.searchToggle:GetHeight()+6-25) or 0
    local contentShift=headerSpace-searchSpace-actionGap
    local titleGutter=searchOpen and 0 or hud.searchToggle:GetWidth()+hud.resumeAuto:GetWidth()+10
    hud.zoneName:SetWidth(math.max(1,hud:GetWidth()-26-titleGutter))
    hud.zoneName:ClearAllPoints()
    hud.zoneName:SetPoint("TOPLEFT",hud.body,"TOPLEFT",13,-58+headerSpace)
    hud.searchToggle:ClearAllPoints()
    hud.searchToggle:SetPoint("TOPRIGHT",hud.body,"TOPRIGHT",-13,-57+headerSpace)
    hud.search:ClearAllPoints()
    hud.search:SetPoint("TOPLEFT",hud.body,"TOPLEFT",13,-82+headerSpace)
    hud.search:SetPoint("TOPRIGHT",hud.body,"TOPRIGHT",-13,-82+headerSpace)
    hud.count:ClearAllPoints()
    hud.count:SetPoint("TOPRIGHT",hud.body,"TOPRIGHT",-13,-82+contentShift)
    hud.zoneProgress:ClearAllPoints()
    hud.zoneProgress:SetPoint("TOPLEFT",hud.body,"TOPLEFT",13,-82+contentShift)
    local progressZone=not completedView and not classView and not selectedDungeon and (id(viewedZone) and viewedZone or not model.currentDungeon and model.current)
    local zoneLog=freshZoneLog or model.zoneProgressLog
    local done,total=call(AT.GetZoneQuestProgress,progressZone,zoneLog,freshZoneLog~=nil)
    if freshZoneLog and not freshZoneLog.guid and model.zoneProgressLog==freshZoneLog then
        model.zoneProgressLog=nil
    end
    hud.zoneProgress:SetText(not completedView and not classView and is(done,"number") and is(total,"number") and ("%d/%d Zone Quests"):format(done,total) or "")
    color(hud.searchBack,a.map and .10 or .045,a.map and .065 or .055,a.map and .035 or .065,.94)
    for _,control in ipairs({hud.palette,hud.collapse,hud.smaller,hud.larger,hud.zoneButton,hud.guideButton,hud.tab}) do
        applyTypography(control.label,a,10,"GameFontHighlightSmall")
    end
    local paletteWidth=call(hud.palette.label.GetUnboundedStringWidth,hud.palette.label)
    hud.palette:SetWidth(is(paletteWidth,"number") and math.max(52,math.ceil(paletteWidth+14)) or (54+offset*4))
    local partyEnabled=not AT.db or AT.db.questPartyProgress~=false
    for _,control in ipairs({hud.palette,hud.smaller,hud.larger,hud.zoneButton,hud.guideButton,hud.shareButton,hud.abandonButton}) do
        control:SetShown(toolbarOpen)
    end
    hud.shareMenu:SetShown(toolbarOpen and shareOpen==true)
    if shareOpen then
        hud.cancelShares:SetShown(shareJob~=nil)
        hud.shareMenu:SetHeight(shareJob and 123 or 99)
    end
    hud.collapse:Show()
    hud.partyToggle:SetShown(toolbarOpen and partyEnabled)
    local titleWidth=hud:GetWidth()-13-10-24-8-hud.palette:GetWidth()
        -(partyEnabled and (hud.partyToggle:GetWidth()+4) or 0)-6
    local labelWidth=math.max(1,toolbarOpen and titleWidth or hud:GetWidth()-50)
    hud.eyebrow:SetWidth(labelWidth)
    -- When expanded, the drag/toggle surface ends before the first button.
    hud.header:SetWidth(labelWidth+13)
    color(hud.partyToggle.fill,inlineParty and .095 or .11,inlineParty and .45 or .17,inlineParty and .39 or .21,.96)
    hud.partyToggle.icon:SetAlpha(inlineParty and 1 or .67)
    applyTypography(hud.eyebrow,a,toolbarOpen and 10 or 18,toolbarOpen and "GameFontHighlightSmall" or a.font,not toolbarOpen)
    applyTypography(hud.count,a,10,"GameFontDisableSmall")
    applyTypography(hud.zoneProgress,a,10,"GameFontDisableSmall")
    applyTypography(hud.empty,a,10,"GameFontHighlightSmall")
    color(hud.zoneButton.fill,popupOpen and .23 or .11,popupOpen and .33 or .17,.21,.96)
    hud.scroll:ClearAllPoints()
    hud.scroll:SetPoint("TOPLEFT",hud.body,"TOPLEFT",13,-102+contentShift)
    hud.scroll:SetPoint("BOTTOMRIGHT",hud.body,"BOTTOMRIGHT",-13,15)
    local entries={}
    if completedView then
        -- One held log row per ID regardless of zone, class, tracking
        -- order or a party member still working on this quest.
        local index=searching and questSearchIndex(model)
        for qid,row in pairs(model.rows) do
            if lifecycle.readyToTurnIn(row) and (not index or index[qid] and matchesSearch(index[qid])) then
                entries[#entries+1]={row=row,kind="unassigned"}
            end
        end
    elseif classView then
        -- The dedicated filter never imports an unrelated quest (including
        -- ordered and automatically selected quests); class rows are added
        -- from the owned-log bucket below.
    elseif itemSearchQuestID then
        for qid in pairs(itemSearchQuestID) do
            local row=model.rows[qid]
            if row and not row.partyOnly then entries[#entries+1]={row=row,kind="unassigned"} end
        end
    elseif searching then
        for qid,haystack in pairs(questSearchIndex(model)) do
            if matchesSearch(haystack) and (not itemView or itemRows[qid]) then entries[#entries+1]={row=model.rows[qid],kind="unassigned"} end
        end
    elseif allZones then
        -- Quest IDs can belong to several zones. Use the unique log rows.
        for _,row in pairs(model.rows) do
            entries[#entries+1]={row=row,kind="unassigned"}
        end
    elseif selected then
        for _,e in pairs(selected.rows) do
            entries[#entries+1]=e
        end
    end
    if automaticTurnIn and not classView and not completedView then
        entries[#entries+1]={row=model.rows[automaticTurnIn],kind="unassigned"}
    end
    local orderRows,orderOwned,classRows,recentRows={},0,{},{}
    if completedView then
        lifecycle.priorityRoster=nil
    else
        orderRows,entries,orderOwned=lifecycle.partitionTrackingOrder(model,entries,classView)
        -- Promote all owned class quests to a single always-visible section,
        -- independent of geographic, dungeon, item and search filters. Keep
        -- explicit tracking order first and never render the same quest twice.
        local ordered,remaining={},{}
        for _,e in ipairs(orderRows) do if e.row then ordered[e.row.id]=true end end
        recentRows=lifecycle.partitionRecent(model,ordered,classView,searching or itemView or selectedDungeon or id(viewedZone),entries)
        for qid,e in pairs(model.classQuests.rows) do
            if not ordered[qid] then classRows[#classRows+1]=e end
        end
        for _,e in ipairs(entries) do
            if not ordered[e.row.id] and not model.classQuests.rows[e.row.id] then remaining[#remaining+1]=e;ordered[e.row.id]=true end
        end
        entries=remaining
    end
    local function compareEntries(a,b)
        local qa,qb=a.row,b.row
        local pa,pb=questSortPriority(qa,activeID),questSortPriority(qb,activeID)
        if pa~=pb then return pa<pb end
        local la,lb=questSortLevel(qa),questSortLevel(qb)
        if la~=lb then return la<lb end
        return qa.title==qb.title and qa.id<qb.id or qa.title<qb.title
    end
    table.sort(entries,compareEntries)
    table.sort(classRows,function(a,b)
        if a.row.complete~=b.row.complete then return not a.row.complete end
        return compareEntries(a,b)
    end)
    hud.shownZone=not completedView and not allZones and selected and selected.key
    hud.zoneName:SetText(completedView and "Completed" or classView and "Class Quests" or searching and "Search Results" or allZones and "All Zones" or (selected and selected.name or "Finding your zone"))
    local groupWord=(selectedDungeon or currentDungeonView) and "dungeon" or "zone"
    local progress,completed={},{}
    local owned=orderOwned+#recentRows+#classRows
    for _,e in ipairs(entries) do
        -- Completed means this character can turn it in, even if a party
        -- member is still working on it. Never show a party row twice.
        local row=e.row
        local target=lifecycle.readyToTurnIn(row) and completed
            or (not row.complete or row.partyPending) and progress
        if target then
            target[#target+1]=e
            if not row.partyOnly then owned=owned+1 end
        end
    end
    local outdoorPending=#progress+#completed==0 and not (searching or selectedDungeon or viewedZone or currentDungeonView)
        and selected and selected==model.currentOutdoor and currentZone==model.current
        and model.outdoorLogPendingOwner and rawequal(model.outdoorLogPendingOwner,AT.char)
    hud.empty:SetText(completedView and (searching and "No matching completed quests." or "No quests ready to turn in.")
        or classView and "No active class quests." or searching and "No matching quests."
        or (namedDungeonPending or outdoorPending) and "Waiting for quest log data."
        or ("No quests" .. (itemView and " with quest items in your bags." or allZones and "." or (" for this " .. groupWord .. "."))))
    hud.empty:SetShown(#orderRows+#recentRows+#classRows+#progress+#completed==0)
    hud.empty:ClearAllPoints()
    hud.empty:SetPoint("TOPLEFT",hud.scroll,"TOPLEFT",11,-16)
    local pinnedID=call(AT.GetQuestHUDManualFocus)
    local width=math.max(180,hud.scroll:GetWidth()-8)
    hud.content:SetWidth(width)
    local yOffset,shownRows,shownGroups=0,0,0
    local outerWidth=width
    local groupScope=searching and "search" or (allZones and "all-zones")
        or (selectedDungeon==ALL_DUNGEONS and "all-dungeons")
    local visual={}
    local viewKey=groupScope or (selected and tostring(selected.key)) or "current"
    local closed=AT.char and AT.char.rankQuestClosedBranches
    local function addBranch(g,stateKey,depth)
        local isClosed=(itemSearchQuestID and itemSearchCollapsed and itemSearchCollapsed[stateKey]==true)
            or (not itemSearchQuestID and is(closed,"table") and closed[stateKey]==true)
        visual[#visual+1]={group=g,stateKey=stateKey,closed=isClosed,indent=depth}
        return not isClosed
    end
    local function drawTree(key,name,rows)
        -- Empty sections are omitted so an all-ready log needs no extra
        -- disclosure or blank header before the turn-ins.
        if #rows==0 or not addBranch({name=name,entries=rows},"status:"..viewKey..":"..key,0) then return end
        if not groupScope then
            for _,e in ipairs(rows) do
                visual[#visual+1]={row=e.row,kind=e.kind,indent=6}
            end
            return
        end
        local groups=groupQuestEntries(model,rows,groupScope)
        local priorityGroups={}
        -- Lift only matching rows into the top of the current view. The rest
        -- stay in their collapsible branches. Don't duplicate promoted rows.
        for _,g in ipairs(groups) do
            local remaining={}
            local keepInDungeonBranch=groupScope=="all-zones" and g.key:sub(1,8)=="dungeon:"
            for _,e in ipairs(g.entries) do
                if not keepInDungeonBranch and questSortPriority(e.row,activeID)<2 and not itemSearchQuestID then
                    priorityGroups[e]=g.name
                else
                    remaining[#remaining+1]=e
                end
            end
            g.entries=remaining
        end
        for _,e in ipairs(rows) do
            if priorityGroups[e] then
                visual[#visual+1]={row=e.row,kind=e.kind,priorityGroup=priorityGroups[e],indent=6}
            end
        end
        table.sort(groups,function(a,b)
            if groupScope=="all-zones" then
                local ap=a.entries[1] and questSortPriority(a.entries[1].row,activeID) or 2
                local bp=b.entries[1] and questSortPriority(b.entries[1].row,activeID) or 2
                if ap~=bp then return ap<bp end
            end
            local al=a.entries[1] and questSortLevel(a.entries[1].row) or math.huge
            local bl=b.entries[1] and questSortLevel(b.entries[1].row) or math.huge
            if al~=bl then return al<bl end
            local l,r=lowerSearch(a.name),lowerSearch(b.name)
            return l==r and a.key<b.key or l<r
        end)
        for _,g in ipairs(groups) do
            if #g.entries>0 then
                -- Keep the old geographic collapse setting on active rows;
                -- completing a quest does not inherit that hidden state.
                local stateKey=groupScope..":"..g.key..(key=="completed" and ":completed" or "")
                if addBranch(g,stateKey,6) then
                    for _,e in ipairs(g.entries) do visual[#visual+1]={row=e.row,kind=e.kind,indent=12} end
                end
            end
        end
    end
    if #orderRows>0 then
        visual[#visual+1]={group={name="Tracking Order",entries=orderRows},indent=0}
        for _,entry in ipairs(orderRows) do visual[#visual+1]=entry end
    end
    if #recentRows>0 and addBranch({name="Recent",entries=recentRows},"recent:session",0) then
        for _,entry in ipairs(recentRows) do visual[#visual+1]={row=entry.row,kind=entry.kind,indent=6} end
    end
    if #classRows>0 then
        -- Class quests stay outside geographic/status filters and own a
        -- single independent disclosure state across regular log views.
        if addBranch({name="Class Quests",entries=classRows},"class:always",0) then
            for _,entry in ipairs(classRows) do visual[#visual+1]={row=entry.row,kind=entry.kind,indent=6} end
        end
    end
    drawTree("progress","In Progress",progress)
    if completedView then
        for _,entry in ipairs(completed) do visual[#visual+1]=entry end
    else
        drawTree("completed","Completed",completed)
    end
    local paintRoster,rosterRevision
    local feeView={maximum=0}
    lifecycle.feeView=feeView
    lifecycle.nativeReadyRewardPainted=nil
    local rewardCache={}
    lifecycle.standingView=AT.GetRankQuestStandingGate and {snapshot={},pointGoals={}} or nil
    lifecycle.handInGearView=type(GetInventoryItemID)=="function" and {slots={},indices={}} or nil
    if type(AT.ReadRankCampingBaseSkill)=="function" then
        local view=lifecycle.campingView
        if view then
            for skill in pairs(view.ranks) do view.ranks[skill]=nil end
            for skill in pairs(view.shown) do view.shown[skill]=nil end
        else lifecycle.campingView={ranks={},shown={}} end
    else lifecycle.campingStop() end
    for _,e in ipairs(visual) do
        if e.group then
            shownGroups=shownGroups+1
            local branch=hud.branches[shownGroups]
            if not branch then
                branch=button(hud.content,"",0,0,outerWidth,23,function(self,mouseButton)
                    if self.chainAnchor then
                        if mouseButton=="RightButton" and rawequal(self.chainOwner,AT.char) then
                            call(AT.RemoveQuestTrackingOrderSlot,self.chainAnchor,self.chainSlot)
                        end
                        return
                    end
                    if mouseButton~="LeftButton" or not self.branchKey then return end
                    if itemSearchQuestID then
                        itemSearchCollapsed[self.branchKey]=not itemSearchCollapsed[self.branchKey]
                        stopQuestHover()
                        arrange()
                        return
                    end
                    if not AT.char then return end
                    if not is(AT.char.rankQuestClosedBranches,"table") then AT.char.rankQuestClosedBranches={} end
                    local state=AT.char.rankQuestClosedBranches
                    state[self.branchKey]=not state[self.branchKey] or nil
                    stopQuestHover()
                    arrange()
                end)
                branch:RegisterForClicks("LeftButtonUp","RightButtonUp")
                branch.label:ClearAllPoints();branch.label:SetPoint("LEFT",9,0);branch.label:SetWordWrap(false)
                branch.countText=text(branch,"GameFontHighlightSmall");branch.countText:SetWordWrap(false)
                branch.total=text(branch,"GameFontDisableSmall");branch.total:SetPoint("RIGHT",-8,0)
                branch.total:SetWordWrap(false);branch.total:SetJustifyH("RIGHT")
                hud.branches[shownGroups]=branch
            end
            branch.branchKey,branch.chainAnchor,branch.chainOwner,branch.chainSlot=e.stateKey,e.chainAnchor,e.chainOwner,e.chainSlot
            local indent=e.indent or 0
            local branchWidth=outerWidth-indent
            branch:ClearAllPoints();branch:SetPoint("TOPLEFT",hud.content,"TOPLEFT",indent,-yOffset)
            branch:SetSize(branchWidth,23+offset)
            branch.label:SetText((not e.stateKey and "" or e.closed and "+  " or "-  ")..e.group.name)
            branch.label:SetTextColor(unpack(a.accent))
            branch.countText:SetText(tostring(#e.group.entries))
            branch.countText:SetTextColor(unpack(a.accent))
            if e.chainProgress then
                -- This is a synthetic tracking-slot placeholder, not a
                -- quest category. Keep its explicit progress/remove hint.
                branch.total:SetText(e.chainProgress.."  |  Right-click to remove")
                branch.total:SetTextColor(.70,.70,.70)
            else
                local xp,known=lifecycle.branchRewardXP(e.group.entries,rewardCache)
                branch.total:SetText(xp)
                if known then branch.total:SetTextColor(unpack(a.accent))
                else branch.total:SetTextColor(.70,.70,.70) end
            end
            applyTypography(branch.label,a,10,"GameFontHighlightSmall")
            applyTypography(branch.countText,a,10,"GameFontHighlightSmall")
            applyTypography(branch.total,a,10,"GameFontDisableSmall")
            lifecycle.branchRewardLayout(branch,branchWidth,e.chainProgress~=nil)
            if a.map then color(branch.fill,.30,.19,.085,.93) else color(branch.fill,.075,.10,.12,.82) end
            branch:Show()
            yOffset=yOffset+26+offset
        else
            shownRows=shownRows+1
            local indent=e.indent or 0
            width=outerWidth-(indent>=12 and 12 or 0)
            local q=e.row
            local b=hud.rows[shownRows] or addRow(shownRows)
            if b.qid~=q.id then lifecycle.clockHide(b) end
            b.qid,b.partyOnly=q.id,q.partyOnly
            b.feeText,b.feeShort=lifecycle.feeForQuest(feeView,q)
            b.clockEligible=not q.complete and not q.partyOnly and not q.failed
            b.clockTop,b.clockTheme,b.clockDirty=yOffset,a,true
            b.turnInLabel,b.turnInName=nil,nil
            b.npcHit:Hide()
            b:ClearAllPoints();b:SetPoint("TOPLEFT",hud.content,"TOPLEFT",indent,-yOffset)
            local assemblyState=(q.id==6504 or q.id==30 or q.id==272)
                and not q.partyOnly and not q.complete and not q.failed
                and (call(AT.GetRankQuestHeldAssembly,q.id,call(Q.GetQuestObjectives,q.id)) or false)
            local landmarkHint,landmarkSuppression
            if not q.partyOnly and not q.complete and not q.failed then
                landmarkHint,landmarkSuppression=call(AT.GetRankQuestHeldLandmark,q.id)
            end
            local items=not q.partyOnly and not q.failed
                and questItemList(q.id,q.logIndex,assemblyState,landmarkSuppression or false) or {}
            for i=1,math.max(#items,#b.itemTiles) do
                local tile=b.itemTiles[i] or makeQuestItemTile(b,i)
                b.itemTiles[i]=tile
                local selected=items[i]
                tile.link,tile.rankQuestIndex,tile.rankQuestNative=selected and selected.link,q.logIndex,selected and selected.native
                tile:SetShown(selected~=nil)
                if selected then
                    tile.icon:SetTexture(selected.icon)
                    color(tile.border,unpack(a.accent))
                    applyTypography(tile.count,a,10,"GameFontNormalSmall")
                    tile.count:SetText(id(selected.count) and selected.count>1 and tostring(selected.count) or "")
                end
            end
            local link=b.item.link
            local excluded=call(AT.IsQuestExcluded,q.id)==true
            local statusTag=e.order and ("#" .. e.order) or (excluded and "OFF" or "")
            local circle=b.circle
            circle.pinned=pinnedID==q.id;circle.turnin=q.complete and not q.partyOnly
            circle.available=not q.partyOnly and not excluded and (not q.failed or circle.pinned)
            local active=activeID==q.id and not q.partyOnly
            circle.icon:SetAlpha(active and 1 or (circle.available and .44 or .18))
            circle.dot:SetShown(active)
            circle.dot:SetTextColor(1,.97,.82)
            if circle.icon.SetDesaturated then circle.icon:SetDesaturated(not active) end
            circle:SetShown(true)
            b.badge:ClearAllPoints();b.badge:SetPoint("TOPLEFT",36,-9)
            local left=statusTag~="" and (65+offset*2) or 35
            b.isGroupQuest,b.groupSize=q.group,q.groupSize
            b.groupIcon:SetShown(q.group and true or false)
            if q.group then
                local iconSize=14+offset
                b.groupIcon:ClearAllPoints()
                b.groupIcon:SetPoint("TOPLEFT",b,"TOPLEFT",left,-8)
                b.groupIcon:SetSize(iconSize,iconSize)
                left=left+iconSize+5
            end
            b.title:ClearAllPoints();b.title:SetPoint("TOPLEFT",left,-9)
            b.badge:SetShown(statusTag~="")
            b.detail:ClearAllPoints();b.detail:SetPoint("TOPLEFT",12,-(29+offset));b.detail:SetWidth(width-(link and 62 or 24))
            applyTypography(b.badge,a,10,"GameFontNormalSmall")
            local marker=not q.partyOnly and not q.failed and highlights[q.id] or nil
            if q.failed and not q.partyOnly then
                color(b.fill,.31,.11,.09,.70)
            elseif marker and marker.progress then
                color(b.fill,.26,.16,.035,.85)
            elseif marker and marker.area then
                color(b.fill,.035,.25,.23,.77)
            else color(b.fill,unpack(a.row)) end
            b.mark:SetShown(marker~=nil or not a.minimal)
            applyTypography(b.title,a,10,"GameFontHighlight")
            applyTypography(b.detail,a,10,"GameFontHighlightSmall")
            displayTitle(b.title,q,a)
            local reward=lifecycle.questRewardXP(q,rewardCache)
            local xp=reward and reward>0 and questXPLabel(reward) or nil
            b.xp:SetText(xp or "")
            b.xp:SetShown(xp~=nil)
            local titleCap=width-left-12
            b.clockRight=0
            if xp then
                applyTypography(b.xp,a,10,"GameFontNormalSmall")
                b.xp:SetTextColor(unpack(a.accent))
                local pixels=call(b.xp.GetUnboundedStringWidth,b.xp) or call(b.xp.GetStringWidth,b.xp)
                b.clockRight=(is(pixels,"number") and pixels>0 and pixels or 75)+8
                titleCap=titleCap-b.clockRight
            end
            titleCap=math.max(1,titleCap)
            b.title:SetWidth(titleCap)
            local titlePixels=call(b.title.GetUnboundedStringWidth,b.title)
            b.clockTitleBase=titleCap
            b.clockTitleNatural=is(titlePixels,"number") and titlePixels>0 and titlePixels+3 or nil
            b.titleHit:ClearAllPoints()
            b.titleHit:SetPoint("TOPLEFT",b,"TOPLEFT",left,-7)
            b.titleHit:SetSize(is(titlePixels,"number") and titlePixels>0 and math.min(titleCap,titlePixels+3) or titleCap,16+offset)
            local detail=describe(e)
            if q.failed and not q.partyOnly then
                color(b.mark,.93,.42,.33,1)
                b.detail:SetTextColor(1,.63,.55)
            elseif marker and marker.progress then
                color(b.mark,1,.71,.26,1)
                detail=detail and ("Progress updated  |  "..detail) or "Progress updated"
                b.detail:SetTextColor(1,.78,.40)
            elseif marker and marker.area then
                color(b.mark,.30,.96,.78,1)
                if marker.area=="near" and not q.complete then detail="Near an objective" end
                b.detail:SetTextColor(.52,.97,.85)
            else
                color(b.mark,a.accent[1],a.accent[2],a.accent[3],q.complete and .95 or .62)
                b.detail:SetTextColor(.63,.79,.82)
            end
            if e.priorityGroup then detail=detail and (detail.."  |  "..e.priorityGroup) or e.priorityGroup end
            if e.orderProgress then detail=detail and (detail.."  |  "..e.orderProgress) or e.orderProgress end
            b.detail:SetText(detail or "")
            b.detail:SetShown(detail~=nil)
            b.badge:SetText(statusTag)
            b.badge:SetTextColor(unpack(a.accent))
            local minimized=AT.char and AT.char.rankQuestMinimized and AT.char.rankQuestMinimized[q.id]
            local rowHeight
            if minimized or q.failed and not q.partyOnly then
                if q.failed then
                    for _,arrow in ipairs(b.partyShareButtons or {}) do
                        arrow.questID,arrow.questTitle,arrow.memberGUID,arrow.memberName=nil,nil,nil,nil
                        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(arrow) then GameTooltip:Hide() end
                        arrow:Hide()
                    end
                end
                resetObjectiveMobButtons(b.objectiveMobIcons)
                resetObjectiveMobButtons(b.objectiveMobHits)
                lifecycle.hideOpenedReceipts(b)
                for _,objective in ipairs(b.objectives) do objective:Hide();objective:SetText("") end
                rowHeight=link and 66 or (detail and 49 or 30+offset)
            else
                rowHeight,paintRoster,rosterRevision=renderObjectives(b,q,width,a,link~=nil,detail~=nil,
                    assemblyState,landmarkHint,paintRoster,rosterRevision)
            end
            if #items>0 then rowHeight=math.max(rowHeight,64+(#items-1)*33) end
            b:SetSize(width,rowHeight)
            yOffset=yOffset+rowHeight+3
            b:Show()
        end
    end
    lifecycle.bankCountPass=nil
    lifecycle.standingSet(lifecycle.standingView and next(lifecycle.standingView.pointGoals)~=nil or false)
    lifecycle.campingSet(lifecycle.campingView and next(lifecycle.campingView.shown)~=nil or false)
    lifecycle.handInGearSet(lifecycle.handInGearView and next(lifecycle.handInGearView.slots)~=nil or false)
    hud.count:SetText(("%d/%d Quests"):format(owned,model.total))
    for n=shownRows+1,#hud.rows do
        local row=hud.rows[n]
        lifecycle.clockHide(row)
        row.feeText,row.feeShort=nil,nil
        row.qid,row.item.link,row.clockEligible=nil,nil,nil
        row:Hide()
    end
    for n=shownGroups+1,#hud.branches do
        local branch=hud.branches[n]
        branch.branchKey,branch.chainAnchor,branch.chainOwner,branch.chainSlot=nil,nil,nil,nil;branch:Hide()
    end
    setExtent(hud.scroll,hud.content,yOffset)
    lifecycle.clockViewport()
    arrangeZonesMenu(a,offset,allZones,itemCount,readyCount)
    if AT.SetRankQuestItemTargets then AT.SetRankQuestItemTargets(hud.rows,hud.scroll,verifiedQuestItem) end
end
local function browse(z)
    viewedZone=z
    selectedDungeon,selectedDungeonOwner=nil,nil
    popupOpen=false
    if hud and not call(AT.IsRankQuestItemLayoutLocked) then hud.scroll:SetVerticalScroll(0) end
    arrange()
end

AT.BrowseQuestHUD=browse

-- Only own the visibility we changed. Native watch/focus state, the game's
-- current module layout, and all third-party trackers are untouched.
local hiddenStock,stockHooked,stockOpacity,applyingOpacity={},{},{},{}
local syncPending, syncing, stockLayoutPending
local function deferStockLayoutSync()
    if stockLayoutPending and not lifecycle.timerExpired(stockLayoutPending) then return end
    if not (lifecycle.wants and lifecycle.wants()) and not next(stockOpacity) and not next(hiddenStock) then
        stockLayoutPending=nil;lifecycle.stockLayoutRetry=nil;return
    end
    local ticket={at=lifecycle.timerClock()}
    stockLayoutPending=ticket;lifecycle.stockLayoutRetry=true
    if not lifecycle.armTimer(C_Timer and C_Timer.After,.1,function()
        if stockLayoutPending~=ticket then return end
        stockLayoutPending=nil;lifecycle.stockLayoutRetry=nil
        if AT.SyncBlizzardQuestHUD then AT.SyncBlizzardQuestHUD() end
    end,false) and stockLayoutPending==ticket then stockLayoutPending=nil end
end
-- Native Forever 71619 EditModeManager.lua:1495 updates protected systems
-- via secureexecuterange. Observe notifications; never write its layout data
-- or perform stock presentation writes in the layout-change event.
if EventRegistry and type(EventRegistry.RegisterCallback)=="function" then
    pcall(EventRegistry.RegisterCallback,EventRegistry,"EditMode.Enter",deferStockLayoutSync,lifecycle)
    pcall(EventRegistry.RegisterCallback,EventRegistry,"EditMode.Exit",deferStockLayoutSync,lifecycle)
end
local function stockTrackerSecretBuild()
    local version,build=call(GetBuildInfo)
    local numeric=(is(build,"string") or is(build,"number")) and tonumber(build)
    -- The 71619 native tracker still lays out the Maw aura container
    -- under the shared stock wrapper. Keep the 71542 defensive path on
    -- current and later Forever builds; absent/unknown client identity
    -- is not evidence that insecure stock visibility writes are safe.
    return not (is(version,"string") and version=="1.60.1"
        and type(numeric)=="number" and numeric>0 and numeric%1==0 and numeric<71542)
end
local function nativeContents(frame)
    local height=frame and call(frame.GetContentsHeight,frame)
    if is(height,"number") then return height>0 end
    if frame and frame.HasContents then
        local has=call(frame.HasContents,frame)
        if is(has,"boolean") then return has end
    end
end
-- Forever 1.60.1.71619's stock All Objectives strip is a separate
-- ObjectiveTrackerFrame.Header child, declared in Blizzard_ObjectiveTracker.xml
-- (Gethe wow-ui-source 2b3f09328bec9bc7ccc08aa3a15090d0307d86ac).
-- Only inspect explicit, ordinary module presence; never call GetContentsHeight,
-- Update, Hide, Show or any aura/layout API on the shared parent/scenario.
-- Keep property reads protected by call without allocating closures
-- for every tracker module on every native presentation event.
function lifecycle.stockProperty(frame,key) return frame[key] end
function lifecycle.stockObject(v) return ordinary(v) and (type(v)=="table" or type(v)=="userdata") end
function lifecycle.stockReadable(frame)
    if not ordinary(frame) or type(frame)~="table" and type(frame)~="userdata" then return false end
    local denied=call(frame.IsForbidden,frame)
    return ordinary(denied) and denied==false
end
function lifecycle.stockWindow()
    local locked=call(InCombatLockdown)
    if not ordinary(locked) or locked~=false or not ordinary(C_Secrets) then return false end
    if C_Secrets then
        local restrictions=call(C_Secrets.HasSecretRestrictions)
        if not ordinary(restrictions) then return false end
        if restrictions~=false then
            local hidden=call(C_Secrets.ShouldAurasBeSecret)
            if not ordinary(hidden) or hidden~=false then return false end
        end
    end
    return true
end
function lifecycle.stockParentState(module,container)
    if not lifecycle.stockObject(module) or not lifecycle.stockObject(container) or not lifecycle.stockReadable(module) then return "cold" end
    local parent=call(module.GetParent,module)
    local bound=call(lifecycle.stockProperty,module,"parentContainer")
    -- The exact current native SetContainer updates both witnesses.
    if lifecycle.stockObject(parent) and parent~=container or lifecycle.stockObject(bound) and bound~=container then return "foreign" end
    if not lifecycle.stockObject(parent) or not lifecycle.stockObject(bound) or parent~=container or bound~=container then return "cold" end
    return "current"
end
function lifecycle.stockMembership(container,questFrame)
    local ownership=lifecycle.stockParentState(questFrame,container)
    if ownership~="current" then return ownership end
    local modules=call(lifecycle.stockProperty,container,"modules")
    if not is(modules,"table") then return "cold" end
    local seen,count,maxIndex,questCount={},0,0,0
    for key,module in pairs(modules) do
        if not id(key) or key>32 or not ordinary(module)
            or type(module)~="table" and type(module)~="userdata" or seen[module] then return "cold" end
        seen[module]=true;count=count+1;maxIndex=math.max(maxIndex,key)
        if module==questFrame then questCount=questCount+1 end
    end
    if maxIndex~=count then return "cold" end
    if questCount~=1 then return "foreign" end
    return "current",modules,count
end
local function stockQuestOnlyHeader(container,questFrame,modules,count)
    local version,build=call(GetBuildInfo)
    if not (is(version,"string") and version=="1.60.1" and (is(build,"string") or is(build,"number"))
        and tonumber(build)==71619 and call(InCombatLockdown)==false) then return end
    local header=call(lifecycle.stockProperty,container,"Header")
    if not lifecycle.stockReadable(header) then return end
    local parent=call(header.GetParent,header)
    if not (ordinary(parent) and parent==container
        and call(header.IsForbidden,header)==false and call(header.IsProtected,header)==false) then return end
    -- No valid dense, unique current quest membership means no authority
    -- to fade the shared header; an existing owned zero may be restored.
    if not modules or not count then return header,false end
    for i=1,count do
        local module=modules[i]
        if module~=questFrame then
            if lifecycle.stockParentState(module,container)~="current" then return header,false end
            local shown=call(module.IsShown,module)
            -- Native ObjectiveTrackerModuleMixin:HasContents simply returns
            -- this ordinary field. Never invoke foreign native layout.
            local has=call(lifecycle.stockProperty,module,"hasContents")
            if not (is(shown,"boolean") and shown==false and is(has,"boolean") and has==false) then
                return header,false
            end
        end
    end
    return header,true
end
local function setStockAlpha(frame,alpha)
    if not frame then return end
    if stockTrackerSecretBuild() and (not lifecycle.stockWindow() or not lifecycle.stockReadable(frame)
        or call(frame.IsProtected,frame)~=false or call(InCombatLockdown)~=false) then return end
    local setter=frame.SetAlpha
    if not is(setter,"function") then return end
    applyingOpacity[frame]=true
    local ok,result=pcall(setter,frame,alpha)
    applyingOpacity[frame]=nil
    return ok and ordinary(result) and result~=false
end
local function stockAlpha(frame,suppress)
    if not frame then return end
    local secretTracker=stockTrackerSecretBuild()
    if secretTracker and (call(InCombatLockdown)~=false
        or call(frame.IsForbidden,frame)~=false or call(frame.IsProtected,frame)~=false) then return end
    local old=stockOpacity[frame]
    if not suppress and old==nil then return end
    local alpha=call(frame.GetAlpha,frame)
    if secretTracker then
        if not is(alpha,"number") or alpha~=alpha or alpha<0 or alpha>1 then return end
        if suppress then
            if alpha==0 then return end
            local accepted=setStockAlpha(frame,0)
            local changed=call(frame.GetAlpha,frame)
            if is(changed,"number") and changed==changed and changed>=0 and changed<=1 then
                -- A fresh ordinary native repaint is a new conditional lease,
                -- not a reason to reapply an old unrelated opacity setting.
                if changed==0 then stockOpacity[frame]=alpha
                else stockOpacity[frame]=nil end
            elseif accepted then
                -- Accepted setter, temporarily cold readback. Restore only
                -- if this same native frame later positively exposes our zero.
                stockOpacity[frame]=alpha
            end
        elseif old~=nil then
            if alpha~=0 then stockOpacity[frame]=nil;return end
            setStockAlpha(frame,old)
            local restored=call(frame.GetAlpha,frame)
            if is(restored,"number") and restored==restored and restored>0 and restored<=1 then
                stockOpacity[frame]=nil
            end
        end
        return
    end
    if suppress then
        if not is(alpha,"number") then return end
        if old==nil then stockOpacity[frame]=alpha end
        if alpha~=0 then setStockAlpha(frame,0) end
    elseif old~=nil then
        if alpha==old or setStockAlpha(frame,old) then stockOpacity[frame]=nil end
    end
end

local function stockHide(frame)
    if frame and call(frame.IsShown,frame)==true and type(frame.Hide)=="function" then
        if pcall(frame.Hide,frame) and call(frame.IsShown,frame)==false then hiddenStock[frame]=true end
    end
end
local function stockRestore(frame,displayable)
    if not frame or not hiddenStock[frame] then return end
    hiddenStock[frame]=nil
    if displayable~=false and call(frame.IsShown,frame)==false and type(frame.Show)=="function" then
        pcall(frame.Show,frame)
    end
end
local function deferNativeSync()
    if syncing then return end
    if stockLayoutPending or lifecycle.stockLayoutRetry then deferStockLayoutSync();return end
    if syncPending and not lifecycle.timerExpired(syncPending) then return end
    local ticket={at=lifecycle.timerClock()};syncPending=ticket
    if not lifecycle.armTimer(C_Timer and C_Timer.After,0,function()
        if syncPending~=ticket then return end
        syncPending=nil
        if AT.SyncBlizzardQuestHUD then AT.SyncBlizzardQuestHUD() end
    end,false) and syncPending==ticket then syncPending=nil end
end
local function stockUpdate()
    if not lifecycle.wants() then
        if next(stockOpacity) then deferNativeSync() end
        return
    end
    -- On the secret-aura client, do not mutate the native tracker while
    -- its secure layout stack is in flight. Reconcile our pixels later.
    if not stockTrackerSecretBuild() and AT.SyncBlizzardQuestHUD then AT.SyncBlizzardQuestHUD(true) end
    deferNativeSync()
end
local function observeStock(frame,layout)
    if not frame or stockHooked[frame] then return end
    if stockTrackerSecretBuild() and (call(InCombatLockdown)~=false
        or call(frame.IsForbidden,frame)~=false or call(frame.IsProtected,frame)~=false) then return end
    stockHooked[frame]=true
    if frame.HookScript then pcall(frame.HookScript,frame,"OnShow",stockUpdate) end
    if hooksecurefunc then
        if layout and type(frame.Update)=="function" then pcall(hooksecurefunc,frame,"Update",stockUpdate) end
        if type(frame.SetAlpha)=="function" then
            pcall(hooksecurefunc,frame,"SetAlpha",function(self,alpha)
                if self~=frame or applyingOpacity[frame] or stockOpacity[frame]==nil then return end
                if not is(alpha,"number") or alpha<0 or alpha>1 then return end
                -- A native/addon alpha change after disabling is no longer
                -- ours to suppress or restore. Release the opacity receipt.
                if not lifecycle.wants() then stockOpacity[frame]=nil;return end
                stockOpacity[frame]=alpha
                if alpha~=0 then
                    if stockTrackerSecretBuild() then deferNativeSync()
                    else setStockAlpha(frame,0) end
                end
            end)
        end
    end
end
function AT.SyncBlizzardQuestHUD(presentationOnly)
    if syncing or (not lifecycle.wants() and not next(hiddenStock) and not next(stockOpacity)) then return end
    if stockLayoutPending or lifecycle.stockLayoutRetry then deferStockLayoutSync();return end
    local secretTracker=stockTrackerSecretBuild()
    -- Native Hide/Show can invoke Blizzard slide/layout callbacks from
    -- addon execution and taint the shared scenario/secret-aura update.
    local canChangeVisibility=not secretTracker and not presentationOnly and not (InCombatLockdown and InCombatLockdown())
    local questFrame,container=QuestObjectiveTracker,ObjectiveTrackerFrame
    if not ordinary(questFrame) or not ordinary(container) or not questFrame or not container then return end
    syncing=true
    if secretTracker then
        -- Cold native method lookup can itself fail before call() runs.
        -- Release the re-entry flag even when a pooled frame disappears.
        pcall(lifecycle.stockPass,questFrame,container,true,false)
    else lifecycle.stockPass(questFrame,container,false,canChangeVisibility) end
    syncing=false
end
function lifecycle.stockPass(questFrame,container,secretTracker,canChangeVisibility)
    if secretTracker and (not lifecycle.stockWindow() or not lifecycle.stockReadable(container)
        or not lifecycle.stockReadable(questFrame)) then return end
    -- Current Forever's EditMode anchor callbacks call the shared
    -- ObjectiveTrackerFrame:Update, which can reach the native scenario
    -- Maw aura query. Never attach scripts or method hooks to that native
    -- layout graph on secret-aura-capable builds. Our own event/timer
    -- wakeups preserve the quest-only presentation instead.
    if not secretTracker then
        observeStock(questFrame)
        observeStock(container,true)
    end
    local active=AT.db and AT.db.enabled and AT.db.questHUDEnabled and hud
    local edit=EditModeManagerFrame and call(EditModeManagerFrame.IsEditModeActive,EditModeManagerFrame)==true
    if secretTracker then
        -- Keep the shared parent and its scenario/aura layout untouched.
        -- The separately documented unprotected Header can be faded only
        -- if every nonquest module is explicitly empty, outside combat.
        -- Restore the precise owned alpha when another objective appears,
        -- the addon is disabled or the player enters Edit Mode.
        local previousQuest=lifecycle.stockQuestFrame
        if previousQuest and previousQuest~=questFrame then
            -- The named native quest module has an ordinary different
            -- current object. Do not write an old potentially reused frame.
            stockOpacity[previousQuest]=nil;lifecycle.stockQuestFrame=nil
        end
        local ownership,modules,count=lifecycle.stockMembership(container,questFrame)
        if ownership=="current" then stockAlpha(questFrame,active and not edit)
        elseif ownership=="foreign" then stockOpacity[questFrame]=nil end
        if stockOpacity[questFrame]~=nil then lifecycle.stockQuestFrame=questFrame
        elseif lifecycle.stockQuestFrame==questFrame then lifecycle.stockQuestFrame=nil end
        stockAlpha(container,false)
        local header,questOnly=stockQuestOnlyHeader(container,questFrame,modules,count)
        local previous=lifecycle.stockObjectiveHeader
        if previous and previous~=header and lifecycle.stockReadable(previous) then
            local rawHeader=call(lifecycle.stockProperty,container,"Header")
            local parent=call(previous.GetParent,previous)
            if ordinary(rawHeader) and rawHeader and rawHeader~=previous
                or ordinary(parent) and parent and parent~=container then
                -- Positive native replacement/reparent is not our old
                -- Header's owner; discard its stale opacity receipt.
                stockOpacity[previous]=nil
            elseif ordinary(rawHeader) and rawHeader==previous and ordinary(parent) and parent==container then
                stockAlpha(previous,false)
            end
        end
        if header then
            stockAlpha(header,active and not edit and questOnly)
            if stockOpacity[header]~=nil then lifecycle.stockObjectiveHeader=header
            elseif previous==header then lifecycle.stockObjectiveHeader=nil end
        end
        if previous and previous~=header and stockOpacity[previous]==nil then
            if lifecycle.stockObjectiveHeader==previous then lifecycle.stockObjectiveHeader=nil end
        end
        return
    end
    local isCollapsed=call(container.IsCollapsed,container)==true
    local hasQuest=nativeContents(questFrame)
    local other=false
    local known=false
    -- The shared native wrapper may host achievement, scenario, or other
    -- sections. Hide the outer header only when it is exclusively quest UI.
    if is(container.modules,"table") then
        known=true
        for _,module in ipairs(container.modules) do
            if module~=questFrame then
                local present=nativeContents(module)
                if present~=false then other=true; break end
            end
        end
    end
    if active and not edit then
        local hideOuter=known and not other and not isCollapsed
        -- Blizzard may re-show its module during the very layout pass that
        -- Ctrl-click queue updates trigger. Clear pixels in that same pass,
        -- then reconcile frame visibility outside combat when it is safe.
        stockAlpha(questFrame,true)
        -- The shared container also lays out the scenario Maw aura module.
        -- On this client do not suppress that native parent at all.
        stockAlpha(container,not secretTracker and hideOuter)
        if canChangeVisibility then
            stockHide(questFrame)
            if hideOuter then stockHide(container)
            elseif other then stockRestore(container,true) end
        end
    else
        stockAlpha(questFrame,false)
        stockAlpha(container,false)
        if canChangeVisibility then
            stockRestore(questFrame,not isCollapsed and hasQuest~=false)
            stockRestore(container,isCollapsed or hasQuest~=false or other)
        end
    end
end

local partyPollCursor=0
local function countsChanged(a,b)
    if a==b then return false end
    if not a or not b or #a~=#b then return true end
    for i,o in ipairs(a) do
        local n=b[i]
        if o.current~=n.current or o.total~=n.total or o.desc~=n.desc then return true end
    end
    return false
end
partySnapshotChanged=function(a,b)
    if a==b then return false end
    if not a or not b or a.pending~=b.pending then return true end
    local am,bm=a.members or {},b.members or {}
    if #am~=#bm then return true end
    local previous={}
    for _,m in ipairs(am) do previous[m.guid or m.name or m.unit or false]=m end
    for _,m in ipairs(bm) do
        local p=previous[m.guid or m.name or m.unit or false]
        if not p or p.name~=m.name or p.status~=m.status or p.countsPartial~=m.countsPartial
            or countsChanged(p.counts,m.counts) or countsChanged(p.lastCounts,m.lastCounts) then return true end
    end
    return false
end
local function pollPartyChanges()
    if not AT.GetQuestPartySnapshot or call(AT.IsQuestPartyProgressActive)~=true then return false end
    local batch={}
    for qid,row in pairs(model.rows) do
        -- Already-complete rows need quick reconciliation when a teammate
        -- finishes. Poll ordinary in-progress rows in small rotating batches.
        if row.partyPending and (row.complete or row.partyOnly) then
            if partySnapshotChanged(row.party,call(AT.GetQuestPartySnapshot,qid)) then return true end
        else batch[#batch+1]=qid end
    end
    if #batch==0 then partyPollCursor=0;return false end
    table.sort(batch)
    for _=1,math.min(#batch,5) do
        partyPollCursor=partyPollCursor%#batch+1
        local qid=batch[partyPollCursor]
        if partySnapshotChanged(model.rows[qid].party,call(AT.GetQuestPartySnapshot,qid)) then return true end
    end
    return false
end

function lifecycle.sync()
    if not lifecycle.watcher then return end
    local active=not not lifecycle.wants()
    local tickerWanted=active and not AT.db.questHUDCollapsed
    local watcher=lifecycle.watcher
    local dynamicReady=true
    for key in pairs(lifecycle.dynamicEvents) do
        if not lifecycle.dynamicEvent(key,tickerWanted and lifecycle.dynamicWants[key]==true) then dynamicReady=false end
    end
    local restore=not active and (next(hiddenStock)~=nil or next(stockOpacity)~=nil or not dynamicReady)
    local interest=lifecycle.metadataInterest
    local metadata=active and not not ((pendingItemData and next(pendingItemData))
        or (interest and (next(interest.ids) or next(interest.labels))))
    if metadata~=lifecycle.metadataListening then lifecycle.setMetadataEvents(metadata) end
    local function expected(event)
        if event=="GET_ITEM_INFO_RECEIVED" or event=="ITEM_DATA_LOAD_RESULT" then return metadata end
        return active or restore and (event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_ENTERING_WORLD") or false
    end
    local forbidden=call(watcher.IsForbidden,watcher)
    local readable=is(forbidden,"boolean") and forbidden==false
    local script=readable and call(watcher.GetScript,watcher,"OnEvent")
    local scriptReady=readable and ordinary(script) and script==lifecycle.eventHandler
    local full=lifecycle.active~=active or lifecycle.restore~=restore or lifecycle.eventsPending or not scriptReady
    -- With no separate polling timer, sample four accepted core events
    -- on ordinary refreshes and the existing 1.4 s HUD tick. Native
    -- registration loss can occur after an earlier accepted receipt.
    if not full and readable then
        local count=#lifecycle.events
        for _=1,math.min(4,count) do
            lifecycle.eventAuditCursor=(lifecycle.eventAuditCursor or 0)%count+1
            local event=lifecycle.events[lifecycle.eventAuditCursor]
            if lifecycle.eventState(watcher,event)~=expected(event) then full=true;break end
        end
    end
    if full then
        lifecycle.active,lifecycle.restore=active,restore
        local complete=readable
        if readable and lifecycle.eventHandler and not scriptReady then
            local now=lifecycle.timerClock()
            local retry=lifecycle.scriptRetry
            local waiting=ordinary(script) and retry and retry.observed==script and retry.handler==lifecycle.eventHandler
                and (not now or retry.at and retry.started and now>=retry.started and now<retry.at)
            if ordinary(script) and not waiting then
                lifecycle.accepted(watcher.SetScript,watcher,"OnEvent",lifecycle.eventHandler)
                lifecycle.scriptRetry={observed=script,handler=lifecycle.eventHandler,started=now,at=now and now+.5}
            end
            local installed=call(watcher.GetScript,watcher,"OnEvent")
            if not ordinary(installed) or installed~=lifecycle.eventHandler then complete=false
            else lifecycle.scriptRetry=nil end
        elseif scriptReady then lifecycle.scriptRetry=nil end
        if readable then
            lifecycle.baseEventRetry=lifecycle.baseEventRetry or {}
            for _,event in ipairs(lifecycle.events) do
                if not lifecycle.eventReceipt(watcher,event,expected(event),lifecycle.baseEventRetry) then complete=false end
            end
        end
        lifecycle.eventsPending=not complete
        if not complete then lifecycle.metadataListening=nil end
    end
    if lifecycle.ticker then
        local ticket=lifecycle.tickerTicket
        local now=tickerWanted and lifecycle.timerClock()
        local stale=false
        if now and ticket then
            if ticket.at==nil or now<ticket.at then ticket.at=now
            else stale=now-ticket.at>4.2 end
        end
        if not tickerWanted or stale then
            lifecycle.tickerTicket=nil
            lifecycle.timerCancel(lifecycle.ticker);lifecycle.ticker=nil
        end
    end
    if tickerWanted and not lifecycle.ticker and C_Timer and is(C_Timer.NewTicker,"function") then
        local ticket={at=lifecycle.timerClock()};local accepted,premature
        local ok,result=pcall(C_Timer.NewTicker,1.4,function()
            if accepted==nil then premature=true;return end
            if accepted and lifecycle.tickerTicket==ticket then
                ticket.at=lifecycle.timerClock()
                local owner,profile,hadModel=AT.char,AT.db,model~=nil
                lifecycle.poll()
                -- Only a real delivered existing HUD tick with a live
                -- paint model can back a deferred Share Verify refresh.
                if hadModel and owner==AT.char and profile==AT.db and lifecycle.wants()
                    and not AT.db.questHUDCollapsed and lifecycle.tickerTicket==ticket then
                    ticket.shareOwner,ticket.shareDB,ticket.shareAt=owner,profile,lifecycle.timerClock()
                else ticket.shareOwner,ticket.shareDB,ticket.shareAt=nil,nil,nil end
            end
        end)
        local cancel=ok and ordinary(result) and call(function()return result and result.Cancel end)
        accepted=ok and not premature and ordinary(result) and result~=false and is(cancel,"function")
        if accepted then lifecycle.tickerTicket=ticket;lifecycle.ticker=result end
    end
end

function AT.RefreshQuestHUD()
    -- A manual repaint/collapse may park the recovery ticker before a
    -- pending native timer actually runs. Settle only the matching receipt.
    local verify=refreshPending
    local revision=verify and verify.revision
    local started=verify and lifecycle.timerClock()
    if verify and verify.verifyShare then
        verify.verifyShare=nil
        if lifecycle.wants() and verify.verifyOwner==AT.char and verify.verifyDB==AT.db then call(Share.refresh) end
    end
    if AT.RefreshRankQuestItemsLifecycle then AT.RefreshRankQuestItemsLifecycle() end
    if not lifecycle.wants() or AT.db.questHUDCollapsed or AT.db.rankQuestDropRates==false then lifecycle.stopOpenedReceipts() end
    if not lifecycle.wants() then
        lifecycle.taxiAreaPause=nil;lifecycle.metadataInterest=nil;lifecycle.metadataPrunePending=nil;lifecycle.retireItemDataReceipts()
    end
    if not lifecycle.wants() or AT.db.questHUDCollapsed then
        lifecycle.stopRankCombatArea()
        lifecycle.priorityRoster=nil
        lifecycle.clockStop()
        lifecycle.feeView=nil
        lifecycle.nativeReadyRewardPainted=nil
        lifecycle.bankInterest,lifecycle.bankCountPass=nil,nil
        lifecycle.standingStop();lifecycle.campingStop();lifecycle.handInGearStop()
    end
    if AT.RefreshWorldQuestMobs then AT.RefreshWorldQuestMobs() end
    if not lifecycle.wants() then
        if hud and (lifecycle.active or hud:IsShown() or model or next(hiddenStock) or next(stockOpacity)) then
            if lifecycle.timer then lifecycle.timerCancel(lifecycle.timer) end
            lifecycle.timer=nil;refreshPending,initialPaintPending=nil,nil
            if AT.SetRankQuestItemTargets then AT.SetRankQuestItemTargets() end
            hud.search:ClearFocus()
            popupOpen,toolbarOpen,shareOpen=false,false,false
            stopSharing()
            if Share.window then Share.window:Hide() end
            selectedDungeon,selectedDungeonOwner,model,logCache,questBagActions,bagQuestItems,pendingItemData=nil,nil,nil,nil,nil,nil,nil
            hud:Hide()
            observedObjectives,highlights,partyRetained,partyTurnedIn={},{},{},{}
            stopQuestHover()
            AT.SyncBlizzardQuestHUD()
        end
        lifecycle.sync()
        return
    end
    if not hud then if AT.InitQuestHUD then AT.InitQuestHUD() end;return end
    lifecycle.sync()
    if initialPaintPending then pushRefresh();return end
    if call(AT.IsRankQuestItemLayoutLocked) then return end
    local metadataScope=lifecycle.metadataScope()
    if lifecycle.metadataPrunePending then lifecycle.metadataPrunePending=nil;lifecycle.pruneItemDataReceipts(nil,true) end
    local metadataWakes
    if metadataScope and next(metadataScope.wakes) then
        metadataWakes=metadataScope.wakes;metadataScope.wakes={}
        for item in pairs(metadataWakes) do metadataScope.ids[item]=nil end
    end
    local wasShown=hud:IsShown()
    local pos,name,rawMap=playerZone(true)
    local _,dungeon,insideDungeon=playerDungeon(rawMap)
    local instanceKey=insideDungeon and (dungeon or true)
    if pos~=currentZone or instanceKey~=currentDungeon then
        currentZone,currentDungeon=pos,instanceKey
        if viewedZone~=ALL_ZONES and viewedZone~=CLASS_QUESTS and viewedZone~=lifecycle.completedScope then viewedZone=nil end
        if selectedDungeon~=ALL_DUNGEONS then selectedDungeon,selectedDungeonOwner=nil,nil end
        popupOpen=false
        hud.zoneMenuScroll:SetVerticalScroll(0)
        hud.scroll:SetVerticalScroll(0)
    end
    local perf=AT.PerfBegin and AT.PerfBegin()
    local zoneLog
    local chart=not selectedDungeon and not instanceKey and pos
    local introChart=(chart==1422 or chart==1447) and rawMap==chart and chart or nil
    local capture=not AT.db.questHUDCollapsed and (chart==1422 or chart==1440 or chart==1423 or introChart)
    model,zoneLog=build(pos,name,rawMap,capture,
        not (selectedDungeon or viewedZone or instanceKey) and pos~=nil and rawMap==pos,nil,true)
    if zoneLog then zoneLog.introChart=introChart end
    model.zoneProgressLog=zoneLog
    if hover and tooltipTicker and call(AT.IsQuestPartyProgressActive)~=true then stopQuestHover() end
    refreshHighlights(true)
    hud.body:SetShown(not AT.db.questHUDCollapsed)
    hud.tab:SetShown(AT.db.questHUDCollapsed)
    if AT.db.questHUDCollapsed then
        call(AT.CloseGrayQuestAbandon)
        hud.search:ClearFocus()
        applyTypography(hud.tab.label,themes[AT.db.questHUDTheme] or themes[2],10,"GameFontHighlightSmall")
    end
    if not AT.db.questHUDCollapsed then arrange(zoneLog) else
        if AT.SetRankQuestItemTargets then AT.SetRankQuestItemTargets() end
        popupOpen,toolbarOpen,shareOpen=false,false,false;stopQuestHover()
    end
    if not wasShown then
        hud:Show()
        if AT.SyncRankQuestItemButtons then AT.SyncRankQuestItemButtons() end
    end
    AT.SyncBlizzardQuestHUD()
    if metadataWakes and lifecycle.metadataInterest==metadataScope
        and not AT.db.questHUDCollapsed then
        -- Positive cached metadata and no remaining cold read retires
        -- its completed item request. Do not remove shared or opaque
        -- pending work simply because a quest was outside this view.
        for item in pairs(metadataWakes) do
            if not metadataScope.ids[item] and rankQuestItemDataReady(item) then lifecycle.removeItemDataReceipt(item) end
        end
    end
    if perf then AT.PerfEnd("Nexus Quest redraw",perf) end
    -- A synchronous refresh (notably a party progress publication) can
    -- finish the very paint already due on this frame. Leave early, locked,
    -- reentrant, or newly dirtied work on the original recovery timer.
    if verify and refreshPending==verify and verify.revision==revision and not verify.verifyShare
        and started and verify.at and started>=verify.at+.12 and started<verify.at+.5
        and ordinary(GetTime) and rawequal(verify.clock,GetTime)
        and ordinary(AT.char) and ordinary(AT.db) and rawequal(verify.owner,AT.char) and rawequal(verify.profile,AT.db) then
        local timer=lifecycle.timer
        refreshPending,lifecycle.timer=nil,nil
        lifecycle.timerCancel(timer)
    end
end

function AT.SearchRankQuestItem(qid,itemLabel)
    if call(AT.IsRankQuestItemLayoutLocked) then return false end
    if not (hud and AT.db and AT.db.enabled~=false and AT.db.questHUDEnabled) then return false end
    local targets,count,only={},0,nil
    local list=id(qid) and {[qid]=true} or qid
    if not is(list,"table") then return false end
    for quest in pairs(list) do
        if id(quest) then targets[quest]=true;count=count+1;only=quest end
    end
    if count==0 then return false end
    local title
    if count==1 then
        local row=model and model.rows[only]
        title=call(Q and Q.GetTitleForQuestID,only)
        if not is(title,"string") or title=="" then title=row and row.title or ("Quest #"..only) end
    else
        title=is(itemLabel,"string") and itemLabel~="" and itemLabel or "Linked quests"
    end
    local search=hud.search
    AT.db.questHUDCollapsed=false
    if viewedZone==CLASS_QUESTS or viewedZone==lifecycle.completedScope then viewedZone=nil end -- a deliberate bag-item lookup opens the global results
    itemSearchQuestID,settingItemSearch,itemSearchCollapsed=targets,true,{}
    search:SetText(title)
    settingItemSearch=nil
    search:ClearFocus()
    searchOpen=true
    popupOpen=false
    hud.scroll:SetVerticalScroll(0)
    AT.RefreshQuestHUD()
    return true
end

local function dismissEmptySearch(search)
    if not searchOpen or (search:GetText() or "")~="" then return end
    searchOpen=false
    arrange()
end

-- A deliberate picker choice leaves the ordinary global text search.
-- Never interrupt an item-linked search or a locked item layout.
function lifecycle.leaveGlobalTextSearch()
    if itemSearchQuestID or #searchWords==0 or call(AT.IsRankQuestItemLayoutLocked) then return end
    local search=hud.search
    searchWords,searchOpen={},false
    lifecycle.pickerClearsSearch=true
    search:SetText("")
    search:ClearFocus()
    lifecycle.pickerClearsSearch=nil
end

local function containsMouse(parent,target)
    for _=1,32 do
        if not ordinary(target) then break end
        if target==parent then return true end
        if type(target)~="table" and type(target)~="userdata" then break end
        local nextParent=call(target.GetParent,target)
        if nextParent==target then break end
        target=nextParent
    end
    return false
end

local function pointerOver(frame)
    return call(frame.IsVisible,frame)~=false and call(frame.IsMouseOver,frame)==true
end

local function releaseOnOutsideClick()
    if not hud or not (toolbarOpen or searchOpen) then return end
    local foci=call(GetMouseFoci)
    local target=field(foci,1)
    if not target then
        if containsMouse(hud,foci) then target=foci
        else target=call(GetMouseFocus) end
    end
    -- GLOBAL_MOUSE_DOWN can arrive with no button focus yet, before the
    -- button's own mouse-up click. Use the displayed HUD hit area as well.
    local inside=containsMouse(hud,target) or pointerOver(hud.body)
        or (hud.zoneMenu:IsShown() and pointerOver(hud.zoneMenu))
        or (hud.shareMenu:IsShown() and pointerOver(hud.shareMenu))
    if toolbarOpen and not inside then
        toolbarOpen,popupOpen,shareOpen=false,false,false
        arrange()
    elseif popupOpen and not (containsMouse(hud.zoneMenu,target) or pointerOver(hud.zoneMenu)
        or containsMouse(hud.zoneButton,target) or pointerOver(hud.zoneButton)) then
        popupOpen=false
        arrange()
    end
    if shareOpen and not (containsMouse(hud.shareMenu,target) or pointerOver(hud.shareMenu)
        or containsMouse(hud.shareButton,target) or pointerOver(hud.shareButton)) then
        shareOpen=false;arrange()
    end
    local search=hud.search
    if searchOpen and not (containsMouse(search,target) or pointerOver(search)) then
        if call(search.HasFocus,search)==true then search:ClearFocus() end
        dismissEmptySearch(search)
    end
end

lifecycle.poll=function()
            if not lifecycle.wants() or AT.db.questHUDCollapsed then return end
            lifecycle.sync()
            if initialPaintPending or refreshPending and lifecycle.timerExpired(refreshPending) then pushRefresh() end
            if lifecycle.clockRows and lifecycle.repeaterStale(lifecycle.clockTicker) then lifecycle.clockViewport() end
            if hover then lifecycle.refreshHoverTicker(true) end
            if not model then return end
            -- Recheck the ordinary header ownership if a protected parent
            -- could not accept a post-layout observer. No new timer.
            AT.SyncBlizzardQuestHUD()
            Share.refresh()
            local _,dungeon,insideDungeon=playerDungeon(nil,true)
            if playerZone(true)~=currentZone or (insideDungeon and (dungeon or true))~=currentDungeon
                or pollPartyChanges() then AT.RefreshQuestHUD()
            elseif lifecycle.refreshPriorityRoster() then return
            elseif not AT.db.questHUDCollapsed then
                local changed=refreshHighlights(false)
                local activeID,source=call(AT.GetQuestNavigationID)
                if changed or renderedNavigationID~=activeID or visibleAutoTurnIn~=lifecycle.localAutomaticTurnIn(activeID,source) then arrange() end
            end
    end

-- Offer only the visible tracker footprint in UIParent units. Travel UI
-- never attaches to the tracker or receives a reference to its children.
function AT.GetQuestHUDTravelBounds()
    if not hud or not lifecycle.wants() or not UIParent then return end
    local function permits(fn,wanted)
        if not is(fn,"function") then return false end
        local value=call(fn,hud)
        return is(value,"boolean") and value==wanted
    end
    if hud.IsForbidden and not permits(hud.IsForbidden,false) then return end
    if hud.CanBeAccessedInContext and not permits(hud.CanBeAccessedInContext,true) then return end
    if not permits(hud.IsProtected,false) or not permits(hud.IsVisible,true) then return end
    local scale,root=call(hud.GetEffectiveScale,hud),call(UIParent.GetEffectiveScale,UIParent)
    local x,y,w=call(hud.GetRight,hud),call(hud.GetTop,hud),call(hud.GetWidth,hud)
    if not (is(x,"number") and is(y,"number") and is(w,"number") and w>0
        and is(scale,"number") and is(root,"number") and scale>0 and root>0) then return end
    local ratio=scale/root
    return (x-w*.5)*ratio,y*ratio,w*ratio
end

function AT.InitQuestHUD()
    if hud or not lifecycle.wants() or not CreateFrame or not UIParent then return end
    AT.NormalizeQuestHUDTheme(AT.db)
    hud=CreateFrame("Frame",nil,UIParent)
    hud:SetSize(math.max(358,math.min(630,AT.db.questHUDWidth)),math.max(275,math.min(700,AT.db.questHUDHeight)))
    hud:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",AT.db.questHUDX,AT.db.questHUDY)
    hud:SetFrameStrata("MEDIUM")
    if AT.InitRankQuestItems then AT.InitRankQuestItems() end
    hud:SetMovable(true);hud:SetResizable(true);hud:SetClampedToScreen(true)
    if hud.SetResizeBounds then hud:SetResizeBounds(358,275,630,700) end
    hud:Hide()
    local body=CreateFrame("Frame",nil,hud);body:SetAllPoints(hud);hud.body=body
    hud.back=box(body);hud.back:SetAllPoints(body)
    hud.mapBorder=box(body,"BORDER");hud.mapBorder:SetAllPoints(body)
    hud.mapTrim=box(body,"ARTWORK");hud.mapTrim:SetPoint("TOP",body,"TOP",0,3)
    hud.rule=box(body,"ARTWORK");hud.rule:SetPoint("TOPLEFT");hud.rule:SetPoint("TOPRIGHT");hud.rule:SetHeight(2)
    local header=CreateFrame("Frame",nil,body)
    hud.header=header
    header:SetPoint("TOPLEFT",body,"TOPLEFT",0,0)
    header:SetSize(hud:GetWidth(),34);header:EnableMouse(true);header:RegisterForDrag("LeftButton")
    local armed,dragged,moving
    local function hideHeaderTip(self)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end
    header:SetScript("OnEnter",function(self)
        if toolbarOpen or not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_CURSOR")
        GameTooltip:SetText("Click to show Settings")
        GameTooltip:Show()
    end)
    header:SetScript("OnLeave",hideHeaderTip)
    header:SetScript("OnHide",hideHeaderTip)
    header:SetScript("OnMouseDown",function(_,mouseButton)
        armed=mouseButton=="LeftButton"
        dragged=false
    end)
    header:SetScript("OnMouseUp",function(_,mouseButton)
        if mouseButton~="LeftButton" then return end
        local clicked=armed and not dragged
        armed=false
        if not clicked or not pointerOver(header) then return end
        toolbarOpen=not toolbarOpen
        if toolbarOpen then hideHeaderTip(header) end
        if not toolbarOpen then popupOpen,shareOpen=false,false end
        arrange()
    end)
    header:SetScript("OnDragStart",function()
        hideHeaderTip(header)
        dragged=true
        if AT.db.rankQuestLocked or call(AT.IsRankQuestItemLayoutLocked) then return end
        if AT.SuspendRankQuestItems then AT.SuspendRankQuestItems(true) end
        moving=true
        hud:StartMoving()
    end)
    header:SetScript("OnDragStop",function()
        if not moving then return end
        moving=false
        hud:StopMovingOrSizing()
        if AT.SuspendRankQuestItems then AT.SuspendRankQuestItems(false) end
        local left,top=hud:GetRight(),hud:GetTop()
        if is(left,"number") and is(top,"number") then
            AT.db.questHUDX=left-UIParent:GetWidth(); AT.db.questHUDY=top-UIParent:GetHeight()
        end
    end)
    hud.eyebrow=text(header,"GameFontHighlightSmall");hud.eyebrow:SetPoint("TOPLEFT",13,-10);hud.eyebrow:SetText("Nexus Quest")
    local search=CreateFrame("EditBox",nil,body)
    search:SetHeight(28)
    search:SetPoint("TOPLEFT",body,"TOPLEFT",13,-82)
    search:SetPoint("TOPRIGHT",body,"TOPRIGHT",-13,-82)
    search:SetAutoFocus(false);search:SetMaxLetters(128)
    search:SetFontObject(GameFontNormalLarge);search:SetTextInsets(8,37,0,0)
    if search.SetFrameLevel and header.GetFrameLevel then search:SetFrameLevel(header:GetFrameLevel()+2) end
    hud.search=search
    hud.searchBack=box(search,"BACKGROUND");hud.searchBack:SetAllPoints(search)
    hud.searchHint=text(search,"GameFontNormalLarge");hud.searchHint:SetPoint("LEFT",8,0)
    hud.searchHint:SetText("Search all quests")
    local openSearch=button(body,"",0,0,30,28,function(self)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        searchOpen=true
        popupOpen=false
        arrange()
        search:SetFocus()
    end)
    openSearch:ClearAllPoints();openSearch:SetPoint("TOPRIGHT",body,"TOPRIGHT",-13,-57)
    local glass=openSearch:CreateTexture(nil,"ARTWORK")
    glass:SetSize(17,17);glass:SetPoint("CENTER")
    if not applyAtlas(glass,"common-search-magnifyingglass",false) then
        glass:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
    end
    openSearch.icon=glass
    openSearch:SetScript("OnEnter",function(self)
        self.fill:SetAlpha(.72)
        if GameTooltip then GameTooltip:SetOwner(self,"ANCHOR_BOTTOM");GameTooltip:SetText("Search all quests");GameTooltip:Show() end
    end)
    openSearch:SetScript("OnLeave",function(self)
        self.fill:SetAlpha(1)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    local function hideAutoTip(self)
        self.fill:SetAlpha(1)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end
    local resumeAuto=button(body,"",0,0,26,28,function(self)
        hideAutoTip(self)
        if call(AT.ResumeNearestQuestTracking) then
            if viewedZone==lifecycle.completedScope then browse(nil) end
            pushRefresh()
        end
    end)
    resumeAuto:ClearAllPoints()
    resumeAuto:SetPoint("RIGHT",openSearch,"LEFT",-4,0)
    local arrow=resumeAuto:CreateTexture(nil,"ARTWORK")
    arrow:SetSize(18,18);arrow:SetPoint("CENTER")
    arrow:SetTexture("Interface\\AddOns\\NQT\\ResumeAuto.tga")
    resumeAuto.icon=arrow
    resumeAuto:SetScript("OnEnter",function(self)
        self.fill:SetAlpha(.72)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
        GameTooltip:SetText("Resume automatic tracking")
        GameTooltip:AddLine("Focuses the closest eligible quest. Map pins stay active; quest order pauses until edited.",.78,.89,.90,true)
        GameTooltip:Show()
    end)
    resumeAuto:SetScript("OnLeave",hideAutoTip)
    resumeAuto:SetScript("OnHide",hideAutoTip)
    hud.resumeAuto=resumeAuto
    local clearSearch=button(search,"X",0,0,25,23,function() search:SetText("") end)
    clearSearch:ClearAllPoints();clearSearch:SetPoint("RIGHT",search,"RIGHT",-3,0)
    for _,control in ipairs({openSearch,resumeAuto,clearSearch}) do
        control:RegisterForClicks("LeftButtonUp")
        if control.SetFrameLevel and search.GetFrameLevel then control:SetFrameLevel(search:GetFrameLevel()+1) end
    end
    hud.searchToggle,hud.searchClear=openSearch,clearSearch
    search:Hide();clearSearch:Hide()
    search:SetScript("OnTextChanged",function(self)
        if lifecycle.pickerClearsSearch then return end
        if not settingItemSearch then itemSearchQuestID=nil end
        searchWords={}
        local query=self:GetText() or ""
        searchOpen=query~=""
        if not searchOpen then self:ClearFocus() end
        for token in lowerSearch(query):gmatch("%S+") do searchWords[#searchWords+1]=token end
        popupOpen=false
        if hud.scroll and not call(AT.IsRankQuestItemLayoutLocked) then hud.scroll:SetVerticalScroll(0);arrange() end
    end)
    search:SetScript("OnEditFocusLost",dismissEmptySearch)
    search:SetScript("OnEscapePressed",function(self)
        self:SetText("");self:ClearFocus();dismissEmptySearch(self)
    end)
    search:SetScript("OnEnterPressed",function(self) self:ClearFocus();dismissEmptySearch(self) end)
    hud.zoneName=text(header,"GameFontNormalLarge");hud.zoneName:SetPoint("TOPLEFT",13,-58)
    hud.zoneName:SetWordWrap(false)
    hud.count=text(body,"GameFontDisableSmall");hud.count:SetPoint("TOPRIGHT",-13,-82)
    hud.count:SetJustifyH("RIGHT");hud.count:SetWordWrap(false)
    hud.zoneProgress=text(body,"GameFontDisableSmall");hud.zoneProgress:SetPoint("TOPLEFT",13,-82)
    hud.zoneProgress:SetJustifyH("LEFT");hud.zoneProgress:SetWordWrap(false)
    local function toggle()
        if call(AT.IsRankQuestItemLayoutLocked) then return end
        AT.db.questHUDCollapsed=not AT.db.questHUDCollapsed
        AT.RefreshQuestHUD()
    end
    local collapse=button(body,"−",0,0,24,20,toggle)
    collapse:ClearAllPoints();collapse:SetPoint("TOPRIGHT",-10,-12)
    hud.collapse=collapse
    local palette=button(body,"Map",0,0,68,20,function()
        local t=AT.db.questHUDTheme or 2
        AT.db.questHUDTheme=t%#themes+1
        popupOpen=false
        arrange()
    end)
    palette:ClearAllPoints();palette:SetPoint("RIGHT",collapse,"LEFT",-4,0)
    hud.palette=palette
    local partyToggle=button(body,"",0,0,23,20,function()
        if AT.db.questPartyProgress==false then return end
        inlineParty=not inlineParty
        arrange()
    end)
    partyToggle:ClearAllPoints();partyToggle:SetPoint("RIGHT",palette,"LEFT",-4,0)
    partyToggle:RegisterForClicks("LeftButtonUp")
    -- The transparent title drag frame overlaps the toggle at narrow widths.
    if partyToggle.SetFrameLevel and header.GetFrameLevel then partyToggle:SetFrameLevel(header:GetFrameLevel()+2) end
    local icon=partyToggle:CreateTexture(nil,"ARTWORK")
    icon:SetSize(16,16);icon:SetPoint("CENTER")
    icon:SetTexture("Interface\\AddOns\\NQT\\PartyPerson.tga")
    partyToggle.icon=icon
    partyToggle:SetScript("OnEnter",function(self)
        self.fill:SetAlpha(.78)
        local tip=GameTooltip
        if not tip then return end
        tip:SetOwner(self,"ANCHOR_BOTTOM")
        tip:SetText(inlineParty and "Hide party counts" or "Show party counts")
        tip:AddLine("Toggles compact counts on quest rows. Hover a quest for details.",.78,.89,.90,true)
        tip:Show()
    end)
    partyToggle:SetScript("OnLeave",function(self)
        self.fill:SetAlpha(1)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    hud.partyToggle=partyToggle
    local function changeFont(delta)
        AT.db.questHUDFontOffset=math.max(-2,math.min(5,fontOffset()+delta))
        arrange()
    end
    local less=button(body,"-",0,0,22,20,function() changeFont(-1) end)

    local more=button(body,"+",0,0,22,20,function() changeFont(1) end)

    hud.smaller,hud.larger=less,more
    local zoneButton=button(body,"Zones",0,0,78,zoneMenuLayout.buttonHeight,function()
        popupOpen=not popupOpen
        shareOpen=false
        if popupOpen then
            if logCache and not logCache.full then logDirty=true end
            hud.zoneMenuScroll:SetVerticalScroll(0)
            AT.RefreshQuestHUD()
        else arrange() end
    end)
    zoneButton:ClearAllPoints();zoneButton:SetPoint("TOPRIGHT",body,"TOPRIGHT",-13,-zoneMenuLayout.buttonFromTop)
    zoneButton.label:ClearAllPoints();zoneButton.label:SetPoint("CENTER",-6,0)
    local chevron=text(zoneButton,"GameFontHighlightSmall")
    chevron:SetPoint("RIGHT",-7,0);chevron:SetText("▾")
    hud.zoneButton=zoneButton
    local guideButton=button(body,"",0,0,22,20,function()
        if popupOpen or shareOpen then popupOpen,shareOpen=false,false;arrange() end
        call(AT.ToggleLevelGuide)
    end)
    guideButton:ClearAllPoints();guideButton:SetPoint("RIGHT",zoneButton,"LEFT",-5,0)
    local guideIcon=guideButton:CreateTexture(nil,"ARTWORK")
    guideIcon:SetSize(15,15);guideIcon:SetPoint("CENTER")
    guideIcon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
    guideIcon:SetTexCoord(.07,.93,.07,.93)
    guideButton:SetScript("OnEnter",function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_TOP")
        GameTooltip:SetText("Level Guide")
        GameTooltip:AddLine("Questing recommendations, zone levels and dungeons.",.83,.87,.86,true)
        GameTooltip:Show()
    end)
    guideButton:SetScript("OnLeave",function(self)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    hud.guideButton=guideButton
    local shareButton=button(body,"",0,0,22,20,function()
        if not toolbarOpen then return end
        shareOpen=not shareOpen
        popupOpen=false
        arrange()
    end)
    shareButton:ClearAllPoints();shareButton:SetPoint("RIGHT",guideButton,"LEFT",-4,0)
    local shareIcon=shareButton:CreateTexture(nil,"ARTWORK")
    shareIcon:SetSize(17,17);shareIcon:SetPoint("CENTER")
    shareIcon:SetTexture("Interface\\AddOns\\NQT\\ShareArrow.tga")
    shareButton:SetScript("OnEnter",function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_TOP");GameTooltip:SetText("Share Quests")
        GameTooltip:AddLine("Offer quests to your current party.",.82,.89,.83,true);GameTooltip:Show()
    end)
    shareButton:SetScript("OnLeave",function(self)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    hud.shareButton=shareButton
    local abandonButton=button(body,"",0,0,22,20,function()
        if popupOpen or shareOpen then popupOpen,shareOpen=false,false;arrange() end
        call(AT.ToggleGrayQuestAbandon)
    end)
    abandonButton:ClearAllPoints();abandonButton:SetPoint("RIGHT",shareButton,"LEFT",-4,0)
    local abandonIcon=abandonButton:CreateTexture(nil,"ARTWORK")
    abandonIcon:SetSize(16,16);abandonIcon:SetPoint("CENTER");abandonIcon:SetTexCoord(.07,.93,.07,.93)
    abandonIcon:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
    abandonButton:SetScript("OnEnter",function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_TOP");GameTooltip:SetText("Abandon Quests")
        GameTooltip:AddLine("Review gray quests and abandon them individually or all at once.",.82,.89,.83,true)
        GameTooltip:Show()
    end)
    abandonButton:SetScript("OnLeave",function(self)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    hud.abandonButton=abandonButton
    local shareMenu=CreateFrame("Frame",nil,body)
    shareMenu:SetSize(192,99);shareMenu:SetPoint("TOPRIGHT",shareButton,"BOTTOMRIGHT",0,-3)
    shareMenu:SetClampedToScreen(true);shareMenu:EnableMouse(true);shareMenu:SetFrameStrata("HIGH")
    if shareMenu.SetFrameLevel and body.GetFrameLevel then shareMenu:SetFrameLevel(body:GetFrameLevel()+14) end
    local shareBack=box(shareMenu);shareBack:SetAllPoints(shareMenu);color(shareBack,.033,.043,.048,.98)
    hud.shareMenu=shareMenu
    local function shareChoice(title,y,action)
        local choice=button(shareMenu,title,5,y,182,20,function()
            if not shareOpen then return end
            shareOpen=false;arrange()
            action()
        end)
        choice:RegisterForClicks("LeftButtonUp")
        choice.label:ClearAllPoints();choice.label:SetPoint("LEFT",9,0)
        return choice
    end
    shareChoice("Share All Quests",-5,function() shareQuests("all") end)
    shareChoice("Share Zone Quests",-28,function() shareQuests("zone") end)
    shareChoice("Share All Dungeon Quests",-51,function() shareQuests("dungeons") end)
    shareChoice("Share Verify",-74,Share.open)
    hud.cancelShares=shareChoice("Stop Sharing",-97,function() stopSharing("Sharing cancelled") end)
    shareMenu:Hide()
    more:ClearAllPoints();more:SetPoint("RIGHT",abandonButton,"LEFT",-4,0)
    less:ClearAllPoints();less:SetPoint("RIGHT",more,"LEFT",-4,0)
    for _,control in ipairs({collapse,palette,partyToggle,less,more,abandonButton,shareButton,guideButton,zoneButton}) do
        control:RegisterForClicks("LeftButtonUp")
        if control.SetFrameLevel and header.GetFrameLevel then control:SetFrameLevel(header:GetFrameLevel()+2) end
    end
    local menu=CreateFrame("Frame",nil,body)
    menu:SetSize(226,120);menu:SetPoint("TOPRIGHT",zoneButton,"BOTTOMRIGHT",0,-zoneMenuLayout.gap)
    menu:EnableMouse(true)
    menu:SetClampedToScreen(true)
    menu:SetFrameStrata("HIGH")
    if menu.SetFrameLevel and body.GetFrameLevel then menu:SetFrameLevel(body:GetFrameLevel()+13) end
    local menuBack=box(menu);menuBack:SetAllPoints(menu);color(menuBack,.033,.043,.048,.98)
    local menuScroll=wheelFrame(menu,48)
    local menuContent=CreateFrame("Frame",nil,menuScroll)
    menuContent:SetSize(214,2);menuScroll:SetScrollChild(menuContent)
    hud.zoneMenu,hud.zoneMenuScroll,hud.zoneMenuContent,hud.zoneRows=menu,menuScroll,menuContent,{}
    hud.selectDungeon=function(key)
        viewedZone,selectedDungeon,popupOpen=nil,key,false
        selectedDungeonOwner=type(key)=="string" and AT.char or nil
        if key~=ALL_DUNGEONS then lifecycle.leaveGlobalTextSearch() end
        if not call(AT.IsRankQuestItemLayoutLocked) then hud.scroll:SetVerticalScroll(0) end
        arrange()
    end
    hud.scopeRows={}
    local function scope(i,title,callback)
        local row=button(menu,title,6,-6,214,23,callback)
        row.label:ClearAllPoints();row.label:SetPoint("LEFT",9,0);row.label:SetWordWrap(false)
        row:Hide()
        hud.scopeRows[i]=row
    end
    scope(1,"Current Zone",function()
        if not popupOpen then return end
        lifecycle.leaveGlobalTextSearch()
        browse(nil)
    end)
    scope(2,"All Zones",function() if popupOpen then browse(ALL_ZONES) end end)
    scope(3,"All Dungeons",function() if popupOpen then hud.selectDungeon(ALL_DUNGEONS) end end)
    scope(4,"Class Quests",function()
        if not popupOpen then return end
        lifecycle.leaveGlobalTextSearch()
        browse(CLASS_QUESTS)
    end)
    scope(5,"Completed",function()
        if not popupOpen or call(AT.IsRankQuestItemLayoutLocked) then return end
        itemSearchQuestID,itemSearchCollapsed=nil,nil
        lifecycle.leaveGlobalTextSearch()
        browse(lifecycle.completedScope)
    end)
    hud.zonesHeading=text(menuContent,"GameFontNormalSmall");hud.zonesHeading:SetText("ZONES")
    hud.dungeonsHeading=text(menuContent,"GameFontNormalSmall");hud.dungeonsHeading:SetText("DUNGEONS")
    hud.noZones=text(menuContent,"GameFontDisableSmall");hud.noZones:SetText("No other zones")
    hud.noDungeons=text(menuContent,"GameFontDisableSmall");hud.noDungeons:SetText("No dungeon quests")
    menu:Hide()
    hud.tab=button(hud,"Nexus Quest  +",0,0,116,24,toggle)
    hud.tab:ClearAllPoints();hud.tab:SetPoint("TOPRIGHT",hud,"TOPRIGHT",0,0)
    hud.scroll=wheelFrame(body,66,true)
    hud.scroll:SetScript("OnVerticalScroll",lifecycle.clockViewport)
    hud:SetScript("OnShow",lifecycle.clockViewport)
    hud:SetScript("OnHide",function()
        lifecycle.stopRankCombatArea();lifecycle.clockStop();lifecycle.standingStop();lifecycle.campingStop();lifecycle.handInGearStop()
    end)
    if hud.scroll.HookScript and AT.InvalidateRankQuestItems then hud.scroll:HookScript("OnVerticalScroll",AT.InvalidateRankQuestItems) end
    hud.scroll:SetPoint("TOPLEFT",body,"TOPLEFT",115,-72)
    hud.scroll:SetPoint("BOTTOMRIGHT",body,"BOTTOMRIGHT",-13,15)
    hud.content=CreateFrame("Frame",nil,hud.scroll)
    hud.content:SetSize(200,2); hud.scroll:SetScrollChild(hud.content)
    hud.rows={};hud.branches={}
    hud.empty=text(body,"GameFontHighlightSmall");hud.empty:SetWidth(205);hud.empty:SetWordWrap(true)
    hud.empty:SetPoint("TOPLEFT",body,"TOPLEFT",126,-94);hud.empty:SetText("No active quests identified for this zone.")
    local resize=button(body,"/",0,0,14,14,function() end)
    resize:ClearAllPoints();resize:SetPoint("BOTTOMRIGHT",-3,3)
    local resizing=false
    resize:SetScript("OnMouseDown",function(_,key)
        if key~="LeftButton" or AT.db.rankQuestLocked or call(AT.IsRankQuestItemLayoutLocked) then return end
        if AT.SuspendRankQuestItems then AT.SuspendRankQuestItems(true) end
        resizing=true
        hud:StartSizing("BOTTOMRIGHT")
    end)
    resize:SetScript("OnMouseUp",function(_,key)
        if key~="LeftButton" or not resizing then return end
        resizing=false
        hud:StopMovingOrSizing()
        AT.db.questHUDWidth=hud:GetWidth();AT.db.questHUDHeight=hud:GetHeight()
        if AT.SuspendRankQuestItems then AT.SuspendRankQuestItems(false) end
    end)
    hud:SetScript("OnSizeChanged",pushRefresh)
    local watcher=CreateFrame("Frame")
    lifecycle.watcher=watcher
    lifecycle.events={"PLAYER_ENTERING_WORLD","EDIT_MODE_LAYOUTS_UPDATED","QUEST_ACCEPTED","QUEST_REMOVED","QUEST_COMPLETE","QUEST_TURNED_IN","QUEST_LOG_UPDATE",
        "QUEST_ITEM_UPDATE","QUEST_FINISHED","QUEST_DETAIL","QUEST_PROGRESS","QUEST_GREETING",
        "PLAYER_MONEY","QUEST_WATCH_UPDATE","BAG_UPDATE_DELAYED","BANKFRAME_OPENED","BANKFRAME_CLOSED","PLAYERBANKSLOTS_CHANGED","GET_ITEM_INFO_RECEIVED","ITEM_DATA_LOAD_RESULT","GROUP_ROSTER_UPDATE","QUEST_DATA_LOAD_RESULT","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","SCENARIO_UPDATE","SCENARIO_CRITERIA_UPDATE","UNIT_AURA","TRACKED_ACHIEVEMENT_LIST_CHANGED","TRACKED_ACHIEVEMENT_UPDATE","PLAYER_LEVEL_UP","PLAYER_MAP_CHANGED","ZONE_CHANGED","ZONE_CHANGED_INDOORS","ZONE_CHANGED_NEW_AREA","SUPER_TRACKING_CHANGED","GLOBAL_MOUSE_DOWN","CHAT_MSG_SYSTEM","UI_ERROR_MESSAGE","UNIT_QUEST_LOG_CHANGED","PLAYER_TARGET_CHANGED","UNIT_PORTRAIT_UPDATE"}
    lifecycle.eventHandler=function(_,event,first,second)
        if event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA"
            or event=="PLAYER_MAP_CHANGED" or event=="ZONE_CHANGED_INDOORS" or event=="ZONE_CHANGED" then
            lifecycle.emptyNativeIndices=nil
            lifecycle.emptyNativeEpoch=(lifecycle.emptyNativeEpoch or 0)+1
        end
        if event=="EDIT_MODE_LAYOUTS_UPDATED" then deferStockLayoutSync();return end
        if event=="GET_ITEM_INFO_RECEIVED" or event=="ITEM_DATA_LOAD_RESULT" then
            -- Most item-cache broadcasts belong to other addons. Leave
            -- ownership, exact pending IDs and name-only resolution below.
            local interest=lifecycle.metadataInterest
            if not (pendingItemData and next(pendingItemData)) and
                (not interest or not next(interest.ids) and (event=="ITEM_DATA_LOAD_RESULT" or not next(interest.labels))) then return end
        end
        if not lifecycle.wants() then
            if event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_ENTERING_WORLD" then AT.RefreshQuestHUD() end
            return
        end
        if event=="GET_ITEM_INFO_RECEIVED" or event=="ITEM_DATA_LOAD_RESULT" then
            if not lifecycle.metadataWake(first,event=="GET_ITEM_INFO_RECEIVED") then return end
            if AT.db.questHUDCollapsed then
                -- Keep the accepted native receipt's bag invalidation so
                -- expanding the HUD rebuilds a previously cold item tile.
                -- The collapsed display itself needs no metadata redraw.
                questBagActions,bagQuestItems=nil,nil
                return
            end
        end
        if event=="SCENARIO_UPDATE" or event=="SCENARIO_CRITERIA_UPDATE" or event=="UNIT_AURA" or event=="TRACKED_ACHIEVEMENT_LIST_CHANGED" or event=="TRACKED_ACHIEVEMENT_UPDATE" then
            if event~="UNIT_AURA" or stockTrackerSecretBuild() and is(first,"string") and first=="player" then deferNativeSync() end
            return
        end
        if event=="QUEST_ITEM_UPDATE" or event=="QUEST_FINISHED" or event=="QUEST_DETAIL"
            or event=="QUEST_PROGRESS" or event=="QUEST_GREETING" then
            if hud:IsShown() and not AT.db.questHUDCollapsed
                and (lifecycle.nativeReadyRewardPainted or (event=="QUEST_ITEM_UPDATE" and readyRewardPane())) then
                pushRefresh()
            end
            return
        end
        if event=="PLAYER_MONEY" then lifecycle.feeMoneyChanged();return end
        if event=="UPDATE_FACTION" then lifecycle.standingChanged();return end
        if event=="SKILL_LINES_CHANGED" then lifecycle.campingChanged();return end
        if event=="PLAYER_EQUIPMENT_CHANGED" then lifecycle.handInGearChanged(first);return end
        if event=="BANKFRAME_OPENED" or event=="BANKFRAME_CLOSED" or event=="PLAYERBANKSLOTS_CHANGED" then
            if event~="PLAYERBANKSLOTS_CHANGED" then lifecycle.bankOpen=event=="BANKFRAME_OPENED" end
            if lifecycle.bankInterest and hud:IsShown() and not AT.db.questHUDCollapsed then pushRefresh() end
            return
        end
        if event=="PLAYER_ENTERING_WORLD" then lifecycle.bankOpen=nil end
        local zoneProof=model and model.zoneProgressLog
        if zoneProof and (event=="PLAYER_ENTERING_WORLD" or event=="QUEST_LOG_UPDATE"
            or event=="QUEST_ACCEPTED" or event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN"
            or event=="UNIT_QUEST_LOG_CHANGED" and is(first,"string") and first=="player") then
            zoneProof.invalid=true;model.zoneProgressLog=nil
        elseif zoneProof and zoneProof.introChart and (event=="PLAYER_MAP_CHANGED" or event=="ZONE_CHANGED"
            or event=="ZONE_CHANGED_INDOORS" or event=="ZONE_CHANGED_NEW_AREA") then
            zoneProof.introChart=nil
        end
        local otherModeMenu=lifecycle.otherModeMenuTip
        if otherModeMenu and (event=="GROUP_ROSTER_UPDATE" or event=="QUEST_LOG_UPDATE"
            or event=="QUEST_COMPLETE" or event=="BAG_UPDATE_DELAYED"
            or event=="UNIT_QUEST_LOG_CHANGED" and is(first,"string") and first=="player"
            or (event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN") and id(first) and first==otherModeMenu.qid) then
            lifecycle.closeOtherModeMenuTip()
        end
        local tip=objectiveMobTip
        local owner=tip and tip.exactChoiceOpenedReceipt and tip.owner
        if owner and (event=="GROUP_ROSTER_UPDATE" or (event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN")
                and id(first) and owner.questId==first) then hideObjectiveMobTip(owner) end
        if tip and tip.publishedLootReceipt and tip.owner and
            (event=="QUEST_LOG_UPDATE" or event=="BAG_UPDATE_DELAYED" or event=="QUEST_COMPLETE"
                or event=="UNIT_QUEST_LOG_CHANGED" and is(first,"string") and first=="player" or event=="GROUP_ROSTER_UPDATE"
                or (event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN") and id(first) and tip.owner.questId==first) then
            hideObjectiveMobTip(tip.owner)
        end
        if tip and (tip.combatAreaReceipt or tip.nativeSourceProof) and tip.owner and
            (event=="QUEST_LOG_UPDATE" or event=="QUEST_COMPLETE"
                or event=="UNIT_QUEST_LOG_CHANGED" and is(first,"string") and first=="player"
                or (event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN") and id(first) and tip.owner.questId==first) then
            hideObjectiveMobTip(tip.owner)
        end
        local material=lifecycle.openedReceiptOwner
        if material and (material.recentKind=="material" or material.recentKind=="creature" or material.recentKind=="object"
            or material.recentKind=="profession") and (event=="GROUP_ROSTER_UPDATE"
            or (event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN") and id(first) and material.qid==first) then
            lifecycle.closeOpenedReceipt(material)
        end
        if event=="PLAYER_TARGET_CHANGED" or event=="UNIT_PORTRAIT_UPDATE" then
            if event=="PLAYER_TARGET_CHANGED" or (ordinary(first) and first=="target") then AT.RefreshRankQuestMobPortraits() end
            return
        end
        if event=="GLOBAL_MOUSE_DOWN" then releaseOnOutsideClick();return end
        if event=="QUEST_LOG_UPDATE" or event=="PLAYER_ENTERING_WORLD" then
            lifecycle.metadataPrunePending=true
        end
        if event=="BAG_UPDATE_DELAYED" or event=="QUEST_LOG_UPDATE" or event=="QUEST_ACCEPTED" or event=="QUEST_REMOVED"
            or event=="QUEST_TURNED_IN" or event=="PLAYER_ENTERING_WORLD" then lifecycle.metadataScope(true) end
        if event=="BAG_UPDATE_DELAYED" or event=="GET_ITEM_INFO_RECEIVED" or event=="ITEM_DATA_LOAD_RESULT"
            or event=="QUEST_LOG_UPDATE" or event=="QUEST_ACCEPTED" or event=="QUEST_REMOVED"
            or event=="QUEST_TURNED_IN" or event=="PLAYER_ENTERING_WORLD" then
            questBagActions,bagQuestItems=nil,nil
        end
        if event=="CHAT_MSG_SYSTEM" or event=="UI_ERROR_MESSAGE" then
            Share.feedback(event=="CHAT_MSG_SYSTEM" and first or second);return
        end
        local changedGroup
        if event=="GROUP_ROSTER_UPDATE" then
            Share.rosterRevision=Share.rosterRevision+1
            local keys=Share.roster(true)
            table.sort(keys)
            local key=table.concat(keys,"|")
            if key~=Share.groupKey then
                changedGroup=true
                Share.groupKey=key;Share.pending={};Share.rejected={};Share.feedbackFor=nil
                stopSharing("Sharing stopped because the party changed")
            end
        elseif event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_ENTERING_WORLD" then
            Share.feedbackFor=nil;stopSharing("Sharing stopped because combat started or the instance changed")
        end
        if (event=="GROUP_ROSTER_UPDATE" or event=="UNIT_QUEST_LOG_CHANGED") and Share.window and Share.window:IsShown() then
            -- Update immediately on membership change. Otherwise fold
            -- repeats into the existing HUD refresh, never a new timer.
            local ticket,now=lifecycle.tickerTicket,lifecycle.timerClock()
            local recovering=AT.char and lifecycle.wants() and not AT.db.questHUDCollapsed
                and lifecycle.ticker and ticket and ticket.shareOwner==AT.char and ticket.shareDB==AT.db
                and now and ticket.shareAt and now>=ticket.shareAt and now-ticket.shareAt<=2.8
            if not changedGroup and recovering and refreshPending and not lifecycle.timerExpired(refreshPending) then
                refreshPending.verifyShare=true
                refreshPending.verifyOwner,refreshPending.verifyDB=AT.char,AT.db
            else
                if refreshPending then refreshPending.verifyShare=nil end
                Share.refresh()
            end
        end
        if not AT.char then return end
        -- PartyProgress owns confirmed peer log changes and has a delayed
        -- native settlement read. Avoid a premature whole-model paint for
        -- the same peer event; its owned refresh and the existing party
        -- poll still reconcile progress. Player events and Share Verify
        -- above retain their original behavior.
        if event=="UNIT_QUEST_LOG_CHANGED" and is(first,"string") and first:match("^party[1-4]$")
            and call(AT.IsNativeQuestPartyRefreshOwned)==true then return end
        if event=="QUEST_TURNED_IN" and id(first) then call(AT.InvalidateZoneQuestProgress,first,true)
        elseif event=="PLAYER_ENTERING_WORLD" then call(AT.InvalidateZoneQuestProgress) end
        if event=="QUEST_ACCEPTED" or event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN" then logDirty=true end
        if (event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN") and id(first) then
            noteRemoval(first)
            if AT.char.rankQuestMinimized then AT.char.rankQuestMinimized[first]=nil end
            if AT.InvalidateRankQuestAbandon then AT.InvalidateRankQuestAbandon(first) end
        end
        if event=="QUEST_TURNED_IN" and id(first) and partyRetained[first] then partyTurnedIn[first]=true end
        if event=="QUEST_ACCEPTED" and AT.db.questHUDEnabled then
            local qid=ordinary(first) and ordinary(second) and (second==nil and first or second)
            if id(qid) then partyTurnedIn[qid]=nil;removedQuests[qid]=nil end
            local z=playerZone()
            if id(qid) and id(z) then
                if not is(AT.char.zoneQuestOrigins,"table") then AT.char.zoneQuestOrigins={} end
                AT.char.zoneQuestOrigins[qid]=z
            end
        elseif (event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN") and id(first) and is(AT.char.zoneQuestOrigins,"table") then
            AT.char.zoneQuestOrigins[first]=nil
        end
        pushRefresh()
    end
    lifecycle.sync()
    -- Coalesce the initial layout with the login event burst instead of
    -- repeatedly repainting partially loaded data on unconditional timers.
    initialPaintPending=true
    AT.SyncBlizzardQuestHUD()
    pushRefresh()
end
