local _,AT=...
-- Planning bands and outdoor chart IDs use the shipped guide; map IDs
-- for instances use DungeonCatalog, not the similarly named UI charts.
-- Entry cues for the nine Forever instances: Blizzard article 24301455.
-- No static portal co-ordinates, party-role promises or invented entry gates.
local definitions={
    {"ragefire chasm",389,1454},{"deadmines",36,1436},{"wailing caverns",43,1413},
    {"shadowfang keep",33,1421},{"stockade",34,1453},{"blackfathom deeps",48,1440},
    {"gnomeregan",90,1426},{"razorfen kraul",47,1413},{"scarlet monastery",189,1420},
    {"razorfen downs",129,1413},{"uldaman",70,1418},{"zul'farrak",209,1446},
    {"maraudon",349,1443},{"sunken temple",109,1435},{"blackrock depths",230,1428},
    {"blackrock spire",229,1428},{"dire maul",429,1444},{"stratholme",329,1423},
    {"scholomance",289,1422},
    {"hall of thanes",3065,1426,"Below Ironforge.", "Alliance",1455},
    {"ruins of lordaeron",2999,1420,"Ruins above the Undercity.", "Horde",1458},
    {"excavation site: wetlands",2998,1437,"Between Thelgen Rock and Dun Algaz."},
    {"city of dalaran",2959,1416,"Enter through the sewers after checking attunement."},
    {"drowned city",2970,1434,"Look underwater west of Grom'gol."},
    {"krol'dok stronghold",3039,2548,"Stronghold in the Riverglades."},
    {"alcaz prison",2994,1445,"On Alcaz Island."},
    {"blackmaw hold",2974,1447,"Beyond the gate in Azshara."},
    {"shaper's terrace",3001,1449,"Northern hills of Un'Goro Crater; bring power crystals."},
}
local catalog={}
for _,r in ipairs(definitions) do catalog["dungeon:"..r[1]]=r end
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function field(v,k) if plain(v) and type(v)=="table" and plain(v[k]) then return v[k] end end
local function usable(v,t) return plain(v) and type(v)==t end
local function positive(v) return usable(v,"number") and v>0 and v<1e9 and v%1==0 end
local function number(v) return usable(v,"number") and v>=0 and v<1e9 end
local function title(v) return usable(v,"string") and #v>0 and #v<=160 and not v:find("[%c|]") end
local function xy(x,y) return number(x) and number(y) and x<=1 and y<=1 and (x~=0 or y~=0) end
local function public(v) if plain(v) then return v end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f,g,h=pcall(fn,...)
    if ok then
        return public(a),public(b),public(c),public(d),public(e),public(f),public(g),public(h)
    end
end
local function chart(id,dungeon)
    if not positive(id) then return end
    local info=safe(C_Map and C_Map.GetMapInfo,id)
    if field(info,"mapType")==(dungeon and 4 or 3) and title(field(info,"name")) then return info.name end
end
-- In these four cases the documented approach is tied to a capital
-- chart. Display the area only; it must not become a portal, floor,
-- dungeon readiness input, or preferred entry coordinate.
local capitalEntranceAreas={
    [389]={1454,1414,"Horde"}, [34]={1453,1415,"Alliance"},
    [3065]={1455,1415,"Alliance"}, [2999]={1458,1415,"Horde"},
}
local function displayCapitalEntrance(spec,place)
    local r=capitalEntranceAreas[spec[2]]
    if not (r and field(place,"map")==spec[3] and (r[1]==spec[3] or r[1]==spec[6])) then return end
    local version,build=safe(GetBuildInfo)
    build=tonumber(build)
    if version~="1.60.1" or build~=71139 and build~=71309 and build~=71346 then return end
    local info=safe(C_Map and C_Map.GetMapInfo,r[1])
    local name=field(info,"name")
    -- All four capitals are ordinary Type 3 in the signed Forever chart
    -- records, but neither another chart nor a projected point qualifies.
    if field(info,"mapID")==r[1] and field(info,"mapType")==3
        and field(info,"parentMapID")==r[2] and title(name) then
        return {mapID=r[1],name=name,territory=r[3],evidenceKind="recorded_capital_area"}
    end
end

local function nativeEntrance(map,journalID)
    local api=C_EncounterJournal
    local list=safe(api and api.GetDungeonEntrancesForMap,map)
    local best
    if not usable(list,"table") then return end
    for _,r in ipairs(list) do
        if field(r,"journalInstanceID")==journalID and positive(field(r,"areaPoiID")) then
            local v=field(r,"position")
            -- vector mixins may be tables or userdata, not secret values.
            local x,y=safe(function() return v:GetXY() end)
            if not xy(x,y) then return nil,true end
            if best and (best.poiID~=r.areaPoiID or best.x~=x or best.y~=y) then return nil,true end
            best={poiID=r.areaPoiID,x=x,y=y}
        end
    end
    return best
end

local function entrance(spec,faction)
    local entry={evidenceKind="unverified",detail=spec[4],territory=spec[5]}
    entry.territoryWarning=spec[5]~=nil and faction~=nil and faction~=spec[5] or nil
    local api=C_EncounterJournal
    local journal=safe(api and api.GetInstanceForGameMap,spec[2])
    local point,ambiguous
    for _,map in ipairs({spec[3],spec[6]}) do
        local name=chart(map)
        if name then
            if not entry.mapID then entry.mapID,entry.name,entry.evidenceKind=map,name,"entrance_area" end
            local p,unclear
            if positive(journal) then p,unclear=nativeEntrance(map,journal) end
            ambiguous=ambiguous or unclear
            if p then
                -- A second coordinate on the city/zone may be the same
                -- portal projected differently; don't guess the conversion.
                if point then return entry end
                p.mapID,p.name,p.journalInstanceID=map,name,journal;point=p
            end
        end
    end
    if point and not ambiguous then
        entry.mapID,entry.name,entry.evidenceKind=point.mapID,point.name,"native_entrance_point"
        entry.x,entry.y,entry.poiID,entry.journalInstanceID=point.x,point.y,point.poiID,point.journalInstanceID
    end
    return entry
end

local function group()
    local count=safe(GetNumGroupMembers)
    if safe(IsInRaid)==true then return "raid" end
    if not number(count) then return "unknown" end
    if count==5 and safe(IsInRaid)==false then return "formed" end
    if count==0 or count==1 then return "solo" end
    if count<5 then return "partial" end
    return "unknown"
end
local function matchingPlace(place)
    if field(place,"kind")~="dungeon" then return end
    local id=field(place,"id")
    if not title(id) then return end
    return catalog[id]
end
local function sameQuest(q,place)
    local name=field(place,"name")
    if not title(name) then return false end
    local identities=safe(AT.ForeverDungeonsForQuest,q.id)
    if usable(identities,"table") then
        for _,d in ipairs(identities) do if d==name then return true end end
        return false
    end
    -- Exact rendered dungeon membership is still admissible for quest
    -- offers unknown to the shipped table only if the client gave it a
    -- dungeon tag, and the title was not explicitly classified outdoors.
    if safe(AT.IsForeverOutdoorQuest,q.id)==true then return false end
    local tag=safe(C_QuestLog and C_QuestLog.GetQuestTagInfo,q.id)
    return field(tag,"tagID")==81
end

-- One exact log identity. Native visible indexed rows can precede the
-- enumerated census; a mismatched index must not impersonate this quest.
function AT.GetDungeonGuideNativeLogEvidence(id,inspectIndex)
    if not positive(id) then return end
    local Q=C_QuestLog
    local held=safe(Q and Q.IsOnQuest,id)
    if inspectIndex then
        local i=safe(Q and Q.GetLogIndexForQuestID,id)
        local row=positive(i) and i<=512 and safe(Q and Q.GetInfo,i)
        if field(row,"questID")==id and plain(row.isHeader) and row.isHeader~=true and plain(row.isHidden) then
            if row.isHidden==true then return "hidden" end
            held=true
            local ready=safe(Q and Q.ReadyForTurnIn,id)
            local marker=field(row,"isComplete")
            return held,ready==true or ready==1 or marker==true or marker==1,row,ready
        end
    end
    if held==true then
        local ready=safe(Q and Q.ReadyForTurnIn,id)
        if ready==true or ready==1 then return true,true end
        if ready==false or ready==0 then return true,false end
        return true
    end
    return held
end
-- A positive indexed isComplete bit can lag behind the native quest
-- state. A visible, exact held quest is required before checking counters.
local function exactDungeonObjectiveRecord(id,dungeon,collection)
    local Q=C_QuestLog
    local locale=safe(GetLocale)
    local version,build=safe(GetBuildInfo)
    build=tonumber(build)
    if not positive(id) or not title(dungeon) or (locale~="enUS" and locale~="enGB")
        or version~="1.60.1" or not (build==71139 or build==71309 or build==71346) then return end
    local membership=safe(AT.ForeverDungeonsForQuest,id)
    local record=field(AT.ForeverLevelGuideQuests,id)
    local objectives=field(record,10)
    if not (usable(membership,"table") and #membership==1 and field(membership,1)==dungeon
        and field(record,4)==81 and usable(objectives,"table") and #objectives>=1 and #objectives<=6
        and positive(field(record,2)) and title(field(record,9))) then return end
    local singleton=collection and #objectives==1
    if singleton then
        -- Only a signed ordinary stack can contradict a stale Ready bit.
        -- A one-off key or scripted object is not this collection case.
        local item=field(objectives,1)
        local need=field(item,3)
        local faction=safe(UnitFactionGroup,"player")
        local side=faction=="Alliance" and 1 or faction=="Horde" and 2
        local race=safe(AT.ReadLevelGuideRaceIdentity)
        if field(item,1)~=2 or not (positive(need) and need>=2 and side and positive(race)
            and safe(AT.QuestCatalogRaceAllows,field(record,5),race,side)==true) then return end
    end
    if collection then
        local hasItem=false
        for i=1,#objectives do
            local kind=field(field(objectives,i),1)
            if kind~=1 and kind~=2 then return end
            hasItem=hasItem or kind==2
        end
        if not hasItem then return end
    end
    local index=safe(Q and Q.GetLogIndexForQuestID,id)
    local row=positive(index) and index<=512 and safe(Q and Q.GetInfo,index)
    if field(row,"questID")~=id or field(row,"isHeader")~=false or field(row,"isHidden")~=false
        or field(row,"isTask")~=false or field(row,"title")~=record[9] or field(row,"level")~=record[2]
        or safe(Q and Q.GetQuestDifficultyLevel,id)~=record[2] or safe(Q and Q.IsOnQuest,id)~=true
        or safe(Q and Q.IsQuestFlaggedCompleted,id)~=false or safe(Q and Q.IsRepeatableQuest,id)~=false
        or safe(Q and Q.IsFailed,id)~=false or safe(Q and Q.IsQuestDisabledForSession,id)~=false then return end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    if ready~=false and not (collection and not singleton and ready==0) then return end
    if singleton and (safe(Q and Q.IsQuestReplayable,id)~=false
        or field(field(AT.char,"levelGuideTurnIns"),id)) then return end
    return objectives
end

-- Keep the original exact combat-only path and its supported evidence.
function AT.HasVerifiedDungeonCombatRemaining(id,dungeon)
    local objectives=exactDungeonObjectiveRecord(id,dungeon)
    if not objectives then return end
    local Q=C_QuestLog
    local live=safe(Q and Q.GetQuestObjectives,id)
    if not (usable(live,"table") and #live==#objectives) then return end
    local names=field(AT.QuestMobData,"creatures")
    local checked,remaining={},false
    for i,t in ipairs(objectives) do
        local npc,goal=field(t,2),field(t,3)
        local actor=field(field(names,npc),1)
        if field(t,1)~=1 or not (positive(npc) and positive(goal) and title(actor))
            or safe(AT.IsScriptedQuestObjective,id,{type="monster",npcID=npc},actor.." slain")~=false then return end
        local matched
        for j=1,#live do
            local o=field(live,j)
            local n,need,finish=field(o,"numFulfilled"),field(o,"numRequired"),field(o,"finished")
            if field(o,"type")=="monster" and number(n) and n%1==0 and n<=goal and need==goal
                and finish==(n==goal) and field(o,"text")==("%s slain: %d/%d"):format(actor,n,goal) then
                if matched or checked[j] then return end
                matched=j
                if not finish then remaining=true end
            end
        end
        if not matched then return end
        checked[matched]=true
    end
    return remaining
end
-- Item-only and mixed fights/materials. The entire live set must map
-- one-to-one, irrespective of row order.  Inventory/bank APIs, quest
-- starter items and incomplete or contradictory snapshots are not proof.
local itemAliases={"itemID","itemId","objectID","objectId"}
local npcAliases={"npcID","creatureID","monsterID","objectID","objectId"}
local function counterIdentity(o,keys,expected)
    local evidence=false
    for i,k in ipairs(keys) do
        local v=o[k]
        if not plain(v) or v~=nil and v~=expected then return false end
        if v~=nil and i<=(keys==itemAliases and 2 or 3) then evidence=true end
    end
    return true,evidence
end
function AT.HasVerifiedDungeonCollectionRemaining(id,dungeon)
    local objectives=exactDungeonObjectiveRecord(id,dungeon,true)
    if not objectives then return end
    local singleton=#objectives==1
    local live=safe(C_QuestLog and C_QuestLog.GetQuestObjectives,id)
    if not (usable(live,"table") and #live==#objectives) then return end
    local count=0
    for k,o in pairs(live) do
        if not positive(k) or k>#objectives or not usable(o,"table") then return end
        count=count+1
    end
    if count~=#objectives then return end
    local names=field(AT.QuestMobData,"creatures")
    local checked,seen,remaining,objectiveIDs={},{},false,{}
    for _,o in ipairs(live) do
        local a,b=o.objectiveID,o.objectiveId
        if not plain(a) or not plain(b) or a~=nil and not positive(a) or b~=nil and not positive(b)
            or a and b and a~=b or (a or b) and objectiveIDs[a or b] then return end
        if a or b then objectiveIDs[a or b]=true end
    end
    for i=1,#objectives do
        local t=field(objectives,i)
        local wanted,object,goal=field(t,1),field(t,2),field(t,3)
        if not positive(object) or not positive(goal) then return end
        local key=wanted..":"..object
        if seen[key] then return end
        seen[key]=true
        local item=wanted==2
        -- Hot-cache native names only: no item-data requests beyond this
        -- exact phase check. A typed ID still works while the name is cold.
        local name=item and safe(C_Item and C_Item.GetItemNameByID,object)
        if singleton and (not title(name) or name~=field(AT.ForeverQuestItemNames,object)) then return end
        if not item then
            name=field(field(names,object),1)
            if not title(name) then return end
        end
        local matched
        for j,o in ipairs(live) do
            local n,need,finish=field(o,"numFulfilled"),field(o,"numRequired"),field(o,"finished")
            if field(o,"type")== (item and "item" or "monster") and number(n) and n%1==0 and n<=goal
                and need==goal and finish==(n==goal) and plain(o.text) then
                local coherent,typed=counterIdentity(o,item and itemAliases or npcAliases,object)
                local text=field(o,"text")
                local stamp=title(name) and (item and "%s: %d/%d" or "%s slain: %d/%d"):format(name,n,goal)
                local nameMatches=stamp and text==stamp
                -- A native ID may accompany a custom objective caption.
                -- A stock-looking but conflicting caption isn't harmless.
                local contradictory=item and title(text) and text:match(":%s*%d+%s*/%s*%d+%s*$")
                    and stamp and not nameMatches
                local knownMonster=not item and nameMatches and safe(AT.IsScriptedQuestObjective,id,o,text)==false
                    and safe(AT.IsScriptedQuestObjective,id,{type="monster",npcID=object},name.." slain")==false
                -- Stock single-stack rows do not expose itemID. Require
                -- the exact English name and count; the legacy typed
                -- singleton and full multi-objective paths stay separate.
                local knownItem=item and not contradictory and (singleton and not typed and nameMatches
                    or not singleton and (typed or nameMatches))
                if coherent and (knownItem or knownMonster) then
                    if matched or checked[j] then return end
                    matched=j
                    if not finish then remaining=true end
                end
            end
        end
        if not matched then return end
        checked[matched]=true
    end
    return remaining
end

-- Only these signed multi-unit requirements admit a partial objective
-- snapshot. A bank total, absent row, or generic "Complete" bit cannot.

-- Separate single-unit exterior families from the two recorded stacks.
-- A known history edge or named dungeon source cannot certify acceptance,
-- current progress, a recipient, or an interior map.
local exteriorUnitPartial={
    [3527]={"Zul'Farrak",0,2,{[10660]="First Mosh'aru Tablet",[10661]="Second Mosh'aru Tablet"}},
    [5725]={"Ragefire Chasm",2,2,{[14395]="Spells of Shadow",[14396]="Incantations from the Nether"}},
    [914]={"Wailing Caverns",2,4,{[9738]="Gem of Cobrahn",[9739]="Gem of Anacondra",
        [9740]="Gem of Pythas",[9741]="Gem of Serpentis"}},
    [92069]={"Blackmaw Hold",0,2,{[249697]="Claws of the Great Bear",[249696]="Tusks of the Unbroken"}},
}
function AT.IsLevelGuideDungeonExteriorUnitPartialID(id)
    return exteriorUnitPartial[id]~=nil
end
function AT.IsLevelGuideDungeonPartialCollectionID(id)
    return id==2418 or id==4063 or exteriorUnitPartial[id]~=nil
end
local function verifiedExteriorUnitPartial(id,dungeon)
    local p=exteriorUnitPartial[id]
    if not p or dungeon~=p[1] then return end
    local Q,I=C_QuestLog,C_Item
    local d=field(AT.ForeverLevelGuideQuests,id)
    local faction=safe(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    local race,level=safe(AT.ReadLevelGuideRaceIdentity),safe(UnitLevel,"player")
    local guid=safe(UnitGUID,"player")
    if not (usable(AT.char,"table") and title(guid) and guid:match("^Player%-%d+%-%x+$")
        and side and (p[2]==0 or p[2]==side) and positive(race)
        and safe(AT.QuestCatalogRaceAllows,field(d,5),race,side)==true
        and positive(field(d,1)) and number(level) and level%1==0 and level>=d[1] and level<=60
        and safe(Q and Q.ReadyForTurnIn,id)==false and safe(Q and Q.IsQuestReplayable,id)==false
        and not field(field(AT.char,"levelGuideTurnIns"),id)
        and safe(AT.HasLevelGuideReadyPopup,id)==false) then return end
    local owner=AT.char
    local signed=exactDungeonObjectiveRecord(id,dungeon,true)
    if not (signed and #signed==p[3]) then return end
    local byName,items={},{}
    for _,o in ipairs(signed) do
        local item=field(o,2)
        local name=field(p[4],item)
        if field(o,1)~=2 or field(o,3)~=1 or not title(name) or items[item] or byName[name]
            or field(AT.ForeverQuestItemNames,item)~=name
            or safe(I and I.GetItemNameByID,item)~=name then return end
        items[item]=true
        byName[name]=item
    end
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if not (usable(rows,"table") and #rows==1) then return end
    for k in pairs(rows) do if not plain(k) or k~=1 then return end end
    local row=field(rows,1)
    if not usable(row,"table") then return end
    for _,keys in ipairs({itemAliases,npcAliases,{"objectiveID","objectiveId"}}) do
        for _,k in ipairs(keys) do if not plain(row[k]) or row[k]~=nil then return end end
    end
    local text=field(row,"text")
    if field(row,"type")~="item" or field(row,"finished")~=false or field(row,"numRequired")~=1
        or field(row,"numFulfilled")~=0 or not title(text) then return end
    local missing=byName[text:match("^(.-): 0/1$")]
    if not missing or safe(I and I.GetItemCount,missing,false,false,false,false)~=0 then return end
    -- All other exact quest items must be present in carried inventory.
    -- This scope is one shown row; do not infer missing companion credit.
    -- The existing full native counter-set path handles credited siblings.
    for item in pairs(items) do
        if item~=missing then
            local carried=safe(I and I.GetItemCount,item,false,false,false,false)
            if not number(carried) or carried%1~=0 or carried<1 then return end
        end
    end
    return owner==AT.char and guid==safe(UnitGUID,"player") and faction==safe(UnitFactionGroup,"player")
        and level==safe(UnitLevel,"player") and safe(Q.ReadyForTurnIn,id)==false
        and safe(AT.HasLevelGuideReadyPopup,id)==false
end

function AT.HasVerifiedDungeonPartialItemShortfall(id,dungeon)
    local item,need,otherItem,otherNeed
    if id==2418 and dungeon=="Uldaman" then item,need,otherItem,otherNeed=8052,8,8009,8
    elseif id==4063 and dungeon=="Blackrock Depths" then item,need,otherItem,otherNeed=11269,10,11268,1
    else return verifiedExteriorUnitPartial(id,dungeon) end
    local Q=C_QuestLog
    local objectives=exactDungeonObjectiveRecord(id,dungeon,true)
    if not (objectives and #objectives==2 and safe(Q and Q.ReadyForTurnIn,id)==false
        and safe(Q and Q.IsQuestReplayable,id)==false
        and not field(field(AT.char,"levelGuideTurnIns"),id)
        and safe(AT.HasLevelGuideReadyPopup,id)==false) then return end
    local stock=field(AT.ForeverQuestItemNames,item)
    local native=safe(C_Item and C_Item.GetItemNameByID,item)
    if not title(stock) or native~=stock then return end
    local signed,deferred
    for _,o in ipairs(objectives) do
        if field(o,1)~=2 then return end
        if field(o,2)==item and field(o,3)==need and not signed then signed=true
        elseif field(o,2)==otherItem and field(o,3)==otherNeed and not deferred then deferred=true
        else return end
    end
    if not (signed and deferred) then return end
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if not (usable(rows,"table") and #rows==1) then return end
    local row=field(rows,1)
    for k in pairs(rows) do if not plain(k) or k~=1 then return end end
    if not usable(row,"table") then return end
    -- Only documented stock text/type/counters. An untrusted alias in
    -- this one-row shape may describe a different or custom objective.
    for _,k in ipairs(itemAliases) do if not plain(row[k]) or row[k]~=nil then return end end
    local have=field(row,"numFulfilled")
    if field(row,"type")~="item" or field(row,"finished")~=false or field(row,"numRequired")~=need
        or not number(have) or have%1~=0 or have>=need or have<0
        or field(row,"text")~=("%s: %d/%d"):format(stock,have,need) then return end
    local carried=safe(C_Item and C_Item.GetItemCount,item,false,false,false,false)
    if not number(carried) or carried~=have then return end
    return safe(Q.ReadyForTurnIn,id)==false and safe(AT.HasLevelGuideReadyPopup,id)==false
end

-- Runtime proof reads can describe an old row using today's player APIs.
-- Require the census itself to have been captured by this character in
-- this exact kit of level, faction and physical map before recommending.
local function offerScope(result)
    local captured=field(result,"levelingOfferIdentity")
    local owner,guid=field(captured,"owner"),field(captured,"guid")
    local faction,level,rawMapID=field(captured,"faction"),field(captured,"level"),field(captured,"rawMapID")
    if not (type(owner)=="table" and rawequal(owner,AT.char) and title(guid) and guid:match("^Player%-%d+%-%x+$")
        and guid==safe(UnitGUID,"player") and (faction=="Alliance" or faction=="Horde")
        and faction==safe(UnitFactionGroup,"player") and positive(level) and level==result.level
        and level==safe(UnitLevel,"player") and positive(rawMapID) and rawMapID==result.rawPlayerMap
        and rawMapID==safe(C_Map and C_Map.GetBestMapForUnit,"player")) then return end
    return captured
end
-- A deliberate return from a linked step's historical map needs a fresh
-- negative Ready witness only for that exact, already held dungeon step.
function AT.HasDungeonDossierReadyRetreat(placeID,quest,name,snapshot)
    local stamp=offerScope(snapshot)
    if not (stamp and title(placeID) and positive(quest) and title(name)) then return false end
    local place
    for _,p in ipairs(snapshot.places or {}) do
        if p.id==placeID and matchingPlace(p) then place=p;break end
    end
    if not place then return false end
    local q=safe(AT.GetDungeonBrowseCatalogRow,place,quest)
    if not (field(q,"id")==quest and field(q,"name")==name and field(q,"held")==true
        and field(q,"dungeonCatalogState")=="ready" and field(q,"status")=="Turn in"
        and not (field(q,"journeyUnavailable") or field(q,"journeyFailed") or field(q,"journeyActiveRepeat")
            or field(field(snapshot,"hiddenQuestIDs"),quest) or field(field(snapshot,"retiredPending"),quest))) then return false end
    local membership=safe(AT.ForeverDungeonsForQuest,quest)
    local known
    for _,dungeon in ipairs(usable(membership,"table") and membership or {}) do
        if dungeon==place.name then known=true;break end
    end
    local Q=C_QuestLog
    if not (known and safe(Q and Q.IsOnQuest,quest)==true
        and safe(Q.IsQuestFlaggedCompleted,quest)==false and safe(Q.IsQuestDisabledForSession,quest)==false
        and safe(Q.IsFailed,quest)==false and safe(Q.IsRepeatableQuest,quest)==false
        and (type(Q.IsQuestReplayable)~="function" or safe(Q.IsQuestReplayable,quest)==false)
        and safe(AT.HasLevelGuideReadyPopup,quest)==false) then return false end
    local held,_,row,ready=AT.GetDungeonGuideNativeLogEvidence(quest,true)
    return held==true and (ready==false or ready==0)
        and field(row,"questID")==quest and field(row,"title")==name and field(row,"isHeader")==false
        and field(row,"isHidden")==false and field(row,"isTask")==false
        and (field(row,"isComplete")==false or field(row,"isComplete")==0)
        and offerScope(snapshot)==stamp
end

function AT.HasCurrentDungeonPartialItemShortfall(q,place,snapshot)
    local id=field(q,"id")
    if not AT.IsLevelGuideDungeonPartialCollectionID(id) or field(q,"held")~=true or field(q,"confirmed")~=true
        or field(q,"journeyFailed") or field(q,"journeyUnavailable")
        or field(place,"kind")~="dungeon" or not offerScope(snapshot) then return end
    return AT.HasVerifiedDungeonPartialItemShortfall(id,field(place,"name"))
end

-- Revalidating a cached UI row must use this character's exact census,
-- not the former level/zone/character; native positive readiness wins.
-- A deliberate Chain click can arrive before the ordinary NPC/quest log
-- refresh. Only the already-displayed, exact catalog child can settle a
-- phase here. Stale or uncertain native fields never grant a phase/point.
function AT.HasNewDungeonDossierPhase(place,quest,result)
    if not (positive(quest) and matchingPlace(place) and offerScope(result)) then return false end
    local q=safe(AT.GetDungeonBrowseCatalogRow,place,quest)
    local fact=field(field(place,"dungeonCatalogFacts"),quest)
    local state=field(q,"dungeonCatalogState")
    if not (field(q,"id")==quest and field(q,"held")==false and field(q,"dungeonReference")==true
        and (state=="unknown" or state=="locked") and field(fact,"done")==false
        and not field(fact,"reason") and sameQuest(q,place) and title(field(q,"name"))
        and not field(field(result,"hiddenQuestIDs"),quest) and not field(field(result,"retiredPending"),quest)) then return false end
    local Q=C_QuestLog
    if not (Q and type(Q.GetLogIndexForQuestID)=="function"
        and safe(Q.IsQuestDisabledForSession,quest)==false and safe(Q.IsFailed,quest)==false
        and safe(Q.IsRepeatableQuest,quest)==false) then return false end
    local held,paid=safe(Q.IsOnQuest,quest),safe(Q.IsQuestFlaggedCompleted,quest)
    if held==true and paid==false then
        local visible,_,row,ready=AT.GetDungeonGuideNativeLogEvidence(quest,true)
        if not (visible==true and field(row,"questID")==quest and field(row,"title")==q.name
            and field(row,"isHeader")==false and field(row,"isHidden")==false
            and plain(row.isTask) and row.isTask~=true) then return false end
        local complete=field(row,"isComplete")
        return ((ready==true or ready==1) and (complete==true or complete==1))
            or ((ready==false or ready==0) and (complete==false or complete==0))
    elseif held==false and paid==true then
        -- Nil is meaningful only from a successfully read native index;
        -- errors or protected data cannot certify departure and payment.
        local ok,index=pcall(Q.GetLogIndexForQuestID,quest)
        if not (ok and plain(index) and (index==nil or index==0)) then return false end
        if type(Q.ReadyForTurnIn)~="function" then return false end
        local read,ready=pcall(Q.ReadyForTurnIn,quest)
        return read and plain(ready) and (ready==nil or ready==false or ready==0)
    end
    return false
end

function AT.HasStaleLevelGuideDungeonCollection(q,place,snapshot)
    if field(q,"dungeonCombatPhaseCheck")~=true or field(q,"status")~="Turn in"
        or field(q,"journeyDialogActor") or field(q,"journeyFailed") or field(q,"journeyUnavailable") then return end
    if field(place,"kind")~="dungeon" or not offerScope(snapshot) then return end
    return AT.HasVerifiedDungeonCollectionRemaining(field(q,"id"),field(place,"name"))
end
function AT.GetUniqueDungeonQuestRows(place,includeLocked)
    local rows,seen,locks,rank={},{},{},{}
    local function append(source,locked)
        for _,q in ipairs(source or {}) do
            local id=field(q,"id")
            if positive(id) then
                local strength=field(q,"held")==true and (field(q,"status")=="Turn in" and 5 or 4)
                    or not locked and (field(q,"confirmed")==true and 3 or 2) or 1
                if not seen[id] or strength>rank[id] then
                    local slot=seen[id] or (#rows+1)
                    rows[slot],seen[id],rank[id],locks[id]=q,slot,strength,locked
                end
            end
        end
    end
    append(field(place,"quests"),false)
    if includeLocked then append(field(place,"lockedChains"),true) end
    return rows,locks
end

-- Dungeon Browse's inventory is deliberately independent from the current
-- recommendation list. A catalog record grants neither eligibility nor a map action.
do
    local stages={
        ready={1,"Ready to turn in"},inProgress={2,"In progress"},available={3,"Available"},
        waiting={4,"Check quest-log space"},locked={5,"Prerequisite needed"},
        unknown={6,"Availability unknown"},completed={7,"Completed"},
        restricted={8,"Different faction"},ineligible={9,"Unavailable"},
    }
    local keys={"available","inProgress","ready","completed","waiting","locked","unknown","restricted","ineligible"}
    local function kindOf(d)
        local kill,collect
        for _,goal in ipairs(field(d,10) or {}) do
            kill=kill or field(goal,1)==1
            collect=collect or field(goal,1)==2
        end
        return kill and (collect and "mixed" or "kill") or collect and "collect" or "other"
    end
    local function catalogState(q,f,wait,capacity)
        if field(q,"held")==true then
            if q.journeyFailed then return "inProgress","Quest failed" end
            if q.journeyUnavailable then return "inProgress","In log · unavailable" end
            if q.status=="Turn in" and not wait and not q.journeyLiveIncomplete then return "ready" end
            if wait then return "inProgress","In progress · reward gated" end
            return "inProgress"
        end
        if field(f,"done")==true then return "completed" end
        local restrict=field(f,"reason")
        if restrict=="Different faction" or restrict=="Different race" or restrict=="Different class" then
            return "restricted",restrict
        end
        if restrict then return "ineligible",restrict end
        local prior=field(q,"dungeonHardPrior") or field(f,"prior")
        if prior=="unpaid_dungeon_prior" or prior=="held_required_prior" then return "locked" end
        if prior=="unknown_dungeon_prior" then return "unknown","Prerequisite unverified" end
        if field(q,"locked")==true or field(q,"dungeonNeedsPrior") then
            return "unknown","Prerequisite unverified"
        end
        if field(q,"journeyFailed") or field(q,"journeyUnavailable") then return "ineligible" end
        if field(q,"confirmed")==true and field(q,"status")=="Pick up"
            and (usable(field(q,"journeyOffers"),"table") and next(q.journeyOffers)
                or positive(field(q,"journeyCarriedStartItem"))) then
            if q.dungeonBrowseCheckingLog then return "unknown","Checking quest log" end
            local w=capacity or field(q,"waitingForSpace")
            -- A batch orders suggestions to fit the log; it never makes
            -- another live, eligible offer impossible to choose instead.
            -- Keep the actual journey batching/Track flags on the copy.
            if w and w~="batch" then
                return "waiting",w=="unknown" and "Check quest-log space" or "Quest log full"
            end
            return "available",q.lowXP and "Available · low XP" or nil
        end
        if prior then return "unknown","Prerequisite unverified" end
        if f and f.done==nil then return "unknown","History unknown" end
        if field(q,"status")=="Recorded start" then return "unknown","Recorded lead" end
        return "unknown"
    end
    function AT.RecordDungeonBrowseFact(facts,place,id,name,level,min,isDone,reason,prior,exterior)
        local members=facts[place]
        if not members then members={};facts[place]=members end
        members[id]={name=name,level=level,min=min,done=isDone,reason=reason,prior=prior,exterior=exterior}
    end
    local function prepareCatalog(place,facts,definitionsData)
        if field(place,"kind")~="dungeon" then return end
        local live=AT.GetUniqueDungeonQuestRows(place,true)
        local byID={}
        local payable={}
        for _,q in ipairs(live) do
            byID[q.id]=q
            if q.held and q.confirmed and q.status=="Turn in" and not q.journeyUnavailable and not q.journeyFailed then
                payable[q.id]=true
            end
        end
        local waits=safe(AT.GetLevelGuidePaymentWaits,place,function(id)return payable[id] end) or {}
        local rows,withoutHeld,lookup,seen={},{},{},{}
        local total={total=0,visible=0}
        local unknown={total=0,visible=0}
        for _,k in ipairs(keys) do total[k],unknown[k]=0,0 end
        local function add(id,base,f)
            if not positive(id) or seen[id] then return end
            seen[id]=true
            local state,text=catalogState(base,f,waits[id],place.dungeonBrowseCapacity)
            local heldStatus=not base and f and f.heldStatus
            if heldStatus then
                state=heldStatus=="ready" and "ready" or "inProgress"
                text=heldStatus=="failed" and "Quest failed" or nil
            end
            local repeatPickup=not base and f and f.done==true and not f.reason and f.repeatPickup
            if repeatPickup and safe(AT.IsCurrentPixDungeonBrowseOffer,repeatPickup,place)~=true then repeatPickup=nil end
            if repeatPickup then state,text="available",nil end
            local partial=state=="ready" and field(base,"dungeonPartialItemShortfall")==true
            if partial then state,text="inProgress",nil end
            local exterior=not base and f and f.done==false and not f.reason and f.exterior
            if exterior then state,text=exterior.ready and "ready" or "inProgress",nil end
            local repeatEvidence=not base and f and f.done==true and not f.reason and f.currentRepeatEvidence
            local cycle=repeatEvidence and safe(field(AT.levelGuideBrowseRepeat,"read"),repeatEvidence)
            if cycle=="ready" then state,text=cycle,"Ready · repeat"
            elseif cycle=="inProgress" then state,text=cycle,"In log · repeat"
            else cycle=nil end
            local q={}
            if base then for k,v in pairs(base) do q[k]=v end end
            if not base then
                local d=field(definitionsData,id)
                q.id=id
                q.name=title(field(f,"name")) and f.name or title(field(d,9)) and d[9] or "Quest #"..id
                q.level=field(f,"level") or field(d,2) or 0
                q.min=field(f,"min") or field(d,1) or 0
                q.kind=kindOf(d)
                q.verifiedLevel=positive(q.level)
                q.efficiency,q.potential,q.work=0,0,1
                q.confirmed,q.held,q.fits,q.availableHere=false,false,false,false
                q.status=text or stages[state][2]
            end
            if repeatPickup then
                q.status,q.confirmed,q.availableHere,q.fits="Pick up",true,true,true
                q.dungeonRepeatPickup=repeatPickup
                -- A Browse-only row never enters place.quests or forecast XP.
            end
            if state=="waiting" and place.dungeonBrowseCapacity then
                q.waitingForSpace=place.dungeonBrowseCapacity
            end
            if partial then
                -- Browse-only phase; original leveling/ranking row is unchanged.
                q.status,q.journeyLiveIncomplete,q.dungeonPartialBrowse="In log",true,true
            end
            local action=state=="ready" or state=="inProgress" or state=="available" or state=="waiting"
            q.dungeonCatalogState,q.dungeonCatalogText=state,text or stages[state][2]
            q.dungeonBrowseCheckingLog=state=="unknown" and text=="Checking quest log" or nil
            if q.dungeonBrowseCheckingLog then q.status="Checking quest log" end
            q.dungeonReference=not action or heldStatus and true or exterior and true or cycle and true or nil
            if heldStatus then
                q.held,q.status=true,heldStatus=="ready" and "Turn in" or "In log"
                q.journeyFailed=heldStatus=="failed" or nil
            end
            if cycle then
                q.held=true
                q.status=cycle=="ready" and "Turn in" or "In log"
                q.dungeonRepeatCycle=true
            end
            if exterior then
                q.held=true
                q.status=exterior.ready and "Turn in" or "In log"
                q.dungeonExteriorPhase=exterior
            end
            if q.dungeonReference then
                -- Existing passive giver/chain text can be inspected, but no
                -- reference may enter a live pickup, XP, or waypoint path.
                q.confirmed,q.availableHere,q.fits=false,false,false
                q.exactXP,q.estimatedXP,q.potential,q.efficiency=nil,nil,0,0
            end
            rows[#rows+1]=q;lookup[id]=q
            total[state],total.total=total[state]+1,total.total+1
            if not q.held then
                withoutHeld[#withoutHeld+1]=q
                unknown[state],unknown.total=unknown[state]+1,unknown.total+1
            end
        end
        for id,f in pairs(facts or {}) do add(id,byID[id],f) end
        for _,q in ipairs(live) do add(q.id,q) end
        local function less(a,b)
            local x,y=stages[a.dungeonCatalogState][1],stages[b.dungeonCatalogState][1]
            if x~=y then return x<y end
            if a.name~=b.name then return a.name<b.name end
            return a.id<b.id
        end
        table.sort(rows,less);table.sort(withoutHeld,less)
        total.visible=total.total
        unknown.visible=unknown.total
        unknown.total=total.total -- full known total never depends on the checkbox
        place.dungeonBrowseCatalog={rows=rows,shownWithoutHeld=withoutHeld,byID=lookup,total=total,withoutHeld=unknown}
        place.catalogCount=total.total
        return place.dungeonBrowseCatalog
    end
    local function getCatalog(place)
        local c=field(place,"dungeonBrowseCatalog")
        local facts=field(place,"dungeonCatalogFacts")
        return c or facts and prepareCatalog(place,facts,AT.ForeverLevelGuideQuests)
    end
    function AT.GetDungeonBrowseCatalogRow(place,id)
        local c=getCatalog(place)
        return c and c.byID[id]
    end
    -- Use the same displayed state for the row, header and tooltip.
    -- This does not alter membership, availability or objective facts.
    function AT.GetDungeonBrowseViewState(q,unconfirmedStarter,waitingForReward)
        if unconfirmedStarter then return "unknown","Recorded lead" end
        local state=field(q,"dungeonCatalogState")
        if state=="ready" and waitingForReward then return "inProgress","In progress · reward gated" end
        if stages[state] then return state,field(q,"dungeonCatalogText") or stages[state][2] end
        local fallback,caption=catalogState(q,nil,waitingForReward)
        return fallback,caption or stages[fallback][2]
    end
    function AT.SummarizeDungeonBrowseView(place,rows,review,waits)
        local catalog=getCatalog(place)
        if not catalog then return end
        local counts={total=catalog.total.total,visible=0,extra=0}
        for _,k in ipairs(keys) do counts[k]=0 end
        for _,q in ipairs(rows or {}) do
            local k=AT.GetDungeonBrowseViewState(q,review and review==q,waits and waits[q.id])
            counts[k]=counts[k]+1
            counts.visible=counts.visible+1
            if not catalog.byID[q.id] then counts.extra=counts.extra+1 end
        end
        return counts
    end
    function AT.GetDungeonBrowseCatalog(place,hideHeld)
        local c=getCatalog(place)
        if not c then return nil end
        -- The caller may add its explicitly inspected hidden row without
        -- changing the underlying cached index or click-time proof.
        local out={}
        for i,q in ipairs(hideHeld and c.shownWithoutHeld or c.rows) do out[i]=q end
        return out,hideHeld and c.withoutHeld or c.total
    end
end

local freshItemStarter={[6564]=16790,[6922]=16782,[94973]=267137,[4983]=12652,[5002]=12770,[92753]=254553,[6522]=17008,[3523]=10682,[6981]=10441,[96337]=274077,[5724]=14381,[2198]=7666,[2201]=7668,[2339]=7668}
-- A selected Browse row is a choice, not a second slot in the Auto
-- batch. Reuse the exact current census point and confirm room with the
-- stock aggregate only; a partial log must never trigger a new scan.
local function selectedBatchPickup(q,id,result,place,scope,Q)
    local map,zone=scope.rawMapID,field(result,"currentPlaceID")
    if field(result,"currentMap")~=map or zone~="zone:"..map
        or field(result,"pendingLogSlots")~=0 or field(field(q,"journeyOffers"),zone)~="map_offer"
        or field(q,"eligible")~=true or field(q,"fits")~=true or field(q,"verifiedLevel")~=true
        or field(q,"lowXP") or field(q,"journeyCarriedStartItem") then return end
    local point=field(field(q,"levelingOfferPoints"),zone)
    local actor,entity=field(point,"catalogActor"),field(point,"catalogEntity")
    local x,y=field(point,"x"),field(point,"y")
    if field(point,"stockAnonymous")~=true or field(point,"map")~=map or not title(actor) or not positive(entity)
        or not (xy(x,y) and x>0 and y>0 and x<1 and y<1) then return end
    local entries,count=safe(Q and Q.GetNumQuestLogEntries)
    if not (number(count) and count%1==0 and count==field(result,"listedQuestCount")
        and number(entries) and entries%1==0 and entries>=count and entries<=512) then return end
    local cap=safe(Q and Q.GetMaxNumQuestsCanAccept)
    if not (positive(cap) and cap<=512 and count<cap) then return end
    return {id=id,place=place.id,kind="point",map=map,method="map_offer",actor=actor,x=x,y=y,
        entity=entity,actorEvidence="catalog_match",owner=scope.owner,guid=scope.guid}
end
local function assess(q,result,place,pending,checkSelectedStarter,aboveBand,recheckPhase,batchScope)
    local Q=C_QuestLog
    local id=field(q,"id")
    if not positive(id) or not sameQuest(q,place) or field(field(result,"hiddenQuestIDs"),id)==true
        or field(field(result,"retiredPending"),id)==true then return "unavailable" end
    if field(q,"eligible")==false or field(q,"journeyFailed") or field(q,"journeyUnavailable") then return "unavailable" end
    local failed=safe(Q and Q.IsFailed,id)
    if failed==true then return "unavailable" end
    local disabled=safe(Q and Q.IsQuestDisabledForSession,id)
    if disabled==true then return "unavailable" end
    local liveHeld,liveReady=AT.GetDungeonGuideNativeLogEvidence(id,field(q,"held")~=true)
    if liveHeld=="hidden" then return "unavailable" end
    local held=liveHeld==true or field(q,"held")==true and (liveHeld~=false or field(field(result,"listedQuestIDs"),id)==true
        or field(field(result,"pendingAccepted"),id)==true)
    local censusPaid=field(field(result,"completed"),id)
    local stockPaid
    if censusPaid~=true then stockPaid=safe(Q and Q.IsQuestFlaggedCompleted,id) end
    local done=censusPaid==true or stockPaid==true or safe(_G.IsQuestFlaggedCompleted,id)==true
        or field(field(AT.char,"levelGuideTurnIns"),id)==true
    if done and not (held and safe(AT.IsLevelGuideActiveRepeat,id)==true) then return "completed" end
    if held and (field(q,"confirmed")==true or liveHeld==true) then
        if (liveReady==true or field(q,"status")=="Turn in") and not field(q,"journeyLiveIncomplete")
            and not (recheckPhase and (AT.HasStaleLevelGuideDungeonCollection(q,place,result)
                or AT.HasCurrentDungeonPartialItemShortfall(q,place,result))) then
            return pending[id] and "reward_deferred" or "ready",nil,nil,liveHeld==true and liveReady==true
        end
        local split=field(q,"journeySplitDungeonProgress")
        if field(split,place.id)==false or safe(AT.GetLevelGuideDungeonRewardGate,q,place)=="done_here" then return "leg_done" end
        return "held"
    end
    if field(q,"locked") or field(q,"dungeonNeedsPrior") then return "locked" end
    if field(q,"confirmed")~=true or field(q,"status")~="Pick up" then
        return field(q,"status")=="Recorded start" and "scout" or "unavailable"
    end
    if liveHeld==true or field(q,"held")==true then return "pending" end
    local wait,capacity=field(q,"waitingForSpace"),field(result,"pickupCapacity")
    if wait or capacity=="full" or capacity=="unknown" then
        local choice=batchScope and wait=="batch" and capacity==nil and censusPaid==false and stockPaid==false
            and failed==false and disabled==false and liveHeld==false
            and selectedBatchPickup(q,id,result,place,batchScope,Q)
        return "pending",nil,nil,nil,choice or nil
    end
    if field(q,"lowXP") or field(q,"fits")~=true and not (aboveBand and field(q,"availableHere")==true
        and field(q,"verifiedLevel")==true and liveHeld==false and positive(field(q,"exactXP"))
        and safe(Q and Q.IsQuestTrivial,id)==false) then return "out_of_band" end
    local expectedItem=freshItemStarter[id]
    if checkSelectedStarter and expectedItem and positive(field(q,"journeyCarriedStartItem"))
        and (q.journeyCarriedStartItem~=expectedItem or safe(AT.RecheckLevelGuideCarriedStarter,id,expectedItem)~=true) then return "scout" end
    local proof=safe(AT.GetDungeonBrowsePickupProof,q,place,result)
    local kind=field(proof,"kind")
    if (kind=="area" or kind=="point") and positive(field(proof,"map")) then
        -- an actual offer, not a banked/historical source or a lead XY.
        return "pickup",proof,liveHeld==false
    end
    if positive(field(q,"journeyCarriedStartItem")) and field(field(q,"giver"),"carried")==true then return "pickup",nil end
    -- Same visit, same actor. A visible in-person offer stays valid for
    -- the action label even if its exact chart point cannot be proven.
    local actor=field(q,"journeyLiveOfferActor")
    local method=field(field(q,"journeyOffers"),field(result,"currentPlaceID"))
    if title(actor) and (method=="gossip" or method=="greeting" or method=="detail") then
        return "pickup",{kind="in_person",actor=actor},liveHeld==false
    end
    return "scout"
end

-- This is physical presence, not a release assumption from the guide's
-- generic art, a party roster, an entrance marker, or a saved selection.
function AT.GetLevelGuideCurrentDungeonVisit(result)
    local stamp=offerScope(result)
    local place=field(result,"currentPlaceID")
    local spec=place and catalog[place]
    local floor=field(result,"rawPlayerMap")
    if not (stamp and spec and floor==field(result,"currentMap") and chart(floor,true)) then return end
    local inside,kind=safe(IsInInstance)
    local _,reportedKind,_,_,_,_,_,instance=safe(GetInstanceInfo)
    if inside==true and kind=="party" and reportedKind=="party" and instance==spec[2] then
        return place,floor,safe(IsInRaid)
    end
end

-- An actually open pickup inside the current instance is neither a
-- preparation trip nor a held objective. Do not convert its actor into
-- route, entrance, or general instance readiness evidence.
function AT.GetLevelGuideCurrentDungeonOffer(result)
    local placeID,floor,raid=safe(AT.GetLevelGuideCurrentDungeonVisit,result)
    local Q=_G.C_QuestLog
    if not (placeID and positive(floor) and raid==false and plain(result.level) and positive(result.level)
        and result.level<60 and safe(UnitOnTaxi,"player")==false and safe(UnitIsDeadOrGhost,"player")==false) then return end
    local locale=safe(GetLocale)
    local version,build=safe(GetBuildInfo)
    build=tonumber(build)
    if (locale~="enUS" and locale~="enGB") or version~="1.60.1"
        or not (build==71139 or build==71309 or build==71346) then return end
    local panel,accept,info=_G.QuestFrameDetailPanel,_G.QuestFrameAcceptButton,_G.QuestInfoFrame
    local reward=field(info,"rewardsFrame")
    local xpFrame=field(reward,"XPFrame")
    if not (panel and accept and field(info,"acceptButton")==accept and plain(info.questLog) and info.questLog~=true
        and plain(info.mapView) and info.mapView~=true and safe(panel.IsVisible,panel)==true and safe(accept.IsVisible,accept)==true
        and reward and reward==_G.QuestInfoRewardsFrame and safe(field(reward,"IsVisible"),reward)==true
        and safe(field(xpFrame,"IsShown"),xpFrame)==true and safe(UnitExists,"questnpc")==true
        and safe(UnitIsPlayer,"questnpc")==false and positive(safe(AT.GetLevelGuideFreeSlots,Q,result))) then return end
    local id,actor,spawn=safe(GetQuestID),safe(UnitName,"questnpc"),safe(UnitGUID,"questnpc")
    local entity=title(spawn) and #spawn<=128 and tonumber(spawn:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%x]+$"))
    local record=positive(id) and field(AT.ForeverLevelGuideQuests,id)
    local name=safe(GetTitleText)
    local membership=safe(AT.ForeverDungeonsForQuest,id)
    if not (positive(id) and record and title(name) and name==field(record,9)
        and title(actor) and positive(entity) and actor==field(field(field(AT.QuestMobData,"creatures"),entity),1)
        and usable(membership,"table") and #membership==1
        and positive(field(record,1)) and result.level>=record[1]
        and field(field(result,"hiddenQuestIDs"),id)~=true and field(field(result,"retiredPending"),id)~=true
        and field(field(result,"pendingAccepted"),id)~=true and field(field(result,"listedQuestIDs"),id)~=true
        and field(field(result,"completed"),id)==false and safe(Q and Q.IsQuestFlaggedCompleted,id)==false
        and safe(Q and Q.IsOnQuest,id)==false and safe(Q and Q.IsQuestDisabledForSession,id)==false
        and safe(Q and Q.IsQuestTrivial,id)==false and safe(Q and Q.ShouldShowQuestRewards,id)==true
        and type(Q.GetLogIndexForQuestID)=="function") then return end
    local ok,index=pcall(Q.GetLogIndexForQuestID,id)
    -- A pending or contradictory native index does not prove a new pickup.
    if not ok or not plain(index) or (index~=nil and index~=0) then return end
    local xp=safe(GetRewardXP)
    if not positive(xp) or xp>2147483647 then return end
    for _,place in ipairs(result.places or {}) do
        if place.id==placeID and place.kind=="dungeon" and place.name==membership[1] then
            if AT.IsLevelingUpperBlackrockPrep(id,placeID) then return end
            for _,q in ipairs(safe(AT.GetDungeonGuideQuestList,place,false) or {}) do
                if q.id==id and q.name==name and q.confirmed and not (q.held or q.lowXP or q.locked or q.dungeonNeedsPrior
                    or q.waitingForSpace or q.journeyUnavailable or q.journeyFailed or q.journeyCarriedStartItem)
                    and q.status=="Pick up" and q.min==record[1] and q.verifiedLevel
                    and q.exactXP==xp and q.journeyLiveOfferActor==actor and q.journeyLiveOfferEntity==entity
                    and field(q.journeyOffers,placeID)=="detail" then
                    local stamp=offerScope(result)
                    if stamp and safe(GetQuestID)==id and safe(UnitGUID,"questnpc")==spawn
                        and safe(UnitName,"questnpc")==actor and safe(panel.IsVisible,panel)==true
                        and safe(accept.IsVisible,accept)==true and safe(GetRewardXP)==xp
                        and safe(AT.GetLevelGuideCurrentDungeonVisit,result)==placeID then
                        return {place=place,quest=q,mapID=floor,stage="pickup",questID=id,actor=actor,spawn=spawn,xp=xp,
                            owner=stamp.owner,guid=stamp.guid,faction=stamp.faction,level=stamp.level,
                            label=name==actor and ("Review "..actor.."'s open quest.")
                                or "Pick up "..name.." from "..actor.."."}
                    end
                    return
                end
            end
            return
        end
    end
end

-- The native Accept panel can establish an offer in front of the player
-- even when no POI gives us a point. This proof is for review only.
local function openPickupDetail(row,result,scope,plan)
    local p,q=row.proof,row.quest
    local map=result.currentMap
    local Q=C_QuestLog
    if not (scope and row.stillUnheld and field(p,"kind")=="area" and field(p,"method")=="detail"
        and field(p,"actorEvidence")=="dialog_actor" and p.map==map and scope.rawMapID==map
        and p.owner==scope.owner and p.guid==scope.guid and title(p.actor) and positive(p.entity)
        and p.x==nil and p.y==nil and field(q,"journeyLiveOfferEntity")==p.entity
        and q.journeyLiveOfferActor==p.actor and safe(IsInInstance)==false and safe(UnitOnTaxi,"player")==false
        and safe(IsInRaid)==false and field(result.completed,q.id)==false
        and safe(Q and Q.IsQuestFlaggedCompleted,q.id)==false and safe(Q and Q.IsOnQuest,q.id)==false
        and safe(Q and Q.IsQuestDisabledForSession,q.id)==false and safe(Q and Q.IsQuestTrivial,q.id)==false
        and not AT.IsLevelingUpperBlackrockPrep(q.id,plan.id)
        and safe(AT.IsLevelingRazorfenExteriorQuest,q.id,plan.id)~=true) then return end
    local definition=field(AT.ForeverLevelGuideQuests,q.id)
    local minimum=field(definition,1)
    local families=safe(AT.ForeverDungeonsForQuest,q.id)
    if not (positive(minimum) and q.min==minimum and scope.level>=minimum
        and usable(families,"table") and #families==1 and families[1]==plan.title
        and chart(map) and safe(GetQuestID)==q.id and safe(GetTitleText)==q.name) then return end
    local panel,accept,info=_G.QuestFrameDetailPanel,_G.QuestFrameAcceptButton,_G.QuestInfoFrame
    if not (panel and accept and field(info,"acceptButton")==accept and field(info,"questLog")~=true
        and field(info,"mapView")~=true and safe(panel.IsVisible,panel)==true and safe(accept.IsVisible,accept)==true
        and safe(UnitExists,"questnpc")==true and safe(UnitIsPlayer,"questnpc")==false
        and safe(UnitName,"questnpc")==p.actor) then return end
    local actorGUID=safe(UnitGUID,"questnpc")
    if not (title(actorGUID) and #actorGUID<=128
        and tonumber(actorGUID:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%x]+$"))==p.entity) then return end
    local side=scope.faction=="Alliance" and 1 or 2
    local function signed(rows)
        for _,g in ipairs(rows or {}) do
            if g[1]==map and g[5]==p.entity and g[6]==p.actor and g[7]~=1
                and (g[4]==0 or g[4]==side) then return true end
        end
    end
    if signed(field(AT.LevelGuideQuestGivers,q.id)) or signed(field(AT.LevelGuideMoreOffers,q.id)) then
        return actorGUID
    end
end

local function nextPickupRank(row,map,scope,outside)
    local p=row.proof
    if p and field(p,"map")==map then
        if scope and outside and row.stillUnheld and field(p,"kind")=="point" and xy(p.x,p.y) and title(p.actor)
            and p.owner==scope.owner and p.guid==scope.guid then return 3 end
        return 2
    end
    return 1
end

-- The individual quest may be verifiably offered outside the suggested
-- run band. Use this same admission in Compare and in explicit Browse.
local function questOnlyCandidate(q,place)
    local id=field(q,"id")
    if not (positive(id) and positive(field(q,"exactXP")) and field(q,"held")==false
        and not field(q,"journeyCarriedStartItem") and not AT.IsLevelingUpperBlackrockPrep(id,place.id)
        and safe(AT.IsLevelingRazorfenExteriorQuest,id,place.id)~=true) then return end
    local memberships=safe(AT.ForeverDungeonsForQuest,id)
    return usable(memberships,"table") and #memberships==1 and memberships[1]==place.name
end
-- A complete, foreground NPC list proves only the individual offer.
-- Reuse one read per menu method in the already existing activity census.
local function readPickupMenu(map,method,memo)
    if memo[method]~=nil then return memo[method] or nil end
    memo[method]=false
    local locale=safe(GetLocale)
    local v,b=safe(GetBuildInfo)
    b=(type(b)=="string" or type(b)=="number") and tonumber(b)
    if not ((locale=="enUS" or locale=="enGB") and v=="1.60.1"
        and (b==71139 or b==71309 or b==71346) and chart(map)
        and safe(IsInInstance)==false and safe(UnitOnTaxi,"player")==false
        and safe(IsInRaid)==false and safe(UnitIsDeadOrGhost,"player")==false) then return end
    local gossip,greeter,detail=_G.GossipFrame,_G.QuestFrameGreetingPanel,_G.QuestFrameDetailPanel
    local api=C_GossipInfo
    local isGossip=method=="gossip"
    local pane,unit,count
    if isGossip then pane,unit,count=gossip,"npc",field(api,"GetNumAvailableQuests")
    else pane,unit,count=greeter,"questnpc",_G.GetNumAvailableQuests end
    local function visible()
        return safe(field(pane,"IsVisible"),pane)==true
            and (not isGossip or safe(field(pane,"IsShown"),pane)==true)
            and safe(field(detail,"IsVisible"),detail)~=true
            and (isGossip and safe(field(greeter,"IsVisible"),greeter)~=true
                or not isGossip and safe(field(gossip,"IsVisible"),gossip)~=true)
    end
    if not visible() or safe(UnitExists,unit)~=true or safe(UnitIsPlayer,unit)~=false then return end
    local guid,actor=safe(UnitGUID,unit),safe(UnitName,unit)
    local npc=title(guid) and #guid<=128 and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%x]+$"))
    local n=safe(count)
    if not (title(actor) and positive(npc) and positive(n) and n<=128) then return end
    local byID,seen={},0
    if isGossip then
        local list=safe(field(api,"GetAvailableQuests"))
        if not usable(list,"table") then return end
        for i,r in pairs(list) do
            local id,name,level=field(r,"questID"),field(r,"title"),field(r,"questLevel")
            local ignored,trivial=field(r,"isIgnored"),field(r,"isTrivial")
            if not (positive(i) and i<=n and positive(id) and not byID[id] and title(name)
                and (ignored==true or ignored==false) and (trivial==true or trivial==false)) then return end
            byID[id]={title=name,level=level,available=ignored==false and trivial==false}
            seen=seen+1
            if seen>n then return end
        end
    else
        for i=1,n do
            local trivial,_,_,_,id=safe(_G.GetAvailableQuestInfo,i)
            local name=safe(_G.GetAvailableTitle,i)
            if not (positive(id) and not byID[id] and title(name)
                and (trivial==0 or trivial==1 or trivial==true or trivial==false)) then return end
            byID[id]={title=name,available=trivial==false or trivial==0}
            seen=seen+1
        end
    end
    if seen~=n or safe(count)~=n or not visible() or safe(UnitGUID,unit)~=guid
        or safe(UnitName,unit)~=actor or safe(UnitExists,unit)~=true or safe(UnitIsPlayer,unit)~=false
        or safe(C_Map and C_Map.GetBestMapForUnit,"player")~=map then return end
    local menu={guid=guid,npc=npc,actor=actor,offers=byID}
    memo[method]=menu
    return menu
end

-- Shared with the cost forecast. This is live menu identity only.
AT.ReadLevelGuideNativePickupMenu=readPickupMenu

local function exactQuestOnlyPickup(q,result,place,owner,guid,map,below,state,p,stillUnheld,menuMemo)
    if not (state=="pickup" and stillUnheld and field(p,"kind")=="point" and p.map==map
        and p.owner==owner and p.guid==guid and positive(p.entity) and title(p.actor) and xy(p.x,p.y)) then return end
    local id=q.id
    if below then
        -- Below the normal run range, require the individual minimum
        -- and an exact current native offer, not just a map marker.
        local def=field(AT.ForeverLevelGuideQuests,id)
        local minimum,live=field(def,1),safe(UnitLevel,"player")
        if not (positive(minimum) and field(q,"min")==minimum and positive(live)
            and live>=minimum and live<place.lo and result.rawPlayerMap==map
            and field(result.completed,id)==false
            and safe(C_QuestLog and C_QuestLog.IsQuestDisabledForSession,id)==false
            and field(q,"journeyLiveOfferEntity")==p.entity) then return end
        if p.method~="detail" then
            if not (p.method=="gossip" or p.method=="greeting") then return end
            local Q=C_QuestLog
            local here=field(result,"pickupDialogue")
            local faction=safe(UnitFactionGroup,"player")
            local side=faction=="Alliance" and 1 or faction=="Horde" and 2
            if not (side and here and here.owner==owner and here.guid==guid and here.faction==faction
                and field(q,"journeyLiveOfferActor")==p.actor and title(field(def,9)) and field(def,9)==q.name
                and field(q,"verifiedLevel")==true and field(q,"eligible")==true
                and field(q,"journeyOffers") and q.journeyOffers[result.currentPlaceID]==p.method
                and safe(Q and Q.IsOnQuest,id)==false and safe(Q and Q.IsQuestFlaggedCompleted,id)==false
                and safe(Q and Q.IsRepeatableQuest,id)==false) then return end
            local menu=readPickupMenu(map,p.method,menuMemo)
            local offer=menu and menu.offers[id]
            local difficulty=offer and safe(Q and Q.GetQuestDifficultyLevel,id)
            if not (positive(difficulty) and difficulty==q.level and offer and menu.npc==p.entity and menu.actor==p.actor and offer.available
                and offer.title==q.name and (p.method~="gossip" or offer.level==q.level)
                and positive(q.exactXP) and safe(_G.GetQuestLogRewardXP,id)==q.exactXP) then return end
            local who,entity=safe(AT.MatchLevelGuideMapOfferContact,id,map,p.x,p.y,side)
            if who~=p.actor or entity~=p.entity then return end
            return true,menu.guid,difficulty
        end
    end
    return true
end

-- A coordinate-free offer at the NPC is useful even without a map marker.
-- Keep it separate from the mapped stop and from future dungeon rewards.
local function openPickupMenu(row,result,scope,place,memo)
    local q,p=row.quest,row.proof
    local map=result.currentMap
    if not (scope and scope.rawMapID==map and row.stillUnheld
        and field(p,"kind")=="area" and field(p,"actorEvidence")=="dialog_actor"
        and (p.method=="gossip" or p.method=="greeting") and p.map==map and p.x==nil and p.y==nil
        and p.owner==scope.owner and p.guid==scope.guid and positive(p.entity) and title(p.actor)
        and result.currentPlaceID=="zone:"..map
        and field(q,"journeyLiveOfferEntity")==p.entity and q.journeyLiveOfferActor==p.actor
        and field(field(q,"journeyOffers"),result.currentPlaceID)==p.method and field(q,"eligible")==true
        and questOnlyCandidate(q,place)) then return end
    local who=field(result,"pickupDialogue")
    local def=field(AT.ForeverLevelGuideQuests,q.id)
    local minimum=field(def,1)
    if not (who and who.owner==scope.owner and who.guid==scope.guid and who.faction==scope.faction
        and positive(minimum) and minimum==q.min and scope.level>=minimum and q.verifiedLevel==true
        and field(def,9)==q.name and title(q.name)
        and not (q.levelingPayoutDelay or q.levelingReputationDelay or q.levelingStandingGoal)
        and field(field(result,"completed"),q.id)==false
        and not field(field(scope.owner,"levelGuideTurnIns"),q.id)) then return end
    local menu=readPickupMenu(map,p.method,memo)
    local entry=menu and menu.offers[q.id]
    if not (entry and entry.available and entry.title==q.name and menu.actor==p.actor and menu.npc==p.entity) then return end
    local faction=scope.faction=="Alliance" and 1 or 2
    local function signed(rows)
        for _,g in ipairs(rows or {}) do
            if g[1]==map and g[5]==p.entity and g[6]==p.actor and g[7]~=1
                and (g[4]==0 or g[4]==faction) then return true end
        end
    end
    if not (signed(field(AT.LevelGuideQuestGivers,q.id)) or signed(field(AT.LevelGuideMoreOffers,q.id))) then return end
    local Q=C_QuestLog
    local difficulty=safe(Q and Q.GetQuestDifficultyLevel,q.id)
    if not (positive(difficulty) and difficulty==q.level and (p.method~="gossip" or entry.level==difficulty)
        and safe(_G.GetQuestLogRewardXP,q.id)==q.exactXP
        and safe(Q and Q.IsOnQuest,q.id)==false and safe(Q and Q.IsQuestFlaggedCompleted,q.id)==false
        and safe(Q and Q.IsQuestDisabledForSession,q.id)==false and safe(Q and Q.IsQuestTrivial,q.id)==false
        and safe(Q and Q.IsRepeatableQuest,q.id)==false and safe(Q and Q.IsQuestReplayable,q.id)~=true) then return end
    return menu.guid,difficulty
end

-- Accept a held exterior objective only where live quest identity,
-- phase, native map/point, and a matching unfinished objective witness
-- all agree. This is an objective preview, never instance access or XP.
local function heldExteriorObjective(result,q,scope)
    if not (scope and field(q,"held")==true and field(q,"confirmed")==true and field(q,"status")=="In log"
        and not (q.journeyUnavailable or q.journeyFailed or q.journeyActiveRepeat or q.levelingPayoutDelay
            or q.levelingReputationDelay or q.journeySplitDungeonProgress or q.journeyWingMap~=nil)
        and safe(IsInInstance)==false and safe(UnitOnTaxi,"player")==false
        and safe(IsInRaid)==false and safe(UnitIsDeadOrGhost,"player")==false) then return end
    local version,build=safe(GetBuildInfo)
    build=tonumber(build)
    if version~="1.60.1" or build~=71139 and build~=71309 and build~=71346 then return end
    local id=q.id
    local Q=C_QuestLog
    local def=field(AT.ForeverLevelGuideQuests,id)
    local signed=field(field(AT.NQTDB,"ObjectiveSpots"),id)
    if not (positive(id) and title(q.name) and field(def,9)==q.name and usable(signed,"table")
        and #signed>=1 and #signed<=8 and field(result.completed,id)==false
        and field(result.listedQuestIDs,id)==true and not (field(result.hiddenQuestIDs,id)
            or field(result.retiredPending,id) or field(field(scope.owner,"levelGuideTurnIns"),id))
        and safe(Q.IsOnQuest,id)==true and safe(Q.IsQuestFlaggedCompleted,id)==false
        and safe(Q.IsQuestDisabledForSession,id)==false and safe(Q.IsFailed,id)==false
        and safe(Q.IsRepeatableQuest,id)==false and safe(Q.IsQuestReplayable,id)~=true
        and safe(Q.ReadyForTurnIn,id)==false) then return end
    local starterSide,allowed
    local side=scope.faction=="Alliance" and 1 or 2
    for _,pack in ipairs({AT.LevelGuideQuestGivers or {},AT.LevelGuideMoreOffers or {}}) do
        for _,r in ipairs(field(pack,id) or {}) do
            local faction=field(r,4)
            if faction==0 or faction==1 or faction==2 then
                starterSide=true
                allowed=allowed or faction==0 or faction==side
            end
        end
    end
    if starterSide and not allowed then return end
    local index=safe(Q.GetLogIndexForQuestID,id)
    local row=positive(index) and index<=128 and safe(Q.GetInfo,index)
    local complete=field(row,"isComplete")
    if not (field(row,"questID")==id and field(row,"title")==q.name and field(row,"level")==field(def,2)
        and field(row,"isHeader")==false and field(row,"isHidden")==false and field(row,"isTask")==false
        and (complete==false or complete==0)) then return end
    local m=safe(Q.GetQuestUiMapID,id,true)
    local also=safe(_G.GetQuestUiMapID,id,true)
    local area=chart(m)
    if not (area and safe(AT.GetLevelGuidePlayerZoneChart,m)==m and (also==nil or also==0 or also==m)) then return end
    local x,y=safe(Q.GetNextWaypointForMap,id,m)
    if not (xy(x,y) and x>0 and y>0 and x<1 and y<1) then return end
    local phase=safe(AT.GetLevelGuideFollowHeldMapProof,q,"objectives",result)
    if field(phase,"map")~=m or phase.x~=x or phase.y~=y then return end
    local data,live=field(def,10),safe(Q.GetQuestObjectives,id)
    if not (usable(data,"table") and usable(live,"table") and #data>=1 and #data<=8 and #live==#data) then return end
    local matched,matchedText,matchIndex=false,nil,nil
    local count=0
    for i,o in pairs(live) do
        count=count+1
        if not positive(i) or i>#data or count>#data then return end
        local d=data[i]
        local kind=field(d,1)==1 and "monster" or field(d,1)==2 and "item"
        local entity,n=field(d,2),field(d,3)
        local liveID=kind=="item" and field(o,"itemID") or field(o,"npcID") or field(o,"creatureID")
        local done,have=field(o,"finished"),field(o,"numFulfilled")
        local text=field(o,"text")
        if not (kind and positive(entity) and positive(n) and field(o,"type")==kind and field(o,"numRequired")==n
            and (liveID==nil or liveID==entity) and title(text) and type(done)=="boolean" and number(have)
            and have%1==0 and have<=n and done==(have==n)
            and safe(AT.IsScriptedQuestObjective,id,o,text)==false) then return end
        for _,w in ipairs(signed) do
            local points=field(w,4)
            if field(w,1)==kind and field(w,2)==entity and field(w,3)==n
                and usable(points,"table") and #points>=1 and #points<=128 then
                for _,p in ipairs(points) do
                    if field(p,1)==m and xy(field(p,2),field(p,3)) and math.abs(x-p[2])+math.abs(y-p[3])<=.018 then
                        if done then return end -- old completed point cannot drive this phase
                        matched=true
                        if matchIndex==nil then matchIndex,matchedText=i,text
                        elseif matchIndex~=i then matchedText=nil end
                    end
                end
            end
        end
    end
    if matched and count==#data then return {map=m,area=area,x=x,y=y,objective=matchedText} end
end

-- Read-only Main guide alternative. A dungeon membership is not
-- evidence that the next objective requires entering its instance.
-- Limit native verification to listed, single-instance candidates with
-- an existing signed outdoor witness on this exact current chart.
function AT.GetLevelGuideExteriorPrepCandidates(result)
    local scope=offerScope(result)
    local map=field(result,"currentMap")
    if not (scope and scope.rawMapID==map and field(result,"currentPlaceID")=="zone:"..map
        and chart(map) and safe(AT.GetLevelGuidePlayerZoneChart,map)==map
        and scope.level<60 and safe(IsInInstance)==false and safe(IsIndoors)==false
        and safe(UnitOnTaxi,"player")==false and safe(IsInRaid)==false
        and safe(UnitIsDeadOrGhost,"player")==false) then return end
    local signed=field(AT.NQTDB,"ObjectiveSpots")
    local possible={}
    for id,present in pairs(field(result,"listedQuestIDs") or {}) do
        local spots=present==true and field(signed,id)
        if usable(spots,"table") then
            for _,spot in ipairs(spots) do
                for _,p in ipairs(field(spot,4) or {}) do
                    if field(p,1)==map then possible[id]=true;break end
                end
                if possible[id] then break end
            end
        end
    end
    if not next(possible) then return end
    local witnessed={}
    for _,place in ipairs(field(result,"places") or {}) do
        if matchingPlace(place) then
            for _,q in ipairs(field(place,"quests") or {}) do
                local id=field(q,"id")
                if possible[id] and field(q,"held")==true and field(q,"confirmed")==true
                    and field(q,"status")=="In log" and field(q,"eligible")==true and not field(q,"lowXP") then
                    local d=safe(AT.ForeverDungeonsForQuest,id)
                    if usable(d,"table") and #d==1 and field(d,1)==place.name then
                        if witnessed[id]~=nil then witnessed[id]=false
                        else witnessed[id]={place=place,quest=q} end
                    end
                end
            end
        end
    end
    local ids={}
    for id,entry in pairs(witnessed) do
        if entry then
            ids[#ids+1]=id
            if #ids>6 then return end -- too many plausible holds to pick a reliable cheap shortlist
        end
    end
    table.sort(ids)
    local resultSet={}
    for _,id in ipairs(ids) do
        local entry=witnessed[id]
        local p=heldExteriorObjective(result,entry.quest,scope)
        if p and p.map==map and title(p.objective) then
            resultSet[#resultSet+1]={questID=id,place=entry.place,quest=entry.quest,objective=p.objective,area=p.area,
                mapID=map,x=p.x,y=p.y,owner=scope.owner,guid=scope.guid,faction=scope.faction,level=scope.level}
        end
    end
    if #resultSet>0 then return resultSet end
end

-- Only the focused, independently signed pairs with a verified outdoor
-- predecessor contact. A native open detail is not a map point or a route.
local openDetailPriors={[166]=155,[914]=1490,[1445]=1444,[2936]=2935,
    [3527]=3520,[3528]=4787,[4024]=4023,[4063]=4062}
local function signedOpenPrerequisite(q,out,result,scope)
    local id,map,name=field(q,"id"),field(out,"map"),field(q,"name")
    local definition=field(AT.ForeverLevelGuideQuests,id)
    local actor,entity=field(q,"journeyLiveOfferActor"),field(q,"journeyLiveOfferEntity")
    local Q=C_QuestLog
    if not (map==scope.rawMapID and map==result.currentMap and out.id==result.currentPlaceID
        and out.id=="zone:"..map and title(name) and name==field(definition,9)
        and positive(field(definition,1)) and scope.level>=definition[1]
        and title(actor) and positive(entity) and safe(GetQuestID)==id and safe(GetTitleText)==name
        and safe(Q and Q.IsOnQuest,id)==false and safe(Q and Q.IsQuestFlaggedCompleted,id)==false
        and safe(Q and Q.IsFailed,id)==false and safe(UnitExists,"questnpc")==true
        and safe(UnitIsPlayer,"questnpc")==false and safe(UnitName,"questnpc")==actor) then return end
    local panel,accept,info=_G.QuestFrameDetailPanel,_G.QuestFrameAcceptButton,_G.QuestInfoFrame
    local function open()
        return panel and accept and field(info,"acceptButton")==accept
            and plain(info.questLog) and info.questLog~=true and plain(info.mapView) and info.mapView~=true
            and safe(panel.IsVisible,panel)==true and safe(accept.IsVisible,accept)==true
            and safe(accept.IsEnabled,accept)==true
    end
    if not open() or type(Q.GetLogIndexForQuestID)~="function" then return end
    local ok,index=pcall(Q.GetLogIndexForQuestID,id)
    if not ok or not plain(index) or (index~=nil and index~=0) then return end
    local spawn=safe(UnitGUID,"questnpc")
    if not (title(spawn) and #spawn<=128
        and tonumber(spawn:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%x]+$"))==entity) then return end
    local side=scope.faction=="Alliance" and 1 or 2
    local matched
    for _,g in ipairs(field(AT.LevelGuideQuestGivers,id) or {}) do
        if field(g,1)==map and (field(g,4)==0 or field(g,4)==side) and field(g,5)==entity
            and field(g,6)==actor and field(g,7)~=1 and xy(field(g,2),field(g,3)) then
            local signed,npc=safe(AT.MatchLevelGuideMapOfferContact,id,map,g[2],g[3],side)
            if signed==actor and npc==entity then
                if matched then return end
                matched=true
            end
        end
    end
    if matched and offerScope(result)==scope and open() and safe(GetQuestID)==id and safe(GetTitleText)==name
        and safe(UnitName,"questnpc")==actor and safe(UnitGUID,"questnpc")==spawn
        and safe(IsInInstance)==false and safe(UnitOnTaxi,"player")==false
        and safe(IsInRaid)==false and safe(UnitIsDeadOrGhost,"player")==false
        and safe(Q.IsOnQuest,id)==false and safe(Q.IsQuestFlaggedCompleted,id)==false
        and safe(Q.IsQuestDisabledForSession,id)==false then
        return {id=id,actor=actor}
    end
end

-- A hard-locked quest isn't an available quest row. Keep each eligible
-- independent blocker in a separate read-only Browse review. Never award
-- pickup availability, XP, party access or a route from a prerequisite.
local function dungeonPrerequisiteRecoveries(result,place,plan,scope,focusID)
    local step,barrier=field(plan.next,"kind"),plan.entryBarrier
    -- Informational key/door checks retain their own headline. The
    -- blocked quests may still be inspected below; actionable key work
    -- or a confirmed pickup must not be eclipsed by the review.
    local supplemental=field(barrier,"scope")=="scholomance_door" and field(barrier,"priority")==false
        and (step=="check_key" or step=="check_contact" or step=="check_door")
    local verifiedPickup=step=="pick_up" and plan.readyPickupCount>0
    local focused=positive(focusID) and step=="prerequisite" and field(plan.next,"questID")==focusID
    if not (scope and (focused or not focusID and (step=="scout" or supplemental or verifiedPickup))
        and (focused or plan.pending==0) and plan.accessStatus=="not_verified" and not (plan.aboveBand or plan.belowBand)
        and safe(IsInInstance)==false and safe(UnitOnTaxi,"player")==false) then return end
    local version,build=safe(GetBuildInfo)
    build=tonumber(build)
    if version~="1.60.1" or build~=71139 and build~=71309 and build~=71346 then return end
    local Q=C_QuestLog
    local known=AT.ForeverLevelGuideQuests
    local candidates,predecessorSet={},{}
    for _,r in ipairs(plan.rows) do
        local q=r.quest
        local state=field(q,"dungeonHardPrior")
        local locked=r.questID
        if r.state=="locked" and positive(locked) and (not focusID or focusID==locked)
            and (state=="unpaid_dungeon_prior" or state=="unknown_dungeon_prior") then
            local rule=safe(AT.GetLevelGuideDungeonPrerequisite,locked,field(known,locked),place)
            local predecessors=field(rule,9)
            if usable(predecessors,"table") and #predecessors>=1 and #predecessors<=2
                and (field(rule,5)==0 or field(rule,5)==(scope.faction=="Alliance" and 1 or 2))
                and title(q.name) and q.name==field(rule,4) and safe(Q and Q.IsOnQuest,locked)==false
                and safe(Q and Q.IsRepeatableQuest,locked)==false and safe(Q and Q.IsQuestDisabledForSession,locked)==false
                and safe(Q and Q.IsQuestFlaggedCompleted,locked)==false then
                for _,prior in ipairs(predecessors) do predecessorSet[prior]=true end
                candidates[#candidates+1]={id=locked,predecessors=predecessors,state=state,name=q.name}
            end
        end
    end
    if #candidates==0 then return nil,true end
    local otherHeld=false
    for _,r in ipairs(plan.rows) do
        if (r.state=="held" or r.state=="ready" or r.state=="reward_deferred" or r.state=="leg_done")
            and not predecessorSet[r.questID] then otherHeld=true;break end
    end
    -- A confirmed pickup or separate held dungeon quest stays in charge.
    -- Show the signed gates beside it, never as a competing first action.
    plan.prerequisiteInHeadline=focused or step=="scout" and not otherHeld
    local owner=scope.owner
    -- A locked dungeon follow-up can have an independently confirmed
    -- outdoor prerequisite pickup. Reuse the exact current offer census;
    -- recorded names, objectives and saved markers cannot stand in.
    local pickup={}
    local directID=focused and openDetailPriors[focusID]
    local direct
    local slots=safe(AT.GetLevelGuideFreeSlots,Q,result)
    if positive(slots) and safe(IsInRaid)==false and safe(UnitIsDeadOrGhost,"player")==false then
        local side=scope.faction=="Alliance" and 1 or 2
        for _,out in ipairs(field(result,"places") or {}) do
            if out.kind=="zone" and positive(out.map) and out.id=="zone:"..out.map then
                for _,q in ipairs(field(out,"quests") or {}) do
                    local method=predecessorSet[q.id] and field(q.journeyOffers,out.id)
                    if predecessorSet[q.id] and q.name==field(field(known,q.id),9)
                        and q.confirmed==true and q.eligible==true and q.status=="Pick up"
                        and not (q.held or q.locked or q.journeyUnavailable or q.journeyFailed
                            or q.journeyCarriedStartItem or q.levelingPayoutDelay or q.levelingReputationDelay
                            or field(result.hiddenQuestIDs,q.id) or field(result.retiredPending,q.id)
                            or field(result.pendingAccepted,q.id) or field(result.listedQuestIDs,q.id)
                            or field(owner.levelGuideTurnIns,q.id))
                        and field(result.completed,q.id)==false and safe(Q.IsQuestDisabledForSession,q.id)==false
                        and safe(Q.IsRepeatableQuest,q.id)==false and safe(Q.GetRequiredMoney,q.id)==0
                        and (method=="map_offer" or method=="detail" and q.id==directID) then
                        if method=="detail" then
                            local verified=signedOpenPrerequisite(q,out,result,scope)
                            if verified then
                                if direct~=nil then direct=false else direct=verified end
                            end
                        else
                            local point=field(q.levelingOfferPoints,out.id)
                            if field(point,"map")==out.map and xy(point.x,point.y) then
                                local actor,entity=safe(AT.MatchLevelGuideMapOfferContact,q.id,out.map,point.x,point.y,side)
                                local observed,_,nativeEntity=safe(AT.GetLevelGuideOfferActor,q,out.id)
                                local area=title(actor) and chart(out.map)
                                if area and positive(entity) and actor==observed
                                    and (nativeEntity==nil or nativeEntity==entity) then
                                    local previous=pickup[q.id]
                                    if previous==nil then
                                        pickup[q.id]={actor=actor,entity=entity,map=out.map,area=area,x=point.x,y=point.y}
                                    elseif previous and (previous.entity~=entity or previous.map~=out.map
                                        or previous.x~=point.x or previous.y~=point.y) then
                                        pickup[q.id]=false -- multiple verified alternatives, no one contact chosen
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    local function verifiedRecipient(prior,name)
        local map,actor,x,y,entity
        for _,out in ipairs(field(result,"places") or {}) do
            -- A prerequisite is sometimes itself a dungeon quest (e.g.
            -- Scholomance). Its exact outside recipient is independent
            -- of which catalog owns the held objective/quest.
            if field(out,"kind")=="zone" or field(out,"kind")=="dungeon" then
                for _,q in ipairs(field(out,"quests") or {}) do
                    if field(q,"id")==prior and field(q,"name")==name and field(q,"held")==true
                        and field(q,"confirmed")==true and field(q,"status")=="Turn in"
                        and not (field(q,"journeyUnavailable") or field(q,"journeyFailed")
                            or field(q,"journeyLiveIncomplete") or field(q,"levelingPayoutDelay")
                            or field(q,"levelingReputationDelay") or field(q,"journeyActiveRepeat")) then
                        local destination,contact,px,py,npc=safe(AT.GetLevelGuideReadyHandoff,q,result.currentMap,result,true,nil,true)
                        if chart(destination) and title(contact) then
                            if map and (map~=destination or actor~=contact) then return end
                            if xy(px,py) then
                                if x and (x~=px or y~=py) or entity and npc and entity~=npc then return end
                                x,y=px,py
                                entity=entity or npc
                            end
                            map,actor=destination,contact
                        end
                    end
                end
            end
        end
        if map then return actor,chart(map),map,x,y,entity end
    end
    local function verifiedPrerequisiteObjective(prior,name)
        local point
        for _,place in ipairs(field(result,"places") or {}) do
            if place.kind=="zone" or place.kind=="dungeon" then
                for _,q in ipairs(place.quests or {}) do
                    if q.id==prior and q.name==name and q.held and q.confirmed then
                        local here=heldExteriorObjective(result,q,scope)
                        if here then
                            if point and (point.map~=here.map or point.x~=here.x or point.y~=here.y) then return end
                            point=here
                        end
                    end
                end
            end
        end
        return point
    end
    local function corroboratedReady(prior,record)
        local definitions=field(record,10)
        local objectives=safe(Q.GetQuestObjectives,prior)
        if not (usable(definitions,"table") and usable(objectives,"table") and #definitions<=8
            and #definitions==#objectives) then return false end
        local present=0
        for k,row in pairs(objectives) do
            local need=field(row,"numRequired")
            if not (positive(k) and k<=#definitions and field(row,"finished")==true
                and positive(need) and field(field(definitions,k),3)==need
                and field(row,"numFulfilled")==need) then return false end
            present=present+1
        end
        return present==#definitions
    end
    local function check(candidate)
        local predecessors,state=candidate.predecessors,candidate.state
        local found,remaining,ambiguous=nil,true,false
        local offered,multiOffer
        local suffix={}
        for _,prior in ipairs(predecessors) do
            local record=field(known,prior)
            local name=field(record,9)
            if not (positive(prior) and title(name)) then return end
            suffix[prior]=name
            local held=safe(Q.IsOnQuest,prior)
            local completion=safe(Q.IsQuestFlaggedCompleted,prior)
            if held==true and completion==false and field(field(result,"listedQuestIDs"),prior)==true
                and not (field(field(result,"hiddenQuestIDs"),prior) or field(field(result,"retiredPending"),prior)
                    or field(field(owner,"levelGuideTurnIns"),prior)) and safe(Q.IsQuestDisabledForSession,prior)==false
                and safe(Q.IsFailed,prior)==false and safe(Q.IsRepeatableQuest,prior)==false then
                local index=safe(Q.GetLogIndexForQuestID,prior)
                local row=positive(index) and index<=512 and safe(Q.GetInfo,index)
                local ready,complete=safe(Q.ReadyForTurnIn,prior),safe(Q.IsComplete,prior)
                if field(row,"questID")==prior and field(row,"title")==name and field(row,"isHeader")==false
                    and field(row,"isHidden")==false and field(row,"isTask")==false
                    and field(row,"level")==field(record,2) and (ready==true and complete==true and corroboratedReady(prior,record)
                        or ready==false and complete==false) then
                    if found then ambiguous=true end -- never choose between both held OR alternatives
                    found=found or {id=prior,name=name,phase=ready and "ready" or "objectives"}
                else remaining=false end
            elseif held==false and completion==false then
                if pickup[prior] then
                    if offered then multiOffer=true end
                    offered=offered or prior
                end
            else remaining=false end
        end
        local contact=not (found or multiOffer) and remaining and state=="unpaid_dungeon_prior"
            and offered and pickup[offered]
        -- A current exact Accept receipt is only a headline for this
        -- deliberately selected blocker. Never offer a new map or button.
        local inPerson=direct and directID and candidate.id==focusID and not (found or offered or multiOffer)
            and remaining and state=="unpaid_dungeon_prior" and direct
        local root=found and found.id or contact and offered or inPerson and inPerson.id or predecessors[1]
        local name=suffix[root]
        local orBranches=#predecessors==2
        local qualified=found and remaining and not ambiguous and state=="unpaid_dungeon_prior"
        local phrase=(orBranches or name==candidate.name) and name..(" (#%d)"):format(root) or name
        local label
        if qualified then
            local period=phrase:find("[.!?]$") and "" or "."
            label=(found.phase=="ready" and "Ready to hand in: " or "Finish the objectives for ")..phrase..period
        elseif contact then
            label=("Pick up %s from %s in %s%s."):format(phrase,contact.actor,contact.area,
                orBranches and " (one prerequisite option)" or "")
        elseif inPerson then
            label=("Accept %s from %s in the open quest window%s."):format(phrase,inPerson.actor,
                orBranches and " (one prerequisite option)" or "")
        elseif orBranches then
            label=state=="unpaid_dungeon_prior" and "Complete either earlier A Taste of Flame quest (#4022 or #4023)."
                or "Check either earlier A Taste of Flame quest (#4022 or #4023)."
        elseif remaining and state=="unpaid_dungeon_prior" then
            label="Complete "..phrase.." first."
        else
            label="Check whether you completed "..phrase.."."
        end
        local actor,area,recipientMap,recipientX,recipientY,recipientEntity
        if qualified and found.phase=="ready" then
            actor,area,recipientMap,recipientX,recipientY,recipientEntity=verifiedRecipient(found.id,found.name)
        end
        if contact then actor,area=contact.actor,contact.area end
        local objective=qualified and found.phase=="objectives" and verifiedPrerequisiteObjective(found.id,found.name) or nil
        return {owner=owner,guid=scope.guid,faction=scope.faction,level=scope.level,raw=scope.rawMapID,place=place.id,
            blockedID=candidate.id,blockedName=candidate.name,priorID=qualified and found.id or contact and offered or nil,
            phase=qualified and found.phase or contact and "pickup" or inPerson and "open_detail" or nil,
            openPrerequisiteID=inPerson and inPerson.id or nil,
            priorName=(qualified or contact) and name or nil,label=label,actor=actor,area=area,
            entity=contact and contact.entity or nil,contactMap=contact and contact.map or nil,
            x=contact and contact.x or nil,y=contact and contact.y or nil,
            recipientMap=recipientMap,recipientX=recipientX,recipientY=recipientY,recipientEntity=recipientEntity,
            objective=objective}
    end
    local reviews={}
    for _,candidate in ipairs(candidates) do
        local value=check(candidate)
        if value then reviews[#reviews+1]=value end
    end
    table.sort(reviews,function(a,b)
        local function priority(x) return x.phase=="ready" and 4 or x.phase=="objectives" and 3
            or x.phase=="pickup" and 2 or 1 end
        local x,y=priority(a),priority(b)
        return x==y and a.blockedID<b.blockedID or x>y
    end)
    return #reviews>0 and reviews or nil,true
end

local function sameDungeonPrerequisite(a,b)
    if not (a and b and positive(a.priorID) and a.priorID==b.priorID) then return false end
    for _,k in ipairs({"owner","guid","faction","level","raw","place","blockedID","blockedName","priorName"}) do
        if a[k]~=b[k] then return false end
    end
    return true
end
function AT.SameDungeonPrerequisiteReview(a,b,samePhase)
    if not sameDungeonPrerequisite(a,b) then return false end
    if a.phase=="pickup" or b.phase=="pickup" then
        return a.phase==b.phase and a.actor==b.actor and a.area==b.area
            and a.entity==b.entity and a.contactMap==b.contactMap and (not samePhase or a.x==b.x and a.y==b.y)
    end
    return not samePhase or a.phase==b.phase
end

function AT.SameDungeonPrerequisiteReadyContact(a,b)
    return AT.SameDungeonPrerequisiteReview(a,b,true) and b.phase=="ready"
        and positive(b.recipientEntity) and a.recipientEntity==b.recipientEntity
        and a.actor==b.actor and a.area==b.area and a.recipientMap==b.recipientMap
        and a.recipientX==b.recipientX and a.recipientY==b.recipientY
end

-- Stock QuestPOIMapInfo has no NPC name. Join the exact signed NPC
-- returned by the existing ready resolver to this one native marker,
-- never a different same-name quest, an old starter or a guessed map.
-- Callers supply an already-validated current prerequisite review.
function AT.HasCurrentDungeonPrerequisiteReadyMarker(result,r,stockVisible)
    local map=field(r,"recipientMap")
    if not (field(r,"phase")=="ready" and positive(map) and positive(field(r,"priorID"))
        and positive(field(r,"recipientEntity")) and title(field(r,"actor")) and title(field(r,"area"))
        and xy(field(r,"recipientX"),field(r,"recipientY")) and r.recipientX>0 and r.recipientY>0
        and r.recipientX<1 and r.recipientY<1 and map==r.raw and map==field(result,"rawPlayerMap")
        and map==field(result,"currentMap") and field(result,"currentPlaceID")=="zone:"..map) then return end
    local side=r.faction=="Alliance" and 1 or r.faction=="Horde" and 2
    if not side then return end
    local witness
    local function agrees(pack)
        local refs=field(pack,r.priorID)
        if refs==nil then return true end
        if not (usable(refs,"table") and #refs<=16) then return end
        local count=0
        for i,ref in pairs(refs) do
            local faction=field(ref,6)
            if not (positive(i) and i<=#refs and (faction==0 or faction==1 or faction==2)) then return end
            if faction==0 or faction==side then
                local x,y=field(ref,2),field(ref,3)
                if field(ref,1)~=map or field(ref,4)~=1 or field(ref,5)~=r.recipientEntity
                    or field(ref,7)~=r.actor or not xy(x,y) then return end
                if math.abs(x-r.recipientX)<=.012 and math.abs(y-r.recipientY)<=.012 then witness=true end
            end
            count=count+1
        end
        return count==#refs
    end
    local db=AT.NQTDB
    if not (agrees(AT.ObservedQuestTurnIns) and agrees(AT.ForeverVerifiedEndpointReferences)
        and agrees(AT.ForeverSupplementalTurnInReferences) and agrees(field(db,"VerifiedCompletionTurnIns"))
        and witness) then return end
    local rows=safe(field(result,"capturedReadyPOIs"),map,r.priorID)
    if not (usable(rows,"table") and #rows<=256) then return end
    local count,found=0,false
    for i,row in pairs(rows) do
        if not (positive(i) and i<=#rows and usable(row,"table") and positive(field(row,"questID"))) then return end
        if row.questID==r.priorID then
            if found or field(row,"mapID")~=map or field(row,"x")~=r.recipientX or field(row,"y")~=r.recipientY
                or not plain(row.questGiverName) or row.questGiverName~=nil and row.questGiverName~=r.actor
                or field(row,"isQuestStart")~=false or field(row,"inProgress")~=false
                or field(row,"isMapIndicatorQuest")~=false
                or not plain(row.isDaily) or row.isDaily~=nil and row.isDaily~=false
                or not plain(row.childDepth)
                or row.childDepth~=nil and row.childDepth~=0 then return end
            if stockVisible and (not plain(row.isHidden) or row.isHidden~=nil and row.isHidden~=false
                or not plain(row.isAccountCompleted) or row.isAccountCompleted~=nil and row.isAccountCompleted~=false
                or not plain(row.isMapTransition) or row.isMapTransition~=nil and row.isMapTransition~=false) then return end
            found=true
        end
        count=count+1
    end
    return found and count==#rows
end

function AT.SameFocusedDungeonPrerequisite(a,b)
    if AT.SameDungeonPrerequisiteReview(a,b) then return true end
    -- The player is reading a particular prerequisite, not approving
    -- picked coordinates. Native acceptance can advance that same
    -- read-only detail; a different OR arm or a fresh offer cannot.
    return sameDungeonPrerequisite(a,b) and a.phase=="pickup" and (b.phase=="objectives" or b.phase=="ready")
end

function AT.ReadDungeonPrerequisiteReviewText(recovery)
    if not (recovery and positive(recovery.priorID)) then return end
    if recovery.phase=="pickup" then
        return recovery.label.."\n\nAfter finishing and turning it in, recheck the dungeon follow-up. "
            .."This is not the dungeon entrance or a route."
    end
    local Q=C_QuestLog
    local lines={}
    local list=safe(Q and Q.GetQuestObjectives,recovery.priorID)
    if usable(list,"table") and #list<=8 then
        for _,objective in ipairs(list) do
            local text=field(objective,"text")
            local done=field(objective,"finished")
            if title(text) and done==false then lines[#lines+1]=text end
        end
    end
    local opening="This quest is already in your log."
    if recovery.phase=="ready" then
        opening="Ready in your quest log. "
            ..(title(recovery.actor) and title(recovery.area) and ("Turn it in to %s in %s. "):format(recovery.actor,recovery.area)
                or "Check its recipient in your quest log. ")
            .."Then recheck the dungeon follow-up."
    end
    if recovery.phase~="ready" then
        local area=field(recovery.objective,"area")
        if title(area) then opening=opening.." Current objective in "..area..". This map does not plot a route." end
        opening=opening.."\n\n"..(#lines>0 and table.concat(lines,"\n") or "Check its remaining steps in WoW's quest log.")
    end
    return opening
end

-- This is the outside Magecraft contact step, not a Sunken Temple objective.
-- Reuse the signed existing objective summary only for the live selected row.
function AT.IsLevelGuideMagecraftExteriorPrep(result,q,scope,inside,instance)
    if instance~=109 or inside~=false or not scope or scope.faction~="Horde"
        or scope.level<50 or field(q,"id")~=8250 or q.name~="Magecraft"
        or q.held~=true or q.confirmed~=true or q.status~="In log" or q.journeyUnavailable or q.journeyFailed
        or safe(AT.ReadLevelGuideClassIdentity)~=8 or safe(UnitOnTaxi,"player")~=false
        or safe(IsInRaid)~=false or safe(UnitIsDeadOrGhost,"player")~=false then return end
    local locale=safe(GetLocale)
    local version,build=safe(GetBuildInfo)
    build=tonumber(build)
    if (locale~="enUS" and locale~="enGB") or version~="1.60.1"
        or build~=71139 and build~=71309 and build~=71346 then return end
    local d=field(AT.ForeverLevelGuideQuests,8250)
    local text=field(AT.LevelGuideObjectiveSummaries,8250)
    if field(d,1)~=50 or field(d,2)~=52 or field(d,3)~=0 or field(d,4)~=0 or field(d,9)~=q.name
        or not usable(field(d,10),"table") or #d[10]~=0
        or text~="Seek out Sanath Lim-yo and gain passage to see Archmage Xylem."
        or field(field(result,"listedQuestIDs"),8250)~=true or field(field(result,"completed"),8250)~=false
        or field(field(result,"hiddenQuestIDs"),8250) or field(field(result,"retiredPending"),8250) then return end
    local Q=C_QuestLog
    if safe(Q and Q.IsOnQuest,8250)~=true or safe(Q and Q.ReadyForTurnIn,8250)~=false
        or safe(Q and Q.IsQuestFlaggedCompleted,8250)~=false or safe(Q and Q.IsFailed,8250)~=false
        or safe(Q and Q.IsQuestDisabledForSession,8250)~=false then return end
    local index=safe(Q and Q.GetLogIndexForQuestID,8250)
    local row=positive(index) and safe(Q and Q.GetInfo,index)
    return field(row,"questID")==8250 and field(row,"title")==q.name
        and field(row,"isHeader")==false and field(row,"isHidden")==false and field(row,"isTask")==false
        and field(row,"isComplete")==false
end

-- Exact ordinary selected turn-in controls, independently verified with
-- current local markers. Specialized prep and credit-check quests stay out.
local ordinaryBrowseReady={
    ["dungeon:blackrock depths"]={[4263]=true,[4286]=true},
    ["dungeon:blackrock spire"]={[4701]=true,[4729]=true},
    ["dungeon:dire maul"]={[7441]=true,[7488]=true},
    ["dungeon:excavation site: wetlands"]={[95646]=true,[98815]=true},
}
function AT.IsOrdinaryDungeonBrowseReady(placeID,quest)
    return field(field(ordinaryBrowseReady,placeID),quest)==true
end
local function browseOrdinaryReadyCaption(result,place,plan,scope,visible)
    if not (scope and usable(visible,"table") and field(plan.next,"kind")=="scout"
        and not (plan.belowBand or plan.aboveBand or plan.arrival.inside or field(plan.preparation,"action") or plan.scene
            or plan.entryBarrier or plan.prerequisiteInHeadline or plan.groupStatus=="raid" or plan.groupStatus=="unknown")
        and plan.accessStatus=="not_verified" and plan.pending==0 and plan.readyPickupCount==0
        and plan.readyToTurnIn>0 and scope.rawMapID==result.currentMap
        and result.currentPlaceID=="zone:"..scope.rawMapID and result.historyLoaded==true) then return end
    local admitted=field(ordinaryBrowseReady,place.id)
    if not admitted then return end
    local current={}
    for _,r in ipairs(plan.rows) do
        if r.state=="ready" and r.browseNativeReady and admitted[r.questID] then current[r.questID]=r.quest end
    end
    local n,name=0,nil
    for _,row in ipairs(visible) do
        local q=field(current,field(row,"id"))
        local point=field(q,"dungeonBrowseReadyPoint")
        if point and point==field(row,"dungeonBrowseReadyPoint") and field(row,"dungeonCatalogState")=="ready"
            and field(q,"held")==true and field(q,"confirmed")==true and field(q,"eligible")==true
            and field(q,"name")==field(row,"name") and title(q.name) and field(q,"status")=="Turn in"
            and field(point,"owner")==scope.owner and field(point,"guid")==scope.guid
            and field(point,"faction")==scope.faction and field(point,"level")==scope.level
            and field(point,"raw")==scope.rawMapID and field(point,"place")==place.id
            and field(point,"priorID")==q.id and field(q,"journeyTurnInMap")==scope.rawMapID
            and field(q,"journeyTurnInActor")==field(point,"actor")
            and field(field(result,"listedQuestIDs"),q.id)==true and field(field(result,"completed"),q.id)==false
            and not (q.journeyLiveIncomplete or q.journeyUnavailable or q.journeyFailed or q.journeyActiveRepeat
                or q.journeyDialogActor or q.levelingPayoutDelay or q.levelingReputationDelay
                or q.waitingForWool or q.waitingForSilk or field(field(result,"hiddenQuestIDs"),q.id)
                or field(field(result,"retiredPending"),q.id) or field(field(result,"pendingAccepted"),q.id)
                or field(field(result,"duplicateListedQuestIDs"),q.id)
                or field(field(scope.owner,"levelGuideTurnIns"),q.id))
            and AT.HasCurrentDungeonPrerequisiteReadyMarker(result,point,true) then
            n,name=n+1,q.name
        end
    end
    if n==1 then return "Ready locally: "..name end
    if n>1 then return ("%d local hand-ins ready. Select a quest to review."):format(n) end
end

-- An exterior Ready row belongs to Browse, not the dungeon's
-- forecast/pickup pool. The existing render can pass same-paint native
-- reads and the exact already-captured local recipient, for text only.
local function browseExteriorReadyCaption(result,place,plan,scope,receipt,visible)
    local step=plan.next
    if not (scope and field(receipt,"result")==result and field(receipt,"place")==place
        and field(step,"kind")=="scout" and not (plan.belowBand or plan.aboveBand
            or plan.arrival.inside or plan.preparation or plan.scene or plan.entryBarrier
            or plan.prerequisiteInHeadline or plan.groupStatus=="raid" or plan.groupStatus=="unknown")
        and plan.pending==0 and plan.readyPickupCount==0 and plan.readyToTurnIn==0
        and plan.accessStatus=="not_verified" and scope.rawMapID==result.currentMap
        and result.currentPlaceID=="zone:"..scope.rawMapID and usable(visible,"table")) then return end
    local line
    local rows=field(receipt,"rows")
    for _,q in ipairs(visible) do
        local ready=field(rows,field(q,"id"))
        if ready and field(q,"dungeonExteriorPhase")==ready and field(q,"held")==true
            and field(q,"status")=="Turn in" and field(q,"dungeonCatalogState")=="ready"
            and not (field(q,"dungeonRepeatCycle") or field(q,"journeyLiveIncomplete")
                or field(q,"journeyUnavailable") or field(q,"journeyFailed") or field(q,"levelingPayoutDelay")
                or field(q,"levelingReputationDelay") or field(q,"waitingForWool") or field(q,"waitingForSilk"))
            and title(field(q,"name")) and field(ready,"ready")==true and field(ready,"place")==place.id
            and field(ready,"owner")==scope.owner and field(ready,"guid")==scope.guid
            and field(ready,"faction")==scope.faction and field(ready,"level")==scope.level
            and field(ready,"rawMapID")==scope.rawMapID and field(ready,"map")==scope.rawMapID then
            local point=field(ready,"point")
            if field(point,"nativeExterior")==true and field(point,"phase")=="turn_in"
                and field(point,"map")==scope.rawMapID and xy(field(point,"x"),field(point,"y"))
                and positive(field(point,"entity")) and title(field(point,"name")) and point.name==ready.actor then
                if line then return end -- more than one independently Ready row: leave the order to the player
                line="Turn in "..q.name.." to "..point.name.."."
            end
        end
    end
    return line
end

function AT.GetLevelGuideDungeonPlan(result,place,selectedQuestID,opts)
    local spec=matchingPlace(place)
    if not spec or not usable(result,"table") then return end
    local inspectScene=usable(opts,"table") and opts.passive~=true
    opts=usable(opts,"table") and opts or {}
    local faction=safe(UnitFactionGroup,"player")
    local entry=entrance(spec,faction)
    local groupStatus=group()
    local inside,kind=safe(IsInInstance)
    local _,_,_,_,_,_,_,instanceID=safe(GetInstanceInfo)
    local isHere=inside==true and kind=="party" and instanceID==spec[2]
    local floorID
    if isHere then
        local map=safe(C_Map and C_Map.GetBestMapForUnit,"player")
        -- Live instance ID proves arrival; only same-dungeon usable runtime
        -- charts prove floor. Never treat an art fallback as player's floor.
        if chart(map,true) and field(result,"currentPlaceID")==place.id and
            (field(result,"rawPlayerMap")==map or field(result,"currentMap")==map) then floorID=map end
    end
    local prep=spec[2]==2959 and not isHere
        and (opts.entryPrep or safe(AT.GetLevelGuideDungeonPrep,result,place)) or nil
    if field(prep,"stage")=="inside" then prep={action="Check attunement; the actual instance is not verified."} end
    local accessStatus=isHere and "inside" or spec[2]==2959 and "requires_attunement_check" or "not_verified"
    local plan={id=place.id,kind="dungeon",title=place.name,entry=entry,partyRequired=true,
        available=false,arrival={instanceID=spec[2],inside=isHere,floorID=floorID},
        groupStatus=groupStatus,accessStatus=accessStatus,readyPickupCount=0,pending=0,locked=0,
        inLogCount=0,readyToTurnIn=0,scouts=0,completed=0,legDone=0,unavailable=0,rows={},
        belowBand=number(result.level) and positive(place.lo) and result.level<place.lo or false,
        aboveBand=number(result.level) and positive(place.hi) and result.level>place.hi or false,
        rewardKnowledge={verifiedXP=0,estimatedXP=0,unknown=0,deferred=0,readyVerifiedXP=0},
        next=nil}
    if inspectScene and inside==false then plan.displayEntranceArea=displayCapitalEntrance(spec,place) end
    -- Optional observer from the open Browse panel. A key/quest witness
    -- cannot upgrade portal, floor, route or group evidence.
    if spec[2]==2959 and field(field(opts,"accessEvidence"),"next") then plan.accessEvidence=opts.accessEvidence end
    local intents=opts.intent==true
    local seen={}
    local paymentWaits=safe(AT.GetLevelGuidePaymentWaits,place,function(id)
        for _,q in ipairs(field(place,"quests") or {}) do
            if q.id==id and q.confirmed and q.held and q.status=="Turn in" and not q.journeyUnavailable and not q.journeyFailed then return true end
        end
    end) or {}
    local firstPick,firstPickRank,firstReady,firstHeld,firstLocked,selected
    local browsePickupIDs=inspectScene and not intents and selectedQuestID==nil
        and field(opts,"browsePickupIDs")
    local hiddenPickup
    local scope=offerScope(result)
    -- The signed Alliance note follows the Abandoned Hope turn-in.
    -- This is only same-paint context for the existing selected detail.
    if inspectScene and intents and selectedQuestID==4264 and place.id=="dungeon:blackrock depths"
        and scope and scope.faction=="Alliance" and scope.level>=50 and result.historyLoaded==true
        and result.onyxiaNotePrerequisiteUnpaid==true
        and field(result.completed,4242)==false and field(result.completed,4264)==false then
        local q=field(field(field(place,"dungeonBrowseCatalog"),"byID"),4264)
        if field(q,"dungeonReference")==true and field(q,"dungeonCatalogText")=="Availability unknown"
            and field(q,"held")==false and field(q,"confirmed")==false
            and not (field(result.carriedStarts,4264) or field(result.listedQuestIDs,4264)
                or field(result.pendingAccepted,4264) or field(result.hiddenQuestIDs,4264)
                or field(result.retiredPending,4264)) then
            plan.onyxiaNoteScope=scope
        end
    end
    local questOnly=inspectScene and scope and (plan.belowBand or plan.aboveBand)
        and inside==false and safe(UnitOnTaxi,"player")==false and positive(result.currentMap)
        and positive(safe(AT.GetLevelGuideFreeSlots,C_QuestLog,result))
    local earlyMenus=questOnly and {}
    local function add(q,lockedTable)
        if not usable(q,"table") or not positive(field(q,"id")) or seen[q.id] then return end
        seen[q.id]=true
        local selectedBand=questOnly and field(q,"fits")~=true and questOnlyCandidate(q,place)
        local explicit=inspectScene and intents and q.id==selectedQuestID
        local batchScope=explicit and scope and inside==false and not (plan.belowBand or plan.aboveBand) and scope or nil
        local state,proof,stillUnheld,browseNativeReady,selectedPoint=assess(q,result,place,paymentWaits,
            explicit,selectedBand,inspectScene,batchScope)
        if selectedBand and state=="pickup" then
            if exactQuestOnlyPickup(q,result,place,scope.owner,scope.guid,result.currentMap,plan.belowBand,state,proof,stillUnheld,earlyMenus) then
                state="quest_only_pickup"
            else state,proof="out_of_band",nil end
        end
        if lockedTable and state=="scout" then state="locked" end
        local r={state=state,questID=q.id,name=title(q.name) and q.name or ("Quest #"..q.id),proof=proof,quest=q,
            stillUnheld=stillUnheld or nil,browseNativeReady=opts.browseOrdinaryReadyRows and browseNativeReady or nil}
        plan.rows[#plan.rows+1]=r
        if plan.aboveBand and opts.aboveBandReward then opts.aboveBandReward(r,place) end
        if q.id==selectedQuestID then
            -- Leave the underlying row pending and keep all aggregate
            -- reward/capacity/order math unchanged.
            if selectedPoint then selected={state="pickup",questID=r.questID,name=r.name,quest=q,proof=selectedPoint}
            else selected=r end
        end
        local reward=plan.rewardKnowledge
        if state=="quest_only_pickup" then
            plan.questOnlyPickupCount=(plan.questOnlyPickupCount or 0)+1
        elseif state=="pickup" and opts.passive==true and safe(AT.IsLevelingRazorfenExteriorQuest,r.questID,place.id)==true then
            -- Explicit Browse keeps this related quest. It is not XP from
            -- entering the dungeon, nor a candidate for the same-contact stack.
            plan.exteriorPickupCount=(plan.exteriorPickupCount or 0)+1
        elseif state=="pickup" then
            plan.readyPickupCount=plan.readyPickupCount+1
            if opts.passive==true and opts.openDetail==true and not (plan.belowBand or plan.aboveBand) then
                r.openDetailActor=openPickupDetail(r,result,scope,plan)
                if r.openDetailActor then
                    -- One native Accept panel; do not choose between
                    -- contradictory rows claiming that same panel.
                    if plan.openPickup==nil then plan.openPickup=r
                    else plan.openPickup=false end
                elseif usable(opts.openMenus,"table") then
                    r.openMenuActor,r.openMenuLevel=openPickupMenu(r,result,scope,place,opts.openMenus)
                    local earlier=plan.openMenuPickup
                    if r.openMenuActor and (not earlier or q.exactXP>earlier.quest.exactXP
                        or q.exactXP==earlier.quest.exactXP and q.id<earlier.questID) then plan.openMenuPickup=r end
                end
            end
            -- A no-coordinate review must not eclipse a signed point.
            local rank=r.openDetailActor and 2.5 or r.openMenuActor and 2.4 or
                nextPickupRank(r,result.currentMap,scope,inside==false)
            if browsePickupIDs and not browsePickupIDs[q.id] then
                hiddenPickup=true
            elseif not firstPickRank or rank>firstPickRank or rank==2.4 and firstPickRank==2.4
                and plan.openMenuPickup==r then firstPick,firstPickRank=r,rank end
            -- Snapshot XP, not XP/h, max-level XP or guaranteed payout.
            -- Explicit multi-dungeon requirements stay deferred.
            local ids=safe(AT.ForeverDungeonsForQuest,q.id)
            if number(result.level) and result.level<60 then
                if usable(ids,"table") and #ids>1 then reward.deferred=reward.deferred+1
                elseif number(q.exactXP) then reward.verifiedXP=reward.verifiedXP+q.exactXP
                elseif number(q.estimatedXP) then reward.estimatedXP=reward.estimatedXP+q.estimatedXP
                else reward.unknown=reward.unknown+1 end
            end
        elseif state=="ready" then
            plan.readyToTurnIn=plan.readyToTurnIn+1
            if not firstReady then firstReady=r end
            if number(result.level) and result.level<60 and not q.lowXP and number(q.exactXP) then reward.readyVerifiedXP=reward.readyVerifiedXP+q.exactXP end
        elseif state=="held" then plan.inLogCount=plan.inLogCount+1;if not firstHeld then firstHeld=r end
        elseif state=="reward_deferred" then plan.inLogCount=plan.inLogCount+1;reward.deferred=reward.deferred+1
        elseif state=="pending" then plan.pending=plan.pending+1
        elseif state=="locked" then plan.locked=plan.locked+1;if not firstLocked then firstLocked=r end
        elseif state=="scout" then plan.scouts=plan.scouts+1
        elseif state=="completed" then plan.completed=plan.completed+1
        elseif state=="leg_done" then plan.legDone=plan.legDone+1
        elseif state=="unavailable" then plan.unavailable=plan.unavailable+1 end
    end
    local unique,locks=AT.GetUniqueDungeonQuestRows(place,true)
    for _,q in ipairs(unique) do add(q,locks[q.id]) end
    plan.available=plan.readyPickupCount>0 and not plan.belowBand and not plan.aboveBand

    local function next(kind,label,row,map,actor,x,y,evidence)
        plan.next={kind=kind,label=label,questID=row and row.questID,mapID=map,
            actor=actor,x=x,y=y,evidenceKind=evidence or (map and "chart_only" or "unverified"),
            canRoute=false}
    end
    if selected and selected.state=="quest_only_pickup" then
        local p=selected.proof
        -- This is the pickup, not a verified visit or a way to enter the
        -- dungeon. Do not add its XP or count it as an ordinary run option.
        next("pick_up","Pick up "..selected.name.." from "..p.actor..".",selected,p.map,p.actor,p.x,p.y,
            "verified_quest_only_pickup")
        return plan
    end
    if inspectScene and spec[2]==2998 then
        local scene=safe(AT.GetLevelGuideWetlandsExcavationEvidence,result,place,plan.arrival)
        local step=field(scene,"next")
        if step and (not selectedQuestID or step.questID==selectedQuestID) then
            plan.scene,plan.next=scene,step
            return plan
        end
    end
    local r=selected or (intents and firstReady or nil) or firstPick or (intents and (firstHeld or firstLocked) or nil)
    local status=r and r.state
    local upperWing=inspectScene and spec[2]==229
        and safe(AT.GetBlackrockSpireReadiness,result,place,selected and r.quest or nil,status,plan.arrival)
    plan.upperWing=upperWing or nil
    if inspectScene and intents and selected and (spec[2]==429 or spec[2]==289) then
        local charger=safe(AT.GetPaladinChargerEvidence,result,place,r.quest,status,plan.arrival)
        if charger then
            plan.paladinCharger=charger
            plan.preparation={note=charger.note}
            plan.next=charger.next
            return plan
        end
    end
    if inspectScene and intents and selected and spec[2]==209 and r.questID==80411 then
        local solo=safe(AT.GetKazdorSoloEvidence,result,place,r.quest,status)
        if solo then
            plan.kazdorSolo=solo
            plan.partyRequired=false -- this quest only, not ordinary Zul'Farrak
            plan.preparation={note=solo.note}
            plan.next=solo.next
            return plan
        end
    end
    local landmark
    if selected and opts.passive~=true and spec[2]==3001 and r.questID==95925 then
        landmark=safe(AT.GetShaperLandmarkEvidence,result,place,r.quest,status,plan.arrival)
    end
    if selected and opts.passive~=true and (status=="pickup" or status=="held") then
        plan.preparation=landmark or safe(AT.GetDungeonPreparationEvidence,result,place,r.quest,status,plan.arrival)
    end
    if upperWing and not plan.preparation then plan.preparation={note=upperWing.note} end
    if status=="ready" and intents then
        local m,actor,x,y=safe(AT.GetLevelGuideReadyHandoff,r.quest,entry.mapID or result.currentMap,result,true,true)
        if not positive(m) then
            m=field(r.quest,"journeyTurnInMap")
            actor=field(r.quest,"journeyDialogActor") or field(r.quest,"journeyTurnInActor")
            if not (chart(m) and title(actor)) then m,actor=nil,nil end
        end
        local recipient
        if not title(actor) then
            recipient=field(landmark,"recipient") or safe(AT.ResolveDungeonBrowseRecipient,result,place,r.quest,plan.arrival)
        end
        if recipient and (not positive(m) or m==recipient.mapID) then
            plan.recipient=recipient
            next("turn_in","Turn in "..r.name..(recipient.npc and " to " or " at ")..recipient.actor
                .." in "..recipient.area..".",r,recipient.mapID,recipient.actor,nil,nil,recipient.evidenceKind)
        else
            next("turn_in",title(actor) and ("Turn in "..r.name.." to "..actor..".") or
                ("Turn in "..r.name..". Check the recipient in your quest log."),r,m,actor,x,y,xy(x,y) and "verified_recipient_point")
        end
    elseif status=="pickup" and (plan.available or intents) then
        local p=r.proof
        local actor=field(p,"actor")
        local action=field(p,"kind")=="in_person" and "Accept "
            or field(p,"kind")=="point" and "Pick up " or "Check the offer for "
        if not p and r.quest.journeyCarriedStartItem then action="Use the item in your bags to start " end
        if r.openDetailActor or r.openMenuActor then
            next("pick_up","Review the open offer for "..r.name.." from "..actor..".",r,p.map,actor,
                nil,nil,"native_open_offer")
        else
            next("pick_up",action..r.name..(title(actor) and (" from "..actor) or "")..".",r,
                field(p,"map"),actor,field(p,"x"),field(p,"y"),field(p,"kind")=="point" and "verified_pickup_point")
        end
    elseif status=="pending" then
        next("capacity","Check your quest-log space before picking up "..r.name..".",r)
    elseif prep and intents and not selected and (not status or status=="locked" or status=="scout") then
        next("access_check",prep.action or "Check attunement before traveling.",nil,prep.map,prep.actor)
    elseif status=="locked" then
        local labels={}
        local known=AT.ForeverLevelGuideQuests
        for _,prior in ipairs(field(r.quest,"dungeonPrior") or {}) do
            local label=field(field(known,prior),9)
            if title(label) and #labels<3 then labels[#labels+1]=label end
        end
        local state=field(r.quest,"dungeonHardPrior")
        local label
        if state and r.questID==4024 and #labels==2 then
            label=(state=="unpaid_dungeon_prior" and "Complete either" or "Check whether you completed either")
                .." outdoor A Taste of Flame quest with Cyrus Therepentous first."
        elseif state and #labels==1 then
            local previous=labels[1]
            if previous==r.name then
                local id=field(field(r.quest,"dungeonPrior"),1)
                previous="the previous "..previous..(positive(id) and (" (#%d)"):format(id) or "").." quest"
            end
            if state=="unpaid_dungeon_prior" then label="Turn in "..previous.." before taking this dungeon quest."
            else label="Check whether you turned in "..previous.." before taking this dungeon quest." end
        end
        next("prerequisite",label or (#labels>0 and ("Check the prerequisite for "..r.name..": "..table.concat(labels,", ")..".")
            or ("A prerequisite for "..r.name.." is not confirmed.")),r)
    elseif status=="held" and intents then
        local objectiveChart=field(r.quest,"journeyLocalObjectiveMap")
        local substep=safe(AT.GetLevelGuideDungeonSubstep,r.quest)
        local submap,subtitle=field(substep,"map"),field(substep,"text")
        local outside=inspectScene and selected and not (substep or upperWing or prep
            or plan.preparation and plan.preparation.activeLabel or chart(objectiveChart))
            and heldExteriorObjective(result,r.quest,scope)
        if chart(submap) and title(subtitle) then
            next("objectives",subtitle,r,submap)
        elseif field(substep,"resolveBeforeEntry")==true then
            next("check_remaining",title(subtitle) and subtitle or "Check your next quest objective before entering.",r)
        elseif upperWing and title(upperWing.label) then
            next("quest_preparation",upperWing.label,r,nil,nil,nil,nil,"upper_wing_prep_only")
        elseif plan.preparation and title(plan.preparation.activeLabel) then
            next("quest_preparation",plan.preparation.activeLabel,r,plan.preparation.mapID,nil,nil,nil,
                plan.preparation.phase=="objectives" and "exact_quest_requirements" or "quest_requirements_only")
        elseif chart(objectiveChart) then
            next("objectives","Continue "..r.name.." in "..chart(objectiveChart)..".",r,objectiveChart)
        elseif outside then
            next("objectives","Continue "..r.name.." in "..outside.area.." before entering the dungeon.",
                r,outside.map,nil,nil,nil,"verified_exterior_objective")
        elseif inspectScene and selected and r.questID==8250
            and AT.IsLevelGuideMagecraftExteriorPrep(result,r.quest,scope,inside,spec[2]) then
            next("check_remaining","In Azshara, ask Sanath Lim-yo for passage to Archmage Xylem.",r,
                nil,nil,nil,nil,"recorded_magecraft_exterior_lead")
        elseif isHere then
            next("objectives","Continue "..r.name.." inside "..plan.title..".",r,floorID)
        elseif prep then
            next("access_check",prep.action or "Check attunement before traveling.",r,prep.map,prep.actor)
        elseif inside~=false then
            next("instance_check","Confirm your current instance before traveling.",r)
        elseif groupStatus~="formed" and AT.IsLevelingUpperBlackrockPrep(r.questID,place.id) then
            next("group","Check Upper-wing group access and quest credit before traveling.",r)
        elseif groupStatus~="formed" then
            next("group",groupStatus=="raid" and "Use a five-player party, not a raid, for dungeon quest credit."
                or "Check your party before heading to the entrance.",r)
        else
            next("entrance",entry.territoryWarning and "The entrance is in opposing-faction territory. Check a safe approach."
                or entry.detail or ("Look for the entrance to "..plan.title.."; confirm access before traveling."),
                r,entry.mapID,nil,entry.x,entry.y,entry.evidenceKind)
        end
    elseif status=="leg_done" then
        local other,chartID=safe(AT.GetLevelGuideNextDungeonStep,r.quest,result)
        next("check_remaining",other and "This dungeon leg is done. Check the remaining dungeon objective."
            or "This dungeon leg is done. Check the remaining quest objectives.",r,chartID)
    elseif status=="reward_deferred" then
        next("check_remaining","The reward is waiting on another quest step.",r)
    elseif prep and intents then next("access_check",prep.action or "Check attunement before traveling.",nil,prep.map,prep.actor)
    elseif plan.belowBand or plan.aboveBand then next("scout","Outside your current recommended level band.")
    elseif hiddenPickup and not firstPick then next("browse_filter","No verified pickups match this filter. Clear it to see other offers.")
    elseif status=="scout" or plan.scouts>0 then next("scout","Recorded starters are leads, not verified pickups.",r)
    else next("scout","No new verified dungeon pickup right now.") end
    if inspectScene and spec[2]==34 then
        if intents and selected then
            local resultStep=safe(AT.GetStockadeQuestEvidence,result,place,r.quest,status,plan.arrival)
            if resultStep then
                plan.stockadeQuest=resultStep
                plan.preparation={note=resultStep.note}
                local keepPoint=resultStep.stage=="handoff" and plan.next.kind=="turn_in"
                    and plan.next.actor==resultStep.next.actor and plan.next.mapID==resultStep.handoffMap
                if keepPoint then plan.next.label=resultStep.next.label
                else plan.next=resultStep.next end
            end
        elseif not selectedQuestID and plan.next.kind=="scout" and plan.readyPickupCount==0
            and plan.inLogCount==0 and plan.readyToTurnIn==0 then
            local follow=safe(AT.GetStockadeFollowUp,result,place)
            if follow then
                plan.stockadeFollowUp=follow
                plan.preparation={note=follow.note}
                plan.next=follow.next
            end
        end
    end
    if inspectScene and spec[2]==70 and not selectedQuestID and plan.next.kind=="scout"
        and not plan.belowBand and not plan.aboveBand and plan.readyPickupCount==0
        and plan.readyToTurnIn==0 and plan.inLogCount==0 then
        local follow=safe(AT.GetUldamanNecklaceFollowUp,result,place)
        if follow then
            plan.uldamanFollowUp=follow
            plan.preparation={note=follow.note}
            plan.next=follow.next
        end
    end
    if inspectScene and spec[2]==70 and intents and selected then
        local necklace=safe(AT.GetUldamanNecklaceEvidence,result,place,r.quest,status,plan.arrival)
        if necklace then
            plan.uldamanNecklace=necklace
            plan.preparation={note=necklace.note}
            if necklace.next then
                local keepPoint=necklace.stage=="handoff" and plan.next.kind=="turn_in"
                    and plan.next.actor==necklace.next.actor and plan.next.mapID==necklace.handoffMap
                if keepPoint then plan.next.label=necklace.next.label
                else plan.next=necklace.next end
            end
        end
    end
    if inspectScene and spec[2]==389 and intents and selected then
        local ragefire=safe(AT.GetRagefireQuestEvidence,result,place,r.quest,status,plan.arrival)
        if ragefire then
            plan.ragefireQuest=ragefire
            plan.preparation={note=ragefire.note}
            if ragefire.next.kind=="turn_in" and plan.next.kind=="turn_in" and plan.next.actor==ragefire.next.actor
                and (ragefire.handoffMap and plan.next.mapID==ragefire.handoffMap
                    or ragefire.stage=="maur_handoff" and ragefire.inside and positive(plan.arrival.floorID)
                        and plan.next.mapID==plan.arrival.floorID) then
                plan.next.label=ragefire.next.label
            else plan.next=ragefire.next end
        end
    end
    if inspectScene and spec[2]==33 and intents and selected then
        local shadowfang=safe(AT.GetShadowfangQuestEvidence,result,place,r.quest,status,plan.arrival)
        if shadowfang then
            plan.shadowfangQuest=shadowfang
            plan.preparation={note=shadowfang.note}
            if shadowfang.next.kind=="turn_in" and plan.next.kind=="turn_in" and plan.next.actor==shadowfang.next.actor
                and (shadowfang.handoffMap and plan.next.mapID==shadowfang.handoffMap
                    or shadowfang.stage=="vincent_handoff" and shadowfang.inside and positive(plan.arrival.floorID)
                        and plan.next.mapID==plan.arrival.floorID) then
                plan.next.label=shadowfang.next.label
            else plan.next=shadowfang.next end
        end
    end
    if inspectScene and spec[2]==2994 and intents and selected then
        local alcaz=safe(AT.GetAlcazQuestEvidence,result,place,r.quest,status,plan.arrival)
        if alcaz then
            plan.alcazQuest=alcaz
            plan.preparation={note=alcaz.note}
            if alcaz.stage=="handoff" and plan.next.kind=="turn_in" and plan.next.actor==alcaz.next.actor
                and plan.next.mapID==alcaz.handoffMap then
                plan.next.label=alcaz.next.label
            else plan.next=alcaz.next end
        end
    end
    if inspectScene and spec[2]==349 and intents and selected then
        local maraudon=safe(AT.GetMaraudonQuestEvidence,result,place,r.quest,status,plan.arrival)
        if maraudon then
            plan.maraudonQuest=maraudon
            plan.preparation={note=maraudon.note}
            if maraudon.exterior then plan.partyRequired=false end -- exact outdoor interaction only
            if maraudon.next.kind=="turn_in" and plan.next.kind=="turn_in" and plan.next.actor==maraudon.next.actor
                and (maraudon.handoffMap and plan.next.mapID==maraudon.handoffMap
                    or maraudon.cave and maraudon.inside and positive(plan.arrival.floorID) and plan.next.mapID==plan.arrival.floorID) then
                plan.next.label=maraudon.next.label
            else plan.next=maraudon.next end
        end
    end
    if inspectScene and spec[2]==43 and intents and selected then
        local wailing=safe(AT.GetWailingQuestEvidence,result,place,r.quest,status,plan.arrival)
        if wailing then
            plan.wailingQuest=wailing
            plan.preparation={note=wailing.note}
            if wailing.stage=="handoff" and plan.next.kind=="turn_in" and plan.next.actor==wailing.next.actor
                and (wailing.handoffMap and plan.next.mapID==wailing.handoffMap
                    or wailing.cave and wailing.inside and positive(plan.arrival.floorID) and plan.next.mapID==plan.arrival.floorID) then
                plan.next.label=wailing.next.label
            else plan.next=wailing.next end
        end
    end
    if inspectScene and (spec[2]==47 or spec[2]==129) and intents and selected then
        local chain=safe(AT.GetRazorfenChainEvidence,result,place,r.quest,status,plan.arrival)
        if chain then
            plan.razorfenChain=chain
            plan.preparation={note=chain.note}
            if chain.exterior then plan.partyRequired=false end -- only the known exterior leg
            if chain.next.kind=="turn_in" and plan.next.kind=="turn_in" and plan.next.actor==chain.next.actor
                and (chain.handoffMap and plan.next.mapID==chain.handoffMap
                    or chain.inDungeon and positive(plan.arrival.floorID) and plan.next.mapID==plan.arrival.floorID) then
                plan.next.label=chain.next.label
            else plan.next=chain.next end
        end
    end
    if inspectScene and spec[2]==36 and intents and selected and r.questID==92753 then
        local deadmines=safe(AT.GetDeadminesQuestEvidence,result,place,r.quest,status,plan.arrival)
        if deadmines then
            plan.deadminesQuest=deadmines
            plan.preparation={note=deadmines.note}
            -- Never reuse a recorded pickup as the exit. Preserve only a
            -- separate runtime recipient proof already accepted by Browse.
            if deadmines.stage=="exit_handoff" and plan.next.kind=="turn_in"
                and plan.next.actor=="Alba Fairmoon" and plan.next.mapID==1436
                and plan.next.evidenceKind=="verified_recipient_point" then
                plan.next.label=deadmines.next.label
            else plan.next=deadmines.next end
        end
    end
    if inspectScene and spec[2]==229 and intents and selected then
        local lower=safe(AT.GetLowerSpireQuestEvidence,result,place,r.quest,status)
        if lower then
            plan.lowerSpireQuest=lower
            plan.preparation={note=lower.note}
            if lower.next then
                local keepPoint=plan.next.kind=="turn_in" and plan.next.actor==lower.next.actor
                    and (lower.stage=="outside_handoff" and plan.next.mapID==lower.handoffMap
                        or (lower.stage=="bijou_ready" or lower.stage=="belongings_handoff")
                            and positive(plan.arrival.floorID) and plan.next.mapID==plan.arrival.floorID)
                if keepPoint then plan.next.label=lower.next.label
                else plan.next=lower.next end
            end
        end
    end
    if inspectScene and spec[2]==2974 and intents and selected then
        local blackmaw=safe(AT.GetBlackmawQuestEvidence,result,place,r.quest,status)
        if blackmaw then
            plan.blackmawQuest=blackmaw
            plan.preparation={note=blackmaw.note}
            if blackmaw.next then
                if blackmaw.stage=="outside_handoff" and plan.next.kind=="turn_in" and plan.next.actor==blackmaw.next.actor
                    and plan.next.mapID==blackmaw.handoffMap then plan.next.label=blackmaw.next.label
                else plan.next=blackmaw.next end
            end
        end
    end
    if inspectScene and spec[2]==3039 and intents and selected then
        local kroldok=safe(AT.GetKroldokQuestEvidence,result,place,r.quest,status)
        if kroldok then
            plan.kroldokQuest=kroldok
            plan.preparation={note=kroldok.note}
            if kroldok.next then
                local keepPoint=plan.next.kind=="turn_in" and (kroldok.stage=="mould_contact" and title(plan.next.actor)
                    or kroldok.stage=="outside_handoff" and plan.next.mapID==kroldok.handoffMap
                        and (plan.next.actor==kroldok.next.actor or kroldok.alias and plan.next.actor==kroldok.alias))
                if keepPoint then plan.next.label=kroldok.next.label
                else plan.next=kroldok.next end
            end
        end
    end
    if inspectScene and spec[2]==48 and intents and selected then
        local bfd=safe(AT.GetBlackfathomQuestEvidence,result,place,r.quest,status)
        if bfd then
            plan.blackfathomQuest=bfd
            plan.preparation={note=bfd.note}
            if bfd.next then
                local keepPoint=plan.next.kind=="turn_in" and plan.next.actor==bfd.next.actor
                    and (bfd.stage=="outside_handoff" and plan.next.mapID==bfd.handoffMap
                        or bfd.stage=="scout_handoff" and positive(plan.arrival.floorID)
                            and plan.next.mapID==plan.arrival.floorID)
                if keepPoint then plan.next.label=bfd.next.label
                else plan.next=bfd.next end
            end
        end
    end
    if inspectScene and spec[2]==3065 and intents and selected then
        local hall=safe(AT.GetHallOfThanesEvidence,result,place,r.quest,status)
        if hall then
            plan.hallOfThanes=hall
            plan.preparation={note=hall.note}
            if hall.next then
                local keepPoint=plan.next.kind=="turn_in" and plan.next.actor==hall.next.actor
                    and (hall.stage=="capital_handoff" and plan.next.mapID==hall.handoffMap
                        or hall.stage=="attendant_handoff" and positive(plan.arrival.floorID)
                            and plan.next.mapID==plan.arrival.floorID)
                if keepPoint then plan.next.label=hall.next.label
                else plan.next=hall.next end
            end
        end
    end
    if inspectScene and spec[2]==329 and intents and selected then
        local strath=safe(AT.GetStratholmeQuestEvidence,result,place,r.quest,status)
        if strath then
            plan.stratholmeQuest=strath
            plan.preparation={note=strath.note}
            if strath.next then
                if strath.stage=="duke_handoff" and plan.next.kind=="turn_in" and plan.next.actor==strath.next.actor
                    and plan.next.mapID==strath.handoffMap then
                    plan.next.label=strath.next.label
                elseif not (strath.stage=="rescue_reward" and plan.next.kind=="turn_in" and title(plan.next.actor)) then
                    plan.next=strath.next
                end
            end
        end
    end
    if inspectScene and spec[2]==2999 and intents and selected then
        local ruins=safe(AT.GetLordaeronQuestEvidence,result,place,r.quest,status)
        if ruins then
            plan.lordaeronQuest=ruins
            if scope and ruins.verifiedReadyConflict and ruins.stage=="check_credit" then
                local version,build=safe(GetBuildInfo)
                build=tonumber(build)
                if version=="1.60.1" and (build==71139 or build==71309 or build==71346) then
                    plan.lordaeronReadyConflict=ruins.questID -- current selected root display only
                end
            end
            plan.preparation={note=ruins.note}
            if ruins.next then
                if ruins.stage=="handoff" and plan.next.kind=="turn_in" and plan.next.actor==ruins.next.actor
                    and plan.next.mapID==ruins.handoffMap then
                    plan.next.label=ruins.next.label -- keep existing independent point/area proof
                else
                    plan.next=ruins.next
                end
            end
        end
    end
    if inspectScene and spec[2]==90 and intents and selected then
        local gate=safe(AT.GetGnomereganGateEvidence,result,place,r.quest,status)
        if gate then
            plan.gnomereganGate=gate
            plan.preparation={note=gate.note}
            if gate.next and (gate.next.kind~="turn_in" or plan.next.kind~="turn_in" or plan.next.actor~=gate.next.actor) then
                plan.next=gate.next
            end
        end
    end
    if inspectScene and spec[2]==109 and intents and selected then
        local altar=safe(AT.GetSunkenAltarEvidence,result,place,r.quest,status)
        if altar then
            plan.sunkenAltar=altar
            plan.preparation={note=altar.note}
            if altar.next and (altar.stage~="handoff" or plan.next.kind~="turn_in" or plan.next.actor~=altar.next.actor) then
                plan.next=altar.next
            end
        end
    end
    if inspectScene and spec[2]==230 and intents and selected and r.questID==4123 then
        local vault=safe(AT.GetBlackVaultEvidence,result,place,r.quest,status)
        if vault then
            plan.blackVault=vault
            plan.preparation={note=vault.note}
            if vault.stage~="handoff" or plan.next.kind~="turn_in" or plan.next.actor~="Maxwort Uberglint" then
                plan.next=vault.next
            end
        end
    end
    if inspectScene and spec[2]==230 and (not selectedQuestID or intents and selected) then
        local key=safe(AT.GetShadowforgeKeyEvidence,result,place,selected and r.quest or nil,status,plan.arrival)
        if key then
            plan.shadowforge=key
            plan.preparation={note=key.note}
            if selected and key.next then plan.next=key.next end
        end
    end
    if inspectScene and spec[2]==289 and not selectedQuestID then
        local barrier=safe(AT.GetScholomanceDoorEvidence,result,place,plan.arrival)
        if barrier then
            plan.entryBarrier=barrier
            plan.preparation={note=barrier.note}
            if barrier.next and (barrier.priority or plan.next.kind=="scout") then plan.next=barrier.next end
        end
    end
    if inspectScene and spec[2]==429 and intents and selected then
        local choice=safe(AT.GetDireMaulChoiceEvidence,result,place,r.quest,status,plan.arrival)
        if choice then
            plan.direMaulChoice=choice
            plan.preparation={note=choice.note}
            if choice.next then plan.next=choice.next end
        end
    end
    if spec[2]==2970 and opts.passive~=true then
        local scene=safe(AT.GetLevelGuideDrownedCityEvidence,result,place)
        local step=field(scene,"next")
        if step and (not selectedQuestID or step.questID==selectedQuestID) then
            -- A quest chain is not the entrance, does not grant access and
            -- must never rewrite the native portal/floor/party proof.
            plan.scene=scene
            plan.next=step
        end
    end
    if inspectScene and (not selectedQuestID or selected and selected.state=="locked") then
        local canReadExterior
        plan.prerequisiteRecoveries,canReadExterior=dungeonPrerequisiteRecoveries(result,place,plan,scope,selectedQuestID)
        if canReadExterior and not (selectedQuestID or intents) then
            plan.browseExteriorReadyCaption=browseExteriorReadyCaption(result,place,plan,scope,
                opts.browseExteriorReady,opts.browseExteriorReadyRows)
            if not plan.browseExteriorReadyCaption then
                plan.browseOrdinaryReadyCaption=browseOrdinaryReadyCaption(result,place,plan,scope,opts.browseOrdinaryReadyRows)
            end
        end
        -- Preserve consumers that expect a unique, unambiguous blocker.
        if plan.prerequisiteRecoveries and #plan.prerequisiteRecoveries==1 then
            plan.prerequisiteRecovery=plan.prerequisiteRecoveries[1]
        end
    end
    return plan
end

-- Instance bands are recommendations for the run, not proof that an
-- individual quest is unavailable. The cross-activity provider can
-- recover an exact pickup outside that band, not entry or a run's XP.
local function outsideBandPickup(result,place,owner,guid,map,below,earlyMenus)
    local best,step
    for _,q in ipairs(place.quests) do
        local id=field(q,"id")
        if questOnlyCandidate(q,place) then
            local state,p,stillUnheld=assess(q,result,place,{},false,true)
            local valid,menuGUID,menuLevel=exactQuestOnlyPickup(q,result,place,owner,guid,map,below,state,p,stillUnheld,earlyMenus)
            if valid and (not best or q.exactXP>best.quest.exactXP or q.exactXP==best.quest.exactXP and id<best.quest.id) then
                best={proof=p,quest=q,stillUnheld=true,earlyMenuGUID=menuGUID,earlyMenuLevel=menuLevel}
                step={kind="pick_up",questID=id,label="Pick up "..(title(q.name) and q.name or ("Quest #"..id)).." from "..p.actor..".",
                    mapID=map,x=p.x,y=p.y,actor=p.actor,evidenceKind="verified_pickup_point"}
            end
        end
    end
    return step,best
end

-- Cross-lane view for the Plan Board. Dungeon intent is explicit. Do not
-- use a held-only plan, old character snapshot, or projected local XY as a
-- new leveling recommendation. Rooms, portals and routes stay separate.
-- The native instance ID for Lower/Upper is shared; these signed Upper
-- quest IDs only alter wording and suppress generic pairing/party guidance.
function AT.IsLevelingUpperBlackrockPrep(questID,placeID)
    return placeID=="dungeon:blackrock spire" and (questID==6502 or questID==6602 or questID==7761)
end
local function comparePrepContact(p,owner,guid,map)
    local method=field(p,"method")
    return field(p,"kind")=="point" and field(p,"map")==map and field(p,"owner")==owner
        and field(p,"guid")==guid and positive(field(p,"entity")) and title(field(p,"actor"))
        and xy(field(p,"x"),field(p,"y")) and (method=="gossip" or method=="greeting" or method=="detail" or method=="map_offer")
end


-- Compare only a complete small set of distinct current map offers.
-- A cache of reported quest rewards is not a cleared instance, route,
-- or proof that these quests finish together in one visit.
local splitOrGatedRuns={[189]=true,[229]=true,[429]=true,[329]=true,[2959]=true}
-- An already accepted dungeon quest needs no second slot. Only use
-- complete, indexed native progress and the current by-ID reward.
-- A named stock row is not sufficient on its own when several stages
-- share a counter shape. Join the entire small native packet to the exact
-- catalog once, then expose the first still-pending row in stock order.
local function exactUnknownHeldDungeonProgress(id,recipe,live)
    local n=#recipe
    if n<1 or n>6 then return end
    local rows,objectiveIDs={},{}
    local count=0
    for i,o in pairs(live) do
        if not positive(i) or i>n or not usable(o,"table") then return end
        local a,b=o.objectiveID,o.objectiveId
        if not plain(a) or not plain(b) or a~=nil and not positive(a)
            or b~=nil and not positive(b) or a and b and a~=b then return end
        local native=a or b
        local kind=field(o,"type")
        local conflicting=kind=="item" and npcAliases or kind=="monster" and itemAliases
        local specific=kind=="item" and 3 or 2
        if not conflicting then return end
        for j=1,specific do
            local unexpected=o[conflicting[j]]
            if not plain(unexpected) or unexpected~=nil then return end
        end
        if native and objectiveIDs[native] then return end
        if native then objectiveIDs[native]=true end
        rows[i]={row=o,native=native}
        count=count+1
    end
    if count~=n then return end
    local slots,positions,entities={},{},{}
    local progress={total=n,complete=0,slotProof=slots}
    local first
    for i,t in ipairs(recipe) do
        local kind,entity,need=field(t,1),field(t,2),field(t,3)
        if (kind~=1 and kind~=2) or not positive(entity) or not positive(need) then return end
        local item=kind==2
        local name=item and field(AT.ForeverQuestItemNames,entity)
            or not item and field(field(field(AT.QuestMobData,"creatures"),entity),1)
        local key=kind..":"..entity
        if not title(name) or entities[key] then return end
        entities[key]=true
        local found,credit,label
        for j,v in ipairs(rows) do
            local o=v.row
            local amount=field(o,"numFulfilled")
            local text=field(o,"text")
            if field(o,"type")== (item and "item" or "monster")
                and number(amount) and amount%1==0 and amount<=need and field(o,"numRequired")==need
                and field(o,"finished")== (amount==need)
                and text==(item and "%s: %d/%d" or "%s slain: %d/%d"):format(name,amount,need)
                and counterIdentity(o,item and itemAliases or npcAliases,entity) then
                if found or positions[j] then return end
                found,credit,label=j,amount,text
            end
        end
        if not found or safe(AT.IsScriptedQuestObjective,id,rows[found].row,label)~=false
            or not item and safe(AT.IsScriptedQuestObjective,id,{type="monster",npcID=entity},name.." slain")~=false then return end
        positions[found]=true
        slots[i]={kind=kind,entity=entity,need=need,credit=credit,native=rows[found].native}
        if credit==need then progress.complete=progress.complete+1
        elseif not first or found<first then
            first,progress.currentSlot=found,i
            progress.name,progress.credit,progress.required,progress.ordinary=label,credit,need,true
        end
    end
    if first then
        progress.near=progress.required-progress.credit==1 and progress.complete==n-1
            and (progress.complete>0 or progress.credit>0)
        return true,progress
    end
    -- A full packet is not a native Ready, payout, or completion receipt.
end

local function sameUnknownHeldDungeonProgress(a,b)
    local x,y=field(a,"slotProof"),field(b,"slotProof")
    if x==nil and y==nil then return true end
    if type(x)~="table" or type(y)~="table" or #x~=#y or a.currentSlot~=b.currentSlot then return false end
    for i,s in ipairs(x) do
        local t=y[i]
        if not t or s.kind~=t.kind or s.entity~=t.entity or s.need~=t.need
            or s.credit~=t.credit or s.native~=t.native then return false end
    end
    return true
end

local function heldDungeonPayout(q,def,snapshot,strictIndex,reviewWithoutXP,mayOmitOne)
    local Q,id=C_QuestLog,q.id
    local index=safe(Q and Q.GetLogIndexForQuestID,id)
    local log=positive(index) and index<=512 and safe(Q.GetInfo,index)
    if not (field(log,"questID")==id and field(log,"title")==q.name
        and field(log,"isHeader")==false and field(log,"isHidden")==false
        and (not strictIndex or field(log,"isTask")==false and field(log,"level")==field(def,2))
        and q.held==true and q.status=="In log" and q.eligible==true
        and field(field(snapshot,"listedQuestIDs"),id)==true
        and safe(Q.IsOnQuest,id)==true and safe(Q.ReadyForTurnIn,id)==false and safe(Q.IsComplete,id)==false
        and safe(Q.IsFailed,id)==false and safe(Q.IsQuestFlaggedCompleted,id)==false) then return end
    if reviewWithoutXP then
        -- Only an ordinary returned nil means the reward is not reported.
        -- Zero, contradictions, missing APIs and protected/failed reads do
        -- not qualify for this optional review.
        if type(_G.GetQuestLogRewardXP)~="function" or type(Q.GetQuestRewardXP)~="function" then return end
        local a,reported=pcall(_G.GetQuestLogRewardXP,id)
        local b,reward=pcall(Q.GetQuestRewardXP,id)
        if not (a and b and plain(reported) and plain(reward) and reported==nil and reward==nil) then return end
    elseif safe(_G.GetQuestLogRewardXP,id)~=q.exactXP then return end
    local recipe=field(def,10)
    local live
    if mayOmitOne then
        if type(Q.GetQuestObjectives)~="function" then return end
        local ok,response=pcall(Q.GetQuestObjectives,id)
        if not ok or not plain(response) then return end
        if response==nil then return nil,nil,true end
        live=response
    else live=safe(Q.GetQuestObjectives,id) end
    if not (usable(recipe,"table") and #recipe>=1 and #recipe<=8
        and usable(live,"table") and #live==#recipe) then return end
    if reviewWithoutXP then
        if #recipe>1 then return exactUnknownHeldDungeonProgress(id,recipe,live) end
        -- The legacy singleton optional review still requires the same exact ordinary objective.
        -- Reuse the recorded identity with the stock named counter; do not
        -- treat an unlabelled, conflicting or scripted counter as authority.
        if #recipe~=1 then return end
        local o,cur=field(recipe,1),field(live,1)
        local kind,entity,units=field(o,1),field(o,2),field(o,3)
        local credit=field(cur,"numFulfilled")
        if not ((kind==1 or kind==2) and positive(entity) and positive(units)
            and number(credit) and credit%1==0 and credit<units
            and field(cur,"numRequired")==units and field(cur,"finished")==false
            and field(cur,"type")== (kind==1 and "monster" or "item")) then return end
        local name=kind==2 and field(AT.ForeverQuestItemNames,entity)
            or kind==1 and field(field(field(AT.QuestMobData,"creatures"),entity),1)
        if not title(name) or field(cur,"text")~=(kind==2 and "%s: %d/%d" or "%s slain: %d/%d"):format(name,credit,units) then return end
    end
    local shapes,entities={},{}
    for i=1,#recipe do
        local o=recipe[i]
        local kind=field(o,1)
        local units=field(o,3)
        if (kind~=1 and kind~=2) or not positive(units) then return end
        local k=(kind==1 and "monster" or "item")..":"..units
        shapes[k]=(shapes[k] or 0)+1
        local entity=field(o,2)
        if positive(entity) then
            if not entities[k] then entities[k]={} end
            entities[k][#entities[k]+1]=entity
        end
    end
    local pending,nativeCount
    local progress,seen={total=#recipe,complete=0},{ }
    local readable=true
    for k in pairs(live) do
        if not positive(k) or k>#recipe then return end
        nativeCount=(nativeCount or 0)+1
    end
    if nativeCount~=#recipe then return end
    for i=1,#live do
        local o=field(live,i)
        local kind,units,credit,done=field(o,"type"),field(o,"numRequired"),field(o,"numFulfilled"),field(o,"finished")
        if (kind~="monster" and kind~="item") or not positive(units) or not number(credit)
            or credit%1~=0 or credit>units or done~=(credit==units) then return end
        local k=kind..":"..units
        if not shapes[k] or shapes[k]==0 then return end
        shapes[k]=shapes[k]-1
        -- Never name a contradictory native alias. This annotation does
        -- not alter the prior course's reward/admission proof.
        local compatible
        for _,object in ipairs(entities[k] or {}) do
            local matches,explicit=counterIdentity(o,kind=="item" and itemAliases or npcAliases,object)
            local typed=kind..":"..object
            if matches and (not explicit or not seen[typed]) then
                if explicit then seen[typed]=true end
                compatible=true
                break
            end
        end
        if not compatible then readable=false end
        if done then progress.complete=progress.complete+1
        elseif not pending then
            local label=field(o,"text")
            progress.name=title(label) and label or nil
            progress.credit,progress.required=credit,units
            progress.ordinary=progress.name and safe(AT.IsScriptedQuestObjective,id,o,progress.name)==false
        end
        pending=pending or not done
    end
    if pending and readable then
        progress.near=progress.ordinary and progress.required-progress.credit==1
            and progress.total-progress.complete==1 and (progress.complete>0 or progress.credit>0)
        return true,progress,nil,mayOmitOne and live or nil
    end
    return pending
end

function AT.GetLevelingHeldDungeonObjectiveText(progress)
    if not (usable(progress,"table") and positive(field(progress,"total")) and number(field(progress,"complete"))) then return end
    local label=field(progress,"name")
    if not title(label) then
        if progress.complete>0 then return ("%d/%d objectives done. Check the next in your quest log. Already in your log."):format(progress.complete,progress.total) end
        return
    end
    local credit,required=field(progress,"credit"),field(progress,"required")
    if not (number(credit) and positive(required) and credit<required) then return end
    local counter=("%d/%d"):format(credit,required)
    if not label:find(counter,1,true) then label=label.." ("..counter..")" end
    return "Next: "..label..(progress.total>1 and ("; %d/%d objectives done"):format(progress.complete,progress.total) or "")
        ..". Already in your log."
end

local function dungeonHasDependency(from,to,known,db,place)
    local left,seen={from},{}
    for i=1,32 do
        if #left==0 then return false end
        local q=table.remove(left)
        if q==to then return true end
        if not seen[q] then
            seen[q]=true
            local direct=safe(AT.GetLevelGuideDungeonPrerequisite,q,field(known,q),place)
            local a=field(field(db,"RecordedStartPrerequisites"),q) or {}
            local b=field(field(db,"GuideChainPredecessors"),q) or {}
            local c=field(direct,9) or {}
            for _,t in ipairs({a,b,c}) do
                for _,prior in ipairs(t) do
                    if not positive(prior) or #left>=32 then return true end
                    left[#left+1]=prior
                end
            end
        end
    end
    return #left>0
end

local function dungeonPickupsForLevel(plan,place,snapshot,context,owner,guid,map,withHeld)
    local arrival,entry=plan.arrival,plan.entry
    local slots=field(context,"slots")
    if not (positive(slots) and slots>=(withHeld and 1 or 2) and context.rawMapID==map and context.raid==false
        and context.inInstance==false and context.onTaxi==false and title(place.name)
        and plan.accessStatus=="not_verified" and not splitOrGatedRuns[arrival.instanceID]
        and not entry.territoryWarning and positive(entry.mapID)
        and positive(plan.readyPickupCount) and plan.readyPickupCount<=math.min(3,slots)
        and plan.openPickup==nil and not (plan.aboveBand or plan.belowBand)) then return end
    if withHeld and not (plan.inLogCount>0 and plan.readyToTurnIn==0
        and plan.inLogCount+plan.readyPickupCount<=3 and not plan.openMenuPickup
        and safe(UnitIsDeadOrGhost,"player")==false and safe(IsInInstance)==false
        and safe(UnitOnTaxi,"player")==false and safe(IsInRaid)==false) then return end
    local known=AT.ForeverLevelGuideQuests
    local Q=C_QuestLog
    local db=AT.NQTDB or {}
    local members,ids,variants,items={},{},{},{}
    local heldCount,pickupCount=0,0
    for _,r in ipairs(plan.rows) do
        -- The base census marks later offers `batch` before this comparison.
        -- Do not call its in-slot subset the full set of confirmed pickups.
        if r.state=="pending" and field(r.quest,"waitingForSpace")=="batch" then return end
        local held=withHeld and r.state=="held"
        if r.state=="pickup" or held then
            local q,p,id=r.quest,r.proof,r.questID
            local def=field(known,id)
            local names=safe(AT.ForeverDungeonsForQuest,id)
            local objectives=field(def,10)
            if not (field(q,"confirmed")==true and field(q,"held")== (held==true) and field(q,"fits")==true
                and field(q,"verifiedLevel")==true and positive(field(q,"min")) and field(def,1)==q.min
                and context.level>=q.min and field(def,4)==81 and field(def,9)==q.name
                and title(q.name) and positive(field(q,"exactXP")) and field(snapshot.completed,id)==false
                and not (q.lowXP or q.journeyFailed or q.journeyUnavailable or q.waitingForSpace
                    or q.journeyActiveRepeat or q.journeyCarriedStartItem or q.levelingPayoutDelay
                    or q.levelingReputationDelay or q.levelingStandingGoal or q.dungeonNeedsPrior
                    or q.waitingForWool or q.waitingForSilk
                    or field(AT.ForeverLevelingCompletionWindows,id) or field(field(owner,"levelGuideTurnIns"),id))
                and not AT.IsLevelingUpperBlackrockPrep(id,place.id)
                and safe(AT.IsLevelingRazorfenExteriorQuest,id,place.id)~=true
                and usable(names,"table") and #names==1 and names[1]==place.name and usable(objectives,"table")
                and #objectives<=8 and (not withHeld or #objectives>=1) and not ids[id] and not variants[q.name]
                and safe(Q and Q.IsQuestFlaggedCompleted,id)==false
                and safe(Q and Q.IsQuestDisabledForSession,id)==false and safe(Q and Q.IsQuestTrivial,id)==false
                and safe(Q and Q.IsRepeatableQuest,id)==false and safe(Q and Q.GetRequiredMoney,id)==0) then return end
            local progress
            if held then
                local unfinished
                unfinished,progress=heldDungeonPayout(q,def,snapshot)
                if not unfinished then return end
            elseif not (r.stillUnheld and comparePrepContact(p,owner,guid,map) and p.method=="map_offer"
                and safe(Q and Q.IsOnQuest,id)==false and (not withHeld
                    or safe(_G.GetQuestLogRewardXP,id)==q.exactXP)) then return end
            for _,m in ipairs(members) do
                if dungeonHasDependency(id,m.questID,known,db,place)
                    or dungeonHasDependency(m.questID,id,known,db,place) then return end
            end
            -- Quest items for two payouts cannot be treated as separate
            -- just because the two pickups appear at different contacts.
            for _,o in ipairs(objectives) do
                if field(o,1)==2 then
                    local item=field(o,2)
                    if not positive(item) or items[item] and items[item]~=id then return end
                    items[item]=id
                elseif field(o,1)~=1 then return end
            end
            ids[id],variants[q.name]=true,true
            if held then
                heldCount=heldCount+1
                members[#members+1]={questID=id,name=q.name,xp=q.exactXP,held=true,progress=progress}
            else
                pickupCount=pickupCount+1
                members[#members+1]={questID=id,name=q.name,xp=q.exactXP,actor=p.actor,entity=p.entity,x=p.x,y=p.y}
            end
        end
    end
    if pickupCount~=plan.readyPickupCount or withHeld and heldCount~=plan.inLogCount then return end
    table.sort(members,function(a,b)return a.questID<b.questID end)
    return {owner=owner,guid=guid,faction=context.faction,level=context.level,mapID=map,
        placeID=place.id,instanceID=arrival.instanceID,entryMap=entry.mapID,members=members}
end

-- Review only the already-held part of an ordinary dungeon course.
-- Separate pending pickups do not consume these slots or make this a
-- verified run, a combined XP total, or a new recommendation.
-- The existing census owns membership/eligibility; refresh the same exact
-- stock held phase on use, without reading or writing routes.
local function heldReviewCandidate(plan,readyCount)
    local entry,arrival=plan.entry,plan.arrival
    return plan.inLogCount>=1 and plan.inLogCount<=3
        and plan.readyToTurnIn==(readyCount or 0) and not (plan.exteriorPickupCount or plan.openPickup or plan.openMenuPickup
            or plan.belowBand or plan.aboveBand or plan.accessStatus~="not_verified"
            or splitOrGatedRuns[arrival.instanceID] or entry.territoryWarning)
        and positive(entry.mapID) and positive(arrival.instanceID)
end
local function heldReviewScope(snapshot,c,map)
    local version,build=safe(GetBuildInfo)
    build=tonumber(build)
    return version=="1.60.1" and (build==71139 or build==71309 or build==71346)
        and c.aboveBandDungeonPrep~=false and c.rawMapID==map and snapshot.currentPlaceID=="zone:"..map
        and c.inInstance==false and c.onTaxi==false and c.raid==false
        and safe(IsInInstance)==false and safe(UnitOnTaxi,"player")==false and safe(IsInRaid)==false
        and safe(UnitIsDeadOrGhost,"player")==false and safe(AT.GetLevelGuidePlayerZoneChart,map)==map,build
end
-- This is only an accepted-quest review beside a plan. A signed local
-- contact helps scope the review; its position is never used as an action.
local function signedAboveBandHeld(q,def,c,map)
    local side=c.faction=="Alliance" and 1 or c.faction=="Horde" and 2
    local _,_,race=safe(UnitRace,"player")
    local locale=safe(GetLocale)
    if not (side and positive(race) and c.level==safe(UnitLevel,"player")
        and q.fits==false and safe(AT.QuestCatalogRaceAllows,field(def,5),race,side)==true
        and (locale=="enUS" or locale=="enGB")) then return end
    local match
    for _,g in ipairs(field(AT.LevelGuideQuestGivers,q.id) or {}) do
        local actor,npc=field(g,6),field(g,5)
        if field(g,1)==map and (field(g,4)==0 or field(g,4)==side)
            and title(actor) and positive(npc) and field(g,7)~=1 and xy(field(g,2),field(g,3)) then
            local a,n=safe(AT.MatchLevelGuideMapOfferContact,q.id,map,g[2],g[3],side)
            if a==actor and n==npc then
                if match then return end
                match=true
            end
        end
    end
    return match
end
local function partialHeldFaction(id,def,faction,build)
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side then return false end
    for _,g in ipairs(field(AT.LevelGuideQuestGivers,id) or {}) do
        local f=field(g,4)
        if (f==0 or f==side) and positive(field(g,1)) and positive(field(g,5)) and title(field(g,6))
            and field(g,7)~=1 then return true end
    end
    local g=field(AT.ForeverSourceLinkedQuestStarters,id)
    return field(g,6)==build and field(g,5)==field(def,9)
        and (field(g,3)==0 or field(g,3)==side) and positive(field(g,1)) and positive(field(g,2)) and title(field(g,4))
end
local function buildHeldDungeonReview(plan,place,snapshot,c,owner,guid,map,ready,aboveBand,reviewWithoutXP,reviewBuild)
    local Q=C_QuestLog
    local known,db=AT.ForeverLevelGuideQuests,AT.NQTDB or {}
    local members,seen,items,amount={},{},{},0
    local checked,packets,unavailable={},nil,nil
    -- The primary local review alone may salvage an ordinary two-quest
    -- pair. A successful no-data response is not a progress or XP receipt.
    local mayOmitOne=reviewBuild~=nil and plan.inLogCount==2
        and not (ready or aboveBand or reviewWithoutXP)
    if mayOmitOne then packets={} end
    if ready then
        local q=ready.quest
        local def=field(known,ready.questID)
        local recipe=field(def,10)
        -- The independently displayed payout does not make related work a
        -- second recommendation. Keep the ordinary anti-overlap checks.
        if not title(q.name) or q.name~=field(def,9) or not usable(recipe,"table") then return end
        seen[q.name]=true
        for _,o in ipairs(recipe) do
            if field(o,1)==2 then
                local item=field(o,2)
                if not positive(item) then return end
                items[item]=ready.questID
            end
        end
    end
    for _,r in ipairs(plan.rows) do
        if r.state=="held" or r.state=="reward_deferred" then
            local q,id=r.quest,r.questID
            local def=field(known,id)
            local minimum,kind,questName=field(def,1),field(def,4),field(def,9)
            local objs=field(def,10)
            local memberships=safe(AT.ForeverDungeonsForQuest,id)
            local nativeLevel=safe(Q and Q.GetQuestDifficultyLevel,id)
            if not (r.state=="held" and kind==81 and title(questName) and questName==q.name
                and positive(minimum) and minimum==q.min and c.level>=minimum and positive(nativeLevel)
                and nativeLevel==q.level and nativeLevel==field(def,2) and q.verifiedLevel and q.confirmed
                and (aboveBand and signedAboveBandHeld(q,def,c,map) or not aboveBand and q.fits)
                and (reviewWithoutXP and q.exactXP==nil and not q.levelingNoPayout
                    or not reviewWithoutXP and positive(q.exactXP))
                and field(snapshot.completed,id)==false and not seen[questName]
                and usable(memberships,"table") and #memberships==1 and field(memberships,1)==place.name
                and usable(objs,"table") and #objs>=1 and #objs<=8
                and not (q.lowXP or q.journeyUnavailable or q.journeyFailed or q.journeyActiveRepeat or q.journeyCarriedStartItem
                    or q.levelingPayoutDelay or q.levelingReputationDelay or q.levelingStandingGoal or q.dungeonNeedsPrior
                    or q.waitingForWool or q.waitingForSilk or field(snapshot.hiddenQuestIDs,id)
                    or field(snapshot.retiredPending,id) or field(owner.levelGuideTurnIns,id)
                    or field(AT.ForeverLevelingCompletionWindows,id))
                and not AT.IsLevelingUpperBlackrockPrep(id,place.id)
                and safe(AT.IsLevelingRazorfenExteriorQuest,id,place.id)~=true
                and safe(Q.IsQuestDisabledForSession,id)==false and safe(Q.IsQuestTrivial,id)==false
                and safe(Q.IsRepeatableQuest,id)==false and safe(Q.GetRequiredMoney,id)==0) then return end
            if reviewWithoutXP then
                local faction=c.faction=="Alliance" and 1 or c.faction=="Horde" and 2
                local race=safe(AT.ReadLevelGuideRaceIdentity)
                local locale=safe(GetLocale)
                if not (faction and positive(race) and (locale=="enUS" or locale=="enGB")
                    and field(def,8)==0 and safe(AT.QuestCatalogRaceAllows,field(def,5),race,faction)==true
                    and safe(Q.IsQuestReplayable,id)==false) then return end
            end
            local unfinished,progress,noPacket,packet=heldDungeonPayout(q,def,snapshot,true,reviewWithoutXP,mayOmitOne)
            if noPacket then
                if unavailable then return end
                unavailable=id
            elseif not unfinished or (aboveBand or reviewWithoutXP) and not (progress and progress.ordinary
                and AT.GetLevelingHeldDungeonObjectiveText(progress)) then return end
            if ready and (dungeonHasDependency(id,ready.questID,known,db,place)
                or dungeonHasDependency(ready.questID,id,known,db,place)) then return end
            for _,other in ipairs(checked) do
                if dungeonHasDependency(id,other,known,db,place) or dungeonHasDependency(other,id,known,db,place) then return end
            end
            for _,objective in ipairs(objs) do
                local k=field(objective,1)
                if noPacket and ((k~=1 and k~=2) or not positive(field(objective,2))
                    or not positive(field(objective,3))) then return end
                if k==2 then
                    local item=field(objective,2)
                    if not positive(item) or items[item] and items[item]~=id then return end
                    items[item]=id
                end
            end
            seen[questName]=true
            checked[#checked+1]=id
            if not noPacket then
                members[#members+1]={id=id,name=questName,xp=q.exactXP,progress=progress}
                if packets then packets[id]=packet end
                if not reviewWithoutXP then amount=amount+q.exactXP end
            end
        end
    end
    if #checked~=plan.inLogCount or #members==0 then return end
    if unavailable then
        -- A reduced card needs a fully matched ordinary objective on the
        -- row we show, not just a compatible counter shape or a static XP.
        local member=members[1]
        local duplicates=field(snapshot,"duplicateListedQuestIDs")
        if field(duplicates,member.id) or field(duplicates,unavailable)
            or not partialHeldFaction(member.id,field(known,member.id),c.faction,reviewBuild)
            or not partialHeldFaction(unavailable,field(known,unavailable),c.faction,reviewBuild) then return end
        local exact,progress=exactUnknownHeldDungeonProgress(member.id,field(field(known,member.id),10),packets[member.id] or {})
        if #members~=1 or not exact or not AT.GetLevelingHeldDungeonObjectiveText(progress) then return end
        member.progress=progress
    elseif #members~=plan.inLogCount then return end
    table.sort(members,function(a,b)
        local x,y=a.progress and a.progress.near==true,b.progress and b.progress.near==true
        if (not not x)~=(not not y) then return x==true end
        return a.id<b.id
    end)
    local first=members[1]
    local steps={}
    for i,m in ipairs(members) do
        steps[i]={kind="objectives",questID=m.id,title=m.name,
            detail=AT.GetLevelingHeldDungeonObjectiveText(m.progress)
                or "Already in your log. Review unfinished objectives in the Dungeon Guide.",
            liveDungeonProgress=true,actionable=i==1,routeEvidence="none"}
    end
    local entryName=plan.entry.name
    if not title(entryName) then return end
    if aboveBand then
        steps[#steps+1]={kind="inspect",title="Quest review only",
            detail="Your level is above the usual run range. No entry, travel or run is recommended.",
            actionable=false,routeEvidence="none"}
    else
        steps[#steps+1]={kind="inspect",title="Check party and entry",
            detail="Recorded entrance area: "..entryName..". Entry, travel and one run are not verified.",
            actionable=false,routeEvidence="unknown"}
    end
    return {kind="dungeon",stage="held_review",id=place.id..":held:"..first.id,title=place.name,mapID=map,
        disposition="actionable",steps=steps,heldMembers=members,
        evidence={available=0,reportedXP=amount,estimatedXP=0,unknownRewards=reviewWithoutXP and 1 or 0},
        token={owner=owner,guid=guid,level=c.level,faction=c.faction,mapID=map,rawMapID=map,placeID=place.id,
            questID=first.id,party=plan.groupStatus,entryMap=plan.entry.mapID,unavailableProgressQuest=unavailable,
            method=reviewWithoutXP and "compare_held_quest_without_reported_xp"
                or aboveBand and "above_band_held_quest_review" or "held_dungeon_review"}}
end

-- Compare already has a separate, scene-verified single hand-in. Retain
-- the other accepted work only for that exact ready row of the same
-- already assessed dungeon. Never reuse the ready row or its XP.
function AT.GetLevelingHeldDungeonReviewAlongsidePayout(snapshot,c,list,payout)
    local t=payout and payout.token
    local e=payout and payout.evidence
    local step=payout and payout.steps and #payout.steps==1 and payout.steps[1]
    local block=t and list and list.mixedHeldReviews
    local record=block and t.questID and block[t.questID]
    if not (record and list.mixedHeldSnapshot==snapshot
        and #list.heldReviews<2 and heldReviewScope(snapshot,c,c.mapID)
        and c.owner==AT.char and c.guid==safe(UnitGUID,"player") and c.faction==safe(UnitFactionGroup,"player")
        and t.owner==c.owner and t.guid==c.guid and t.mapID==c.mapID and t.rawMapID==c.rawMapID
        and t.faction==c.faction and t.level==c.level and t.placeID==snapshot.currentPlaceID
        and t.outdoor==false and t.method=="native_ready_point"
        and payout.kind=="payout" and payout.stage=="ready_turnin" and payout.disposition=="actionable"
        and e and e.available==1 and e.rewardScope=="observed_ready_turnin" and e.coversNextLevel==false
        and positive(e.reportedXP) and step and step.kind=="turnin" and step.questID==t.questID
        and step.actionable==true and step.reportedXP==e.reportedXP
        and step.mapID==c.mapID and step.actor==t.actor and xy(t.x,t.y) and step.x==t.x and step.y==t.y) then return end
    -- The stock captured recipient is authority for the exact point.
    -- An independently readable conflicting native destination blocks
    -- only the additional held review, not the existing payout card.
    local function agrees(fn)
        if type(fn)~="function" then return true end
        local ok,m=pcall(fn,t.questID,true)
        return ok and plain(m) and (m==nil or m==0 or m==c.mapID)
    end
    if not agrees(_G.GetQuestUiMapID) or not agrees(C_QuestLog and C_QuestLog.GetQuestUiMapID) then return end
    local plan,place,ready=record.plan,record.place,record.ready
    if plan.inLogCount>list.mixedHeldBudget or not heldReviewCandidate(plan,1)
        or ready.state~="ready" or ready.questID~=t.questID
        or not ready.quest.held or not ready.quest.confirmed or ready.quest.name~=step.title
        or ready.quest.status~="Turn in" or ready.quest.exactXP~=e.reportedXP then return end
    return buildHeldDungeonReview(plan,place,snapshot,c,c.owner,c.guid,c.mapID,ready)
end

function AT.SameLevelingHeldDungeonReview(a,b)
    if not (type(a)=="table" and type(b)=="table" and a.stage=="held_review" and b.stage=="held_review"
        and a.id==b.id and a.title==b.title and a.disposition==b.disposition and a.disposition=="actionable"
        and type(a.token)=="table" and type(b.token)=="table"
        and type(a.heldMembers)=="table" and type(b.heldMembers)=="table"
        and #a.heldMembers==#b.heldMembers) then return false end
    for _,k in ipairs({"owner","guid","faction","level","rawMapID","mapID","placeID","questID","party","entryMap","method","unavailableProgressQuest"}) do
        if a.token[k]~=b.token[k] then return false end
    end
    if a.token.method=="compare_held_quest_without_reported_xp"
        and (a.token.forecastSize~=b.token.forecastSize or a.token.partyCount~=b.token.partyCount
            or a.token.partyAuto~=b.token.partyAuto) then return false end
    for i,x in ipairs(a.heldMembers) do
        local y=b.heldMembers[i]
        if x.id~=y.id or x.name~=y.name or x.xp~=y.xp then return false end
        if a.token.method=="compare_held_quest_without_reported_xp"
            and not sameUnknownHeldDungeonProgress(x.progress,y.progress) then return false end
    end
    return true
end

-- Compare may inspect only the exact currently selected ordinary held
-- choice already assessed by this same snapshot. No new dungeon census.
function AT.GetLevelingHeldCompareWithoutXP(snapshot,c,list,choice,forecastSize,partyAuto)
    local map=field(c,"mapID")
    local candidate=field(field(list,"heldCompareSources"),field(choice,"place"))
    if not (candidate and field(list,"heldCompareSnapshot")==snapshot and c.dungeons==true
        and c.aboveBandDungeonPrep==true and c.owner==AT.char and choice.owner==AT.char
        and choice.guid==c.guid and c.guid==safe(UnitGUID,"player") and choice.held==true and choice.confirmed==true
        and candidate.questID==choice.id and c.level==safe(UnitLevel,"player") and offerScope(snapshot)
        and c.faction==safe(UnitFactionGroup,"player") and heldReviewScope(snapshot,c,map)
        and number(c.partyCount) and c.partyCount==safe(GetNumGroupMembers)
        and number(forecastSize) and forecastSize==snapshot.size and type(partyAuto)=="boolean"
        and candidate.plan.groupStatus==group() and candidate.plan.inLogCount==1
        and heldReviewCandidate(candidate.plan)) then return end
    local review=buildHeldDungeonReview(candidate.plan,candidate.place,snapshot,c,c.owner,c.guid,map,nil,nil,true)
    if not (review and review.token.questID==choice.id and #review.heldMembers==1) then return end
    review.token.forecastSize,review.token.partyCount,review.token.partyAuto=forecastSize,c.partyCount,partyAuto
    return review
end

-- Only an open Compare board consumes these already assessed sources.
-- At most two single-quest candidates; no new offer or dungeon census.
function AT.GetLevelingAboveBandHeldQuestReview(snapshot,c,list)
    local sources=list.aboveBandHeldSources
    if not sources or list.aboveBandHeldSnapshot~=snapshot or c.aboveBandDungeonPrep~=true
        or c.owner~=AT.char or c.guid~=safe(UnitGUID,"player") or c.faction~=safe(UnitFactionGroup,"player")
        or not heldReviewScope(snapshot,c,c.mapID) then return end
    for _,candidate in ipairs(sources) do
        local review=buildHeldDungeonReview(candidate.plan,candidate.place,snapshot,c,c.owner,c.guid,c.mapID,nil,true)
        if review then return review end
    end
end
-- Take the selected pickup's stop, not the dungeon's availability count.
-- Only exact independently assessed points at this same actor/position
-- share the stop count. This does not sum their rewards or assure slots
-- for the whole group. The selected action and every sibling stay separate.
local function dungeonPrepStopCounts(plan,place,owner,guid,map)
    local counts={}
    local function key(p)
        if comparePrepContact(p,owner,guid,map) then
            return ("%d:%s:%.17g:%.17g"):format(p.entity,p.actor,p.x,p.y)
        end
    end
    for _,row in ipairs(plan.rows) do
        if row.state=="pickup" and row.stillUnheld and field(row.quest,"eligible")==true
            and not AT.IsLevelingUpperBlackrockPrep(row.questID,place.id)
            and safe(AT.IsLevelingRazorfenExteriorQuest,row.questID,place.id)~=true then
            local k=key(row.proof)
            if k then
                local memberships=safe(AT.ForeverDungeonsForQuest,row.questID)
                if usable(memberships,"table") and #memberships==1 and memberships[1]==place.name then
                    counts[k]=(counts[k] or 0)+1
                end
            end
        end
    end
    return function(proof) return counts[key(proof)] or 1 end
end

-- Reuse the ordinary plan's already assessed rows. One exact local
-- candidate with no payout proof is only a wake hint, never an offer.
local function aboveBandRewardObserver(list,result,c)
    if not (c.aboveBandDungeonPrep==true and c.rawMapID==c.mapID and result.currentPlaceID=="zone:"..c.mapID
        and c.raid==false and c.inInstance==false and c.onTaxi==false and positive(c.slots)) then return end
    local side=c.faction=="Alliance" and 1 or c.faction=="Horde" and 2
    local owned=field(result.compareOwnedStarts,c.mapID)
    if not (side and usable(owned,"table") and next(owned)) then return end
    return function(row,place)
        local q,id=row.quest,row.questID
        local hints=list.aboveBandRewardHints
        if hints and #hints>=4 then return end
        if field(owned,id)==true and (row.state=="out_of_band" or row.state=="pickup")
            and q.confirmed and q.availableHere and q.verifiedLevel and q.eligible==true
            and q.status=="Pick up" and q.held==false and not q.lowXP and q.exactXP==nil
            and field(q.journeyOffers,result.currentPlaceID)=="map_offer"
            and not (q.levelingNoPayout or q.levelingPayoutDelay or q.levelingReputationDelay
                or q.levelingStandingGoal or q.journeyCarriedStartItem or q.dungeonNeedsPrior)
            and field(result.completed,id)==false and not AT.IsLevelingUpperBlackrockPrep(id,place.id)
            and safe(AT.IsLevelingRazorfenExteriorQuest,id,place.id)~=true then
            local point=field(q.levelingOfferPoints,result.currentPlaceID)
            local minimum=field(field(AT.ForeverLevelGuideQuests,id),1)
            local memberships=safe(AT.ForeverDungeonsForQuest,id)
            if field(point,"stockAnonymous")==true and point.map==c.mapID and xy(point.x,point.y)
                and title(point.catalogActor) and positive(point.catalogEntity)
                and positive(minimum) and minimum==q.min and c.level>=minimum
                and usable(memberships,"table") and #memberships==1 and memberships[1]==place.name then
                local actor,entity=safe(AT.MatchLevelGuideMapOfferContact,id,c.mapID,point.x,point.y,side)
                if actor==point.catalogActor and entity==point.catalogEntity then
                    hints=hints or {}
                    hints[#hints+1]={questID=id,actor=actor,entity=entity,x=point.x,y=point.y}
                    list.aboveBandRewardHints=hints
                end
            end
        end
    end
end

function AT.CollectLevelingDungeonActivities(snapshot,context)
    local list={}
    local owner,guid,map=field(context,"owner"),field(context,"guid"),field(context,"mapID")
    if field(context,"dungeons")~=true or not usable(snapshot,"table")
        or not owner or owner~=AT.char or not title(guid) or guid~=safe(UnitGUID,"player")
        or not offerScope(snapshot)
        or not positive(map) or snapshot.currentMap~=map
        or field(context,"level")~=snapshot.level or not number(snapshot.level) or snapshot.level>=60
        or field(context,"faction")~=safe(UnitFactionGroup,"player") then return list end
    local courses,earlyMenus,heldReviews={},{},{}
    local canHeldReview,heldBuild=heldReviewScope(snapshot,context,map)
    local heldBudget=6
    local mixedHeld,mixedCount={},0
    local rememberReward=aboveBandRewardObserver(list,snapshot,context)
    for _,place in ipairs(field(snapshot,"places") or {}) do
        if matchingPlace(place) and #(field(place,"quests") or {})>0 then
            local plan=AT.GetLevelGuideDungeonPlan(snapshot,place,nil,{passive=true,
                openDetail=field(context,"aboveBandDungeonPrep")~=false,
                openMenus=field(context,"aboveBandDungeonPrep")~=false and earlyMenus or nil,
                aboveBandReward=rememberReward})
            local step=plan and plan.available and plan.next
            local above,below,verifiedRow
            if plan and (plan.aboveBand or plan.belowBand) and field(context,"aboveBandDungeonPrep")==true
                and safe(IsInInstance)==false and safe(UnitOnTaxi,"player")==false
                and number(context.slots) and context.slots>=1 then
                step,verifiedRow=outsideBandPickup(snapshot,place,owner,guid,map,plan.belowBand,earlyMenus)
                above=verifiedRow~=nil and plan.aboveBand
                below=verifiedRow~=nil and plan.belowBand
            end
            if canHeldReview and context.aboveBandDungeonPrep==true and plan and plan.aboveBand and not plan.belowBand
                and plan.inLogCount==1 and plan.readyToTurnIn==0
                and (plan.accessStatus=="not_verified" or plan.accessStatus=="requires_attunement_check")
                and field(field(plan,"entry"),"territoryWarning")~=true
                and positive(field(field(plan,"entry"),"mapID")) then
                local sources=list.aboveBandHeldSources
                if not sources or #sources<2 then
                    sources=sources or {}
                    sources[#sources+1]={plan=plan,place=place}
                    list.aboveBandHeldSources,list.aboveBandHeldSnapshot=sources,snapshot
                end
            end
            if canHeldReview and #heldReviews<2 and plan
                and heldReviewCandidate(plan) and plan.inLogCount<=heldBudget then
                heldBudget=heldBudget-plan.inLogCount
                local review=buildHeldDungeonReview(plan,place,snapshot,context,owner,guid,map,nil,nil,nil,heldBuild)
                if review then heldReviews[#heldReviews+1]=review
                elseif plan.inLogCount==1 then
                    for _,row in ipairs(plan.rows) do
                        if row.state=="held" and row.quest.exactXP==nil and positive(row.questID) then
                            local sources=list.heldCompareSources or {}
                            sources[place.id]={plan=plan,place=place,questID=row.questID}
                            list.heldCompareSources,list.heldCompareSnapshot=sources,snapshot
                            break
                        end
                    end
                end
            elseif canHeldReview and mixedCount<6 and #heldReviews<2 and plan and heldReviewCandidate(plan,1) then
                -- Save only the assessed rows. No new stock or quest reads
                -- unless Compare proves the matching ready payout.
                for _,r in ipairs(plan.rows) do
                    if r.state=="ready" then
                        local id=r.questID
                        mixedHeld[id]=mixedHeld[id]==nil and {plan=plan,place=place,ready=r} or false
                        mixedCount=mixedCount+1
                        break
                    end
                end
            end
            if step and step.kind=="pick_up" then
                local p,quest,stillUnheld,openActor,menuLevel
                if above or below then p,quest,stillUnheld=verifiedRow.proof,verifiedRow.quest,verifiedRow.stillUnheld
                else
                    for _,row in ipairs(plan.rows) do
                        if row.questID==step.questID then
                            p,quest,stillUnheld,openActor=row.proof,row.quest,row.stillUnheld,row.openDetailActor or row.openMenuActor
                            menuLevel=row.openMenuLevel
                            break
                        end
                    end
                end
                local localMethod=p and (p.method=="gossip" or p.method=="greeting" or p.method=="detail" or p.method=="map_offer")
                local inPerson=openActor and step.evidenceKind=="native_open_offer" and context.rawMapID==map
                    and not (above or below)
                local checked=(step.evidenceKind=="verified_pickup_point" or inPerson) and step.mapID==map and title(step.actor)
                    and stillUnheld and localMethod and p.owner==owner and p.guid==guid
                    and number(context.slots) and context.slots>=1 and safe(IsInInstance)==false
                -- The board presents this one named pickup, not every
                -- quest in the dungeon. Do not sum deferred/split rewards.
                local memberships=safe(AT.ForeverDungeonsForQuest,step.questID)
                local mixed=usable(memberships,"table") and #memberships>1
                local exact=not mixed and field(quest,"exactXP")
                local estimate=not mixed and field(quest,"estimatedXP")
                local scoped=not (above or below or inPerson)
                local countAtStop=checked and scoped and not mixed and dungeonPrepStopCounts(plan,place,owner,guid,map)
                local primaryCount=checked and (countAtStop and countAtStop(p) or 1) or 0
                local wide=scoped and plan.readyPickupCount or nil
                list[#list+1]={kind="dungeon",stage="prep",id=place.id..":"..step.questID,title=place.name,mapID=step.mapID,
                    disposition=checked and "actionable" or "preview",
                    evidence={available=primaryCount,dungeonOffers=wide,rewardScope="after_dungeon_quest",
                        reportedZeroRewards=inPerson and exact==0 and quest.levelingNoPayout==true and 1 or nil,
                        reportedXP=number(exact) and exact or 0,estimatedXP=not number(exact) and number(estimate) and estimate or 0,
                        unknownRewards=not (number(exact) or number(estimate)) and 1 or 0,
                        deferredRewards=mixed and 1 or 0,scouts=plan.scouts},
                    steps={{kind="pickup",actionable=checked or false,title=step.label,questID=step.questID,mapID=step.mapID,
                        x=step.x,y=step.y,actor=step.actor,routeEvidence=inPerson and "none" or step.mapID and "scene" or "unknown"}},
                    blockers={"Dungeon access and route not verified."},
                    readiness={party=plan.groupStatus=="formed" and "formed" or plan.groupStatus=="raid" and "raid"
                        or plan.groupStatus=="unknown" and "unknown" or "not_formed",
                        entry="unknown",travel=checked and "here" or "unknown",prepAboveBand=above or nil,prepBelowBand=below or nil},
                    provenance="Dungeon Browse confirmed pickup",
                    token=checked and {owner=owner,guid=guid,placeID=place.id,questID=step.questID,mapID=map,actor=step.actor,
                        entity=p.entity,x=step.x,y=step.y,level=context.level,faction=context.faction,method=p.method,
                        rawMapID=(above or below or inPerson) and snapshot.rawPlayerMap or nil,
                        prepAboveBand=above or nil,prepBelowBand=below or nil,
                        minPickupLevel=below and quest.min or nil,inPerson=inPerson and true or nil,
                        actorGUID=inPerson and openActor or verifiedRow and verifiedRow.earlyMenuGUID or nil,
                        menuLevel=inPerson and menuLevel or nil,
                        earlyMenu=below and verifiedRow.earlyMenuGUID~=nil or nil,
                        earlyMenuLevel=below and verifiedRow.earlyMenuLevel or nil,
                        exactPickupXP=(above or below or inPerson) and exact or nil} or nil}
                local primary=list[#list]
                if checked and not (above or below or inPerson or plan.openPickup) then
                    courses[#courses+1]={primary=primary,plan=plan,place=place}
                end
                local shown=plan.openPickup or plan.openMenuPickup
                if checked and not (above or below or inPerson) and not mixed and shown and shown.questID~=step.questID
                    and context.rawMapID==map and comparePrepContact(p,owner,guid,map)
                    and not AT.IsLevelingUpperBlackrockPrep(step.questID,place.id) then
                    local q=shown.proof
                    local xp=field(shown.quest,"exactXP")
                    -- Keep the mapped primary and its alternatives. The
                    -- other offer is in front of the player, not a point.
                    primary.openOffer={kind="dungeon",stage="prep",id=place.id..":"..shown.questID,
                        title=place.name,mapID=map,disposition="actionable",readiness=primary.readiness,
                        evidence={available=1,rewardScope="after_dungeon_quest",
                            reportedXP=number(xp) and xp or 0,
                            reportedZeroRewards=xp==0 and shown.quest.levelingNoPayout==true and 1 or nil,
                            unknownRewards=not number(xp) and 1 or 0,scouts=plan.scouts},
                        steps={{kind="pickup",actionable=true,title="Review the open offer for "..shown.name.." from "..q.actor..".",
                            questID=shown.questID,mapID=map,actor=q.actor,routeEvidence="none"}},
                        blockers=primary.blockers,provenance=primary.provenance,
                        token={owner=owner,guid=guid,placeID=place.id,questID=shown.questID,mapID=map,rawMapID=map,
                            actor=q.actor,entity=q.entity,level=context.level,faction=context.faction,method=q.method,
                            inPerson=true,actorGUID=shown.openDetailActor or shown.openMenuActor,menuLevel=shown.openMenuLevel,
                            exactPickupXP=number(xp) and xp or nil}}
                end
                if checked and not above and not below and context.rawMapID==map and safe(UnitOnTaxi,"player")==false
                    and comparePrepContact(p,owner,guid,map) and not mixed
                    and not AT.IsLevelingUpperBlackrockPrep(step.questID,place.id) then
                    -- Already-assessed rows only. A different giver on the
                    -- same native chart is a distinct pickup, not a stack.
                    -- Retain one signed candidate per known contact; a higher
                    -- game-reported payout is not a shorter walk or an entry.
                    local contacts,grouped={},{}
                    for _,row in ipairs(plan.rows) do
                        local proof,qid=row.proof,row.questID
                        if qid~=step.questID and row.state=="pickup" and row.stillUnheld
                            and comparePrepContact(proof,owner,guid,map)
                            and proof.entity~=p.entity and proof.actor~=p.actor
                            and (proof.x~=p.x or proof.y~=p.y)
                            and not AT.IsLevelingUpperBlackrockPrep(qid,place.id)
                            and safe(AT.IsLevelingRazorfenExteriorQuest,qid,place.id)~=true then
                            local groups=safe(AT.ForeverDungeonsForQuest,qid)
                            if usable(groups,"table") and #groups==1 and groups[1]==place.name then
                                local xp,est=field(row.quest,"exactXP"),field(row.quest,"estimatedXP")
                                local old=contacts[proof.entity]
                                local atContact=proof.method~="map_offer"
                                if not old or atContact and not old.atContact or atContact==old.atContact
                                    and (number(xp) and xp or -1)>old.payout then
                                    contacts[proof.entity]={qid=qid,proof=proof,name=row.name,xp=xp,est=est,
                                        atContact=atContact,payout=number(xp) and xp or -1}
                                end
                            end
                        end
                    end
                    for _,r in pairs(contacts) do grouped[#grouped+1]=r end
                    table.sort(grouped,function(a,b)
                        if a.atContact~=b.atContact then return a.atContact end
                        if a.payout~=b.payout then return a.payout>b.payout end
                        return a.qid<b.qid
                    end)
                    for j=1,math.min(4,#grouped) do
                        local r=grouped[j]
                        local q=r.proof
                        primary.otherContacts=primary.otherContacts or {}
                        primary.otherContacts[j]={kind="dungeon",stage="prep",id=place.id..":"..r.qid,
                            title=place.name,mapID=map,disposition="actionable",readiness=primary.readiness,
                            evidence={available=countAtStop and countAtStop(q) or 1,dungeonOffers=wide,rewardScope="after_dungeon_quest",
                                reportedXP=number(r.xp) and r.xp or 0,estimatedXP=not number(r.xp) and number(r.est) and r.est or 0,
                                unknownRewards=not (number(r.xp) or number(r.est)) and 1 or 0,scouts=plan.scouts},
                            steps={{kind="pickup",actionable=true,title="Pick up "..r.name.." from "..q.actor..".",
                                questID=r.qid,mapID=map,x=q.x,y=q.y,actor=q.actor,routeEvidence="scene"}},
                            blockers=primary.blockers,provenance=primary.provenance,
                            token={owner=owner,guid=guid,placeID=place.id,questID=r.qid,mapID=map,rawMapID=context.rawMapID,
                                actor=q.actor,entity=q.entity,x=q.x,y=q.y,level=context.level,faction=context.faction,
                                method=q.method,prepContactCompare=true,exactPickupXP=number(r.xp) and r.xp or nil}}
                    end
                end
                if checked and not (above or below or inPerson) and positive(p.entity) and not mixed and not AT.IsLevelingUpperBlackrockPrep(step.questID,place.id) then
                    -- Same confirmed pickup stop, not the same objective or
                    -- an entrance. Every alternative was assessed independently.
                    for _,row in ipairs(plan.rows) do
                        local q=row.proof
                        if row.questID~=step.questID and row.state=="pickup" and row.stillUnheld and q
                            and q.kind=="point" and q.map==step.mapID and q.actor==step.actor
                            and q.entity==p.entity and q.owner==owner and q.guid==guid
                            and q.x==step.x and q.y==step.y
                            and not AT.IsLevelingUpperBlackrockPrep(row.questID,place.id)
                            and safe(AT.IsLevelingRazorfenExteriorQuest,row.questID,place.id)~=true
                            and (q.method=="gossip" or q.method=="greeting" or q.method=="detail" or q.method=="map_offer") then
                            local lanes=safe(AT.ForeverDungeonsForQuest,row.questID)
                            if usable(lanes,"table") and #lanes==1 and lanes[1]==place.name then
                                local xp,est=field(row.quest,"exactXP"),field(row.quest,"estimatedXP")
                                primary.sameContact=primary.sameContact or {}
                                local options=primary.sameContact
                                options[#options+1]={kind="dungeon",stage="prep",id=place.id..":"..row.questID,
                                    title=place.name,mapID=step.mapID,disposition="actionable",readiness=primary.readiness,
                                    evidence={available=countAtStop and countAtStop(q) or 1,dungeonOffers=wide,rewardScope="after_dungeon_quest",
                                        reportedXP=number(xp) and xp or 0,estimatedXP=not number(xp) and number(est) and est or 0,
                                        unknownRewards=not (number(xp) or number(est)) and 1 or 0,scouts=plan.scouts},
                                    steps={{kind="pickup",actionable=true,title="Pick up "..row.name.." from "..q.actor..".",
                                        questID=row.questID,mapID=q.map,actor=q.actor,x=q.x,y=q.y,routeEvidence="scene"}},
                                    blockers=primary.blockers,provenance=primary.provenance,
                                    token={owner=owner,guid=guid,placeID=place.id,questID=row.questID,mapID=q.map,
                                        actor=q.actor,entity=q.entity,x=q.x,y=q.y,level=context.level,faction=context.faction,method=q.method}}
                                if #options==3 then break end
                            end
                        end
                    end
                end
            end
        end
    end
    -- Do not perform quest-by-ID comparisons for an unpaired pickup
    -- or an overlarge cohort. These reuse the existing offer census.
    if context.aboveBandDungeonPrep~=false and #courses<=4 then
        for _,c in ipairs(courses) do
            if #courses>=2 then
                c.primary.dungeonXP=dungeonPickupsForLevel(c.plan,c.place,snapshot,context,owner,guid,map)
            end
            c.primary.dungeonRemaining=dungeonPickupsForLevel(c.plan,c.place,snapshot,context,owner,guid,map,true)
        end
    end
    table.sort(list,function(a,b) return a.id<b.id end)
    if #heldReviews>0 or mixedCount>0 then list.heldReviews=heldReviews end
    if mixedCount>0 and #heldReviews<2 and heldBudget>0 then
        list.mixedHeldReviews,list.mixedHeldSnapshot,list.mixedHeldBudget=mixedHeld,snapshot,heldBudget
    end
    return list
end
