local _,AT=...
-- Explorer's field guide for the Forever client. No quest selection, acceptance,
-- map change, or quest tracking state is mutated unless the user clicks View Map.
local Q,M=C_QuestLog,C_Map
local min,max,floor,ceil,abs,sqrt=math.min,math.max,math.floor,math.ceil,math.abs,math.sqrt
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function safe(f,...)
    if type(f)~="function" then return end
    local ok,a,b,c=pcall(f,...)
    if ok then
        if not plain(a) then a=nil end
        if not plain(b) then b=nil end
        if not plain(c) then c=nil end
        return a,b,c
    end
end
local function field(t,k)
    if type(t)=="table" and plain(t) then local v=t[k];if plain(v) then return v end end
end
local function number(n) return plain(n) and type(n)=="number" and n==n and n>=0 and n<100000000 end
local function positive(n) return number(n) and n>0 end
local function lower(s) return (strlower or string.lower)(s) end
local function key(s) return lower(s):gsub("’","'"):gsub("^the%s+",""):gsub("%s+$","") end
local function validName(s) return plain(s) and type(s)=="string" and #s>0 end
local internalQuestTags={nyi=true,unused=true,test=true,txt=true,dnt=true,ph=true,deprecated=true}
local function plausibleQuest(q,title)
    if q<=3 then return false end
    if not validName(title) then return true end
    local name=lower(title):match("^%s*(.*)$")
    local prefix=name:match("^<([%a]+)>") or name:match("^%[([%a]+)%]")
    return not (internalQuestTags[prefix] or name:match("^test quest") or name:match("^qa[%s:_]")
        or name:match("^unused[:%s]") or name:match("^deprecated[:%s]"))
end
-- AreaTable ID, UI map ID, guide band, English fallback. The bands are
-- planning ranges, not access restrictions.
local classicZones={
 {14,1411,1,10,"Durotar"},{215,1412,1,10,"Mulgore"},{17,1413,10,25,"The Barrens"},
 {141,1438,1,10,"Teldrassil"},{148,1439,10,20,"Darkshore"},{331,1440,18,30,"Ashenvale"},
 {400,1441,25,35,"Thousand Needles"},{406,1442,15,27,"Stonetalon Mountains"},
 {405,1443,29,40,"Desolace"},{357,1444,40,50,"Feralas"},{15,1445,35,45,"Dustwallow Marsh"},
 {440,1446,40,50,"Tanaris"},{16,1447,45,55,"Azshara"},{361,1448,48,55,"Felwood"},
 {490,1449,48,55,"Un'Goro Crater"},{493,1450,50,60,"Moonglade"},
 {1377,1451,55,60,"Silithus"},{618,1452,55,60,"Winterspring"},
 {1,1426,1,10,"Dun Morogh"},{12,1429,1,10,"Elwynn Forest"},{38,1432,10,20,"Loch Modan"},
 {40,1436,10,20,"Westfall"},{44,1433,15,25,"Redridge Mountains"},{10,1431,18,30,"Duskwood"},
 {11,1437,20,30,"Wetlands"},{85,1420,1,10,"Tirisfal Glades"},
 {130,1421,10,20,"Silverpine Forest"},{267,1424,20,32,"Hillsbrad Foothills"},
 {36,1416,30,40,"Alterac Mountains"},{45,1417,30,40,"Arathi Highlands"},
 {47,1425,40,50,"The Hinterlands"},{33,1434,30,45,"Stranglethorn Vale"},
 {8,1435,35,45,"Swamp of Sorrows"},{3,1418,35,45,"Badlands"},
 {51,1427,43,53,"Searing Gorge"},{46,1428,50,58,"Burning Steppes"},
 {4,1419,45,55,"Blasted Lands"},{28,1422,50,58,"Western Plaguelands"},
 {139,1423,53,60,"Eastern Plaguelands"},{41,1430,55,60,"Deadwind Pass"},
 {1519,1453,1,60,"Stormwind City"},{1537,1455,1,60,"Ironforge"},{1657,1457,1,60,"Darnassus"},
 {1637,1454,1,60,"Orgrimmar"},{1638,1456,1,60,"Thunder Bluff"},{1497,1458,1,60,"Undercity"},
}
-- Legacy instance guide bands and AreaTable categories, followed by the nine
-- Forever launch ranges published by Blizzard (news.blizzard.com/article/24301455).
local instanceDefs={
 {2437,13,18,"Ragefire Chasm",1454},{1581,17,26,"Deadmines",1436},
 {718,17,25,"Wailing Caverns",1413},{209,22,30,"Shadowfang Keep",1421},
 {717,22,30,"Stockade",1453},{719,24,32,"Blackfathom Deeps",1439},
 {721,29,38,"Gnomeregan",1426},{491,30,40,"Razorfen Kraul",1413},
 {796,28,45,"Scarlet Monastery",1420},{722,37,46,"Razorfen Downs",1413},
 {1337,40,50,"Uldaman",1418},{1176,44,54,"Zul'Farrak",1446},
 {2100,45,55,"Maraudon",1443},{1477,49,58,"Sunken Temple",1435},
 {1584,52,60,"Blackrock Depths",1428},{1583,55,60,"Blackrock Spire",1428},
 {2557,55,60,"Dire Maul",1444},{2017,58,60,"Stratholme",1423},{2057,58,60,"Scholomance",1422},
 {0,13,18,"Hall of Thanes",1426,"Easier to reach from Alliance territory."},
 {0,15,20,"Ruins of Lordaeron",1420,"Easier to reach from Horde territory."},
 {0,24,29,"Excavation Site: Wetlands",1437},
 {0,28,33,"City of Dalaran",1416,"Attunement required. Start in Southshore (Alliance) or Tarren Mill (Horde)."},
 {0,35,40,"The Drowned City",1434,"Underwater entrance west of Grom'gol."},
 {0,40,45,"Krol'dok Stronghold",0,"Entrance in Riverglades."},
 {0,48,53,"Alcaz Prison",1445,"On Alcaz Island."},
 {0,55,60,"Blackmaw Hold",1447},
 {0,58,60,"Shaper's Terrace",1449},
}
local byAlias={["the stockade"]="stockade",["the deadmines"]="deadmines",
    ["the temple of atal'hakkar"]="sunken temple",["temple of atal'hakkar"]="sunken temple",
    ["lower blackrock spire"]="blackrock spire",["upper blackrock spire"]="blackrock spire",
    ["excavation site"]="excavation site: wetlands"}
local function dungeonKey(s) return byAlias[lower(s)] or key(s) end
-- Match actual named charts, never guess a wing from the numeric map ID.
local stratholmeWingByName={
    ["stratholme (main gate)"]="main",["stratholme - crusader's square"]="main",
    ["stratholme - crusaders' square"]="main",
    ["stratholme (service gate)"]="service",["stratholme - the gauntlet"]="service",
}
local stratholmeQuestWing={[5305]="main",[5307]="service"}
local function stratholmeQuestMap(place,id)
    local wing=stratholmeQuestWing[id]
    if not wing or place.id~="dungeon:stratholme" then return end
    local known=place.wingMaps
    if known and (known.main~=nil or known.service~=nil) then return known[wing] or false end
    return known and known.generic or false
end
function AT.GetDungeonEntranceZone(name)
    if not validName(name) then return end
    local wanted=dungeonKey(name)
    if wanted=="blackfathom deeps" then return 1440,"Ashenvale" end
    for _,family in ipairs({"scarlet monastery","maraudon","dire maul","stratholme"}) do
        if wanted:match("^"..family.."[%s:%-]") then wanted=family;break end
    end
    for _,entry in ipairs(instanceDefs) do
        if dungeonKey(entry[4])==wanted then
            if entry[5]==0 and wanted=="krol'dok stronghold" then return nil,"Riverglades" end
            for _,zone in ipairs(classicZones) do
                if zone[2]==entry[5] then return zone[2],zone[5] end
            end
        end
    end
end
local function mapInfo(map) return positive(map) and safe(M and M.GetMapInfo,map) end
local function outdoor(map)
    for _=1,10 do
        if not positive(map) then return end
        local i=mapInfo(map);local kind=field(i,"mapType")
        if kind==3 then return map,field(i,"name") end
        if kind==4 then return end
        local parent=field(i,"parentMapID")
        if parent==map then return end
        map=parent
    end
end
-- Match the Guide census's six stock capital charts. Their legacy map
-- type 2 is also used by continents, so neither arbitrary type-2 charts
-- nor unverified interiors can authorize a planning location or pickup.
-- This helper is deliberately not used by objective/route projection.
function AT.GetLevelGuidePlayerZoneChart(raw)
    local map,name=outdoor(raw)
    if map then return map,name end
    if not positive(raw) or raw<1453 or raw>1458 or raw%1~=0 or safe(IsInInstance)~=false then return end
    local info=mapInfo(raw)
    name=field(info,"name")
    if field(info,"mapType")==2 and validName(name) then return raw,name end
end
-- Forever's playable Skyborne race IDs use bits 32 and 33, not 94/95.
-- Use hex digits so the upper race bits never pass through a rounded Lua number.
function AT.QuestCatalogRaceAllows(mask,race,side)
    if not plain(mask) or type(mask)~="string" or mask=="" then return true end
    if (side==1 and mask=="aa2aaaaa4e0ab3b2") or (side==2 and mask=="55155555b1354c4d") then return false end
    if not positive(race) or floor(race)~=race or not mask:find("[^0]") then return true end
    local index=race==95 and 32 or race==96 and 33 or race<=64 and race-1
    if not index then return true end
    local nibble=floor(index/4)
    if #mask<=nibble then return false end
    local d=tonumber(mask:sub(#mask-nibble,#mask-nibble),16)
    return d~=nil and floor(d/2^(index%4))%2==1
end
local function maskHas(mask,id)
    local usable=plain(mask) and type(mask)=="number" and mask>0 and mask<2^53
    return not usable or not positive(id) or id>53 or floor(mask/2^(id-1))%2==1
end
local function probability(q,item,size)
    local grouped=positive(size) and size>1
    local mode=grouped and 1 or 0
    local best,mob
    local function offer(n,p)
        if positive(p) and p<=1 and (not best or p>best) then best,mob=p,n end
    end
    if not grouped then
        local sample=AT.ForeverQuestDropSamples and AT.ForeverQuestDropSamples[q]
        for _,r in ipairs(sample and sample[item] or {}) do
            if positive(r[2]) then offer(r[1],min(1,r[2]/10000)) end
        end
        if best then return best,mob end
    end
    local corpse=AT.NQTDB and AT.NQTDB.ExactQuestCorpseRates
    local perQuest=corpse and corpse[q]
    local perItem=perQuest and perQuest[item]
    for _,r in ipairs(perItem and perItem[mode] or {}) do
        -- Exact quest/item/mode, corrected for known empty deaths.
        offer(r[1],r[2]*r[4]/(r[3]*r[5]))
    end
    if best then return best,mob end
    local function windows(n,drops,opened)
        if positive(drops) and positive(opened) and drops<=opened then offer(n,drops/opened) end
    end
    local pack=AT.ForeverSoloQuestWindowSamples
    if grouped then pack=AT.ForeverGroupedQuestDropSamples end
    local samples=pack and pack[q]
    for _,r in ipairs(samples and samples[item] or {}) do windows(r[1],r[2],r[3]) end
    if not best then
        local early=AT.ForeverEarlyDropSamples and AT.ForeverEarlyDropSamples[q]
        for _,r in ipairs(early or {}) do
            if r[1]==item and r[7]==mode then windows(r[2],r[3],r[4]) end
        end
    end
    if best then return best,mob end
    local pack=AT.ObservedQuestDrops
    for _,r in ipairs(pack and pack.items and pack.items[item] or {}) do
        -- Source/item opened-loot-window ratio, used as a planning proxy only.
        if r[6]==0 and positive(r[2]) and positive(r[3]) and r[3]>=5 and r[2]<=r[3] then
            local p=r[2]/r[3]
            if not best or p>best then best,mob=p,r[1] end
        end
    end
    return best,mob
end
local areaLabels={}
local function objectiveType(ty,line)
    if ty=="item" then return 2 end
    if ty=="monster" or ty=="killcredit" then
        if validName(line) then
            local l=lower(line)
            if l:match("^rescue%s") or l:match("^speak%s") or l:match("^free%s") or l:match("^interact%s")
                or l:match("^escort%s") or l:match("^use%s") or l:match("^capture%s") or l:match("^report%s")
                or l:match("%srescued[%s:]") or l:match("%sfreed[%s:]") or l:match("%ssubdued[%s:]")
                or l:match("%sescorted[%s:]") or l:match("%stamed[%s:]") then return 3 end
        end
        return 1
    end
    return 3
end
local function exactShopItem(q,o,line,certified)
    if not certified or type(o)~="table" or not plain(o) then return end
    local real,alias=o.itemID,o.itemId
    if not plain(real) or not plain(alias) or real~=nil and (not positive(real) or real%1~=0)
        or alias~=nil and (not positive(alias) or alias%1~=0) or real and alias and real~=alias then return end
    local item=real or alias
    if not item and validName(line) then
        item=safe(AT.ResolveRankQuestObjectiveItem,q,o,line)
    end
    if positive(item) and certified[item]==true then return item end
end
-- #5163's monster-shaped credits are item uses on friendly NPCs.
-- Build 71139 supplies #12928 at acceptance and asks for it back, not loot.
local yetiItem={382714,12928,"Umi's Mechanical Yeti"}
local yetiActorFields={"npcID","creatureID","monsterID","objectID","objectId"}
local yetiItemFields={"itemID","itemId","objectID","objectId"}
-- Exact native counts for confirmed healing credits, not combat objectives.
local healingWork={[5621]={382626,1},[5624]={382847,1},[5625]={382849,1},[5648]={382607,1},
    [5650]={383114,1},[79963]={446894,1},[86813]={457454,1},[90902]={461780,5},[94489]={468886,7}}
local function exactWorkCredit(o,fact,keys,english,need,allowCredit)
    if type(o)~="table" or not plain(o) or not plain(o.text) or not plain(o.numRequired)
        or o.numRequired~=nil and o.numRequired~=need then return false end
    local main,alias=o.objectiveID,o.objectiveId
    if not plain(main) or not plain(alias) or main~=nil and main~=fact[1]
        or alias~=nil and alias~=fact[1] then return false end
    local matched=main~=nil or alias~=nil
    for _,key in ipairs(keys) do
        local value=o[key]
        if not plain(value) or value~=nil and value~=fact[2] and (not allowCredit or value~=fact[4]) then return false end
        matched=matched or value~=nil
    end
    if validName(o.text) then
        local name,count=o.text:match("^(.-)%s*:%s*%d+%s*/%s*(%d+)%s*$")
        if count and tonumber(count)~=need then return false end
        if english then return (name or o.text)==fact[3] end
    end
    return matched
end
-- The authored Curing the Sick instructions and catalog credit identities
-- describe use of a salve. The live objective IDs are not witnessed, so
-- don't change the held log, progress or targeting from this static evidence.
local function staticCuringCredit(q,kind,credit,amount)
    if kind~=1 or amount~=10 then return end
    if q==6124 and credit==12299 then return "Cure sickly deer" end
    if q==6129 and credit==12297 then return "Cure sickly gazelles" end
end
local function readObjectives(q,data,held,shopFacts)
    local catalog=data and data[10] or {}
    local db=AT.NQTDB
    local heal=healingWork[q]
    local npcs=(q==5163 or heal) and db and db.ExactInteractionObjectives and db.ExactInteractionObjectives[q]
    local isYeti=q==5163 and type(npcs)=="table" and #npcs==3
    local healer
    if heal then
        for _,npc in ipairs(npcs or {}) do
            if npc[1]==heal[1] then healer=npc;break end
        end
    end
    local locale=(isYeti or healer) and safe(GetLocale)
    local english=locale=="enUS" or locale=="enGB"
    local out={}
    local byKind={{},{},{}}
    for _,r in ipairs(catalog) do local k=r[1];if byKind[k] then byKind[k][#byKind[k]+1]=r end end
    local live=held and safe(Q and Q.GetQuestObjectives,q)
    local function add(kind,id,amount,remaining,shopItem)
        out[#out+1]={kind,id,amount,remaining,shopItem}
    end
    if type(live)=="table" and #live>0 then
        local ordinal={0,0,0}
        local completeMix=#byKind[1]>0 and #byKind[2]>0 and #live==#catalog
        for _,o in ipairs(live) do
            local line=field(o,"text")
            local ty=field(o,"type")
            local kind=objectiveType(ty,line)
            if safe(AT.IsScriptedQuestObjective,q,o,line) then kind=3 end
            ordinal[kind]=ordinal[kind]+1
            local backup=byKind[kind][ordinal[kind]]
            local a,b
            if validName(line) then a,b=line:match("(%d+)%s*/%s*(%d+)") end
            local needed,fulfilled=field(o,"numRequired"),field(o,"numFulfilled")
            local finished=field(o,"finished")
            local neededCount=positive(needed) and needed%1==0 and needed or nil
            local fulfilledCount=number(fulfilled) and fulfilled%1==0 and fulfilled or nil
            local shownCount,shownNeeded=tonumber(a),tonumber(b)
            local current=fulfilledCount or shownCount
            local required=neededCount or (positive(shownNeeded) and shownNeeded)
            -- Formatted text can lag coherent native numeric progress.
            -- Only treat it as conflicting when it disputes completion.
            local textN,textNeed
            if validName(line) then textN,textNeed=line:match("(%d+)%s*/%s*(%d+)%s*$") end
            textN,textNeed=tonumber(textN),tonumber(textNeed)
            local conflicting=neededCount and fulfilledCount and textN and textNeed==neededCount
                    and (textN>=textNeed)~=(fulfilledCount>=neededCount)
                or type(finished)=="boolean" and required and current and finished~=(current>=required)
            if completeMix and (conflicting or not neededCount or not fulfilledCount
                or type(finished)~="boolean") then completeMix=false end
            local amount=required or (backup and backup[3]) or 1
            if conflicting and backup then amount=backup[3] end
            local id=field(o,"objectID") or field(o,"objectId")
            local shopItem
            if kind==2 then
                shopItem=exactShopItem(q,o,line,shopFacts)
                id=shopItem or field(o,"itemID") or field(o,"itemId") or id
            elseif kind==1 then id=field(o,"npcID") or field(o,"creatureID") or field(o,"monsterID") or id end
            if kind==2 and not positive(id) and validName(line) then
                id=safe(AT.GetKnownQuestDropItem,q,line)
            end
            if not positive(id) and backup and #byKind[kind]==1 then id=backup[2] end
            -- Preserve useful sparse legacy rows, but a contradictory row
            -- cannot make either a kill or a collection cheaper.
            local remaining=conflicting and amount or finished==true and 0 or max(0,amount-(current or 0))
            local interaction=isYeti and kind==2 and exactWorkCredit(o,yetiItem,yetiItemFields,english,1)
            if kind==1 then
                if healer then interaction=exactWorkCredit(o,healer,yetiActorFields,english,heal[2],true)
                elseif isYeti then
                    for _,npc in ipairs(npcs) do
                        if exactWorkCredit(o,npc,yetiActorFields,english,1) then interaction=true;break end
                    end
                end
            end
            add(interaction and 3 or kind,interaction and 0 or id or 0,amount,remaining,
                not interaction and shopItem or nil)
        end
        return out,live,completeMix and ordinal[1]==#byKind[1] and ordinal[2]==#byKind[2] and ordinal[3]==#byKind[3]
    end
    for _,r in ipairs(catalog) do
        local scripted=r[1]==1 and safe(AT.IsScriptedQuestObjective,q,{type="monster",npcID=r[2]})
        if staticCuringCredit(q,r[1],r[2],r[3]) then scripted=true end
        local shopItem=r[1]==2 and shopFacts and shopFacts[r[2]]==true and r[2] or nil
        local supplied=isYeti and r[1]==2 and r[2]==yetiItem[2] and r[3]==1
        if healer and r[1]==1 and r[3]==heal[2] and (r[2]==healer[2] or r[2]==healer[4]) then scripted=true
        elseif isYeti and r[1]==1 and r[3]==1 then
            for _,npc in ipairs(npcs) do
                if r[2]==npc[2] then scripted=true;break end
            end
        end
        -- An unloaded live log is not fresh identity/progress for a held quest.
        if supplied then add(3,0,1,held and 1 or 0)
        else add(scripted and 3 or r[1],scripted and 0 or r[2],r[3],r[3],not held and shopItem or nil) end
    end
    return out,live
end
-- Both distinct dungeon portions of #1740 are required for its single reward.
-- Independently witnessed Forever quest text/loot:
-- https://foreverdb.net/quest/1740-the-orb-of-soranruk
-- This is not a generic assumption about quests with multiple dungeon entries.
local dungeonObjectiveSplits={
    [1740]={
        [6914]={3,"Blackfathom Deeps","Soran'ruk Fragment"},
        [6915]={1,"Shadowfang Keep","Large Soran'ruk Fragment"},
    },
    [96075]={
        [272017]={1,"Blackrock Spire","Nefarion's Remit"},
        [272018]={1,"Blackrock Spire","Overseer's License"},
        [272019]={1,"Blackrock Depths","Bronzebeard Wedding Contract"},
    },
    -- Dire Maul has one verified chart here. The three wing labels
    -- describe encounter locations, not separate chart or route IDs.
    [96076]={
        [272020]={1,"Dire Maul","Felvine Seed"},
        [272022]={1,"Dire Maul","Ancient Memento"},
        [272021]={1,"Dire Maul","Earthstone Diamond Pinky Ring"},
    },
    -- Native quest #96087, objective IDs #472147-472149.
    [96087]={
        [272023]={1,"Scholomance","Headmaster's Records"},
        [272024]={1,"Stratholme","Grain Shipment Orders"},
        [272025]={1,"Stratholme","Dathrohan's Correspondence"},
    },
    -- Native quest #96088, objective IDs #472150-472152.
    [96088]={
        [272026]={1,"Sunken Temple","Ysera's Tear"},
        [272027]={1,"Blackmaw Hold","Mark of Xavius"},
        [272028]={1,"Shaper's Terrace","Freya's Sigil"},
    },
}
-- Localized native rows can be ID-less. Request only known item ids in
-- documented objective phases, never an ID guessed from displayed text.
local requestedPhaseItems={}
local function phaseItemName(id,englishName)
    local name=safe(C_Item and C_Item.GetItemNameByID,id)
    if validName(name) then return name end
    local locale=safe(GetLocale)
    if locale=="enUS" or locale=="enGB" then return englishName end
    if requestedPhaseItems[id]~="pending" then
        name=safe(GetItemInfo,id)
        if validName(name) then return name end
    end
    if not requestedPhaseItems[id] and C_Item and type(C_Item.RequestLoadItemDataByID)=="function" then
        requestedPhaseItems[id]="pending"
        safe(C_Item.RequestLoadItemDataByID,id)
    end
end
local function splitDungeonProgress(q,catalog,live)
    local split=dungeonObjectiveSplits[q]
    local template=catalog and catalog[10]
    if not split then return end
    local expected=0
    for _ in pairs(split) do expected=expected+1 end
    if type(template)~="table" or #template~=expected then return false end
    local membership=safe(AT.ForeverDungeonsForQuest,q)
    if type(membership)~="table" or #membership<(q==96076 and 1 or 2) or #membership>expected then return false end
    local ids,byDungeon,represented={},{},{}
    for _,c in ipairs(template) do
        local part=split[c[2]]
        if c[1]~=2 or not part or c[3]~=part[1] or ids[c[2]] then return false end
        local member
        for _,name in ipairs(membership) do if name==part[2] then member=true;break end end
        if not member then return false end
        ids[c[2]],represented[part[2]]=part,true
    end
    for _,name in ipairs(membership) do if not represented[name] then return false end end
    if type(live)~="table" or #live~=expected then return false end
    local seen,labels,pending={},{},0
    local pendingText,pendingIDs={},{}
    local function itemForLabel(label)
        local m=labels[label]
        if m~=nil then return m end
        for item,part in pairs(ids) do
            local name=phaseItemName(item,part[3])
            if name==label then
                if m then m=false;break end
                m=item
            end
        end
        labels[label]=m or false
        return labels[label]
    end
    for _,o in ipairs(live) do
        if field(o,"type")~="item" then return false end
        local main,alias,line=o.itemID,o.itemId,o.text
        if not plain(main) or not plain(alias) or not plain(line)
            or main~=nil and not ids[main] or alias~=nil and not ids[alias]
            or main and alias and main~=alias then return false end
        local item=main or alias
        local need,count,done=field(o,"numRequired"),field(o,"numFulfilled"),field(o,"finished")
        if validName(line) then
            local label,n,d=line:match("^(.+):%s*(%d+)%s*/%s*(%d+)$")
            -- A typed ID and counts are sufficient on other formats. A
            -- conflicting decoded label/count is never a second item.
            if label then
                local named=itemForLabel(label)
                if not named or item and item~=named or count~=tonumber(n) or need~=tonumber(d) then return false end
                item=named
            end
        end
        local part=ids[item]
        if not part or seen[item] or need~=part[1] or not number(count) or count<0 or count%1~=0
            or type(done)~="boolean" or done~=(count>=need) then return false end
        seen[item]=done and 1 or 2
        local key="dungeon:"..dungeonKey(part[2])
        if not done then
            if byDungeon[key]~=true then
                pending=pending+1
                byDungeon.remainingDungeon=part[2]
            end
            byDungeon[key]=true
            if not pendingIDs[key] or item<pendingIDs[key] then
                local caption=validName(line) and line or nil
                -- Exact typed IDs and coherent native counts already proved
                -- this portion. Recover only its display text, not a route,
                -- source NPC, or reward. Foreign clients need the item name
                -- from their own locale rather than an English guess.
                if not caption and (line==nil or line=="") then
                    local name=phaseItemName(item,part[3])
                    if validName(name) then caption=("%s: %d/%d"):format(name,count,need) end
                end
                if caption then pendingText[key],pendingIDs[key]=caption,item end
            end
        elseif byDungeon[key]==nil then byDungeon[key]=false end
    end
    if pending~=1 then byDungeon.remainingDungeon=nil end
    byDungeon.pending=pending
    byDungeon.pendingText=pendingText
    -- Map only exact still-unfinished records to their authored sources.
    -- No floor pin or change to the verified dungeon chart.
    if q==96075 then
        local upper,lower,depths=seen[272017]==2,seen[272018]==2,seen[272019]==2
        local spire
        if upper and lower then spire="Upper: General Drakkisath; Lower: Overlord Wyrmthalak."
        elseif upper then spire="Get the remit from General Drakkisath in Upper Blackrock Spire."
        elseif lower then spire="Get the license from Overlord Wyrmthalak in Lower Blackrock Spire." end
        byDungeon.verifiedBossSources={
            ["dungeon:"..dungeonKey("Blackrock Spire")]=spire,
            ["dungeon:"..dungeonKey("Blackrock Depths")]=depths and
                "Get the wedding contract from Emperor Thaurissan in Blackrock Depths." or nil,
        }
    elseif q==96076 then
        local east,west,north=seen[272020]==2,seen[272022]==2,seen[272021]==2
        local sources={}
        if east then sources[#sources+1]="East: Alzzin" end
        if west then sources[#sources+1]="West: Prince Tortheldrin" end
        if north then sources[#sources+1]="North: King Gordok" end
        local caption=#sources>1 and (table.concat(sources,"; ")..".") or
            east and "Get the Felvine Seed from Alzzin the Wildshaper in Dire Maul East." or
            west and "Get the Ancient Memento from Prince Tortheldrin in Dire Maul West." or
            north and "Get the ring from King Gordok in Dire Maul North." or nil
        byDungeon.verifiedBossSources={["dungeon:"..dungeonKey("Dire Maul")]=caption}
    elseif q==96087 then
        local headmaster,baron,bastion=seen[272023]==2,seen[272024]==2,seen[272025]==2
        local strat
        if baron and bastion then strat="Stratholme: Baron Rivendare; Scarlet Bastion: Grand Crusader Saidan Dathrohan."
        elseif baron then strat="Get the Grain Shipment Orders from Baron Rivendare in Stratholme."
        elseif bastion then strat="Get the correspondence from Grand Crusader Saidan Dathrohan in Scarlet Bastion." end
        byDungeon.verifiedBossSources={
            ["dungeon:"..dungeonKey("Scholomance")]=headmaster and
                "Get the Headmaster's Records from Darkmaster Gandling in Scholomance." or nil,
            ["dungeon:"..dungeonKey("Stratholme")]=strat,
        }
    elseif q==96088 then
        byDungeon.verifiedBossSources={
            ["dungeon:"..dungeonKey("Sunken Temple")]=seen[272026]==2 and
                "Get Ysera's Tear from the Shade of Eranikus in Sunken Temple." or nil,
            ["dungeon:"..dungeonKey("Blackmaw Hold")]=seen[272027]==2 and
                "Get the Mark of Xavius from Varrox Bleakhoof in Blackmaw Hold." or nil,
            ["dungeon:"..dungeonKey("Shaper's Terrace")]=seen[272028]==2 and
                "Get Freya's Sigil from Nanaya in Shaper's Terrace." or nil,
        }
    end
    return byDungeon
end
local tierWeight={[0]=.15,.30,.48,.65,.82,1,1.12,1.25,1.40,1.55,1.7}
-- Blizzard Nov. 13/17/20 shared these specific quest-item drops with party members.
-- Do not infer a drop rate, or mark every item from those quests as shared.
local partyDrops={
    [90702]={[273642]=true}, -- Disturbed Grave
    [91698]={[272936]=true}, -- Barkskin Breakout
    [92317]={[272973]=true}, -- Stolen Life
    [93422]={[273772]=true}, -- Blackthorne Blackout
    [93444]={[274162]=true}, -- Bait the Beast; not the #96301 item starter
    [94617]={[265738]=true},
    [98203]={[279913]=true}, -- Witch Doctor Ti'ik
    [99257]={[286647]=true},
}
-- Different witnessed Darkshore carcasses, not alternate level variants.
-- Only the actual held/available rows opt out of the heuristic dedup.
local separateQuestTasks={
    [4722]=true,[4723]=true,[4725]=true,[4727]=true,[4728]=true,
    [4730]=true,[4731]=true,[4732]=true,[4733]=true,
}
-- Independently verified one-time donations: each consumes 60 Wool
-- Cloth, even though the native objective status can count the same stack.
-- Keep the budget confined to these exact same-city, same-faction pairs.
local woolByFaction={
    [1]={7802,7807,map=1455,localOffers=true}, -- Mistina Steelshield / Bubulo Acerbus
    [2]={7826,7833,map=1454}, -- Rashona Straglash / Vehena: only native held work
}
local silkPairSpec={7803,7808,map=1455,localOffers=true}
local paymentDonor={
    [7802]="Mistina Steelshield",[7807]="Bubulo Acerbus",
    [7803]="Mistina Steelshield",[7808]="Bubulo Acerbus",
    [7826]="Rashona Straglash",[7833]="Vehena",
}
local function woolPaymentTier(item)
    local readCount=C_Item and C_Item.GetItemCount
    local owned=safe(readCount or GetItemCount,item or 2592,false,false,false,false)
    if not number(owned) or owned~=floor(owned) then return -1 end
    if owned>=120 then return 2 end
    return owned>=60 and 1 or 0
end
-- Applies only to an exact pair of native-ready rows within a given plan.
-- Unknown inventory may rely on one native-ready row, never on both.
function AT.GetLevelGuideWoolWait(tier,readyA,readyB,preferB)
    if tier==0 then return readyA,readyB end
    if (tier==1 or tier==-1) and readyA and readyB then
        if tier==1 and preferB then return true,false end
        return false,true
    end
end
-- The pools stay independent even when the same two donors have both
-- cloth tiers active. An unknown or single stock can pay at most once.
function AT.GetLevelGuidePaymentWaits(source,usable)
    local out={}
    if type(source)~="table" then return out end
    for _,group in ipairs({{source.woolPair,source.woolTier},{source.silkPair,source.silkTier}}) do
        local pair,tier=unpack(group)
        if pair and tier~=nil then
            local a,b=pair[1],pair[2]
            local waitA,waitB=AT.GetLevelGuideWoolWait(tier,usable(a),usable(b),source.paymentDialog==b)
            if waitA then out[a]=true end
            if waitB then out[b]=true end
        end
    end
    return out
end
-- These class-only offers omit a class mask in the raw quest export.
-- Forever Dungeon Journal's Zul'Farrak records identify the Rogue and Mage routes.
local recordedClassMask={[80411]=8,[82084]=128}
-- Blizzard's Classic level-50 temple class lanes (news/23302789,
-- news/24182548), joined to exact Forever IDs, titles, levels and scope.
-- The raw Forever export's zero class field is missing evidence here,
-- not permission to treat these spells/quests as universally available.
-- This supplements only identity: no faction unlock, schedule or
-- prerequisite may be inferred from the old article's class lane.
do
local templeClass={
    [8417]={1,"A Troubled Spirit"},[8423]={1,"Warrior Kinship"},[8424]={1,"War on the Shadowsworn"},
    [8425]={1,"Voodoo Feathers",81},
    [8414]={2,"Dispelling Evil"},[8416]={2,"Inert Scourgestones"},
    [8418]={2,"Forging the Mightstone",81},
    [8151]={4,"The Hunter's Charm"},[8153]={4,"Courser Antlers"},[8231]={4,"Wavethrashing"},
    [8232]={4,"The Green Drake",81},
    [8233]={8,"A Simple Request"},[8234]={8,"Sealed Azure Bag"},[8235]={8,"Encoded Fragments"},
    [8236]={8,"The Azure Key",81},
    [8254]={16,"Cenarion Aid"},[8255]={16,"Of Coursers We Know"},[8256]={16,"The Ichor of Undeath"},
    [8257]={16,"Blood of Morphaz",81},
    [8410]={64,"Elemental Mastery"},[8412]={64,"Spirit Totem"},[8413]={64,"Da Voodoo",81},
    [8250]={128,"Magecraft"},[8251]={128,"Magic Dust"},[8252]={128,"The Siren's Coral"},
    [8253]={128,"Destroy Morphaz",81},
    [8419]={256,"An Imp's Request"},[8420]={256,"Hot and Itchy"},[8421]={256,"The Wrong Stuff"},
    [8422]={256,"Trolls of a Feather",81},
    [9051]={1024,"Toxic Test",1},[9052]={1024,"Bloodpetal Poison"},
    [9053]={1024,"A Better Ingredient",81},[9063]={1024,"Torwa Pathfinder"},
}
-- Early Forever training classes from exact 1.60.1 client-cache quest
-- requirements. The exported guide rows omit these masks. Do not infer
-- a restriction from a shared title (e.g. #92466 is class-neutral), a
-- matching contact, an item, a prerequisite, or the quest's prose.
local earlyTrainingClass={
    [63]={64,20,23,"Call of Water"},[96]={64,20,23,"Call of Water"},[220]={64,20,23,"Call of Water"},
    [1504]={256,10,11,"The Binding"},
    [1516]={64,4,4,"Call of Earth"},[1517]={64,4,4,"Call of Earth"},[1518]={64,4,4,"Call of Earth"},
    [1524]={64,10,11,"Call of Fire"},[1525]={64,10,12,"Call of Fire"},[1526]={64,10,13,"Call of Fire"},
    [1529]={64,20,20,"Call of Water"},[1530]={64,20,22,"Call of Water"},
    [1534]={64,20,23,"Call of Water"},[1535]={64,20,22,"Call of Water"},[1536]={64,20,22,"Call of Water"},
    [2983]={64,10,10,"Call of Fire"},
    [6061]={4,10,10,"Taming the Beast"},[6062]={4,10,10,"Taming the Beast"},[6063]={4,10,10,"Taming the Beast"},
    [6081]={4,10,10,"Training the Beast"},[6082]={4,10,10,"Taming the Beast"},[6083]={4,10,10,"Taming the Beast"},
    [6087]={4,10,10,"Taming the Beast"},[6088]={4,10,10,"Taming the Beast"},
    [6101]={4,10,10,"Taming the Beast"},[6102]={4,10,10,"Taming the Beast"},[6103]={4,10,10,"Training the Beast"},
    [94013]={4,10,10,"Taming the Beast"},
    [94427]={2,12,12,"A Lesson in Divinity"},[94434]={2,12,12,"A Lesson in Divinity"},[94435]={2,12,12,"A Lesson in Divinity"},
    [94792]={4,10,10,"Taming the Beast"},[94978]={4,10,10,"Taming the Beast"},[94979]={4,10,10,"Taming the Beast"},
}
local guideClassTokens={WARRIOR=1,PALADIN=2,HUNTER=3,ROGUE=4,PRIEST=5,
    SHAMAN=7,MAGE=8,WARLOCK=9,DRUID=11}
local function validGuideClass(v)
    return positive(v) and v==floor(v) and v<=53
end
function AT.ReadLevelGuideClassIdentity()
    local _,token,value=safe(UnitClass,"player")
    if validGuideClass(value) then return value end
    local base,baseID=safe(UnitClassBase,"player")
    if validGuideClass(baseID) then return baseID end
    return guideClassTokens[token] or guideClassTokens[base]
end
function AT.GetLevelingGuideClassMask(q,d)
    local authored=recordedClassMask[q]
    if authored then return authored end
    local supplied=field(d,8)
    if positive(supplied) and supplied==floor(supplied) and supplied<2^53 then return supplied end
    local early=earlyTrainingClass[q]
    if early and d and d[1]==early[2] and d[2]==early[3] and d[3]==0 and d[4]==0 and d[9]==early[4]
        then return early[1] end
    local reference=templeClass[q]
    if reference and d and d[1]==50 and d[2]==52 and d[3]==0 and d[4]==(reference[3] or 0)
        and d[9]==reference[2] then return reference[1] end
end
end
-- Some exact outdoor starts share a title, quest area and unrestricted
-- racial mask. Bind the faction to the verified campaign identity, not
-- a name match or a generic claim about all cauldron objects.
-- The listed junctions require ALL preceding turn-ins. A held/ready
-- predecessor, a different stage with the same title, and a cached local
-- marker are not substitutes. Forever QuestInfo / exact game observations;
-- sources and scoped replay cases are kept in the release evidence.
-- Single paid links in Jaedenar, Firewater and the two cauldron campaigns
-- also share that guard. Give no new prerequisite to the conflicting
-- Mission Accomplished records or to faction-neutral cauldron repeats.
do
local campaign={
    [208]={28,43,33,1,"Big Game Hunter",0,{188,193,197},1434,715},
    [247]={20,30,331,0,"The Hunt Completed",2,{2,23,24},1440,12696},
    -- Feralas leather trainers and their verified costly specialization quests.
    [2847]={30,45,0,0,"Wild Leather Armor",1,nil,1444,7852,200},
    [2848]={30,45,0,0,"Wild Leather Shoulders",1,{2847},1444,7852,225},
    [2849]={30,45,0,0,"Wild Leather Vest",1,{2847},1444,7852,225},
    [2850]={30,45,0,0,"Wild Leather Helmet",1,{2847},1444,7852,225},
    [2851]={30,45,0,0,"Wild Leather Boots",1,{2848,2849,2850},1444,7852,225},
    [2852]={30,45,0,0,"Wild Leather Leggings",1,{2848,2849,2850},1444,7852,225},
    [2853]={30,45,0,0,"Master of the Wild Leather",1,{2851,2852},1444,7852,225},
    [2854]={30,45,0,0,"Wild Leather Armor",2,nil,1444,7854,200},
    [2855]={30,45,0,0,"Wild Leather Shoulders",2,{2854},1444,7854,225},
    [2856]={30,45,0,0,"Wild Leather Vest",2,{2854},1444,7854,225},
    [2857]={30,45,0,0,"Wild Leather Helmet",2,{2854},1444,7854,225},
    [2858]={30,45,0,0,"Wild Leather Boots",2,{2855,2856,2857},1444,7854,225},
    [2859]={30,45,0,0,"Wild Leather Leggings",2,{2855,2856,2857},1444,7854,225},
    [2860]={30,45,0,0,"Master of the Wild Leather",2,{2858,2859},1444,7854,225},
    [4321]={47,53,490,0,"Making Sense of It",0,{4285,4287,4288},1449,9117},
    [5206]={50,60,139,0,"Marauders of Darrowshire",0,{5168,5181},1423,11063},
    [5084]={52,56,618,0,"Falling to Corruption",0,{5083},1452,9298},
    [5085]={52,56,618,0,"Mystery Goo",0,{5084},1448,176091},
    [5086]={52,56,618,0,"Toxic Horrors",0,{5085},1452,9298},
    [5087]={52,57,618,0,"Winterfall Runners",0,{5086},1452,9298},
    [5121]={52,59,618,1,"High Chief Winterfall",0,{5087},1452,9298},
    [5141]={40,55,0,0,"Dragonscale Leatherworking",1,nil,1447,7866,225,10656},
    [5143]={40,55,0,0,"Tribal Leatherworking",1,{2853},1444,7870,225,10660},
    [5144]={40,55,0,0,"Elemental Leatherworking",1,nil,1427,7868,225,10658},
    [5145]={40,55,0,0,"Dragonscale Leatherworking",2,nil,1418,7867,225,10656},
    [5146]={40,55,0,0,"Elemental Leatherworking",2,nil,1417,7869,225,10658},
    [5148]={40,55,0,0,"Tribal Leatherworking",2,{2860},1434,7871,225,10660},
    [5203]={49,55,361,0,"Rescue From Jaedenar",0,{5202},1448,11016},
    [5204]={49,57,361,0,"Retribution of the Light",0,{5203},1448,11019},
    [5385]={49,57,361,0,"The Remains of Trey Lightforge",0,{5204},1448,11020},
    [5215]={50,53,28,0,"The Scourge Cauldrons",1,{5092},1422,10838},
    [5216]={50,53,28,0,"Target: Felstone Field",1,{5215},1422,11053},
    [5217]={50,53,28,0,"Return to Chillwind Camp",1,{5216},1422,176361},
    [5219]={50,55,28,0,"Target: Dalson's Tears",1,{5217},1422,11053},
    [5220]={50,55,28,0,"Return to Chillwind Camp",1,{5219},1422,177289},
    [5222]={50,55,28,0,"Target: Writhing Haunt",1,{5220},1422,11053},
    [5223]={50,55,28,0,"Return to Chillwind Camp",1,{5222},1422,176393},
    [5225]={50,58,28,0,"Target: Gahrron's Withering",1,{5223},1422,11053},
    [5226]={50,58,28,0,"Return to Chillwind Camp",1,{5225},1422,176392},
    [5228]={50,53,28,0,"The Scourge Cauldrons",2,{5096},1420,10837},
    [5229]={50,53,28,0,"Target: Felstone Field",2,{5228},1420,11055},
    [5230]={50,53,28,0,"Return to the Bulwark",2,{5229},1422,176361},
    [5231]={50,55,28,0,"Target: Dalson's Tears",2,{5230},1420,11055},
    [5232]={50,55,28,0,"Return to the Bulwark",2,{5231},1422,177289},
    [5233]={50,55,28,0,"Target: Writhing Haunt",2,{5232},1420,11055},
    [5234]={50,55,28,0,"Return to the Bulwark",2,{5233},1422,176393},
    [5235]={50,58,28,0,"Target: Gahrron's Withering",2,{5234},1420,11055},
    [5236]={50,58,28,0,"Return to the Bulwark",2,{5235},1422,176392},
    [5237]={50,58,28,0,"Mission Accomplished!",1},
    [5238]={50,58,28,0,"Mission Accomplished!",2},
    [6135]={56,60,139,1,"Duskwing, Oh How I Hate Thee...",2,{6022,6042,6133},1423,11878},
    [6136]={56,60,139,1,"The Corpulent One",2,{6022,6042,6133},1423,11878},
    [6144]={56,60,139,0,"The Call to Command",2,{6135,6136},1423,11878},
    -- Forever Azshara/Timbermaw chapter: the three scouting jobs unlock
    -- together, but returning to Rageroar requires all three payouts.
    -- The cure is a separate track. Do not chain the optional horn/item
    -- pickups, infer reputation, or put Gorn's Felwood offer in Azshara.
    [86752]={47,53,16,0,"Report to Rageroar",0,{86746},1447,235903},
    [86791]={47,53,16,0,"Missing Blackmaw Scouts",0,{86752},1447,236573},
    [86777]={47,53,16,0,"Master Feardred",0,{86791},1447,236770},
    [86792]={47,54,16,0,"Thinning Their Forces",0,{86791},1447,236770},
    [86796]={47,54,16,0,"Later, Satyr",0,{86791},1447,237007},
    [86797]={47,53,16,0,"Return to Rageroar",0,{86777,86792,86796},1447,236770},
    [86798]={47,55,1769,0,"Timbermaw Reinforcements",0,{86797},1447,236573},
    [87346]={47,55,16,0,"Chieftain Bloodmaw",0,{86798},1448,11555},
    [86814]={47,55,16,1,"Blackmaw Counter-Offensive",0,{87346},1448,11555},
    [92065]={47,60,16554,81,"Blackmaw Reclamation",0,{86814},1447,236573},
    [86804]={47,53,16,0,"An Unlikely Source",0,{86799},1447,235906},
    [86925]={47,53,16,0,"Toil and Trouble",0,{86804},1447,506307},
    [86926]={47,53,16,0,"Felfire Burn, Cauldron Bubble",0,{86925},1447,506307},
    [86927]={47,53,16,0,"Running Firewater",0,{86926},1447,506307},
    [86812]={47,53,16,0,"Transmuted Tincture",0,{86927},1447,235906},
    [86813]={47,53,16,0,"Potential Panacea",0,{86812},1447,235906},
}
function AT.GetLevelGuideCampaignRule(q,d)
    local r=campaign[q]
    if r and d and d[1]==r[1] and d[2]==r[2] and d[3]==r[3] and d[4]==r[4] and d[9]==r[5] then
        return r
    end
end
function AT.IsLevelGuideCampaignOffer(rule,offer,chart)
    if not (rule and offer and positive(rule[9]) and rule[8]==chart and offer.entity==rule[9]
        and safe(IsInInstance)==false) then return false end
    local pane=_G.GossipFrame
    return offer.direct==true or safe(pane and pane.IsVisible,pane)==true
end
end
-- The unmodified skill line rank is separate from temporary boosts. Read
-- only the current character once per forecast; thresholds, not individual
-- skill-up points, determine whether a refresh can change available work.
do
local leatherSpecializations={10656,10658,10660}
function AT.ReadLevelGuideLeatherTier()
    local row=safe(C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID,165)
    local rank=field(row,"rank")
    if field(row,"skillID")~=165 or field(row,"isHeader")~=false
        or not number(rank) or rank~=floor(rank) or rank<0 or rank>1000 then return false end
    return rank>=225 and 225 or rank>=200 and 200 or 0
end
function AT.ReadLevelGuideLeatherSpecialization()
    local known,uncertain
    for _,spell in ipairs(leatherSpecializations) do
        local has=safe(C_SpellBook and C_SpellBook.IsSpellKnown,spell)
        if has==true then
            if known then return -1 end
            known=spell
        elseif has~=false then uncertain=true end
    end
    -- A historical completion doesn't prove chosen training is still known
    -- after a legitimate reset. A positive live known specialty is stronger.
    return known or not uncertain and 0 or false
end
function AT.LevelGuideLeatherChanged(snapshot,spellOnly)
    local state=snapshot and snapshot.leatherEligibility
    local owner=snapshot and snapshot.levelingOfferIdentity
    if not state or spellOnly and not state.checked or not owner or owner.owner~=AT.char
        or owner.guid~=safe(UnitGUID,"player") or owner.faction~=safe(UnitFactionGroup,"player")
        or snapshot.level~=AT.GetLiveLevelGuideLevel() then return false end
    if not spellOnly and AT.ReadLevelGuideLeatherTier()~=state.tier then return true end
    return state.checked and AT.ReadLevelGuideLeatherSpecialization()~=state.specialty or false
end
end
local bundledFaction={[2821]="Alliance",[2822]="Horde",[2980]="Horde",[2987]="Horde",[2769]="Alliance",[2936]="Horde",[2991]="Alliance",[4264]="Alliance",
    [4081]="Horde",[4082]="Horde",[96770]="Alliance",[96775]="Horde",
    [7802]="Alliance",[7807]="Alliance",[7803]="Alliance",[7808]="Alliance",[7826]="Horde",[7833]="Horde",
    -- Both the exact donor and the exact trainer are faction-restricted;
    -- the native quest race mask alone permits these cross-faction rows.
    [7792]="Alliance",[7798]="Alliance",[7820]="Horde",[7821]="Horde",
    [95817]="Alliance",[95818]="Alliance",[95819]="Horde",[95820]="Horde",[95821]="Horde"}
-- Recorded stock is a local, faction-compatible option, not proof of current
-- stock/price, a quest offer, or a drop rate. Avoid the generic item/vendor table.
local function shopOptions(item,map,side,shops)
    local stock=AT.NQTDB and AT.NQTDB.ObjectiveVendors
    local found
    for _,r in ipairs(stock and stock[item] or {}) do
        if positive(r[1]) and validName(r[2]) and (r[3]==0 or r[3]==side) and r[4]==map
            and positive(r[5]) and positive(r[6]) and r[5]<1 and r[6]<1 then
            local key=("%d:%.8f:%.8f"):format(r[1],r[5],r[6])
            local offers=shops[key]
            if not offers then offers={};shops[key]=offers end
            offers[item]=true;found=true
        end
    end
    return found
end
local function shopVisits(shops,remaining)
    local visits=0
    -- Only group when each remaining item has recorded stock at the same
    -- exact NPC/point. A deterministic greedy cover bounds mixed-shops effort.
    while next(remaining) do
        local best,nBest=nil,0
        for key,items in pairs(shops) do
            local n=0
            for item in pairs(items) do if remaining[item] then n=n+1 end end
            if n>nBest or n>0 and n==nBest and key<best then best,nBest=key,n end
        end
        if not best then break end
        for item in pairs(shops[best]) do remaining[item]=nil end
        visits=visits+1
    end
    return visits
end
function AT.ScoreLevelGuideQuest(q,data,level,size,info)
    local qLevel=(positive(info.level) and info.level) or data and data[2] or level
    local kills,items,other,unknown,collectionWork=0,0,0,0,0
    local speed=({1,1.55,1.9})[size] or 1
    local personalLoot=({1,1.65,2.20})[size] or 1
    local shared=partyDrops[q]
    local killByMob,collectByMob={},{}
    local slowest,someKills,someItems
    local shopMap,shopSide=info.shopMap,info.shopSide
    local db=AT.NQTDB
    local shopFacts=positive(shopMap) and (shopSide==1 or shopSide==2) and info.status~="Turn in"
        and db and db.VendorObjectives and db.VendorObjectives[q]
    local stock,shopping=shopFacts and {} or nil,shopFacts and {} or nil
    local shopTypes,shopUnits=0,0
    local objectives,live,completeMix=readObjectives(q,data,info.held,shopFacts)
    local splitProgress
    if info.held and info.status=="In log" then splitProgress=splitDungeonProgress(q,data,live) end
    for _,ob in ipairs(objectives) do
        local kind,item,_,n,shopItem=unpack(ob)
        if kind==1 then
            someKills=true;kills=kills+n
            if positive(item) then killByMob[item]=(killByMob[item] or 0)+n end
        elseif kind==2 then
            someItems=true;items=items+n
            if n>0 then
                local p,mob=probability(q,item,size)
                local perParty=shared and shared[item] and 1 or personalLoot
                if p then
                    slowest=min(slowest or 1,p)
                    local expected=n/max(.01,p)*perParty
                    if positive(mob) then collectByMob[mob]=(collectByMob[mob] or 0)+expected
                    else collectionWork=collectionWork+expected end
                elseif shopItem and shopOptions(shopItem,shopMap,shopSide,stock) then
                    if not shopping[shopItem] then shopTypes=shopTypes+1 end
                    shopping[shopItem]=true;shopUnits=shopUnits+n
                else unknown=unknown+1;collectionWork=collectionWork+n*2.5*perParty end
            end
        else other=other+min(n,3) end
    end
    local category=someKills and (someItems and "mixed" or "kill") or someItems and "collect" or "other"
    local remainingKind=category=="mixed" and completeMix
        and (kills>0 and (items>0 and "mixed" or "kill") or items>0 and "collect" or "other") or nil
    local visits=shopTypes>0 and shopVisits(stock,shopping) or 0
    -- Work units, not measured minutes. A shop stop isn't a sequence of kills
    -- and doesn't use combat-speed or personal-drop-sharing multipliers.
    local work=5+kills/speed+collectionWork/speed+other*5+visits*1.5+shopUnits*.25
    for mob,expected in pairs(collectByMob) do
        -- Share credit with a kill objective for the same verified source.
        work=work+max(0,expected-(killByMob[mob] or 0))/speed
    end
    if info.status=="Turn in" then work=2 end
    local delta=level-qLevel
    local scale=delta<=3 and 1 or max(.16,1-(delta-3)*.15)
    local apiXP
    local dialogXP=info.dialogueXP
    if info.queryReward~=false and (info.status~="In range" or info.queryReward) then
        -- Forever exposes the character reward by ID without selecting a quest.
        if dialogXP~=nil then apiXP=dialogXP
        else
            if info.held or info.status=="Pick up" then apiXP=safe(_G.GetQuestLogRewardXP,q) end
            if not positive(apiXP) or apiXP%1~=0 then apiXP=safe(Q and Q.GetQuestRewardXP,q) end
            if not positive(apiXP) or apiXP%1~=0 then apiXP=nil end
        end
    end
    local relative=(qLevel+7)^1.25*(data and tierWeight[data[6]] or .77)*(data and data[7] or 1)*scale
    -- The first-time quest with the same name (#1707) still gives XP.
    if q==1878 then relative,apiXP=0,nil end
    local noPayout=apiXP==0 and dialogXP==0
    if noPayout then relative=0 end
    return {kind=category,remainingKind=remainingKind,work=work,potential=relative,exactXP=apiXP,
        levelingNoPayout=noPayout or nil,
        lowRate=slowest,unknown=unknown>0,kills=kills,items=items,level=qLevel,vendorItems=shopTypes,vendorVisits=visits,
        journeySplitDungeonProgress=splitProgress}
end
-- Observed reward samples are not base XP. Prefer the exact quest at
-- matching level; otherwise estimate only within a supported level band.
local function xpDecay(qLevel,playerLevel)
    return max(.16,1-max(0,playerLevel-qLevel-3)*.15)
end
local function xpEstimator(data,records,sameLevel)
    local byLevel={}
    for q,observations in pairs(records) do
        local d=data[q]
        if d and positive(d[2]) and (d[7] or 1)>0 then
            local qLevel=d[2]
            local base=(qLevel+7)^1.25*(tierWeight[d[6]] or .77)*(d[7] or 1)
            byLevel[qLevel]=byLevel[qLevel] or {}
            for pl,xp in pairs(observations) do
                local r=byLevel[qLevel]
                r[#r+1]=xp/(base*xpDecay(qLevel,pl))
            end
        end
    end
    local factors={}
    return function(q,relative,qLevel,playerLevel)
        local samples=records[q]
        if samples and samples[playerLevel] then return samples[playerLevel] end
        local observed=sameLevel[q]
        if observed and positive(observed[playerLevel]) then return observed[playerLevel] end
        -- Do not trade same-quest evidence for a population estimate when
        -- both levels are in the model's full-reward band. Conflicting
        -- observations deliberately fall back; live character XP wins above.
        if samples and xpDecay(qLevel,playerLevel)==1 then
            local agreed
            for observedLevel,value in pairs(samples) do
                if positive(observedLevel) and positive(value) and xpDecay(qLevel,observedLevel)==1 then
                    if agreed and agreed~=value then agreed=false;break end
                    agreed=value
                end
            end
            if agreed then return agreed end
        end
        local ratio=factors[qLevel]
        if ratio==nil then
            local near={}
            for l=max(1,qLevel-5),min(60,qLevel+5) do
                for _,r in ipairs(byLevel[l] or {}) do near[#near+1]=r end
            end
            table.sort(near)
            ratio=#near>=3 and near[ceil(#near/2)] or false
            factors[qLevel]=ratio
        end
        return ratio and max(25,25*floor(relative*ratio/25+.5)) or nil
    end
end
local function mapSet()
    local places,zones,categories,dungeonAreas,dungeons,dungeonMaps={},{},{},{},{},{}
    local function addMap(id,name,lo,hi)
        if zones[id] then return zones[id] end
        if not positive(id) or not validName(name) then return end
        if AT.LevelGuideZoneRanges then
            local published=AT.LevelGuideZoneRanges[id]
            lo,hi=published and published[1],published and published[2]
        end
        local p={id="zone:"..id,map=id,name=name,lo=lo,hi=hi,kind="zone",quests={},rangeKnown=positive(lo) and positive(hi)}
        zones[id]=p;places[#places+1]=p
        return p
    end
    for _,d in ipairs(classicZones) do
        local n=field(mapInfo(d[2]),"name") or d[5]
        categories[d[1]]=addMap(d[2],n,d[3],d[4])
    end
    -- Forever chart 2482 is an outdoor child of Kalimdor (1414).
    -- Its name/children can load late and it is absent from OpenMap's
    -- published bands. Do not invent a band or use area 616 as an offer.
    local hyjal=mapInfo(2482)
    if not field(hyjal,"mapType") or field(hyjal,"mapType")==3 then
        local name=field(hyjal,"name")
        addMap(2482,validName(name) and name or "Mount Hyjal")
    end
    local additionalNames={[2548]="Riverglades",[2521]="Zephras Isle"}
    for map in pairs(AT.LevelGuideZoneRanges or {}) do
        addMap(map,field(mapInfo(map),"name") or additionalNames[map])
    end
    for m in pairs(AT.ObservedQuestStarts or {}) do
        local id,n=outdoor(m)
        if id then addMap(id,n) end
    end
    local current=safe(M and M.GetBestMapForUnit,"player")
    local map,n=outdoor(current)
    if map then addMap(map,n) end
    -- Add actual continent children to browse new unobserved outdoor zones, without requesting map data.
    local areasByName={}
    for id,p in pairs(zones) do areasByName[key(p.name)]=id end
    for _,continent in ipairs({1414,1415}) do
        local list=safe(M and M.GetMapChildrenInfo,continent,3,false)
        if type(list)=="table" then
            for _,entry in ipairs(list) do
                local id,name=field(entry,"mapID"),field(entry,"name")
                if positive(id) and validName(name) then
                    local prior=areasByName[key(name)]
                    if prior and prior~=id then areasByName[key(name)]=false
                    elseif prior==nil then areasByName[key(name)]=id end
                    addMap(id,name)
                end
            end
        end
    end
    for _,v in ipairs(instanceDefs) do
        local p={id="dungeon:"..key(v[4]),name=v[4],lo=v[2],hi=v[3],
            map=positive(v[5]) and v[5] or areasByName.riverglades,kind="dungeon",note=v[6],quests={},rangeKnown=true}
        places[#places+1]=p;dungeons[key(v[4])]=p
        if positive(v[1]) then dungeonAreas[v[1]]=p end
    end
    for _,continent in ipairs({1414,1415}) do
        local list=safe(M and M.GetMapChildrenInfo,continent,4,true)
        if type(list)=="table" then
            for _,entry in ipairs(list) do
                local id,n=field(entry,"mapID"),field(entry,"name")
                local wing=validName(n) and stratholmeWingByName[lower(n)]
                local p=validName(n) and dungeons[wing and "stratholme" or dungeonKey(n)]
                if positive(id) and p then
                    dungeonMaps[id]=p
                    if p.id=="dungeon:stratholme" then
                        p.wingMaps=p.wingMaps or {}
                        local slot=wing or "generic"
                        local prior=p.wingMaps[slot]
                        if prior==nil then p.wingMaps[slot]=id
                        elseif prior~=id then p.wingMaps[slot]=false end
                    end
                    if not wing and (not p.artMap or id<p.artMap) then p.artMap=id end
                end
            end
        end
    end
    return places,zones,categories,dungeonAreas,dungeons,map,areasByName,dungeonMaps,current
end
-- Rank Quest's geography census is intentionally independent of For You:
-- a pickup need not be available right now to count toward zone completion.
local zoneCensus,zoneCensusData,zoneCompleted,zoneBulkLoaded
local zoneCompletionMisses,zoneCompletionBucket={},nil
local zoneCompletionOwner,zoneCompletionGUID
-- Forever clients can expose both the modern ID list and the older
-- quest-ID keyed completion table. Positive history from either wins
-- over a stale negative result from a per-quest API.
local function completedQuestIDs()
    local lookup={}
    local native=safe(Q and Q.GetAllCompletedQuestIDs)
    if type(native)=="table" then
        for k,v in pairs(native) do
            if positive(v) then lookup[v]=true
            elseif plain(v) and v==true and positive(k) then lookup[k]=true end
        end
    end
    local legacy={}
    local returned=safe(_G.GetQuestsCompleted,legacy)
    local function addLegacy(records)
        for k,v in pairs(records) do
            local id=plain(k) and tonumber(k)
            if positive(id) and plain(v) and (v==true or v==1 or v==id) then lookup[id]=true end
        end
    end
    addLegacy(legacy)
    if type(returned)=="table" and returned~=legacy then addLegacy(returned) end
    return lookup,type(native)=="table" or type(returned)=="table" or next(legacy)~=nil
end
local completionOwner,completionGUID,completionWitnesses
local newGossipOffer
local function observedGuideCompletions()
    local owner,guid=AT.char,safe(UnitGUID,"player")
    local faction=safe(UnitFactionGroup,"player")
    if type(owner)~="table" or type(guid)~="string" or not guid:match("^Player%-%d+%-%x+$")
        or faction~="Alliance" and faction~="Horde" then return end
    if completionOwner~=owner or completionGUID~=guid or completionWitnesses.faction~=faction then
        completionOwner,completionGUID,completionWitnesses=owner,guid,{faction=faction,live={},bulk={},extent=0}
    end
    return completionWitnesses.live,completionWitnesses
end
-- Neither imported history nor a previously completed cycle may survive
-- an explicit native restart of that exact ID.
function AT.ForgetLevelGuideColdCompletion(q)
    if not positive(q) then return end
    local _,witness=observedGuideCompletions()
    if witness then
        witness.bulk[q],witness.live[q]=nil,nil
        if witness.checked then witness.checked[q]=nil end
    end
end
local function completionFlag(q)
    local a=safe(Q and Q.IsQuestFlaggedCompleted,q)
    if a==true then return true end
    local b=safe(_G.IsQuestFlaggedCompleted,q)
    if b==true then return true end
    if a==false or b==false then return false end
end
local function rememberTurnIn(q)
    if not AT.char then return end
    AT.char.levelGuideTurnIns=AT.char.levelGuideTurnIns or {}
    AT.char.levelGuideTurnIns[q]=true
end
function AT.InvalidateZoneQuestProgress(q)
    if positive(q) then
        rememberTurnIn(q)
        if zoneCompleted and zoneCompletionOwner==AT.char and zoneCompletionGUID==safe(UnitGUID,"player") then
            zoneCompleted[q]=true
        end
    else zoneCompleted=nil;zoneBulkLoaded=nil;zoneCensus=nil;zoneCompletionMisses={} end
end
function AT.GetZoneQuestProgress(map)
    if not positive(map) then return end
    local data=AT.ForeverLevelGuideQuests
    if type(data)~="table" or not next(data) then return end
    if not zoneCensus or zoneCensusData~=data then
        local _,zones,areas,inst,_,_,named=mapSet()
        local mapped={}
        zoneCensus,zoneCensusData={},data
        for q,d in pairs(data) do
            local area,tag=d[3],d[4]
            if plausibleQuest(q,d[9]) and positive(area) and not inst[area] and tag~=81
                and tag~=62 and tag~=41 and tag~=83 and tag~=84 and tag~=85 and tag~=88 and tag~=89
                and (safe(AT.IsForeverOutdoorQuest,q)==true or not safe(AT.ForeverDungeonForQuest,q)) then
                if mapped[area]==nil then
                    local name=safe(M and M.GetAreaInfo,area)
                    local namedMap=validName(name) and named[key(name)]
                    mapped[area]=areas[area] or namedMap and zones[namedMap] or false
                end
                local p=mapped[area]
                if p then
                    local list=zoneCensus[p.map]
                    if not list then list={};zoneCensus[p.map]=list end
                    list[#list+1]=q
                end
            end
        end
    end
    local owner,guid=AT.char,safe(UnitGUID,"player")
    if zoneCompletionOwner~=owner or zoneCompletionGUID~=guid then
        zoneCompletionOwner,zoneCompletionGUID=owner,guid
        zoneCompleted,zoneBulkLoaded,zoneCompletionMisses,zoneCompletionBucket=nil,nil,{},nil
    end
    -- Bulk history may not be ready on the first few draws. Keep exact
    -- per-quest positives separate from the question of bulk readiness.
    zoneCompleted=zoneCompleted or {}
    local now=safe(GetTime)
    local retrying=type(zoneBulkLoaded)=="number"
    if not zoneBulkLoaded or retrying and number(now) and now>=zoneBulkLoaded then
        local lookup,loaded=completedQuestIDs()
        for id in pairs(lookup) do zoneCompleted[id]=true end
        -- The bulk APIs can report an empty table while login history is
        -- still loading. Recheck once after it settles, only on a redraw.
        -- A genuinely empty character must not rescan on every update.
        if number(now) and not next(lookup) and (loaded and not retrying or not loaded and retrying) then
            zoneBulkLoaded=now+2
        else
            zoneBulkLoaded=loaded
        end
    end
    local _,_,race=safe(UnitRace,"player")
    local _,_,class=safe(UnitClass,"player")
    local faction=safe(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or -1
    local done,total=0,0
    local bucket=type(now)=="number" and floor(now/5) or nil
    if bucket~=zoneCompletionBucket then zoneCompletionMisses={};zoneCompletionBucket=bucket end
    local ledger=AT.char and AT.char.levelGuideTurnIns
    for _,q in ipairs(zoneCensus[map] or {}) do
        local d=data[q]
        local completion=(zoneCompleted and zoneCompleted[q]) or ledger and ledger[q]==true
        if not completion and not zoneCompletionMisses[q] then
            completion=completionFlag(q)==true
            if completion then zoneCompleted[q]=true
            elseif bucket then zoneCompletionMisses[q]=true end
        end
        if completion or (not bundledFaction[q] or side<0 or bundledFaction[q]==faction)
            and AT.QuestCatalogRaceAllows(d[5],race,side) and maskHas(recordedClassMask[q] or d[8],class)
            and safe(Q and Q.IsQuestDisabledForSession,q)~=true then
            total=total+1
            if completion then done=done+1 end
        end
    end
    return done,total
end
local function validPoint(x,y)
    return number(x) and number(y) and x<=1 and y<=1 and (x>0 or y>0)
end
local function journalQuestStart(q,side)
    local journal=field(_G,"ForeverDungeonJournal_NS")
    local row=field(field(journal,"QUEST_START_MAPS"),q)
    local map,x,y=field(row,"mapID"),field(row,"x"),field(row,"y")
    if not positive(map) or not validPoint(x,y) then return end
    local faction=field(row,"faction")
    if faction=="Alliance" and side~=1 or faction=="Horde" and side~=2 then return end
    local name=field(row,"targetName")
    local ids=field(journal,"ARROW_NPC_IDS")
    if not validName(name) then
        local text=field(row,"label")
        local candidate=validName(text) and (text:match("^(.-)%s+%-%s+") or text)
        if validName(candidate) and positive(field(ids,candidate)) then name=candidate end
    end
    if validName(name) then return {map=map,x=x,y=y,name=name,npc=field(ids,name)} end
end
local function chooseItemStart(q,p,side)
    local r=AT.LevelGuideItemStarts and AT.LevelGuideItemStarts[q]
    if not r or r[3] and r[3]~=side then return end
    local best,bestRank
    local function visible(a) return not a[9] or a[9]==0 or a[9]==side end
    for _,a in ipairs(r[2]) do
        local map=a[1]
        local rank=positive(map) and validPoint(a[2],a[3]) and ((map==p.artMap or map==p.map or positive(p.map) and outdoor(map)==p.map) and 3 or 2) or 1
        if visible(a) and (not bestRank or rank>bestRank) then best,bestRank=a,rank end
    end
    if not best then
        local witnesses=AT.NQTDB and AT.NQTDB.ItemStarterWitnesses
        local evidence=witnesses and witnesses[q]
        local locale=safe(GetLocale)
        if q==4264 and side==1 and evidence and evidence[1]==11446 and r[1]==11446
            and (locale=="enUS" or locale=="enGB") then
            -- Blizzard's Forever Onyxia attunement guide names the enemy family and
            -- dungeon, not a particular NPC, floor, route point or drop rate.
            return {pickup=true,item=11446,sourceKind=1,sourceName="Anvilrage dwarves",
                sourceArea="Blackrock Depths",areas={}}
        end
        if evidence and evidence[1]==r[1] and (locale=="enUS" or locale=="enGB") then
            -- The drop and area are known; the precise pickup position is
            -- not. Do not use a dungeon entrance or an outdoor placeholder.
            return {pickup=true,item=r[1],sourceKind=evidence[2],source=evidence[3],
                sourceName=evidence[4],sourceArea=evidence[5],areas={}}
        end
    end
    local areas={}
    if best and positive(best[1]) and validPoint(best[2],best[3]) then
        areas[1]={x=best[2],y=best[3],radius=best[4]}
        for _,a in ipairs(r[2]) do
            if #areas>=6 then break end
            if a~=best and visible(a) and a[1]==best[1] and validPoint(a[2],a[3]) then
                local duplicate=false
                for _,b in ipairs(areas) do
                    if abs(a[2]-b.x)+abs(a[3]-b.y)<.025 then duplicate=true;break end
                end
                if not duplicate then areas[#areas+1]={x=a[2],y=a[3],radius=a[4]} end
            end
        end
    end
    return {item=r[1],map=best and best[1],x=best and best[2],y=best and best[3],radius=best and best[4],areas=areas,
        sourceKind=best and best[5],source=best and best[6],sourceName=best and best[7],sourceArea=best and best[8],pickup=true}
end
local function chooseGiver(q,p,side,fallback)
    local known
    local ambiguous=false
    local function consider(rows,displayOnly)
        for _,r in ipairs(rows or {}) do
            if (r[4]==0 or r[4]==side) and positive(r[1]) and validPoint(r[2],r[3]) then
                local zoneID=outdoor(r[1]) or r[1]
                local mapFit=zoneID==p.map or r[1]==p.artMap
                if not known or mapFit and not known.mapFit then
                    known={map=r[1],x=r[2],y=r[3],name=r[6],npc=r[7]~=1 and r[5] or nil,
                        entity=r[5],mapFit=mapFit,displayOnly=displayOnly}
                    ambiguous=false
                elseif mapFit==known.mapFit and r[5]~=known.entity then
                    ambiguous=true
                end
            end
        end
    end
    consider(AT.LevelGuideQuestGivers and AT.LevelGuideQuestGivers[q])
    if not known or ambiguous then
        local prior,wasAmbiguous=known,ambiguous
        known,ambiguous=nil,false
        consider(AT.LevelGuideMoreOffers and AT.LevelGuideMoreOffers[q])
        if not known then known,ambiguous=prior,wasAmbiguous end
    end
    local starts=AT.NQTDB and AT.NQTDB.Starts
    if not known and starts then consider(starts[q]) end
    -- ForeverVerifiedEndpointReferences describes turn-ins, never quest starts.
    if known and not ambiguous then return known end
    local leads=AT.LevelGuideHistoricalStartLeads
    if not known and leads and leads[q] then
        consider(leads[q],true)
        if known and not ambiguous then return known end
    end
    local pickup=chooseItemStart(q,p,side)
    if pickup and positive(pickup.map) and validPoint(pickup.x,pickup.y) then return pickup end
    local journal=p.kind=="dungeon" and journalQuestStart(q,side) or nil
    if journal then return journal end
    -- A native offer has a real pin even if the client leaves the giver anonymous.
    if fallback and positive(fallback.map) and validPoint(fallback.x,fallback.y) then
        return fallback
    end
    -- Historically recorded start relationships, joined to a currently
    -- observed location of the exact NPC. This is a lead, not a live offer.
    -- Do not use it to replace a competing giver, a map pin, or an item area.
    if not known and AT.NQTDB and AT.NQTDB.ClassicStarts then
        consider(AT.NQTDB.ClassicStarts[q])
        if known and not ambiguous then known.startReference=true;return known end
    end
    return pickup
end
-- Stock Forever QuestPOIMapInfo does not include a giver name. Supply a
-- contact only where the exact quest's recorded NPC independently matches
-- this chart and native point. Classic/historical starts, objects and
-- incompatible faction variants are not a substitute for that evidence.
function AT.MatchLevelGuideMapOfferContact(q,map,x,y,side)
    if not (positive(q) and positive(map) and validPoint(x,y) and (side==1 or side==2)) then return end
    local who,entity,conflict
    local function consider(rows)
        for _,r in ipairs(rows or {}) do
            if r[1]==map and validPoint(r[2],r[3]) and abs(r[2]-x)+abs(r[3]-y)<=.004
                and positive(r[5]) and validName(r[6]) and r[6]:find("%S") then
                if (r[4]~=0 and r[4]~=side) or r[7]==1 or (entity and (entity~=r[5] or key(who)~=key(r[6]))) then
                    conflict=true
                else who,entity=r[6],r[5] end
            end
        end
    end
    consider(AT.LevelGuideQuestGivers and AT.LevelGuideQuestGivers[q])
    consider(AT.LevelGuideMoreOffers and AT.LevelGuideMoreOffers[q])
    if not conflict then return who,entity end
end
-- Level Guide art/Steps only: this contact never creates eligibility or enters
-- the authenticated pickup, waypoint, ranking, chain or party/action records.
function AT.GetLevelGuideRecordedStockContact(q,place)
    local point=type(q)=="table" and q.levelingOfferPoints and q.levelingOfferPoints[place]
    if not (point and point.stockAnonymous and q.journeyOffers and q.journeyOffers[place]=="map_offer") then return end
    local x,y,map=point.x,point.y,point.map
    local id=q.id
    local witness=AT.ForeverObservedOfferContacts and AT.ForeverObservedOfferContacts[id]
    if not witness or witness[2]~=map then return end
    local side=witness[3]
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local version,rawBuild=safe(GetBuildInfo)
    local build=plain(rawBuild) and (type(rawBuild)=="string" or type(rawBuild)=="number") and tonumber(rawBuild)
    if not plain(version) or version~="1.60.1" or not build or build<witness[6]
        or (build~=71139 and build~=71309 and build~=71346) then return end
    local faction=safe(UnitFactionGroup,"player")
    if not (side==1 and faction=="Alliance" or side==2 and faction=="Horde") then return end
    local _,_,race=safe(UnitRace,"player")
    local _,_,class=safe(UnitClass,"player")
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[id]
    if not def or def[9]~=witness[5] or not positive(race) or race~=floor(race) or not positive(class)
        or class~=floor(class) or not AT.QuestCatalogRaceAllows(def[5],race,side)
        or not maskHas(recordedClassMask[id] or def[8],class) or field(mapInfo(map),"mapType")~=3 then return end
    if not validPoint(x,y) or abs(witness[7]-x)+abs(witness[8]-y)>.004 then return end
    -- Any newer conflicting exact source takes priority, even if far away.
    local function agrees(rows)
        for _,r in ipairs(rows or {}) do
            if (r[4]==0 or r[4]==side) and (r[5]~=witness[1] or r[1]~=map
                or r[7]==1) then return false end
        end
        return true
    end
    if not agrees(AT.LevelGuideQuestGivers and AT.LevelGuideQuestGivers[id])
        or not agrees(AT.LevelGuideMoreOffers and AT.LevelGuideMoreOffers[id])
        or not agrees(AT.LevelGuideHistoricalStartLeads and AT.LevelGuideHistoricalStartLeads[id])
        or not agrees(AT.NQTDB and AT.NQTDB.Starts and AT.NQTDB.Starts[id])
        or not agrees(AT.NQTDB and AT.NQTDB.ClassicStarts and AT.NQTDB.ClassicStarts[id]) then return end
    return witness[4]
end
function AT.GetLevelGuideOfferActor(q,placeID)
    local points=q and q.levelingOfferPoints
    local point=points and points[placeID]
    local name=q and q.journeyNativeOfferActors and q.journeyNativeOfferActors[placeID]
    if validName(name) and name:find("%S") then return name,"native_actor" end
    local source=q and q.journeyOffers and q.journeyOffers[placeID]
    if point and validName(point.catalogActor) and (source=="map_offer"
        or (source=="gossip" or source=="greeting" or source=="detail")
            and q.journeyLiveOfferActor==point.catalogActor and q.journeyLiveOfferEntity==point.catalogEntity) then
        return point.catalogActor,"catalog_match",point.catalogEntity
    end
end
-- A parent query may return child-map display pins: do not treat them as
-- locally corresponding starter points. Legacy fields still work where
-- no stock scope is provided. Never copy coordinates to another chart.
function AT.LevelGuideMapOfferOwnsChart(v,chart,areaMap)
    if type(v)~="table" or not plain(v) then return false end
    local actual=field(v,"startMapID")
    if not plain(v.mapID) or not plain(v.isMapIndicatorQuest) or v.isMapIndicatorQuest==true then return false end
    if v.mapID~=nil then
        return positive(v.mapID) and v.mapID%1==0 and v.mapID==chart and v.isMapIndicatorQuest==false
            and plain(v.childDepth) and (v.childDepth==nil or v.childDepth==0)
            and plain(v.startMapID) and (v.startMapID==nil or actual==chart)
    end
    return not positive(actual) or actual==chart or actual==areaMap
end
-- Proven local work can cross the quest's original catalog boundary.
-- Keep this evidence-scoped: #633's Wetlands entry has an independently
-- verified live object-echo target on the Arathi side of the bridge.
local heldCrossChart={
    [4496]={1446,1449}, -- exact local soil objective, Gadgetzan turn-in
    [633]={1437,1417}, [3761]={1456,1449}, [3764]={1457,1449},
    [970]={1439,1440}, [973]={1439,1440},
    [580]={1434,1425}, [4504]={1446,1449}, [3444]={1446,1413}, [3123]={1444,1425},
    [1154]={1441,1440}, -- held book objective is across the catalog boundary
}
-- Exact 71139 item objectives. These must be served by a current native point
-- and remain assigned to their original reward/turn-in chart.
-- The client leaves these six class quest area fields unset. Restrict the
-- walkthrough placement to a verified held quest and the right class/faction.
local heldTrainingZones={
    [1679]={1455,1,1},
    [1680]={1455,1,1},
    [1684]={1457,1,1},
    [1698]={1433,1,1},
    [1718]={1413,0,1},
    -- Exact held Warrior introductions and defense lessons.
    [1638]={1453,1,1},
    [1639]={1453,1,1},
    [1640]={1453,1,1},
    [1665]={1453,1,1},
    [1505]={1413,2,1},
    [1498]={1411,2,1,nil,1413},
    [1502]={1413,2,1},
    -- Exact Human and Dwarf Tome of Divinity held steps; the shared title is not a racial or phase key.
    [1642]={1453,1,2,1},
    [1643]={1453,1,2,1},
    [1644]={1453,1,2,1},
    [1646]={1455,1,2,3},
    [1647]={1455,1,2,3},
    [1648]={1455,1,2,3},
    [1778]={1455,1,2,3},
    [1779]={1455,1,2,3},
    [1780]={1453,1,2,1},
    [1781]={1453,1,2,1},
    [1785]={1455,1,2,3},
    [1788]={1453,1,2,1},
    [1758]={1455,1,9}, [1801]={1458,2,9},
    [1802]={1455,1,9}, [1803]={1458,2,9}, [1806]={1455,1,2},
    -- Native Paladin category 141; these five exact held chapters lack an
    -- area ID. Keep the defense in Westfall and the later trainer handoffs distinct.
    [1649]={1453,1,2}, [1650]={1436,1,2}, [1651]={1436,1,2},
    [1652]={1453,1,2}, [1653]={1455,1,2},
    [1661]={1453,1,2}, [94971]={1420,2,2,5},
    [94436]={1420,2,2,5}, [94438]={1420,2,2,5}, [94440]={1420,2,2,5},
    [6121]={1450,1,11},
    [6126]={1450,2,11},
    [6127]={1413,2,11},
    [1796]={1413,0,9},
    [4781]={1434,0,9},
    [4783]={1443,0,9,nil,1413},
    [4786]={1413,0,9},
    [4737]={1413,0,9},
    [4739]={1413,0,9},
    [4965]={1413,0,9},
    [4967]={1413,0,9},
    -- Menara's chain has a distinct outdoor cleansing in Dustwallow;
    -- the four class mount lessons share Ratchet but not eligibility.
    [4961]={1445,0,9},
    [4487]={1413,1,9}, [4488]={1413,1,9}, [4489]={1413,2,9}, [4490]={1413,0,9},
    -- The Warlock Orb branches have no native catalog area. Keep the
    -- held objective and confirmed ready hand-in on their own charts.
    [1799]={1413,0,9,nil,1445}, [4962]={1443,0,9,nil,1413}, [4963]={1443,0,9,nil,1413},
    [4964]={1413,0,9}, [4975]={1413,0,9}, [4976]={1413,0,9},
    -- Heartswood collection belongs to Ashenvale even though both
    -- verified hand-ins, and the later summons, are in Stormwind.
    [1738]={1440,1,9}, [1739]={1453,1,9},
    -- Native Tome of Divinity tells each Paladin race where to resurrect
    -- the target and where to gather the follow-up script. Held quests only.
    [1783]={1426,1,2,3}, [1784]={1426,1,2,3},
    [1786]={1429,1,2,1}, [1787]={1429,1,2,1},
    -- The shared Felhunter lesson and the two faction tome quests are
    -- held Warlock work; Ratchet is the confirmed hand-in, not a generated pin.
    [1795]={1413,0,9}, [1804]={1413,1,9}, [1805]={1413,2,9},
    -- Nature of the bear and the two separate capital hand-offs have
    -- no native catalog area; only associate already-held Druid work.
    [5929]={1450,1,11}, [5930]={1450,2,11}, [5931]={1457,1,11}, [5932]={1456,2,11},
    -- The Binding shares a title but the three cities, reagents and
    -- Warlock trainers differ. Native descriptions place held work only.
    [1471]={1458,2,9}, [1504]={1454,2,9}, [1689]={1453,1,9},
    -- Exact native instructions and Quel'ana's hand-in place these three
    -- separate Hunter taming exercises on Zephras Isle, not a kill route.
    [94013]={2521,0,3}, [94978]={2521,0,3}, [94979]={2521,0,3},
    [6123]={1439,1}, [6124]={1439,1}, [6125]={1457,1},
    [6128]={1413,2}, [6129]={1413,2}, [6130]={1456,2},
}
-- Native text places these held Shaman quests with no catalog area.
-- Native objective and reward zones for held Warrior armor quests.
-- Forever 71139 priest class quests with no catalog area. Native quest
-- descriptions identify the wounded NPC and where to return. Text only.
local heldPriestGarments={
    [5621]={1438,1,382626,12429,"Sentinel Shaya","Laurna Morninglight in Dolanaar"},
    [5624]={1429,1,382847,12423,"Guard Roberts","Priestess Josetta in Goldshire"},
    [5625]={1426,1,382849,12427,"Mountaineer Dolf","Maxan Anvol in Kharanos"},
    [5648]={1411,2,382607,12430,"Grunt Kor'ja","Tai'jin at Razor Hill"},
    [5650]={1420,2,383114,12428,"Deathguard Kel","Dark Cleric Beryl in Brill"},
}
local heldWarriorArmorMaps={
    [1678]={1426,1455},
    [1683]={1438,1457},
    [1692]={1457,1457},
    [1681]={1426,1455},
    [1686]={1439,1457},
    [1708]={1437,1455},
    [1710]={1441,1457},
    [1842]={1440,1411},
    [1846]={1437,1458},
}
local heldShamanElementalMaps={
    [94503]={1436,1436},
    [94499]={1433,1437},
    [63]={1421,1421},
    [1534]={1440,1413},
    [94465]={1432,1432},
    [94468]={1426,1426},
    [94497]={1437,1437},
    [94500]={1440,1437},
    [94501]={1432,1432},
    [94502]={1436,1432},
    [94505]={1432,1432},
}
local heldCrossChartItems={
    -- Do not move Althalaxx objectives without an exact live Ashenvale marker.
    [970]={5366,381151,1,"Alliance",true}, [973]={5533,381095,1,"Alliance",true},
    [580]={3900,380447,12}, [4504]={11834,383126,12}, [3444]={10556,382202,1}, [3123]={9594,381982,10,"Horde",true},
    [3761]={11018,380578,20,"Horde"}, [3764]={11018,380640,20,"Alliance"},
}
local function exactLocalHeldObjective(quest,map)
    local pair=heldCrossChart[quest]
    if not pair or map~=pair[2] or safe(IsInInstance)~=false or safe(IsIndoors)==true then return end
    if quest==4496 then
        -- Gadgetzan is this field quest's log/turn-in chart. Do not infer
        -- a hive location or reuse a completed soil marker as the gland.
        if safe(Q and Q.IsFailed,quest)==true or safe(Q and Q.IsQuestDisabledForSession,quest)==true
            or safe(Q and Q.IsOnQuest,quest)~=true or safe(Q and Q.GetQuestUiMapID,quest,false)~=pair[1] then return end
        local list=safe(Q and Q.GetQuestObjectives,quest)
        if not plain(list) or type(list)~="table" or #list~=2 then return end
        local soil,gland
        for _,o in ipairs(list) do
            local id=field(o,"itemID")
            local alias=field(o,"itemId")
            local n,need,done=field(o,"numFulfilled"),field(o,"numRequired"),field(o,"finished")
            if field(o,"type")~="item" or alias~=nil and alias~=id
                or not number(n) or n~=floor(n) or not number(need) or n<0 or n>need
                or done~=(n==need) then return end
            if id==11018 and need==5 and not soil then soil=o
            elseif id==11837 and need==1 and not gland then gland=o
            else return end
        end
        if not soil or not gland or field(soil,"finished")~=false or field(gland,"finished")~=true then return end
        local db=AT.NQTDB and AT.NQTDB.ObjectiveSpots
        local obs=db and db[quest] and db[quest][2]
        if type(obs)~="table" or obs[1]~="item" or obs[2]~=11018 or obs[3]~=5 or type(obs[4])~="table" then return end
        local x,y=safe(Q and Q.GetNextWaypointForMap,quest,map)
        if not validPoint(x,y) or safe(AT.IsCompletedNativeQuestObjectivePoint,quest,map,x,y)==true then return end
        for _,p in ipairs(obs[4]) do
            if p[1]==map and validPoint(p[2],p[3]) and (x-p[2])^2+(y-p[3])^2<=.003^2 then
                return map,x,y
            end
        end
        return
    end
    if quest==1154 then
        -- Only the exact unfinished book and its current native marker near
        -- verified object #20725 can move the Journey step, not the atlas row.
        if safe(Q and Q.IsFailed,quest)==true
            or safe(Q and Q.IsQuestDisabledForSession,quest)==true then return end
        local objectives=safe(Q and Q.GetQuestObjectives,quest)
        if not plain(objectives) or type(objectives)~="table" or #objectives~=1 then return end
        local o=objectives[1]
        if field(o,"type")~="item" or field(o,"itemID")~=5860 or field(o,"numRequired")~=1
            or field(o,"numFulfilled")~=0 or field(o,"finished")~=false then return end
        local x,y=safe(Q and Q.GetNextWaypointForMap,quest,map)
        if validPoint(x,y) and (x-.7551)^2+(y-.7445)^2<=.012^2
            and safe(AT.IsCompletedNativeQuestObjectivePoint,quest,map,x,y)~=true then return map,x,y end
        return
    end
    local item=heldCrossChartItems[quest]
    if item then
        if item[4] and item[4]~=safe(UnitFactionGroup,"player") then return end
        local objectives=safe(Q and Q.GetQuestObjectives,quest)
        if type(objectives)~="table" then return end
        local match
        for _,o in ipairs(objectives) do
            if field(o,"type")=="item" and field(o,"itemID")==item[1] then
                if match then return end
                local id=field(o,"objectiveID")
                -- The soil variants already work on clients missing this field.
                -- New cross-chart item cases require the exact objective ID.
                if id~=item[2] and (not item[4] or item[5] or id~=nil) then return end
                match=o
            end
        end
        local n=field(match,"numFulfilled")
        if field(match,"finished")~=false or field(match,"numRequired")~=item[3]
            or not number(n) or n<0 or n>=item[3] or n~=floor(n) then return end
        local x,y=safe(Q and Q.GetNextWaypointForMap,quest,map)
        if validPoint(x,y) and safe(AT.IsCompletedNativeQuestObjectivePoint,quest,map,x,y)~=true then return map,x,y end
        return
    end
    -- Asking the original chart for its off-chart matches requires exact
    -- live objective identity. A unique objective count alone isn't proof.
    local _,off=safe(AT.GetObservedQuestObjectiveSpots,quest,pair[1],true)
    local localPoints={}
    local function pending(p)
        return plain(p) and type(p)=="table" and field(p,1)==map and validPoint(field(p,2),field(p,3))
            and safe(AT.IsCompletedNativeQuestObjectivePoint,quest,map,p[2],p[3])~=true
    end
    for _,p in ipairs(type(off)=="table" and off or {}) do
        if pending(p) then localPoints[#localPoints+1]=p end
    end
    -- Share the route engine's bounded position/world-projection gate.
    -- No POI query, speculative entrance or path solve on Guide refresh.
    local nearby=safe(AT.GetNearbyObservedQuestObjectiveSpots,map,localPoints)
    local p=type(nearby)=="table" and #nearby==1 and nearby[1]
    if pending(p) then return p[1],p[2],p[3] end
end
local readyJourneyReference,heldItemProgressIdentity
local function nativeTurnInDialog()
    local reward,complete=_G.QuestFrameRewardPanel,_G.QuestFrameCompleteQuestButton
    local progress,continue=_G.QuestFrameProgressPanel,_G.QuestFrameCompleteButton
    local ready=safe(reward and reward.IsVisible,reward)==true
        and safe(complete and complete.IsVisible,complete)==true
    local stage=ready and "reward" or nil
    if not ready and safe(progress and progress.IsVisible,progress)==true
        and safe(continue and continue.IsVisible,continue)==true then
        local eligible=safe(IsQuestCompletable)
        ready=eligible==true or eligible==1
        if ready then stage="progress" end
    end
    if ready and safe(UnitExists,"questnpc")==true and safe(UnitIsPlayer,"questnpc")==false then
        local id,name=safe(GetQuestID),safe(UnitName,"questnpc")
        if positive(id) and id==floor(id) and validName(name)
            and (id~=1442 or name=="Thundris Windweaver") then return id,name,stage end
    end
end
local function nativeTurnInChart(id)
    local q,name,stage=nativeTurnInDialog()
    if q==id then return outdoor(safe(M and M.GetBestMapForUnit,"player")),name,stage end
end
local acceptedOwner,acceptedStarts=nil,{}
local function characterAcceptances()
    if acceptedOwner~=AT.char then acceptedOwner,acceptedStarts=AT.char,{} end
    return acceptedStarts
end
local function acceptedEventQuestID(qid,second)
    if not plain(second) then return end
    local id=second==nil and qid or second
    if positive(id) and id==floor(id) then return id end
end
local WATER_POUCH_REPEAT=1878
-- Exact Pix Xizzix weekly IDs, not a blanket exception for repeatables.
local pixDungeonWeekly={[96075]=true,[96076]=true,[96087]=true,[96088]=true}
function AT.IsLevelGuideActiveRepeat(id)
    -- Previous turn-ins are not the current phase of a verified repeat.
    if not plain(id) or id~=WATER_POUCH_REPEAT and not pixDungeonWeekly[id]
        or characterAcceptances()[id]==false or safe(Q and Q.IsRepeatableQuest,id)~=true
        or safe(Q and Q.IsOnQuest,id)~=true or safe(Q and Q.IsQuestDisabledForSession,id)==true then return false end
    -- The audited weekly must be uncompleted in the current native cycle.
    -- Keep older character history, but never treat it as this cycle's state.
    return id==WATER_POUCH_REPEAT or completionFlag(id)==false
end
-- For these exact quests, the observed objective chart is not the payout chart.
local remoteOutdoorPayout={
    [1469]={1425,1453,"Brohann Caskbelly"},
    [249]={1433,1429,"Theocritus",true},
    [293]={1437,1453,"Archbishop Benedictus",true},
    [5245]={1452,1423,"Aurora Skycaller",true},
}
-- The raw dungeon tag describes the chain, not these exact courier legs.
-- Only a current confirmed hand-in can place these quests in the guide.
local outdoorCourierHandIns={
    [2318]={1418,"Jarkal Mossmeld"},
    [2340]={1454,"Dran Droffers"},
}
local function coherentIncompleteObjective(q,requireExactSingleItem)
    local objectives=safe(Q and Q.GetQuestObjectives,q)
    if requireExactSingleItem then
        -- Census decisions need stronger proof than rejecting a stale Map
        -- click. Match a single entire catalog objective to the live row.
        local catalog=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q]
        local known=catalog and catalog[10]
        if not (type(known)=="table" and #known==1 and known[1][1]==2
            and type(objectives)=="table" and #objectives==1 and heldItemProgressIdentity) then return end
        local item,have,need=heldItemProgressIdentity(q,objectives[1])
        return item and have<need or nil
    end
    for _,o in ipairs(type(objectives)=="table" and objectives or {}) do
        local n,needed=field(o,"numFulfilled"),field(o,"numRequired")
        if number(n) and n==floor(n) and n>=0 and positive(needed) and needed==floor(needed)
            and n<needed and field(o,"finished")==false then return true end
    end
end
-- Blizzard Dec 9: a completed Elrick step permits a replacement item
-- at the inn. This is a recorded vendor lead, never a native quest offer.
function AT.IsLevelGuideBloodyMissiveRecovery()
    local locale=safe(GetLocale)
    local _,class,classID=safe(UnitClass,"player")
    if (locale~="enUS" and locale~="enGB") or class~="PALADIN" or classID~=2
        or safe(UnitFactionGroup,"player")~="Alliance" or safe(IsInInstance)~=false
        or outdoor(1445)~=1445 or safe(Q and Q.IsQuestFlaggedCompleted,81765)~=true
        or safe(Q and Q.IsQuestFlaggedCompleted,81766)~=false
        or safe(Q and Q.IsOnQuest,81766)~=false or safe(Q and Q.IsQuestDisabledForSession,81766)==true then return false end
    local count=safe((C_Item and C_Item.GetItemCount) or GetItemCount,219929,false,false,false)
    return number(count) and count==0
end

-- This is the native *suggestion*, not an acceptance rule. Read only for
-- verified fresh offers, not the thousands of recorded-only starts.
function AT.ReadLevelGuideGroupAdvice(q)
    local suggested=safe(Q and Q.GetSuggestedGroupSize,q)
    if positive(suggested) and suggested%1==0 and suggested<=40 then
        if suggested>1 then return suggested end
        return nil -- explicit one is stronger than a generic Group tag
    end
    local tag=field(Enum and Enum.QuestTag,"Group")
    if number(tag) and field(safe(Q and Q.GetQuestTagInfo,q),"tagID")==tag then
        return true -- group-tagged, size unavailable
    end
end
-- A comparison key for a few post-arrival checks, never an eligibility
-- decision. Snapshot primitives now: the client can reuse/mutate a POI list.
-- Ignore log progress and list order; preserve conflicting duplicate starts.
function AT.LevelingOfferKey(list)
    local rows={}
    if type(list)=="table" and plain(list) then
        for _,v in ipairs(list) do
            local q=field(v,"questID")
            if positive(q) and field(v,"isQuestStart")==true then
                local actor=field(v,"questGiverName")
                local function token(key)
                    local x=field(v,key)
                    return number(x) and tostring(x) or x==true and "y" or "-"
                end
                rows[#rows+1]=table.concat({tostring(q),token("startMapID"),token("mapID"),token("childDepth"),
                    token("isMapIndicatorQuest"),token("x"),token("y"),
                    token("isHidden"),token("inProgress"),token("isOnQuest"),token("isAccountCompleted"),
                    validName(actor) and actor or ""},":")
            end
        end
    end
    table.sort(rows)
    return table.concat(rows,"\n")
end
function AT.GetLiveLevelGuideLevel()
    local lv=safe(UnitLevel,"player")
    if positive(lv) and lv<=60 and lv%1==0 then return lv end
end
function AT.ReadLevelGuideRaceIdentity()
    local _,_,race=safe(UnitRace,"player")
    if positive(race) and race%1==0 and (race<=64 or race==95 or race==96) then return race end
end
-- A signed current offer can bridge an unread race, but cannot
-- contradict an exact static mask entirely belonging to the other faction.
function AT.LevelGuideRaceMaskConflicts(mask,side)
    local opposite=side==1 and "aa2aaaaa4e0ab3b2" or side==2 and "55155555b1354c4d"
    if not opposite or #mask~=16 then return false end
    local saw=false
    for i=1,16 do
        local all,other=tonumber(mask:sub(i,i),16),tonumber(opposite:sub(i,i),16)
        if not all then return false end
        for bit=0,3 do
            if floor(all/2^bit)%2==1 then
                if floor(other/2^bit)%2~=1 then return false end
                saw=true
            end
        end
    end
    return saw
end
-- Exact Forever "Buying Friendship" objectives require Neutral with the
-- named clan before the delivery can earn XP. A stale POI (or even the
-- genuine offer) is not evidence of standings. Do not guess from atWarWith,
-- the other clan, a carried tote, or completion of an opposing quest.
function AT.LevelGuideCentaurRequirement(q,d)
    local id,side,clan
    if q==93226 or q==94872 then id,clan=93,"Magram"
    elseif q==93227 or q==94873 then id,clan=92,"Gelkis" end
    if id and d and d[3]==405 and d[9]=="Buying Friendship: "..clan then
        side=(q==93226 or q==93227) and 1 or 2
        return id,side,clan
    end
end
function AT.LevelGuideReputationDelay(id,clan,reactions)
    local reaction=reactions[id]
    if reaction==nil then
        local data=safe(C_Reputation and C_Reputation.GetFactionDataByID,id)
        local value=field(data,"reaction")
        -- Blizzard FactionData.reaction is the character's one-based
        -- standing index (4 = Neutral). Never compare a secret field.
        if field(data,"factionID")==id and field(data,"isHeader")~=true
            and number(value) and value>=1 and value<=8 and value%1==0 then reaction=value
        else reaction=false end
        reactions[id]=reaction
    end
    if reaction==false then return "unknown","Check "..clan.." reputation. This quest requires Neutral." end
    if reaction<4 then return "below_neutral","Requires Neutral reputation with the "..clan.." Clan." end
end

-- These exact Camping 101 follow-ups teach a first profession campsite
-- feature. Initial Cooking training and the general camping introductions
-- are deliberately absent. Forever QuestInfo 71139 category 666: Efficient
-- Games CC BY 4.0. Blizzard's Camping guide documents the rank-20 threshold.
do
local campGroups={
    {171,"Alchemy",96045,97915,97927,97951,97963},
    {164,"Blacksmithing",96044,97900,97916,97928,97939,97952,97964},
    {333,"Enchanting",96059,97901,97929,97953,98284},
    {202,"Engineering",96058,97902,97930,97941,97954,98285},
    {129,"First Aid",96047,97903,97919,97931,97942,97955,97965},
    {356,"Fishing",96050,97904,97920,97932,97943,97967},
    {182,"Herbalism",97905,97921,97933,97957,97968},
    {165,"Leatherworking",96031,97906,97922,97934,97946,97958,97969},
    {186,"Mining",96046,97907,97923,97935,97948,97959,97970},
    {393,"Skinning",96056,97908,97924,97936,97949,97960,97971},
    {197,"Tailoring",96057,96102,97925,97937,97950,97961,97972,97973},
}
local required={}
for _,group in ipairs(campGroups) do
    for i=3,#group do required[group[i]]=group end
end
function AT.GetLevelGuideCampingSkill(q,d)
    local r=required[q]
    if r and d and d[1]==4 and d[2]==6 and d[3]==0 and d[4]==0
        and d[9]=="Camping 101: "..r[2] then return r[1] end
end
function AT.ReadLevelGuideCampingSkill(skill)
    local row=safe(C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID,skill)
    local rank=field(row,"rank")
    -- Stable ID and unmodified native rank only. A header, or an
    -- unreadable/missing rank, is not evidence of access.
    return field(row,"skillID")==skill and field(row,"isHeader")==false
        and number(rank) and rank==floor(rank) and rank>=20 and rank<=1000 or false
end
function AT.LevelGuideCampingSkillChanged(snapshot)
    local skills=snapshot and snapshot.campingSkills
    if not skills or snapshot.level~=AT.GetLiveLevelGuideLevel() then return false end
    local owner=snapshot.levelingOfferIdentity
    if not owner or owner.owner~=AT.char or owner.guid~=safe(UnitGUID,"player")
        or owner.faction~=safe(UnitFactionGroup,"player") then return false end
    for id,qualified in pairs(skills) do
        if AT.ReadLevelGuideCampingSkill(id)~=qualified then return true end
    end
    return false
end
function AT.IsExactLevelGuideCampingOffer(q,g,map,side)
    if not (g and positive(g.entity) and positive(map) and (side==1 or side==2)
        and safe(IsInInstance)==false) then return false end
    -- Only a currently open actual quest panel can override an unreadable
    -- or lagging skill rank. A stale map POI or same-name humanoid cannot.
    local gossip=_G.GossipFrame
    if not (g.direct or safe(gossip and gossip.IsVisible,gossip)==true) then return false end
    local function match(rows)
        for _,r in ipairs(rows or {}) do
            if r[1]==map and r[5]==g.entity and r[7]~=1 and (r[4]==0 or r[4]==side) then return true end
        end
        return false
    end
    return match(AT.LevelGuideQuestGivers and AT.LevelGuideQuestGivers[q])
        or match(AT.LevelGuideMoreOffers and AT.LevelGuideMoreOffers[q])
end
end

-- These Forever-authored transitions point at a useful *check* after confirmed
-- payment, not an inferred quest offer (or a new required prerequisite).
-- Contact signatures are independently recorded starts, never turn-in pins.
AT.LevelGuideProjectedChapterChecks={
    -- Prior quest, canonical outdoor chart, starter entity, starter name.
    [92500]={92171,2482,254131,"Skylord Omnuron"},
    [93831]={92111,2482,256646,"Osi Mistpaw"},
    [93547]={93407,2482,40833,"Tiala Whitemane"},
    [92328]={92011,2482,249235,"Kaylaena Springwhisper"},
    [96931]={96930,2482,257753,"Curious Crow"},
    -- Explicitly authenticated local story checkpoints even when the
    -- historical QuestInfo AreaTable category points elsewhere [12].
    -- No data from these chart exceptions authorizes a route or offer.
    [321]={270,1437,1217,"Glorin Steelbrow",1,20,29,"Lightforge Iron","The Doomed Fleet",.1062,.6049,10},
    [658]={659,1417,2712,"Quae",1,30,36,"Hints of a New Plague?","Hints of a New Plague?",.601,.5381,267},
    [1108]={1106,1418,4618,"Martek the Exiled",0,28,39,"Indurium","Martek the Exiled",.4216,.5289,400},
    [1181]={1180,1434,4631,"Wharfmaster Lozgil",0,29,37,"Goblin Sponsorship","Goblin Sponsorship",.2638,.7357,400},
    [1182]={1181,1434,2496,"Baron Revilgaz",0,29,37,"Goblin Sponsorship","Goblin Sponsorship",.2718,.7692,400},
    [2621]={2784,1435,7572,"Fallen Hero of the Horde",2,45,50,"The Disgraced One","Fall From Grace",.3425,.6599,4},
    -- Foreground recorded chat/author chain: Osi takes 93831 and offers
    -- 91697 on the same witness chart. Advisory only; no new hard gate.
    [91697]={93831,2482,256646,"Osi Mistpaw",0,54,57,"Meet the Elders","Sweetpaw Jam",.2109,.8008},
    -- Efficient Games Forever authored next steps and independent NPC
    -- offer/take observations across 70790–71139. CC BY 4.0, see Givers.
    -- For this cohort, also bind faction, both titles, quest-level bounds,
    -- and archived contact position; never infer additional required edges.
    [57]={56,1431,264,"Commander Althea Ebonlocke",1,18,26,"The Night Watch","The Night Watch",0.7354,0.47},
    [58]={57,1431,264,"Commander Althea Ebonlocke",1,18,30,"The Night Watch","The Night Watch",0.7354,0.47},
    [156]={158,1431,273,"Tavernkeep Smitts",1,20,24,"Gather Rot Blossoms","Zombie Juice",0.7408,0.4484},
    [158]={157,1431,289,"Abercrombie",1,20,24,"Zombie Juice","Deliver the Thread",0.281,0.3149},
    [159]={156,1431,273,"Tavernkeep Smitts",1,20,24,"Juice Delivery","Gather Rot Blossoms",0.7408,0.4484},
    [160]={134,1431,289,"Abercrombie",1,20,30,"Note to the Mayor","Ogre Thieves",0.281,0.3149},
    [175]={174,1431,276,"Viktori Prism'Antras",1,20,25,"Look to the Stars","Look to the Stars",0.7976,0.4801},
    [223]={222,1431,663,"Calor",1,23,31,"Worgen in the Woods","Worgen in the Woods",0.7549,0.4784},
    [227]={225,1431,268,"Sirra Von'Indi",1,28,35,"Morgan Ladimore","The Weathered Grave",0.7256,0.4764},
    [252]={401,1431,268,"Sirra Von'Indi",1,20,30,"Translation to Ello","Wait for Sirra to Finish",0.7256,0.4764},
    [266]={265,1431,267,"Clerk Daltry",1,20,25,"Inquire at the Inn","The Shadowy Search Continues",0.7258,0.469},
    [289]={288,1437,1239,"First Mate Fitzsimmons",1,22,29,"The Cursed Crew","The Third Fleet",0.1087,0.5962},
    [290]={289,1437,1239,"First Mate Fitzsimmons",1,22,30,"Lifting the Curse","The Cursed Crew",0.1087,0.5962},
    [499]={496,1424,2216,"Apothecary Lydon",2,19,22,"Elixir of Suffering","Elixir of Suffering",0.6143,0.1929},
    [502]={501,1424,2216,"Apothecary Lydon",2,21,24,"Elixir of Pain","Elixir of Pain",0.6146,0.1925},
    [532]={529,1424,2215,"High Executor Darthalia",2,19,26,"Battle of Hillsbrad","Battle of Hillsbrad",0.6232,0.204},
    [539]={532,1424,2215,"High Executor Darthalia",2,19,28,"Battle of Hillsbrad","Battle of Hillsbrad",0.6234,0.2025},
    [559]={536,1424,2228,"Lieutenant Farren Orinelle",1,25,32,"Farren's Proof","Down the Coast",0.5143,0.5853},
    [560]={559,1424,2228,"Lieutenant Farren Orinelle",1,25,32,"Farren's Proof","Farren's Proof",0.5137,0.5853},
    [186]={185,1434,717,"Ajeck Rouack",0,28,33,"Tiger Mastery","Tiger Mastery",0.3563,0.1066},
    [187]={186,1434,717,"Ajeck Rouack",0,28,35,"Tiger Mastery","Tiger Mastery",0.3563,0.1066},
    [188]={187,1434,717,"Ajeck Rouack",0,28,37,"Tiger Mastery","Tiger Mastery",0.3563,0.1066},
    [191]={190,1434,718,"Sir S. J. Erlgadin",0,28,33,"Panther Mastery","Panther Mastery",0.3557,0.1054},
    [192]={191,1434,718,"Sir S. J. Erlgadin",0,28,38,"Panther Mastery","Panther Mastery",0.3557,0.1054},
    [569]={568,1434,2464,"Commander Aggro'gosh",2,33,37,"The Defense of Grom'gol","The Defense of Grom'gol",0.3213,0.2883},
    [571]={572,1434,2465,"Far Seer Mok'thardin",2,33,41,"Mok'thardin's Enchantment","Mok'thardin's Enchantment",0.3209,0.2919},
    [572]={570,1434,2465,"Far Seer Mok'thardin",2,33,41,"Mok'thardin's Enchantment","Mok'thardin's Enchantment",0.3213,0.2917},
    [573]={571,1434,2465,"Far Seer Mok'thardin",2,33,44,"Mok'thardin's Enchantment","Mok'thardin's Enchantment",0.3209,0.2919},
    [582]={581,1434,2497,"Nimboya",2,30,37,"Headhunting","Hunt for Yenniku",0.3215,0.2768},
    [600]={605,1434,2498,"Crank Fizzlebub",0,30,41,"Venture Company Mining","Singing Blue Shards",0.2713,0.7728},
    [608]={604,1434,2487,"Fleet Master Seahorn",0,37,45,"The Bloodsail Buccaneers","The Bloodsail Buccaneers",0.2713,0.7701},
    [674]={672,1417,2706,"Tor'gan",2,29,34,"Raising Spirits","Raising Spirits",0.7469,0.3647},
    [675]={674,1417,2792,"Gor'mul",2,29,34,"Raising Spirits","Raising Spirits",0.7277,0.3385},
    [701]={675,1417,2706,"Tor'gan",2,29,37,"Guile of the Raptor","Raising Spirits",0.7469,0.3647},
    [699]={698,1435,5592,"Tok'Kar",2,35,42,"Lack of Surplus","Lack of Surplus",0.8123,0.8099},
    [1422]={699,1435,5592,"Tok'Kar",2,35,45,"Threat From the Sea","Lack of Surplus",0.8123,0.8099},
    [2623]={2622,1435,7643,"Bengor",2,45,55,"The Swamp Talker","The Missing Orders",0.4499,0.5714},
    [82]={992,1446,7724,"Senior Surveyor Fizzledowser",0,39,47,"Noxious Lair Investigation","Gadgetzan Water Survey",0.5019,0.275},
    [110]={10,1446,7724,"Senior Surveyor Fizzledowser",0,39,48,"Insect Part Analysis","The Scrimshank Redemption",0.5023,0.2747},
    [113]={110,1446,5594,"Alchemist Pestlezugg",0,39,48,"Insect Part Analysis","Insect Part Analysis",0.5094,0.2698},
    [379]={243,1446,7407,"Chief Engineer Bilgewhizzle",0,38,46,"Slake That Thirst","Into the Field",0.5243,0.2848},
    [1691]={1690,1446,7407,"Chief Engineer Bilgewhizzle",0,40,44,"More Wastewander Justice","Wastewander Justice",0.5243,0.2848},
    [2606]={2605,1446,7564,"Marin Noggenfogger",0,44,49,"In Good Taste","The Thirsty Goblin",0.5177,0.2863},
    [2873]={2872,1446,7881,"Stoley",0,40,45,"Stoley's Shipment","Stoley's Debt",0.6706,0.2398},
    [95321]={95312,1446,220984,"Fizbuz Mithril",0,36,40,"Tazzik's Dues","Coming to Collect",0.5168,0.2776},
    [2902]={2863,1444,7875,"Hadoken Swiftstrider",2,39,43,"Woodpaw Investigation","Alpha Strike",0.7495,0.425},
    [2974]={2973,1444,4544,"Krueg Skullsplitter",2,38,45,"A Grim Discovery","A New Cloak's Sheen",0.7598,0.4279},
    [3124]={3123,1444,8115,"Witch Doctor Uzer'i",2,40,47,"Hippogryph Muisek","Testing the Vessel",0.7448,0.4338},
    [4841]={4542,1441,10537,"Cliffwatcher Longhorn",2,23,25,"Pacify the Centaur","Message to Freewind Post",0.4572,0.5075},
    [5165]={5159,1448,10922,"Greta Mosshoof",0,48,55,"Dousing the Flames of Protection","Cleansed Water Returns to Felwood",0.5109,0.8224},
    [92011]={92009,2482,249235,"Kaylaena Springwhisper",0,54,58,"Rubble Rummage","Crate Expectations",0.601,0.614},
    [96322]={96255,2482,263757,"Felflick",0,54,58,"A Revenge Now Bitter","Amalgamated Marrow",0.4932,0.7726},
    [93787]={93786,2548,256418,"Krom'rosh",2,36,36,"Food for the Taking","A Message in Blood",0.5945,0.4557},
    [93976]={93788,2548,256657,"Kreza Darkthorn",2,36,36,"The Goblin Trader","Borrowed Blades",0.5987,0.4605},
    [94615]={94613,2548,258317,"Benjy Wheeler",1,36,38,"Foal Play","My Kingdom for a Horse",0.5493,0.7298},
    [95424]={95433,2548,255829,"Clugfist",2,36,41,"Might Makes Right","Death to the Executioner",0.6453,0.149},
    [95913]={95561,2548,263089,"Tessa Dawnbright",1,36,38,"Fit for a Princess","Apple of My Eye",0.6383,0.8233},
    [95957]={95988,2548,255894,"Innkeeper Zizplink",1,36,38,"Drink Up!","Goes Down Smooth",0.7888,0.5399},
    [95961]={95913,2548,263089,"Tessa Dawnbright",1,36,38,"Stepped Out","Fit for a Princess",0.6383,0.8233},
    [95975]={95957,2548,263120,"Gray Dawnbright",1,36,41,"Her World","Drink Up!",0.788,0.5427},
    [95984]={95983,2548,259352,"Watcher Cornelius",1,36,39,"Song of the Strider","A Feast for Buzzards",0.5945,0.6394},
    [96108]={96107,2548,258031,"Neza Bloodsnout",2,36,40,"Poison Tips","Feathers for Fletching",0.6045,0.4778},
}
-- Native child-map identity may witness which zone the player is in.
-- Its local XY and navigation spaces are never transferred to the parent.
function AT.IsLevelGuideChapterLocation(raw,canonical)
    if not positive(raw) or not positive(canonical) then return false end
    if raw==canonical then return true end
    local child=mapInfo(raw)
    return field(child,"mapType")==5 and field(child,"parentMapID")==canonical
        and field(mapInfo(canonical),"mapType")==3
end
function AT.BuildLevelGuide(playerLevel,size)
    local function knownLevel(v)
        if positive(v) and v==floor(v) then return v end
    end
    local reported=AT.GetLiveLevelGuideLevel()
    local level=positive(playerLevel) and playerLevel<=60 and playerLevel%1==0 and playerLevel or reported
    size=positive(size) and max(1,min(3,floor(size))) or 1
    -- A delayed/restricted player read is not a level-one character. Return
    -- an empty non-actionable snapshot without scanning offers or estimating XP.
    if not level then return {size=size,places={},completed={},contextMissing="level"} end
    local greenRange=level==reported and safe(GetQuestGreenRange)
    -- The live client owns the gray threshold. Use a widening Classic-style
    -- estimate only when the API is absent or the requested level is hypothetical.
    if not number(greenRange) or greenRange<0 or greenRange>30 or greenRange~=floor(greenRange) then greenRange=5+floor(level/10) end
    local function trivial(q,qLevel,clientKnown)
        local native=level==reported and safe(Q and Q.IsQuestTrivial,q)
        if native==true then return true end
        -- Only trust a negative answer for an explicit client offer or log
        -- entry; an absent quest may report false before its data is loaded.
        if clientKnown and level==reported and native==false then return false end
        return positive(qLevel) and qLevel<level-greenRange
    end
    local race=AT.ReadLevelGuideRaceIdentity()
    local class=AT.ReadLevelGuideClassIdentity()
    local faction=safe(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or -1
    local pickupOwner,pickupGUID=AT.char,side>0 and level==reported and safe(UnitGUID,"player")
    local projectedOwner
    if type(pickupOwner)=="table" and type(pickupGUID)=="string" and pickupGUID:match("^Player%-%d+%-%x+$")
        and positive(race) and positive(class) and level==reported and level<60 and safe(IsInInstance)==false then
        local locale=safe(GetLocale)
        local v,b=safe(GetBuildInfo)
        b=plain(b) and (type(b)=="string" or type(b)=="number") and tonumber(b)
        if (locale=="enUS" or locale=="enGB") and plain(v) and v=="1.60.1" and (b==71139 or b==71309 or b==71346) then
            projectedOwner=true
        end
    end
    local centaurReactions,campingSkills,leather={},{},nil
    local awaitingRace,awaitingClass
    local journal=field(_G.ForeverDungeonJournal_NS,"DB")
    local dungeonFaction={}
    for _,entry in pairs(type(journal)=="table" and journal or {}) do
        local quests=field(entry,"quests")
        for _,quest in ipairs(type(quests)=="table" and quests or {}) do
            local id,f=field(quest,"id"),field(quest,"faction")
            if positive(id) and (f=="Horde" or f=="Alliance" or f=="Both") then
                local old=dungeonFaction[id]
                dungeonFaction[id]=(old and old~=f and "Both") or f
            end
        end
    end
    local data=AT.ForeverLevelGuideQuests or {}
    local places,zones,categories,dungeonAreas,dungeons,current,areaNames,dungeonMaps,rawCurrent=mapSet()
    local currentArea=current and zones[current] or rawCurrent and (zones[rawCurrent] or dungeonMaps[rawCurrent])
    -- An instance's generic art or entrance chart is for browsing,
    -- not current quest evidence. Capture the exact native wing the player is in.
    local currentMap=current or currentArea and (currentArea.kind=="dungeon" and rawCurrent or currentArea.map)
    local carriedStarts=level==reported and currentArea and side>0 and positive(race) and positive(class)
        and safe(AT.GetLevelGuideCarriedStarts) or {}
    local dialogQuest,dialogActor
    if currentArea and currentArea.kind=="zone" then dialogQuest,dialogActor=nativeTurnInDialog() end
    local known,live,held,ready,candidates,nativeStarts={},{},{},{},{},{}
    local offerEvidence,nativeOfferActors,fieldPoints={},{},{}
    local groupAdvice={}
    local db=AT.NQTDB or {}
    local strictChains=db.RecordedStartPrerequisites or {}
    local documentedChains=db.GuideChainPredecessors or {}
    local estimate=xpEstimator(data,db.GuideMeasuredQuestXP or {},db.GuideSameLevelObservedXP or {})
    local completed,historyLoaded=completedQuestIDs()
    local observedStarts,gossipOffers,blockedStarts={},{},{}
    local priorComplete,historyWitness=observedGuideCompletions()
    local retainedCold
    if historyWitness and level==reported then
        local extent,changed=0,false
        if historyLoaded then
            for q in pairs(completed) do
                if data[q] then
                    extent=extent+1
                    changed=changed or not historyWitness.bulk[q]
                end
            end
        end
        if extent>0 and extent>=historyWitness.extent then
            historyWitness.checked=nil
            -- A fresh report of normal breadth replaces, never unions.
            -- Keep the existing set on unchanged refreshes.
            if changed or extent~=historyWitness.extent then
                local evidence={}
                for q in pairs(completed) do if data[q] then evidence[q]=true end end
                historyWitness.bulk,historyWitness.extent=evidence,extent
            end
        elseif historyWitness.extent>0 then
            -- Previously observed positive rows can bridge a partial or
            -- empty read only as exact non-repeatable planning evidence.
            -- Do not call an empty or truncated bulk read a known history.
            retainedCold=historyWitness.bulk;historyLoaded=false
            historyWitness.checked=historyWitness.checked or {}
        end
    end
    local relevantCompletion,repeatability={},{}
    local function nonrepeatable(q)
        if repeatability[q]==nil then
            repeatability[q]=safe(Q and Q.IsRepeatableQuest,q)==false
        end
        return repeatability[q]
    end
    local function done(q)
        if completed[q]~=nil then return completed[q] end
        local ledger=AT.char and AT.char.levelGuideTurnIns
        local result=ledger and ledger[q]==true or completionFlag(q)
        if priorComplete and relevantCompletion[q] then
            if result==true then
                if not held[q] and nonrepeatable(q) then priorComplete[q]=true end
            elseif priorComplete[q] and not held[q] and nonrepeatable(q) then
                -- A transient cold negative does not undo both a witnessed
                -- completion and explicit repeatability proof on this character.
                result=true
            end
        end
        if result==nil and historyLoaded then result=false end
        completed[q]=result
        return result
    end
    local function planningDone(q)
        local known=done(q)
        if known==true then return true end
        if retainedCold and retainedCold[q] and not (held[q] or gossipOffers[q])
            and q~=WATER_POUCH_REPEAT and not pixDungeonWeekly[q] then
            local current=live[q]
            -- A repeated cold-only check can reuse the API's explicit
            -- non-repeatable witness until the bulk history recovers.
            -- Every new current offer rechecks both native exemptions.
            local valid=not current and historyWitness.checked[q] or nonrepeatable(q)
            if valid and not (current and safe(Q and Q.IsQuestReplayable,q)==true) then
                historyWitness.checked[q]=true
                completed[q]=true
                return true
            end
        end
        return known
    end
    local function pin(q,p,seen,source)
        if not positive(q) or not p then return end
        if seen[q]==nil then seen[q]={} end
        seen[q][p.id]=p
        if source and seen==live then
            local byPlace=offerEvidence[q] or {}
            offerEvidence[q]=byPlace
            byPlace[p.id]=source
        end
        candidates[q]=true
    end
    local signedZoneCharts={}
    local function opposedMapGiver(q,nativeMap,v,offerPlace)
        if side~=1 and side~=2 or not positive(q) then return false end
        local x,y=field(v,"x"),field(v,"y")
        local name=field(v,"questGiverName")
        if not (positive(nativeMap) and validPoint(x,y)) then return false end
        if not validName(name) then
            -- The stock QuestPOIMapInfo never names the actor. Exclude only
            -- this marker when signed quest/location data identify exactly
            -- one opposing NPC, not a quest globally or a remote floor.
            if not (plain(v.questGiverName) and v.questGiverName==nil and offerPlace.kind=="zone"
                and offerPlace.map==nativeMap
                and field(v,"mapID")==nativeMap and field(v,"isMapIndicatorQuest")==false
                and field(v,"inProgress")==false and plain(v.childDepth) and (v.childDepth==nil or v.childDepth==0)) then
                return false
            end
            local primary=AT.LevelGuideQuestGivers and AT.LevelGuideQuestGivers[q]
            local more=AT.LevelGuideMoreOffers and AT.LevelGuideMoreOffers[q]
            if not (primary or more) then return false end
            if signedZoneCharts[nativeMap]==nil then signedZoneCharts[nativeMap]=field(mapInfo(nativeMap),"mapType")==3 end
            if not signedZoneCharts[nativeMap] then return false end
            local actor,entity,exact,ambiguous
            local function compare(rows)
                for _,r in ipairs(rows or {}) do
                    if r[1]==nativeMap and validPoint(r[2],r[3]) then
                        local distance=abs(r[2]-x)+abs(r[3]-y)
                        if distance<=.004 then
                            -- A nearby neutral, same-side, unnamed, object
                            -- or conflicting witness keeps availability
                            -- unchanged. An absent friendly record is not
                            -- affirmative evidence of an opposing marker.
                            if r[4]~=3-side or r[7]==1 or not positive(r[5]) or not validName(r[6]) or not r[6]:find("%S")
                                or (entity and (entity~=r[5] or actor~=key(r[6]))) then
                                ambiguous=true;return
                            end
                            actor,entity=key(r[6]),r[5]
                            if distance<=.0015 then exact=true end
                        end
                    end
                end
            end
            compare(primary)
            if not ambiguous then compare(more) end
            return exact==true and not ambiguous
        end
        local opposed
        -- A neutral quest mask says nothing about an exact starter NPC.
        -- Match chart, point and name; never infer faction merely because
        -- the only recorded candidate on a map happens to be hostile.
        local starters=AT.LevelGuideQuestGivers and AT.LevelGuideQuestGivers[q]
        for _,r in ipairs(starters or {}) do
            if r[1]==nativeMap and validPoint(r[2],r[3]) and positive(r[5]) and validName(r[6])
                and key(r[6])==key(name) and abs(r[2]-x)+abs(r[3]-y)<.006 then
                if r[4]==0 or r[4]==side then return false end
                if r[4]==3-side then opposed=true end
            end
        end
        return opposed==true
    end
    local function pinStarts(list,p,questLines,nativeMap,admissionOnly)
        if type(list)~="table" then return end
        local strictProof={}
        if not questLines then
            for _,v in ipairs(list) do
                local q=field(v,"questID")
                if positive(q) and strictChains[q] and field(v,"isQuestStart")==true
                    and AT.LevelGuideMapOfferOwnsChart(v,nativeMap,p.map) then
                    local proof=strictProof[q] or {}
                    strictProof[q]=proof
                    local g=chooseGiver(q,p,side)
                    local x,y=field(v,"x"),field(v,"y")
                    local actual=field(v,"startMapID")
                    local actor=field(v,"questGiverName")
                    if g and g.map==nativeMap and positive(g.entity) and not (g.displayOnly or g.startReference or g.pickup)
                        and validName(g.name) and validPoint(x,y) and abs(g.x-x)+abs(g.y-y)<=.006
                        and plain(v.startMapID) and (v.startMapID==nil or actual==nativeMap)
                        and plain(v.questGiverName) and (v.questGiverName==nil or validName(actor) and key(actor)==key(g.name)) then
                        proof.verified=true
                    else proof.conflict=true end
                end
            end
        end
        for _,v in ipairs(list) do
            local q=field(v,"questID")
            local actual=field(v,"startMapID")
            local localMap=questLines and (not positive(actual) or actual==p.map or actual==nativeMap)
                or not questLines and AT.LevelGuideMapOfferOwnsChart(v,nativeMap,p.map)
            local valid=field(v,"isQuestStart")==true and localMap
            if valid then
                if not questLines and v.mapID~=nil and (not plain(v.inProgress) or v.inProgress~=false) then valid=false end
                for _,k in ipairs({"startMapID","isHidden","inProgress","isOnQuest","isAccountCompleted"}) do
                    if not plain(v[k]) or k~="startMapID" and v[k]~=nil and v[k]~=false then valid=false;break end
                end
                if not valid and not questLines and positive(q) then blockedStarts[q]=true end
            end
            local proof=positive(q) and strictProof[q]
            -- QuestLineInfo locates a story cue, not a witnessed starter.
            -- It has no giver identity and cannot authorize or invalidate
            -- independent map POIs, visible NPC offers or carried items.
            -- Keep a readable line as a catalog area hint only; its XY is
            -- not a quest giver position. Exact prior/eligibility checks
            -- still decide whether a known starter is worth scouting.
            local strictOK=not positive(q) or not strictChains[q] or proof and proof.verified and not proof.conflict
            if questLines then
                if valid and positive(actual) then pin(q,p,known) end
            elseif valid and strictOK and not opposedMapGiver(q,nativeMap,v,p) then
                pin(q,p,live,"map_offer")
                local x,y=field(v,"x"),field(v,"y")
                local previous=positive(q) and nativeStarts[q]
                if not admissionOnly and positive(q) and positive(nativeMap)
                    and p.map==nativeMap and validPoint(x,y) then
                    -- Store only a name witnessed on this precise, live
                    -- offer chart. A conflicting or unnamed duplicate
                    -- cannot be resolved with a catalogue fallback.
                    local actor=field(v,"questGiverName")
                    local names=nativeOfferActors[q] or {}
                    nativeOfferActors[q]=names
                    local seen=names[p.id]
                    local usable=validName(actor) and actor:find("%S") and actor
                    names[p.id]=usable and (seen==nil or seen==usable) and usable or false
                    -- Preview-only pickup points are keyed to the chosen
                    -- offer chart, never to its work zone. Conflicting
                    -- duplicates invalidate the point for this census.
                    local points=fieldPoints[q] or {}
                    fieldPoints[q]=points
                    local name,entity
                    -- In this shape the point and availability are native;
                    -- the corroborated contact stays separately attributed.
                    local stockAnonymous=actor==nil and plain(v.questGiverName) and v.mapID==nativeMap and v.inProgress==false
                        and v.isMapIndicatorQuest==false and plain(v.childDepth)
                        and (v.childDepth==nil or v.childDepth==0)
                    if stockAnonymous then name,entity=AT.MatchLevelGuideMapOfferContact(q,nativeMap,x,y,side) end
                    local prior=points[p.id]
                    if prior==nil then
                        points[p.id]={map=nativeMap,x=x,y=y,catalogActor=name,catalogEntity=entity,stockAnonymous=stockAnonymous or nil}
                    elseif prior and (prior.x~=x or prior.y~=y) then points[p.id]=false
                    elseif prior then
                        prior.stockAnonymous=prior.stockAnonymous and stockAnonymous or nil
                        if prior.catalogActor~=name or prior.catalogEntity~=entity then
                            prior.catalogActor,prior.catalogEntity=nil,nil
                        end
                    end
                end
                if not admissionOnly and positive(q) and positive(nativeMap) and validPoint(x,y)
                    and (not previous or nativeMap==currentMap and previous.map~=currentMap) then
                    -- Another city may also expose this quest. A verified
                    -- current-chart starter wins, not hash iteration order.
                    local actor=field(v,"questGiverName")
                    nativeStarts[q]={map=nativeMap,x=x,y=y,name=actor,nativeActor=actor,nativeStart=true}
                end
            end
        end
    end
    local currentPOIs
    local remoteReady={}
    local function capturePOIs(map,p)
        local list=safe(Q and Q.GetQuestsOnMap,map)
        if map==currentMap then currentPOIs=list
        elseif p.kind=="zone" and type(list)=="table" then
            -- Keep only genuine ready POIs for held quests with a bundled
            -- modern endpoint reference. Do not store other maps' offer lists.
            for _,v in ipairs(list) do
                local q=field(v,"questID")
                if positive(q) and field(v,"isQuestStart")==false and field(v,"inProgress")==false
                    and validPoint(field(v,"x"),field(v,"y"))
                    and ((AT.ForeverVerifiedEndpointReferences and AT.ForeverVerifiedEndpointReferences[q])
                     or (AT.ForeverSupplementalTurnInReferences and AT.ForeverSupplementalTurnInReferences[q]))
                    and safe(Q and Q.IsOnQuest,q)==true then
                    local entry=remoteReady[q]
                    if not entry then remoteReady[q]={map=map,list={v}}
                    elseif entry.map~=map then entry.conflicting=true
                    else entry.list[#entry.list+1]=v end
                end
            end
        end
        pinStarts(list,p,false,map)
    end
    local function capturedPOIs(map) if map==currentMap then return currentPOIs end end
    local function capturedReadyPOIs(map,q)
        if map==currentMap then return currentPOIs end
        local e=remoteReady[q]
        if e and not e.conflicting and e.map==map then return e.list end
    end
    local handoffPOIs={capturedPOIs=capturedPOIs,capturedReadyPOIs=capturedReadyPOIs}
    for map,p in pairs(zones) do
        capturePOIs(map,p)
        pinStarts(safe(C_QuestLine and C_QuestLine.GetAvailableQuestLines,map),p,true,map)
    end
    for map,p in pairs(dungeonMaps) do capturePOIs(map,p) end
    -- The active outdoor microchart can have its own server offer list
    -- even when the parent zone reports none. Attribute eligibility to
    -- the verified parent, but never carry microchart XY into zone routes.
    if currentArea and currentArea.kind=="zone" and positive(rawCurrent) and rawCurrent~=currentMap
        and field(mapInfo(rawCurrent),"mapType")==5 and outdoor(rawCurrent)==currentMap then
        local micro=safe(Q and Q.GetQuestsOnMap,rawCurrent)
        handoffPOIs.microKey=AT.LevelingOfferKey(micro)
        pinStarts(micro,currentArea,false,rawCurrent,true)
    end
    -- Only query the NPC offer list while its gossip window is actually
    -- open. Never cache a conversation or suppose an old catalog entry is
    -- a server offer; availability can change after acceptance or phasing.
    local function offerEntity(unit)
        local guid=safe(UnitGUID,unit)
        if guid==nil then return nil end
        if type(guid)~="string" or #guid>128 then return false end
        local creature=tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%x]+$"))
        -- Distinguish no readable identity from a contradictory unit type.
        return positive(creature) and creature or false
    end
    local opening=newGossipOffer
    newGossipOffer=nil -- only one authoritative census per newly opened list
    local gossip = _G.GossipFrame
    if safe(gossip and gossip.IsShown,gossip)==true then
        local area=currentArea
        local npcName=safe(UnitName,"npc")
        local entity=offerEntity("npc")
        local direct=opening and opening.owner==AT.char and opening.guid==safe(UnitGUID,"player")
            and opening.chart==rawCurrent and opening.actor==npcName
        if area and validName(npcName) then
            local exactContact=not race and positive(entity) and safe(gossip.IsVisible,gossip)==true
            local offers=safe(C_GossipInfo and C_GossipInfo.GetAvailableQuests)
            for _,entry in ipairs(type(offers)=="table" and offers or {}) do
                local id=field(entry,"questID")
                local readable=positive(id) and plain(entry.isIgnored) and plain(entry.isTrivial)
                if positive(id) and (not readable or field(entry,"isIgnored")==true or field(entry,"isTrivial")==true) then
                    blockedStarts[id]=true
                end
                if readable and field(entry,"isIgnored")~=true and field(entry,"isTrivial")~=true then
                    pin(id,area,live,"gossip")
                    gossipOffers[id]={level=field(entry,"questLevel"),title=field(entry,"title"),name=npcName,entity=entity,
                        direct=direct==true,raceContact=exactContact or nil}
                end
            end
        end
    end
    -- Some NPCs expose their offers through the native quest greeting
    -- panel instead of GossipFrame. Require the actual visible panel; a
    -- hidden dialog, stale list, or similar title is not pickup evidence.
    local greeting=_G.QuestFrameGreetingPanel
    local area=currentArea
    if area and safe(greeting and greeting.IsVisible,greeting)==true and type(GetAvailableQuestInfo)=="function" then
        local npcName=safe(UnitName,"questnpc")
        local entity=offerEntity("questnpc")
        local count=safe(GetNumAvailableQuests)
        if validName(npcName) and positive(count) then
            for i=1,min(128,count) do
                local ok,trivial,_,_,_,id=pcall(GetAvailableQuestInfo,i)
                if ok and positive(id) and id==floor(id) and plain(trivial) then
                    if trivial==true or trivial==1 then
                        blockedStarts[id]=true
                    elseif trivial==false or trivial==0 then
                        pin(id,area,live,"greeting")
                        -- The client offer names the giver but does not verify a map point.
                        gossipOffers[id]=gossipOffers[id] or {title=safe(GetAvailableTitle,i),name=npcName,entity=entity}
                        if gossipOffers[id].name==npcName then
                            gossipOffers[id].direct=true
                            if not race and positive(entity) and entity==gossipOffers[id].entity then gossipOffers[id].raceContact=true end
                        end
                    end
                end
            end
        end
    end
    -- Selecting a native Gossip/Greeting offer may close its list while
    -- the exact unaccepted detail stays open. This is live NPC evidence,
    -- not an offer remembered after closing, a party share, or a position.
    local detail,accept=_G.QuestFrameDetailPanel,_G.QuestFrameAcceptButton
    local openRewardID,openRewardXP
    if area and (area.kind=="zone" or area.kind=="dungeon" and safe(IsInInstance)==true)
        and safe(detail and detail.IsVisible,detail)==true
        and safe(accept and accept.IsVisible,accept)==true
        and safe(UnitExists,"questnpc")==true and safe(UnitIsPlayer,"questnpc")==false then
        -- The stock Accept button may still be disabled during text fade.
        local id,npc=safe(GetQuestID),safe(UnitName,"questnpc")
        local entity=offerEntity("questnpc")
        -- The current native detail has its own payout query. A selected
        -- quest-log row or a zero return from a cold ID lookup is not it.
        local info=_G.QuestInfoFrame
        local reward=field(info,"rewardsFrame")
        local title=safe(GetTitleText)
        local xpFrame=field(reward,"XPFrame")
        if positive(id) and id==floor(id) and positive(entity) and validName(npc) and validName(title)
            and plausibleQuest(id,title) and field(info,"acceptButton")==accept
            and field(info,"questLog")~=true and field(info,"mapView")~=true
            and reward==_G.QuestInfoRewardsFrame and safe(field(reward,"IsVisible"),reward)==true
            and safe(Q and Q.ShouldShowQuestRewards,id)==true then
            local xp=safe(GetRewardXP)
            local shown=safe(field(xpFrame,"IsShown"),xpFrame)
            local supported=positive(xp) and xp==floor(xp) and xp<=2147483647 and shown==true
            if xp==0 and shown==false then
                -- In the stock rewards renderer, no XP child plus another
                -- genuinely rendered reward corroborates the exact zero.
                -- Hidden/empty panels still mean the reward is unknown.
                local elements=field(reward,"activeRewardElements")
                if type(elements)=="table" then
                    for i=1,min(32,#elements) do
                        local element=field(elements,i)
                        if element~=xpFrame and safe(field(element,"IsVisible"),element)==true then supported=true;break end
                    end
                end
            end
            if supported and id==safe(GetQuestID) and title==safe(GetTitleText) and offerEntity("questnpc")==entity and safe(UnitName,"questnpc")==npc
                and rawCurrent==safe(M and M.GetBestMapForUnit,"player") and pickupOwner==AT.char
                and type(pickupGUID)=="string" and pickupGUID:match("^Player%-%d+%-%x+$") and pickupGUID==safe(UnitGUID,"player")
                and faction==safe(UnitFactionGroup,"player") and level==safe(UnitLevel,"player") then
                openRewardID,openRewardXP=id,xp
            end
        end
        -- A dungeon detail needs a confirmed creature. Item or shared details
        -- must not borrow instance membership from the open map.
        if positive(id) and id==floor(id) and validName(npc) and not gossipOffers[id]
            and (area.kind=="zone" or positive(entity)) then
            pin(id,area,live,"detail")
            gossipOffers[id]={title=safe(GetTitleText),name=npc,entity=entity,detail=true,direct=true,
                raceContact=not race and positive(entity) or nil}
        end
    end
    for map,starts in pairs(AT.ObservedQuestStarts or {}) do
        local root=outdoor(map) or (zones[map] and map)
        local p=zones[root] or dungeonMaps[map]
        for _,r in ipairs(starts) do
            if (r[4]==0 or r[4]==side) and positive(r[1]) then
                pin(r[1],p,known)
                if validPoint(r[2],r[3]) then
                    local previous=observedStarts[r[1]]
                    if previous==nil then observedStarts[r[1]]={map=map,x=r[2],y=r[3]}
                    elseif previous and (previous.map~=map or abs(previous.x-r[2])+abs(previous.y-r[3])>.02) then
                        observedStarts[r[1]]=false
                    end
                end
            end
        end
    end
    local rows=safe(AT.GetLevelGuideQuestLog)
    if type(rows)=="table" then
        for q,r in pairs(rows) do
            if not r.partyOnly and safe(Q and Q.IsOnQuest,q)~=false then
                held[q]=r;candidates[q]=true
                if r.complete==true then ready[q]=true end
            end
        end
    end
    local maxEntries=safe(Q and Q.GetNumQuestLogEntries)
    if not number(maxEntries) then maxEntries=safe(_G.GetNumQuestLogEntries) end
    local accepted=characterAcceptances()
    local hiddenQuestIDs={}
    local listedQuestIDs,listedQuestCount,nativeHeld={},0,{}
    if positive(maxEntries) then
        for i=1,min(512,maxEntries) do
            local v=safe(Q and Q.GetInfo,i);local q=field(v,"questID")
            -- Hidden quests can contribute to the native occupied count. Do
            -- not reserve the same ID again merely because it is not shown.
            if positive(q) and q==floor(q) and plain(v.isHeader)
                and field(v,"isHeader")~=true and not listedQuestIDs[q] then
                listedQuestIDs[q],listedQuestCount=true,listedQuestCount+1
            end
            if positive(q) and field(v,"isHeader")~=true and field(v,"isHidden")==true then
                hiddenQuestIDs[q]=true
            end
            if positive(q) and field(v,"isHidden")~=true and field(v,"isHeader")~=true then
                local title,questLevel=field(v,"title"),knownLevel(field(v,"level"))
                local prior=held[q]
                held[q]=prior or {title=title,level=questLevel}
                if prior and (questLevel or validName(title)) and plain(v.isHeader) and plain(v.isHidden) then
                    -- Refresh exact readable native metadata without mutating
                    -- the shared HUD snapshot or discarding its route fields.
                    nativeHeld[q]={title=title,level=questLevel}
                end
                candidates[q]=true
                local logState=field(v,"isComplete")
                if logState==true or logState==1 then ready[q]=true
                elseif logState==false or logState==0 then
                    -- Native state for this exact quest supersedes the older HUD snapshot.
                    -- Leave unknowns untouched; dialog and live API positives still apply.
                    ready[q]=nil
                end
            end
        end
    end
    if retainedCold then
        -- Fresh native held rows or direct offers are stronger than cached
        -- planning history. A name-only map POI does not erase the cache.
        for q in pairs(nativeHeld) do retainedCold[q]=nil end
        for q,s in pairs(gossipOffers) do if s.direct then retainedCold[q]=nil end end
    end
    if priorComplete then
        -- Only live offers and their documented prerequisite checks need
        -- this session witness. Do not probe cold metadata for the catalog.
        for q in pairs(live) do
            relevantCompletion[q]=true
            for _,r in ipairs(strictChains[q] or {}) do relevantCompletion[r]=true end
            for _,r in ipairs(documentedChains[q] or {}) do relevantCompletion[r]=true end
        end
        for q in pairs(relevantCompletion) do
            if held[q] then priorComplete[q]=nil
            elseif completed[q]==true and nonrepeatable(q) then priorComplete[q]=true
            elseif gossipOffers[q] and priorComplete[q] and (gossipOffers[q].direct or not nonrepeatable(q)) then
                -- A fresh direct or repeatable offer may supersede older
                -- evidence, never a positive completion in this census.
                priorComplete[q]=nil
            end
        end
    end
    local spec=woolByFaction[side]
    local function nativeReady(q)
        local state=safe(Q and Q.ReadyForTurnIn,q)
        return state==true or state==1
    end
    local function guidePhaseReady(q)
        local state=safe(Q and Q.ReadyForTurnIn,q)
        if state==true or state==1 then return true end
        local legacy=ready[q] or safe(AT.IsQuestReadyForTurnIn,q)==true
        -- Only an explicit native negative plus coherent, incomplete live
        -- progress outweighs a stale ready bit. Unknown stays compatible.
        if legacy and (state==false or state==0) and (coherentIncompleteObjective(q,true)
            or (AT.HasExactIncompleteGuideCollection and AT.HasExactIncompleteGuideCollection(q))) then
            return false,true
        end
        return legacy
    end
    local function woolReady(q)
        if ready[q] or safe(AT.IsQuestReadyForTurnIn,q)==true then return true end
        return nativeReady(q)
    end
    local function activePayment(pair)
        if not pair or not zones[pair.map] then return end
        local first=held[pair[1]]~=nil and done(pair[1])~=true
        local second=held[pair[2]]~=nil and done(pair[2])~=true
        -- Spending the first stack can leave one visible companion quest
        -- with a briefly stale Ready flag. Keep its exact material gate.
        if first and second or first and woolReady(pair[1]) or second and woolReady(pair[2]) then return pair end
    end
    local silkSpec=side==1 and silkPairSpec or nil
    local woolPair,silkPair=activePayment(spec),activePayment(silkSpec)
    local woolTier=woolPair and woolPaymentTier() or nil
    local silkTier=silkPair and woolPaymentTier(4306) or nil
    if woolPair then zones[woolPair.map].woolPair,zones[woolPair.map].woolTier=woolPair,woolTier end
    if silkPair then zones[silkPair.map].silkPair,zones[silkPair.map].silkTier=silkPair,silkTier end
    local pending,retired={},{}
    local pendingLogSlots,chargedHeld=0,{}
    local function livePartialObjective(q)
        if not currentArea or currentArea.kind~="zone" or not positive(currentMap)
            or safe(Q and Q.IsFailed,q)==true then return end
        local chart=safe(Q and Q.GetQuestUiMapID,q,false)
        if outdoor(chart)~=currentMap then return end
        local objectives=safe(Q and Q.GetQuestObjectives,q)
        if type(objectives)~="table" then return end
        for i=1,min(40,#objectives) do
            local o=objectives[i]
            local objectiveID=field(o,"objectiveID") or field(o,"criteriaID") or field(o,"id")
            local done,goal=field(o,"numFulfilled"),field(o,"numRequired")
            if field(o,"finished")==false and positive(done) and positive(goal)
                and done==floor(done) and goal==floor(goal) and done<goal
                and (positive(objectiveID) or heldItemProgressIdentity(q,o)) then return chart end
        end
    end
    for q,phase in pairs(accepted) do
        -- An acceptance event by itself is not an occupied slot. A new
        -- positively held ID, not in the native quest rows yet, is distinct
        -- from all those rows. Its readiness is independent of capacity.
        local nativeHeld=phase~=false and (not listedQuestIDs[q] or not held[q])
            and safe(Q and Q.IsOnQuest,q)==true
            and safe(Q and Q.IsQuestDisabledForSession,q)~=true
        if nativeHeld and not listedQuestIDs[q] then
            pendingLogSlots=pendingLogSlots+1
            chargedHeld[q]=true
            pending[q]=true
            if phase~="native_ready" then accepted[q]="native_held" end
        end
        if phase==false then
            -- An explicit removal beats lagging individual getters or the
            -- not-yet-withdrawn row. A real withdrawal (or reacceptance)
            -- retires this narrow acceptance-race guard.
            if not held[q] and safe(Q and Q.IsOnQuest,q)==false then accepted[q]=nil
            else
                retired[q]=true
                held[q],ready[q],blockedStarts[q]=nil,nil,true
            end
        elseif held[q] then
            -- A cached QuestHUD row may arrive before the native allocator.
            -- Keep only its actual unlisted occupancy in that interval.
            if not nativeHeld then accepted[q]=nil end
        else
            pending[q]=true
            -- The acceptance event identifies candidates, not their phase.
            -- Require two current native positives for this same exact ID.
            if data[q] and nativeHeld then
                local state=safe(Q and Q.ReadyForTurnIn,q)
                if state==true or state==1 then
                    held[q],ready[q],candidates[q]={},true,true
                    accepted[q]="native_ready"
                elseif (state==false or state==0) and not listedQuestIDs[q] then
                    -- Accepted event + live hold alone reserve a slot. Only
                    -- exact partial credit on this outdoor chart adds work.
                    local chart=livePartialObjective(q)
                    if chart then
                        held[q],candidates[q]={destination=chart},true
                        accepted[q]="native_partial"
                    end
                end
            end
        end
    end
    for q in pairs(data) do candidates[q]=true end
    -- This verified bag starter can be live before its quest catalog row.
    -- Add no static offer, place, reward or hand-in from that absence.
    if carriedStarts[97267]==275985 then candidates[97267]=true end
    local function blocked(q)
        return safe(Q and Q.IsQuestDisabledForSession,q)==true
    end
    -- When the catalog has no assignable zone, an independently recorded start can place
    -- the quest in the browser. Never infer dungeon membership from a loot location.
    local function recordedStartZone(q,heldHere)
        local best,ambiguous,named
        local function record(map,x,y)
            if not positive(map) or not validPoint(x,y) then return end
            local z=zones[outdoor(map) or map]
            if not z then return end
            if best and best~=z then ambiguous=true else best=z end
        end
        local function offers(rows,sideField,xField,yField)
            for _,r in ipairs(rows or {}) do
                if r[sideField]==0 or r[sideField]==side then
                    if positive(r[1]) and validPoint(r[xField],r[yField]) then
                        named=true;record(r[1],r[xField],r[yField])
                    end
                end
            end
        end
        offers(AT.LevelGuideQuestGivers and AT.LevelGuideQuestGivers[q],4,2,3)
        offers(AT.LevelGuideMoreOffers and AT.LevelGuideMoreOffers[q],4,2,3)
        if not named then
            local leads=AT.LevelGuideHistoricalStartLeads
            offers(leads and leads[q],4,2,3)
        end
        if not named and heldHere and safe(Q and Q.IsOnQuest,q)==true then
            -- These offers have an exact map/giver, but the cached quest can
            -- omit eligibility details such as class. Resolve its location
            -- when held, not as a new unconfirmed catalog recommendation.
            local starts=AT.NQTDB and AT.NQTDB.Starts
            offers(starts and starts[q],4,2,3)
        end
        if not named then
            local item=AT.LevelGuideItemStarts and AT.LevelGuideItemStarts[q]
            for _,r in ipairs(item and item[2] or {}) do record(r[1],r[2],r[3]) end
        end
        if not ambiguous then return best end
    end
    local tags=Enum and Enum.QuestTag
    local function excludedTag(id)
        if not positive(id) then return false end
        return id==62 or id==41 or id==83 or id==84 or id==85 or id==88 or id==89
            or tags and (id==tags.Raid or id==tags.Raid10 or id==tags.Raid25 or id==tags.PvP)
    end
    local dungeonCensus={}
    for q in pairs(hiddenQuestIDs) do candidates[q]=nil end
    for q in pairs(candidates) do
        local d,h=data[q],held[q]
        if d and not h and not retired[q] and not hiddenQuestIDs[q] and level==reported
            and pickupOwner==AT.char and validName(pickupGUID)
            and (dungeonAreas[d[3]] or safe(AT.ForeverDungeonForQuest,q)) then
            local owns,finished,native=safe(AT.GetDungeonGuideNativeLogEvidence,q,true)
            if owns=="hidden" then
                hiddenQuestIDs[q],blockedStarts[q]=true,true
            elseif owns==true and not blocked(q) then
                -- A native positive is enough to show this exact dungeon
                -- quest as held, not enough to invent its route or contact.
                h={title=field(native,"title"),level=knownLevel(field(native,"level"))}
                held[q]=h
                if finished==true then ready[q]=true end
                if native and not listedQuestIDs[q] then
                    listedQuestIDs[q],listedQuestCount=true,listedQuestCount+1
                    if chargedHeld[q] then pendingLogSlots=pendingLogSlots-1;chargedHeld[q]=nil end
                elseif not listedQuestIDs[q] and not chargedHeld[q] then
                    pendingLogSlots,chargedHeld[q]=pendingLogSlots+1,true
                end
            end
        end
        if not d and h and safe(Q and Q.IsOnQuest,q)==true then
            local native=AT.NQTDB and AT.NQTDB.NativeQuestDetails
            d=native and native[q]
        end
        local liveStart=live[q]
        local unlistedBag=not d and not h and q==97267 and carriedStarts[q]==275985
            and currentArea and currentArea.kind=="zone" and safe(IsInInstance)==false
        local carried=positive(carriedStarts[q]) and (d or unlistedBag) and currentArea
            and (not liveStart or not liveStart[currentArea.id]) and carriedStarts[q] or nil
        -- An accepted event is stronger than cached POIs and dialogue
        -- lists until the matching held row is readable. A direct positive
        -- native held answer also beats a stale map offer.
        if accepted[q] or not h and liveStart and safe(Q and Q.IsOnQuest,q)==true then blockedStarts[q]=true end
        local gossipOffer=not (h or blockedStarts[q]) and gossipOffers[q]
        -- Zero or otherwise invalid live levels can appear while quest
        -- data is loading. Keep the best valid difficulty for gray/XP checks.
        local nativeRow=nativeHeld[q]
        local qLevel=nativeRow and nativeRow.level or knownLevel(h and h.level) or knownLevel(gossipOffer and gossipOffer.level)
        if not qLevel and (h or liveStart or unlistedBag) then
            qLevel=knownLevel(safe(Q and Q.GetQuestDifficultyLevel,q))
        end
        qLevel=qLevel or knownLevel(d and d[2])
        local minLevel=d and d[1] or 0
        if q==97290 and side==2 then minLevel=15 end
        local area=d and d[3]
        local p,tag
        if d then tag=d[4] end
        local outdoors=safe(AT.IsForeverOutdoorQuest,q)==true
        -- Mount Hyjal's quest area 616 is not its Forever UI chart.
        -- Match the exact held faction variant and live chart, not an inferred offer or pin.
        if h and area==616 and (q==92609 and side==2 or q==95027 and side==1)
            and safe(IsInInstance)==false and safe(Q and Q.IsOnQuest,q)==true
            and safe(Q and Q.GetQuestUiMapID,q,false)==2482 and outdoor(2482)==2482
            and zones[2482] then p,outdoors=zones[2482],true end
        if h and area==0 and q>=2848 and q<=2852 and zones[1444]
            and AT.GetHeldWildLeatherMap and AT.GetHeldWildLeatherMap(q)==1444 then
            p,outdoors=zones[1444],true
        end
        if h and area==0 and q>=5141 and q<=5148 and AT.GetHeldLeatherSpecializationMap then
            local map=AT.GetHeldLeatherSpecializationMap(q)
            if map and zones[map] then p,outdoors=zones[map],true end
        end
        if h and d and d[3]==16941 and AT.GetLevelGuideCraftWritMap then
            local map=AT.GetLevelGuideCraftWritMap(q)
            if positive(map) then p,outdoors=zones[map],true end
        end
        if h and AT.GetLevelGuideWritHotfixContext then
            local map=AT.GetLevelGuideWritHotfixContext(q,field(h,"title"))
            if positive(map) then p,outdoors=zones[map],true end
        end
        if h then
            local map=AT.GetLevelGuideClueHandoff(q)
            if map then p,outdoors=zones[map],true end
        end
        -- Alcaz is the pickup category. A held quest with a live Westfall
        -- destination belongs to the outdoor adventure, never a cold offer.
        if h and q==96337 and AT.GetLevelGuideConneryMap() then
            p,outdoors=zones[1436],true
        end
        if h and (q==96376 or q==96377 or q==96379) then
            local map=AT.GetLevelGuideStateSecretsContact(q)
            if map then p,outdoors=zones[map],true end
        end
        -- Completed reports leave Alcaz for the faction-specific contact.
        -- Keep the dungeon pickup category and never move the indoor Folkar leg.
        if h and (q==95283 or q==95284 or q==95285) and nativeReady(q) then
            local chart=AT.GetLevelGuideAlcazBriefing(q)
            if chart then p,outdoors=zones[chart],true end
        end
        if h and (q==95263 or q==95483) and nativeReady(q) then
            local chart=AT.GetLevelGuideAlcazReport(q)
            if chart then p,outdoors=zones[chart],true end
        end
        if h and (q==96381 or q==96332 or q==96334 or q==96772) and nativeReady(q) then
            local chart=AT.GetLevelGuideAlcazRewards(q)
            if chart then p,outdoors=zones[chart],true end
        end
        if h then
            local destination=AT.GetHeldKravelDelivery(q)
            if destination and zones[destination] then p,outdoors=zones[destination],true end
        end
        if h and q==1205 and AT.GetHeldDeadmireMap(q)==1456 then p,outdoors=zones[1456],true end
        if h and (q==1100 or q==1101 or q==1102 or q==1142) then
            local handoff=AT.GetHeldRFKChainExteriorMap(q)
            if handoff and zones[handoff] then p,outdoors=zones[handoff],true end
        end
        if h and (q==1139 or q==1956 or q==2204) then
            local handoff=AT.GetHeldUldamanItemExteriorMap(q)
            if handoff and currentMap==handoff and zones[handoff] then p,outdoors=zones[handoff],true end
        end
        -- The same-title Swarm follow-up is a report, not the
        -- Thousand Needles collection or its Crossroads hand-in.
        if h and q==1184 and AT.GetHeldSwarmReportMap(q)==1454 and zones[1454] then
            p,outdoors=zones[1454],true
        end
        -- A held, exact native conversation can be outdoors even when
        -- the chain belongs to a dungeon. The live chart has to agree.
        if not p and h and area==0 and (q==79940 or q==79970 or q==81764 or q==81765 or q==91209) then
            local heldMap=AT.GetHeldDiscoveryGuideMap(q)
            if heldMap and zones[heldMap] then p,outdoors=zones[heldMap],true end
        end
        -- These exact ready dungeon quests turn in outside the instance.
        -- Never move an unfinished objective.
        if h and q==704 and AT.GetHeldAgmondExteriorPhase()==1418 and zones[1418] then
            p,outdoors=zones[1418],true
        end
        if h and (q==704 or q==4123 or q==4132 or q==4134 or q==4136 or q==7201 or q==5214
            or q==7064 or q==7065 or q==7066 or q==7067 or q==7068 or q==7070 or q==1199 or q==1200 or q==6561 or q==6563 or q==6564 or q==6565 or q==6921 or q==3341 or q==96773 or q==97196 or q==6626 or q==3636 or q==6521 or q==2198 or q==2199 or q==2283 or q==2318 or q==2338 or q==2340 or q==2341) then
            local handoffMap=AT.GetHeldDungeonExteriorHandoff(q)
            if handoffMap and zones[handoffMap] then p,outdoors=zones[handoffMap],true end
        end
        -- Verified ready hand-ins leave their earlier hunt/dungeon; pending
        -- blood remains Upper Blackrock Spire for either faction.
        if h and (q==6502 and side==1 or (q==6601 or q==6602) and side==2) then
            local handoffMap=AT.GetHeldOnyxiaAttunementHandoff(q,safe(Q and Q.GetQuestObjectives,q))
            if handoffMap and zones[handoffMap] then p,outdoors=zones[handoffMap],true end
        end
        if h and q==79946 and side==1 and tag==81 then
            local _,phase=AT.GetHeldAeonasBriefingAction(safe(Q and Q.GetQuestObjectives,q))
            if phase=="briefing" then p,outdoors=zones[1453],true end
        end
        local missiveLead=q==81766 and level==reported and not h and not liveStart and not carried
            and not blockedStarts[q] and AT.IsLevelGuideBloodyMissiveRecovery()
        if missiveLead then p,outdoors=zones[1445],true end
        local dungeon=not outdoors and safe(AT.ForeverDungeonForQuest,q)
        if validName(dungeon) then p=dungeons[dungeonKey(dungeon)] end
        local courier=outdoorCourierHandIns[q]
        -- The held SI:7 report belongs to the Stormwind recipient only once
        -- ready. Its native catalog's Hyjal area is the previous briefing.
        if h and q==96529 and side==1 and safe(Q and Q.IsFailed,q)~=true and guidePhaseReady(q) then
            p,outdoors=zones[1453],true
        end
        if h and courier and q==dialogQuest and side==2 and currentMap==courier[1]
            and dialogActor==courier[2] and safe(IsInInstance)==false then
            p,outdoors=zones[currentMap],true
        end
        -- A held Paladin Kor Gem quest spans the BFD approach and a Darkshore
        -- handoff. The native record has no stable area; surface a walkthrough,
        -- not a new pickup, mandatory instance claim, or guessed phase map.
        if h and q==1442 and side==1 and class==2 then p=dungeons[dungeonKey("Blackfathom Deeps")] end
        -- Both faction quests name Moonglade, despite a zero static area
        -- and incomplete starter evidence. Never infer a new pickup here.
        if not p and h and area==0 and class==11 and (q==94913 and side==2 or q==94914 and side==1) then
            p,outdoors=zones[1450],true
        end
        local training=heldTrainingZones[q]
        if not p and h and area==0 and training and class==(training[3] or 11)
            and (not training[4] or training[4]==race)
            and (training[2]~=0 and training[2]==side or training[2]==0
                and ((training[3]==1 or training[3]==9) and (side==1 or side==2)
                    or training[3]==3 and (race==95 or race==96 or race==33 or race==34))) then
            p,outdoors=zones[ready[q] and training[5] or training[1]],true
        end
        -- Native Triage records have area 0. The exact faction-specific
        -- doctor endpoints identify the zone for held training quests only.
        if not p and h and area==0 and (q==6622 and side==2 or q==6624 and side==1) then
            p,outdoors=zones[q==6622 and 1417 or 1445],true
        end
        local garments=heldPriestGarments[q]
        if not p and h and area==0 and class==5 and garments and side==garments[2] then
            p,outdoors=zones[garments[1]],true
        end
        -- These two Warrior quests have no catalog area, but the native
        -- objective text places both outdoors in Blasted Lands. Only place
        -- a held entry; this does not promote it to a pickup or add a pin.
        local armorMaps=heldWarriorArmorMaps[q]
        if h and area==0 and class==1 and armorMaps then
            p,outdoors=zones[armorMaps[ready[q] and 2 or 1]],true
        end
        local shamanMaps=heldShamanElementalMaps[q]
        if h and area==0 and class==7 and shamanMaps then
            p,outdoors=zones[shamanMaps[ready[q] and 2 or 1]],true
        end
        if h and area==0 and class==1 and (q==8423 or q==8424) then
            p,outdoors=zones[1419],true
        end
        -- The native dungeon tag on Grark's escort is not its setting.
        -- Only place the two verified held outdoor phases. The escort
        -- crosses Blackrock Mountain, but no interior floor is implied.
        local grarkHeld=h and outdoors and side==2 and (q==4121 or q==4122)
        if grarkHeld then
            local escortChart=q==4121 and currentArea and currentArea.kind=="zone"
                and (currentMap==1428 or currentMap==1427) and currentMap or 1428
            if q==4121 and safe(Q and Q.IsFailed,q)~=true and guidePhaseReady(q) then escortChart=1418 end
            p=zones[escortChart]
        end
        if not p and positive(area) then
            p=not outdoors and dungeonAreas[area]
            if not p and categories[area]==nil then
                local n=areaLabels[area]
                if n==nil then n=safe(M and M.GetAreaInfo,area);areaLabels[area]=n or false end
                local zoneID=validName(n) and areaNames[key(n)]
                categories[area]=zones[zoneID] or false
            end
        end
        -- A catalog area is not proof of outdoor eligibility. A held or
        -- offered quest may have a current raid/PvP tag absent from the cache.
        local raidOrPvP=excludedTag(tag)
        local liveTag=not raidOrPvP and (h or liveStart or unlistedBag) and field(safe(Q and Q.GetQuestTagInfo,q),"tagID")
        raidOrPvP=raidOrPvP or excludedTag(liveTag)
        -- This tagged quest has four native NPC-kill objectives in the Hinterlands.
        -- A readable held Horde entry may receive help; do not propose it as a pickup.
        -- These exact raid-tagged Onyxia prerequisites happen in the city,
        -- not in a raid instance. Show only already held, visible work.
        local stormwindAttunement=(q==6402 or q==6403 or q==99435) and h and side==1
            and area==1519 and tag==62 and currentMap==1453
            and safe(IsInInstance)==false and safe(Q and Q.IsOnQuest,q)==true
        if stormwindAttunement then
            -- The general path skips live tags when the database already
            -- says Raid. For this exact exception, check for contradiction.
            local witness=safe(Q and Q.GetQuestTagInfo,q)
            local witnessTag=field(witness,"tagID")
            stormwindAttunement=not positive(witnessTag) or witnessTag==62
            if stormwindAttunement then p,outdoors=zones[1453],true end
        end
        -- The four skull hunts are raid-tagged outdoor prerequisites,
        -- not open raid suggestions. Admit only the exact live held phase.
        local skullMap
        if h and side==2 and tag==62 and q>=6582 and q<=6585 then
            skullMap=AT.GetHeldOnyxiaSkullPhase(q,safe(Q and Q.GetQuestObjectives,q))
            if skullMap and zones[skullMap] then p,outdoors=zones[skullMap],true end
        end
        -- The tagged Wildhammer feather and item-use steps are valid
        -- outdoor Journey work only when already held and verified.
        -- Never propose them as new pickups or exempt other tagged quests.
        local wildhammer=(q==7842 or q==7843) and h and side==2 and area==47 and tag==41
            and AT.GetHeldWildhammerMessagePhase(q)
        if wildhammer and zones[1425] then p,outdoors=zones[1425],true end
        if not raidOrPvP or stormwindAttunement or skullMap or wildhammer or q==7841 and h and side==2 and area==47 then
            if not p and not outdoors and h then
                local map=field(h,"targetMap") or safe(Q and Q.GetQuestUiMapID,q,false)
                p=positive(map) and dungeonMaps[map] or nil
                local name=field(h,"dungeon")
                -- A known dungeon name alone can still be a stale header.
                if not p and (liveTag==81 or tags and positive(liveTag) and liveTag==tags.Dungeon)
                    and validName(name) then p=dungeons[dungeonKey(name)] end
            end
            if not p and not outdoors and liveStart then
                -- A native quest-start POI on the named dungeon's own map is
                -- evidence. A quest-log header or loot map is not.
                local exact
                for _,location in pairs(liveStart) do
                    if location.kind=="dungeon" then
                        if exact and exact~=location then exact=false;break end
                        exact=location
                    end
                end
                p=exact or nil
            end
            local function choose(locations)
                if locations then
                    if area and categories[area] and locations[categories[area].id] then return categories[area] end
                    local first
                    for _,loc in pairs(locations) do
                        -- Pickup location or a generic log heading is not dungeon membership.
                        if loc.kind=="zone" and (not first or loc.id<first.id) then first=loc end
                    end
                    return first
                end
            end
            p=p or choose(liveStart) or unlistedBag and currentArea or area and categories[area] or choose(known[q]) or h and zones[h.destination]
                or recordedStartZone(q,h~=nil)
            -- The held orders have no static area; localize the handoff
            -- only once the precise item, conversation and map agree.
            if not p and h and q==79945 and area==0
                and AT.GetHeldKatherineOrdersAction(safe(Q and Q.GetQuestObjectives,q)) then
                p,outdoors=zones[1453],true
            end
            -- Held Cuergo treasure can be localized by its exact native objective.
            -- With no confirmed waypoint, this is a zone label only, never a route or offer.
            if not p and h and q==2882 and area==0 then p,outdoors=zones[1446],true end
            -- 16560 is Dalaran's catalog area, not the Alterac browse
            -- chart. Keep this exact held return visible without using
            -- the area alias to advertise an offer or invent a waypoint.
            if not p and h and q==96812 and area==16560 and side==1 then
                p,outdoors=zones[1416],true
            end
            -- Feathermoon Stronghold is an AreaTable entry on some
            -- catalog rows. Restore this exact held, ready hand-in on
            -- the native Feralas chart without inventing a new offer.
            if not p and h and (q==3788 or q==3791) and area==1116 and side==1
                and safe(Q and Q.IsOnQuest,q)==true and nativeReady(q)
                and safe(Q and Q.GetQuestUiMapID,q,false)==1444 then
                p,outdoors=zones[1444],true
            end
            -- Timbermaw Hold's quest area ID is not an outdoor chart.
            -- The exact native-ready Sacred Cloth hand-in belongs to
            -- Meilosh in Felwood. Do not infer a new offer or position.
            if not p and h and q==6032 and area==1216 and nativeReady(q)
                and safe(Q and Q.IsOnQuest,q)==true then p,outdoors=zones[1448],true end
            -- This quest's Riverglades AreaTable category is not a UI
            -- chart. Require the held native chart plus the independent
            -- Riverglades record; never advertise a new availability.
            if not p and h and (q==94829 or q==94927) and area==16591 and side==1
                and currentMap==2548 and safe(IsInInstance)==false
                and safe(Q and Q.IsOnQuest,q)==true and safe(Q and Q.GetQuestUiMapID,q,false)==2548 then
                p,outdoors=zones[2548],true
            end
            -- Native held Exorcising Terrordale lacks a zone ID. Its
            -- objective names Eastern Plaguelands; the hand-in is in Tirisfal.
            if not p and h and q==97176 and side==2 and area==0 then p,outdoors=zones[1423],true end
            if p and (outdoors or p.kind=="dungeon" or tag~=81 and liveTag~=81) and (positive(qLevel) or h or liveStart) then
                if not p.rangeKnown and positive(qLevel) then
                    p.lo=min(p.lo or qLevel,qLevel);p.hi=max(p.hi or qLevel,qLevel)
                end
                local isDone=done(q)
                local raceOkay=not d or AT.QuestCatalogRaceAllows(d[5],race)
                local classMask=AT.GetLevelingGuideClassMask(q,d)
                local classOkay=not classMask or class and maskHas(classMask,class)
                -- Exact catalog restrictions remain positive exclusions.
                -- The absence of a restriction is not proof of an offer.
                local factionOkay=not d or AT.QuestCatalogRaceAllows(d[5],nil,side)
                local factionRule=bundledFaction[q] or dungeonFaction[q]
                if factionRule and factionRule~="Both" and factionRule~=faction and side>0 then factionOkay=false end
                local campaign=AT.GetLevelGuideCampaignRule(q,d)
                if campaign and campaign[6]>0 and side~=campaign[6] then factionOkay=false end
                local repID,repSide,repClan
                if not h and p.kind=="zone" and p.map==1443 then
                    repID,repSide,repClan=AT.LevelGuideCentaurRequirement(q,d)
                end
                if repID and side~=repSide and not h then factionOkay=false end
                local eligible=not blocked(q)
                -- Static cache rows can include explicitly marked internal
                -- quests. Only a real held quest or live starting POI wins.
                local plausible=plausibleQuest(q,d and d[9])
                local repeatHeld=isDone==true and h~=nil and AT.IsLevelGuideActiveRepeat(q)
                if p.kind=="dungeon" and (h or classOkay and (liveStart or plausible)) then
                    local function record(dungeonPlace)
                        local census=dungeonCensus[dungeonPlace]
                        if not census then census={total=0,held=0};dungeonCensus[dungeonPlace]=census end
                        census.total=census.total+1
                        if h and (isDone~=true or repeatHeld) then census.held=census.held+1 end
                    end
                    record(p)
                    for _,name in ipairs(safe(AT.ForeverDungeonsForQuest,q) or {}) do
                        local also=dungeons[dungeonKey(name)]
                        if also and also~=p then record(also) end
                    end
                end
                local canConsider=factionOkay and raceOkay and eligible and level>=minLevel
                if canConsider and not h and classMask and not class and isDone~=true and (liveStart or plausible) then
                    awaitingClass=level==reported or awaitingClass
                end
                canConsider=canConsider and classOkay
                if canConsider and not h and isDone~=true and side>0 and p.kind=="zone"
                    and (liveStart or plausible) then
                    local skill=AT.GetLevelGuideCampingSkill(q,d)
                    if skill then
                        if campingSkills[skill]==nil then
                            campingSkills[skill]=level==reported and AT.ReadLevelGuideCampingSkill(skill) or false
                        end
                        local actual=not campingSkills[skill] and currentArea and currentArea.id==p.id
                            and pickupOwner==AT.char and type(pickupGUID)=="string" and pickupGUID:match("^Player%-%d+%-%x+$")
                            and pickupGUID==safe(UnitGUID,"player") and faction==safe(UnitFactionGroup,"player")
                            and rawCurrent==safe(M and M.GetBestMapForUnit,"player")
                            and AT.IsExactLevelGuideCampingOffer(q,gossipOffer,currentMap,side)
                        canConsider=campingSkills[skill] or actual==true
                    end
                end
                if campaign and campaign[10] and canConsider and not h and isDone~=true and p.kind=="zone" then
                    leather=leather or {tier=level==reported and AT.ReadLevelGuideLeatherTier() or false}
                    if campaign[11] and not leather.checked and (leather.tier==false or leather.tier==225) then
                        leather.specialty=level==reported and AT.ReadLevelGuideLeatherSpecialization() or false
                        leather.checked=true
                    end
                    if (leather.tier~=false and leather.tier<campaign[10])
                        or (campaign[11] and leather.checked and leather.specialty~=false and leather.specialty~=0) then
                        -- Existing specialty, actual below-level skill, and
                        -- no profession XP offer by inference. Do not send a
                        -- learner to a rival trainer on the strength of a POI.
                        canConsider=false
                    elseif leather.tier==false or campaign[11] and leather.specialty~=0 then
                        -- Unreadable skill during data load is not an offer.
                        -- The exact opened, compatible native quest panel
                        -- can still show a real pickup without a guessed rank.
                        canConsider=not not (currentArea and currentArea.id==p.id and pickupOwner==AT.char
                            and type(pickupGUID)=="string" and pickupGUID:match("^Player%-%d+%-%x+$")
                            and pickupGUID==safe(UnitGUID,"player") and faction==safe(UnitFactionGroup,"player")
                            and rawCurrent==safe(M and M.GetBestMapForUnit,"player")
                            and AT.IsLevelGuideCampaignOffer(campaign,gossipOffer,currentMap))
                    end
                end
                if canConsider and not h and not race and p.kind=="zone" and d then
                    local mask=d[5]
                    -- Broad faction masks are already checked above. A
                    -- race-specific start cannot borrow a missing race ID
                    -- from a catalog giver, a background chart or a POI.
                    local specific=type(mask)=="string" and mask~="ffffffffffffffff"
                        and mask~="55155555b1354c4d" and mask~="aa2aaaaa4e0ab3b2" and mask:find("[^0]")
                    if specific and (liveStart or plausible) then
                        awaitingRace=level==reported or awaitingRace
                        local exactLocal=gossipOffer and gossipOffer.raceContact and currentArea and currentArea.kind=="zone"
                            and type(pickupGUID)=="string" and pickupGUID:match("^Player%-%d+%-%x+$")
                            and pickupOwner==AT.char and pickupGUID==safe(UnitGUID,"player")
                            and faction==safe(UnitFactionGroup,"player") and currentMap==p.map and safe(IsInInstance)==false
                            and rawCurrent==safe(M and M.GetBestMapForUnit,"player")
                            and not AT.LevelGuideRaceMaskConflicts(mask,side)
                        canConsider=not not exactLocal
                    end
                end
                -- Restrict extra history reads to exact candidate outdoor
                -- starts at this character's range, and their precursors.
                local projection=retainedCold and p.kind=="zone" and not h and canConsider and plausible
                    and positive(qLevel) and qLevel>=level-greenRange
                    and (liveStart or field(AT.LevelGuideQuestGivers,q) or field(AT.LevelGuideMoreOffers,q) or field(db.Starts,q))
                if projection and retainedCold[q] and isDone~=true then isDone=planningDone(q) end
                local checkPrior=projection and planningDone or done
                local strictReady=not AT.RecordedQuestPrerequisitesMet or AT.RecordedQuestPrerequisitesMet(q,checkPrior)
                local all=campaign and campaign[7]
                if not h and canConsider and all and strictReady then
                    for _,prior in ipairs(all) do
                        if checkPrior(prior)~=true then strictReady=false;break end
                    end
                end
                local documentedPrior=documentedChains[q]
                local chain=strictChains[q]~=nil or documentedPrior~=nil or all~=nil
                local priorDone=false
                for _,prior in ipairs(documentedPrior or {}) do if checkPrior(prior)==true then priorDone=true;break end end
                local pendingChain=chain and (not strictReady or documentedPrior and not priorDone)
                -- Track only observed stale local *starter markers*, not the number
                -- of completed quests in the zone. This receipt does not affect
                -- eligibility, history authority, XP, or the ranking itself.
                if p==currentArea and p.kind=="zone" and p.map==rawCurrent and pickupGUID
                    and canConsider and (isDone==true or h)
                    and offerEvidence[q] and offerEvidence[q][p.id]=="map_offer"
                    and fieldPoints[q] and type(fieldPoints[q][p.id])=="table"
                    and fieldPoints[q][p.id].stockAnonymous==true then
                    local paid=isDone==true and nonrepeatable(q) and (historyLoaded
                        or AT.char and AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[q]==true
                        or completionFlag(q)==true)
                    local active=not paid and h and listedQuestIDs[q] and safe(Q and Q.IsOnQuest,q)==true
                    if paid or active then
                        local counts=p.levelingLocalExclusions
                        if not counts then counts={paid=0,active=0};p.levelingLocalExclusions=counts end
                        local k=paid and "paid" or "active"
                        counts[k]=counts[k]+1
                    end
                end
                local canOffer=canConsider and strictReady
                -- An in-person offer can override incomplete local history; a map preview cannot.
                local observedStart=nativeStarts[q]
                local namedPoint=currentArea and fieldPoints[q] and fieldPoints[q][currentArea.id]
                local exactAdvisoryOffer=not all and not strictChains[q] and observedStart and observedStart.map==currentMap
                    and (validName(observedStart.name) or namedPoint and validName(namedPoint.catalogActor))
                -- An unlabelled or remote POI can outlive the last character
                -- state. Keep linked outdoor quests locked until the prior
                -- step or an exact current offer is witnessed.
                local outdoorOfferOkay=p.kind~="zone" or not pendingChain or gossipOffer or carried or exactAdvisoryOffer
                local liveOffer=(liveStart or carried) and canConsider and (strictReady or gossipOffer~=nil
                    and (not all or currentArea and (currentArea.id==p.id
                        -- The actual outdoor Rageroar dialogue can prove
                        -- this dungeon quest's offer; never an entrance.
                        or q==92065 and p.id=="dungeon:blackmaw hold" and liveStart
                            and liveStart[currentArea.id]==currentArea) and pickupOwner==AT.char
                        and type(pickupGUID)=="string" and pickupGUID:match("^Player%-%d+%-%x+$")
                        and pickupGUID==safe(UnitGUID,"player") and faction==safe(UnitFactionGroup,"player")
                        and rawCurrent==safe(M and M.GetBestMapForUnit,"player")
                        and AT.IsLevelGuideCampaignOffer(campaign,gossipOffer,currentMap)))
                    and outdoorOfferOkay and not blockedStarts[q]
                local recordedGiver
                if not (h or liveOffer or blockedStarts[q] or pendingChain) and isDone~=true and d and plausible and canOffer
                    and side>0 and positive(minLevel) and positive(qLevel) and safe(Q and Q.IsOnQuest,q)~=true then
                    -- The client often supplies no POIs for an unloaded map.
                    -- Require a faction-compatible, exact Forever start, not
                    -- just coordinates, an objective, a turn-in or Classic lore.
                    local giver=chooseGiver(q,p,side)
                    if giver and not giver.startReference and positive(giver.map) and validPoint(giver.x,giver.y)
                        and positive(giver.entity) then
                        recordedGiver=giver
                    end
                end
                -- Held quests have already passed acquisition checks. Keep their
                -- progress and hand-ins separate from new pickups.
                -- A documented follow-up can be counted before it unlocks,
                -- but never displayed as ready or included in today's XP/rank.
                -- The native chain describes an outdoor giver and a dungeon
                -- objective but does not witness a current offer or its point.
                if q==80411 and p.kind=="dungeon" and key(p.name)=="zul'farrak"
                    and not (h or liveOffer or recordedGiver or blockedStarts[q]) and isDone==false
                    and plausible and canOffer and side>0 and done(80526)==true
                    and safe(Q and Q.IsOnQuest,q)==false then
                    local locale=safe(GetLocale)
                    if locale=="enUS" or locale=="enGB" then
                        recordedGiver={name="Fahrad",sourceArea="Ravenholdt Manor",displayOnly=true,locationLead=true}
                    end
                end
                local carriedLead
                if missiveLead and not (h or liveOffer or recordedGiver or blockedStarts[q])
                    and canConsider and isDone==false then
                    carriedLead={pickup=true,item=219929,sourceKind=3,sourceName="Bartender Lillian",
                        sourceArea="Theramore Inn",displayOnly=true,missiveReplacement=true,areas={}}
                end
                if q==4264 and p.kind=="dungeon" and key(p.name)=="blackrock depths" and side==1
                    and isDone==false and not (h or liveOffer or recordedGiver or blockedStarts[q])
                    and plausible and canOffer and done(4242)==true and safe(Q and Q.IsOnQuest,q)==false then
                    carriedLead=chooseItemStart(q,p,side)
                    if not (carriedLead and carriedLead.sourceArea=="Blackrock Depths") then carriedLead=nil end
                end
                local locked=not (h or liveOffer or recordedGiver or carriedLead or blockedStarts[q]) and isDone==false
                    and d and plausible and pendingChain and canConsider and side>0
                    and positive(minLevel) and positive(qLevel) and safe(Q and Q.IsOnQuest,q)~=true
                if (isDone~=true or repeatHeld) and (h or liveOffer or recordedGiver or carriedLead or locked) then
                    local failed=h~=nil and safe(Q and Q.IsFailed,q)==true
                    local dialogReady=h and not failed and q==dialogQuest and (p.kind=="zone"
                        or p.kind=="dungeon" and eligible and factionOkay and safe(IsInInstance)~=true)
                    if dialogReady and q==1442 and (currentMap~=1439 or dialogActor~="Thundris Windweaver") then
                        dialogReady=false
                    end
                    local phaseReady,liveIncomplete
                    if h and not failed and not dialogReady then phaseReady,liveIncomplete=guidePhaseReady(q) end
                    local status=h and (not failed and (dialogReady or phaseReady) and "Turn in" or "In log")
                        or (liveOffer and "Pick up" or locked and "Locked follow-up" or "Recorded start")
                    local qname=nativeRow and validName(nativeRow.title) and nativeRow.title
                        or h and h.title or gossipOffer and gossipOffer.title or (liveStart or unlistedBag) and safe(Q and Q.GetTitleForQuestID,q)
                    if not validName(qname) and h and listedQuestIDs[q] and not hiddenQuestIDs[q]
                        and safe(Q and Q.IsOnQuest,q)==true then
                        -- The exact visible native log row can be held before
                        -- its formatted title hydrates. Use only its own live
                        -- title lookup; availability and phase stay unchanged.
                        local nativeTitle=safe(Q and Q.GetTitleForQuestID,q)
                        if validName(nativeTitle) and plausibleQuest(q,nativeTitle) then qname=nativeTitle end
                    end
                    if not validName(qname) then qname=d and d[9] or "Quest #"..q end
                    local zeroXPRepeat=(q==7806 or q==7812) and d and d[6]==0
                        and safe(Q and Q.IsRepeatableQuest,q)==true
                    local xpTooLow=trivial(q,qLevel,h~=nil or liveOffer==true) or q==WATER_POUCH_REPEAT or zeroXPRepeat or (d and d[7]==0)
                    local score=AT.ScoreLevelGuideQuest(q,d,level,size,{held=h~=nil,status=status,level=qLevel,
                        shopMap=(h or liveOffer) and p.kind=="zone" and p.map or nil,shopSide=side,
                        dialogueXP=not h and liveOffer and q==openRewardID and currentArea and rawCurrent
                            and live[q] and live[q][currentArea.id] and openRewardXP or nil,
                        queryReward=not unlistedBag and level<60 and not failed and not xpTooLow and (h~=nil or level>=minLevel)})
                    score.id=q;score.name=qname;score.status=status;score.min=minLevel
                    if p.kind=="zone" and not h and liveOffer and not xpTooLow then
                        if groupAdvice[q]==nil then groupAdvice[q]=AT.ReadLevelGuideGroupAdvice(q) or false end
                        score.levelingGroupAdvice=groupAdvice[q] or nil
                    end
                    if not h then score.giver=recordedGiver or carriedLead or chooseGiver(q,p,side,nativeStarts[q] or observedStarts[q]) end
                    local check=projectedOwner and recordedGiver and AT.LevelGuideProjectedChapterChecks[q]
                    local anchor=p
                    if check and check[12] and d[3]==check[12] and currentArea and currentArea.map==check[2]
                        and (check[5]==0 or check[5]==side) then anchor=currentArea end
                    if projectedOwner and recordedGiver and isDone==false and not xpTooLow and positive(score.potential)
                        and currentArea==anchor and anchor.kind=="zone" and p.kind=="zone" and d[4]==0
                        and AT.IsLevelGuideChapterLocation(rawCurrent,anchor.map)
                        and recordedGiver.map==anchor.map and positive(recordedGiver.npc) and validName(recordedGiver.name)
                        and not (recordedGiver.displayOnly or recordedGiver.pickup) then
                        local authored=check and anchor.map==check[2] and recordedGiver.npc==check[3] and recordedGiver.name==check[4]
                        if authored and check[5]~=nil then
                            local previous=data[check[1]]
                            authored=(check[5]==0 or check[5]==side) and previous and previous[9]==check[9]
                                and d[1]==check[6] and d[2]==check[7] and d[9]==check[8]
                                and abs(recordedGiver.x-check[10])+abs(recordedGiver.y-check[11])<=.003
                        end
                        local signed=not authored and campaign and not campaign[10] and all and #all>0 and #all<=3
                            and p.map==campaign[8] and recordedGiver.npc==campaign[9] and not repID
                        if (authored or signed) and nonrepeatable(q) and safe(Q and Q.IsOnQuest,q)==false
                            and safe(Q and Q.IsQuestDisabledForSession,q)==false and safe(Q and Q.IsQuestReplayable,q)~=true
                            and pickupOwner==AT.char and pickupGUID==safe(UnitGUID,"player") and faction==safe(UnitFactionGroup,"player")
                            and rawCurrent==safe(M and M.GetBestMapForUnit,"player") then
                            local function paid(id)
                                return data[id] and nonrepeatable(id) and safe(Q and Q.IsOnQuest,id)==false
                                    and ((historyLoaded and completed[id]==true) or completionFlag(id)==true
                                        or pickupOwner.levelGuideTurnIns and pickupOwner.levelGuideTurnIns[id]==true)
                            end
                            local prior=authored and check[1] or all[1]
                            local paidCount=0
                            if authored then
                                paidCount=paid(prior) and 1 or 0
                            else
                                for _,id in ipairs(all) do if paid(id) then paidCount=paidCount+1 end end
                            end
                            if paidCount==(authored and 1 or #all) and validName(data[prior][9]) then
                                score.levelingProjected={prior=prior,priorTitle=data[prior][9],priorCount=paidCount,
                                    actor=recordedGiver.name,map=anchor.map,rawMap=rawCurrent,
                                    owner=pickupOwner,guid=pickupGUID,faction=faction,level=level}
                                -- Only this proven passive recorded row may
                                -- leave its legacy category; a real held or
                                -- available quest never takes this branch.
                                p=anchor
                            end
                        end
                    end
                    score.held=h~=nil
                    score.journeyLiveIncomplete=liveIncomplete or nil
                    score.journeyFailed=failed or nil
                    score.waitingForWool=woolTier==0 and woolPair and status=="Turn in"
                        and (q==woolPair[1] or q==woolPair[2]) or nil
                    score.silkDonation=silkSpec and p.map==silkSpec.map and (q==silkSpec[1] or q==silkSpec[2]) or nil
                    score.waitingForSilk=score.silkDonation and silkTier==0 and status=="Turn in" or nil
                    score.journeyUnavailable=h~=nil and (failed or not eligible) or nil
                    if repID then
                        if level==reported and type(pickupGUID)=="string" and pickupGUID:match("^Player%-%d+%-%x+$") then
                            score.levelingReputationDelay,score.levelingReputationHint=AT.LevelGuideReputationDelay(repID,repClan,centaurReactions)
                        else
                            score.levelingReputationDelay,score.levelingReputationHint="unknown","Check "..repClan.." reputation. This quest requires Neutral."
                        end
                    end
                    score.journeyActiveRepeat=repeatHeld or nil
                    if score.journeySplitDungeonProgress~=nil then score.journeySplitDungeonID=p.id end
                    score.journeyOffers=liveOffer and offerEvidence[q] or nil
                    score.levelingOfferPoints=liveOffer and not h and fieldPoints[q] or nil
                    score.journeyNativeOfferActors=liveOffer and not h and nativeOfferActors[q] or nil
                    score.journeyLiveOfferActor=liveOffer and gossipOffer and gossipOffer.name or nil
                    if liveOffer and gossipOffer then score.journeyLiveOfferEntity=gossipOffer.entity end
                    if score.held and p.kind=="zone" then
                        local liveMap=field(h,"destination") or safe(Q and Q.GetQuestUiMapID,q,false)
                        score.journeyNativeMap=grarkHeld and p.map
                            or outdoor(liveMap) or positive(liveMap) and zones[liveMap] and liveMap or nil
                        score.journeyMap=score.journeyNativeMap or p.map
                        local cross=heldCrossChart[q]
                        if cross and p.map==cross[1] and currentArea and currentArea.kind=="zone"
                            and status=="In log" and eligible and factionOkay and raceOkay then
                            score.journeyLocalObjectiveMap=exactLocalHeldObjective(q,currentMap)
                        end
                        if not dialogReady and status=="Turn in" and currentMap and p.map~=currentMap and score.journeyMap~=currentMap then
                            -- Discover an exact hand-in in the present zone without
                            -- changing the quest's objective map/Browse category.
                            local m,x,y,exact=readyJourneyReference(q,currentMap,capturedPOIs)
                            if exact and m==currentMap and validPoint(x,y) then score.journeyTurnInMap=m end
                        end
                    else
                        score.journeyMap=p.map
                        if score.held then
                            score.journeyWingMap=stratholmeQuestMap(p,q)
                            score.journeyBrowseMap=score.journeyWingMap==nil and p.artMap or score.journeyWingMap
                        end
                    end
                    if dialogReady then
                        -- Being at the real outdoor recipient can advance
                        -- the held phase even when its dungeon log lags.
                        -- This records the chart, not a route coordinate.
                        score.journeyTurnInMap,score.journeyDialogActor=currentMap,dialogActor
                    elseif h and p.kind=="dungeon" and status=="Turn in" and currentArea
                        and currentArea.kind=="zone" and eligible and factionOkay then
                        local chart,actor=safe(AT.GetLevelGuideReadyHandoff,score,currentMap,handoffPOIs)
                        if chart==currentMap and validName(actor) then
                            score.journeyTurnInMap,score.journeyTurnInActor=chart,actor
                        end
                    end
                    -- Keep the native objective chart until this exact
                    -- quest is ready and the known remote recipient is proven.
                    local payout=remoteOutdoorPayout[q]
                    if h and payout and status=="Turn in" and eligible and side==1 and not dialogReady
                        and p.kind=="zone" and p.map==payout[1] and currentArea and currentArea.kind=="zone"
                        and currentMap~=payout[2] and safe(IsInInstance)==false then
                        local ok,chart,actor,x,y=pcall(AT.GetLevelGuideReadyHandoff,score,currentMap,handoffPOIs,payout[4])
                        if ok and plain(chart) and plain(actor) and chart==payout[2] and actor==payout[3]
                            and (not payout[4] or validPoint(x,y)) then
                            score.journeyRankedReadyMap=chart
                            if currentMap==p.map then score.journeyReadyElsewhere=chart end
                        end
                    end
                    -- An exact local start pin is usable even when the active
                    -- game does not name its actor. Browser lead pins remain separate.
                    if not h and score.journeyOffers and nativeStarts[q] then
                        local details=nativeStarts[q]
                        local localOffer=details.map==currentMap and currentArea and score.journeyOffers[currentArea.id]
                        if not score.giver or (not score.giver.mapFit or score.giver.displayOnly) and details.map==p.map
                            or localOffer and (score.giver.map~=currentMap or score.giver.displayOnly) then
                            local prior=score.giver
                            if not details.name and prior and prior.map==details.map and validPoint(prior.x,prior.y)
                                and abs(prior.x-details.x)+abs(prior.y-details.y)<.006 then details.name=prior.name end
                            score.giver=details
                        end
                    end
                    local nativeStart=nativeStarts[q]
                    if not h and not carried and nativeStart and currentArea and p.id==currentArea.id
                        and nativeStart.map==currentMap and score.journeyOffers
                        and score.journeyOffers[currentArea.id]=="map_offer"
                        and (not gossipOffer or not gossipOffer.detail or nativeStart.nativeActor==gossipOffer.name) then
                        -- Keep the current client's offer point separate from a
                        -- catalog giver and do not publish it as a walking target.
                        score.journeyNativePickupPoint=nativeStart
                    end
                    if not score.journeyLiveOfferActor and not h and nativeStart and currentArea
                        and p.id==currentArea.id and nativeStart.map==currentMap and score.journeyOffers
                        and score.journeyOffers[currentArea.id]=="map_offer" and validName(nativeStart.nativeActor)
                        and nativeStart.nativeActor:find("%S") then
                        -- Describe the live local actor separately from the
                        -- catalog lead. Do not change the pin or its route.
                        score.journeyLocalMapOfferActor=nativeStart.nativeActor
                    end
                    if gossipOffer and gossipOffer.detail then
                        -- An open Accept panel proves the actor and chart,
                        -- not a position. Require a separate matching local POI.
                        if nativeStart and nativeStart.map==currentMap and validName(nativeStart.name)
                            and lower(nativeStart.name)==lower(gossipOffer.name) then
                            score.giver=nativeStart
                        else
                            score.giver={name=gossipOffer.name}
                            score.journeyOfferMap=currentMap
                        end
                    elseif gossipOffer and not (nativeStart and nativeStart.map==currentMap) then
                        -- A remote cached POI cannot provide coordinates for
                        -- the actual NPC now offering the quest in person.
                        local giver=currentArea and chooseGiver(q,currentArea,side)
                        if giver and (giver.map==currentMap or outdoor(giver.map)==currentMap)
                            and validName(giver.name) and lower(giver.name)==lower(gossipOffer.name) then
                            score.giver=giver
                        else
                            -- The dialogue verifies the local chart and actor,
                            -- not an exact point or a different actor's location.
                            score.giver={name=gossipOffer.name}
                            score.journeyOfferMap=currentMap
                        end
                    end
                    if not h and carried and liveOffer then
                        local evidence={}
                        for k,v in pairs(score.journeyOffers or {}) do evidence[k]=v end
                        evidence[currentArea.id]="carried_item"
                        score.journeyOffers=evidence
                        score.journeyCarriedStartItem=carried
                        score.journeyUnlistedBag=unlistedBag and true or nil
                        -- The actionable start is in the player's bags, not
                        -- at the historical loot source or the planned zone.
                        score.giver={pickup=true,carried=true,item=carried,areas={}}
                        score.journeyOfferMap=nil
                    end
                    if d then
                        local ids,seen={},{}
                        for _,item in ipairs(d[10] or {}) do
                            if (item[1]==1 or item[1]==2) and positive(item[2]) then
                                local part=item[1]..":"..item[2]
                                if not seen[part] then ids[#ids+1]=part;seen[part]=true end
                            end
                        end
                        local separate=separateQuestTasks[q] and (h or liveOffer)
                            or spec and (q==spec[1] or q==spec[2]) and p.map==spec.map
                                and (h or spec.localOffers and liveOffer and offerEvidence[q] and offerEvidence[q][p.id])
                            or score.silkDonation and (h or liveOffer and offerEvidence[q] and offerEvidence[q][p.id])
                        if #ids>0 and q~=1878 and q~=1707 and not separate then
                            table.sort(ids)
                            score.variantKey=lower(qname):gsub("%s+"," ")..":"..table.concat(ids,",")
                        end
                    end
                    score.chain=chain
                    if p.kind=="dungeon" then
                        score.dungeonBrowseLowXP=not h and liveOffer and xpTooLow or nil
                        score.dungeonHistoryKnown=isDone~=nil
                        -- An advisory chain edge is not a hard prerequisite.
                        -- A named current-chart offer can establish eligibility
                        -- without historical completion; bare or remote POIs cannot.
                        score.dungeonNeedsPrior=pendingChain and not (gossipOffer or carried or h or liveOffer and exactAdvisoryOffer) or nil
                        score.dungeonPrior=documentedPrior
                        if q==92065 and all then
                            -- Name only the evidenced outdoor prerequisite.
                            -- An unverified dialogue must not omit the blocker.
                            score.dungeonPrior=all
                            score.dungeonNeedsPrior=not h and pendingChain and not liveOffer or nil
                        end
                    end
                    score.locked=locked and true or false
                    score.confirmed=not (recordedGiver or carriedLead or locked)
                    score.eligible=true
                    score.verifiedLevel=positive(qLevel)
                    score.lowXP=xpTooLow and true or false
                    -- Keep verified gray dungeon offers browsable but do
                    -- not generate a leveling estimate before accepting them.
                    if score.lowXP or failed then score.potential,score.exactXP=0,nil end
                    -- Quest level describes difficulty and XP, not whether you
                    -- can pick it up. Actual minimum level and prerequisite
                    -- checks above apply equally to higher and lower quests.
                    score.availableHere=not score.journeyUnavailable and not xpTooLow and (h~=nil or liveOffer~=nil or level>=minLevel)
                    score.fits=score.availableHere
                    if p.kind=="dungeon" then score.fits=score.availableHere and level>=p.lo and level<=p.hi end
                    score.efficiency=score.potential/sqrt(score.work)
                    -- Only an exact, currently completable native recipient can
                    -- select the second recipient for a verified single stack.
                    -- Unknown bag stock, proximity and generic gossip cannot.
                    if dialogReady and score.confirmed and score.fits and currentArea==p and safe(IsInInstance)==false
                        and paymentDonor[q]==dialogActor and validName(dialogActor)
                        and (p.woolTier==1 and q==p.woolPair[2] or p.silkTier==1 and q==p.silkPair[2]) then
                        p.paymentDialog=q
                    end
                    if score.locked then
                        p.lockedChains=p.lockedChains or {}
                        p.lockedChains[#p.lockedChains+1]=score
                    else p.quests[#p.quests+1]=score end
                    if p.kind=="dungeon" then
                        for _,name in ipairs(safe(AT.ForeverDungeonsForQuest,q) or {}) do
                            local also=dungeons[dungeonKey(name)]
                            if also and also~=p then
                                local copy={}
                                for k,v in pairs(score) do copy[k]=v end
                                if h then
                                    -- Objective preview belongs to this verified dungeon
                                    -- membership, not the first member's chart or entrance.
                                    copy.journeyBrowseMap=also.artMap
                                    copy.journeyAlternateEntrance=also.map or false
                                    if copy.journeySplitDungeonID then copy.journeySplitDungeonID=also.id end
                                end
                                -- A live exact offer belongs to the giver, not the dungeon.
                                -- Keep its evidence (including chart-only dialogue);
                                -- a different dungeon must not substitute historical GPS.
                                if not h and not copy.journeyCarriedStartItem
                                    and not (liveOffer and (gossipOffer or nativeStart)) then
                                    copy.giver=chooseGiver(q,also,side,nativeStarts[q] or observedStarts[q])
                                end
                                copy.fits=copy.availableHere and level>=also.lo and level<=also.hi
                                if copy.locked then
                                    also.lockedChains=also.lockedChains or {}
                                    also.lockedChains[#also.lockedChains+1]=copy
                                else also.quests[#also.quests+1]=copy end
                            end
                        end
                    end
                end
            end
        end
    end
    local function better(a,b)
        if a.confirmed~=b.confirmed then return a.confirmed end
        if a.fits~=b.fits then return a.fits end
        if a.efficiency~=b.efficiency then return a.efficiency>b.efficiency end
        return a.id<b.id
    end
    for _,p in ipairs(places) do
        local unique,variants={},{}
        local priority={["Turn in"]=4,["In log"]=3,["Pick up"]=2,["Recorded start"]=1}
        for _,q in ipairs(p.quests) do
            local v=q.variantKey
            local n=v and variants[v]
            if not n then
                unique[#unique+1]=q
                if v then variants[v]=#unique end
            else
                local old=unique[n]
                local a,b=priority[q.status] or 0,priority[old.status] or 0
                local gap,oldGap=abs(level-q.level),abs(level-old.level)
                if (q.fits and not old.fits) or (q.fits==old.fits and (a>b or
                    a==b and (gap<oldGap or gap==oldGap and (q.efficiency>old.efficiency or
                    q.efficiency==old.efficiency and q.id<old.id)))) then unique[n]=q end
            end
        end
        p.quests=unique
    end
    -- Compare known rewards and fallback estimates in the same units.
    -- Use all usable reward samples, even when only one or two are reported,
    -- and do not weight a quest twice just because it spans two instances.
    local exactSum,relativeSum,sampled=0,0,{}
    for _,p in ipairs(places) do
        for _,q in ipairs(p.quests) do
            if q.confirmed and not q.levelingReputationDelay and (q.fits or q.availableHere) and positive(q.exactXP) and q.potential>0 and not sampled[q.id] then
                exactSum=exactSum+q.exactXP;relativeSum=relativeSum+q.potential;sampled[q.id]=true
            end
        end
    end
    local ratio=relativeSum>0 and exactSum/relativeSum
    local freeSlots=safe(AT.GetLevelGuideFreeSlots,Q,{pendingLogSlots=pendingLogSlots,listedQuestCount=listedQuestCount})
    local pickupCapacity=freeSlots==0 and "full"
        or freeSlots==nil and type(AT.GetLevelGuideFreeSlots)=="function" and "unknown" or nil
    local readyTurnInsHere,readyTurnInsElsewhere={},{}
    for _,p in ipairs(places) do
        p.count,p.leads,p.xpPotential,p.score,p.available=0,0,0,0,0
        p.exactXP,p.xpKnown,p.progressCount=0,0,0
        local census=dungeonCensus[p]
        p.catalogCount=census and census.total or 0
        p.heldCount=census and census.held or 0
        p.mix={kill=0,collect=0,mixed=0,other=0,turnin=0}
        p.leadMix={kill=0,collect=0,mixed=0,other=0,turnin=0}
        local function normalize(q)
            -- A leveling forecast must not inherit the legacy ratio,
            -- which uses XP samples from quests already in the log.
            if p.kind=="zone" and not q.held and q.fits and level<60 then
                q.levelingPotential=q.potential
                if not q.exactXP and q.potential>0 then
                    q.levelingEstimatedXP=estimate(q.id,q.potential,q.level,level)
                end
                q.levelingForecast=true
            end
            -- A capped character can still work on this quest, but neither
            -- a stale native amount nor an estimate is earnable leveling XP.
            if level>=60 then q.exactXP,q.estimatedXP=nil,nil;return end
            q.estimatedXP=not q.exactXP and q.potential>0
                and (estimate(q.id,q.potential,q.level,level) or ratio and max(25,25*floor(q.potential*ratio/25+.5))) or nil
            local xp=q.exactXP or q.estimatedXP
            if ratio and xp and q.potential>0 then q.potential=xp/ratio;q.efficiency=q.potential/sqrt(q.work) end
        end
        for _,q in ipairs(p.quests) do normalize(q) end
        for _,q in ipairs(p.lockedChains or {}) do normalize(q) end
        local firstPickups
        if positive(freeSlots) and type(AT.BuildJourneyRecommendations)=="function" then
            local livePickups={}
            for _,q in ipairs(p.quests) do
                if q.confirmed and not q.levelingReputationDelay and q.fits and q.status=="Pick up" then livePickups[#livePickups+1]=q end
            end
            if #livePickups>freeSlots then
                -- Each zone is an alternative starting batch, not a
                -- claim that the player can hold all of its known offers.
                local result=safe(AT.BuildJourneyRecommendations,{places={{id=p.id,map=p.map,kind=p.kind,
                    name=p.name,quests=livePickups}}},{freeSlots=freeSlots,dungeons=true,zoneID=currentMap,
                    placeID=currentArea and currentArea.id,limit=30})
                local plan=result and result.zonePlans[1]
                if plan then
                    firstPickups={}
                    for _,step in ipairs(plan.actions) do firstPickups[step.id]=true end
                end
            end
        end
        p.lowDrops=0
        p.here=currentArea and p.id==currentArea.id or p.map==current
        p.inBand=not p.lo or level>=p.lo and level<=p.hi
        table.sort(p.quests,better)
        for _,q in ipairs(p.quests) do
            if q.confirmed and q.held and not q.fits and not q.journeyUnavailable then p.progressCount=p.progressCount+1 end
            q.waitingForSpace=q.confirmed and not q.levelingReputationDelay and q.fits and q.status=="Pick up"
                and (pickupCapacity or firstPickups and not firstPickups[q.id] and "batch") or nil
            if q.fits and not q.levelingReputationDelay and not q.waitingForSpace and not q.waitingForWool and not q.waitingForSilk then
                if q.confirmed then
                    -- Best Areas may credit this independently verified
                    -- hand-in to the current chart, not its objective zone.
                    -- A local outdoor recipient does not move a dungeon
                    -- quest or its XP into the outdoor area's totals.
                    if p.kind=="zone" and q.held and q.status=="Turn in" then
                        if currentMap and q.journeyTurnInMap==currentMap then
                            readyTurnInsHere[q.id]=q
                        elseif q.journeyRankedReadyMap and zones[q.journeyRankedReadyMap] then
                            readyTurnInsElsewhere[q.id]=q
                        end
                    end
                    p.count=p.count+1
                    if q.status=="Pick up" then p.available=p.available+1 end
                    p.mix[q.kind]=p.mix[q.kind]+1
                    if q.status=="Turn in" then p.mix.turnin=p.mix.turnin+1 end
                    if q.lowRate and q.lowRate<=.3 then p.lowDrops=p.lowDrops+1 end
                    if q.exactXP then p.exactXP=p.exactXP+q.exactXP;p.xpKnown=p.xpKnown+1 end
                    p.xpPotential=p.xpPotential+q.potential
                    p.score=p.score+q.efficiency
                else
                    p.leads=p.leads+1
                    p.leadMix[q.kind]=p.leadMix[q.kind]+1
                end
            end
        end
        -- Reward both volume and speed. Travel and the party wait are not measured.
        p.score=p.score+p.xpPotential*.10
        p.total=p.count
        if p.kind=="dungeon" and not p.inBand then p.score=0 end
    end
    table.sort(places,function(a,b)
        if a.score~=b.score then return a.score>b.score end
        if a.here~=b.here then return a.here end
        return a.name<b.name
    end)
    return {level=level,size=size,places=places,currentMap=currentMap,currentPlaceID=currentArea and currentArea.id,
        rawPlayerMap=rawCurrent,currentPlaceName=currentArea and currentArea.name,
        levelingLocalExclusions=currentArea and currentArea.levelingLocalExclusions,
        levelingOfferIdentity=type(pickupOwner)=="table" and type(pickupGUID)=="string" and pickupGUID:match("^Player%-%d+%-%x+$")
            and {owner=pickupOwner,guid=pickupGUID,faction=faction,level=level,rawMapID=rawCurrent} or nil,
        offerKey=AT.LevelingOfferKey(currentPOIs),microKey=handoffPOIs.microKey,
        completed=completed,historyLoaded=historyLoaded,pendingAccepted=pending,readyTurnInsHere=readyTurnInsHere,readyTurnInsElsewhere=readyTurnInsElsewhere,
        retiredPending=retired,hiddenQuestIDs=hiddenQuestIDs,woolPair=woolPair,woolTier=woolTier,silkPair=silkPair,silkTier=silkTier,capturedPOIs=capturedPOIs,capturedReadyPOIs=capturedReadyPOIs,
        pendingLogSlots=pendingLogSlots,listedQuestCount=listedQuestCount,listedQuestIDs=listedQuestIDs,carriedStarts=carriedStarts,pickupCapacity=pickupCapacity,
        paymentDialog=currentArea and currentArea.paymentDialog,
        awaitingRace=awaitingRace or nil,awaitingClass=awaitingClass or nil,
        campingSkills=next(campingSkills) and campingSkills or nil,leatherEligibility=leather,
        pickupDialogue=race and positive(class) and pickupGUID and currentArea and currentArea.kind=="zone" and next(gossipOffers)
            and {owner=pickupOwner,guid=pickupGUID,faction=faction} or nil}
end


local GUIDE_MAP="Interface\\Icons\\INV_Misc_Map_01"
local GUIDE_BOOK="Interface\\Icons\\INV_Misc_Book_09"
local GUIDE_DUNGEON="Interface\\Icons\\INV_Misc_Head_Dragon_01"
local guide,refreshQueued
local trackedGiver,settingWaypoint
local palette={
    gold={.94,.76,.43},dim={.71,.66,.57},ink={.95,.91,.82},
    teal={.51,.86,.78},muted={.56,.57,.56},orange={.96,.61,.38},
    base={.053,.061,.068,.99},edge={.54,.37,.20,1},
}
local function fill(parent,layer,rgba)
    local t=parent:CreateTexture(nil,layer or "BACKGROUND")
    t:SetColorTexture(unpack(rgba))
    return t
end
local function label(parent,font,value,col)
    local t=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    t:SetJustifyH("LEFT")
    local face,size,flags=safe(t.GetFont,t)
    if face and positive(size) and t.SetFont then t:SetFont(face,size*1.15,flags) end
    t:SetTextColor(unpack(col or palette.ink))
    t:SetText(value or "")
    return t
end
local function rect(parent,layer,p,x,y,w,h)
    local t=fill(parent,layer,p);t:SetPoint("TOPLEFT",x,y);t:SetSize(w,h);return t
end
local function button(parent,name,w,h,x,y,onclick)
    local b=CreateFrame("Button",nil,parent)
    b:SetPoint("TOPLEFT",x,y);b:SetSize(w,h);b:RegisterForClicks("LeftButtonUp")
    b.bg=fill(b,nil,{.11,.12,.13,1});b.bg:SetAllPoints()
    b.wash=fill(b,"HIGHLIGHT",{.97,.72,.35,.15});b.wash:SetAllPoints()
    b.caption=label(b,"GameFontHighlightSmall",name)
    b.caption:SetPoint("CENTER")
    b:SetScript("OnClick",onclick)
    return b
end
local function active(b,selected)
    b.bg:SetColorTexture(selected and .28 or .115,selected and .205 or .121,selected and .124 or .127,1)
    b.caption:SetTextColor(unpack(selected and palette.gold or palette.ink))
end
local function setIcon(tex,path)
    tex:SetTexture(path);tex:SetTexCoord(.075,.925,.075,.925)
end
-- Reveal entries describe larger patches split into ordinary client map tiles.
local function appendMapReveal(src, artID)
    local pieces=positive(artID) and AT.LevelGuideMapReveal and AT.LevelGuideMapReveal[artID]
    if not pieces then return end
    local function padded(n)
        local size=1
        while size<n do size=size*2 end
        return size
    end
    local keys={}
    for k in pairs(pieces) do keys[#keys+1]=k end
    table.sort(keys)
    for _,k in ipairs(keys) do
        local w,h,x,y=k:match("^(%d+):(%d+):(%d+):(%d+)$")
        w,h,x,y=tonumber(w),tonumber(h),tonumber(x),tonumber(y)
        if positive(w) and positive(h) and x<src.w and y<src.h then
            local cols,rows=ceil(w/src.tw),ceil(h/src.th)
            local files={}
            for id in pieces[k]:gmatch("%d+") do files[#files+1]=tonumber(id) end
            if #files==cols*rows and #src.tiles+#files<=512 then
                for i,file in ipairs(files) do
                    local dx,dy=((i-1)%cols)*src.tw,floor((i-1)/cols)*src.th
                    local pw,ph=min(src.tw,w-dx),min(src.th,h-dy)
                    src.tiles[#src.tiles+1]={file=file,x=x+dx,y=y+dy,w=pw,h=ph,
                        tw=pw==src.tw and pw or padded(pw),th=ph==src.th and ph or padded(ph),detail=true}
                end
            end
        end
    end
end
local npcIcons={
    {"Flight Paths","F","Interface\\Icons\\Ability_Mount_Gryphon_01"},
    {"Innkeepers","I","Interface\\Icons\\INV_Misc_Key_03"},
    {"Repair","R","Interface\\Icons\\Trade_BlackSmithing"},
    {"Class Trainers","C","Interface\\Icons\\INV_Misc_Book_11"},
    {"Profession Trainers","P","Interface\\Icons\\INV_Misc_Gear_01"},
    {"Vendors","V","Interface\\Icons\\INV_Misc_Coin_02"},
    {"Mailboxes","M","Interface\\Icons\\INV_Letter_15"},
    {"Bankers","B","Interface\\Icons\\INV_Misc_Bag_10"},
    {"Auctioneers","A","Interface\\Icons\\INV_Misc_Coin_01"},
    {"Stable Masters","S","Interface\\Icons\\Ability_Hunter_BeastCall"},
    {"Weapon Trainers","W","Interface\\Icons\\INV_Sword_04"},
    {"Meeting Stones","D","Interface\\Icons\\Spell_Arcane_PortalStormWind"},
    {"Spirit Healers","H","Interface\\Icons\\Spell_Holy_Resurrection"},
    {"Guild Banks","G","Interface\\Icons\\INV_Misc_Bag_07"},
    {"Transmogrifiers","T","Interface\\Icons\\INV_Misc_PocketWatch_01"},
}
local function guideServicePoints(map,options)
    local list,seen,counts={},{},{}
    if not positive(map) then return list,counts end
    local function add(kind,x,y,name)
        if not npcIcons[kind] or not validPoint(x,y) then return end
        local token=kind..":"..floor(x*115)..":"..floor(y*115)
        if seen[token] then return end
        seen[token]=true
        counts[kind]=(counts[kind] or 0)+1
        if options[kind] and #list<600 then
            list[#list+1]={kind=kind,x=x,y=y,name=validName(name) and name or npcIcons[kind][1]}
        end
    end
    local faction=safe(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or -1
    for _,r in ipairs(AT.ObservedTownPins and AT.ObservedTownPins[map] or {}) do
        if r[3]==0 or r[3]==side then
            local kind=r[1]==1 and 2 or r[1]==2 and 1 or r[1]==3 and 7
            local row=AT.QuestMobData and AT.QuestMobData.creatures and AT.QuestMobData.creatures[r[2]]
            if kind then add(kind,r[4],r[5],row and row[1]) end
        end
    end
    local trainerPack=AT.NQTDB and AT.NQTDB.AdditionalGuideTrainerPins
    local trainers=trainerPack and trainerPack[map]
    local function correctedTrainer(r)
        if r[1]~=4 and r[1]~=5 and r[1]~=11 then return false end
        for _,p in ipairs(trainers or {}) do
            if r[1]~=p[1] and r[2]==p[2] and r[5]==p[5]
                and (r[3]-p[3])^2+(r[4]-p[4])^2<.018^2 then return true end
        end
        return false
    end
    for _,r in ipairs(AT.LevelGuideNPCServices and AT.LevelGuideNPCServices[map] or {}) do
        if (r[2]==0 or r[2]==side) and not correctedTrainer(r) then
            add(r[1],r[3],r[4],r[5])
            if r[1]==6 and validName(r[5]) and r[5]:match("^Innkeeper%s") then add(2,r[3],r[4],r[5]) end
        end
    end
    local verified=AT.NQTDB and AT.NQTDB.AdditionalGuideNPCServicePins
    for _,r in ipairs(verified and verified[map] or {}) do
        if r[2]==0 or r[2]==side then add(r[1],r[3],r[4],r[5]) end
    end
    for _,r in ipairs(trainers or {}) do
        if r[2]==0 or r[2]==side then add(r[1],r[3],r[4],r[5]) end
    end
    do
        local nodes=safe(C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap,map)
        for _,node in ipairs(type(nodes)=="table" and nodes or {}) do
            local vec=field(node,"position")
            local x,y=safe(vec and vec.GetXY,vec)
            add(1,x,y,field(node,"name"))
        end
    end
    do
        local api=C_AreaPoiInfo
        local keys=safe(api and api.GetAreaPOIForMap,map)
        for _,id in ipairs(type(keys)=="table" and keys or {}) do
            local poi=safe(api.GetAreaPOIInfo,map,id)
            local atlas=field(poi,"atlasName")
            if validName(atlas) then
                atlas=atlas:lower():gsub("%-","")
                local kind=(atlas=="poiinn" or atlas=="innkeeper") and 2 or (atlas=="poimailbox" or atlas=="mailbox") and 7
                    or (atlas=="poimeetingstone" or atlas=="meetingstone") and 12
                if kind then
                    local vec=field(poi,"position")
                    local x,y=safe(vec and vec.GetXY,vec)
                    add(kind,x,y,field(poi,"name"))
                end
            end
        end
    end
    return list,counts
end
local function drawGuideMap(frame)
    local fw,fh=frame:GetWidth(),frame:GetHeight()
    if not positive(fw) or not positive(fh) then return end
    local src=frame.baseArt
    frame.pin:Hide()
    for _,pin in ipairs(frame.startMarks) do pin:Hide() end
    for _,pin in pairs(frame.serviceMarks) do pin:Hide() end
    for _,dot in pairs(frame.areaRing) do dot:Hide() end
    frame.fallback:SetShown(not src)
    for _,t in pairs(frame.tiles) do t:Hide() end
    frame.zoomIn:SetShown(src~=nil)
    frame.zoomOut:SetShown(src~=nil)
    local function serviceStatus(visible)
        if not frame.serviceStatus then return end
        local total=#(frame.services or {})
        local msg
        if frame.hasServiceOptions then
            if not src then msg="No map artwork available"
            elseif total==0 then msg="No enabled NPC services recorded here"
            elseif visible<total then msg=("%d / %d NPC icons in view"):format(visible,total)
            else msg=("%d NPC %s"):format(visible,visible==1 and "icon" or "icons") end
        end
        frame.serviceStatus:SetText(msg or "");frame.serviceStatus:SetShown(msg~=nil)
    end
    if not src then serviceStatus(0);return end
    local scale=min((fw-8)/src.w,(fh-8)/src.h)*(frame.zoom or 1)
    local imgW,imgH=src.w*scale,src.h*scale
    local function origin(screen,extent,center)
        if extent<=screen then return (screen-extent)*.5 end
        return max(screen-extent,min(0,screen*.5-extent*(center or .5)))
    end
    local x0,y0=origin(fw,imgW,frame.centerX),origin(fh,imgH,frame.centerY)
    frame.mapGeometry={w=imgW,h=imgH,x=x0,y=y0}
    for i,piece in ipairs(src.tiles) do
        local left,top=x0+piece.x*scale,y0+piece.y*scale
        local right=left+min(src.w-piece.x,piece.w)*scale
        local bottom=top+min(src.h-piece.y,piece.h)*scale
        local xl,yt,xr,yb=max(0,left),max(0,top),min(fw,right),min(fh,bottom)
        if xr>xl and yb>yt then
            local t=frame.tiles[i] or frame:CreateTexture(nil,"ARTWORK")
            frame.tiles[i]=t
            t:SetDrawLayer("ARTWORK",piece.detail and 1 or 0)
            t:ClearAllPoints();t:SetPoint("TOPLEFT",xl,-yt)
            t:SetSize(xr-xl,yb-yt)
            t:SetTexCoord((xl-left)/(piece.tw*scale),(xr-left)/(piece.tw*scale),
                (yt-top)/(piece.th*scale),(yb-top)/(piece.th*scale))
            if t.guideFile~=piece.file then t:SetTexture(piece.file);t.guideFile=piece.file end
            t:Show()
        end
    end
    local destination=frame.destination
    local seen={}
    local count=0
    for _,g in ipairs(frame.starts or {}) do
        local x,y=x0+g.x*imgW,y0+g.y*imgH
        if x>=5 and x<=fw-5 and y>=10 and y<=fh and (not destination
            or abs(destination.x-g.x)+abs(destination.y-g.y)>.004) then
            local cell=floor(x/8)..":"..floor(y/9)
            if not seen[cell] and count<320 then
                seen[cell]=true;count=count+1
                local mark=frame.startMarks[count]
                if not mark then
                    mark=frame:CreateTexture(nil,"OVERLAY",nil,2)
                    mark:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
                    mark:SetSize(12,14);mark:SetAlpha(.74)
                    frame.startMarks[count]=mark
                end
                mark:ClearAllPoints();mark:SetPoint("BOTTOM",frame,"TOPLEFT",x,-y+1);mark:Show()
            end
        end
    end
    local visibleServices=0
    for i,g in ipairs(frame.services or {}) do
        local x,y=x0+g.x*imgW,y0+g.y*imgH
        if x>=10 and x<=fw-10 and y>=10 and y<=fh-10 then
            visibleServices=visibleServices+1
            local icon=frame.serviceMarks[i]
            if not icon then
                icon=CreateFrame("Frame",nil,frame)
                icon:SetFrameLevel(frame:GetFrameLevel()+7)
                icon:SetSize(20,20);icon:EnableMouse(true)
                local border=icon:CreateTexture(nil,"BACKGROUND");border:SetAllPoints();border:SetColorTexture(.74,.84,.68,1)
                local backdrop=icon:CreateTexture(nil,"BORDER");backdrop:SetSize(18,18);backdrop:SetPoint("CENTER");backdrop:SetColorTexture(.06,.11,.09,1)
                icon.picture=icon:CreateTexture(nil,"ARTWORK");icon.picture:SetPoint("CENTER");icon.picture:SetSize(16,16)
                icon.caption=label(icon,"GameFontNormalSmall","",palette.gold);icon.caption:SetPoint("CENTER")
                icon:SetScript("OnEnter",function(self)
                    if not GameTooltip or not self.service then return end
                    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                    GameTooltip:SetText(self.service.name);GameTooltip:AddLine(npcIcons[self.service.kind][1]);GameTooltip:Show()
                end)
                icon:SetScript("OnLeave",function(self)
                    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
                end)
                icon:EnableMouseWheel(true)
                if icon.SetPropagateMouseWheel then icon:SetPropagateMouseWheel(false) end
                icon:SetScript("OnMouseWheel",function(_,d) frame:GetScript("OnMouseWheel")(frame,d) end)
                frame.serviceMarks[i]=icon
            end
            icon.service=g
            local side=g.kind==1 and 18 or 16
            icon.picture:SetSize(side,side)
            local applied=safe(AT.SetFlightMasterIcon,icon.picture,g.kind==1)
            if not applied then
                icon.picture:SetTexCoord(0,1,0,1)
                applied=safe(icon.picture.SetTexture,icon.picture,npcIcons[g.kind][3])
            end
            icon.caption:SetText(npcIcons[g.kind][2]);icon.caption:SetShown(applied==false)
            icon.picture:SetShown(applied~=false)
            icon:ClearAllPoints();icon:SetPoint("CENTER",frame,"TOPLEFT",x,-y);icon:Show()
        end
    end
    serviceStatus(visibleServices)
    if destination then
        local x,y=x0+destination.x*imgW,y0+destination.y*imgH
        if destination.pickup then
            local areas=destination.areas
            if not areas or #areas==0 then areas={{x=destination.x,y=destination.y,radius=destination.radius}} end
            for i,area in ipairs(areas) do
                local ax,ay=x0+area.x*imgW,y0+area.y*imgH
                local radius=positive(area.radius) and min(.48,area.radius) or .035
                local rx,ry=max(15,radius*imgW),max(15,radius*imgH)
                for j=1,54 do
                    local phase=j*math.pi/27
                    local px,py=ax+math.cos(phase)*rx,ay+math.sin(phase)*ry
                    if px>=4 and px<=fw-4 and py>=4 and py<=fh-4 then
                        local slot=(i-1)*54+j
                        local dot=frame.areaRing[slot]
                        if not dot then
                            dot=frame:CreateTexture(nil,"OVERLAY",nil,4)
                            dot:SetColorTexture(1,.77,.22,.99);dot:SetSize(5,5);frame.areaRing[slot]=dot
                        end
                        dot:ClearAllPoints();dot:SetPoint("CENTER",frame,"TOPLEFT",px,-py);dot:Show()
                    end
                end
            end
        end
        if x>=8 and x<=fw-8 and y>=12 and y<=fh then
            frame.pin:ClearAllPoints();frame.pin:SetPoint("CENTER",frame,"TOPLEFT",x,-y+6)
            frame.pin:Show()
        end
    end
end
local function art(frame,map,dungeon,pin,key)
    local id=tostring(map)..":"..tostring(dungeon)
    local changed=frame.artKey~=id
    if changed then
        frame.artKey,frame.baseArt,frame.mapGeometry=id,nil,nil
        setIcon(frame.fallback,dungeon and GUIDE_DUNGEON or GUIDE_MAP)
        if positive(map) then
            -- Native base art plus exploration detail independent of personal discoveries.
            local layer=field(safe(M and M.GetMapArtLayers,map),1)
            local w,h,tw,th=field(layer,"layerWidth"),field(layer,"layerHeight"),field(layer,"tileWidth"),field(layer,"tileHeight")
            if positive(w) and positive(h) and positive(tw) and positive(th) then
                local cols,rows=ceil(w/tw),ceil(h/th)
                if cols*rows<=144 then
                    local ids=safe(M.GetMapArtLayerTextures,map,1)
                    if type(ids)=="table" and #ids==cols*rows then
                        local src={tiles={},w=w,h=h,tw=tw,th=th}
                        for i=1,#ids do
                            local file=field(ids,i)
                            if not positive(file) then break end
                            local x,y=((i-1)%cols)*tw,floor((i-1)/cols)*th
                            src.tiles[i]={file=file,x=x,y=y,w=min(tw,w-x),h=min(th,h-y),tw=tw,th=th}
                        end
                        if #src.tiles==#ids then
                            appendMapReveal(src,safe(M.GetMapArtID,map))
                            frame.baseArt=src
                        end
                    end
                end
            end
        end
    end
    if changed or frame.pinKey~=key then
        local phase=pin and pin.phase
        local icon=phase=="turn_in" and "Interface\\GossipFrame\\ActiveQuestIcon"
            or phase=="objectives" and GUIDE_MAP or "Interface\\GossipFrame\\AvailableQuestIcon"
        frame.pin.marker:SetTexture(icon)
        frame.pinKey=key
        frame.pin.pulse=0
        frame.pin.marker:SetAlpha(1);frame.pin.ring:SetAlpha(1)
        if changed then frame.zoom=1 end
        frame.centerX,frame.centerY=pin and pin.x or .5,pin and pin.y or .5
    end
    frame.destination=pin
    drawGuideMap(frame)
end
local function zoomGuideMap(frame,steps)
    if not frame.baseArt or not plain(steps) or type(steps)~="number" or steps~=steps or abs(steps)>100 then return end
    if (frame.zoom or 1)==1 and steps>0 and frame.destination then
        frame.centerX,frame.centerY=frame.destination.x,frame.destination.y
    end
    frame.zoom=max(1,min(6,(frame.zoom or 1)*1.3^steps))
    if frame.zoom==1 then frame.centerX,frame.centerY=.5,.5 end
    drawGuideMap(frame)
    if frame.DrawStops then frame:DrawStops() end
end
local function rangeEntry(parent,x,y,width,limit,numeric)
    local e=CreateFrame("EditBox",nil,parent,"InputBoxTemplate")
    e:SetSize(width,24);e:SetPoint("TOPLEFT",x,y);e:SetAutoFocus(false)
    e:SetMaxLetters(limit)
    if numeric then e:SetNumeric(true) end
    e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    e:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    return e
end
local function range(p)
    if p.rangeKnown and p.lo then return ("%d-%d"):format(p.lo,p.hi or p.lo) end
end
local function contains(text,search)
    local function key(value)
        local normalized=lower(value):gsub("'",""):gsub("’",""):gsub("%s+"," ")
        return (normalized:match("^%s*(.-)%s*$"))
    end
    return key(text):find(key(search or ""),1,true)~=nil
end
function AT.FilterLevelGuide(result,mode,name,lo,hi)
    lo=positive(lo) and min(60,lo) or 1
    hi=positive(hi) and min(60,hi) or 60
    if lo>hi then lo,hi=hi,lo end
    local rows={}
    for _,p in ipairs(result.places) do
        local allowed=mode=="forYou" and p.kind=="zone" and (p.total>0 or (p.progressCount or 0)>0)
            or mode=="zones" and p.kind=="zone" or mode=="dungeons" and p.kind=="dungeon"
        if allowed and (mode=="forYou" or contains(p.name,name) and ((not p.lo and lo==1 and hi==60)
            or p.lo and (p.hi or p.lo)>=lo and p.lo<=hi)) then rows[#rows+1]=p end
    end
    if mode~="forYou" then
        table.sort(rows,function(a,b)
            if mode=="dungeons" and a.inBand~=b.inBand then return a.inBand end
            if mode=="dungeons" and a.inBand and a.score~=b.score then return a.score>b.score end
            if (a.lo or 61)~=(b.lo or 61) then return (a.lo or 61)<(b.lo or 61) end
            return a.name<b.name
        end)
    end
    return rows
end
local function openMap(map)
    if not positive(map) then return end
    local f=_G.WorldMapFrame
    if not f then
        local loader=C_AddOns and C_AddOns.LoadAddOn or _G.LoadAddOn
        safe(loader,"Blizzard_WorldMap")
        f=_G.WorldMapFrame
    end
    if f then
        local w=guide
        if w then
            local strata=safe(f.GetFrameStrata,f)
            if strata=="BACKGROUND" or not strata then w:SetFrameStrata("BACKGROUND") else w:SetFrameStrata("LOW") end
            if strata=="LOW" then w:SetFrameStrata("BACKGROUND") end
            if not f.nqtLevelGuideRestore and f.HookScript then
                f:HookScript("OnHide",function()
                    if guide then guide:SetFrameStrata("FULLSCREEN_DIALOG") end
                end)
                f.nqtLevelGuideRestore=true
            end
        end
        if ShowUIPanel then safe(ShowUIPanel,f) elseif f.Show then safe(f.Show,f) end
        local moved,reported
        if type(f.SetMapID)=="function" then moved,reported=pcall(f.SetMapID,f,map) end
        safe(f.Raise,f)
        local shown=safe(f.IsShown,f)
        if w and shown==false then w:SetFrameStrata("FULLSCREEN_DIALOG") end
        local active=safe(f.GetMapID,f)
        return moved==true and plain(reported) and reported~=false and shown~=false
            and (not positive(active) or active==map)
    end
    return false
end
function AT.ViewLevelingProspectZone(map)
    return positive(map) and outdoor(map)==map and openMap(map) or false
end

local render,refreshGuideNavigation
local function selectGuideQuest(w,q)
    w.selectedQuest=q.id
    if w:IsShown() and w.mode~="forYou" and w.renderedPlaceID
        and not (w.batchView and w.batchView:IsShown()) then
        w.selection=w.renderedPlaceID
        local previous=w.browseQuest
        local recipientChart=previous and previous.id==q.id and previous.place==w.selection
            and previous.owner==AT.char and previous.guid==safe(UnitGUID,"player") and previous.recipientChart
        w.browseQuest={id=q.id,place=w.selection,owner=AT.char,guid=safe(UnitGUID,"player"),
            held=q.held==true,confirmed=q.confirmed==true,recipientChart=recipientChart,
            recipientActor=recipientChart and previous.recipientActor}
    end
end
local function sameWaypoint(giver)
    local waypoint=safe(M and M.GetUserWaypoint)
    local pos=field(waypoint,"position")
    local x,y=safe(pos and pos.GetXY,pos)
    return field(waypoint,"uiMapID")==giver.map and validPoint(x,y)
        and abs(x-giver.x)<.0001 and abs(y-giver.y)<.0001
end
local function refreshRoute()
    safe(AT.RefreshQuestRoute)
    safe(AT.RefreshWorldRoute)
end
local function stopGiver(clear)
    local previous=trackedGiver
    trackedGiver=nil
    if previous and clear and previous.native and sameWaypoint(previous) then safe(M and M.ClearUserWaypoint) end
    refreshRoute()
    if render then render() end
end
function AT.IsLevelGuideNativeWaypoint(point)
    local g=trackedGiver
    -- Ownership must match the caller's exact sample, not just a second
    -- native read that may belong to a different pin during replacement.
    local map,x,y=field(point,"map"),field(point,"x"),field(point,"y")
    return g and g.native and positive(map) and map==g.map and validPoint(x,y)
        and abs(x-g.x)<.0001 and abs(y-g.y)<.0001 and sameWaypoint(g) or false
end
function AT.UntrackLevelGuideWaypoint()
    if trackedGiver then stopGiver(false) end
end
-- An explicit manual quest takes over only the Journey's transient pickup.
-- A native/explicit Browse waypoint is not owned by this transition.
function AT.ReleaseLevelGuideJourneyPickup()
    local g=trackedGiver
    if not g or not g.journey or g.native then return false end
    trackedGiver=nil
    if refreshGuideNavigation then refreshGuideNavigation() end
    return true
end
-- A Journey Skip or End retires only its own exact pickup route.
-- Native and deliberate Browse destinations stay independent.
function AT.StopLevelGuideOwnedPickup(questOrIDs)
    local g=trackedGiver
    local owner=safe(UnitGUID,"player")
    if type(owner)~="string" or not g or not g.journey or g.native or g.journeyOwner~=owner then return false end
    if type(questOrIDs)=="table" then
        local match
        for _,qid in ipairs(questOrIDs) do if qid==g.id then match=true;break end end
        if not match then return false end
    elseif not positive(questOrIDs) or g.id~=questOrIDs then return false end
    stopGiver(false)
    return true
end
-- Opting out of dungeons retires only the pickup explicitly started
-- by the Dungeon-enabled Journey. Browse and native pins are independent.
function AT.StopLevelGuideDungeonPickup()
    local g=trackedGiver
    if not g or not g.journeyDungeon or not g.journey or g.native then return false end
    stopGiver(false)
    return true
end
function AT.GetLevelGuideRoutePoint()
    local g=trackedGiver
    if not g or g.pickup then return end
    return g.id,g.map,g.x,g.y,g.name
end
-- Held-step tracking is always an explicit click. A manual-focus quest ID
-- alone does not prove ownership (the player may click it again on the map).
-- Never toggle or clear someone else's focus, even if the quest ID matches.
local function knownNavigation(fn,optional)
    if type(fn)~="function" then return optional==true end
    local ok,v,source=pcall(fn)
    return ok and plain(v) and plain(source),v,source
end
local function journeyNavigation(q,allowAuto)
    if not AT.db or not AT.db.enabled then return "unavailable" end
    if safe(InCombatLockdown)==true then return "combat" end
    local priority=safe(AT.HasPriorityWaypoint)
    if priority==true then return "waypoint" end
    if priority~=false then return "unavailable" end
    local checked,pin=knownNavigation(M and M.HasUserWaypoint)
    if checked and pin==true then return "waypoint" end
    if not checked or pin~=false then
        local readPin,point=knownNavigation(M and M.GetUserWaypoint,type(M and M.HasUserWaypoint)~="function")
        if not readPin then return "unavailable" end
        if point~=nil and point~=false then return "waypoint" end
    end
    local hasManual,manual=knownNavigation(AT.GetQuestHUDManualFocus)
    local hasNative,native=knownNavigation(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID,true)
    local hasNav,nav,source=knownNavigation(AT.GetWalkingNavigationID)
    if not (hasManual and hasNative and hasNav) then return "unavailable" end
    if positive(manual) then return manual==q.id and "active" or "other" end
    -- Override only our automatic focus and only on an explicit Track click.
    -- A mismatched Blizzard supertrack, numbered order or held HUD click
    -- may belong to the player, so do not silently replace it.
    local automatic=allowAuto and positive(nav) and (source=="nearby" or source=="nearby-turn-in")
        and (not positive(native) or native==nav)
    if not automatic and positive(native) then return native==q.id and "active" or "other" end
    if not automatic and positive(nav) then return nav==q.id and "active" or "other" end
    return "available"
end
local function nativePickupWasAccepted(q)
    if safe(Q and Q.IsOnQuest,q)==true then return true end
    local i=safe(Q and Q.GetLogIndexForQuestID,q)
    if not positive(i) or i~=floor(i) then return false end
    local r=safe(Q and Q.GetInfo,i)
    return field(r,"questID")==q and plain(r.isHeader) and r.isHeader~=true
        and plain(r.isHidden) and r.isHidden~=true
end
local function logIdentity(q,inspectRow)
    local held=safe(Q and Q.IsOnQuest,q)==true
    if held and not inspectRow then return true end
    local i=safe(Q and Q.GetLogIndexForQuestID,q)
    local row=positive(i) and safe(Q and Q.GetInfo,i)
    if field(row,"questID")==q and field(row,"isHeader")~=true then
        if field(row,"isHidden")==true then return not inspectRow and held or false end
        return true,row
    end
    local entries=safe(Q and Q.GetNumQuestLogEntries)
    for n=1,positive(entries) and min(512,entries) or 0 do
        local r=safe(Q and Q.GetInfo,n)
        if field(r,"questID")==q and field(r,"isHeader")~=true then
            if field(r,"isHidden")==true then return not inspectRow and held or false end
            return true,r
        end
    end
    return held
end
-- Dungeon and outdoor objectives may share one quest. Confirm the exact item
-- and progress before showing either chart, never from its row position.
local mixedDungeonQuests={[1051]=true,[97179]=true,[84330]=true,[81790]=true,[1442]=true}
function AT.GetGahzrillaMalletStage()
    local read=(C_Item and C_Item.GetItemCount) or GetItemCount
    local finished=safe(read,9240,false,false,false)
    if number(finished) and finished==floor(finished) and finished>0 then return "finished" end
    if not plain(finished) or finished~=0 then return "unknown" end
    local sacred=safe(read,9241,false,false,false)
    if not number(sacred) or sacred~=floor(sacred) then return "unknown" end
    if sacred>0 then return "sacred" end
    return "missing"
end
function AT.IsLevelGuideMixedDungeonQuest(q) return plain(q) and mixedDungeonQuests[q]==true end
local function verifiedMixedItem(live,item,required,englishName,verifiedAlias)
    if type(live)~="table" then return end
    -- Blizzard's documented rows do not expose item IDs on all clients.
    -- A nameless row is not evidence, nor is the position in the list.
    local itemName,checkedName
    local seen,pending
    for _,o in ipairs(live) do
        local id,alias=field(o,"itemID"),field(o,"itemId")
        local line=field(o,"text")
        local label,count,total
        if validName(line) then label,count,total=line:match("^(.+):%s*(%d+)%s*/%s*(%d+)%s*$") end
        if label and not checkedName then itemName=phaseItemName(item,englishName);checkedName=true end
        local exactID=id==item or alias==item
        local exactName=validName(itemName) and (label==itemName or verifiedAlias~=nil and label==verifiedAlias)
        if exactID or exactName then
            if seen or type(o)~="table" or not plain(o.itemID) or not plain(o.itemId)
                or id~=nil and id~=item or alias~=nil and alias~=item
                or label and validName(itemName) and not exactName
                or field(o,"type")~="item" then return end
            local n,need,finished=field(o,"numFulfilled"),field(o,"numRequired"),field(o,"finished")
            if not number(n) or n~=floor(n) or n>required or need~=required or type(finished)~="boolean"
                or finished~=(n==need) or count and (tonumber(count)~=n or tonumber(total)~=need) then return end
            seen=true;pending=not finished
        end
    end
    if seen then return pending and "pending" or "done" end
end
local verifiedDungeonLegs={
    [1654]={
        [dungeonKey("Deadmines")]={item=6994,label="Whitestone Oak Lumber",done="Lumber collected. Check the remaining materials."},
        [dungeonKey("Shadowfang Keep")]={item=6895,label="Jordan's Smithing Hammer",done="Hammer collected. Check the remaining materials."},
    },
    [81790]={
        [dungeonKey("Blackrock Depths")]={item=220168,label="Triple-Brewed Molten Lager",done="Lager collected. Check the remaining materials."},
        [dungeonKey("Maraudon")]={item=220167,label="Shimmering Grave Dust",done="Grave dust collected. Check the remaining materials."},
    },
}
local function verifiedDungeonLeg(q)
    local legs=verifiedDungeonLegs[q.id]
    if not legs or not q.held or q.status~="In log" then return end
    local chart=q.journeyBrowseMap
    local name=positive(chart) and field(mapInfo(chart),"name")
    local leg=validName(name) and legs[dungeonKey(name)]
    if not leg then return end
    local live=safe(Q and Q.GetQuestObjectives,q.id)
    local progress=verifiedMixedItem(live,leg.item,1,leg.label)
    if progress=="pending" then return true,chart,"Get "..(phaseItemName(leg.item,leg.label) or leg.label).." in "..name.."." end
    if progress=="done" then return true,nil,leg.done,progress end
    return true,nil,"Check this dungeon's objective in your quest log."
end
function AT.IsLevelGuideDungeonLegDone(q)
    if not q or q.id~=1654 then return false end
    local _,_,_,progress=verifiedDungeonLeg(q)
    return progress=="done"
end
local function mixedDungeonObjective(q)
    if q.id==1051 then
        local live=safe(Q and Q.GetQuestObjectives,q.id)
        local state=verifiedMixedItem(live,5538,1,"Vorrel's Wedding Ring")
        if state=="pending" and safe(UnitFactionGroup,"player")=="Horde" then
            -- Nancy Vishas #3984 is outdoors; her loot does not come from the dungeon.
            return outdoor(1416)==1416 and 1416 or nil,"Get Vorrel's Wedding Ring from Nancy Vishas in Alterac Mountains."
        end
        if state=="done" then return nil,"Ring collected. Return it to Monika Sengutz in Tarren Mill." end
        return nil,"Check your wedding ring objective in the quest log."
    end
    if q.id==1442 then
        local live=safe(Q and Q.GetQuestObjectives,q.id)
        local state=verifiedMixedItem(live,6995,1,"Corrupted Kor Gem")
        if state=="pending" then
            local chart=safe(Q and Q.GetQuestUiMapID,q.id,false)
            local name=positive(chart) and field(mapInfo(chart),"name")
            local kinds=Enum and Enum.UIMapType
            local exact=validName(name) and dungeonKey(name)==dungeonKey("Blackfathom Deeps")
                and field(mapInfo(chart),"mapType")==((kinds and kinds.Dungeon) or 4) and chart
            return exact or nil,"Look for the Corrupted Kor Gem among the naga at Blackfathom Deeps in northwest Ashenvale. You do not need to clear the dungeon."
        elseif state=="done" then return nil,"The Corrupted Kor Gem is collected. Check your quest log before returning to Thundris Windweaver in Darkshore."
        else return nil,"Check your Corrupted Kor Gem progress in the quest log." end
    end
    if q.id==81790 then
        local scoped,chart,caption=verifiedDungeonLeg(q)
        if scoped then return chart,caption end
        return nil,"Check the remaining materials in your quest log."
    end
    local live=safe(Q and Q.GetQuestObjectives,q.id)
    local chart=q.journeyBrowseMap
    local name=positive(chart) and field(mapInfo(chart),"name")
    local strat=validName(name) and dungeonKey(name)==dungeonKey("Stratholme") and chart or nil
    if q.id==97179 then
        local state=verifiedMixedItem(live,13180,5,"Stratholme Holy Water")
        if state=="pending" then return strat,"Collect Stratholme Holy Water in Stratholme." end
        if state=="done" then return nil,"Stratholme Holy Water collected. Gather any remaining materials." end
        return nil,"Check holy water progress and remaining materials in your quest log."
    end
    local stone=verifiedMixedItem(live,227690,1,"Necrotic Runestone")
    local tooth=verifiedMixedItem(live,227687,1,"Orthas' Favorite Gold Tooth")
    if stone=="pending" and tooth=="pending" then return strat,"Collect the Necrotic Runestone from Maleki the Pallid in Stratholme." end
    if stone=="done" and tooth=="pending" then
        local ref=AT.ForeverSupplementalTurnInReferences
        local corpse=ref and ref[q.id] and ref[q.id][1]
        local zone=corpse and corpse[1]==1423 and corpse[5]==229018 and outdoor(corpse[1])==corpse[1] and corpse[1]
        -- The verified corpse is sufficient to open its area, not supply GPS
        -- for an unfinished ritual or infer that the quest is ready.
        return zone or nil,"Take the runestone to the Undercroft in Eastern Plaguelands."
    end
    return nil,"Check the Necromancy objectives in your quest log."
end
local function heldTrackState(q,allowAuto)
    if type(q)~="table" or not q.held or not positive(q.id) or q.journeyUnavailable or q.journeyFailed or q.waitingForWool or q.waitingForSilk
        or q.status~="In log" and q.status~="Turn in" then return end
    if q.status=="In log" and mixedDungeonQuests[q.id] then return end
    if characterAcceptances()[q.id]==false or type(AT.FocusQuestFromWorldMap)~="function"
        or not logIdentity(q.id) then return "unavailable" end
    return journeyNavigation(q,allowAuto)
end
local function trackHeld(q,allowAuto)
    if type(q)=="table" and positive(q.id) and (safe(Q and Q.IsFailed,q.id)==true
        or not logIdentity(q.id,true)) then return false,"unavailable" end
    local state=heldTrackState(q,allowAuto)
    if state=="active" then return true,"active" end
    if state~="available" then return false,state end
    local success=safe(AT.FocusQuestFromWorldMap,q.id)==true
    if success and guide then selectGuideQuest(guide,q) end
    if render then render() end
    return success,success and "active" or "unavailable"
end
local function outdoorForPlayer()
    local raw=safe(M and M.GetBestMapForUnit,"player")
    local normalized=outdoor(raw)
    if normalized and safe(IsIndoors)~=true and safe(IsInInstance)~=true then return normalized end
end
-- An exact held courier step may have no objective row or native waypoint.
-- The verified recipient supplies a chart preview, not GPS coordinates.
function AT.GetLevelGuideLoreTravelChart(q)
    local id=field(q,"id")
    if (id~=1152 and id~=6627 and id~=1159 and id~=6628 and id~=1394) or not q.held or q.status~="In log"
        or characterAcceptances()[id]==false or not logIdentity(id,true)
        or safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true
        or safe(UnitFactionGroup,"player")~="Horde" or safe(IsInInstance)~=false then return end
    local chart=safe(Q and Q.GetQuestUiMapID,id,false)
    local objectives=safe(Q and Q.GetQuestObjectives,id)
    if (chart==1441 or chart==1442 or ((id==1159 or id==6628 or id==1394) and chart==1458)) and plain(objectives) and type(objectives)=="table" and #objectives==0 then
        local state=safe(Q and Q.ReadyForTurnIn,id)
        if state~=true and state~=1 then
            if id==1159 or id==6628 then
                if field(mapInfo(1458),"mapType")==2 then
                    return 1458,id==1159 and "Find Parqual Fintallas in Undercity."
                        or "Answer Parqual Fintallas's question about the Beginnings of the Undead Threat, then speak to him again in Undercity."
                end
            elseif id==1394 then
                if outdoor(1441)==1441 then return 1441,"Speak to Dorn Plainstalker in Thousand Needles." end
            elseif outdoor(1442)==1442 then
                return 1442,id==6627 and "Answer Braug Dimspirit's question about Legacy of the Aspects, then speak to him again in Stonetalon Mountains."
                    or "Find Braug Dimspirit near Talondeep Path on the Stonetalon Mountains side of the tunnel to Ashenvale."
            end
        end
    end
end
readyJourneyReference=function(id,viewMap,lookup)
    local fn=AT.GetReadyQuestTurnInPoint
    if type(fn)~="function" then return end
    local ok,m,x,y,name,_,approx=pcall(fn,id,viewMap,lookup)
    if ok and positive(m) then
        -- The sixth return marks a display-only reference, not a route
        -- endpoint. Non-readable or unexpected flags cannot authorize GPS.
        return m,x,y,plain(approx) and (approx==nil or approx==false),name
    end
end
local function namedReadyBrowseMap(id)
    local area,recipient=safe(AT.GetReadyQuestTurnInArea,id)
    if not (validName(area) and validName(recipient)) then return end
    local faction=safe(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    local db=AT.NQTDB
    local m
    for _,r in ipairs(db and db.TurnIns and db.TurnIns[id] or {}) do
        if (r[4]==1 or r[4]==2) and (r[6]==0 or side and r[6]==side) and r[7]==recipient and positive(r[1]) then
            -- This shares the exact recipient and explicitly recorded area.
            -- We return only its chart, never the historical point.
            if m and m~=r[1] then return end
            m=r[1]
        end
    end
    return m
end
-- Neither this resolver nor opening a map sets/clears a native pin.
local function journeyDestination(q,status)
    if type(q)~="table" or not positive(q.id) then return end
    local map=outdoorForPlayer()
    if not map then return end
    if status=="turn_in" and q.held then
        local m,x,y,routeEligible,name=readyJourneyReference(q.id,map)
        if positive(m) and positive(q.journeyTurnInMap) and m~=q.journeyTurnInMap then return end
        if q.journeyDialogActor then
            local dialogMap,actor=nativeTurnInChart(q.id)
            if dialogMap and (m~=dialogMap or not validName(name) or lower(name)~=lower(actor)) then return end
        end
        if routeEligible and outdoor(m) and validPoint(x,y) then return m,x,y end
    elseif status=="objectives" and q.held then
        if mixedDungeonQuests[q.id] then return end
        if q.journeyLocalObjectiveMap then
            return exactLocalHeldObjective(q.id,map)
        end
        local queryMap=positive(q.journeyMap) and q.journeyMap or map
        local offZone
        local function pendingPoint(m,x,y)
            return validPoint(x,y) and safe(AT.IsCompletedNativeQuestObjectivePoint,q.id,m,x,y)~=true
        end
        local function onMap(m)
            if not outdoor(m) then return end
            local x,y=safe(AT.GetNativeQuestRoutePointForMap,q.id,m)
            if pendingPoint(m,x,y) then return m,x,y end
            x,y=safe(Q and Q.GetNextWaypointForMap,q.id,m)
            if pendingPoint(m,x,y) then return m,x,y end
            local spots,near=safe(AT.GetObservedQuestObjectiveSpots,q.id,m,m==map)
            if m==map then offZone=near end
            for _,p in ipairs(type(spots)=="table" and spots or {}) do
                if type(p)=="table" and p[1]==m and pendingPoint(m,p[2],p[3]) then return m,p[2],p[3] end
            end
        end
        local m,x,y=onMap(queryMap)
        if not m and queryMap~=map then m,x,y=onMap(map) end
        if m then return m,x,y end
        -- An explicitly selected held step can use the routing engine's
        -- exact cross-chart objective evidence. Do not pick a single map
        -- pin from competing locations or infer one from its catalog zone.
        local candidates=safe(AT.GetNearbyObservedQuestObjectiveSpots,map,offZone)
        local pending
        for _,p in ipairs(type(candidates)=="table" and candidates or {}) do
            if type(p)=="table" and positive(p[1]) and outdoor(p[1])==p[1] and pendingPoint(p[1],p[2],p[3]) then
                if pending then return end
                pending=p
            end
        end
        if pending then return pending[1],pending[2],pending[3] end
    elseif status=="pick_up" and q.confirmed and not q.held and q.status=="Pick up" then
        local g=q.giver
        if g and not g.pickup and not g.startReference and not g.displayOnly
            and (positive(g.entity) or g.nativeStart and q.journeyOffers)
            and outdoor(g.map)==map and validPoint(g.x,g.y) then return g.map,g.x,g.y end
    end
end
-- Browse uses the same provenance as Journey, but never claims tracking.
-- Keep approximate hand-ins chart-only; the last objective is not a
-- substitute for a missing turn-in destination.
local function heldBrowseLocation(q,status,dialogMap,dialogActor)
    local turnIn=status=="turn_in" or status==nil and q.status=="Turn in"
    local m,x,y,exact,name
    if not turnIn then
        local lore=AT.GetLevelGuideLoreTravelChart(q)
        if lore then return lore,nil,lore==1458 and "Objective area: Undercity" or lore==1441 and "Objective area: Thousand Needles" or "Objective area: Stonetalon Mountains" end
        local scoped,chart,caption=verifiedDungeonLeg(q)
        if scoped then return chart,nil,caption end
        if q.journeyWingMap~=nil then return positive(q.journeyWingMap) and q.journeyWingMap or nil end
    end
    if turnIn then
        if status==nil and q.journeyDialogActor then dialogMap,dialogActor=nativeTurnInChart(q.id) end
        m,x,y,exact,name=readyJourneyReference(q.id,dialogMap or outdoorForPlayer() or q.journeyMap)
        if dialogMap and (m~=dialogMap or not exact or not validName(name) or lower(name)~=lower(dialogActor)) then
            local area=field(mapInfo(dialogMap),"name")
            return dialogMap,nil,"Turn in to "..dialogActor..(validName(area) and (" in "..area) or "")
        end
        m=m or namedReadyBrowseMap(q.id)
        if positive(m) and positive(q.journeyTurnInMap) and m~=q.journeyTurnInMap then
            return nil,nil,"Turn in location not verified"
        end
    elseif mixedDungeonQuests[q.id] then
        local chart,caption=mixedDungeonObjective(q)
        return chart,nil,caption
    elseif q.journeyAlternateEntrance~=nil then
        -- A chart-only preview must not substitute the primary dungeon's
        -- outdoor point when the user is working in a different instance.
        m=q.journeyBrowseMap or q.journeyAlternateEntrance
    else
        m,x,y=journeyDestination(q,"objectives")
        exact=m~=nil
        m=m or q.journeyBrowseMap or q.journeyMap
    end
    local kind=turnIn and "Turn in" or "Objective"
    if positive(m) then
        if exact and validPoint(x,y) then
            local caption=turnIn and validName(name) and name or kind
            return m,{map=m,x=x,y=y,name=caption,phase=turnIn and "turn_in" or "objectives"}
        end
        local zone=field(mapInfo(m),"name")
        return m,nil,validName(zone) and (kind.." area: "..zone) or (kind.." location not verified")
    end
    return nil,nil,kind.." location not verified"
end
-- Reuse the already checked quest phase labels. In particular a
-- mixed dungeon quest may require outdoor work rather than entering.
function AT.GetLevelGuideDungeonSubstep(q)
    if not (q and q.held and q.status=="In log" and not q.journeyFailed and not q.journeyUnavailable) then return end
    if mixedDungeonQuests[q.id] then
        local m,caption=mixedDungeonObjective(q)
        return {map=m,text=caption,resolveBeforeEntry=true}
    end
    local scoped,m,caption,progress=verifiedDungeonLeg(q)
    if scoped then return {map=m,text=caption,resolveBeforeEntry=not m,done=progress=="done"} end
    if q.journeyWingMap==false then
        return {text="Check the quest's dungeon wing before entering.",resolveBeforeEntry=true}
    end
end
function AT.GetLevelGuideJourneyTrackState(q,status)
    if status=="objectives" or status=="turn_in" then
        local state=heldTrackState(q,true) or "unavailable"
        if state~="available" and state~="active" then return state end
        return journeyDestination(q,status) and state or "unverified"
    elseif status=="pick_up" and type(q)=="table" and q.confirmed and not q.held and q.status=="Pick up" and positive(q.id) then
        if characterAcceptances()[q.id]~=nil then return "unavailable" end
        local state=journeyNavigation(q,true)
        if state~="available" then return state end
        if trackedGiver then return trackedGiver.id==q.id and not trackedGiver.native and "active" or "other" end
    else return "unavailable" end
    return journeyDestination(q,status) and "available" or "unverified"
end
-- Resolve a passive chart using the current quest phase. Pickup callers
-- supply the chart of their independently verified offer; it may differ
-- from both the ranked area and the catalog's original giver location.
local function noRankedPOIs() end
function AT.GetLevelGuideReadyHandoff(q,origin,snapshot,includeReadyChart,allowDisplayObject)
    if type(q)~="table" or not positive(q.id) or not q.held or q.status~="Turn in"
        or not positive(origin) or safe(IsInInstance)==true then return end
    if q.journeyDialogActor then
        if q.journeyTurnInMap==origin and outdoor(origin)==origin and validName(q.journeyDialogActor) then
            return origin,q.journeyDialogActor
        end
        return
    end
    if AT.IsLevelGuideClueQuest(q.id) then
        local map,actor=AT.GetLevelGuideClueHandoff(q.id)
        if map and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==map)
            and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor) then return map,actor end
        return
    end
    -- A handoff needs a verified recipient and outdoor chart, never the
    -- previous objective zone or a generic waypoint. Consume only POIs
    -- already read by the census, not another map or walking search.
    local lookup=snapshot and snapshot.capturedPOIs or noRankedPOIs
    if includeReadyChart and snapshot and snapshot.capturedReadyPOIs then
        lookup=function(map) return snapshot.capturedReadyPOIs(map,q.id) end
    end
    local m,x,y,exact,recipient=readyJourneyReference(q.id,origin,lookup)
    -- The current guide step and the cached point must agree on the chart.
    if positive(m) and positive(q.journeyTurnInMap) and m~=q.journeyTurnInMap then return end
    if positive(m) and outdoor(m)==m and validName(recipient) and exact and validPoint(x,y) then return m,recipient,x,y end
    -- A verified shared chest area is enough for a passive chart preview.
    -- It never supplies XP proximity, coordinates, or a walking target.
    if allowDisplayObject and q.id==2882 then
        local area,name,clickable=safe(AT.GetReadyQuestTurnInArea,q.id)
        local chart=namedReadyBrowseMap(q.id)
        if validName(area) and validName(name) and clickable==false and positive(chart) and outdoor(chart)==chart then return chart,name end
    end
    if not (positive(m) and outdoor(m)==m and validName(recipient)) then return end
    -- An independently verified stationary recipient can give a chart
    -- even when no native pin is loaded. Never return its reference XY.
    local faction=safe(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side then return end
    local npc
    local function corroborate(pack)
        for _,r in ipairs(pack and pack[q.id] or {}) do
            if r[6]==0 or r[6]==side then
                if r[1]~=m or r[4]~=1 or not positive(r[5]) or r[7]~=recipient
                    or npc and npc~=r[5] then return false end
                npc=r[5]
            end
        end
        return true
    end
    if corroborate(AT.ForeverVerifiedEndpointReferences) and corroborate(AT.ForeverSupplementalTurnInReferences)
        and npc then return m,recipient end
end
-- A ready row gets a map button only for a verified chart, never for
-- its earlier objective/giver chart. Redraw uses the captured census.
function AT.GetLevelGuideJourneyReadyPreviewMap(q,snapshot)
    if type(q)~="table" or not positive(q.id) or not q.held or q.status~="Turn in" then return end
    if validName(q.journeyDialogActor) and positive(q.journeyTurnInMap) then return q.journeyTurnInMap end
    if AT.IsLevelGuideClueQuest(q.id) then return (AT.GetLevelGuideReadyHandoff(q,snapshot and snapshot.currentMap or q.journeyMap)) end
    local chart=readyJourneyReference(q.id,snapshot and snapshot.currentMap or q.journeyMap,
        snapshot and snapshot.capturedPOIs or noRankedPOIs) or namedReadyBrowseMap(q.id)
    if positive(chart) and positive(q.journeyTurnInMap) and chart~=q.journeyTurnInMap then return end
    return chart
end
function AT.GetLevelGuideRankedStepMap(q,status,offerMap,snapshot,placeKind)
    if type(q)~="table" or not positive(q.id) or not q.confirmed then return end
    if status=="pick_up" then
        if q.status=="Pick up" and not q.held and not q.journeyCarriedStartItem and positive(offerMap) then return offerMap end
    elseif q.held and status=="turn_in" then
        if positive(q.journeyTurnInMap) then return q.journeyTurnInMap end
        if positive(q.journeyRankedReadyMap) then return q.journeyRankedReadyMap end
        -- Reuse the current census's POIs; rendering never starts another
        -- map scan. A verified named recipient may supply a chart only.
        return readyJourneyReference(q.id,snapshot and snapshot.currentMap or q.journeyMap,
            snapshot and snapshot.capturedPOIs or noRankedPOIs) or namedReadyBrowseMap(q.id)
    elseif q.held and status=="objectives" then
        local lore=AT.GetLevelGuideLoreTravelChart(q)
        if lore then return lore end
        if q.id==1654 then
            local scoped,chart=verifiedDungeonLeg(q)
            if scoped then return chart end
        end
        if q.journeyWingMap~=nil then return positive(q.journeyWingMap) and q.journeyWingMap or nil end
        if mixedDungeonQuests[q.id] then local chart=mixedDungeonObjective(q);return chart end
        -- A catalog/quest chart can be the pickup or return area. Use
        -- the same exact unfinished outdoor point as Journey and Browse,
        -- rather than losing it when the player switches to Best Areas.
        -- Dungeon previews keep their native art chart, never an entrance
        -- inferred from the outdoor objective resolver.
        if placeKind=="zone" then
            local map=journeyDestination(q,"objectives")
            if map or q.journeyLocalObjectiveMap then return map end
        end
        return q.journeyBrowseMap or q.journeyNativeMap
    end
end
-- Journey's stale Map callback must still point to the same unfinished part.
function AT.IsLevelGuideSplitDungeonStepCurrent(q)
    if type(q)~="table" or type(q.journeySplitDungeonProgress)~="table" or q.status~="In log" then return end
    local place=q.journeySplitDungeonID
    if q.journeySplitDungeonProgress[place]~=true then return false end
    local data=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q.id]
    local live=safe(Q and Q.GetQuestObjectives,q.id)
    local now=splitDungeonProgress(q.id,data,live)
    return type(now)=="table" and now[place]==true
end

-- The Follow sheet only opens charts backed by this exact held phase.
-- In particular a catalog/pickup chart is not an objective destination
-- and the earlier objective chart is not a hand-in witness.
-- A single floor-sensitive outdoor quest with verified stock objective
-- and terrain signatures. This scope cannot create an entrance pin, add a
-- floor connector, change navigation ownership or acknowledge quest credit.
function AT.GetLevelingFollowTerrainStep(q,phase,snapshot)
    if field(q,"id")~=10 or not q.held or not q.confirmed or q.journeyFailed or q.journeyUnavailable
        or not snapshot or snapshot.currentMap~=1446 or safe(IsInInstance)~=false
        or characterAcceptances()[10]==false or not logIdentity(10,true)
        or safe(Q and Q.IsQuestDisabledForSession,10)==true or safe(Q and Q.IsFailed,10)==true then return end
    local _,build=safe(GetBuildInfo)
    local locale=safe(GetLocale)
    if (build~="71139" and build~="71309" and build~="71346") or (locale~="enUS" and locale~="enGB") then return end
    local map=safe(M and M.GetBestMapForUnit,"player")
    if outdoor(map)~=1446 then return end
    local zone=field(mapInfo(1446),"name")
    if not validName(zone) then return end
    local stock=safe(Q and Q.GetQuestObjectives,10)
    if type(stock)~="table" or #stock~=1 then return end
    local row=stock[1]
    local item,objective=field(row,"itemID"),field(row,"objectiveID")
    local function agrees(value,expected)
        return plain(value) and (value==nil or value==expected)
    end
    -- Optional native columns are not a license for conflicting or secret
    -- values. At least the exact item or the exact objective must be visible.
    if type(row)~="table" or not plain(row) or not agrees(row.itemID,8593) or not agrees(row.objectiveID,380049)
        or item~=8593 and objective~=380049 or field(row,"type")~="item" or field(row,"numRequired")~=1 then return end
    local have,done=field(row,"numFulfilled"),field(row,"finished")
    local pending=have==0 and done==false
    local complete=have==1 and done==true
    if not pending and not complete then return end
    local indoor=safe(IsIndoors)
    local sub=safe(GetSubZoneText)
    local area=safe(M and M.GetAreaInfo,981)  -- AreaTable ID, never used as a UI map ID.
    area=validName(area) and area or "The Gaping Chasm"
    local inside=indoor==true and validName(sub) and key(sub)==key(area)
    local ready=safe(Q and Q.ReadyForTurnIn,10)
    if complete and phase=="turn_in" and (ready==true or ready==1) then
        if not inside then return end  -- rejoin the ordinary proven hand-in map once outside
        local chart,actor=AT.GetLevelGuideReadyHandoff(q,1446,snapshot,true,true)
        local named=chart==1446 and actor=="Senior Surveyor Fizzledowser"
        return {title="Exit for hand-in",
            text=named and ("Leave the Gaping Chasm, then return to "..actor.." in Gadgetzan.")
                or "Leave the Gaping Chasm, then check the quest log for your recipient.",
            note="No verified walking route inside the cave."}
    end
    if complete and phase=="objectives" and ready~=true and ready~=1 then
        return {title="Gear collected",text="The surveying gear is collected. Wait for the game to confirm the hand-in.",
            note="The previous objective map has been retired."}
    end
    if not pending or phase~="objectives" or q.status~="In log" or ready==true or ready==1 then return end
    if inside then
        return {title="Search the cave",text="Find Scrimshank's Surveying Gear inside the Gaping Chasm.\n\nSurveying Gear  0/1",
            note="No verified walking route for this cave floor."}
    end
    if indoor~=false then return end  -- an unrelated or unreadable interior is not the Gaping Chasm
    local x,y=safe(Q and Q.GetNextWaypointForMap,10,1446)
    local verified=outdoor(safe(Q and Q.GetQuestUiMapID,10,false))==1446 and validPoint(x,y)
        and (abs(x-.5596)<=.003 and abs(y-.7124)<=.003
            or abs(x-.56)<=.003 and (abs(y-.7116)<=.003 or abs(y-.7121)<=.003))
    local onStaging=false
    local state,tracked=safe(AT.GetQuestRouteStatus)
    if verified and state=="cave_staging" and tracked==10 then
        -- No arrival based on a stale painted route or a manual waypoint.
        -- Reuse the production signed anchor and its own 0.24-yard rule.
        local anchor=safe(AT.GetScrimshankStagingTarget,10,1446)
        local point=safe(M and M.GetPlayerMapPosition,1446,"player")
        local px,py
        if point then px,py=safe(function() return point:GetXY() end) end
        local w,h=safe(M and M.GetMapWorldSize,1446)
        if field(anchor,"map")==1446 and validPoint(anchor.x,anchor.y) and validPoint(px,py)
            and positive(w) and positive(h) then
            onStaging=((px-anchor.x)*w)^2+((py-anchor.y)*h)^2<=.24^2
        end
    end
    return {title=onStaging and "Outdoor route ends here" or "Cave approach",
        text=onStaging and "Look for the Gaping Chasm entrance from this outdoor staging area. Find the surveying gear inside."
            or "Head to the Gaping Chasm southeast of Gadgetzan. Find the surveying gear inside the cave.",
        note=verified and "Surface map only. No cave-floor route verified." or "The game has not confirmed the area map.",
        button="Area map",
        -- XY is only the signed native token for checking click freshness;
        -- no new map marker, pin, inferred cave floor, or route coordinates.
        preview=verified and {id=10,phase="objectives",map=1446,zone=zone,x=x,y=y,
            terrain=onStaging and "staging" or "outside"} or nil}
end

-- The existing Lore proof also supports a passive Guide card crossing
-- the outdoor/Undercity boundary. Do not loosen any ordinary objective,
-- route, pin, or hand-in resolver to accept capitals as outdoor geometry.
function AT.GetLevelGuideFollowLoreStep(q,phase,snapshot)
    local id=field(q,"id")
    if (id~=1159 and id~=1394) or phase~="objectives" or not q.confirmed or not snapshot
        or q.journeyUnavailable or q.journeyFailed or safe(IsInInstance)~=false then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local here=AT.GetLevelGuidePlayerZoneChart(safe(M and M.GetBestMapForUnit,"player"))
    if not (here and here==snapshot.currentMap and (here==1458 or outdoor(here)==here and safe(IsIndoors)~=true)) then return end
    local chart,instruction=AT.GetLevelGuideLoreTravelChart(q)
    local zone=field(mapInfo(chart),"name")
    if not validName(instruction) or not validName(zone) or #zone>84 or zone:find("[|%c]") then return end
    local arrived=here==chart
    return {title=arrived and "Speak to the recipient" or "Travel to "..zone,
        text=instruction,
        note=arrived and ("You're in "..zone.." / Area map only.") or "Area map only. No verified walking route.",
        button="Area map",
        preview={id=id,phase=phase,map=chart,zone=zone,terrain=arrived and "lore_arrived" or "lore_travel"}}
end

function AT.GetLevelGuideFollowHeldMapProof(q,phase,snapshot)
    if type(q)~="table" or not positive(q.id) or not q.held or not q.confirmed
        or q.journeyFailed or q.journeyUnavailable or not snapshot or not positive(snapshot.currentMap)
        or outdoorForPlayer()~=snapshot.currentMap
        or not logIdentity(q.id,true) or characterAcceptances()[q.id]==false
        or safe(Q and Q.IsQuestDisabledForSession,q.id)==true or safe(Q and Q.IsFailed,q.id)==true then return end
    local chart,x,y,actor
    if phase=="objectives" and q.status=="In log" then
        chart,x,y=journeyDestination(q,phase)
        if not (positive(chart) and validPoint(x,y)) then
            chart,x,y=AT.GetLevelGuideLoreTravelChart(q),nil,nil
        end
    elseif phase=="turn_in" and q.status=="Turn in" then
        chart,actor,x,y=AT.GetLevelGuideReadyHandoff(q,snapshot.currentMap,snapshot,true,true)
        if not validName(actor) then return end
    end
    local info=positive(chart) and mapInfo(chart)
    local name,kind=field(info,"name"),field(info,"mapType")
    if not validName(name) or (kind~=2 and kind~=3) then return end
    -- Any exact XY is returned only for proof reconciliation. This helper
    -- neither draws a new marker nor starts navigation.
    return {id=q.id,phase=phase,map=chart,zone=name,actor=actor,
        x=validPoint(x,y) and x or nil,y=validPoint(x,y) and y or nil}
end

-- The actual open hand-in UI is stronger than a lagging ready bit.
-- No cached actor, old panel, coordinates or permission to interact.
function AT.GetLevelGuideFollowHandInDialog(q,snapshot,rewardScene)
    if type(q)~="table" or not positive(q.id) or not q.held or not q.confirmed
        or q.journeyFailed or q.journeyUnavailable or not snapshot or not positive(snapshot.currentMap)
        or safe(IsInInstance)~=false or not logIdentity(q.id,true) or characterAcceptances()[q.id]==false
        or safe(Q and Q.IsQuestDisabledForSession,q.id)==true or safe(Q and Q.IsFailed,q.id)==true then return end
    local map,actor,stage=nativeTurnInChart(q.id)
    if map==snapshot.currentMap and outdoorForPlayer()==map and validName(actor)
        and (not q.journeyDialogActor or q.journeyDialogActor==actor) then
        if stage~="reward" then return actor,stage end
        if rewardScene==false then return end
        -- Read only the stock in-person reward template, never an offer,
        -- quest-log detail or a different MapQuestInfoRewardsFrame.
        local pane,rewards,child,complete=_G.QuestInfoFrame,_G.QuestInfoRewardsFrame,
            _G.QuestRewardScrollChildFrame,_G.QuestFrameCompleteQuestButton
        if not (pane and rewards and child and complete)
            or field(pane,"chooseItems")~=true or field(pane,"acceptButton")~=complete
            or field(pane,"questLog")==true or field(pane,"mapView")==true or field(pane,"rewardsFrame")~=rewards
            or safe(rewards.GetParent,rewards)~=child or safe(rewards.IsVisible,rewards)~=true then return actor,stage end
        local n,selected=safe(GetNumQuestChoices),field(pane,"itemChoice")
        if not (number(n) and n>=2 and n<=16 and n==floor(n)
            and number(selected) and selected>=0 and selected<=n and selected==floor(selected)) then return actor,stage end
        return actor,stage,selected==0 and "choose" or "selected"
    end
end

-- A positively blocked, exact native hand-in is not hand-in readiness.
-- Read only requirements the stock progress panel itself can show.
function AT.GetLevelGuideFollowBlockedProgress(q,snapshot,scene)
    local qid=field(q,"id")
    if scene~=true or not positive(qid) or not q.held or not q.confirmed or q.journeyFailed or q.journeyUnavailable
        or not snapshot or not positive(snapshot.currentMap) or outdoorForPlayer()~=snapshot.currentMap
        or safe(IsInInstance)~=false or characterAcceptances()[qid]==false or not logIdentity(qid,true)
        or safe(Q and Q.IsQuestDisabledForSession,qid)==true or safe(Q and Q.IsFailed,qid)==true then return end
    local pane,button,reward=_G.QuestFrameProgressPanel,_G.QuestFrameCompleteButton,_G.QuestFrameRewardPanel
    local function actorInBlockedPane()
        if safe(pane and pane.IsVisible,pane)~=true or safe(button and button.IsVisible,button)~=true
            or safe(reward and reward.IsVisible,reward)==true or safe(GetQuestID)~=qid
            or safe(UnitExists,"questnpc")~=true or safe(UnitIsPlayer,"questnpc")~=false then return end
        local ready,actor=safe(IsQuestCompletable),safe(UnitName,"questnpc")
        if (ready==false or ready==0) and validName(actor)
            and (not q.journeyDialogActor or q.journeyDialogActor==actor) then return actor end
    end
    local actor=actorInBlockedPane()
    if not actor then return end
    local n=safe(GetNumQuestItems)
    if not (positive(n) and n<=12 and n==floor(n)
        and safe(C_QuestOffer and C_QuestOffer.GetHideRequiredItems)==false) then return actor end
    local nativeRows=safe(Q and Q.GetQuestObjectives,qid)
    local recorded=field(field(AT.ForeverLevelGuideQuests,qid),10)
    local function belongs(item,required)
        local size=type(nativeRows)=="table" and #nativeRows or 0
        if size>12 then return false end
        local seen=0
        for i=1,size do
            local row=nativeRows[i]
            if field(row,"type")=="item" and field(row,"itemID")==item then
                if field(row,"numRequired")~=required then return false end
                seen=seen+1
            end
        end
        if seen>0 then return seen==1 end
        if type(recorded)=="table" and #recorded<=12 then
            for _,row in ipairs(recorded) do
                if field(row,1)==2 and field(row,2)==item and field(row,3)==required then return true end
            end
        end
        return false
    end
    local byItem,ordered={},{}
    for i=1,n do
        local hidden=safe(IsQuestItemHidden,i)
        if hidden==false or hidden==0 then
            local name,_,required=safe(GetQuestItemInfo,"required",i)
            local link=safe(GetQuestItemLink,"required",i)
            if validName(name) and #name<=120 and not name:find("[|%c]") and name:find("%S")
                and positive(required) and required<=2147483647 and required==floor(required)
                and type(link)=="string" and #link<=1024 and link:find("|Hitem:",1,true) then
                local item=safe(C_Item and C_Item.GetItemInfoInstant,link)
                if positive(item) and item==floor(item) and belongs(item,required) then
                    if byItem[item] then byItem[item].duplicate=true
                    else
                        local row={id=item,name=name,required=required}
                        byItem[item]=row;ordered[#ordered+1]=row
                    end
                end
            end
        end
    end
    local missing,trackBags={},false
    for _,row in ipairs(ordered) do
        if not row.duplicate then
            local count=safe(C_Item and C_Item.GetItemCount,row.id,false,false,false,false)
            if number(count) and count>=0 and count==floor(count) then
                trackBags=true
                if count<row.required then row.have=count;missing[#missing+1]=row end
            end
        end
    end
    if actorInBlockedPane()==actor and outdoorForPlayer()==snapshot.currentMap then return actor,missing,trackBags end
end

local function heldGuideLivePhase(quest,status)
    local held,row=logIdentity(quest,true)
    if not held then return end
    local dialogMap,dialogActor=nativeTurnInChart(quest)
    local ready=safe(Q and Q.ReadyForTurnIn,quest)
    local marker=field(row,"isComplete")
    local cachedReady=marker==true or marker==1 or safe(AT.IsQuestReadyForTurnIn,quest)==true
    -- Reconcile a stale ready bit for both Map click phases. A coherent
    -- incomplete objective plus an explicit native negative is stronger
    -- than the cached marker, but never overrides a fresh turn-in dialog.
    local notReady=not dialogMap and (ready==false or ready==0) and (status=="turn_in" or cachedReady)
        and coherentIncompleteObjective(quest)
    if notReady then
        status="objectives"
    elseif dialogMap or ready==true or ready==1 or cachedReady then
        status="turn_in"
    elseif row and plain(row.isComplete) or ready==false or ready==0 then
        status="objectives"
    elseif status~="objectives" then return end
    return status,dialogMap,dialogActor
end
function AT.ViewLevelGuideJourneyStep(q,status,expectedChart,requirePhase)
    if type(q)~="table" or not positive(q.id) or characterAcceptances()[q.id]==false then return false end
    if safe(Q and Q.IsQuestDisabledForSession,q.id)==true then return false end
    local expectedPhase=(expectedChart or requirePhase) and status
    if not q.held and (q.journeyCarriedStartItem or characterAcceptances()[q.id] or logIdentity(q.id)) then return false end
    if (completionFlag(q.id)==true or AT.char and AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[q.id]==true)
        and not (q.held and q.journeyActiveRepeat and AT.IsLevelGuideActiveRepeat(q.id)) then
        return false
    end
    if q.held then
        if q.journeyFailed or safe(Q and Q.IsFailed,q.id)==true then return false end
        -- UI rows may outlive a turn-in or readiness change until the next
        -- coalesced redraw. Check the exact held row without reloading the world.
        local dialogMap,dialogActor
        status,dialogMap,dialogActor=heldGuideLivePhase(q.id,status)
        if not status then return false end
        if expectedPhase and expectedPhase~=status then return false,"phase_changed" end
        if expectedChart then
            if status=="objectives" and (((q.id==1152 or q.id==6627) and expectedChart==1442)
                or ((q.id==1159 or q.id==6628) and expectedChart==1458) or (q.id==1394 and expectedChart==1441))
                and AT.GetLevelGuideLoreTravelChart(q)~=expectedChart then return false end
            -- The chart on a rendered area card is not itself proof that a
            -- cross-chart objective is still available at the time of click.
            if status=="objectives" and q.journeyLocalObjectiveMap then
                local map=journeyDestination(q,status)
                if map~=expectedChart or map~=q.journeyLocalObjectiveMap then return false end
            end
            if status=="objectives" and mixedDungeonQuests[q.id] then
                local chart=mixedDungeonObjective(q);if chart~=expectedChart then return false end
            end
            if dialogMap and expectedChart~=dialogMap then return false end
            if status=="turn_in" and not dialogMap then
                -- The button may survive a fresh native POI on another chart.
                -- A chart-only preview is still valid when the client has
                -- no current exact point, but never override a new exact one.
                local liveChart,x,y,exact,actor=readyJourneyReference(q.id,outdoorForPlayer())
                if positive(liveChart) and liveChart~=expectedChart and outdoor(liveChart)==liveChart
                    and exact and validPoint(x,y) and validName(actor) then
                    return false,"phase_changed"
                end
            end
            return openMap(expectedChart)
        end
        if status=="objectives" and q.journeyLocalObjectiveMap then
            -- A stale "local work" control cannot fall through to the
            -- unrelated catalog chart when its live credit disappears.
            local map=journeyDestination(q,status)
            return map==q.journeyLocalObjectiveMap and openMap(map) or false
        end
        return openMap(heldBrowseLocation(q,status,dialogMap,dialogActor))
    end
    if status=="turn_in" then return false end
    -- The ranked caller has just rechecked the exact start, quest and
    -- acceptance capacity together. Don't substitute a remembered giver.
    if expectedChart then
        return status=="pick_up" and q.confirmed and q.status=="Pick up" and openMap(expectedChart) or false
    end
    local map=journeyDestination(q,status) or q.giver and q.giver.map
        or status=="pick_up" and q.journeyOfferMap or q.journeyMap
    if not positive(map) then return false end
    return openMap(map)
end
-- The dungeon is where the work happens, not evidence of where to pick
-- up its quest. Reuse the same bounded native offer census as the atlas;
-- a historical giver or a live dialogue alone does not prove XY.
function AT.GetDungeonBrowsePickupProof(q,place,result)
    if not (q and positive(q.id) and not q.held and not q.locked and not q.dungeonNeedsPrior
        and not q.journeyUnavailable and not q.journeyFailed and place and place.kind=="dungeon") then return end
    local g=q.giver
    local function proof(kind,map,method,actor,x,y,entity,actorEvidence)
        return {id=q.id,place=place.id,kind=kind,map=map,method=method,actor=actor,x=x,y=y,entity=entity,actorEvidence=actorEvidence,
            owner=AT.char,guid=safe(UnitGUID,"player")}
    end
    if not q.confirmed then
        if q.status=="Recorded start" and positive(field(g,"map")) and validName(field(mapInfo(g.map),"name")) then
            return proof("lead",g.map,"recorded",g.name,nil,nil,g.entity)
        end
        return
    end
    if q.status~="Pick up" or field(g,"carried") or type(q.journeyOffers)~="table" then return end
    local candidate,weight,ambiguous
    for key,method in pairs(q.journeyOffers) do
        local point=field(q.levelingOfferPoints,key)
        local chart=field(point,"map") or (type(key)=="string" and tonumber(key:match("^zone:(%d+)$")))
        if positive(chart) and field(mapInfo(chart),"name") then
            local live=method=="gossip" or method=="greeting" or method=="detail"
            local actor,actorEvidence,catalogEntity=AT.GetLevelGuideOfferActor(q,key)
            local x,y=field(point,"x"),field(point,"y")
            local sameActor=validName(actor) and (not live or actor==q.journeyLiveOfferActor)
            local exact=sameActor and validPoint(x,y)
            local tested=live and chart==result.currentMap and validName(q.journeyLiveOfferActor)
                or method=="map_offer"
            if tested then
                local rank=(chart==result.currentMap and 4 or 0)+(exact and 2 or 0)+(live and 1 or 0)
                if not weight or rank>weight then
                    local e=live and q.journeyLiveOfferEntity or exact and catalogEntity
                        or exact and field(g,"map")==chart and field(g,"name")==actor and field(g,"entity") or nil
                    candidate=proof(exact and "point" or "area",chart,method,
                        live and q.journeyLiveOfferActor or actor,exact and x or nil,exact and y or nil,e,
                        live and "dialog_actor" or actorEvidence)
                    weight,ambiguous=rank,false
                elseif rank==weight and chart~=candidate.map then ambiguous=true end
            end
        end
    end
    if not ambiguous then return candidate end
end
function AT.RefreshDungeonBrowsePickup(w,shown)
    if not (shown and w:IsShown() and w.mode=="dungeons" and shown.place==w.renderedPlaceID
        and shown.owner==AT.char and validName(shown.guid) and shown.guid==safe(UnitGUID,"player")
        and w:RefreshJourneyEvidence() and shown.owner==AT.char and shown.guid==safe(UnitGUID,"player")) then return end
    for _,p in ipairs(w.result.places or {}) do
        if p.id==shown.place then
            for _,q in ipairs(AT.GetDungeonGuideQuestList(p,w.hideHeld)) do
                if q.id==shown.id then
                    local fresh=AT.GetDungeonBrowsePickupProof(q,p,w.result)
                    if fresh and fresh.kind==shown.kind and fresh.map==shown.map and fresh.method==shown.method
                        and fresh.actor==shown.actor and fresh.entity==shown.entity and fresh.actorEvidence==shown.actorEvidence
                        and fresh.x==shown.x and fresh.y==shown.y then return fresh,q end
                    break
                end
            end
            break
        end
    end
end
function AT.ViewFreshLevelGuideBrowsePickup(result,placeID,pickup,chart)
    for _,place in ipairs(result.places or {}) do
        if place.id==placeID then
            for _,offer in ipairs(place.quests or {}) do
                if offer.id==pickup and not offer.held and not offer.journeyUnavailable and not offer.journeyFailed
                    and not offer.levelingReputationDelay and offer.giver and offer.giver.map==chart and validPoint(offer.giver.x,offer.giver.y) then
                    AT.ViewLevelGuideJourneyStep(offer,"pick_up",chart)
                    break
                end
            end
            break
        end
    end
end
function AT.TrackLevelGuideJourneyStep(q,status,isDungeon)
    local action=AT.GetLevelGuideJourneyTrackState(q,status)
    if action=="active" then return true,"active" end
    if action~="available" then return false,action end
    if status=="pick_up" then return AT.TrackLevelGuideGiver(q,true,isDungeon) end
    return trackHeld(q,true)
end
function AT.GetActiveLevelGuideObject()
    local g=trackedGiver
    return g and not g.pickup and g.object or nil
end
local function giverWaypointBlock()
    if safe(AT.HasPriorityWaypoint,true)==true or safe(AT.GetTownServiceWaypoint) then return "waypoint" end
    if trackedGiver and trackedGiver.native and sameWaypoint(trackedGiver) then return end
    local known=false
    if M and type(M.GetUserWaypoint)=="function" then
        local ok,pin=pcall(M.GetUserWaypoint)
        if not ok or not plain(pin) then return "unavailable" end
        if pin~=nil then return "waypoint" end
        known=true
    end
    if M and type(M.HasUserWaypoint)=="function" then
        local present=safe(M.HasUserWaypoint)
        if present==true then return "waypoint" end
        if present~=false then return "unavailable" end
        known=true
    end
    if M and type(M.SetUserWaypoint)=="function" and not known then return "unavailable" end
end
local function blockedGuidePickup(id)
    return characterAcceptances()[id]~=nil or logIdentity(id) or completionFlag(id)==true
        or AT.char and AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[id]==true
        or safe(Q and Q.IsQuestDisabledForSession,id)==true
end
function AT.TrackLevelGuideGiver(q,localOnly,isDungeon)
    if q and positive(q.id) and blockedGuidePickup(q.id) then return false end
    local g=q and q.status~="In log" and q.status~="Turn in" and q.giver
    if not g or g.displayOnly or not positive(g.map) or not validPoint(g.x,g.y) then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    if localOnly and trackedGiver then
        return trackedGiver.id==q.id and not trackedGiver.pickup and not trackedGiver.native or false
    end
    if trackedGiver and trackedGiver.id==q.id then stopGiver(true);return true end
    if not g.pickup and giverWaypointBlock() then return false end
    if trackedGiver and trackedGiver.native and sameWaypoint(trackedGiver) then safe(M and M.ClearUserWaypoint) end
    if g.pickup then
        trackedGiver={id=q.id,pickup=true,owner=safe(UnitGUID,"player")}
        if guide then
            selectGuideQuest(guide,q)
            guide.art.pinKey=nil
            guide.art.zoom=1
        end
        refreshRoute()
        if render then render() end
        return true
    end
    local pointAPI=_G.UiMapPoint or _G.MapPoint
    local native
    settingWaypoint=true
    if not localOnly and safe(M and M.CanSetUserWaypointOnMap,g.map)~=false then
        local point=safe(pointAPI and pointAPI.CreateFromCoordinates,g.map,g.x,g.y)
        if point and M and M.SetUserWaypoint then
            safe(M.SetUserWaypoint,point)
            native=sameWaypoint(g)
            if native then safe(C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint,true) end
        end
    end
    local owner=safe(UnitGUID,"player")
    trackedGiver={id=q.id,map=g.map,x=g.x,y=g.y,name=g.name,native=native,journey=localOnly==true,
        owner=owner,
        journeyDungeon=localOnly==true and isDungeon==true,
        journeyOwner=localOnly==true and owner or nil,
        object=not g.npc and positive(g.entity) and g.entity or nil,
        prior=safe(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID)}
    settingWaypoint=nil
    refreshRoute()
    if render then render() end
    return true
end
local function navigate(direction,which)
    local before=guide.areaOffset
    if which=="area" then guide.areaOffset=max(1,before+direction)
    else guide.questOffset=max(1,guide.questOffset+direction) end
    render()
    if which=="area" and guide.areaOffset~=before and guide.browseLayer:IsShown()
        and (guide.mode=="zones" or guide.mode=="dungeons") then
        local first=guide.areas[1]
        local who=safe(UnitGUID,"player")
        if first and first:IsShown() and first.place and validName(first.place.id) and validName(who) then
            guide.browseAreaScroll[guide.mode]={id=first.place.id,owner=AT.char,guid=who,
                selection=guide.selection,search=guide.search:GetText(),low=guide.low:GetText(),
                high=guide.high:GetText(),kind=guide.questKind}
        end
    end
end
local function guideWheel(frame,action)
    frame:EnableMouseWheel(true)
    if frame.SetPropagateMouseWheel then frame:SetPropagateMouseWheel(false) end
    frame:SetScript("OnMouseWheel",function(self,delta)
        if not guide or not guide:IsShown() or not plain(delta) or type(delta)~="number" or delta==0 then return end
        action(self,delta)
    end)
end
local function listWheel(which)
    return function(_,delta) navigate(delta>0 and -1 or 1,which) end
end
local badges={
    {"kill","Kill", "Interface\\Icons\\INV_Sword_04", {.92,.62,.43}},
    {"collect","Collect", "Interface\\Icons\\INV_Misc_Bag_10", {.53,.83,.76}},
    {"mixed","Mixed", "Interface\\Icons\\INV_Misc_Book_09", {.71,.64,.91}},
    {"other","Other", "Interface\\Icons\\INV_Misc_Map_01", {.68,.75,.92}},
}
local function suggestion(p)
    if not p then return "Pick a different area or adjust your filters." end
    if p.mix.turnin>0 then return ("Turn in %d quest%s first, then pick up the next batch."):format(p.mix.turnin,p.mix.turnin==1 and "" or "s") end
    if p.available>0 then return ("Start with %d quest%s ready to pick up."):format(p.available,p.available==1 and "" or "s") end
    if p.total>0 then return "Start with short quests; save slow drops for last." end
    return "No quests confirmed here. Check a quest giver or open the zone map."
end
local caption={kill="Kill",collect="Collect",mixed="Mixed",other="Other"}
local function rateLine(q)
    if q.lowRate then return ("  |  %d%% slowest known drop"):format(ceil(q.lowRate*100-1e-8)) end
    if q.unknown and (q.kind=="collect" or q.kind=="mixed") then return "  |  Drop rate unknown" end
    return ""
end
local requestedItems={}
local function nativeQuestDetail(q,field)
    if not positive(q) or safe(Q and Q.IsOnQuest,q)~=true then return end
    local db=AT.NQTDB
    local rows=db and db[field]
    return rows and rows[q]
end
local function objectiveItemName(id)
    local name=safe(C_Item and C_Item.GetItemNameByID,id) or safe(GetItemInfo,id)
        or ((safe(GetLocale)=="enUS" or safe(GetLocale)=="enGB")
            and (AT.ForeverQuestItemNames and AT.ForeverQuestItemNames[id]
                or AT.NQTDB and AT.NQTDB.CurrentColdQuestItemNames and AT.NQTDB.CurrentColdQuestItemNames[id]))
    if not name and not requestedItems[id] then
        requestedItems[id]=true;safe(C_Item and C_Item.RequestLoadItemDataByID,id)
    end
    return name
end
-- A held item objective can arrive with only a typed ID and live counters.
-- Accept it only when the exact item and required amount match the catalog.
heldItemProgressIdentity=function(qid,o)
    if field(o,"type")~="item" or not plain(o) then return end
    local item,alt,object=field(o,"itemID"),field(o,"itemId"),field(o,"objectID") or field(o,"objectId")
    item=item or alt
    if not positive(item) or item~=floor(item) or alt and alt~=item or object and object~=item then return end
    local need,have,done=field(o,"numRequired"),field(o,"numFulfilled"),field(o,"finished")
    if not positive(need) or need~=floor(need) or not number(have) or have~=floor(have) or have>need
        or type(done)~="boolean" or done~=(have==need) then return end
    local q=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid] or nativeQuestDetail(qid,"NativeQuestDetails")
    for _,r in ipairs(q and q[10] or {}) do
        if r[1]==2 and r[2]==item and r[3]==need then
            return item,have,need
        end
    end
end

local function exactVisibleProgressHold(qid)
    local i=safe(Q and Q.GetLogIndexForQuestID,qid)
    local row=positive(i) and i==floor(i) and safe(Q and Q.GetInfo,i)
    -- Objective APIs may retain metadata after the quest leaves the log.
    return type(row)=="table" and field(row,"questID")==qid
        and plain(row.isHeader) and row.isHeader~=true
        and plain(row.isHidden) and row.isHidden~=true
        and safe(Q and Q.IsOnQuest,qid)==true
end

-- Verify a chain hand-in with an exact observed turn-in or the matching
-- next offer, plus the live ready chart; neither provides a walking approach.
function AT.IsLevelGuideClueQuest(qid)
    return qid==79974 or qid==79975 or qid==79976 or qid==79980
        or qid==79007 or qid==79008 or qid==79192
end

function AT.GetLevelGuideClueHandoff(qid)
    local map,nextID,objectID,actor,requiredSide
    if qid==79007 then map,objectID,actor,requiredSide=1436,415107,"Burned-Out Remains","Horde"
    elseif qid==79008 then map,objectID,actor,requiredSide=1413,415106,"Burned-Out Remains","Alliance"
    elseif qid==79192 then map,objectID,actor=1442,424005,"Pocket Litter"
    elseif qid==79974 then map,nextID,objectID,actor=1432,79975,424007,"Carved Figurine"
    elseif qid==79975 then map,nextID,objectID,actor=1417,79976,406918,"Messenger Bag"
    elseif qid==79976 then map,objectID,actor=1417,424006,"Hastily Rolled-Up Satchel"
    elseif qid==79980 then map,nextID,objectID,actor=1442,79974,424012,"Mound of Dirt"
    else return end
    if not exactVisibleProgressHold(qid) or safe(Q and Q.IsFailed,qid)==true
        or safe(IsInInstance)~=false or safe(Q and Q.GetQuestUiMapID,qid,false)~=map
        or outdoor(map)~=map then return end
    local ready=safe(Q and Q.ReadyForTurnIn,qid)
    if not plain(ready) or ready~=true and ready~=1 then return end
    local list=safe(Q and Q.GetQuestObjectives,qid)
    if not plain(list) or list~=nil and (type(list)~="table" or next(list)) then return end
    if not nextID then
        if requiredSide and safe(UnitFactionGroup,"player")~=requiredSide then return end
        local refs=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[qid]
        local r=refs and #refs==1 and refs[1]
        if r and r[1]==map and r[4]==2 and r[5]==objectID and r[6]==0 then return map,actor end
        return
    end
    local refs=AT.LevelGuideMoreOffers and AT.LevelGuideMoreOffers[nextID]
    local r=refs and #refs==1 and refs[1]
    if r and r[1]==map and r[5]==objectID and r[6]==actor and r[7]==1 then
        return map,actor
    end
end

local function heldItemProgressText(qid,o)
    if field(o,"type")~="item" then return end
    local exact
    for _,key in ipairs({"itemID","itemId","objectID","objectId"}) do
        local v=o[key]
        if not plain(v) or v~=nil and (not positive(v) or v~=floor(v) or exact and exact~=v) then return end
        if v~=nil then exact=v end
    end
    if not exact then return end
    local item,have,need=heldItemProgressIdentity(qid,o)
    if not item and o.itemID==nil and o.itemId==nil and exactVisibleProgressHold(qid) then
        -- An object-ID-only item row can recover its label for display.
        -- Do not give this extra alias to the route or readiness checks.
        item,have,need=heldItemProgressIdentity(qid,{type="item",itemID=exact,
            numFulfilled=field(o,"numFulfilled"),numRequired=field(o,"numRequired"),finished=field(o,"finished")})
    end
    local name=item and objectiveItemName(item)
    if validName(name) then return ("%s: %d/%d"):format(name,have,need),item end
end

local function heldMonsterProgressText(qid,o,catalog)
    local kind=field(o,"type")
    if (kind~="kill" and kind~="monster") or not plain(o) then return end
    local npc
    for _,k in ipairs({"npcID","creatureID","monsterID","objectID","objectId"}) do
        local v=o[k]
        if not plain(v) or v~=nil and (not positive(v) or v~=floor(v) or npc and v~=npc) then return end
        if v~=nil then npc=v end
    end
    local need,have,done=field(o,"numRequired"),field(o,"numFulfilled"),field(o,"finished")
    if not npc or not positive(need) or need~=floor(need) or not number(have) or have~=floor(have) or have>need
        or type(done)~="boolean" or done~=(have==need) then return end
    local q=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local exact=false
    for _,r in ipairs(q and q[10] or {}) do
        if r[1]==1 and r[2]==npc and r[3]==need then exact=true;break end
    end
    if not exact or staticCuringCredit(qid,1,npc,need) then return end
    if not exactVisibleProgressHold(qid) then return end
    local locale=safe(GetLocale)
    local isEnglish=locale=="enUS" or locale=="enGB"
    local byCredit=safe(AT.IsScriptedQuestObjective,qid,{type=kind,npcID=npc})
    local scripted,caption=safe(AT.IsScriptedQuestObjective,qid,o)
    if byCredit~=false or scripted~=false then
        -- The same native monster-shaped row is also used for authored
        -- discovery or scripted credit. Both live IDs must match its
        -- exact authored caption; the credit is never a creature target.
        local objectiveID=field(o,"objectiveID") or field(o,"objectiveId")
        if byCredit==true and scripted==true and positive(objectiveID)
            and objectiveID==floor(objectiveID) and isEnglish and validName(caption) then
            return ("%s: %d/%d"):format(caption,have,need),nil,nil,true
        end
        return
    end
    local db=AT.NQTDB
    local interaction=db and db.ExactInteractionObjectives
    for _,r in ipairs(interaction and interaction[qid] or {}) do
        if r[2]==npc or field(o,"objectiveID")==r[1] or field(o,"objectiveId")==r[1] then return end
    end
    local known=isEnglish and catalog and catalog[npc]
    local name=safe(C_CreatureInfo and C_CreatureInfo.GetCreatureName,npc) or known and known[1]
    if validName(name) then return ("%s: %d/%d"):format(name,have,need),npc,name end
end

-- When one native objective has no text, recover it without replacing the
-- other live rows or presenting dialogue credit as a kill. Require the exact
-- authored row and credit, rather than guessing from its position or count.
do
local nativeDiscoverySteps={
    [79940]={446848,11080,"Speak with Katherine and Learn More",
        "Speak with Katherine the Pure at the Cathedral of Light in Stormwind about the broken hammer.",
        "Alliance",1453,nil,"PALADIN","monster"},
    [79970]={446941,218160,"Meet Aeonas at the Cathedral of Light in Stormwind",
        "Meet Aeonas at the Cathedral of Light in Stormwind.","Alliance",1453},
    [81764]={448779,221575,"Travel to Theramore and find the mysterious merchant.",
        "Find the mysterious merchant at the Theramore Inn in Dustwallow Marsh.","Alliance",1445},
    -- The native monster-shaped credit is conversation, not combat.
    [81765]={448780,221575,"Speak with Elrick and learn more",
        "Speak with Elrick, Paladin of the Silver Hand, to learn what he knows about the merchant.",
        "Alliance",1445,nil,nil,"monster"},
    [91209]={462329,246152,"Report to Shari Stilwell in Brill",
        "Follow the road east from Deathknell to Brill and report to Shari Stilwell.","Horde",1420,5,"PALADIN"},
    [93065]={466031,253844,"Find Valennia on the Road",
        "Speak with Valennia Stormfist on the road in the Gustberry Lowlands."},
    [93836]={467567,252476,"Speak with Talaanis Shadowsong",
        "Speak with Talaanis Shadowsong in Valanaar.","Horde"},
    [93926]={467938,252155,"Check in on the Western Watchtower in the Shen'dar Highlands",
        "Speak with Peacekeeper Vaaniel at the western watchtower in the Shen'dar Highlands."},
    [94369]={468449,252476,"Speak with Talaanis Shadowsong",
        "Speak with Talaanis Shadowsong in Valanaar.","Alliance"},
    [94887]={469306,257250,"Marshal Ryan found",
        "Find Marshal Ryan within the Twilight's Shroud. Keep his logbook with you.","Alliance"},
    [95647]={471712,262681,"Learn what happened to Ardin Grassman",
        "Find Ardin Grassman in the Excavation Site in the Wetlands and learn what happened to him.","Alliance"},
}
local nativeDiscoveryGroups={
    [91294]={1420,"Horde","Bandarion Keep",{
        {462436,"Speak with Hilda the Breaker","Hilda the Breaker"},
        {462437,"Speak with Jorin Croge","Jorin Croge"},
        {462438,"Speak with Ander Solliden","Ander Solliden"},
        {462439,"Speak with Danitha Morr","Danitha Morr"},
    },5},
    [91697]={2482,nil,"Barkskin Burrow",{
        {470295,"Elder Mistpaw met","Elder Mistpaw"},
        {463240,"Elder Pinespeaker met","Elder Pinespeaker"},
    }},
    [92514]={2521,"Horde","Shen'dar Village",{
        {464991,"Speak with Illaya Amberwind","Illaya Amberwind"},
        {468024,"Speak with the Innkeeper","Coriella Calmbreeze"},
    }},
}
function AT.GetNativeDiscoveryGroup(qid)
    local group=nativeDiscoveryGroups[qid]
    if group and (not group[2] or safe(UnitFactionGroup,"player")==group[2])
        and (not group[5] or select(3,safe(UnitRace,"player"))==group[5])
        and safe(Q and Q.GetQuestUiMapID,qid,false)==group[1]
        and outdoor(group[1])==group[1] then return group end
end
function AT.GetNativeDiscoveryStep(qid)
    local step=nativeDiscoverySteps[qid]
    if not step or step[5] and safe(UnitFactionGroup,"player")~=step[5] then return end
    if step[6] and (safe(Q and Q.GetQuestUiMapID,qid,false)~=step[6] or outdoor(step[6])~=step[6]) then return end
    if step[7] and select(3,safe(UnitRace,"player"))~=step[7] then return end
    if step[8] and select(2,safe(UnitClass,"player"))~=step[8] then return end
    return step
end
end

function AT.GetHeldLevelGuideInteractionProgressText(qid,o)
    local facts=AT.NQTDB and AT.NQTDB.ExactInteractionObjectives
    local entries=facts and facts[qid]
    if not entries then return end
    local kind=field(o,"type")
    if kind~="monster" and kind~="kill" and kind~="talkTo" then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local oid,alias=o.objectiveID,o.objectiveId
    if not plain(oid) or not plain(alias) or oid~=nil and alias~=nil and oid~=alias then return end
    oid=oid or alias
    if not positive(oid) or oid~=floor(oid) then return end
    local hint
    for _,entry in ipairs(entries) do
        if entry[1]==oid then
            if hint then return end
            hint=entry
        end
    end
    if not hint or not validName(hint[3]) then return end
    local credit=hint[4] or hint[2]
    local confirmed
    for _,key in ipairs({"npcID","creatureID","monsterID","objectID","objectId"}) do
        local value=o[key]
        if not plain(value) or value~=nil and value~=credit then return end
        if value~=nil then confirmed=true end
    end
    if not confirmed then return end
    local need,have,done=field(o,"numRequired"),field(o,"numFulfilled"),field(o,"finished")
    if not positive(need) or need~=floor(need) or not number(have) or have<0 or have>need
        or have~=floor(have) or type(done)~="boolean" or done~=(have==need) then return end
    local quest=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    for _,row in ipairs(quest and quest[10] or {}) do
        -- These exact talks/escort are stored as generic events in the
        -- condensed catalog. The native table above binds each actor and row.
        local discovery=kind=="talkTo" and AT.GetNativeDiscoveryStep(qid)
        local aeonas=kind=="talkTo" and qid==79946 and oid==446870 and credit==217996
            and safe(UnitFactionGroup,"player")=="Alliance"
        local katherine=kind=="talkTo" and qid==79945 and oid==446867 and credit==5492
            and safe(UnitFactionGroup,"player")=="Alliance"
            and safe(Q and Q.GetQuestUiMapID,qid,false)==1453 and outdoor(1453)==1453
        local group=kind=="talkTo" and AT.GetNativeDiscoveryGroup(qid)
        local exactGroup
        if group then
            for _,r in ipairs(group[4]) do
                if oid==r[1] and hint[3]==r[2] then exactGroup=true;break end
            end
        end
        local namedEvent=row[1]==3 and row[2]==0 and (
            qid==99435 and oid==480182 and credit==12580
            or discovery and oid==discovery[1] and credit==discovery[2]
            or exactGroup or katherine or aeonas)
        if (row[1]==1 and row[2]==credit or namedEvent) and row[3]==need and exactVisibleProgressHold(qid) then
            return ("%s: %d/%d"):format(hint[3],have,need)
        end
    end
end

-- A complete set of exact rows is needed to summarize who remains; never
-- demote a newer native instruction to a generic route or inferred target.
function AT.GetHeldDiscoveryGroupProgress(qid,list)
    local group=AT.GetNativeDiscoveryGroup(qid)
    if not group or not plain(list) or type(list)~="table" or #list~=#group[4] then return end
    local rows={}
    for _,o in ipairs(list) do
        local id=field(o,"objectiveID") or field(o,"objectiveId")
        local kind=field(o,"type")
        if not positive(id) or rows[id]~=nil or kind~="talkTo" then return end
        rows[id]=o
    end
    local pending={}
    for _,r in ipairs(group[4]) do
        local o=rows[r[1]]
        local done=field(o,"finished")
        if type(done)~="boolean" then return end
        local count=done and "1/1" or "0/1"
        if AT.GetHeldLevelGuideInteractionProgressText(qid,o)~=r[2]..": "..count then return end
        if not done then
            local caption=field(o,"text")
            if validName(caption) and caption~=r[2] and caption~=r[2]..": "..count then return end
            pending[#pending+1]=r[3]
        end
    end
    return {remaining=pending,area=group[3],done=#group[4]-#pending,total=#group[4]}
end
function AT.GetHeldDiscoveryGroupAction(qid,list)
    local p=AT.GetHeldDiscoveryGroupProgress(qid,list)
    if p and #p.remaining>0 then
        return ("Speak with %s in %s (%d/%d)."):format(table.concat(p.remaining," and "),p.area,p.done,p.total)
    end
end

function AT.GetHeldKatherineOrdersAction(list)
    local qid=79945
    if not plain(list) or type(list)~="table" or #list~=2 or not exactVisibleProgressHold(qid)
        or safe(Q and Q.IsFailed,qid)==true then return end
    local item,talk
    for _,o in ipairs(list) do
        local kind=field(o,"type")
        local a,b=field(o,"objectiveID"),field(o,"objectiveId")
        if a~=nil and b~=nil and a~=b then return end
        local id=a or b
        if kind=="item" and id==446927 and not item then item=o
        elseif kind=="talkTo" and id==446867 and not talk then talk=o
        else return end
    end
    if verifiedMixedItem({item},216610,1,"Orders from the Grand Crusader")~="done"
        or AT.GetHeldLevelGuideInteractionProgressText(qid,talk)~="Report back to Katherine the Pure: 0/1" then return end
    local native=field(talk,"text")
    if validName(native) and native~="Report back to Katherine the Pure"
        and native~="Report back to Katherine the Pure: 0/1" then return end
    return "Bring the Orders from the Grand Crusader to Katherine the Pure in Stormwind."
end

function AT.GetHeldAeonasHealingAction(list)
    local qid=79963
    if not plain(list) or type(list)~="table" or #list~=1 or not exactVisibleProgressHold(qid)
        or safe(Q and Q.IsFailed,qid)==true or safe(UnitFactionGroup,"player")~="Alliance"
        or select(2,safe(UnitClass,"player"))~="PALADIN" then return end
    local row=list[1]
    if not plain(row) or type(row)~="table" or field(row,"type")~="monster" or field(row,"finished")~=false
        or field(row,"numFulfilled")~=0 or field(row,"numRequired")~=1 then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local a,b=row.objectiveID,row.objectiveId
    if not plain(a) or not plain(b) or a~=nil and a~=446894 or b~=nil and b~=446894 or not (a or b) then return end
    local matched
    for _,key in ipairs(yetiActorFields) do
        local value=row[key]
        if not plain(value) or value~=nil and value~=218007 then return end
        matched=matched or value~=nil
    end
    local caption=field(row,"text")
    if not matched or not plain(row.text)
        or validName(caption) and caption~="Heal Aeonas" and caption~="Heal Aeonas: 0/1" then return end
    local info=mapInfo(safe(Q and Q.GetQuestUiMapID,qid,false))
    local name=field(info,"name")
    if field(info,"mapType")~=(Enum and Enum.UIMapType and Enum.UIMapType.Dungeon or 4)
        or not validName(name) or dungeonKey(name)~="scarlet monastery" then return end
    return "Cast a healing spell on Aeonas inside Scarlet Monastery."
end

function AT.GetHeldAeonasBriefingAction(list)
    local qid=79946
    if not plain(list) or type(list)~="table" or #list~=2 or not exactVisibleProgressHold(qid)
        or safe(UnitFactionGroup,"player")~="Alliance" or safe(Q and Q.IsFailed,qid)==true then return end
    local learn,find
    for _,o in ipairs(list) do
        local kind=field(o,"type")
        local a,b=field(o,"objectiveID"),field(o,"objectiveId")
        if a~=nil and b~=nil and a~=b then return end
        local id=a or b
        if kind=="monster" and id==446962 and not learn then learn=o
        elseif kind=="talkTo" and id==446870 and not find then find=o
        else return end
    end
    local learned,found=field(learn,"finished"),field(find,"finished")
    if type(learned)~="boolean" or found~=false then return end
    if AT.GetHeldLevelGuideInteractionProgressText(qid,learn)~=("Learn more about Aeonas from Katherine: "..(learned and "1/1" or "0/1"))
        or AT.GetHeldLevelGuideInteractionProgressText(qid,find)~="Find Aeonas in the Scarlet Monastery: 0/1" then return end
    local chart=safe(Q and Q.GetQuestUiMapID,qid,false)
    local live=field(learned and find or learn,"text")
    local caption=learned and "Find Aeonas in the Scarlet Monastery" or "Learn more about Aeonas from Katherine"
    local action
    if not learned and chart==1453 and outdoor(1453)==1453 then
        action="Speak with Katherine the Pure in Stormwind to learn more about Aeonas."
    elseif learned then
        local info=mapInfo(chart)
        local name=field(info,"name")
        if field(info,"mapType")~=(Enum and Enum.UIMapType and Enum.UIMapType.Dungeon or 4)
            or not validName(name) or dungeonKey(name)~="scarlet monastery" then return end
        action="Find Aeonas inside Scarlet Monastery."
    end
    if action then
        if validName(live) and live:find("%S") and live~=caption and live~=caption..": 0/1" then
            action="Next objective: "..live
        end
        return action,learned and "monastery" or "briefing"
    end
end

function AT.GetHeldDiscoveryGuideMap(qid)
    if safe(Q and Q.IsOnQuest,qid)~=true or safe(Q and Q.IsFailed,qid)==true then return end
    local step=AT.GetNativeDiscoveryStep(qid)
    if not step or not step[6] then return end
    local list=safe(Q and Q.GetQuestObjectives,qid)
    local row=plain(list) and type(list)=="table" and #list==1 and list[1]
    if field(row,"type")== (step[9] or "talkTo") and
        AT.GetHeldLevelGuideInteractionProgressText(qid,row) then return step[6] end
end

function AT.GetHeldMerchantGuideMap(qid)
    if qid==81764 then return AT.GetHeldDiscoveryGuideMap(qid) end
end

do
    -- Exact 71139 game-object counters, independent of renderer position.
    -- The catch-all "event" catalogue discards these native object IDs.
    local verifiedObjects={
        [93127]={
            [472769]={651979,"Northern Sentinel Stone empowered","Reactivate the northern Sentinel Stone around the Blackthorne cultists in Mount Hyjal."},
            [472770]={651987,"Western Sentinel Stone empowered","Reactivate the western Sentinel Stone around the Blackthorne cultists in Mount Hyjal."},
            [472771]={651986,"Southern Sentinel Stone empowered","Reactivate the southern Sentinel Stone around the Blackthorne cultists in Mount Hyjal."},
        },
        [95322]={
            [470256]={639870,"Bloodsail Trunk examined","Examine the Bloodsail Trunk outside Booty Bay in Stranglethorn Vale."},
        },
        [94829]={
            [469212]={621813,"Mementos buried",nil,5},
        },
    }
    function AT.GetLevelGuideVerifiedObjectCounter(qid,o)
        local mapped=verifiedObjects[qid]
        if not mapped then return end
        local kind=field(o,"type")
        if kind~="object" and kind~="gameObject" then return end
        local locale=safe(GetLocale)
        if locale~="enUS" and locale~="enGB" then return end
        local id,alias=o.objectiveID,o.objectiveId
        if not plain(id) or not plain(alias) or id~=nil and alias~=nil and id~=alias then return end
        local oid=id or alias
        local spec=positive(oid) and mapped[oid]
        if not spec then return end
        local x,y=o.objectID,o.objectId
        if not plain(x) or not plain(y) or x==nil and y==nil
            or x~=nil and x~=spec[1] or y~=nil and y~=spec[1] then return end
        for _,fieldName in ipairs({"npcID","creatureID","monsterID","itemID","itemId"}) do
            local extra=o[fieldName]
            if not plain(extra) or extra~=nil then return end
        end
        local done,count=field(o,"finished"),field(o,"numFulfilled")
        local total=spec[4] or 1
        if field(o,"numRequired")~=total or not number(count) or count~=floor(count) or count>total
            or type(done)~="boolean" or done~=(count==total)
            or not exactVisibleProgressHold(qid) then return end
        local label=("%s: %d/%d"):format(spec[2],count,total)
        -- Preserve a new native instruction if it doesn't match this row's
        -- known caption, even when the object identity has not changed.
        local native=field(o,"text")
        if validName(native) and native:find("%S") and native~=spec[2] and native~=label then return end
        return label,not done and spec[3] or nil,count
    end

    function AT.GetLevelGuideMementosAction(list)
        if type(list)~="table" or #list~=2 or safe(UnitFactionGroup,"player")~="Alliance"
            or safe(IsInInstance)~=false then return end
        local item,buried
        for _,o in ipairs(list) do
            if field(o,"type")=="item" then
                if item or not plain(o.objectiveID) or not plain(o.objectiveId)
                    or o.objectiveID~=nil and o.objectiveID~=476247
                    or o.objectiveId~=nil and o.objectiveId~=476247
                    or o.objectiveID==nil and o.objectiveId==nil then return end
                for _,key in ipairs({"itemID","itemId","objectID","objectId"}) do
                    local value=o[key]
                    if not plain(value) or value~=nil and value~=266148 then return end
                end
                if not verifiedMixedItem({o},266148,5,"Farmers' Mementos") then return end
                item=o
            else
                local _,_,credit=AT.GetLevelGuideVerifiedObjectCounter(94829,o)
                if buried~=nil or credit==nil then return end
                buried=credit
            end
        end
        if not item or buried==nil or buried>=5 then return end
        local bags=safe((C_Item and C_Item.GetItemCount) or GetItemCount,266148,false,false)
        if not number(bags) or bags~=floor(bags) then return end
        if bags>0 then
            return ("Place a Farmer's Memento on a grave west of Elbrim's Farm. Mementos buried: %d/5."):format(buried)
        end
        if field(item,"numFulfilled")==0 then
            return ("Collect Farmers' Mementos from Twilight Raiders. Mementos buried: %d/5."):format(buried)
        end
    end
end

local function objectiveIcon(r,catalog,qid,objective)
    local row=positive(r.npc) and catalog and catalog[r.npc]
    if r.kind=="kill" then
        -- Resolve by the exact quest mob ID; unlike raw catalogue slot [5],
        -- this sees NQTDB variants and independently verified Classic references.
        local display=r.mob and safe(AT.GetQuestMobDisplayID,r.mob,true,qid,nil,r.npc)
        r.display=positive(display) and display or row and positive(row[5]) and row[5] or nil
        r.icon=badges[1][3]
    elseif r.kind=="collect" then
        r.icon=positive(r.item) and (safe(C_Item and C_Item.GetItemIconByID,r.item) or safe(GetItemIcon,r.item)) or nil
        r.icon=r.icon or badges[2][3]
        -- Match the same verified drop sources as Rank Quest. If no exact mob
        -- portrait is known, keep the item's own art instead of guessing.
        local drops=positive(r.item) and safe(AT.GetQuestDropMobNames,r.item,qid,objective)
        for _,name in ipairs(type(drops)=="table" and drops or {}) do
            local display,npc,shared=safe(AT.GetQuestMobDisplayID,name,true,qid,r.item)
            if positive(display) and positive(npc) then
                r.display,r.mob,r.npc=display,name,npc
                break
            elseif positive(display) and shared==true and not r.display then
                r.display,r.mob=display,name
            end
        end
        -- The quest/item identity is exact, so the same world-object evidence
        -- as the floating log is useful even before the quest is accepted.
        if positive(r.item) then
            local object=safe(AT.GetQuestLootObjectName,qid,r.item,objective)
            if validName(object) then
                r.source=object
                local db=AT.NQTDB
                local mixed=db and db.MixedObjectLootSources and db.MixedObjectLootSources[qid]
                if mixed and positive(r.npc) and mixed[r.item]==r.npc and validName(r.mob) then
                    r.sourceHint="Loot "..r.mob.." or open "..object
                end
            end
        end
    else
        r.icon=GUIDE_BOOK
    end
    return r
end
function AT.GetLevelGuideObjectiveRows(qid)
    local lines={}
    local locale=safe(GetLocale)
    local english=not locale or locale=="enUS" or locale=="enGB"
    local catalog=AT.QuestMobData and AT.QuestMobData.creatures
    local live=safe(Q and Q.GetQuestObjectives,qid)
    if type(live)=="table" then
        for _,o in ipairs(live) do
            local value,exactItem=field(o,"text")
            if not validName(value) then value,exactItem=heldItemProgressText(qid,o) end
            local exactKill,exactName,exactScript
            if not validName(value) then value,exactKill,exactName,exactScript=heldMonsterProgressText(qid,o,catalog) end
            local interaction=AT.GetHeldLevelGuideInteractionProgressText(qid,o)
            if not validName(value) and interaction then value,exactScript=interaction,true end
            if not validName(value) or not value:find("%S") then
                local object=AT.GetLevelGuideVerifiedObjectCounter(qid,o)
                if object then value,exactScript=object,true end
            end
            if validName(value) then
                local kind=field(o,"type")
                local subject=value:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
                    :gsub("^%s*%d+%s*/%s*%d+[%s:]+",""):gsub("[%s:(]*%d+%s*/%s*%d+%)?%s*$",""):gsub(":%s*$","")
                local nativeNPC=field(o,"npcID") or field(o,"creatureID") or field(o,"monsterID")
                local knownMob,resolved=exactName,exactKill
                local combatNames,combatIDs
                if not exactKill and not exactScript and not interaction then
                    knownMob,resolved=safe(AT.GetQuestKillMobName,qid,o,value)
                    combatNames,combatIDs=safe(AT.GetQuestCombatSources,qid,o,value)
                end
                if combatNames then
                    knownMob=combatNames[1]
                    resolved=combatIDs[knownMob]
                    nativeNPC=nil -- never use the credit creature as portrait fallback
                end
                local scripted=exactScript or safe(AT.IsScriptedQuestObjective,qid,o,value)
                local isKill=not interaction and not scripted and (exactKill or combatNames~=nil or kind=="kill" or kind=="monster" and (knownMob or
                    subject:lower():match("%s+slain$") or subject:lower():match("^kill%s") or subject:lower():match("^defeat%s")))
                local item=kind=="item" and (exactItem or safe(AT.ResolveRankQuestObjectiveItem,qid,o,value)
                    or field(o,"itemID") or field(o,"itemId") or safe(AT.GetKnownQuestDropItem,qid,subject))
                local done=field(o,"finished")==true
                local talk,talkID,portrait
                if kind~="item" and not isKill and not exactScript then talk,talkID,portrait=safe(AT.GetQuestObjectiveNPC,qid,o,value) end
                local r=objectiveIcon({text=value,kind=isKill and "kill" or kind=="item" and "collect" or "other",
                    npc=isKill and (resolved or nativeNPC) or talkID,item=item,mob=knownMob or talk,done=done},catalog,qid,o)
                if positive(portrait) then r.display=portrait end
                lines[#lines+1]=r
                local choices=not done and kind~="item" and not exactScript and safe(AT.GetQuestObjectiveTargetChoices,qid,o,value)
                for _,choice in ipairs(choices or {}) do
                    lines[#lines+1]=objectiveIcon({text=choice.name.." ("..choice.instruction..")",
                        kind="other",npc=choice.npc,mob=choice.name,display=choice.display},catalog,qid)
                end
            end
        end
    end
    if #lines>0 then return lines,true end
    local row=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
        or nativeQuestDetail(qid,"NativeQuestDetails")
    for _,o in ipairs(row and row[10] or {}) do
        local kind,id,n=unpack(o)
        -- The provided disguise kit is used by the action, not a loot objective.
        local providedDisguise=qid==95198 and kind==2 and id==269000
        if not providedDisguise and (kind==1 or kind==2) and positive(n) then
            local name
            local scripted,scriptedName
            if kind==1 then scripted,scriptedName=safe(AT.IsScriptedQuestObjective,qid,{type="monster",npcID=id}) end
            local cure=staticCuringCredit(qid,kind,id,n)
            if cure then scripted,scriptedName=true,english and cure or nil end
            if scripted then
                name=scriptedName or safe(C_QuestLog and C_QuestLog.GetTitleForQuestID,qid)
            elseif kind==1 and positive(id) then
                local entry=english and catalog and catalog[id]
                name=safe(C_CreatureInfo and C_CreatureInfo.GetCreatureName,id)
                    or entry and entry[1]
            elseif kind==2 and positive(id) then
                name=objectiveItemName(id)
            end
            local line=("%s: 0/%d"):format(validName(name) and name or scripted and "Objective" or kind==1 and "Kills" or "Collect",n)
            lines[#lines+1]=objectiveIcon({text=line,kind=scripted and "other" or kind==1 and "kill" or "collect",
                npc=not scripted and kind==1 and id or nil,item=kind==2 and id or nil,mob=not scripted and kind==1 and name or nil},catalog,qid)
        end
    end
    -- The client does not always supply objective details for quests not in the log.
    -- Include the server's named interaction rows without treating them as kills
    -- or items, and never blend zero-progress fallback rows into live objectives.
    local details=english and AT.LevelGuideInteractionDetails and AT.LevelGuideInteractionDetails[qid]
    for _,entry in ipairs(details or {}) do
        local label,amount=entry[1],entry[2]
        if validName(label) and positive(amount) then
            local r=objectiveIcon({text=("%s: 0/%d"):format(label,amount),kind="other"},catalog)
            local exact=AT.NQTDB and AT.NQTDB.ExactInteractionObjectives
            for _,fact in ipairs(exact and exact[qid] or {}) do
                if fact[3]==label then
                    local name,npc,display=safe(AT.GetQuestObjectiveNPC,qid,
                        {type="talkTo",objectiveID=fact[1],npcID=fact[2]},label)
                    if validName(name) then r.mob,r.npc,r.display=name,npc,display end
                    break
                end
            end
            lines[#lines+1]=r
        end
    end
    local summary=english and AT.LevelGuideObjectiveSummaries and AT.LevelGuideObjectiveSummaries[qid]
    if validName(summary) then lines[#lines+1]={text=summary,kind="description"} end
    return lines,false
end
function AT.GetLevelGuideObjectiveText(qid)
    local rows,live=AT.GetLevelGuideObjectiveRows(qid)
    local lines={}
    for _,row in ipairs(rows) do lines[#lines+1]=row.text end
    return #lines>0 and table.concat(lines,"\n") or nil,live
end
-- Read-only field instructions. Use the exact required quest/item pair;
-- named objects never become kill odds or route points.
function AT.GetLevelGuideFieldAcquisition(qid)
    if not positive(qid) or qid~=floor(qid) then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local q=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not q or type(q[10])~="table" then return end
    local held=safe(Q and Q.IsOnQuest,qid)==true
    if not held and safe(Q and Q.IsQuestFlaggedCompleted,qid)==true then return end
    local live=safe(Q and Q.GetQuestObjectives,qid)
    local liveCheck=type(live)=="table" and #live>0
    if held and not liveCheck then return end
    local matches={}
    for _,o in ipairs(liveCheck and live or {}) do
        if field(o,"type")=="item" then
            local item=field(o,"itemID") or field(o,"itemId")
            local text=field(o,"text")
            if not positive(item) and validName(text) then item=safe(AT.ResolveRankQuestObjectiveItem,qid,o,text) end
            if positive(item) then
                if matches[item]~=nil then matches[item]=false else matches[item]=o end
            end
        end
    end
    local grouped=safe(IsInGroup)
    local mode=type(grouped)=="boolean" and (grouped and 1 or 0) or nil
    local db=AT.NQTDB
    local allowSamples=AT.db and AT.db.rankQuestDropRates~=false and mode~=nil
    local rawBuild=select(2,safe(GetBuildInfo))
    local client=type(rawBuild)=="string" and tonumber(rawBuild) or type(rawBuild)=="number" and rawBuild or nil
    local function label(t)
        return validName(t) and #t<=128 and not t:find("[|%z\1-\31\127]") and t or nil
    end
    local function verified(o,item,count)
        if field(o,"finished")~=false or field(o,"numRequired")~=count then return false end
        for _,k in ipairs({"itemID","itemId","objectID","objectId"}) do
            local v=o[k]
            if not plain(v) or v~=nil and v~=item then return false end
        end
        return true
    end
    local occurrences={}
    for _,r in ipairs(q[10]) do
        if r[1]==2 and positive(r[2]) then occurrences[r[2]]=(occurrences[r[2]] or 0)+1 end
    end
    local lines,hasSample={},false
    for _,r in ipairs(q[10]) do
        local item,count=r[2],r[3]
        local o=matches[item]
        local sheet=positive(item) and AT.ForeverQuestItemOrigins and AT.ForeverQuestItemOrigins[item]
        local action=o and safe(AT.GetQuestObjectiveAcquisitionHint,qid,item,o)
        if r[1]==2 and positive(item) and positive(count) and occurrences[item]==1
            and not (sheet and sheet[qid]==2) and not action
            and (not liveCheck or o and verified(o,item,count))
            and not safe(AT.GetQuestCaptureCombatSources,qid,item)
            and not (o and safe(AT.GetQuestObjectiveVendor,qid,item)) then
            local name=label(objectiveItemName(item))
            local object=label(safe(AT.GetQuestLootObjectName,qid,item,o))
            local mixed=db and db.MixedObjectLootSources and db.MixedObjectLootSources[qid]
            local exactNPC=object and mixed and mixed[item]
            local actor=exactNPC and label(safe(AT.GetForeverDropSampleSourceName,exactNPC))
            local published=safe(AT.GetForeverPublishedLootEvidence,qid,item,true)
            local rejected=published and published.count~=count
            if published and o then
                for _,k in ipairs({"objectiveID","objectiveId"}) do
                    local v=o[k]
                    if not plain(v) or v~=nil and v~=published.record then rejected=true end
                end
            end
            local sample,_
            if allowSamples then
                if not rejected then sample,_,rejected=safe(AT.GetRankQuestOpenedLootSample,qid,item,o,exactNPC,true) end
                -- The existing exact, quest-conditioned corpse estimator is
                -- also evidence. Use only its original opened-loot counts,
                -- never its per-kill calculation or another party mode.
                local legacy=db and db.ExactQuestCorpseRates and db.ExactQuestCorpseRates[qid]
                local known=legacy and legacy[item]
                for _,x in ipairs(not rejected and known and known[mode] or {}) do
                    if (not exactNPC or exactNPC==x[1]) and positive(x[2]) and positive(x[3])
                        and x[2]<=x[3] and positive(x[6]) and (not client or x[6]<=client)
                        and (not sample or sample[6]~=1 or x[6]>sample[5]) then
                        -- No contributor count exists in this condensed row.
                        sample={x[1],x[2],x[3],nil,x[6],1}
                    end
                end
            end
            if name and not rejected then
                if object then
                    lines[#lines+1]=name..": Open "..object..(actor and (" or loot "..actor) or "").."."
                end
                local source=sample and label(safe(AT.GetForeverDropSampleSourceName,sample[1]))
                if source then
                    local who=actor==source and source or name..": "..source
                    local tier=sample[6]==1 and "Sample" or "Limited sample"
                    lines[#lines+1]=("%s  ·  %s: %d slots / %d opened %s loots (b%d)."):format(
                        who,tier,sample[2],sample[3],mode==1 and "party" or "solo",sample[5])
                    hasSample=true
                end
            end
        end
    end
    if #lines==0 then return end
    if hasSample then lines[#lines+1]="Historical observations, not per-kill odds." end
    return table.concat(lines,"\n")
end
-- Recorded client metadata for quests the character has not accepted yet.
-- Do not turn XP difficulty tiers into an XP amount or treat spells applied
-- by the server as rewards the player necessarily learns.
function AT.GetLevelGuideRewardRows(qid)
    if not positive(qid) then return {} end
    local db=AT.NQTDB
    local rewards=db and db.Rewards and db.Rewards[qid] or nativeQuestDetail(qid,"NativeQuestRewards")
    if not rewards then return {} end
    local rows={}
    if positive(rewards[1]) then
        local copper=rewards[1]
        local coins=safe(GetCoinTextureString,copper)
        if not validName(coins) then
            local g,s,c=floor(copper/10000),floor(copper/100)%100,copper%100
            local parts={}
            if g>0 then parts[#parts+1]=g.."g" end
            if s>0 then parts[#parts+1]=s.."s" end
            if c>0 then parts[#parts+1]=c.."c" end
            coins=table.concat(parts," ")
        end
        rows[#rows+1]={kind="reward",text=coins,icon="Interface\\MoneyFrame\\UI-GoldIcon"}
    end
    local function items(group)
        for _,r in ipairs(group or {}) do
            local id,count=r[1],r[2]
            local name=objectiveItemName(id)
            local icon=safe(C_Item and C_Item.GetItemIconByID,id) or safe(GetItemIcon,id)
            rows[#rows+1]={kind="reward",item=id,text=("%s  ×%d"):format(name or ("Item #"..id),count),icon=icon or badges[2][3]}
        end
    end
    items(rewards[2])
    for _,r in ipairs(rewards[4] or {}) do
        local detail=safe(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo,r[1])
        local name,icon=field(detail,"name"),field(detail,"iconFileID")
        rows[#rows+1]={kind="reward",text=("%s  ×%d"):format(validName(name) and name or ("Currency #"..r[1]),r[2]),icon=icon or GUIDE_BOOK}
    end
    if rewards[3] then
        rows[#rows+1]={kind="description",text="Choose one"}
        items(rewards[3])
    end
    return rows
end
local startDescription
local sunkenTempleOutdoorLeads={
    -- Distinct faction variants, same exact outdoor instruction in native 71139.
    [3380]="Find Marvon Rivetseeker in Tanaris outside the Sunken Temple.",
    [3445]="Find Marvon Rivetseeker in Tanaris outside the Sunken Temple.",
    [8250]="Find Sanath Lim-yo in Azshara and ask him for passage to Archmage Xylem.",
    [8254]="Find Ogtinc in Azshara, atop the cliffs northeast of the Ruins of Eldarath.",
}
-- Native 71139 objectivesText names these recipients, but supplies no waypoint.
local sunkenReadyHandoffs={
    [9053]="Bring the Putrid Vine to Torwa Pathfinder.",
    [1446]="Bring the Head of Jammal'an to the Atal'ai Exile in The Hinterlands.",
    [3528]="Turn in the Filled Egg of Hakkar to Yeh'kinya in Tanaris.",
    [4143]="Bring 5 samples of Atal'ai Haze to Muigin in Un'Goro Crater.",
    [4146]="Bring the Unloaded Zapper and 5 samples of Atal'ai Haze to Larion in Marshal's Refuge.",
}
local function outdoorDungeonLead(id)
    local text=sunkenTempleOutdoorLeads[id]
    if text then
        local locale=safe(GetLocale)
        if locale=="enUS" or locale=="enGB" then return text end
    end
end
function AT.GetDungeonGuideWalkthrough(q,p,result)
    if not q or not p or p.kind~="dungeon" then return {} end
    local rows={}
    local function step(text) rows[#rows+1]={kind="description",text=(#rows+1)..". "..text} end
    if q.held then
        local ref=AT.ForeverTurnInAreaReferences and AT.ForeverTurnInAreaReferences[q.id]
        local faction=safe(UnitFactionGroup,"player")
        local side=faction=="Alliance" and 1 or faction=="Horde" and 2
        -- BuildLevelGuide pairs the verified outdoor chart with the named
        -- recipient for either the live reward panel or a checked ready POI.
        local nativeActor=q.journeyDialogActor or q.journeyTurnInActor
        local nativeArea=validName(nativeActor)
            and positive(q.journeyTurnInMap) and field(mapInfo(q.journeyTurnInMap),"name")
        if q.status=="Turn in" and not q.journeyFailed and not q.journeyUnavailable and validName(nativeArea) then
            -- A validated outdoor receiver may be nowhere near the dungeon
            -- this player browsed. Keep the verified city in the next step.
            step("Turn in to "..nativeActor.." in "..nativeArea..".")
        elseif q.status=="Turn in" and not q.journeyFailed and not q.journeyUnavailable
            and not validName(q.journeyDialogActor or q.journeyTurnInActor)
            and ref and validName(ref[2]) and (ref[4]==0 or ref[4]==side)
            and validName(ref[1]) and (dungeonKey(ref[1])==dungeonKey(p.name)
                or validName(ref[5]) and dungeonKey(ref[5])==dungeonKey(p.name)) then
            -- An explicit dungeon scope may own a more specific subarea
            -- label. This remains guidance only, with no floor coordinates.
            step("Turn in at "..ref[2].." in "..(validName(ref[5]) and ref[1] or p.name)..".")
        elseif q.id==96987 and q.status=="Turn in" and q.confirmed and not q.journeyFailed and not q.journeyUnavailable
            and side==2 and not validName(nativeActor) and dungeonKey(p.name)==dungeonKey("City of Dalaran")
            and ref and ref[1]=="Dalaran, near the sewer entrance" and ref[2]=="Rexxie Copperclutch" and ref[4]==2
            and (safe(GetLocale)=="enUS" or safe(GetLocale)=="enGB") then
            step("Return to Rexxie Copperclutch near the Dalaran sewer entrance.")
        elseif q.id==8949 and q.status=="Turn in" and q.confirmed and not q.journeyFailed and not q.journeyUnavailable
            and not validName(nativeActor) and (dungeonKey(p.name)==dungeonKey("Dire Maul")
                or dungeonKey(p.name)==dungeonKey("Blackrock Spire"))
            and (safe(GetLocale)=="enUS" or safe(GetLocale)=="enGB") then
            -- 71139 names the recipient, not a waypoint; collecting in
            -- Blackrock Spire cannot move the hand-in out of Dire Maul.
            step("Return to Falrin Treeshaper in the Athenaeum in Dire Maul.")
        elseif sunkenReadyHandoffs[q.id] and q.status=="Turn in" and q.confirmed and not q.journeyFailed and not q.journeyUnavailable
            and not validName(nativeActor) and dungeonKey(p.name)==dungeonKey("Sunken Temple")
            and (safe(GetLocale)=="enUS" or safe(GetLocale)=="enGB") then
            step(sunkenReadyHandoffs[q.id])
        else
            step(AT.GetLevelGuideActionText(q) or "Check the objectives in your quest log.")
        end
    else
        if q.waitingForSpace then step(AT.GetLevelGuideActionText(q)) end
        local source=startDescription(q.giver)
        local when=q.waitingForSpace and "Once there is room: " or ""
        local pickup=result and AT.GetDungeonBrowsePickupProof(q,p,result)
        if q.giver and q.giver.carried then step(when.."Use the quest-starting item in your bags: "..source:gsub("^In bags: ","")..".")
        elseif pickup and pickup.kind=="point" then
            local where=outdoor(pickup.map)==pickup.map and "Pick up before entering: " or "Pick up: "
            step(when..where..startDescription({map=pickup.map,x=pickup.x,y=pickup.y,name=pickup.actor})..".")
        elseif pickup and pickup.kind=="area" then
            local area=field(mapInfo(pickup.map),"name")
            step(when..(validName(pickup.actor) and ("Ask "..pickup.actor.." in "..area..".") or ("Check the offer in "..area.."."))
                .." Exact position not verified.")
        elseif result and q.confirmed and q.status=="Pick up" and not pickup then
            step("No verified pickup map. Check the quest giver before entering.")
        elseif q.giver and q.giver.pickup then step(when..source..". Use the item to begin the quest.")
        elseif q.giver and q.giver.startReference then step("Possible pickup: "..source..". Confirm the offer before traveling.")
        elseif source~="" then step(when..(q.confirmed and "Pick up: " or "Check this recorded starter: ")..source..".")
        elseif validName(q.journeyLiveOfferActor) then step(when.."Accept the quest from "..q.journeyLiveOfferActor..".")
        else step("The pickup location is not recorded. Check the available quest marker before traveling.") end
        local lead=dungeonKey(p.name)==dungeonKey("Sunken Temple") and outdoorDungeonLead(q.id)
        step(lead or "Complete the listed quest objectives for "..p.name..".")
    end
    if not q.journeyFailed and not q.journeyUnavailable and (not q.held or q.status=="In log") then
        -- A passive preview, not a ready-to-turn-in claim or a waypoint.
        -- Keep the same handoff visible during active objectives, but never
        -- advertise a failed/unavailable quest or repeat the ready step.
        -- Only show a stationary, faction-compatible, unambiguous recipient.
        local faction=safe(UnitFactionGroup,"player")
        local side=faction=="Alliance" and 1 or faction=="Horde" and 2
        local endpoint,ambiguous
        local function inspect(pack)
            for _,r in ipairs(pack and pack[q.id] or {}) do
                if (r[6]==0 or r[6]==side) and r[4]==1 and positive(r[5])
                    and validName(r[7]) and outdoor(r[1])==r[1] then
                    if endpoint and (endpoint[1]~=r[1] or endpoint[5]~=r[5] or endpoint[7]~=r[7]) then ambiguous=true;break end
                    endpoint=r
                end
            end
        end
        inspect(AT.ForeverVerifiedEndpointReferences)
        inspect(AT.ForeverSupplementalTurnInReferences)
        local area=endpoint and not ambiguous and field(mapInfo(endpoint[1]),"name")
        if validName(area) then
            local when=q.held and "Once your quest log says it is ready, return to "
                or "After the objectives are complete, return to "
            step(when..endpoint[7].." in "..area..".")
        elseif not ambiguous then
            -- Explicitly scoped subarea references are safe to preview as
            -- text; they never establish coordinates or an available NPC.
            local ref=AT.ForeverTurnInAreaReferences and AT.ForeverTurnInAreaReferences[q.id]
            if ref and (ref[4]==0 or ref[4]==side) and validName(ref[1]) and validName(ref[2])
                and (validName(ref[5]) and dungeonKey(ref[5])==dungeonKey(p.name)
                    or ref[3]==false and not validName(ref[5]) and dungeonKey(ref[1])==dungeonKey(p.name)) then
                step("When the quest is ready, look for "..ref[2].." in "..ref[1]..".")
            end
        end
    end
    if q.held and q.status=="Turn in" and not q.journeyFailed and not q.journeyUnavailable then
        local locale=safe(GetLocale)
        if locale=="enUS" or locale=="enGB" then
            local _,_,class=safe(UnitClass,"player")
            local faction=safe(UnitFactionGroup,"player")
            local _,_,race=safe(UnitRace,"player")
            local dungeon=dungeonKey(p.name)
            local epicMount=(dungeon==dungeonKey("Dire Maul") and q.id==7631 and class==9
                and (faction=="Alliance" or faction=="Horde"))
                or (dungeon==dungeonKey("Scholomance") and class==2 and
                    (q.id==7647 and faction=="Alliance" and (race==1 or race==3)
                    or q.id==97185 and faction=="Horde" and race==5))
            -- Blizzard's Dec 4 Forever hotfix grants riding on these final
            -- turn-ins. This is a reward note, not a riding-skill diagnosis.
            if epicMount then step("Completing this mount quest also teaches Journeyman Riding.") end
        end
    end
    return rows
end
local function nextDungeonStep(q,snapshot)
    local split=q and q.journeySplitDungeonProgress
    if not (q and q.held and q.status=="In log" and not q.journeyFailed and not q.journeyUnavailable
        and type(split)=="table" and split[q.journeySplitDungeonID]==false and split.pending==1
        and validName(split.remainingDungeon)) then return end
    local target="dungeon:"..dungeonKey(split.remainingDungeon)
    for _,place in ipairs(snapshot and snapshot.places or {}) do
        if place.kind=="dungeon" and place.id==target and positive(place.artMap) then
            for _,candidate in ipairs(place.quests or {}) do
                if candidate.id==q.id and candidate.held and candidate.status=="In log"
                    and not candidate.journeyFailed and not candidate.journeyUnavailable
                    and candidate.journeyBrowseMap==place.artMap then
                    return candidate,place.artMap
                end
            end
        end
    end
end
AT.GetLevelGuideNextDungeonStep=nextDungeonStep
function AT.GetDungeonBrowseStatusText(q,wait)
    if q.journeyFailed then return "Quest failed" end
    if q.held then return q.status=="Turn in" and not wait and "Ready to turn in" or "In progress" end
    return q.status
end
local function drawGuideObjectives(w,q,location,place)
    local panel,content=w.objectives,w.objectivesContent
    local rows=AT.GetLevelGuideObjectiveRows(q.id)
    if w.mode=="dungeons" and place then
        local steps=AT.GetDungeonGuideWalkthrough(q,place,w.result)
        for i=#steps,1,-1 do table.insert(rows,1,steps[i]) end
    end
    local rewards=AT.GetLevelGuideRewardRows(q.id)
    if #rewards>0 then
        rows[#rows+1]={kind="description",text="Quest Rewards"}
        for _,r in ipairs(rewards) do rows[#rows+1]=r end
    end
    local info=location or startDescription(q.giver)
    if w.mode=="dungeons" and q.held then
        local phase=AT.GetDungeonBrowseStatusText(q,w.dungeonRewardWaits and w.dungeonRewardWaits[q.id])
        panel.start:SetText(phase..(info~="" and "\n"..info or ""))
    else panel.start:SetText(info~="" and info or "Quest start not recorded") end
    local startH=max(13,min(43,safe(panel.start.GetStringHeight,panel.start) or 13))
    panel.scroll:ClearAllPoints()
    panel.scroll:SetPoint("TOPLEFT",9,-31-startH);panel.scroll:SetPoint("BOTTOMRIGHT",-9,6)
    if panel.questID~=q.id then panel.scroll:SetVerticalScroll(0) end
    panel.questID=q.id
    panel.title:SetText(q.name)
    for _,row in ipairs(panel.rows) do row:Hide() end
    panel.text:SetShown(#rows==0)
    if #rows==0 then panel.text:SetText("No objective details are available.") end
    local offset=0
    for i,data in ipairs(rows) do
        local row=panel.rows[i]
        if not row then
            row=CreateFrame("Frame",nil,content)
            panel.rows[i]=row
            row.icon=row:CreateTexture(nil,"ARTWORK");row.icon:SetSize(20,20);row.icon:SetPoint("TOPLEFT",0,0)
            row.text=label(row,"GameFontHighlight","",palette.ink)
            row.text:SetWordWrap(true)
        end
        row:ClearAllPoints();row:SetPoint("TOPLEFT",0,-offset)
        local withIcon=data.kind~="description"
        row.text:ClearAllPoints();row.text:SetPoint("TOPLEFT",withIcon and 27 or 0,-1)
        row.text:SetWidth(max(20,content:GetWidth()-(withIcon and 30 or 3)))
        local detail=data.text
        if not data.done and validName(data.sourceHint) then
            detail=detail.."  |cff9bd6d4"..data.sourceHint.."|r"
        elseif validName(data.source) and not detail:find(data.source,1,true) then
            detail=detail.."  |cff9bd6d4Loot: "..data.source.."|r"
        end
        row.text:SetText(detail)
        row.text:SetTextColor(unpack(data.done and palette.teal or data.kind=="description" and palette.dim or palette.ink))
        row.icon:SetShown(withIcon)
        if withIcon then
            row.icon:SetTexture(data.icon)
            row.icon:SetTexCoord(0,1,0,1)
            if positive(data.display) and SetPortraitTextureFromCreatureDisplayID then
                local ok,result=pcall(SetPortraitTextureFromCreatureDisplayID,row.icon,data.display)
                if not ok or result==false then row.icon:SetTexture(data.icon) end
            end
        end
        row:SetSize(content:GetWidth(),max(withIcon and 23 or 18,(safe(row.text.GetStringHeight,row.text) or 16)+5))
        offset=offset+row:GetHeight();row:Show()
    end
    content:SetHeight(max(25,offset+3))
    local scroll=panel.scroll
    scroll:SetVerticalScroll(min(scroll:GetVerticalScroll(),max(0,content:GetHeight()-scroll:GetHeight())))
end
startDescription=function(g)
    if not g then return "" end
    local mapName=positive(g.map) and field(mapInfo(g.map),"name")
    if g.pickup then
        local item=safe(C_Item and C_Item.GetItemNameByID,g.item) or safe(GetItemInfo,g.item)
        if not validName(item) and not requestedItems[g.item] then
            requestedItems[g.item]=true;safe(C_Item and C_Item.RequestLoadItemDataByID,g.item)
        end
        local what=validName(item) and item or ("item #"..g.item)
        if g.carried then return "In bags: "..what end
        if not mapName and validName(g.sourceArea) and (not GetLocale or GetLocale()=="enUS" or GetLocale()=="enGB") then mapName=g.sourceArea end
        if validName(g.sourceName) then
            if g.sourceKind==4 then return "Combine "..g.sourceName.." to make "..what..(mapName and ("  |  "..mapName) or "") end
            return (g.sourceKind==3 and "Buy " or g.sourceKind==2 and "Loot " or "Drop: ")..what.." from "..g.sourceName..(mapName and ("  |  "..mapName) or "")
        end
        return g.source and ("Drop: "..what)..(mapName and ("  |  "..mapName) or "") or ("Starts with "..what)
    end
    local who=validName(g.name) and g.name or "Quest start"
    if g.locationLead and validName(g.sourceArea) then return who.." at "..g.sourceArea.." | Confirm in game" end
    if g.startReference then who="Likely: "..who end
    if not validPoint(g.x,g.y) then return who.."  |  Location not recorded" end
    return ("%s  |  %s %.1f, %.1f"):format(who,mapName or "Map",g.x*100,g.y*100)
end
-- Single-quest read-only lookup for Share Verify. Reuse the source tables
-- and faction/ambiguity checks without building the whole Level Guide.
function AT.GetShareQuestStart(q,origin,dungeon)
    if not positive(q) then return end
    local faction=safe(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2 or -1
    local locale=safe(GetLocale)
    local english=not locale or locale=="enUS" or locale=="enGB"
    local objectArea=AT.LevelGuideWorldStartAreas and AT.LevelGuideWorldStartAreas[q]
    if objectArea then
        if objectArea[2]~=0 and objectArea[2]~=side then return end
        local area=field(mapInfo(objectArea[1]),"name")
        -- Several actual object starts: name the source but do not choose a
        -- coordinate or silently fall back to the item supplied on acceptance.
        if english then return "Starts at: "..objectArea[3]..(validName(area) and ("  |  "..area) or "") end
        return validName(area) and ("Starts at: "..area) or nil
    end
    local g=chooseGiver(q,{map=origin,kind=dungeon and "dungeon"},side,nil)
    if not g then return end
    local area=positive(g.map) and field(mapInfo(g.map),"name")
    if not positive(g.map) and positive(origin) and not validName(g.sourceArea) then area=field(mapInfo(origin),"name") end
    if g.pickup then
        local item=safe(C_Item and C_Item.GetItemNameByID,g.item) or safe(GetItemInfo,g.item)
        if not validName(item) and not requestedItems[g.item] then
            requestedItems[g.item]=true;safe(C_Item and C_Item.RequestLoadItemDataByID,g.item)
        end
        local what=validName(item) and item or ("Item #"..g.item)
        local source=english and validName(g.sourceName) and g.sourceName or nil
        local place=english and validName(g.sourceArea) and g.sourceArea or nil
        local detail=what..(source and (" from "..source) or "")
        if place then detail=detail.."  |  "..place end
        if validName(area) then detail=detail.."  |  "..area end
        if g.sourceKind==4 and source then return "Combine "..source.." to make "..what..(place and ("  |  "..place) or "") end
        return "Pickup: "..detail
    end
    local name=english and validName(g.name) and g.name
    if not name and not validName(area) then return end
    local coords=validName(area) and validPoint(g.x,g.y) and ("%s %.1f, %.1f"):format(area,g.x*100,g.y*100)
    return (g.startReference and "Likely starts at: " or "Starts at: ")..(name or coords or area)..(name and (coords or area) and ("  |  "..(coords or area)) or "")
end

-- Verified item objectives, not the later outdoor hand-ins described by
-- the catalog summaries. These lines describe the goal, not live progress
-- or an exact dungeon floor, and are never shown over a live objective row.
-- Thirteen same-title 71139 phases; match only the native quest ID.
-- Use the existing authored summaries as text, never as route points.
local stalvanColdPhases={
    [66]=true,[67]=true,[68]=true,[69]=true,[70]=true,[72]=true,[74]=true,
    [75]=true,[78]=true,[79]=true,[80]=true,[97]=true,[98]=true,
}
local exactColdGoals={
    [916]="Loot 10 Webwood Venom Sacs from Webwood Spiders north of Aldrassil. Bring them to Gilshalan Windwalker.",
    [917]="Loot the Webwood Eggs object for one Webwood Egg, then bring it to Gilshalan Windwalker in Aldrassil.",
    [918]="Loot 8 Timberling Seeds from timberlings around Lake Al'Ameth. Bring the seeds to Denalan.",
    [919]="Gather 12 Timberling Sprouts from the ground around Lake Al'Ameth, then bring them to Denalan.",
    [96812]="Return to Orphan Matron Aria in Dalaran and report that Sergeant Danneth intends to take in Randal.",
    [96797]="Look for Sergeant Danneth at Nethergarde Keep in the Blasted Lands.",
    [96798]="Look for Sergeant Danneth inside Serpent's Coil, southeast of Nethergarde Keep.",
    [96799]="Speak with Sergeant Danneth at Nethergarde Keep.",
    [96811]="Escort Sergeant Danneth out of Serpent's Coil and back to Nethergarde Keep.",
    [2902]="Look for the Woodpaw Battle Map in the gnoll camps south of Camp Mojache.",
    [2903]="Bring the Woodpaw Battle Plans back to Hadoken Swiftstrider in Camp Mojache.",
    [4281]="Take the Undelivered Parcel to Falfindel Waywarder in Thalanaar, in southeastern Feralas.",
    [2976]="Take the Crate of Grimtotem Horns to Belgrom Rockmaul in Orgrimmar's Valley of Honor.",
    [7732]="Take the Camp Mojache Zukk'ash Report to Zilzibin Drumlore in the Drag in Orgrimmar.",
    [4542]="Take the Urgent Message southeast to Cliffwatcher Longhorn at Freewind Post. Avoid the nearby Grimtotem.",
    [4767]="Follow the canyon walls northwest from Freewind Post to the ramp into Highperch. Gather 10 wyvern eggs for Elu.",
    [98069]="Recover 8 Stolen Freewind Supplies from harpies west of Freewind Post, at the base of the cliffs or in the cave above.",
    [98070]="In Screeching Canyon, defeat 5 Screeching Harpies, 5 Screeching Roguefeathers, and 5 Screeching Windcallers. Return to Jandia.",
    [5088]="At Darkcloud Pinnacle, use the Incendia Powder on the sacred Fire of Life to summon Arikara. Defeat her and collect the Arikara Serpent Skin.",
    [93615]="Find and check on Shalla'kal's kittens Solstice, Whisperfur, and Brie in the wilds of Mount Hyjal.",
    [93831]="Look for Bear Berries in the shade of trees in Mount Hyjal. Gather 30 for Osi Mistpaw.",
    [93832]="Destroy 6 Eternal Sentry gargoyles at the destroyed Alliance base in upper Hyjal, then report to Elder Mistpaw.",
    [93833]="Collect 5 owl bodies in Mount Hyjal and bring them to Elder Pinespeaker in Barkskin Burrow.",
    [93407]="Gather 18 thorn seeds from thorn bushes in the forests at the summit of Mount Hyjal.",
    [93759]="Gather 2 Hyjal Venison Cuts from untainted Hyjal Stags and 6 Scarlet Dart Tubers from the nearby green areas.",
    [96321]="Bring the Faintly Glowing Staff to the Curious Crow in Mount Hyjal.",
    [99670]="Return to Jereman at the Cradle of Tranquility in Mount Hyjal.",
    [96959]="Light the south and southeast bonfires in Dae'gun, then report back to Yashiro.",
    [96983]="Fight alongside Yashiro through the ruins of Dae'gun.",
    [97009]="Collect 12 Felhound Spikes from Defiling Hounds in Dae'gun.",
    [95793]="Defeat 12 Felguard Sentinels in the ruins of Dae'gun, east of Witherbeard.",
    [93197]="Carry Sebelia’s mail parcels down from the summit camp in Mount Hyjal to Innkeeper Vizzie in Everlook.",
    [93269]="Take the mail from Everlook back to Innkeeper Sebelia at the summit camp on Mount Hyjal.",
    [92009]="Carry the crate gently to Kaylaena Springwhisper in Mount Hyjal before the shipment expires. If riding, take it slowly.",
    [96796]="Take the Spare Part to Kaylaena Springwhisper’s workshop in the northern hills of lower Hyjal.",
    [92171]="Go to the Shrine of Aviana on Mount Hyjal and ask Skylord Omnuron for help.",
    [91952]="Leave Felwood and find the hermit Ketharas on Mount Hyjal to investigate the source of the corruption.",
    [91754]="Look for Untainted Soil in the uncorrupted foothills southeast of Hyacinth.",
    [91755]="Collect Verdant Leaves from Tainted Shrubbery in the Hyjal foothills.",
    [95569]="Search abandoned nests at the base of trees north and east of Ketharas for Hyjal Owl Eggs.",
    [92335]="Look for Azgalor's Ashes in the middle of the ruins of Dae'gun.",
    [92500]="Search in or near the Wormwing harpy nests for the Jewel of the Horizon.",
    [92014]='Collect 9 Rustleaf Fox Tails from the foxes near the boulders by Johun "Punchy" Dillas in Hyjal.',
    [96992]="Search the burned Alliance buildings around the Cradle of Tranquility for 30 Nails and 6 Metal Brackets.",
    [92593]="Enter the ruined Horde base at Dae'gun and scout a high vantage point, then report back to Johun.",
    [96676]='Deliver the Alliance Equipment to Johun "Punchy" Dillas at his base camp in Hyjal.',
    [96494]="Find the Blackthorne reinforcement point at the entrance to Hyjal Summit. This is a scouting objective, not a boss encounter.",
    [96529]="Deliver the Blackthorne Information to Master Mathias Shaw in Stormwind.",
    [91688]="Travel to the Summit of Eternity in Mount Hyjal and tell the druids that the survivors are still alive.",
    [95248]="Travel to the Summit of Eternity in Mount Hyjal and tell the druids that the survivors are still alive.",
    [96025]="Follow the road east up to the summit of Mount Hyjal to meet Elaena's friend, Thisalee Crow.",
    [1679]="Speak to Muren Stormpike in the Hall of Arms in Ironforge's Military Ward.",
    [1680]="Speak to Tormus Deepforge at the Great Forge in Ironforge.",
    [1684]="Speak to Elanaria at the Warrior's Terrace in Darnassus.",
    [1698]="Speak to Yorus Barleybrew at the Lakeshire Inn in Redridge Mountains.",
    [1718]="Travel to Fray Island south of Ratchet in the Barrens and speak to Klannoc Macleod.",
    [1638]="Speak with Harry Burlguard in the Pig and Whistle in Old Town, Stormwind.",
    [1639]="Speak with Bartleby at the end of the Pig and Whistle bar in Stormwind.",
    [1640]="Defeat Bartleby in the tavern brawl, then speak to him.",
    [1665]="Bring Bartleby's Mug back to Harry Burlguard in the Pig and Whistle.",
    [1505]="Speak with Uzzek south of Far Watch Post in the Barrens.",
    [1498]="Hunt lightning hides and thunder lizards at Thunder Ridge in Durotar for 5 Singed Scales. Then return to Uzzek at Far Watch Post.",
    [1502]="Head east from the Crossroads to find Thun'grim Firegaze at his hilltop camp in the Barrens.",
    [1642]="Speak to Duthorian Rall in Stormwind.",
    [1643]="Find Stephanie Turner in the Trade District of Stormwind.",
    [1644]="Bring 10 Linen Cloth to Stephanie Turner in Stormwind.",
    [1646]="Speak to Tiza Battleforge in Ironforge.",
    [1647]="Find John Turner on the outer ring of Ironforge.",
    [1648]="Bring 10 Linen Cloth to John Turner in Ironforge.",
    [1778]="Return to Tiza Battleforge in Ironforge.",
    [1779]="Take the Symbol of Life and speak with Muiredon Battleforge in Ironforge.",
    [1780]="Return to Duthorian Rall in Stormwind.",
    [1781]="Take the Symbol of Life to Gazin Tenorm in Stormwind.",
    [1785]="Speak to Tiza Battleforge in Ironforge.",
    [1788]="Speak to Duthorian Rall in Stormwind.",
    [1758]="Speak with Krom Stoutarm at the library in Ironforge about the Tome of the Cabal.",
    [1801]="Speak with Jorah Annison, the Undercity cartographer, about the Tome of the Cabal.",
    [1802]="Find the Moldy Tome and Tattered Manuscript by checking the centaur in Thousand Needles and the coast west of Southshore. Bring both to Krom Stoutarm in Ironforge.",
    [1803]="Find the Moldy Tome and Tattered Manuscript by checking the centaur in Thousand Needles and the coast west of Southshore. Bring both to Jorah Annison in the Undercity.",
    [1806]="Stay with Jordan Stilwell at the forge in Ironforge and wait for him to finish your weapon.",
    [1649]="Speak to Duthorian Rall in Stormwind.",
    [1650]="Find Daphne Stilwell in Westfall.",
    [1651]="Defend Daphne Stilwell against the Defias at her house in Westfall. Both of you must survive. Speak to Daphne afterward.",
    [1652]="Return to Duthorian Rall in Stormwind.",
    [1653]="Speak to Jordan Stilwell in Ironforge before starting the weapon trial.",
    [4122]="Use the Thorium Shackles on Grark Lorkrub at the Blackrock fortress in the Burning Steppes.",
    [4121]="Escort Grark Lorkrub through Blackrock Mountain from Burning Steppes to Searing Gorge. Keep the Thorium Shackles for Lexlort.",
    [3382]="Defend Captain Vanessa Beltis, her crew, and the Horizon Scout's passengers against the naga attack. The captain must survive.",
    [93125]="Escort Rokren safely out of the Outcast Hideaway in Desolace while maintaining your Gelkis reputation. Then report to Nerlokh near the Valley of Bones.",
    [93572]="Protect the draenei refugees as they pass through Kum'isha's rift to Outland. Keep all the refugees alive.",
    [4881]="Warn Kanati Greycloud at Whitereach Post in Thousand Needles about the Centaur Assassins.",
    [4966]="Defend Kanati Greycloud at Whitereach Post in Thousand Needles from the Centaur Assassins.",
    [94969]="Escort Marcus Tilwell to safety. Stay with him until the escort completes.",
    [87491]="Escort the captive fire elemental out of Dun Modr in the Wetlands. Stay with it until it is safely out.",
    [91696]="Escort the Barkskin Matriarch and her pup out of Deadwood Den. Stay close and defend them until they return to Barkskin Burrow.",
    [93585]="Protect Father Tuttle as you escort him to the Harborage in Swamp of Sorrows. After the escort, report to Magtoor.",
    [94556]="Escort Jom-jom safely back to Clugfist at Bolder'ok in Riverglades.",
    [665]="Defend Professor Phizzlethorpe on the way to the cave while he charges the goggles, then escort him back to Faldir's Cove.",
    [667]="Stay with Shakes O'Breen at Faldir's Cove and protect him from the Daggerspine attack. Use the cannon to drive the naga back.",
    [1440]="Escort Dalinda Malem to safety out of Thunder Axe Fortress, then return to Vahlarriel Demonslayer in Desolace.",
    [6482]="Escort Ruul out of Thistlefur territory, then report to Yama Snowhoof at Splintertree Post.",
    [6544]="Help Torek attack Silverwing Outpost and defeat Duriel Moonfire. Report to Ertog Ragetusk at Splintertree Post when done.",
    [1144]="Escort Willix the Importer out of Razorfen Kraul. Stay with him until he reaches safety.",
    [2904]="Escort Kernobee to the Clockwerk Run exit in Gnomeregan, then report to Scooty in Booty Bay.",
    [4901]="Defend Ranshalla while she reactivates the Altar of Elune in Winterspring. Then report to Erelas Ambersky in Rut'theran Village.",
    [5203]="Recover Lightforge and Arko'narin's equipment with her, then keep her safe as she escapes Shadow Hold. Report to Jessir Moonbow near the Ashenvale border in Felwood.",
    [6523]="Escort Kaya Flathoof to Camp Aparaje, then return to Makaba Flathoof near the southeastern edge of Stonetalon Mountains.",
    [6641]="Keep Muglash safe on the way to the brazier. Put out the brazier, then defend him against the naga and defeat Vorsha. Report to the Warsong Runner at Zoram'gar Outpost.",
    [660]="Protect Kinelory until she returns to Quae in Hillsbrad Foothills.",
    [898]="Escort Gilthares Firebough to safety, then report to Captain Brightsun in Ratchet.",
    [4261]="Escort Arei to safety out of Felwood, then speak with Kayneth Stillwind in Forest Song, in eastern Ashenvale.",
    [4904]="Escort Lakota Windsong out of Darkcloud Pinnacle, then speak with Thalia Amberhide at Freewind Post.",
    [6132]="Rescue Melizza Brimbuzzle from the Valley of Spears, then speak with Hornizz Brimbuzzle at the camp by the Kodo Graveyard.",
    [863]="Protect Wizzlecrank and his stolen goblin shredder on the way to Ratchet. Report to Sputtervalve after the escort.",
    [4245]="Escort A-Me 01 back to Karna Remtravel in Un'Goro Crater. Stay with A-Me until the escort finishes.",
    [4770]="Escort Pao'ka Swiftmountain safely out of Highperch, then report to Motega Firemane at Whitereach Post.",
    [155]="Stay close to the Defias Traitor and escort him to the Defias hideout in Westfall. Then report to Gryan Stoutmantle.",
    [219]="Protect Corporal Keeshan on the way out of the cave and back to town in Redridge Mountains. Then speak with Marshal Marris.",
    [435]="Escort Erland past the wolves to Deathstalker Rane Yorick in Silverpine Forest.",
    [938]="Escort Mist to Sentinel Arynia Cloudsbreak at the moonwell near the Oracle Tree. This escort has a 9-minute time limit.",
    [994]="Protect Volcor as you fight your way down to the road in Darkshore. Then report to Terenthis in Auberdine.",
    [995]="Sneak out of the furbolg cave in Darkshore. Volcor heads to Auberdine on his own; meet Terenthis there.",
    [5713]="Defend Sentinel Aynasha while she prepares and applies the antidote. Then speak with Sentinel Onaeya at Maestra's Post in Ashenvale.",
    [5821]="Protect the Gizelton Caravan past the Kolkar Centaur village in Desolace. Then visit Smeed at Scrabblescrew's Camp.",
    [5943]="Protect the Gizelton Caravan through Mannoroc Coven in Desolace. Then visit Smeed at Scrabblescrew's Camp.",
    [1222]="Keep Stinky Ignatz safe while he looks for bogbean leaves in Dustwallow Marsh, then speak with Morgan Stern in Theramore.",
    [1270]="Keep Stinky Ignatz safe while he looks for bogbean leaves in Dustwallow Marsh, then speak with Mebok Mizzyrix in Ratchet.",
    [1393]="Escort Galen out of Fallow Sanctuary. Once he's safe, open the strongbox at his camp north of Stonard.",
    [2742]="Escort Rin'ji out of Quel'Danil Lodge. Once he's safe, look for his hidden tablet at the Overlook Cliffs to the east.",
    [2782]="Take Rin'ji's tablet to Oran Snakewrithe in the Magic Quarter of the Undercity.",
    [648]="Escort OOX-17/TN to Steamwheedle Port in Tanaris. After the escort, report to Oglethorpe Obnoticus in Booty Bay.",
    [836]="Escort OOX-09/HL to the shoreline beyond Overlook Cliff in the Hinterlands. After the escort, report to Oglethorpe Obnoticus in Booty Bay.",
    [2767]="Escort OOX-22/FE to the Forgotten Coast dock in Feralas. After the escort, report to Oglethorpe Obnoticus in Booty Bay.",
    [2932]="Gather skulls from Witherbark trolls. Place Nimboya's Laden Pike at Hiri'watha or Zun'watha in the Hinterlands, then report to Nimboya in Stranglethorn.",
    [2937]="Read the parchment at the altar of Shadra'Alor in the Hinterlands. Defeat Shadra, collect her venom and return to Apothecary Lydon in Tarren Mill.",
    [2995]="Burn the Highvale Records, Notes and Report at Quel'Danil Lodge in the Hinterlands, then report to Oran Snakewrithe in the Undercity.",
    [7840]="Recover Lard's Lunch from the island north of Revantusk Village. Watch for Vilebranch trolls and take the lunch back to Lard.",
    [1661]="Speak with Duthorian Rall in Stormwind to learn Summon Warhorse.",
    [94971]="Speak with Danitha Morr at Bandarion Keep to learn to summon your Warhorse.",
    [94436]="Speak with Deathguard Billmuth at Bandarion Keep.",
    [94438]="Use the Symbol of Life to resurrect Deathguard Falgan in Venomweb Vale.",
    [94440]="Recover the Scarlet Crusade Attack Plans from Scarlet Crusaders in Venomweb Vale, then return to Deathguard Billmuth at Bandarion Keep.",
    [6121]="Travel to Nighthaven in Moonglade and speak with Dendrite Starblaze.",
    [6126]="Travel to Nighthaven in Moonglade and speak with Dendrite Starblaze.",
    [6127]="Use the Empty Dreadmist Peak Sampler at a pool on the summit. Bring the filled sampler to Tonga Runetotem at the Crossroads.",
    [1796]="Bring Robes of Arcana to Menara Voidrender in Ratchet. A tailor can make the robes, or you can buy them from another player.",
    [4781]="Bring one Gold Bar to Xizk Goodstitch in Booty Bay so he can spin the gold thread.",
    [4786]="Wait nearby while Menara Voidrender makes the robe, then speak to her again.",
    [4737]="Find Menara Voidrender in Strahad's tower above Ratchet.",
    [4739]="Find Menara Voidrender in Strahad's tower above Ratchet.",
    [4965]="Find Menara Voidrender in Strahad's tower above Ratchet.",
    [4967]="Find Menara Voidrender in Strahad's tower above Ratchet.",
    [4961]="Defeat the Demon of the Orb, then speak with Tabetha in Dustwallow Marsh.",
    [4487]="Speak with Strahad Farsan in Ratchet.",
    [4488]="Speak with Strahad Farsan in Ratchet.",
    [4489]="Speak with Strahad Farsan in Ratchet.",
    [4490]="Speak with Strahad Farsan in Ratchet to learn Summon Felsteed.",
    [1799]="Speak to Menara's acolytes in the tower above Ratchet and choose one path. Then bring an Infernal Orb to Tabetha in Dustwallow Marsh.",
    [4962]="Use the Felhas Ruby on a Felhound in Desolace. Bring the ruby and its Imprisoned Felhound Spirit back to Menara Voidrender in the Barrens.",
    [4963]="Use the Infus Emerald on an Infernal in Desolace. Bring the emerald and its Imprisoned Infernal Spirit back to Menara Voidrender in the Barrens.",
    [4964]="Wait for Menara Voidrender to complete the Orb of Dar'Orahil, then speak to her again in the Barrens.",
    [4975]="Wait for Menara Voidrender to complete the Orb of Noh'Orahil, then speak to her again in the Barrens.",
    [4976]="Bring the Cleansed Infernal Orb to Menara Voidrender in the Barrens.",
    [1738]="Retrieve the Heartswood in Ashenvale. Bring it to Gakin the Darkbinder in the Mage Quarter of Stormwind.",
    [1739]="Use the Heartswood Core to summon and subdue a Succubus. Return the core to Gakin the Darkbinder in the Slaughtered Lamb.",
    [1783]="Use the Symbol of Life to resurrect Narm Faulk in Dun Morogh.",
    [1784]="Retrieve a Dark Iron Script from the Dark Iron dwarves near Helm's Bed. Return it to Muiredon Battleforge in Ironforge.",
    [1786]="Use the Symbol of Life to resurrect Henze Faulk in Elwynn Forest.",
    [1787]="Retrieve a Defias Script from a Defias Rogue Wizard in Elwynn Forest. Return it to Gazin Tenorm in Stormwind.",
    [1795]="Use the Tome of the Cabal to summon and subdue a Felhunter. Return the tome to Strahad Farsan in Ratchet.",
    [1804]="Bring the Reconstructed Tome and 3 Rods of Channeling to Strahad Farsan in Ratchet.",
    [1805]="Bring the Reconstructed Tome and 3 Rods of Channeling to Strahad Farsan in Ratchet.",
    [5929]="Speak with the Great Bear Spirit in northwestern Moonglade about the nature of the bear. Return to Dendrite Starblaze in Nighthaven.",
    [5930]="Speak with the Great Bear Spirit in northwestern Moonglade about the nature of the bear. Return to Dendrite Starblaze in Nighthaven.",
    [5931]="Return to Mathrengyl Bearwalker in Darnassus.",
    [5932]="Return to Turak Runetotem in Thunder Bluff.",
    [1471]="Use the Runes of Summoning to summon and subdue a Voidwalker. Return the runes to Carendin Halgar in the Magic Quarter of the Undercity.",
    [1504]="Use the Glyphs of Summoning to summon and subdue a Voidwalker. Return the glyphs to Gan'rul Bloodeye in Orgrimmar.",
    [1689]="Use the Bloodstone Choker to summon and subdue a Voidwalker. Return the choker to Gakin the Darkbinder in Stormwind.",
    [94013]="Use the Taming Rod on a Vuldren Alpha in the Gustberry Lowlands. Practice your skills, then return the rod to Quel'ana Quickgale in Valanaar.",
    [94978]="Use the Taming Rod on a Windsong Crawler near the water. Practice your skills, then return the rod to Quel'ana Quickgale in Valanaar.",
    [94979]="Use the Taming Rod on an Ornery Galestrider in the Gustberry Lowlands. Practice your skills, then return the rod to Quel'ana Quickgale in Valanaar.",
    [92102]="Use the Embroidered Scabbard at the broken cannon in Mourning's Rest, Mount Hyjal, to meet the Veteran of the Third War.", -- Praise; distinct from the later Elderwild overlook
    [93551]="Use the Embroidered Scabbard at the broken cannon in Mourning's Rest, Mount Hyjal, to meet the Veteran of the Third War.",
    [91548]="Use the Sin'dorei Tome of Summoning at the Altar of Storms in the Blasted Lands. Defeat Vek'zol and loot his heart.", -- exact native summon; no new pin
    [95805]="Carry the Smoldering Incense to the shrine of An'she and Mu'sha in the southeastern hills within 10 minutes.", -- native quest limit, not a live countdown
    [97169]="Use the Divination Scryer in the Great Ossuary basement in Scholomance. Defeat the spirits, then Death Knight Darkreaver. Take his head to Eldrun Stormbreaker in Ironforge.",
    [8318]="Collect 10 Encrypted Twilight Texts from Twilight's Hammer cultists in Silithus, then bring them to Bor Wildmane at Cenarion Hold.",
    [7631]="Read Mor'zul's Instructions and perform the ritual at Immol'thar's prison in Dire Maul. Summon the Xorothian Dreadsteed, defeat it, then bind its spirit.",
    [7647]="Use the Divination Scryer in Scholomance's Great Ossuary basement. Judge the spirits and defeat Darkreaver, then bring the Charger's Redeemed Soul and Blessed Enchanted Barding to Darkreaver's Fallen Charger.",
    [97185]="Use the Divination Scryer in the Great Ossuary basement in Scholomance. Judge and defeat the spirits, then defeat Darkreaver. Give the Spirit of Retribution and Blessed Enchanted Barding to Darkreaver's Fallen Charger.",
    [6622]="Use the Triage Bandages to save 15 patients before 6 die. Treat Critically Injured first, then Badly Injured, then Injured.", -- native Horde Triage
    [6624]="Use the Triage Bandages to save 15 patients before 6 die. Treat Critically Injured first, then Badly Injured, then Injured.", -- native Alliance Triage
    [79677]="Collect a Hybrid Haunch and the Smuggler's Spice Blend for Skonk in Arathi Highlands. Party members can read Skonk's list.", -- native ingredient IDs 213526/213527
    [79678]="Taste-test the recipe with Skonk in Arathi Highlands.", -- exact native follow-up, no objective coordinates
    [96931]="Touch the Crow Effigy on the bridge overlooking the Cradle of Tranquility to summon Jereman.", -- exact native Hyjal objective; text only
    -- The final Stranglethorn hunts use exact quest/item/NPC bindings,
    -- not the other stages with the same Tiger/Panther/Raptor Mastery title.
    [188]="Defeat Sin'Dall in Stranglethorn Vale. Loot the Paw of Sin'Dall and return to Ajeck Rouack at Nesingwary's Expedition.",
    [193]="Defeat Bhag'thera in Stranglethorn Vale. Loot the Fang of Bhag'thera and return to Sir S. J. Erlgadin at Nesingwary's Expedition.",
    [197]="Defeat Tethis in Stranglethorn Vale. Loot the Talon of Tethis and return to Hemet Nesingwary at Nesingwary's Expedition.",
    [208]="Defeat King Bangalash in Stranglethorn Vale. Loot the Head of Bangalash and return to Hemet Nesingwary at Nesingwary's Expedition.",
    -- Keep Zorbin's original/return quests distinct even with cold text.
    [7003]="Use Zorbin's Ultra-Shrinker on Feralas giants. Collect 15 Miniaturization Residues and return to the Forgotten Coast docks.", -- #18904 / #18956
    [7725]="Use Zorbin's Ultra-Shrinker on Feralas giants. Collect 10 Miniaturization Residues and return to the Forgotten Coast docks.",
    [7721]="Collect 10 Water Elemental Cores from Sea Elementals and Sea Sprays along the Forgotten Coast, then return to the docks.", -- #18958
    [7726]="Collect 6 Water Elemental Cores from Sea Elementals and Sea Sprays along the Forgotten Coast, then return to the docks.",
    [6501]="Take the Fragment of the Dragon's Eye to Haleh in Winterspring.", -- native item and verified recipient; not a path
    [6403]="Follow and protect Reginald Windsor through Stormwind. If you lose him, speak to Squire Rowe.", -- exact native objective, not an escort waypoint
    [99435]="Follow and protect Reginald Windsor through Stormwind. If you lose him, speak to Squire Rowe.", -- exact native objective, not an escort waypoint
    [96131]="Take the Faintly Glowing Branch to Ketharas in Mount Hyjal.", -- native objective and verified chart
    [5212]="Collect 20 Plagued Flesh Samples from creatures in Stratholme. Bring them to Betina Bigglezink.", -- native Forever 71139 quest 5212
    [5213]="Search the Stratholme ziggurats for new Scourge Data and take it to Betina Bigglezink.", -- native Forever 71139 quest 5213
    [5214]="Find Ezra Grimm's smoke shop and recover Grimm's Premium Tobacco. Take it to Smokey LaRue.", -- native Forever 71139 quest 5214
    [5243]="Search the Stratholme supply crates for 5 Stratholme Holy Water. Deliver the water to Leonid Barthalomew the Revered.", -- native Forever 71139 quest 5243
    [5251]="Defeat Archivist Galford of the Scarlet Crusade and burn the Scarlet Archive in Stratholme.", -- native Forever 71139 quest 5251
    [5262]="Deliver the Head of Balnazzar to Duke Nicholas Zverenhoff in Eastern Plaguelands.", -- native Forever 71139 quest 5262
    [5263]="Defeat Baron Rivendare in Stratholme and return his head to Duke Nicholas Zverenhoff.", -- native Forever 71139 quest 5263
    [5282]="Use Egan's Blaster on ghostly or spectral citizens, then use it again on each released soul. Free 15 Restless Souls and return to Egan.", -- native Forever 71139 quest 5282
    [5463]="Find Menethil's Gift in Stratholme and place the Keepsake of Remembrance on the unholy ground.", -- native Forever 71139 quest 5463
    [5848]="In the Scarlet Bastion, look behind the painting of the twin moons for Of Love and Family. Return it to Tirion Fordring.", -- native Forever 71139 quest 5848
    [6163]="Defeat Ramstein the Gorger in Stratholme and take his head back to Nathanos.", -- native Forever 71139 quest 6163
    [8945]="Enter Stratholme and rescue Ysida Harmon from Baron Rivendare.", -- native Forever 71139 quest 8945
    [5247]="Bring an Enchanted Thorium Bar, 5 Crystal Restore, and a Vial of Dire Water to Aurora Skycaller near Northpass Tower.", -- native Forever 71139 quest 5247
    [1318]="Recover the Gauntlet of Gordok Might and return it to Captain Kromcrush in Dire Maul. The Gordok story points to Prince Tortheldrin.", -- native Forever 71139 quest 1318
    [5518]="Bring 4 Bolts of Runecloth, 8 Rugged Leather, 2 Rune Threads, and Ogre Tannin to Knot Thimblejack in the Gordok wing.", -- native Forever 71139 quest 5518
    [7441]="Find Pusillin in Dire Maul and recover Azj'Tordin's Book of Incantations. Take it to Azj'Tordin at Lariss Pavilion in Feralas.", -- native Forever 71139 quest 7441
    [7462]="Return to the Athenaeum and claim the Treasure of the Shen'dralar.", -- native Forever 71139 quest 7462
    [7481]="Find Telmius Dreamseeker in Dire Maul. Report what you find to Sage Korolusk at Camp Mojache.", -- native Forever 71139 quest 7481
    [7482]="Find Telmius Dreamseeker in Dire Maul. Report what you find to Scholar Runethorn at Feathermoon.", -- native Forever 71139 quest 7482
    [7483]="Take the Libram of Rapidity, 1 Pristine Black Diamond, 2 Large Brilliant Shards, and 2 Blood of Heroes to Lorekeeper Lydros.", -- native Forever 71139 quest 7483
    [7484]="Take the Libram of Focus, 1 Pristine Black Diamond, 4 Large Brilliant Shards, and 2 Skin of Shadow to Lorekeeper Lydros.", -- native Forever 71139 quest 7484
    [7485]="Take the Libram of Protection, 1 Pristine Black Diamond, 2 Large Brilliant Shards, and 1 Frayed Abomination Stitching to Lorekeeper Lydros.", -- native Forever 71139 quest 7485
    [7488]="Bring Lethtendris's Web to Latronicus Moonspear at Feathermoon Stronghold.", -- native Forever 71139 quest 7488
    [7489]="Bring Lethtendris's Web to Talo Thornhoof at Camp Mojache.", -- native Forever 71139 quest 7489
    [4771]="Place Dawn's Gambit in the Viewing Room of Scholomance, defeat Vectus, and return to Betina Bigglezink.", -- native Forever 71139 quest 4771
    [5341]="Recover the four deeds to Caer Darrow, Brill, Tarren Mill, and Southshore. Return all four to Alexi Barov.", -- native Forever 71139 quest 5341
    [5343]="Recover the four deeds to Caer Darrow, Brill, Tarren Mill, and Southshore. Return all four to Weldon Barov.", -- native Forever 71139 quest 5343
    [5382]="Defeat Doctor Theolen Krastinov, then burn the Remains of Eva and Lucien Sarkhoff. Return to Eva afterward.", -- native Forever 71139 quest 5382
    [5384]="Place the Blood of Innocents in the brazier on the Scholomance porch, defeat Kirtonos, and return to Eva Sarkhoff.", -- native Forever 71139 quest 5384
    [5466]="Use the Soulbound Keepsake on Ras Frostwhisper. After he reverts to mortal form, defeat him and bring his human head to Magistrate Marduke.", -- native Forever 71139 quest 5466
    [5515]="Defeat Jandice Barov and recover Krastinov's Bag of Horrors. Return it to Eva Sarkhoff.", -- native Forever 71139 quest 5515
    [5529]="Defeat 20 Plagued Hatchlings and return to Betina Bigglezink at Light's Hope Chapel.", -- native Forever 71139 quest 5529
    [5582]="Take the Healthy Dragon Scale to Betina Bigglezink at Light's Hope Chapel in Eastern Plaguelands.", -- native Forever 71139 quest 5582
    [5149]="Search Darrowshire for Pamela's lost doll, then bring it back to Pamela.", -- native Forever 71139 quest 5149
    [55]="Use Morbent's Bane on Morbent Fel before defeating him. Return the Bane to Sven at his camp.", -- native Forever 71139 quest 55
    [56]="Defeat 8 Skeletal Warriors and 6 Skeletal Mages for Commander Althea Ebonlocke in Darkshire.", -- native Forever 71139 quest 56
    [57]="Defeat 15 Skeletal Fiends and 15 Skeletal Horrors for Commander Althea Ebonlocke in Darkshire.", -- native Forever 71139 quest 57
    [58]="Go to the eastern Raven Hill mausoleum and defeat 20 Plague Spreaders for Commander Althea Ebonlocke.", -- native Forever 71139 quest 58
    [134]="Recover Abercrombie's Crate from the ogres and bring it back to Abercrombie.", -- native Forever 71139 quest 134
    [173]="Defeat 6 Nightbane Shadow Weavers, then report to Calor in Darkshire.", -- native Forever 71139 quest 173
    [174]="Bring a Bronze Tube to Viktori Prism'Antras in Darkshire.", -- native Forever 71139 quest 174
    [175]="Find Mary and ask her about a looking glass for Viktori's project.", -- native Forever 71139 quest 175
    [177]="Recover Blind Mary's Looking Glass from the Insane Ghoul and bring it to Viktori in Darkshire.", -- native Forever 71139 quest 177
    [181]="Find Zzarc'Vul in the southern ogre mound in Duskwood and bring his monocle to Viktori in Darkshire.", -- native Forever 71139 quest 181
    [221]="Defeat 12 Nightbane Dark Runners, then report to Calor in Darkshire.", -- native Forever 71139 quest 221
    [222]="Defeat 8 Nightbane Vile Fangs and 8 Nightbane Tainted Ones for Calor in Darkshire.", -- native Forever 71139 quest 222
    [223]="Deliver Calor's note to Jonathan Carevin.", -- native Forever 71139 quest 223
    [226]="Defeat 12 Starving Dire Wolves and 8 Rabid Dire Wolves. Report to Lars at Sven's Camp on Duskwood's western border.", -- native Forever 71139 quest 226
    [245]="Defeat 15 Pygmy Venom Web Spiders and report to Watcher Dodds in Duskwood.", -- native Forever 71139 quest 245
    [253]="Find Eliza's grave, recover the Embalmer's Heart from her, then take it to Ello Ebonlocke.", -- native Forever 71139 quest 253
    [504]="Defeat 15 Crushridge Warmongers, then report to Marshal Redpath in Southshore.", -- native Forever 71139 quest 504
    [537]="Defeat 4 Argus Shadow Mages and bring Nagaz's head to Magistrate Maleb in Southshore.", -- native Forever 71139 quest 537
    [545]="Defeat 6 Dalaran Summoners and 8 Elemental Slaves, then report to Magus Voidglare in Tarren Mill.", -- native Forever 71139 quest 545
    [551]="Take the Ensorcelled Parchment to Loremaster Dibbs in Southshore.", -- native Forever 71139 quest 551
    [677]="Defeat 10 Witherbark Axe Throwers, 10 Headhunters, and 8 Witch Doctors. Report to Drum Fel in Hammerfall.", -- native Forever 71139 quest 677
    [678]="Defeat 10 Boulderfist Brutes and 4 Boulderfist Magi. Report to Drum Fel in Hammerfall.", -- native Forever 71139 quest 678
    [679]="Defeat 15 Boulderfist Shaman and 10 Boulderfist Lords. Report to Drum Fel in Hammerfall.", -- native Forever 71139 quest 679
    [680]="Defeat Or'Kalar and bring his head to Korin Fel in Hammerfall.", -- native Forever 71139 quest 680
    [681]="Defeat 10 Syndicate Highwaymen and 6 Syndicate Mercenaries. Report to Captain Nials at Refuge Pointe.", -- native Forever 71139 quest 681
    [693]="Recover Trelane's Wand of Invocation from Kor'gresh in Boulderfist Hall and return it to Skuerto at Refuge Pointe.", -- native Forever 71139 quest 693
    [694]="Find an Azure Agate and bring it to Apprentice Kryten at Refuge Pointe.", -- native Forever 71139 quest 694
    [696]="Search the chests inside the Tower of Arathor for Trelane's Phylactery, Orb, and Ember Agate. Bring all three to Skuerto at Refuge Pointe.", -- native Forever 71139 quest 696
    [10]="Find Junior Surveyor Scrimshank or his surveying equipment in the Gaping Chasm. Report to Senior Surveyor Fizzledowser in Gadgetzan.", -- native Forever 71139 quest 10
    [82]="Collect five Centipaar insect parts in the Noxious Lair for Alchemist Pestlezugg in Gadgetzan.", -- native Forever 71139 quest 82
    [113]="Take the report to Senior Surveyor Fizzledowser in Gadgetzan and get a copy for Alchemist Pestlezugg.", -- native Forever 71139 quest 113
    [379]="Take five Wastewander Water Pouches to Chief Engineer Bilgewhizzle in Gadgetzan.", -- native Forever 71139 quest 379
    [654]="Use the testing kit to obtain acceptable samples from eight basilisks, eight hyenas, and eight scorpions. Return it to Bilgewhizzle in Gadgetzan before its power runs out.", -- native Forever 71139 quest 654
    [841]="Trade ten Wastewander Water Pouches to Chief Engineer Bilgewhizzle in Gadgetzan for a replacement power source.", -- native Forever 71139 quest 841
    [992]="Use the untapped dowsing widget by the pool at Sandsorrow Watch. Take the tapped widget to Senior Surveyor Fizzledowser in Gadgetzan.", -- native Forever 71139 quest 992
    [1690]="Defeat ten Wastewander Bandits and ten Wastewander Thieves east of Gadgetzan, then report to Chief Engineer Bilgewhizzle.", -- native Forever 71139 quest 1690
    [1691]="Defeat 10 Wastewander Shadow Mages, 8 Wastewander Rogues, and 6 Wastewander Assassins. Report to Chief Engineer Bilgewhizzle in Gadgetzan.", -- native Forever 71139 quest 1691
    [2605]="Recover a Laden Dew Gland and take it to Marin Noggenfogger in Gadgetzan.", -- native Forever 71139 quest 2605
    [2781]="Defeat Caliph Scorpidsting and take his head to Chief Engineer Bilgewhizzle in Gadgetzan.", -- native Forever 71139 quest 2781
    [2873]="Recover Stoley's Shipment and return it to Stoley in Steamwheedle Port.", -- native Forever 71139 quest 2873
    [2875]="Defeat Andre Firebeard and bring his head to Security Chief Bilgewhizzle in Steamwheedle Port.", -- native Forever 71139 quest 2875
    [3161]="Collect 30 Gahz'ridian Ornaments and return to Marvon Rivetseeker in Tanaris.", -- native Forever 71139 quest 3161
    [3362]="Defeat 8 Gnarled Thistleshrubs and 8 Thistleshrub Rootshapers, then report to Tran'rek in Gadgetzan.", -- native Forever 71139 quest 3362
    [5863]="Defeat 10 Dunemaul Brutes, 10 Dunemaul Enforcers, and Gor'marok the Ravager for Andi Lynn in Gadgetzan.", -- native Forever 71139 quest 5863
    [8365]="Collect 20 Southsea Pirate Hats and bring them to Haughty Modiste in Steamwheedle Port.", -- native Forever 71139 quest 8365
    [8366]="Defeat 10 each of the Southsea Pirates, Freebooters, Dock Workers, and Swashbucklers. Report to Security Chief Bilgewhizzle at Steamwheedle Port.", -- native Forever 71139 quest 8366
    [2821]="Collect 10 Thick Yeti Hides for Pratt McGrubben in Feathermoon Stronghold.", -- native Forever 71139 quest 2821
    [2822]="Collect 10 Thick Yeti Hides for Jangdor Swiftstrider in Camp Mojache.", -- native Forever 71139 quest 2822
    [2845]="Take Shay's Bell from the chest and escort Shay Leafrunner to Rockbiter's camp.", -- native Forever 71139 quest 2845
    [2869]="Recover 10 Hatecrest Naga Scales and bring them to Latronicus Moonspear in Feathermoon Stronghold.", -- native Forever 71139 quest 2869
    [2870]="Defeat Lord Shalzaru and take the Mysterious Relic to Latronicus Moonspear in Feathermoon Stronghold.", -- native Forever 71139 quest 2870
    [2871]="Deliver the Mysterious Relic to Vestia Moonspear in Feathermoon Stronghold.", -- native Forever 71139 quest 2871
    [2974]="Bring 20 Grimtotem Horns to Krueg Skullsplitter in Camp Mojache.", -- native Forever 71139 quest 2974
    [2979]="Find a Gordunni Orb from the Gordunni mage-lords for Rok Orhan in Camp Mojache.", -- native Forever 71139 quest 2979
    [7003]="Use Zorbin's Ultra-Shrinker on Feralas giants. Collect 15 Miniaturization Residues from the shrunken giants and return to Zorbin at the Forgotten Coast docks.", -- native Forever 71139 quest 7003
    [7721]="Collect 10 Water Elemental Cores from Sea Elementals and Sea Sprays. Bring them to Zorbin Fandazzle at the Forgotten Coast docks.", -- native Forever 71139 quest 7721
    [7730]="Bring 20 Zukk'ash Carapaces to Hadoken Swiftstrider at Camp Mojache.", -- native Forever 71139 quest 7730
    [7731]="Find Stinglasher in the Writhing Deep, defeat it, and bring its glands to Hadoken Swiftstrider at Camp Mojache.", -- native Forever 71139 quest 7731
    [974]="Check hot spots on Fire Plume Ridge with Krakle's thermometer until you find the hottest point.", -- native Forever 71139 quest 974
    [4244]="Find a Mithril Casing and take it to A-Me 01 in Un'Goro Crater.", -- native Forever 71139 quest 4244
    [4284]="Collect seven each of the red, blue, yellow, and green Power Crystals. Bring them to J.D. Collie at Marshal's Refuge.", -- native Forever 71139 quest 4284
    [4289]="Bring two each of the Un'Goro Gorilla, Stomper, and Thunderer pelts to Torwa Pathfinder at the crater entrance.", -- native Forever 71139 quest 4289
    [4971]="Use the Temporal Displacer at a silo in Andorhal, defeat 15 Temporal Parasites, then return the Displacer to Chromie at the Andorhal Inn.", -- native Forever 71139 quest 4971
 [4972]="Search the lockboxes among Andorhal's rubble for 5 Andorhal Watches. Deliver them to Chromie at the Andorhal Inn.", -- native Forever 71139 quest 4972
 [4985]="Defeat 8 Diseased Grizzlies, then return to Mulgris Deepriver at the Writhing Haunt.", -- native Forever 71139 quest 4985
 [5051]="Find the missing half of the Good Luck Charm at Felstone Farm, combine the two halves, then give the repaired charm to Janice Felstone.", -- native Forever 71139 quest 5051
 [5092]="Defeat 10 Skeletal Flayers and 10 Slavering Ghouls in Sorrow Hill. Report to Commander Ashlam Valorfist at Chillwind Camp.", -- native Forever 71139 quest 5092
 [5096]="Destroy the command tent at the Scarlet camp between Felstone Field and Dalson's Tears. Plant the Scourge banner and report to High Executor Derrington.", -- native Forever 71139 quest 5096
 [5097]="Use the Beacon Torch from the doorway of each of Andorhal's four towers. Take the torch back to Commander Ashlam Valorfist at Chillwind Camp.", -- native Forever 71139 quest 5097
 [5098]="Use the Beacon Torch from the doorway of each of Andorhal's four towers. Take the torch back to High Executor Derrington at the Bulwark.", -- native Forever 71139 quest 5098
 [5861]="Take Tirion's Gift to Myranda the Hag at Uther's Tomb in the southern Plaguelands.", -- native Forever 71139 quest 5861
 [5862]="Ask Myranda for the Scarlet Illusion. While disguised, take Tirion's Gift to Highlord Taelan Fordring inside Mardenholde Keep in Hearthglen.", -- native Forever 71139 quest 5862
 [5944]="Escort Taelan Fordring out of Hearthglen.", -- native Forever 71139 quest 5944
 [6004]="Defeat 2 Scarlet Medics, 2 Scarlet Hunters, 2 Scarlet Magi and 2 Scarlet Knights. Return to Kirsta Deepshadow.", -- native Forever 71139 quest 6004
 [6023]="Defeat Huntsman Radley and Cavalier Durgen, then report to Kirsta Deepshadow.", -- native Forever 71139 quest 6023
 [6025]="Find a high vantage point within Hearthglen to survey the Scarlet forces. Report back to Kirsta Deepshadow.", -- native Forever 71139 quest 6025
 [6389]="Release the captured Plagueland Termites at Northridge Lumber Mill. Return with the barrel to Nathaniel Dumah at Chillwind Camp.", -- native Forever 71139 quest 6389
 [6390]="Release the captured Plagueland Termites at Northridge Lumber Mill. Return with the barrel to Mickey Levine at the Bulwark.", -- native Forever 71139 quest 6390
 [5216]="Bring the Empty Felstone Field Bottle, defeat the Cauldron Lord at Felstone Field, and use its key to take a sample from the cauldron.", -- native Forever 71139 quest 5216
 [5217]="Bring the Filled Felstone Field Bottle to High Priestess MacDonnell at Chillwind Camp.", -- native Forever 71139 quest 5217
 [5230]="Bring the Filled Felstone Field Bottle to Shadow Priestess Vandis at the Bulwark.", -- native Forever 71139 quest 5230
 [5219]="Bring the Empty Dalson's Tears Bottle, defeat the Cauldron Lord at Dalson's Tears, and use its key to take a sample from the cauldron.", -- native Forever 71139 quest 5219
 [5220]="Bring the Filled Dalson's Tears Bottle to High Priestess MacDonnell at Chillwind Camp.", -- native Forever 71139 quest 5220
 [5231]="Bring the Empty Dalson's Tears Bottle, defeat the Cauldron Lord at Dalson's Tears, and use its key to take a sample from the cauldron.", -- native Forever 71139 quest 5231
 [5232]="Bring the Filled Dalson's Tears Bottle to Shadow Priestess Vandis at the Bulwark.", -- native Forever 71139 quest 5232
 [5222]="Bring the Empty Writhing Haunt Bottle, defeat the Cauldron Lord at Writhing Haunt, and use its key to take a sample from the cauldron.", -- native Forever 71139 quest 5222
 [5223]="Bring the Filled Writhing Haunt Bottle to High Priestess MacDonnell at Chillwind Camp.", -- native Forever 71139 quest 5223
 [5233]="Bring the Empty Writhing Haunt Bottle, defeat the Cauldron Lord at Writhing Haunt, and use its key to take a sample from the cauldron.", -- native Forever 71139 quest 5233
 [5234]="Bring the Filled Writhing Haunt Bottle to Shadow Priestess Vandis at the Bulwark.", -- native Forever 71139 quest 5234
 [5225]="Bring the Empty Gahrron's Withering Bottle, defeat the Cauldron Lord at Gahrron's Withering, and use its key to take a sample from the cauldron.", -- native Forever 71139 quest 5225
 [5226]="Bring the Filled Gahrron's Withering Bottle to High Priestess MacDonnell at Chillwind Camp.", -- native Forever 71139 quest 5226
 [5235]="Bring the Empty Gahrron's Withering Bottle, defeat the Cauldron Lord at Gahrron's Withering, and use its key to take a sample from the cauldron.", -- native Forever 71139 quest 5235
 [5236]="Bring the Filled Gahrron's Withering Bottle to Shadow Priestess Vandis at the Bulwark.", -- native Forever 71139 quest 5236
 [3801]="Speak with Franclorn Forgewright to learn how to obtain the key to the city major.", -- native Forever 71139 quest 3801
 [3802]="Defeat Fineous Darkvire for Ironfel. Place the hammer at Franclorn Forgewright's statue in the Shrine of Thaurissan.", -- native Forever 71139 quest 3802
 [3907]="Defeat Lord Incendius in Blackrock Depths. Take the information you recover back to Thunderheart.", -- native Forever 71139 quest 3907
 [3981]="Look for Commander Gor'shak in the Blackrock Depths prison.", -- native Forever 71139 quest 3981
 [3982]="Stay with Commander Gor'shak and defend him when the prison fight begins.", -- native Forever 71139 quest 3982
 [4001]="Speak with the prisoner Kharan Mighthammer about Princess Moira, then report what you learn to Thrall in Orgrimmar.", -- native Forever 71139 quest 4001
 [4003]="Defeat Emperor Dagran Thaurissan and free Princess Moira Bronzebeard.", -- native Forever 71139 quest 4003
 [4004]="Return to Thrall after the rescue.", -- native Forever 71139 quest 4004
 [4024]="Defeat Bael'Gar and use the Altered Black Dragonflight Molt on his remains. Take the captured essence to Cyrus Therepentous.", -- native Forever 71139 quest 4024
 [4063]="Recover Golem Lord Argelmach's head and gather 10 Intact Elemental Cores from Ragereaver Golems and Warbringer Constructs. Return them to Lotwil.", -- native Forever 71139 quest 4063
 [4123]="Retrieve the Heart of the Mountain in Blackrock Depths and bring it to Maxwort Uberglint in the Burning Steppes.", -- native Forever 71139 quest 4123
 [4126]="Recover the Lost Thunderbrew Recipe and take it to Ragnar Thunderbrew in Kharanos.", -- native Forever 71139 quest 4126
 [4132]="Defeat General Angerforge in Blackrock Depths and report to Warlord Goretooth.", -- native Forever 71139 quest 4132
 [4134]="Take the recovered Lost Thunderbrew Recipe to Vivian Lagrave in Kargath.", -- native Forever 71139 quest 4134
 [4136]="Recover Ribbly's Head and deliver it to Yuka Screwspigot in the Burning Steppes.", -- native Forever 71139 quest 4136
 [4201]="Bring Mistress Nagmara 4 Gromsblood, 10 Giant Silver Veins and Nagmara's Filled Vial in Blackrock Depths.", -- native Forever 71139 quest 4201
 [4241]="Enter Blackrock Depths and find Marshal Windsor. Ragged John's lead points to the prison.", -- native Forever 71139 quest 4241
 [4242]="Deliver the bad news to Marshal Maxwell.", -- native Forever 71139 quest 4242
 [4263]="Find and defeat Lord Incendius in Blackrock Depths.", -- native Forever 71139 quest 4263
 [4282]="Recover Marshal Windsor's lost information from Golem Lord Argelmach and General Angerforge, then return to Windsor.", -- native Forever 71139 quest 4282
 [4286]="Collect 20 Dark Iron Fanny Packs from Dark Iron dwarves in Blackrock Depths and return to Oralius.", -- native Forever 71139 quest 4286
 [4322]="Escort Marshal Windsor as he gets his gear back and frees his friends. Report success to Marshal Maxwell.", -- native Forever 71139 quest 4322
 [4341]="Find the imprisoned Kharan Mighthammer in Blackrock Depths.", -- native Forever 71139 quest 4341
 [4361]="Take the bad news to King Magni Bronzebeard in Ironforge.", -- native Forever 71139 quest 4361
 [4362]="Return to Blackrock Depths and rescue Princess Moira from Emperor Dagran Thaurissan.", -- native Forever 71139 quest 4362
 [4363]="Return to Ironforge and speak with King Magni Bronzebeard.", -- native Forever 71139 quest 4363
 [7201]="Collect 10 Essence of the Elements in Blackrock Depths. Check the golems and their makers, then return to Vivian.", -- native Forever 71139 quest 7201
 [7604]="Deliver the Thorium Brotherhood Contract to Lokhtos Darkbargainer for the Sulfuron plans.", -- native Forever 71139 quest 7604
 [9015]="When High Justice Grimstone sentences you in the Ring of the Law, plant the Banner of Provocation. Defeat Theldren and his gladiators, then report to Anthion Harmon.", -- native Forever 71139 quest 9015
 [97197]="Recover the Fragment of the Firelands in Blackrock Depths and return to Alaana Stormwalker in Mulgore.", -- native Forever 71139 quest 97197
 [4701]="Find and defeat Halycon, the pack mistress behind Helendis's worg troubles, in Blackrock Spire.", -- native Forever 71139 quest 4701
 [4724]="Defeat Halycon, pack mistress of the Bloodaxe worgs, in Blackrock Spire.", -- native Forever 71139 quest 4724
 [4729]="Use the cage on a Bloodaxe Worg Pup in Blackrock Spire. Deliver the Caged Worg Pup to Kibler.", -- native Forever 71139 quest 4729
 [4734]="Use the Eggscilloscope Prototype on an egg in the Rookery.", -- native Forever 71139 quest 4734
 [4735]="Bring 8 Collected Dragon Eggs and the Collectronic Module back to Tinkee Steamboil at Flame Crest.", -- native Forever 71139 quest 4735
 [4742]="Take the Smolderthorn, Spirestone and Bloodaxe gemstones from Voone, Omokk and Wyrmthalak. Bring them and the Unadorned Seal to Vaelan.", -- native Forever 71139 quest 4742
 [4764]="Bring Doomrigger's Clasp to Mayara Brightwing in the Burning Steppes.", -- native Forever 71139 quest 4764
 [4768]="Recover the Darkstone Tablet and return it to Shadow Mage Vivian Lagrave in Kargath.", -- native Forever 71139 quest 4768
 [4788]="Recover the Fifth and Sixth Mosh'aru Tablets and take them to Prospector Ironboot in Tanaris.", -- native Forever 71139 quest 4788
 [4862]="Search near the spiders in Blackrock Spire for 15 Spire Spider Eggs and bring them to Kibler.", -- native Forever 71139 quest 4862
 [4866]="Let Mother Smolderweb poison you and get back to Ragged John with the poison still active.", -- native Forever 71139 quest 4866
 [4867]="Read Warosh's Scroll and bring Warosh's Mojo back to Warosh.", -- native Forever 71139 quest 4867
 [4981]="Find Operative Bijou inside Blackrock Spire to learn what happened to her.", -- native Forever 71139 quest 4981
 [4982]="Find Bijou's Belongings on the bottom floor of the city and return them to Bijou.", -- native Forever 71139 quest 4982
 [4983]="Bring Bijou's Reconnaissance Report to Grandmaster Lexlort in Kargath.", -- native Forever 71139 quest 4983
 [5001]="Find Bijou's Belongings and return them to Bijou in Blackrock Spire.", -- native Forever 71139 quest 5001
 [5002]="Take Bijou's Information to Marshal Maxwell in the Burning Steppes.", -- native Forever 71139 quest 5002
 [5081]="Defeat War Master Voone, Highlord Omokk and Overlord Wyrmthalak. Report to Marshal Maxwell.", -- native Forever 71139 quest 5081
 [5089]="Take General Drakkisath's Command to Marshal Maxwell in the Burning Steppes.", -- native Forever 71139 quest 5089
 [5102]="Defeat General Drakkisath inside Blackrock Spire, then return to Marshal Maxwell.", -- native Forever 71139 quest 5102
 [5127]="Defeat Goraluk Anvilcrack and use the Blood Stained Pike on his corpse to capture his soul.", -- native Forever 71139 quest 5127
 [5160]="Take Awbee's scale to Haleh in Winterspring.", -- native Forever 71139 quest 5160
 [6502]="Recover the Blood of the Black Dragon Champion from General Drakkisath, in his throne room beyond the Halls of Ascension.", -- native Forever 71139 quest 6502
 [6569]="Collect 20 Black Dragonspawn Eyes in Blackrock Spire and return to Myranda the Hag.", -- native Forever 71139 quest 6569
 [6602]="Defeat General Drakkisath, collect his blood and take it to Rexxar.", -- native Forever 71139 quest 6602
 [8966]="Use the Brazier of Beckoning to summon and defeat Mor Grayhoof. Take the left amulet piece to Bodley in Blackrock Mountain.", -- native Forever 71139 quest 8966
 [8989]="Use the Brazier of Beckoning to summon and defeat Mor Grayhoof. Take the recombined amulet to Bodley in Blackrock Mountain.", -- native Forever 71139 quest 8989
 [8995]="Summon Lord Valthalak with the Brazier of Beckoning in The Beast's chamber. Defeat him, use his amulet on his body and return it to his spirit.", -- native Forever 71139 quest 8995
 [7028]="Collect 25 Theradric Crystal Carvings in Maraudon and bring them to Willow in Desolace.", -- native Forever 71139 quest 7028
 [7029]="Fill the vial at the orange crystal pool. Use it on the Vylestem Vines and defeat the Noxxious Scions to heal 8 plants, then report to Vark Battlescar.", -- native Forever 71139 quest 7029
 [7041]="Fill the vial at the orange crystal pool. Use it on the Vylestem Vines and defeat the Noxxious Scions to heal 8 plants, then report to Talendria.", -- native Forever 71139 quest 7041
 [7044]="Recover the Celebrian Rod and Celebrian Diamond and find a way to speak with Celebras.", -- native Forever 71139 quest 7044
 [7064]="Defeat Princess Theradras and report to Selendra near Shadowprey Village.", -- native Forever 71139 quest 7064
 [7065]="Defeat Princess Theradras and report to Keeper Marandis at Nijel's Point.", -- native Forever 71139 quest 7065
 [7066]="Take the Seed of Life to Remulos in Moonglade.", -- native Forever 71139 quest 7066
 [7067]="Read the Pariah's Instructions, recover the Amulet of Union in Maraudon and return to the Centaur Pariah in southern Desolace.", -- native Forever 71139 quest 7067
 [7068]="Gather 10 Shadowshard Fragments in Maraudon and return them to Uthel'nay in Orgrimmar.", -- native Forever 71139 quest 7068
 [7070]="Gather 10 Shadowshard Fragments in Maraudon and bring them to Archmage Tervosh in Theramore.", -- native Forever 71139 quest 7070
 [93404]="Bring a Vial of Earth Song Water from Maraudon to Woodwyrd at the Forlorn Gardens.", -- native Forever 71139 quest 93404
 [96776]="Past Earth Song Falls in Maraudon, look for An'she's Radiance high in the white-crystal chamber guarded by giants.", -- native Forever 71139 quest 96776
 [5153]="Recover Joseph's Wedding Ring from beneath his monument. Bring it to Chromie in the ruined inn in northwest Andorhal.", -- native Forever 71139 quest 5153
    [5168]="Recover Davil's Libram from Hearthglen's town hall and Redpath's Shield near the barn at Gahrron's Withering. Return to Carlin Redpath.", -- native Forever 71139 quest 5168
    [5181]="Recover the Skull of Horgus in the lake northwest of Corin's Crossing and the Shattered Sword of Marduk at the bottom of the gorge west of town. Bring both to Carlin Redpath at Light's Hope Chapel.", -- native Forever 71139 quest 5181
    [5206]="Gather 5 Resonating Skulls from Scourge champions in Noxious Glade or Fungal Vale. Bring the skulls and Mystic Crystal to Carlin Redpath.", -- native Forever 71139 quest 5206
    [5210]="Bring the Extended Annals of Darrowshire to Carlin Redpath at Light's Hope Chapel.", -- native Forever 71139 quest 5210
    [5211]="Hunt Cannibal Ghouls, Gibbering Ghouls and Diseased Flayers around Plaguewood or Corin's Crossing to free 15 Darrowshire Spirits. Return to Carlin Redpath.", -- native Forever 71139 quest 5211
    [5246]="Find the Sacred Highborne Writings in the Temple of Zin-Malor in Azshara. Deliver them to Aurora Skycaller near Northpass Tower in Eastern Plaguelands.", -- native Forever 71139 quest 5246
    [5248]="Take the Crystal of Zin-Malor to Lake Kel'Theril in Winterspring and find a Highborne spirit willing to speak.", -- native Forever 71139 quest 5248
    [5542]="Defeat 20 Plaguehound Runts, 5 Plaguehounds, and 5 Frenzied Plaguehounds. Return to Tirion Fordring.", -- native Forever 71139 quest 5542
    [5543]="Defeat 30 Plaguebats in Eastern Plaguelands, then return to Tirion Fordring.", -- native Forever 71139 quest 5543
    [5544]="Collect 15 Slabs of Carrion Worm Meat from Carrion Grubs and Devourers. Return to Tirion Fordring.", -- native Forever 71139 quest 5544
    [5781]="Recover Taelan's Hammer from the Undercroft in southern Eastern Plaguelands. Take it back to Tirion Fordring.", -- native Forever 71139 quest 5781
    [5845]="Recover the Symbol of Lost Honor in Northdale, in northeastern Eastern Plaguelands. Return to Tirion Fordring.", -- native Forever 71139 quest 5845
    [5941]="Take the Bundle of Relics to Chromie in Andorhal.", -- native Forever 71139 quest 5941
    [969]="Collect 10 Frostmaul Shards and bring them to Witch Doctor Mau'ari in Everlook.", -- native Forever 71139 quest 969
    [977]="Collect 2 Pristine Yeti Horns and return to Umi Rumplesnicker in Everlook.", -- native Forever 71139 quest 977
    [3783]="Collect 10 Thick Yeti Furs and return to Umi Rumplesnicker in Everlook.", -- native Forever 71139 quest 3783
    [4809]="Collect 8 Uncracked Chillwind Horns for Felnok Steelspring.", -- native Forever 71139 quest 4809
    [4810]="Deliver Felnok's Package to Tinkee Steamboil in the Burning Steppes.", -- native Forever 71139 quest 4810
    [4842]="Explore the far south of Winterspring for the hot springs' source, then report back to Donova Snowden.", -- native Forever 71139 quest 4842
    [4864]="Recover Jaron's Supplies from the snow and reclaim the Blue-feathered Amulet from the wildkin. Return to Jaron Stoneshaper at the lodge.", -- native Forever 71139 quest 4864
    [4882]="Take the Blue-feathered Necklace to Trull Failbane at Bloodvenom Post in Felwood.", -- native Forever 71139 quest 4882
    [4883]="Take the Blue-feathered Necklace to Nara Wildmane.", -- native Forever 71139 quest 4883
    [5054]="Defeat Ursius in Winterspring and return to Storm Shadowhoof in Everlook.", -- native Forever 71139 quest 5054
    [5055]="Defeat Brumeran in Winterspring and report to Storm Shadowhoof in Everlook.", -- native Forever 71139 quest 5055
    [5056]="Defeat Shy-Rotam and return to Storm Shadowhoof in Everlook.", -- native Forever 71139 quest 5056
    [5082]="Defeat 8 Winterfall Pathfinders, 8 Winterfall Den Watchers, and 8 Winterfall Totemics. Return to Donova Snowden.", -- native Forever 71139 quest 5082
    [5083]="Take the Empty Firewater Flask to Donova Snowden in Winterspring.", -- native Forever 71139 quest 5083
    [5085]="Take a sample from the Winterfall cauldron and bring it and your findings back to Donova Snowden.", -- native Forever 71139 quest 5085
    [5086]="Collect 3 Toxic Horror Droplets from the elementals in Irontree Woods in Felwood. Return to Donova Snowden in Winterspring.", -- native Forever 71139 quest 5086
    [5087]="Intercept the Winterfall Runners between Winterfall Village and Felwood, defeat them, and recover their shipment.", -- native Forever 71139 quest 5087
    [5121]="Defeat High Chief Winterfall and return to Donova Snowden.", -- native Forever 71139 quest 5121
    [5123]="Deliver the Crudely-written Log from High Chief Winterfall to Donova Snowden.", -- native Forever 71139 quest 5123
    [5128]="Deliver the Crudely-written Log to Kelek Skykeeper in southern Felwood.", -- native Forever 71139 quest 5128
    [5163]="Use Umi's Mechanical Yeti on Legacki in Everlook, Sprinkle in Gadgetzan, and Quixxil at Marshal's Refuge. Return the yeti to Umi.", -- native Forever 71139 quest 5163
    [5245]="Use Jaron's Pick to recover four Highborne Relic Fragments at Lake Kel'Theril. Deliver them to Aurora Skycaller in Eastern Plaguelands.", -- native Forever 71139 quest 5245
    [848]="Gather 4 Fungal Spores from mushrooms near the Barrens oases, then take them to Apothecary Helbrim at the Crossroads.", -- native Forever 71139 quest 848
    [850]="Defeat Barak Kodobane near the Forgotten Pools. Bring Barak's Head to Regthar Deathgate west of the Crossroads.", -- native Forever 71139 quest 850
    [855]="Collect 15 Centaur Bracers from Kolkar in their Barrens territory. Return to Regthar Deathgate west of the Crossroads.", -- native Forever 71139 quest 855
    [858]="Climb the derrick to the control room and recover the Ignition Key from the supervisor. Bring it to Wizzlecrank.", -- native Forever 71139 quest 858
    [895]="Defeat Southsea Freebooter Baron Longshore and bring his head to Gazlowe in Ratchet.", -- native Forever 71139 quest 895
    [896]="Search Venture Co. Overseers and Enforcers at Boulder Lode Mine northeast of the Sludge Fen for the Cats Eye Emerald. Return to Wharfmaster Dizzywig in Ratchet.", -- native Forever 71139 quest 896
    [924]="Take a Flawed Power Stone from the table. Follow the road west and then north at the fork; climb Dreadmist Peak on its northern face. Use the stone at the Altar of Fire before it expires, then return to Ak'Zeloth.", -- native Forever 71139 quest 924
    [5041]="Recover the lost Supply Crates from Razormane camps and return them to Thork at the Crossroads.", -- native Forever 71139 quest 5041
    [95508]="Keep Walton alive during the encounter with Terry Longdrink and the Kul Tiras marines.", -- native Forever 71139 quest 95508
    [95621]="Follow the valley south to the wrecked caravan. Fight the Kul Tiras soldiers at the camp and look for evidence of what brought them there.", -- native Forever 71139 quest 95621
    [97253]="Recover 5 Handfuls of Complicated Parts from the upper pirate camp south of Ratchet. Take them to Wrenix the Wretched in Ratchet.", -- native Forever 71139 quest 97253
    [6610]="Bring 12 Giant Eggs from large birds such as Tanaris rocs, 10 Zesty Clam Meat from clams, and 20 Alterac Swiss from a cheese vendor to Dirge Quikcleave.", -- native Forever 71139 quest 6610
    [97530]="Recover the shiny bangle near the Dunemaul ogre compound, then bring it to Security Chief Bilgewhizzle at Steamwheedle Port.", -- native Forever 71139 quest 97530
    [2882]="Search the southern coast for the mast, flag and bones on the treasure map. Dig there and be ready to fight for the key.", -- native Forever 71139 quest 2882
    [92109]="Bring 5 Empty Vials, 5 Silverleaf, and 5 Peacebloom to the young alchemist in the Moonbrook barn.", -- native Forever 71139 quest 92109
    [92110]="Gather 3 Murloc Eyes for the young alchemist in the Moonbrook barn.", -- native Forever 71139 quest 92110
    [92742]="Use the Well Water Sample Kit at both the Jansen Stead and Molsen Farm wells. Bring back both samples.", -- native Forever 71139 quest 92742
    [92744]="Collect 7 Longshore Murloc Gills along the Westfall shore. Bring them back to Alba Fairmoon.", -- native Forever 71139 quest 92744
    [92745]="Defeat 4 Kobold Diggers in Jangolode Mine and 6 Riverpaw Miners in Gold Coast Quarry.", -- native Forever 71139 quest 92745
    [92748]="Head to the Dwarven District in Stormwind to find an engineer who can help with the Deadmines investigation.", -- native Forever 71139 quest 92748
    [92749]="Obtain 10 Rough Dynamite through crafting, trading, or the Auction House. Take it to Sprite Jumpsprocket in Stormwind's Dwarven District.", -- native Forever 71139 quest 92749
    [92750]="Speak with Stormwind Intelligence about getting a remote detonator for the quest.", -- native Forever 71139 quest 92750
    [92751]="Bring the Remote Detonator Kit to Sprite Jumpsprocket in Stormwind's Dwarven District.", -- native Forever 71139 quest 92751
    [92752]="Bring the completed kit back to Alba Fairmoon in Westfall.", -- native Forever 71139 quest 92752
    [92909]="Bring 14 Golem Isosprings and 5 Harvester Gyrostabilizers to Ozwin Ironsprocket at Saldean's Farm.", -- native Forever 71139 quest 92909
    [92911]="Bring 8 Golem Isosprings, 4 Copper Modulators, and a Crude Scope to Ozwin Ironsprocket at Saldean's Farm.", -- native Forever 71139 quest 92911
    [92747]="Open Suspicious Crates in Moonbrook to collect 8 Suspicious Industrial Supplies. Use the quest's current objective markers to locate the crates.", -- native Forever 71139 quest 92747
    [94924]="Defeat 12 Rog'mar Poachers on the Riverglades plains, then report to Watcher Cornelius.", -- native Forever 71139 quest 94924
    [94881]="Collect 25 Twilight Charms from Twilight Shadowmancers and Twilight Neophytes in Sunnyglade. Bring them to Ashe Amberhall in Farholde Keep.", -- native Forever 71139 quest 94881
    [3381]="Bring 2 Undamaged Hippogryph Feathers to Sanath Lim-yo in Azshara to speak to his master.", -- native Forever 71139 quest 3381
    [3517]="Recover the four tablets of Beth'Amara, Jin'yael, Markri, and Sael'hai. Bring them to Jediga in Valormok.", -- native Forever 71139 quest 3517
    [3518]="Deliver the Tablet of Beth'Amara to Magatha Grimtotem in Thunder Bluff.", -- native Forever 71139 quest 3518
    [3541]="Deliver the Tablet of Jin'yael to Jes'rimon in Orgrimmar.", -- native Forever 71139 quest 3541
    [3542]="Deliver the Tablet of Markri to Andron Gant in Undercity.", -- native Forever 71139 quest 3542
    [3561]="Deliver the Tablet of Sael'hai to Archmage Xylem in Azshara.", -- native Forever 71139 quest 3561
    [3562]="Bring Magatha's Note back to Jediga in Azshara.", -- native Forever 71139 quest 3562
    [3563]="Bring Jes'rimon's Note back to Jediga in Azshara.", -- native Forever 71139 quest 3563
    [3564]="Bring Andron's Note back to Jediga in Azshara.", -- native Forever 71139 quest 3564
    [3565]="Bring Xylem's Note back to Jediga in Azshara.", -- native Forever 71139 quest 3565
    [3601]="Search the Thalassian Base Camp for Kim'jael's Compass, Scope, Stuffed Chicken, and Wizzlegoober. Return all four to Kim'jael.", -- native Forever 71139 quest 3601
    [5534]="Recover Some Rune from the naga at the Ruins of Eldarath and take it back to Kim'jael.", -- native Forever 71139 quest 5534
    [5535]="Defeat 6 Highborne Apparitions and 6 Highborne Lichlings, then return to Loh'atu in Azshara.", -- native Forever 71139 quest 5535
    [5536]="Defeat 6 Haldarr Satyrs, 2 Haldarr Tricksters, and 2 Haldarr Felsworn. Return to Loh'atu near the Ashenvale border.", -- native Forever 71139 quest 5536
    [91723]="Defeat 8 Kobold Geomancers in Jasperlode Mine. Return to Hamish Bergwort at the Tower of Azora.", -- native Forever 71139 quest 91723
    [91724]="Defeat the Defias Rogue Wizards near Stone Cairn Lake. Return to Hamish Bergwort at the Tower of Azora.", -- native Forever 71139 quest 91724
    [91725]="Search the gnoll camps around Stone Cairn Lake for 5 Stolen Enchanting Supplies. Return them to Blixie Fitzwink near the Tower of Azora.", -- native Forever 71139 quest 91725
    [91732]="Recover 4 Mining Tools inside Jasperlode Mine. Take the tools to Hagar Lowe at Eastvale Logging Camp.", -- native Forever 71139 quest 91732
    [91733]="Search downstream of Eastvale Logging Camp for the Waterlogged Axe, Waterlogged Saw, and Waterlogged Toolbox. Bring all three to Ormin Pelford.", -- native Forever 71139 quest 91733
    [91743]="Recover 8 Stolen Books from the kobolds in Northshire Valley. Bring them back to Brother Paxton.", -- native Forever 71139 quest 91743
    [91751]="Skin wolves in Elwynn Forest for 7 Rough Wolf Pelts. Deliver the pelts to Helene Peltskinner near Goldshire.", -- native Forever 71139 quest 91751
    [91752]="Recover the Sack of \"Picture\" Books from Shinyfinder Narf. Take it to Marshal McBride inside Northshire Abbey.", -- native Forever 71139 quest 91752
    [91753]="Defeat Kobold Geomancers for Crude Wax Effigies. Disenchant the effigies to obtain 3 Luminous Residue, then bring it to Kitta Firewind at the Tower of Azora.", -- native Forever 71139 quest 91753
    [91772]="Use the Kobold Tracking Kit to follow the kobold tracks. Bring your findings and the kit to Marshal Dughan in Goldshire.", -- native Forever 71139 quest 91772
    [91775]="Search Fargodeep Mine for 6 Lost Books and \"Fun with Elementals\". The deeper area is dangerous; consider bringing a friend. Return the books to Marshal Dughan.", -- native Forever 71139 quest 91775
    [91777]="Recover \"Geomancy for Curious Young Wizards\" and \"Arcane Explainer: Magical Stuff in Simple Words\". Return both books to Brother Paxton inside Northshire Abbey.", -- native Forever 71139 quest 91777
    [99127]="Check the fishing traps at Crystal Lake and recover the quest items before returning to the fisherman.", -- native Forever 71139 quest 99127
    [99128]="Defeat both Murlocs and Murloc Streamrunners at Crystal Lake. Report back to Jason Mathers.", -- native Forever 71139 quest 99128
    [99130]="Gather Vials of Animal Blood and look for Duskweed Petals on local farms. Bring both to Remy \"Two Times\" in Goldshire.", -- native Forever 71139 quest 99130
    [99143]="Search the nearby murloc camp for 6 pieces of shiny junk to use as fishing bait.", -- native Forever 71139 quest 99143
    [88807]="Defeat 8 Spitelash Warriors and 8 Spitelash Screamers outside the Ruins of Eldarath. Report to Commander Truesong.", -- native Forever 71139 quest 88807
    [88809]="Enter the Ruins of Eldarath. Collect 12 Eldarath Relics from Spitelash Serpent Guards, Sirens, and Myrmidons, then take Lord Sarthiss' Head to Commander Truesong with the relics.", -- native Forever 71139 quest 88809
    [88813]="Find Warlord Krellian in the Temple of Zin-Malor at the Ruins of Eldarath. Defeat him and bring his head to Commander Truesong.", -- native Forever 71139 quest 88813
    [88821]="Look for the Kaldorei woman along the Shattered Strand on the north side of the Bay of Storms.", -- native Forever 71139 quest 88821
    [88857]="Escort Keldara Sunblade out of the Haldarr Encampment, then report to Commander Truesong at Talrendis Point.", -- native Forever 71139 quest 88857
    [88884]="Find the three Highborne tablets in the naga-guarded ruins along Southridge Beach. Return the tablets to Saria Fairmoon.", -- native Forever 71139 quest 88884
    [88917]="Find Lady Sesspira in the Ruins of Eldarath and recover the Staff of Archmage Selwyn for Saria Fairmoon.", -- native Forever 71139 quest 88917
    [89001]="Collect 5 Mosshoof Hides. Look for Mosshoof north of Talrendis Point and bring the hides to Berdun Cliffbrew.", -- native Forever 71139 quest 89001
    [89013]="Use Berdun's Pellet Gun to knock down Wasp Nests north of the Haldarr camp and west of Valormok. Gather 5 Wild Honey.", -- native Forever 71139 quest 89013
    [89015]="Hunt Mammoth Sharks in the deeper water off Azshara's north or south coast, preferably with a group. Bring a Mammoth Shark Steak to Berdun Cliffbrew.", -- native Forever 71139 quest 89015
    [89037]="Take the Memory Crystal from Razorgill near the Tower of Eldara on the northern peninsula. Bring it to Saria Fairmoon.", -- native Forever 71139 quest 89037
    [89038]="Search the Ravencrest Monument on the southern peninsula for the Mark of the Queen. Bring it to Saria Fairmoon.", -- native Forever 71139 quest 89038
    [89470]="Take Saria's Knapsack to Commander Truesong at Talrendis Point.", -- native Forever 71139 quest 89470
    [91497]="Recover the Seal of the Warden, Seal of the Warrior, and Seal of the Ranger from Rimtori's officers. Bring all three to the Sin'dorei Tome of Summoning.", -- native Forever 71139 quest 91497
    [91500]="Break the Seals of the Sin'dorei to draw out Magus Rimtori. Defeat her and bring her head to Ag'tor Bloodfist in Valormok.", -- native Forever 71139 quest 91500
    [91538]="Take the Sin'dorei Tome of Summoning from Rimtori's pedestal and return to Jediga in Valormok.", -- native Forever 71139 quest 91538
    [91547]="Deliver the Sin'dorei Tome of Summoning to Zevrost in Orgrimmar's Cleft of Shadow.", -- native Forever 71139 quest 91547
    [91568]="Use the Treasure Trowel 3000 along Azshara's eastern shore. Bring 10 Highborne Treasure Fragments to Izvi Gildfizz in Valormok.", -- native Forever 71139 quest 91568
    [91569]="Recover a Mana-Siphoning Wand from the blood elf arcanists along the cliffs east of their base camp. Return it to Izvi Gildfizz.", -- native Forever 71139 quest 91569
    [91685]="Use the Mana-Siphoning Wand on the Leyline Rift in Lake Mennar. Bring the Tear of Mennar to Izvi Gildfizz.", -- native Forever 71139 quest 91685
    [94877]="Clear Sunnyglade: defeat 8 Twilight Raiders, 8 Twilight Shadowmancers, and 8 Twilight Neophytes. Report to Demar Brant.", -- native Forever 71139 quest 94877
    [94879]="Collect 5 Twilight Pages in Sunnyglade and deliver them to Ashe Amberhall in Farholde Keep.", -- native Forever 71139 quest 94879
    [94888]="Rescue 5 Farholde Scouts in the Twilight's Shroud, then report to Sergeant Riftan.", -- native Forever 71139 quest 94888
    [63]="Defeat the Corrupt Manifestation of Water. Place its bracers and the Remaining Drops of Purest Water on the Brazier of Everfount in Silverpine Forest.", -- native Forever 71139 quest 63
    [1534]="Fill the Empty Blue Waterskin at the Ruins of Stardust in Ashenvale, then return to Brine in the Barrens.", -- native Forever 71139 quest 1534
    [94465]="Bring the Torch of the Dormant Flame to Braldir Ashmantle in Loch Modan.", -- native Forever 71139 quest 94465
    [94468]="Bring the Torch of Eternal Flame to Bruegs Kindleborn in Dun Morogh.", -- native Forever 71139 quest 94468
    [94497]="Fill the Empty Brown Waterskin below the waterfalls by Hervdana's cave, then return it to her in the Wetlands.", -- native Forever 71139 quest 94497
    [94500]="Fill the Unfilled Blue Waterskin in Astranaar, Ashenvale. Return it to Hervdana Saegrund in the Wetlands.", -- native Forever 71139 quest 94500
    [94501]="Take the Vial of Purest Water to Norric Lochthane in Loch Modan.", -- native Forever 71139 quest 94501
    [94502]="Drink Water Sapta and cleanse the corruption at Stendel's Pond in Westfall, then return to Norric in Loch Modan.", -- native Forever 71139 quest 94502
    [94505]="Bring the Shard of Water to Norric Lochthane in Loch Modan.", -- native Forever 71139 quest 94505
    [1678]="Defeat Vejrek at his hut in the foothills south of Frostmane Hold in Dun Morogh. Bring his head to Muren Stormpike in Ironforge.", -- native Forever 71139 quest 1678
    [1683]="Defeat Vorlus Vilehoof at the moonwell southeast of Ban'ethil Barrow Den in Teldrassil. Bring his horn to Elanaria in Darnassus.", -- native Forever 71139 quest 1683
    [1692]="Bring the Case of Elunite to Smith Mathiel in Darnassus. From Elanaria, head south around the building.", -- native Forever 71139 quest 1692
    [94503]="Speak to the Minor Manifestation of Water in Westfall.", -- native Forever 71139 quest 94503
    [1681]="Recover a load of Umbral Ore from Ironband's Compound south of Helm's Bed Lake in Dun Morogh. Take it to Tormus Deepforge in Ironforge.", -- native Forever 71139 quest 1681
    [1686]="At the wreck near the Auberdine lighthouse, defeat the Shade of Elura for her medallion and collect 8 loads of Elunite Ore from the crates. Return to Elanaria in Darnassus.", -- native Forever 71139 quest 1686
    [1708]="Gather 20 loads of Searing Coral along the Wetlands coast south of Menethil Harbor. Return to Klockmort Spannerspan in Ironforge.", -- native Forever 71139 quest 1708
    [1710]="Search below the Highperch wyvern nests in Thousand Needles for 20 Sunscorched Shells. Return to Mathiel in Darnassus.", -- native Forever 71139 quest 1710
    [1842]="Collect 7 Uncloven Satyr Hooves from satyrs in northeastern Ashenvale. Return to Ula'elek at Sen'jin Village in Durotar.", -- native Forever 71139 quest 1842
    [1846]="Collect 8 Sturdy Dragonmaw Shinbones from Dragonmaw orcs in the Wetlands. Return to Velora Nitely in the Undercity.", -- native Forever 71139 quest 1846
    [94499]="Fill the Empty Red Waterskin at the base of Stonewatch Falls in Redridge, near the Nightcrawler murlocs. Return to Hervdana Saegrund in the Wetlands.", -- native Forever 71139 quest 94499
    [8423]="Defeat 7 Helboar in the Blasted Lands, then return to the Fallen Hero of the Horde.", -- native Forever 71139 quest 8423
    [8424]="Defeat 20 Shadowsworn Adepts, 10 Shadowsworn Cultists, and 20 Shadowsworn Thugs in the Blasted Lands. Return to the Fallen Hero of the Horde.", -- native Forever 71139 quest 8424
    [94614]="Kill 8 Mudfin Oracles and 8 Mudfin Warriors along the river west of Wheeler's Grange.", -- native Forever 71139 quest 94614
    [94842]="Collect 4 Jumbo Crawfish Shells and 8 Mudfin Murloc Heads at the river, and 4 Fresh Manure at the ranch south of Halligan. Bring everything to Halligan Turner.", -- native Forever 71139 quest 94842
    [94923]="Look along the river by the Mudfin murlocs for Robbie's Hat.", -- native Forever 71139 quest 94923
    [94925]="Collect 8 Prized Lion Hides from the pride on the large hill in the middle of the plains.", -- native Forever 71139 quest 94925
    [95561]="Look around Farholde Keep for 6 Fresh Apples for Tessa Dawnbright.", -- native Forever 71139 quest 95561
    [95986]="Use the Tallstrider Call atop the lion hill north of Terral's Watch. Kill the pride leader, retrieve its hide, and return to Watcher Cornelius.", -- native Forever 71139 quest 95986
    [95988]="Gather 3 Crawler Spittle, 1 Fresh Chum, 1 Goblin Degreaser, and 1 Expired Poison for Innkeeper Zizplink in Powderfuse Port.", -- native Forever 71139 quest 95988
    [95975]="Gather 20 Wildflowers and deliver them to Tessa Dawnbright at Farholde Keep.", -- native Forever 71139 quest 95975
    [96081]="Bring 20 Mageweave Cloth to Brother Lowley in Farholde Keep.", -- native Forever 71139 quest 96081
    [94889]="Defeat 8 Twilight Fanatics, 8 Twilight Corrupters, and 8 Twilight Champions in the Twilight's Shroud. Report to Sergeant Riftan.", -- native Forever 71139 quest 94889
    [94890]="Find and defeat Overlord Kilgar in the Twilight's Shroud. Bring his head to Sergeant Riftan.", -- native Forever 71139 quest 94890
    [95119]="Defeat 10 Eastsea Buccaneers and 10 Eastsea Musketeers along Eastwind Shore, north of Powderfuse Port. Report to Wharfmaster Whizzbuzz.", -- native Forever 71139 quest 95119
    [95261]="Gather 15 Beast Entrails and 8 Rotflesh Mushrooms in Riverglades. Bring both to Argo Brinewhistle.", -- native Forever 71139 quest 95261
    [86746]="Defeat 5 Legashi Satyrs, 5 Legashi Rogues, and 5 Legashi Hellcallers. Report to Ekkal at the Ruins of Eldarth.", -- native Forever 71139 quest 86746
    [86777]="Defeat Master Feardred at the camp south of Korsa and bring his amulet back to her.", -- native Forever 71139 quest 86777
    [86792]="Defeat 6 Legashi Hellraisers, 4 Legashi Soulstealers, and 2 Legashi Blackguards. Return to Korsa outside Legashi Stronghold.", -- native Forever 71139 quest 86792
    [939]="Bring the Flute of Xavaric and 5 Jadefire Felbind samples to Eridan Bluewind in southern Felwood.", -- native Forever 71139 quest 939
    [4421]="Defeat 11 Jadefire Felsworns, 9 Jadefire Shadowstalkers, 9 Jadefire Rogues, and Xavathras. Return to Eridan Bluewind.", -- native Forever 71139 quest 4421
    [4906]="Defeat 8 Jadefire Hellcallers, 8 Jadefire Betrayers, 8 Jadefire Tricksters, and Xavaric. Return to Eridan Bluewind.", -- native Forever 71139 quest 4906
    [5155]="Enter Jaedenar and defeat 4 Jaedenar Hounds, 4 Guardsmen, 6 Adepts, and 6 Cultists. Return to Greta Mosshoof.", -- native Forever 71139 quest 5155
    [5156]="Explore Shatter Scar Vale and check the craters for corrupt fel water. Defeat 2 Entropic Beasts and 2 Entropic Horrors, then report to Taronn Redfeather.", -- native Forever 71139 quest 5156
    [5157]="Fill the Empty Canteen at the moonwell in the center of Jaedenar, then return to Greta Mosshoof.", -- native Forever 71139 quest 5157
    [5158]="Take the Corrupt Moon Well Water to Islen Waterseer in the Barrens.", -- native Forever 71139 quest 5158
    [5159]="Bring the Purified Moon Well Water back to Greta Mosshoof in Felwood.", -- native Forever 71139 quest 5159
    [5165]="Use the Purified Moon Well Water on all four Braziers of Protection inside Shadow Hold. Then return to Greta Mosshoof at Emerald Sanctuary.", -- native Forever 71139 quest 5165
    [5202]="Carry the Blood Red Key through Jaedenar and find what it opens.", -- native Forever 71139 quest 5202
    [5204]="Defeat the succubus Rakaiah in Jaedenar, then find the Remains of Trey Lightforge.", -- native Forever 71139 quest 5204
    [5242]="Defeat Moora and Salia and recover Shadow Lord Fel'dan's Head. Bring it to Greta Mosshoof in Felwood.", -- native Forever 71139 quest 5242
    [5385]="Take the Remains of Trey Lightforge to Jessir Moonbow in Felwood.", -- native Forever 71139 quest 5385
    [3062]="Blow the horn near the Hatetalon stones in the northern ruins to summon Edana Hatetalon. Bring her Dark Heart to Talo Thornhoof in Camp Mojache.", -- native Forever 71139 quest 3062
    [3063]="West of Camp Mojache, defeat four each of the Northspring Harpies, Roguefeathers, Windcallers, and Slayers. Return to Talo Thornhoof.", -- native Forever 71139 quest 3063
    [1166]="Head south from Brackenwall Village. Search the Den of Flame and Stonemaul Ruins for Mok'Morokk's grog, snuff, and strongbox; bring all three back to the Overlord.", -- native Forever 71139 quest 1166
    [1168]="At the Stonemaul Ruins, defeat 15 Firemane Scouts, 10 Firemane Ash Tails, and 5 Firemane Guards. Return to Tharg in Brackenwall Village.", -- native Forever 71139 quest 1168
    [1169]="Gather 15 Searing Tongues and 15 Searing Hearts from the searing whelps and hatchlings. Return both stacks to Draz'Zilb in Brackenwall Village.", -- native Forever 71139 quest 1169
    [98205]="Defeat 8 Searing Hatchlings and 8 Searing Whelps in Dustwallow Marsh. Both kill counters must be complete.", -- native Forever 71139 quest 98205
    [1201]="Search east of Brackenwall Village for 9 Theramore Infiltrators, then return to Nazeer Bloodpike.", -- native Forever 71139 quest 1201
    [1204]="Hunt Mudrock turtles along the coast near the bay for 8 Forked Mudrock Tongues. Bring the ingredients to Morgan Stern in Theramore.", -- native Forever 71139 quest 1204
    [1218]="Bring 3 Soothing Spices to Swamp Eye Jarl in Dustwallow Marsh. This stage asks for spices, not frog legs.", -- native Forever 71139 quest 1218
    [1251]="The Blackened Iron Shield is on the chimney at the ruined Shady Rest Inn. Take the shield to Krog in Brackenwall Village.", -- native Forever 71139 quest 1251
    [1252]="Recover Reethe's Badge from the rubble at the ruined inn, then bring it to Captain Garran Vimes in Theramore.", -- native Forever 71139 quest 1252
    [1253]="The Blackened Iron Shield is on the chimney at the ruined Shady Rest Inn. Deliver it to Captain Garran Vimes in Theramore.", -- native Forever 71139 quest 1253
    [1319]="Take the Blackened Iron Shield to Caz Twosprocket at the forge in Theramore. This stage is a handoff, not another shield pickup.", -- native Forever 71139 quest 1319
    [1321]="Take the Blackened Iron Shield to Do'gol, the blacksmith in Brackenwall Village. This stage is a handoff, not another shield pickup.", -- native Forever 71139 quest 1321
    [1322]="Collect 6 Acidic Venom Sacs from Darkfang spiders in the marsh. Bring them to Do'gol so he can clean the writing on the shield.", -- native Forever 71139 quest 1322
    [95194]="Meet Sully McCleary, the SI:7 agent, at the inn on Theramore Isle. Speak with him before leaving town for the next stage.", -- native Forever 71139 quest 95194
    [95196]="Let Sully leave the inn first. Meet him behind the graveyard outside Theramore and speak with him there.", -- native Forever 71139 quest 95196
    [95285]="Speak with Sergeant Ulka on Alcaz Isle to learn what happened to the Kor'kron contingent. This is the conversation stage.", -- native Forever 71139 quest 95285
    [891]="Head south from Ratchet along the Merchant Coast to Northwatch Hold. Collect 10 Theramore Medals and defeat Captain Fairmount, Cannoneer Whessan, and Cannoneer Smythe.", -- native Forever 71139 quest 891
    [843]="At the Bael Modan excavation, defeat 15 Bael'dun Excavators and 5 Bael'dun Foremen. Retrieve Khazgorm's Journal and take it to Gann Stonespire.", -- native Forever 71139 quest 843
    [846]="Collect 6 Nitroglycerin, 6 Wood Pulp, and 6 Sodium Nitrate from the dwarves at the Keep. Bring all three sets to Gann Stonespire.", -- native Forever 71139 quest 846
    [878]="North of Camp Taurajo, defeat 6 Bristleback Water Seekers, 12 Bristleback Thornweavers, and 12 Bristleback Geomancers. Return to Mangletooth.", -- native Forever 71139 quest 878
    [879]="Find Nak, Kuz, and Lok Orcbane in the far southern Barrens. Bring their three skulls back to Mangletooth at Camp Taurajo.", -- native Forever 71139 quest 879
    [893]="Beyond the Field of Giants, collect a Backstabber from Razormane stalkers, a Charred Wand from seers, and a War Shield from warfrenzies. Return to Tatternack Steelforge at Camp Taurajo.", -- native Forever 71139 quest 893
    [900]="Close the Fuel Control Valve, Regulator Valve, and Main Control Valve. Return to the same control console after all three are closed.", -- native Forever 71139 quest 900
    [905]="Collect Sunscale feathers from raptors. Use them at all three Scytheclaw nests southwest of the Stagnant Oasis, then return to Sergra Darkthorn.", -- native Forever 71139 quest 905
    [6543]="Open the Bundle of Reports. Visit Zoram'gar Outpost, Splintertree Post, and the eastern Ashenvale road near Azshara. Exchange a report with each contact and return the three updates to Kadrak.", -- native Forever 71139 quest 6543
    [887]="In the pirate camp south of Ratchet, defeat 12 Southsea Brigands and 6 Southsea Cannoneers. Report back to Gazlowe.", -- native Forever 71139 quest 887
    [888]="Search the pirate camp south of Ratchet for the Shipment of Boots and the Telescopic Lens. Bring both to Gazlowe.", -- native Forever 71139 quest 888
    [97250]="Go to the Barrens border with Barrens Marsh. Defeat 2 Encroaching Soldiers and 1 Outraged Pillager there, then return to Grunt Logmar at Camp Taurajo.", -- native Forever 71139 quest 97250
    [98093]="In southern Barrens near Sulhasa, defeat 7 Stormhide lizards and 7 Hecklefang Stalkers. Both groups must be cleared.", -- native Forever 71139 quest 98093
    [844]="Hunt plainstriders east of the Crossroads for 7 Plainstrider Beaks. Return to Sergra Darkthorn at the Crossroads.", -- native Forever 71139 quest 844
    [845]="Hunt Zhevra Runners north or south of the Crossroads for 4 Zhevra Hooves. Bring them to Sergra Darkthorn.", -- native Forever 71139 quest 845
    [851]="At the Stagnant Oasis southeast of the Crossroads, defeat centaur near their command tent until Verog comes. Return Verog's Head to Regthar Deathgate west of the Crossroads.", -- native Forever 71139 quest 851
    [869]="Hunt raptors in the Barrens for 12 Raptor Heads. Bring them to Gazrog at the Crossroads.", -- native Forever 71139 quest 869
    [870]="Search the waters of the Forgotten Pools northwest of the Crossroads for the power source, then report to Tonga Runetotem.", -- native Forever 71139 quest 870
    [877]="Take the Dried Seeds to the Stagnant Oasis southeast of the Crossroads. Test them at a fissure and return to Tonga Runetotem.", -- native Forever 71139 quest 877
    [881]="Find the giant kodo bones northeast of the Crossroads. Blow the horn there to summon Echeyakee, then bring its hide to Sergra Darkthorn.", -- native Forever 71139 quest 881
    [882]="Get a zhevra carcass and bring it to the dead tree northwest of Ratchet to draw out Ishamuhale. Take the fang to Jorn at Camp Taurajo.", -- native Forever 71139 quest 882
    [890]="Take Gazlowe's Ledger from Ratchet to Wharfmaster Dizzywig at the docks so he can check the shipment records.", -- native Forever 71139 quest 890
    [892]="Take Gazlowe's Ledger back to Gazlowe in Ratchet. The dockside records check is complete for this stage.", -- native Forever 71139 quest 892
    [901]="Get the Console Key from Tinkerer Sniggles, then bring the key back to the control console.", -- native Forever 71139 quest 901
    [903]="Hunt Savannah Prowlers in the tall grass southwest of the Crossroads for 7 Prowler Claws. Return to Sergra Darkthorn.", -- native Forever 71139 quest 903
    [907]="In the southern Barrens, hunt Stormsnouts, Stormhides, or Thunderheads for 3 Thunder Lizard Blood. Bring the blood to Jorn Skyseer at Camp Taurajo.", -- native Forever 71139 quest 907
    [913]="Hunt a Thunderhawk for its wings and bring them to Jorn Skyseer at Camp Taurajo.", -- native Forever 71139 quest 913
    [207]="Transcribe four tablets: one at Bal'lal Ruins, one at the Vile Reef, and two in the Ruins of Zul'Kunda. Bring all four legends to Brother Nimetz.", -- native Forever 71139 quest 207
    [338]="Complete Chapters I through IV with Barnil Stonepot, then turn in all four completed chapters. Individual pages are for the chapter quests.", -- native Forever 71139 quest 338
    [339]="Bring pages 1, 4, 6, and 8 to Barnil Stonepot to complete Chapter I.", -- native Forever 71139 quest 339
    [340]="Bring pages 10, 11, 14, and 16 to Barnil Stonepot to complete Chapter II.", -- native Forever 71139 quest 340
    [341]="Bring pages 18, 20, 21, and 24 to Barnil Stonepot to complete Chapter III.", -- native Forever 71139 quest 341
    [342]="Bring pages 25, 26, and 27 to Barnil Stonepot to complete Chapter IV.", -- native Forever 71139 quest 342
    [586]="Defeat 8 Skullsplitter Hunters, 6 Headhunters, and 4 Berserkers. Take Ana'thek the Cruel's broken armor to the Bubbling Cauldron in Grom'gol.", -- native Forever 71139 quest 586
    [97386]="At the Mosh'Ogg Ogre Mount east of Grom'gol, defeat three each of the Spellcrafters, Warmongers, Maulers, and Shaman. Report to Commander Aggro'gosh.", -- native Forever 71139 quest 97386
    [97405]="Head to Mosh'Ogg Ogre Mount. Defeat three each of the Spellcrafters, Warmongers, Maulers, and Shaman for Knaz Blunderflame.", -- native Forever 71139 quest 97405
    [202]="Enter the Stockpile inside Kurzen's Compound. Defeat 6 Kurzen Elites and 4 Kurzen Subchiefs and take Kurzen's Head to Lieutenant Doren in the Rebel Camp.", -- native Forever 71139 quest 202
    [585]="Collect one trophy each from the Balia'mah, Ziata'jai, and Zul'Mamwe trophy piles. Take them to the Bubbling Cauldron at Grom'gol.", -- native Forever 71139 quest 585
    [604]="Raid the Bloodsail camp on the Wild Shore. Defeat 10 Bloodsail Swashbucklers, collect the Bloodsail Charts and Orders, and report to Fleet Master Seahorn in Booty Bay.", -- native Forever 71139 quest 604
    [608]="Defeat Captain Stillwater, Captain Keelhaul, and Fleet Master Firallon at the Bloodsail landing. Return to Fleet Master Seahorn in Booty Bay.", -- native Forever 71139 quest 608
    [609]="Search the Ruins of Aboraz and Jubuwal for Maury, Jon-Jon, and Chucky. Bring their foot, spyglass, and ring to Sea Wolf MacKinley in Booty Bay.", -- native Forever 71139 quest 609
    [569]="Defeat 10 Ogre Brutes and 5 Ogre Witch Doctors for Commander Aggro'gosh at Grom'gol. These are the targets for this Defense stage.", -- native Forever 71139 quest 569
    [570]="Across the river from Mizjah Ruins to the southeast, gather 8 Shadowmaw Claws and a Pristine Tigress Fang. Return to Far Seer Mok'thardin.", -- native Forever 71139 quest 570
    [573]="At the Holy Spring above the western coastal bluffs, collect Holy Spring Water and defeat 10 Naga Explorers. Return to Far Seer Mok'thardin.", -- native Forever 71139 quest 573
    [574]="Defeat 10 Kurzen Commandoes and 6 Kurzen Headshrinkers, then report to Lieutenant Doren at the Rebel Camp.", -- native Forever 71139 quest 574
    [584]="Find Gan'zulah and Nezzliok the Dire deep in Zul'Kunda. Bring their heads to the Bubbling Cauldron at Grom'gol.", -- native Forever 71139 quest 584
    [611]="Use Catelyn's Blade on the Altar of the Tides in the sunken troll ruins. Defeat Gazban and bring back both the Stone of the Tides and the blade.", -- native Forever 71139 quest 611
    [97047]="Search Kurzen's Compound for both Wendel's cage key and a disguise. Return to the cage once you have both.", -- native Forever 71139 quest 97047
    [185]="Hunt 10 Young Stranglethorn Tigers near Nesingwary's Expedition. Return to Ajeck Rouack.", -- native Forever 71139 quest 185
    [186]="Hunt 10 mature Stranglethorn Tigers, not the young ones, and return to Ajeck Rouack.", -- native Forever 71139 quest 186
    [187]="Hunt 10 Elder Stranglethorn Tigers. Report back to Ajeck Rouack before the final hunt.", -- native Forever 71139 quest 187
    [190]="Hunt 10 Young Panthers, then return to Sir S. J. Erlgadin at Nesingwary's Expedition.", -- native Forever 71139 quest 190
    [191]="Hunt 10 Panthers, not the young ones, then return to Sir S. J. Erlgadin.", -- native Forever 71139 quest 191
    [192]="Hunt 10 Shadowmaw Panthers, then report to Sir S. J. Erlgadin for the next hunt.", -- native Forever 71139 quest 192
    [194]="Defeat 10 Stranglethorn Raptors for Hemet Nesingwary. Lashtail Raptors are for a later stage.", -- native Forever 71139 quest 194
    [195]="Defeat 10 Lashtail Raptors and report to Hemet Nesingwary. This is the second Raptor Mastery stage.", -- native Forever 71139 quest 195
    [196]="Defeat 10 Jungle Stalkers and report to Hemet Nesingwary. This is the third Raptor Mastery stage.", -- native Forever 71139 quest 196
    [210]="Take the broken cook pot from Nesingwary's Expedition to Krazek in Booty Bay.", -- native Forever 71139 quest 210
    [328]="Take the Small Brass Key from Herod's records to his strongbox inside the Stockpile behind Kurzen's Compound.", -- native Forever 71139 quest 328
    [329]="Take the Muddy Note from Herod's strongbox to Lieutenant Doren at the Rebel Camp.", -- native Forever 71139 quest 329
    [568]="Defeat 15 Lashtail Raptors and report to Commander Aggro'gosh at Grom'gol.", -- native Forever 71139 quest 568
    [571]="Collect the Aged Gorilla Sinew and return it to Far Seer Mok'thardin in Grom'gol.", -- native Forever 71139 quest 571
    [572]="Collect 10 Jungle Stalker Feathers and return to Far Seer Mok'thardin at Grom'gol.", -- native Forever 71139 quest 572
    [577]="Gather 5 Snapjaw Crocolisk Skins and bring them to Drizzlik in Booty Bay.", -- native Forever 71139 quest 577
    [581]="Hunt Bloodscalp trolls north of Grom'gol for 9 Bloodscalp Tusks, then return to Nimboya.", -- native Forever 71139 quest 581
    [589]="In the Crystalvein Mine, gather 3 Pulsing Blue Shards from Ironjaw Basilisks. Bring the shards to Kin'weelay at Grom'gol.", -- native Forever 71139 quest 589
    [601]="Return to the haunted island and collect 6 Water Elemental Bracers. Take them to Baron Revilgaz in Booty Bay.", -- native Forever 71139 quest 601
    [606]="Hunt Elder Mistvale Gorillas for 5 Mistvale Giblets. Take them to Shaky Phillipe on the Booty Bay docks.", -- native Forever 71139 quest 606
    [607]="Take Shaky's Payment from the docks to Sea Wolf MacKinley in Booty Bay.", -- native Forever 71139 quest 607
    [610]="Find Pretty Boy Duncan among the Bloodsail Buccaneers and recover Catelyn's dagger from him.", -- native Forever 71139 quest 610
    [627]="Bring 4 Lesser Bloodstone Ore to Krazek. The ore comes from the Drywhisker Gorge cave in the Arathi Highlands; another miner can supply it.", -- native Forever 71139 quest 627
    [544]="Search Lordamere Internment Camp for the four Forsaken defectors and recover all four stolen artifacts. Return to Tarren Mill with the full set.", -- native Forever 71139 quest 544
    [565]="Bring Bartolo Ginsetti in Southshore a Bolt of Wool, a Hillman's Cloak, Fine Thread, and 10 clumps of Yeti Fur. A leatherworker makes the Hillman's Cloak.", -- native Forever 71139 quest 565
    [567]="Find Clerk Horrace Whitesteed, Citizen Wilkes, Miner Hackett, and Farmer Kalaba in Hillsbrad. Finish all four bounty targets before returning to High Executor Darthalia.", -- native Forever 71139 quest 567
    [519]="Defeat the three lieutenants, Targ, Muckrake, and Glommus. Bring all three heads to Melisara in Tarren Mill.", -- native Forever 71139 quest 519
    [98095]="Use one Apothecary Vial at each of three marked places: the hills by Dun Garok, the plateau above Durnholde Keep and the Headland ridge above Hillsbrad. Return to Deathstalker Masoj.", -- native Forever 71139 quest 98095
    [99326]="Inspect all three riding horses, then speak with the stable hand again to choose your mount. The inspections are the quest objectives.", -- native Forever 71139 quest 99326
    [496]="Hunt bears and creepers outside Tarren Mill for 10 Gray Bear Tongues and one Creeper Ichor. Bring both ingredients to Apothecary Lydon.", -- native Forever 71139 quest 496
    [498]="Cross the river southeast of Tarren Mill to Durnholde Keep. Free both Drull and Tog'thar, then report to Krusk.", -- native Forever 71139 quest 498
    [503]="Find Gol'dir at the Syndicate base in the Alterac Mountains north of Tarren Mill. Free him before reporting to Krusk.", -- native Forever 71139 quest 503
    [520]="Defeat Mug'Thol and bring both his head and the Crown of Will to Melisara in Tarren Mill.", -- native Forever 71139 quest 520
    [536]="At the Western Strand, defeat 10 Torn Fin Tidehunters and 10 Torn Fin Oracles. Report to Lieutenant Farren Orinelle in Southshore.", -- native Forever 71139 quest 536
    [549]="Search Durnholde Keep southeast of Tarren Mill for 10 Syndicate Rogues and 10 Syndicate Watchmen. Return to High Executor Darthalia.", -- native Forever 71139 quest 549
    [555]="Hunt Snapjaws in Lake Lordamere for 10 Turtle Meat. Bring that and one Soothing Spices to Chef Jessen in Southshore.", -- native Forever 71139 quest 555
    [562]="At the Eastern Strand, defeat 10 Daggerspine Shorehunters and 10 Daggerspine Sirens. Return to Lieutenant Farren Orinelle in Southshore.", -- native Forever 71139 quest 562
    [564]="Hunt in Alterac for 8 Mountain Lions and 10 Hulking Mountain Lions. Report to Darren Malvew in Southshore.", -- native Forever 71139 quest 564
    [676]="Find the ogre mound northeast of Stromgarde in the Arathi Highlands. Defeat 8 Boulderfist Ogres and 10 Boulderfist Enforcers, then report to Drum Fel in Hammerfall.", -- native Forever 71139 quest 676
    [98071]="Leave the Fallrook Varietal by the gathering fireplace at the bottom of Dun Garok. Bring a sack of Homebrew Hops back from the fort.", -- native Forever 71139 quest 98071
    [501]="Collect 10 Mountain Lion Blood and return it to Apothecary Lydon in Tarren Mill.", -- native Forever 71139 quest 501
    [507]="Find Lord Aliden Perenolde's manor near the shores of Lordamere Lake. Defeat him, then ask Elysa about Taretha's pendant.", -- native Forever 71139 quest 507
    [509]="At Nethander Stead south of Tarren Mill, pick 6 Mudsnout Blossoms for Apothecary Lydon.", -- native Forever 71139 quest 509
    [513]="Take the Mudsnout Composite to Master Apothecary Faranell in the Undercity. This stage is a delivery, not another blossom collection.", -- native Forever 71139 quest 513
    [517]="At Dun Garok, recover a keg of Shindigger Stout and return it to Apothecary Lydon in Tarren Mill.", -- native Forever 71139 quest 517
    [518]="Defeat 14 Crushridge Maulers in the ruins of Alterac, then report to Melisara at Tarren Mill.", -- native Forever 71139 quest 518
    [533]="Search the Syndicate camp north of Tarren Mill for information about Gol'dir. Take the information to Krusk.", -- native Forever 71139 quest 533
    [559]="Collect 10 Murloc Heads from murlocs on the Western Strand. Take the heads to Lieutenant Farren Orinelle in Southshore.", -- native Forever 71139 quest 559
    [560]="Deliver the sack of murloc heads to Marshal Redpath in Southshore. This stage does not require hunting more murlocs.", -- native Forever 71139 quest 560
    [658]="Near Go'Shek Farm in the Arathi Highlands, find the Forsaken Courier and recover her Sealed Folder. Take it to Quae near the farm.", -- native Forever 71139 quest 658
    [98094]="Take the updated orders to Deathstalker Masoj south of Tarren Mill. His post is on elevated ground north of Nethander Stead, outside the fort.", -- native Forever 71139 quest 98094
    [7862]="Defeat 20 each of the Vilebranch Berserkers, Shadow Hunters, Blood Drinkers, and Soul Eaters. Report to Primal Torntusk in Revantusk Village.", -- native Forever 71139 quest 7862
    [1452]="Collect 3 Roc Gizzards in Tanaris and 3 Groddoc Livers and 3 Ironfur Livers in Feralas. Take all three ingredients back to Rhapsody Shindigger in the Hinterlands.", -- native Forever 71139 quest 1452
    [2988]="Check all three cages across the two Witherbark villages. Return to Gryphon Master Talonaxe in Aerie Peak after checking them.", -- native Forever 71139 quest 2988
    [2877]="At Skulk Rock, defeat 10 Green Sludges and 10 Jade Oozes. Report to Fraggar Thundermantle in Aerie Peak.", -- native Forever 71139 quest 2877
    [2994]="Climb to the top of Jintha'Alor, defeat Vile Priestess Hexx for the cage key, then free Sharpbeak from the cage.", -- native Forever 71139 quest 2994
    [7828]="Find the Silvermane wolves in the Hinterlands. Defeat 15 Silvermane Stalkers and 15 Silvermane Howlers, then return to Huntsman Markhor in Revantusk Village.", -- native Forever 71139 quest 7828
    [7844]="Search around Shaol'watha and Agol'watha for 30 Vilebranch Scalpers and 15 Vilebranch Soothsayers. Return to Mystic Yayo'jin in Revantusk Village.", -- native Forever 71139 quest 7844
    [7849]="Recover Huntsman Malkhor's skull from the Pile of Skulls and his bones from the Pile of Bones at Jintha'Alor. Bring both remains to Huntsman Markhor.", -- native Forever 71139 quest 7849
    [7861]="At the top of Jintha'Alor, defeat Vile Priestess Hexx and 20 Vilebranch Aman'zasi Guards. Return to Primal Torntusk in Revantusk Village.", -- native Forever 71139 quest 7861
    [81788]="Take the Emerald Dream portal in Seradane to the Agol'watha Nightmare Incursion. Defeat 10 Wrath Whelps and 3 Wyrmkin Starhunters, then return to Field Captain Korlian.", -- native Forever 71139 quest 81788
    [485]="Take the distress beacon to Oglethorpe's homing robot near Skulk Rock at the head of the Hinterlands river. This stage is finding the robot, not the escort.", -- native Forever 71139 quest 485
    [1469]="Take the Atal'ai Tablet Fragment to Brohann Caskbelly in Stormwind. No return to the sunken temple is needed for this handoff.", -- native Forever 71139 quest 1469
    [2933]="Take a Venom Bottle from the Witherbark village to the apothecary in Tarren Mill.", -- native Forever 71139 quest 2933
    [2934]="Find spiders near Shadra'Alor for an Undamaged Venom Sac. Bring it back to Apothecary Lydon in Tarren Mill.", -- native Forever 71139 quest 2934
    [2989]="Check the top of the Altar of Zul on the western edge of Vilebranch territory, then report to Gryphon Master Talonaxe.", -- native Forever 71139 quest 2989
    [2990]="Take Sharpbeak's Feather to Thadius Grimshade in the Blasted Lands. He can use it for the next stage of the search.", -- native Forever 71139 quest 2990
    [4787]="Look for the Ancient Egg in the cave behind Jintha'Alor's upper amphitheater. Bring the egg to Yeh'kinya in Tanaris.", -- native Forever 71139 quest 4787
    [7846]="Find Hitah'ya the Keeper in the cave near the captive Elder Torntusk. Take the Shackle Key back to the Elder at Jintha'Alor.", -- native Forever 71139 quest 7846
    [7815]="Defeat 15 Saltwater Snapjaw turtles and report to Katoom the Angler at Revantusk Village.", -- native Forever 71139 quest 7815
    [7829]="Hunt 20 Savage Owlbeasts in the Hinterlands and report to Huntsman Markhor at Revantusk Village.", -- native Forever 71139 quest 7829
    [7850]="Collect 10 Vessels of Tainted Blood throughout Jintha'Alor and bring them to Primal Torntusk at Revantusk Village.", -- native Forever 71139 quest 7850
    [3123]="In the Hinterlands, defeat 10 Wildkin and use the Muisek Vessel on them. Return the 10 Wildkin Muiseks and the vessel to Witch Doctor Uzer'i.", -- native Forever 71139 quest 3123
    [3124]="Defeat 10 Frayfeather Hippogryphs in the High Wilderness south of Camp Mojache. Use the Muisek Vessel on the fallen hippogryphs.", -- native Forever 71139 quest 3124
    [3125]="West of Camp Mojache, defeat 8 Sprite Darters or Sprite Dragons and use the Muisek Vessel on their remains.", -- native Forever 71139 quest 3125
    [3126]="Defeat 3 Wandering Forest Walkers in Feralas and use the Muisek Vessel on them.", -- native Forever 71139 quest 3126
    [3127]="Look for Land Walkers or Cliff Giants in northwestern Feralas. Defeat 7 and use the Muisek Vessel on the fallen giants.", -- native Forever 71139 quest 3127
    [3128]="Gather 2 Splintered Logs, 6 Encrusted Minerals, 20 Resilient Sinew and 40 Metallic Fragments. Bring the materials to Witch Doctor Uzer'i in Camp Mojache.", -- native Forever 71139 quest 3128
    [2970]="At the Grimtotem camps, defeat 12 Naturalists, 10 Raiders and 6 Shamans. Return to Jer'kai Moonweaver.", -- native Forever 71139 quest 2970
    [2975]="Follow the river north to the Gordunni outpost and defeat 10 Gordunni Ogres, 10 Ogre-Magi and 5 Brutes. Return to Rok Orhan.", -- native Forever 71139 quest 2975
    [2980]="Go to the High Wilderness ruins southwest of Camp Mojache. Defeat 10 Gordunni Shaman, 10 Warlocks and 5 Maulers, then return to Rok Orhan.", -- native Forever 71139 quest 2980
    [2982]="Clear the High Wilderness ruins of 8 Gordunni Warlocks, 8 Shaman and 8 Brutes. Return to Angelas Moonbreeze.", -- native Forever 71139 quest 2982
    [2987]="Use Orwin's shovel on the blue glows at the Gordunni Outpost north of Camp Mojache. Bring 12 Gordunni Cobalt to Orwin Gizzmick.", -- native Forever 71139 quest 2987
    [2862]="Collect 10 Woodpaw Gnoll Manes from Woodpaw gnolls and bring them to Hadoken Swiftstrider in Camp Mojache.", -- native Forever 71139 quest 2862
    [2863]="Defeat 5 Woodpaw Alphas and return to Hadoken Swiftstrider within one hour.", -- native Forever 71139 quest 2863
    [965]="Find Balthule Shadowstrike near the Tower of Althalaxx northeast of Auberdine in Darkshore.", -- native 71139 Althalaxx stage 965
    [966]="Gather 4 Worn Parchments from the warlocks outside the Tower of Althalaxx and return to Balthule Shadowstrike. The warlocks inside are stronger.", -- native 71139 Althalaxx stage 966
    [967]="Carry Balthule's letter south to Delgren the Purifier at Maestra's Post in Ashenvale.", -- native 71139 Althalaxx stage 967
    [970]="Recover the Glowing Soul Gem from the Dark Strand at Ordil'Aran, northeast of Maestra's Post in Ashenvale. Return to Delgren the Purifier.", -- native 71139 Althalaxx stage 970
    [973]="Recover Ilkrud Magthrull's Tome at the Fire Scar Shrine in southwestern Ashenvale. Take it to Delgren the Purifier at Maestra's Post.", -- native 71139 Althalaxx stage 973
    [1140]="Free the trapped Highborne souls in Night Run and Satyrnaar in northeastern Ashenvale. Report back to Delgren the Purifier at Maestra's Post.", -- native 71139 Althalaxx stage 1140
    [1167]="Return to Darkshore and speak with Balthule Shadowstrike near the Tower of Althalaxx before confronting Athrikus.", -- native 71139 Althalaxx stage 1167
    [1143]="Defeat Athrikus Narassin at the top of the tower. Bring his head to Balthule Shadowstrike in Darkshore. Watch for the stronger warlocks inside.", -- native 71139 Althalaxx stage 1143
    [894]="Reach the Venture Company research site southwest of the Sludge Fen. Use the control console to begin the retrieval.", -- native 71139 Barrens stage 894
    [902]="Take the recovered Samophlange from the control console back to Sputtervalve in Ratchet.", -- native 71139 Barrens stage 902
    [3281]="Search the raptor nests in the Raptor Grounds south of Ratchet for the Stolen Silver, then bring it to Gazrog at the Crossroads.", -- native 71139 Barrens stage 3281
    [3924]="Look for Boss Copperplug and the missing manual pages at Boulder Lode Mine in the northeastern Barrens. Deliver the complete manual to Rilli Greasygob in Orgrimmar.", -- native 71139 Barrens stage 3924
    [4921]="Look for signs of Mankrik's wife at the small tauren camp by the Gold Road. Return to Mankrik at the Crossroads after you find her.", -- native 71139 Barrens stage 4921
    [261]="At the Valley of Bones in southern Desolace, defeat 30 Undead Ravagers and return to Brother Anton at Nijel's Point.", -- native 71139 objective #381330
    [1052]="Take Brother Anton's Letter of Commendation to Raleigh the Devout in Southshore, Hillsbrad Foothills. This is the letter delivery, not the Ravager hunt.", -- native 71139 objective #381071
    [1053]="In Scarlet Monastery, defeat Houndmaster Loksey in the Library, Herod in the Armory, and Scarlet Commander Mograine and High Inquisitor Whitemane in the Cathedral. Return to Raleigh the Devout in Southshore.", -- native 71139 objectives #380892-380895
    [275]="Defeat 12 Fen Creepers along the Wetlands waterways, then report to Rethiel the Greenwarden.", -- native Forever 71139 quest 275
    [276]="In the southern Wetlands near the dwarven gate of Algaz, defeat 15 Mosshide Gnolls and 10 Mosshide Mongrels. Return to Rethiel the Greenwarden.", -- native Forever 71139 quest 276
    [277]="Gather 9 Crude Flints from the larger Mosshides, not the smaller gnolls or mongrels. Bring them to Rethiel the Greenwarden.", -- native Forever 71139 quest 277
    [281]="Search crates and barrels in the coastal murloc hovels for cargo from the Blind Princess and clues to the Menethil Statuette.", -- native Forever 71139 quest 281
    [284]="The first group of hovels held no statuette. Continue to the nearby murloc hovels to the north and northeast to look for clues.", -- native Forever 71139 quest 284
    [285]="Keep searching the murloc hovels farther north for the Menethil Statuette.", -- native Forever 71139 quest 285
    [288]="Buy a Flagon of Mead and bring it to First Mate Fitzsimmons in Menethil Harbor.", -- native Forever 71139 quest 288
    [289]="At the wrecks north of Menethil, defeat 13 Cursed Sailors and 5 Cursed Marines, and take First Mate Snellig's snuffbox. Return to Fitzsimmons.", -- native Forever 71139 quest 289
    [290]="Recover the key from Captain Halyndor aboard the Intrepid and use it on the locked strongbox to recover its cursed contents.", -- native Forever 71139 quest 290
    [292]="Take the Cursed Eye of Paleth to Glorin Steelbrow in Menethil Harbor so he can examine the curse.", -- native Forever 71139 quest 292
    [293]="Bring the Cursed Eye of Paleth to Archbishop Benedictus in Stormwind's Cathedral of Light.", -- native Forever 71139 quest 293
    [294]="Defeat 10 Mottled Screechers and 10 Mottled Raptors west of Whelgar's bluff, then return to Ormer Ironbraid.", -- native Forever 71139 quest 294
    [295]="At the dig site below the bluff, defeat 10 Mottled Scytheclaws and 10 Mottled Razormaws. Return to Ormer Ironbraid.", -- native Forever 71139 quest 295
    [296]="Defeat Sarltooth near Whelgar's Excavation Site and bring one of his talons back to Ormer Ironbraid.", -- native Forever 71139 quest 296
    [299]="Search artifacts and loose soil at Whelgar's Excavation Site for the Ados, Modr, Golm and Neru fragments. Bring all four to Prospector Whelgar.", -- native Forever 71139 quest 299
    [98208]="Recover Nord'el from the Flying Osprey wreck south of Menethil Harbor. Bring the bloom back to Sylessa Duskwhisper.", -- native Forever 71139 quest 98208
    [98209]="Take Nord'el to Thundris Windweaver in Auberdine. The boat from Menethil Harbor is the route Sylessa recommends.", -- native Forever 71139 quest 98209
    [3881]="Recover the Crate of Foodstuffs and Research Equipment from the abandoned southwestern and northeastern expedition camps. Take both to Williden Marshal.", -- native Forever 71139 quest 3881
    [3882]="Collect 8 Dinosaur Bones from stegodons or diemetradons around Terror Run. Bring them to Spark Nilminer in Un'Goro Crater.", -- native Forever 71139 quest 3882
    [3883]="Use the Scraping Vial on a hive wall near the hanging larvae in a Gorishi hatchery in southern Un'Goro. Bring the sample to Hol'anyee Marshal.", -- native Forever 71139 quest 3883
    [3884]="Bring Williden's Journal to Williden Marshal at Marshal's Refuge in northern Un'Goro Crater.", -- native Forever 71139 quest 3884
    [4491]="Escort Ringo back to Spraggle at Marshal's Refuge. If he faints along the way, revive him with Spraggle's Canteen.", -- native Forever 71139 quest 4491
    [4492]="Find Ringo at Fire Plume Ridge. Bring the canteen Spraggle gave you.", -- native Forever 71139 quest 4492
    [4501]="Defeat 10 Pterrordax and 15 Frenzied Pterrordax, then report to Spraggle Frock at Marshal's Refuge.", -- native Forever 71139 quest 4501
    [4503]="Collect 8 Webbed Diemetradon Scales and 8 Webbed Pterrordax Scales for Shizzle at Marshal's Refuge.", -- native Forever 71139 quest 4503
    [4290]="Take a Piece of Threshadon Carcass from Lar'korwi's recent kill, then return it to Torwa Pathfinder.", -- native Forever 71139 quest 4290
    [4291]="Approach ravasaur eggs west of Torwa to draw out Lar'korwi's mates. Collect 2 Ravasaur Pheromone Glands and bring them back to Torwa.", -- native Forever 71139 quest 4291
    [4292]="At the bone-covered trail north of Torwa, use the meat and scent mixture from his pouch to lure Lar'korwi. Defeat him and bring his head back to Torwa.", -- native Forever 71139 quest 4292
    [729]="Follow the road south from Auberdine to check on Prospector Remtravel at the excavation site.", -- native Forever 71139 quest 729
    [731]="Protect Prospector Remtravel while he searches for the fossil. When the escort is over, report to Archaeologist Hollee in Auberdine.", -- native Forever 71139 quest 731
    [741]="Take Remtravel's mysterious fossil to Chief Archaeologist Greywhisker in Darnassus.", -- native Forever 71139 quest 741
    [942]="Take the mysterious fossil to Archaeologist Flagongut at Deepwater Tavern in Menethil Harbor. The ship leaves from Auberdine.", -- native Forever 71139 quest 942
    [944]="Search the Master's Glaive in southern Darkshore. Use the Phial of Scrying to create a Scrying Bowl, then use the bowl to speak with Onu.", -- native Forever 71139 quest 944
    [945]="Escort Therylune out of the Master's Glaive, then tell Therysil at the Shrine of Aessina in Ashenvale that her sister is safe.", -- native Forever 71139 quest 945
    [951]="Search the grass and broken stones in the ruins of Mathystra for 6 Mathystra Relics. Bring them to Onu at the Grove of the Ancients.", -- native Forever 71139 quest 951
    [2138]="Defeat 20 Rabid Thistle Bears in the Darkshore forest and return to Tharnariun Treetender. This follow-up does not use the capture trap.", -- native Forever 71139 quest 2138

    [983]="Collect 6 Crawler Legs and put them in Buzzbox 827, just south of Auberdine.", -- native Forever 71139 quest and objective 381048
    [1001]="Collect 3 Thresher Eyes from Darkshore Threshers offshore. Take them to Buzzbox 411 on the beach north of Auberdine.", -- native Forever 71139 quest and objective 381212
    [1002]="Collect 6 Moonstalker Fangs and take them to Buzzbox 323 near the road bridge north of Auberdine.", -- native Forever 71139 quest and objective 381218
    [1003]="Collect 4 Grizzled Scalps from Grizzled Thistle Bears south of Auberdine. Look for Buzzbox 525 in bushes by the fence far down the road.", -- native Forever 71139 quest and objective 380986
    [3524]="Recover Sea Creature Bones from the creature beached just south of Auberdine. Bring them to Gwennyth Bly'Leggonde in Auberdine.", -- native Forever 71139 quest and objective 382392
    [4681]="Recover the Sea Turtle Remains from the Skeletal Sea Turtle near a sunken ship in the water west of Auberdine. Return to Gwennyth Bly'Leggonde.", -- native Forever 71139 quest and objective 382968
    [2118]="Set Tharnariun's trap in the forest and lure a living Rabid Thistle Bear through it. When it follows you, lead it back to Tharnariun in Auberdine.", -- native Forever 71139 quest and objective 381874
    [6123]="Gather 5 Earthroot and 12 Lunar Funguses. Look for fungal blooms in the moonkin caves east of Auberdine, then bring the reagents to Alanndarian Nightsong.", -- native Forever 71139, exact quest 6123
    [6124]="Use the Curative Animal Salve on 10 Sickly Deer in Darkshore, from south of Cliffspring River toward the Ashenvale border. Afterward, speak with Dendrite Starblaze in Moonglade.", -- native Forever 71139, exact quest 6124
    [6125]="Return to Mathrengyl Bearwalker in Darnassus's Cenarion Enclave for the next lesson.", -- native Forever 71139, exact quest 6125
    [6128]="Gather 5 Earthroot and 5 Kodo Horns from kodos in the northern Barrens. Bring them to Tonga Runetotem at the Crossroads.", -- native Forever 71139, exact quest 6128
    [6129]="Use the Curative Animal Salve on 10 Sickly Gazelles north of the road through the Crossroads. Afterward, speak with Dendrite Starblaze in Moonglade.", -- native Forever 71139, exact quest 6129
    [6130]="Return to Turak Runetotem on the Elder Rise of Thunder Bluff for the next lesson.", -- native Forever 71139, exact quest 6130
    [98197]="Recover 6 Khaz Modan Timber and 30 Khaz Modan Iron from Menethil Harbor. Bring the supplies to Valstag Ironjaw.", -- native Forever 71139, exact quest 98197
    [947]="Look for 5 Scaber Stalks and 1 Death Cap in the cave behind Cliffspring Falls. Bring both to Barithras Moonshade in Auberdine.", -- native Forever 71139, exact quest 947
    [580]="Recover 12 bottles of Pupellyverbos Port along the Hinterlands shore beneath the Overlook Cliffs. Return them to Whiskey Slim in Booty Bay.", -- native 71139 #380447
    [3761]="Collect 20 Un'Goro Soil samples from soil piles or wildlife in the crater. Bring them to Ghede on Thunder Bluff's Elder Rise.", -- native 71139 quest 3761
    [3764]="Collect 20 Un'Goro Soil samples in the crater. Bring them to Jenal at the Cenarion Enclave in Darnassus.", -- native 71139 quest 3764
    [4141]="Collect 15 Bloodpetal Sprouts in Un'Goro Crater and bring them to Muigin at Marshal's Refuge.", -- native 71139 quest 4141
    [4145]="Defeat 5 Bloodpetal Lashers, 5 Bloodpetal Threshers, 5 Bloodpetal Flayers and 5 Bloodpetal Trappers. Return to Larion at Marshal's Refuge.", -- native 71139 quest 4145
    [4147]="Visit Marvon Rivetseeker's workshop in Ratchet to ask for help with Larion's Bloodpetal problem.", -- native 71139 quest 4147
    [617]="Gather 10 Bundles of Akiris Reed from naga along the beach north of Booty Bay. Return to Privateer Bloads in Booty Bay.", -- native 71139 quest 617
    [623]="Deliver the shipment of Akiris Reed to Privateer Groy in Theramore, Dustwallow Marsh.", -- native 71139 quest 623
    [97328]="Search the Ruins of Zul'Kunda for 8 Stolen Shipments. Return the recovered cargo to Booty Bay.", -- native Forever 71139 quest 97328
    [97329]="Recover a Primitive Key from the trolls in the Ruins of Zul'Kunda, then bring it to Zimmix Sputterspark.", -- native Forever 71139 quest 97329
    [97331]="Escort Zimmix Sputterspark out of the Ruins of Zul'Kunda. Report the rescue to Wharfmaster Lozgil in Booty Bay.", -- native Forever 71139 quest 97331
    [97332]="Bring the Twice Reordered Package to Wharfmaster Whizzbuzz at Powderfuse Port in the Riverglades.", -- native Forever 71139 quest 97332
    [3341]="Defeat Amnennar the Coldbringer in Razorfen Downs, loot his skull, and bring it to Andrew Brownell.", -- native 71139 quest/objective 382762
    [3523]="Speak to Belnistrasz again and give him back his Oathstone. This opens the follow-up escort, Extinguishing the Idol.", -- native 71139 quest/objective 382583
    [3525]="Escort Belnistrasz to the Quilboar idol near the entrance. Defend him until he finishes the ritual to shut it down.", -- native 71139 quest/objective None
    [3636]="Defeat Amnennar the Coldbringer in Razorfen Downs, then report to Archbishop Benedictus. This is a defeat objective, not the skull collection.", -- native 71139 quest/objective 382445
    [6626]="Defeat 8 Razorfen Battleguard, 8 Razorfen Thornweavers and 8 Death's Head Cultists. Return to Myriam Moonsinger near the entrance.", -- native 71139 quest/objective (382347, 382348, 382349)
    [96773]="Find the Coldbringer's Eye in Razorfen Downs. Retrieve the scrying orb Amnennar uses for the Kirin Tor, not his skull.", -- native 71139 quest/objective 475419
    [97196]="Go to Amnennar the Coldbringer's lair in Razorfen Downs to retrieve the Coldbringer's Eye scrying orb, not his skull.", -- native 71139 quest/objective 475472
    [971]="Search Blackfathom Deeps for the Lorgalis Manuscript. When you find it, take it to Gerrig Bonegrip in the Forlorn Cavern in Ironforge.", -- native 71139 quest/objective 380712
    [1199]="Collect 10 Twilight Pendants from Twilight's Hammer cultists in Blackfathom Deeps. Take them to Argent Guard Manados in Darnassus.", -- native 71139 quest/objective 381279
    [1200]="Defeat Twilight Lord Kelris in Blackfathom Deeps and loot his head. Take it to Dawnwatcher Selgorm in Darnassus.", -- native 71139 quest/objective 380963
    [6561]="Defeat Twilight Lord Kelris in Blackfathom Deeps and loot his head. Take it to Bashana Runetotem in Thunder Bluff.", -- native 71139 quest/objective 383222
    [6563]="Gather 20 Sapphires of Aku'Mai from sapphire clusters along the entrance tunnels. Return to Je'neu Sancrea at Zoram'gar Outpost.", -- native 71139 quest/objective 382201
    [6564]="The Damp Note starts this quest. Deliver the note to Je'neu Sancrea in Ashenvale before going back for Lorgus Jett in the follow-up.", -- native 71139 quest/objective 382489
    [6565]="Enter Blackfathom Deeps, defeat Lorgus Jett, then report to Je'neu Sancrea at Zoram'gar Outpost.", -- native 71139 quest/objective 382180
    [6921]="Search the water by the Moonshrine Ruins for the Fathom Stone. Take the Fathom Core inside it to Je'neu Sancrea at Zoram'gar Outpost.", -- native 71139 quest/objective 383873

    [819]="Take Chen's Empty Keg to Brewmaster Drohn in Ratchet. This is the discovered keg, not either brewing-ingredient quest.", -- native 71139 item #4926 and dialog
    [822]="Gather 5 Lightning Glands from stormhides, 1 saliva gland from a greater thunderhawk, and 1 Kodo Liver. Deliver them to Brewmaster Drohn in Ratchet.", -- native 71139 item #4898/#4897/#4896
    [867]="Gather 8 Witchwing Talons from Witchwing Harpies and Witchwing Roguefeathers in the northwestern Barrens. Return to Darsok Swiftdagger at the Crossroads.", -- native 71139 item #5064
    [875]="Gather 6 Harpy Lieutenant Rings from Witchwing Slayers in the Dry Hills. Return to Darsok Swiftdagger at the Crossroads.", -- native 71139 item #5065
    [871]="Look for thorn-covered Razormane dens northeast of the Crossroads, toward Durotar. Defeat 8 Water Seekers, 8 Thornweavers, and 3 Hunters, then report to Thork.", -- native 71139 mobs #3267/#3268/#3265
    [872]="Find Kreenig Snarlsnout northeast of the Crossroads, just south of the road from Durotar. Take his tusk and defeat 8 Razormane Geomancers and 8 Razormane Defenders. Return to Thork.", -- native 71139 item #5063 and mobs #3269/#3266

    [1448]="Look for the Temple of Atal'Hakkar in the Swamp of Sorrows. Return to Brohann Caskbelly in Stormwind after discovering it.", -- native 71139 #385492, discovery before dungeon work
    [1445]="Collect 20 Fetishes of Hakkar inside the Temple of Atal'Hakkar and bring them back to Fel'Zerul in Stonard.", -- native 71139 #381339, not the Alliance discovery
    [3527]="In Zul'Farrak, take the First Mosh'aru Tablet from Theka the Martyr and the Second from Hydromancer Velratha near Gahz'rilla's pool. Return both to Yeh'kinya in Tanaris.", -- native 71139 #382458-382459
    [3373]="Place the Essence of Eranikus into the Essence Font in Eranikus's lair in the Sunken Temple.", -- native 71139 #382381 and #10454, no floor or route

    [527]="Go west to the northern farms of Hillsbrad Fields. Defeat 6 Hillsbrad Farmhands, 6 Hillsbrad Farmers, Farmer Ray and Farmer Getz. Report to Darthalia in Tarren Mill.", -- native 71139 #381335-381338
    [528]="Search the southern orchards of Hillsbrad Fields for 15 Hillsbrad Peasants, then report to Darthalia in Tarren Mill.", -- native 71139 #380543
    [529]="Defeat Blacksmith Verringtan and 4 Hillsbrad Apprentice Blacksmiths. Recover the Shipment of Iron from the stockpile and bring it to Darthalia.", -- native 71139 #380626-380628
    [532]="Defeat Magistrate Burnside and 5 Hillsbrad Councilmen. Destroy the Hillsbrad Proclamation, take the Hillsbrad Town Registry, then return to Darthalia.", -- native 71139 #380561-380564
    [539]="Go to Azureload Mine, due south of Hillsbrad. Defeat Foreman Bonds and 10 Hillsbrad Miners, then report to Darthalia.", -- native 71139 #380310-380311
    [541]="Go to Dun Garok in southeastern Hillsbrad along Thoradin's Wall. Defeat 10 Mountaineers, 8 Riflemen, 4 Priests and Captain Ironhill, then report to Darthalia.", -- native 71139 #380465-380468
    [550]="Deliver Darthalia's Sealed Commendation to Varimathras in the Undercity.", -- native 71139 #381190
    [553]="Charge the rod at the Flame of Azel and Flame of Veraz inside Foothill Caverns, then at the Flame of Uzel in a cave farther north above the caverns. Use the charged rod at Helcular's grave in Southshore.", -- native 71139 #380545-380548

    [821]="Collect 5 Savannah Lion Tusks from savannah lions, 5 Plainstrider Kidneys from plainstriders and 1 Thunder Lizard Horn from thunder lizards in the Barrens. Return to Brewmaster Drohn in Ratchet.", -- native 71139 #381056-381058
    [834]="Follow the main canyon south to Razorwind Canyon. Recover 5 Sacks of Supplies from the Dustwind harpies' stolen shipment, and return to Rezlak near Orgrimmar.", -- native 71139 #380769
    [7830]="Hunt Razorbeak Skylords in the Hinterlands for one Skylord Plume. Return it to Huntsman Markhor in Revantusk Village.", -- native Forever 71139 quest 7830
    [94678]="Head into the hills north of Southern Watch. Defeat 8 Redridge Mystics, 8 Redridge Trappers, and 6 Redridge Brutes, then return to Cedric Dalton at Southern Watch.", -- native Forever 71139 quest 94678
    [7841]="Head to Quel'Danil Lodge in the northwestern Hinterlands. Defeat 15 each of the Highvale Outrunners, Scouts, Marksmen, and Rangers. Return to Otho Moji'ko in Revantusk Village.", -- native Forever 71139 quest 7841
    [7839]="Search for Slagtree's Lost Tools around Agol'watha and Shaol'watha in the northeastern Hinterlands. Check Skulk Rock as well. Return the tools to Smith Slagtree in Revantusk Village.", -- native Forever 71139 quest 7839
    [806]="Find and defeat Fizzle Darkstorm in Thunder Ridge northwest of Razor Hill. Take his claw to Orgnil Soulscar in Razor Hill.", -- native Forever 71139 quest 806
    [835]="Go through the eastern side of Razorwind Canyon into Drygulch Ravine. Defeat 12 Dustwind Savages and 8 Dustwind Storm Witches, then return to Rezlak nearby.", -- native Forever 71139 quest 835
    [837]="Look for brambles around the Razormane camps west of Razor Hill. Defeat 4 each of the Quilboars, Scouts, Dustrunners, and Battleguards, then return to Gar'Thok in Razor Hill.", -- native Forever 71139 quest 837
    [97282]="Go to the gorge west of Rezlak and collect 5 Charged Thunder Lizard Organs from the thunder lizards. Return to Rezlak near Drygulch Ravine.", -- native Forever 71139 quest 97282
    [95494]="Collect 6 Savannah Lion Hides from Savannah Matriarchs and Savannah Patriarchs in the Barrens.", -- native 71139 #470742
    [95507]="Check Sprung Traps around the valley in the Barrens for 8 Trapped Game.", -- native 71139 #470747
    [94615]="Search by the stables at Wheeler's Grange for the Track left by the missing horses, then return to Benjy Wheeler.", -- native 71139 #469543 / object #625779

    [356]="Patrol east of the Bulwark toward Balnir Farmstead. Defeat 8 Bleeding Horrors and 8 Wandering Spirits, then report back to Deathguard Linnea.", -- native 71139, not the same-title elite quest
    [99156]="Look for the abomination Riptear near Venomweb Vale in eastern Tirisfal. Bring allies and return Riptear's Heart to Deathguard Linnea.", -- native 71139, distinct from the Balnir patrol
    [5481]="Look near Gordo and along the road for 3 Gloom Weed. Bring them to Junior Apothecary Holland in the Brill graveyard.", -- native 71139
    [97558]="Collect 8 Duskbat Wing Membranes, 6 Darkhound Hides, and 3 Vile Fin Murloc Skins. Bring all three to Shelene Rhobart.", -- native 71139
    [96897]="Defeat 8 Dark Neophytes and 8 Dark Enforcers in Tirisfal Glades.", -- native 71139

    [12]="Kill 15 Defias Trappers and 15 Defias Smugglers in Westfall. Scouts report Trappers near Jangolode Mine, Molsen Farm, and Furlbrow's Pumpkin Farm. Return to Gryan Stoutmantle at Sentinel Hill.", -- native 71139, exact quest objective and description
    [380]="Head for the gold mine northwest of Executor Arren. Defeat 10 Young Night Web Spiders and 8 Night Web Spiders.", -- native 71139, exact quest objective and description; no mine floor or point

    [203]="Go to Kurzen's camp east of the Rebel Camp and defeat 15 Kurzen Jungle Fighters. Return to Sergeant Yohwa.", -- 71139 objective and description
    [204]="At the Kurzen Compound, collect 7 Jungle Remedies from the Medicine Men and look in camp supply boxes for 1 Venom Fern Extract. Bring both to Sergeant Yohwa.", -- 71139 objective and description

    [95378]="Look for Tyaeha Darkoath by the tree in the House of Diseases, Dazka Shadowsleep among the potions in the Alchemist ward, and Frezzlie Popwhiz by the slime pits on the northern ridge. Collect their bones.", -- 71139, exact quest text and item-to-creature bindings
    [93341]="Find the enchanted pedestal inside the small shrine at the Forlorn Gardens near Shen'dralas, then return to Mithera at the nearby temple.", -- native 71139 #466465 / #40275
    [82084]="Gather 1 Pristine Owlbeast Quill from Hinterlands owlbeasts, 5 Zukk'ash Resin for ink, and 8 Farraki Papyrus.", -- native 71139 #449288-449290
    [98815]="Collect 4 Thicket Raptor Hides in the Highlands, then bring them to James Halloran in Menethil Harbor.", -- native 71139 #478750
    [80411]="Enter Zul'Farrak alone and recover the Talisman of Kazdor. Bring it to Fahrad at Ravenholdt Manor.", -- 71139 objective #447907
    [77]="Recover 10 bottles of Hinterlands Honey Ripple from crates around Skulk Rock's abandoned Horde base, then return to Gilveradin Sunchaser.", -- native 71139 #380096
    [471]="Collect 6 Giant Crocolisk Skins along the Wetlands coast north of the murloc hovels, then bring them to James Halloran in Menethil Harbor.", -- native 71139 #380205
    [484]="Collect 6 Young Crocolisk Skins in the waters just outside Menethil Harbor, then return to James Halloran.", -- native 71139 #380162
    [99129]=[[Speak with Remy "Two Times" about Jason's murloc problems.]],
    [4903]="In Blackrock Spire, defeat Highlord Omokk, War Master Voone, and Overlord Wyrmthalak, and recover the Important Blackrock Documents.", -- native 71139 objectives #383256-383259
    [4974]="Pass through the Halls of Ascension in Blackrock Spire, defeat Warchief Rend Blackhand, and collect his head.", -- native 71139 #382162
    [3447]="Start at the main altar and use its lights as clues to the six serpent statues in Sunken Temple. This is the follow-up puzzle, not another delivery of Marvon's token.", -- native 71139 quest instructions
    [3446]="Bring Marvon's token to the Altar of Hakkar at the bottom of the circular room beneath the six serpent-statue balconies in Sunken Temple.", -- #10466; native 71139 quest instructions
    [278]="In Loch Modan, collect Lurker Venom from the local spiders and a Crocolisk Tear from crocolisks in the Loch. Look for a Mo'grosh Crystal from the ogres to the northeast, then return to Chief Engineer Hinderweir.",
    [515]="Bring the Mudsnout Mixture and a Lesser Troll's Blood Elixir. Gather 5 Daggerspine Scales and 5 Torn Fin Eyes along the southern Hillsbrad coast, then return to Apothecary Lydon in Tarren Mill.",
    [552]="Recover Helcular's Rod from the yeti around his old ritual lair in the hills, then bring it to Novice Thaivand in Tarren Mill. The ritual steps are a separate follow-up.",
    [556]="Gather 10 Worn Stone Tokens from Dalaran citizens at the internment camp west of Hillsbrad. Return to Keeper Bel'varil in Tarren Mill.",
    [1961]="Bring 10 Linen Cloth and gather 6 Dalaran Mana Gems from the Dalaran mages of Silverpine. Take both to Josef Gregorian at the tailor shop in Undercity's Magic Quarter.",
    [3444]="Retrieve the Stone Circle from Marvon's Chest in his Ratchet workshop, then bring it back to Marvon Rivetseeker in Tanaris.",
    [4504]="Gather 12 samples of Super Sticky Tar from the beasts around the tar pits in northern Un'Goro Crater. Return to Tran'rek in Gadgetzan.",
    [605]="Collect 10 Singing Crystal Shards from Stranglethorn basilisks. Look along the shore south of Zul'Kunda for easier targets, then bring the shards to Crank Fizzlebub.",
    [613]="Look for Maury's Key on the ogres at the Mosh'Ogg Mound, then bring it to Sea Wolf Mackinley in Booty Bay.",
    [4496]="Collect 1 Gorishi Scent Gland from the hive in Un'Goro Crater and 5 Un'Goro Soil samples. Return both to Alchemist Pestlezugg in Gadgetzan.",
    [7733]="Collect 10 Rage Scar Yeti Hides in Rage Scar Hold in northern Feralas. Bring them to Pratt McGrubben at Feathermoon Stronghold.",
    [7734]="Collect 10 Rage Scar Yeti Hides in Rage Scar Hold in northern Feralas. Bring them to Jangdor Swiftstrider at Camp Mojache.",
    [7738]="Bring the Perfect Yeti Hide to Jangdor Swiftstrider at Camp Mojache. If you lost it, Elder Rage Scars and Ferocious Rage Scars in Feralas can drop it.", -- item #18972; source NPCs #5297/#5299
    [2973]="Collect 10 Iridescent Sprite Darter Wings west of Camp Mojache. Bring them to Krueg Skullsplitter at Camp Mojache.",
    [1712]="Bring 8 Liferoot, 30 Bloodscalp Tusks, and 1 Essence of the Exile to Bath'rah the Windwatcher in Alterac. Check Bath'rah's Parchment for the materials.",
    [1713]="Speak to Bath'rah to begin the ritual, defeat Cyclonian when summoned, and bring Bath'rah the Whirlwind Heart.",
    [4783]="Collect 10 Vials of Hatefury Blood from Hatefury satyrs in northeastern Desolace and 1 Lesser Infernal Stone from lesser infernals in Mannoroc Coven. Bring both to Menara Voidrender in the Barrens.",
    [1525]="Collect Fire Tar from Razormane spellcasters in the eastern Barrens and a Reagent Pouch from a Burning Blade cultist in the cave northeast of Razor Hill. Bring both to Telf Joolam in Durotar.",
    [500]="Collect 9 Dirty Knucklebones from Crushridge ogres in the Alterac Mountains and bring them to Marshal Redpath in Southshore.",
    [540]="Collect 5 Recovered Tomes from Crushridge ogres in the Ruins of Alterac and look for the Worn Leather Book containing The Arm of Gri'lek there. Return both to Loremaster Dibbs in Southshore.",
    [1458]="Collect 10 Hatefury Claws and 10 Hatefury Horns from Hatefury satyrs in Desolace for Kreldig Ungor.",
    [1148]="Collect 1 Silithid Heart, 5 Silithid Talons, and 3 Intact Silithid Carapaces. Deliver them to Korran at the Crossroads.",
    [8924]="Use the Ectoplasmic Distiller near undead to collect 12 Stable Ectoplasms in the Eastern Plaguelands, 12 Frozen in Winterspring, and 12 Scorched in Silithus.",
    [6134]="Place a Ghost Magnet between the Dead Goliaths in the Valley of Bones, then defeat the Centaur Spectres to collect 8 Ghost-o-plasms.",
    [93604]="Collect 1 Virulent Blood of Agamaggan in the elite area outside Razorfen Downs. Return it to Kog'thug the Brave at Bristleback Retreat in Shen'dralas.", -- #260237
    [95198]="Use the provided SI:7 Disguise Kit, then eavesdrop on Jaina and her inner circle in the Theramore Mage Tower.", -- #470485 / #269000
    [93606]="Gather flowers at the Forlorn Gardens near Shen'dralas to make a Benevolent Bouquet. Bring it and the Virulent Blood of Agamaggan to Quolga.", -- #260244 and #260237
    [94466]="Collect Fire Tar from Tunnel Rat Geomancers and a Reagent Pouch from a Stonesplinter Seer in Loch Modan.",
    [3528]="Obtain the Filled Egg of Hakkar in Sunken Temple. Use the Egg of Hakkar in the Sanctum of the Fallen God. Defeat the bloodrinkers and extinguish the eternal flames with Hakkari blood, then defeat the Avatar of Hakkar and capture its essence in the egg.", -- #10662; native 71139 quest instructions
    [1446]="Obtain the Head of Jammal'an in Sunken Temple.", -- #6212
    [4143]="Collect 5 samples of Atal'ai Haze in Sunken Temple.", -- #11318
    [4146]="Collect 5 samples of Atal'ai Haze in Sunken Temple and keep the Unloaded Zapper for Larion.", -- #11318 and #11319
    [8232]="Obtain the Tooth of Morphaz from Morphaz in Sunken Temple.", -- #20019
    [8236]="Obtain the Azure Key from Morphaz in Sunken Temple.", -- #20022
    [8253]="Recover the Arcane Shard from Morphaz in Sunken Temple.", -- #20085
    [8257]="Obtain the Blood of Morphaz from Morphaz in Sunken Temple.", -- #20025
    [8413]="Collect 2 Amber, 2 Blue, and 2 Green Voodoo Feathers in Sunken Temple.", -- #20606, #20607, #20608
    [8418]="Collect 2 Amber, 2 Blue, and 2 Green Voodoo Feathers in Sunken Temple.", -- #20606, #20607, #20608
    [8422]="Collect 2 Amber, 2 Blue, and 2 Green Voodoo Feathers in Sunken Temple.", -- #20606, #20607, #20608
    [8425]="Collect 2 Amber, 2 Blue, and 2 Green Voodoo Feathers in Sunken Temple.", -- #20606, #20607, #20608
    [9053]="Unlock the secrets of the altar at the bottom of Sunken Temple, then recover a Putrid Vine from the guardian.", -- #22444
}

-- Authored native recipient labels only; these cannot create Map or Track targets.
local exactColdHandoffs={
    [4841]={1441,"Cliffwatcher Longhorn at Freewind Post","Horde"}, -- native quest 4841 and NPC #10537
    [6628]={1458,"Parqual Fintallas in Undercity","Horde"}, -- native quiz and repeated conversation
    [1394]={1441,"Dorn Plainstalker in Thousand Needles","Horde"}, -- verified native recipient #2986
    [1159]={1458,"Parqual Fintallas in Undercity","Horde"}, -- verified native recipient #4488
    [6627]={1442,"Braug Dimspirit in Stonetalon Mountains","Horde"}, -- the same NPC handles the native quiz and hand-in
    [1154]={1442,"Braug Dimspirit near Talondeep Path in Stonetalon Mountains"}, -- verified hand-in NPC #4489
    [1151]={1441,"Dorn Plainstalker"}, -- verified shared hand-in NPC #2986
    [1150]={1441,"Dorn Plainstalker","Horde"}, -- matching quest giver and turn-in NPC #2986
    [4821]={1441,"Hagar Lightninghoof at Freewind Post","Horde"}, -- matching native giver and turn-in NPC #10539
    [5064]={1441,"Cliffwatcher Longhorn at Freewind Post","Horde"}, -- matching native giver and turn-in NPC #10537
    [92609]={2482,"Zet'gan in Mount Hyjal","Horde"}, -- native feather objective and matching hand-in record
    [92457]={1421,"the Image of Archmage Modera outside Dalaran","Alliance"},
    [92489]={1453,"High Sorcerer Andromath in Stormwind City","Alliance"},
    [96986]={1424,"Melisara in Tarren Mill","Horde"},
    [92456]={1453,"Shylamiir in Stormwind City","Alliance"},
    [92458]={1421,"the Image of Archmage Modera outside Dalaran","Alliance"},
    [96984]={1424,"Magus Wordeen Voidglare in Tarren Mill","Horde"},
    [96988]={1458,"Doctor Martin Felben in the Undercity","Horde"},
    [96812]={1416,"Orphan Matron Aria in Dalaran","Alliance"},
    [2821]={1444,"Pratt McGrubben at Feathermoon Stronghold","Alliance"},
    [2822]={1444,"Jangdor Swiftstrider in Camp Mojache","Horde"},
    [7733]={1444,"Pratt McGrubben at Feathermoon Stronghold","Alliance"},
    [7734]={1444,"Jangdor Swiftstrider in Camp Mojache","Horde"},
    [2768]={1446,"Chief Engineer Bilgewhizzle in Gadgetzan"}, -- native quest #2768, NPC #7407
    [2770]={1441,"Wizzle Brassbolts at the Shimmering Flats"}, -- native quest #2770, NPC #4453
    [2846]={1445,"Tabetha in Dustwallow Marsh"}, -- native quest #2846, NPC #6546
    [2865]={1446,"Tran'rek in Gadgetzan"}, -- native quest #2865, NPC #7876
    [3042]={1446,"Trenton Lighthammer in Gadgetzan"}, -- native quest #3042, NPC #7804
    [1109]={1458,"Master Apothecary Faranell in the Undercity","Horde"},
    [1113]={1458,"Master Apothecary Faranell in the Undercity","Horde"},
    [1951]={1445,"Tabetha in Dustwallow Marsh"},
    [1051]={1424,"Monika Sengutz in Tarren Mill","Horde"}, -- native recipient #3982
    [1048]={1458,"Varimathras in the Undercity","Horde"},
    [1053]={1424,"Raleigh the Devout in Southshore","Alliance"},
    [1049]={1456,"Sage Truthseeker in Thunder Bluff","Horde"},
    [1050]={1455,"Librarian Mae Paledust in Ironforge","Alliance"},
    [1160]={1458,"Parqual Fintallas in the Undercity","Horde"},
    [96800]={1416,"Magus Olvek in Dalaran","Alliance"},
    [96797]={1419,"Lieutenant Connar at Nethergarde Keep","Alliance"},
    [96798]={1419,"Sergeant Danneth inside Serpent's Coil","Alliance"},
    [96799]={1419,"Sergeant Danneth at Nethergarde Keep","Alliance"},
    [96811]={1419,"Lieutenant Connar at Nethergarde Keep","Alliance"},
    [1106]={1418,"Martek the Exiled in the Badlands"},
    [1107]={1441,"Wizzle Brassbolts in the Shimmering Flats"},
    [1108]={1418,"Martek the Exiled in the Badlands"},
    [1137]={1441,"Fizzle Brassbolts in the Shimmering Flats"},
    [2203]={1418,"Jarkal Mossmeld in Kargath","Horde"},
    [2501]={1432,"Ghak Healtouch in Thelsamar","Alliance"},
    [2902]={1444,"Woodpaw Battle Map south of Camp Mojache","Horde"},
    [2903]={1444,"Hadoken Swiftstrider in Camp Mojache","Horde"},
    [4281]={1444,"Falfindel Waywarder in Thalanaar","Alliance"},
    [2976]={1454,"Belgrom Rockmaul in Orgrimmar","Horde"},
    [7732]={1454,"Zilzibin Drumlore in Orgrimmar","Horde"},
    [4542]={1441,"Cliffwatcher Longhorn in Freewind Post","Horde"},
    [4767]={1441,"Elu in Freewind Post","Horde"},
    [98069]={1441,"Jandia in Freewind Post","Horde"},
    [98070]={1441,"Jandia in Freewind Post","Horde"},
    [5088]={1441,"Motega Firemane in Whitereach Post","Horde"},
    [93615]={2482,"Shalla'kal in Mount Hyjal"},
    [93831]={2482,"Osi Mistpaw in Mount Hyjal"},
    [93832]={2482,"Elder Mistpaw in Mount Hyjal"},
    [93833]={2482,"Elder Pinespeaker in Mount Hyjal"},
    [93407]={2482,"Tiala Whitemane in Mount Hyjal"},
    [93759]={2482,"Ketharas in Mount Hyjal"},
    [96321]={2482,"Curious Crow in Mount Hyjal"},
    [99670]={2482,"Jereman in Mount Hyjal"},
    [96959]={2482,"Yashiro in Mount Hyjal"},
    [96983]={2482,"Yashiro in Mount Hyjal"},
    [97009]={2482,"Maerion Thaelemaches in Mount Hyjal"},
    [95793]={2482,"Witherbeard in Mount Hyjal"},
    [93197]={1452,"Innkeeper Vizzie in Everlook"},
    [93269]={2482,"Sebelia in Mount Hyjal"},
    [92009]={2482,"Kaylaena Springwhisper in Mount Hyjal"},
    [96796]={2482,"Kaylaena Springwhisper in Mount Hyjal"},
    [92171]={2482,"Skylord Omnuron in Mount Hyjal"},
    [91952]={2482,"Ketharas in Mount Hyjal"},
    [91754]={2482,"Hyacinth in Mount Hyjal"},
    [91755]={2482,"Hyacinth in Mount Hyjal"},
    [95569]={2482,"Ketharas in Mount Hyjal"},
    [92335]={2482,"Ketharas in Mount Hyjal"},
    [92500]={2482,"Ketharas in Mount Hyjal"},
    [92014]={2482,'Johun "Punchy" Dillas in Hyjal',"Alliance"},
    [96992]={2482,'Johun "Punchy" Dillas in Hyjal',"Alliance"},
    [92593]={2482,'Johun "Punchy" Dillas in Hyjal',"Alliance"},
    [96676]={2482,'Johun "Punchy" Dillas at his Hyjal base camp',"Alliance"},
    [96529]={1453,"Master Mathias Shaw in Stormwind","Alliance"},
    [95248]={2482,"Thisalee Crow at the Summit of Eternity","Horde"},
    [96025]={2482,"Thisalee Crow at the summit in Hyjal"},
    [1679]={1455,"Muren Stormpike in Ironforge","Alliance",1},
    [1680]={1455,"Tormus Deepforge in Ironforge","Alliance",1},
    [1684]={1457,"Elanaria in Darnassus","Alliance",1},
    [1698]={1433,"Yorus Barleybrew in Lakeshire","Alliance",1},
    [1718]={1413,"Klannoc Macleod on Fray Island",nil,1},
    [1638]={1453,"Harry Burlguard in Stormwind","Alliance",1},
    [1639]={1453,"Bartleby in Stormwind","Alliance",1},
    [1640]={1453,"Bartleby in Stormwind","Alliance",1},
    [1665]={1453,"Harry Burlguard in Stormwind","Alliance",1},
    [1505]={1413,"Uzzek at Far Watch Post","Horde",1},
    [1498]={1413,"Uzzek at Far Watch Post","Horde",1},
    [1502]={1413,"Thun'grim Firegaze in the Barrens","Horde",1},
    [1642]={1453,"Duthorian Rall in Stormwind","Alliance",2,1},
    [1643]={1453,"Stephanie Turner in Stormwind","Alliance",2,1},
    [1644]={1453,"Stephanie Turner in Stormwind","Alliance",2,1},
    [1646]={1455,"Tiza Battleforge in Ironforge","Alliance",2,3},
    [1647]={1455,"John Turner in Ironforge","Alliance",2,3},
    [1648]={1455,"John Turner in Ironforge","Alliance",2,3},
    [1778]={1455,"Tiza Battleforge in Ironforge","Alliance",2,3},
    [1779]={1455,"Muiredon Battleforge in Ironforge","Alliance",2,3},
    [1780]={1453,"Duthorian Rall in Stormwind","Alliance",2,1},
    [1781]={1453,"Gazin Tenorm in Stormwind","Alliance",2,1},
    [1785]={1455,"Tiza Battleforge in Ironforge","Alliance",2,3},
    [1788]={1453,"Duthorian Rall in Stormwind","Alliance",2,1},
    [1758]={1455,"Krom Stoutarm in Ironforge","Alliance",9},
    [1801]={1458,"Jorah Annison in the Undercity","Horde",9},
    [1802]={1455,"Krom Stoutarm in Ironforge","Alliance",9},
    [1803]={1458,"Jorah Annison in the Undercity","Horde",9},
    [1806]={1455,"Jordan Stilwell in Ironforge","Alliance",2},
    [1649]={1453,"Duthorian Rall in Stormwind","Alliance",2},
    [1650]={1436,"Daphne Stilwell in Westfall","Alliance",2},
    [1651]={1436,"Daphne Stilwell in Westfall","Alliance",2},
    [1652]={1453,"Duthorian Rall in Stormwind","Alliance",2},
    [1653]={1455,"Jordan Stilwell in Ironforge","Alliance",2},
    [4122]={1428,"Grark Lorkrub in Burning Steppes","Horde"},
    [4121]={1418,"Lexlort in the Badlands","Horde"},
    [3382]={1447,"Captain Vanessa Beltis in Azshara"},
    [93125]={1443,"Nerlokh near the Valley of Bones"},
    [93572]={1419,"Kum'isha the Collector in the Blasted Lands"},
    [5321]={1440,"Liladris Moonriver at Maestra's Post","Alliance"},
    [93585]={1435,"Magtoor at the Harborage","Alliance"},
    [94556]={2548,"Clugfist at Bolder'ok","Horde"},
    [665]={1417,"Doctor Draxlegauge at Faldir's Cove"},
    [667]={1417,"Shakes O'Breen at Faldir's Cove"},
    [1440]={1443,"Vahlarriel Demonslayer in Desolace","Alliance"},
    [6482]={1440,"Yama Snowhoof at Splintertree Post","Horde"},
    [6544]={1440,"Ertog Ragetusk at Splintertree Post","Horde"},
    [2904]={1434,"Scooty in Booty Bay"},
    [4901]={1438,"Erelas Ambersky in Rut'theran Village"},
    [5203]={1448,"Jessir Moonbow near the Ashenvale border in Felwood"},
    [6523]={1442,"Makaba Flathoof in southeastern Stonetalon Mountains","Horde"},
    [6641]={1440,"the Warsong Runner at Zoram'gar Outpost","Horde"},
    [660]={1424,"Quae in Hillsbrad Foothills"},
    [898]={1413,"Captain Brightsun in Ratchet","Horde"},
    [4261]={1440,"Kayneth Stillwind in Forest Song"},
    [4904]={1441,"Thalia Amberhide at Freewind Post"},
    [6132]={1443,"Hornizz Brimbuzzle at the Kodo Graveyard"},
    [863]={1413,"Sputtervalve in Ratchet"},
    [4245]={1449,"Karna Remtravel in Un'Goro Crater"},
    [4770]={1441,"Motega Firemane at Whitereach Post","Horde"},
    [155]={1436,"Gryan Stoutmantle in Westfall","Alliance"},
    [219]={1433,"Marshal Marris in Redridge Mountains","Alliance"},
    [435]={1421,"Deathstalker Rane Yorick in Silverpine Forest","Horde"},
    [938]={1438,"Sentinel Arynia Cloudsbreak at the moonwell near the Oracle Tree","Alliance"},
    [994]={1439,"Terenthis in Auberdine","Alliance"},
    [995]={1439,"Terenthis in Auberdine","Alliance"},
    [5713]={1440,"Sentinel Onaeya at Maestra's Post in Ashenvale","Alliance"},
    [5821]={1443,"Smeed Scrabblescrew at Scrabblescrew's Camp"},
    [5943]={1443,"Smeed Scrabblescrew at Scrabblescrew's Camp"},
    [1222]={1445,"Morgan Stern in Theramore","Alliance"},
    [1270]={1413,"Mebok Mizzyrix in Ratchet","Horde"},
    [1393]={1435,"Galen's strongbox at his camp north of Stonard"},
    [2742]={1425,"Rin'ji's hidden tablet at Overlook Cliffs"},
    [2782]={1458,"Oran Snakewrithe in the Magic Quarter of the Undercity","Horde"},
    [648]={1434,"Oglethorpe Obnoticus in Booty Bay"},
    [836]={1434,"Oglethorpe Obnoticus in Booty Bay"},
    [2767]={1434,"Oglethorpe Obnoticus in Booty Bay"},
    [2932]={1434,"Nimboya in Stranglethorn","Horde"},
    [2937]={1424,"Apothecary Lydon in Tarren Mill","Horde"},
    [2995]={1458,"Oran Snakewrithe in the Undercity","Horde"},
    [7840]={1425,"Lard in Revantusk Village","Horde"},
    [8318]={1451,"Bor Wildmane at Cenarion Hold"}, -- exact Forever 71139 quest text
    [1661]={1453,"Duthorian Rall in Stormwind","Alliance",2},
    [94971]={1420,"Danitha Morr at Bandarion Keep","Horde",2,5},
    [94436]={1420,"Deathguard Billmuth at Bandarion Keep","Horde",2},
    [94440]={1420,"Deathguard Billmuth at Bandarion Keep","Horde",2},
    [6121]={1450,"Dendrite Starblaze in Nighthaven","Alliance",11},
    [6126]={1450,"Dendrite Starblaze in Nighthaven","Horde",11},
    [6127]={1413,"Tonga Runetotem at the Crossroads","Horde",11},
    [1796]={1413,"Menara Voidrender in Ratchet",nil,9},
    [4781]={1434,"Xizk Goodstitch in Booty Bay",nil,9},
    [4783]={1413,"Menara Voidrender in Ratchet",nil,9},
    [4786]={1413,"Menara Voidrender in Ratchet",nil,9},
    [4737]={1413,"Menara Voidrender in Ratchet",nil,9},
    [4739]={1413,"Menara Voidrender in Ratchet",nil,9},
    [4965]={1413,"Menara Voidrender in Ratchet",nil,9},
    [4967]={1413,"Menara Voidrender in Ratchet",nil,9},
    [4961]={1445,"Tabetha in Dustwallow Marsh",nil,9}, -- native #6546
    [4487]={1413,"Strahad Farsan in Ratchet","Alliance",9}, -- native #6251
    [4488]={1413,"Strahad Farsan in Ratchet","Alliance",9},
    [4489]={1413,"Strahad Farsan in Ratchet","Horde",9},
    [4490]={1413,"Strahad Farsan in Ratchet",nil,9},
    [1799]={1445,"Tabetha in Dustwallow Marsh",nil,9}, -- native #6546
    [4962]={1413,"Menara Voidrender in the Barrens",nil,9}, -- native #6266
    [4963]={1413,"Menara Voidrender in the Barrens",nil,9},
    [4964]={1413,"Menara Voidrender in the Barrens",nil,9},
    [4975]={1413,"Menara Voidrender in the Barrens",nil,9},
    [4976]={1413,"Menara Voidrender in the Barrens",nil,9},
    [1738]={1453,"Gakin the Darkbinder in the Mage Quarter of Stormwind","Alliance",9}, -- native #6122
    [1739]={1453,"Gakin the Darkbinder in the Slaughtered Lamb","Alliance",9},
    [1784]={1455,"Muiredon Battleforge in Ironforge","Alliance",2,3}, -- native #6178
    [1787]={1453,"Gazin Tenorm in Stormwind","Alliance",2,1}, -- native #6173
    [1795]={1413,"Strahad Farsan in Ratchet",nil,9}, -- native NPC #6251
    [1804]={1413,"Strahad Farsan in Ratchet","Alliance",9},
    [1805]={1413,"Strahad Farsan in Ratchet","Horde",9},
    [5929]={1450,"Dendrite Starblaze in Nighthaven","Alliance"}, -- verified #11802
    [5930]={1450,"Dendrite Starblaze in Nighthaven","Horde"},
    [5931]={1457,"Mathrengyl Bearwalker in Darnassus","Alliance"}, -- #4217
    [5932]={1456,"Turak Runetotem in Thunder Bluff","Horde"}, -- #3033
    [1471]={1458,"Carendin Halgar in the Magic Quarter","Horde"}, -- native NPC #5675
    [1504]={1454,"Gan'rul Bloodeye in Orgrimmar","Horde"}, -- native NPC #5875
    [1689]={1453,"Gakin the Darkbinder in Stormwind","Alliance"}, -- native NPC #6122
    [91548]={1454,"Zevrost in Orgrimmar","Horde"}, -- native turn-in NPC #3326
    [79677]={1417,"Skonk in Arathi Highlands"}, -- neutral NPC #217300; text only
    [79678]={1417,"Skonk in Arathi Highlands"}, -- neutral NPC #217300; text only
    [96931]={2482,"Jereman in Mount Hyjal"}, -- native neutral recipient #267158; display only
    [98216]={1437,"Prospector Whelgar in the Wetlands","Alliance"}, -- NPC #1077
    [98310]={1437,"Prospector Whelgar in the Wetlands","Alliance"}, -- NPC #1077
    [2078]={1439,"Gelkak Gyromast in Darkshore","Alliance"}, -- NPC #6667
    [3912]={1446,"Gaeriyan in the rocky crevices north of Gadgetzan"}, -- NPC #9299
    [5211]={1423,"Carlin Redpath in Eastern Plaguelands"}, -- NPC #11063
    [974]={1449,"Krakle in Un'Goro Crater"}, -- NPC #10302
    [2681]={1435,"the Fallen Hero of the Horde in the Blasted Lands"}, -- NPC #7572
    [3520]={1446,"Yeh'kinya at Steamwheedle Port"}, -- NPC #8579
    [3527]={1446,"Yeh'kinya at Steamwheedle Port"}, -- NPC #8579; native two-tablet quest
    [5163]={1452,"Umi Rumplesnicker in Everlook"}, -- NPC #10305
    [5097]={1422,"Commander Ashlam Valorfist at Chillwind Camp","Alliance"}, -- NPC #10838
    [5098]={1420,"High Executor Derrington at the Bulwark","Horde"}, -- NPC #10837
    [96392]={1426,"Earthseer Farsen in Dun Morogh","Alliance"}, -- NPC #264936
    [96622]={2482,"Ortak Lomgok in Mount Hyjal","Horde"}, -- NPC #244512
    [7003]={1444,"Zorbin Fandazzle at the Forgotten Coast docks"}, -- NPC #14637; no new route points
    [7725]={1444,"Zorbin Fandazzle at the Forgotten Coast docks"},
    [7721]={1444,"Zorbin Fandazzle at the Forgotten Coast docks"},
    [7726]={1444,"Zorbin Fandazzle at the Forgotten Coast docks"},
    -- Native quest text; recipient name follows the NPC records, not the
    -- Dalaran quest's spelling. Captions do not target the Skycutter dock.
    [94946]={1416,"Denaaris Stargale in Dalaran City","Alliance"}, -- NPC 259084
    [95349]={1412,"Alaana Stormwalker in Mulgore","Horde"}, -- NPC 259119
    [92070]={1447,"Unele in Azshara"}, -- hand-in only; exact neutral NPC #249855
    -- Three distinct item-start legs share the Menethil Statuette name.
    -- Match the quest IDs, not the item name; never supply coordinates.
    [98189]={1437,"Captain Stoutfist at Menethil Keep","Alliance"}, -- item 279589, NPC 2104
    [98190]={1453,"Highlord Bolvar Fordragon at Stormwind Keep","Alliance"}, -- item 279595, NPC 1748
    [98191]={1453,"Lord Grayson Shadowbreaker at the Cathedral of Light","Alliance"}, -- item 279598, NPC 928
    [6501]={1452,"Haleh in Winterspring"}, -- verified #10929; caption only
    [6502]={1452,"Haleh in Winterspring","Alliance"}, -- NPC #10929, Onyxia reward
    [6602]={1443,"Rexxar in Desolace","Horde"}, -- NPC #10182, Onyxia reward
    [96265]={1452,"Thera Duskwhisper in Winterspring"}, -- native item #277154 handoff; no entrance claim
    [6032]={1448,"Meilosh in Timbermaw Hold"}, -- exact neutral turn-in #11557, caption only
    [96131]={2482,"Ketharas in Mount Hyjal"}, -- display only; no new path or floor claim
    [2039]={1432,"Bingles Blastenheimer in Loch Modan"}, -- native quest text; display only
    [94927]={2548,"Watcher Cornelius in Riverglades","Alliance"}, -- verified NPC #259352; no escort endpoint
    [2459]={1438,"Tallonkai Swiftroot in Dolanaar","Alliance"}, -- NPC #3567; text only
    [98203]={1425,"Qujo in the Hinterlands","Horde"}, -- NPC #270780; text only
    -- Display only: exact Forever assay recipient, no waypoint or eligibility change.
    [2581]={1419,"Bloodmage Drazial in the Blasted Lands"},
    [2582]={1419,"Bloodmage Drazial in the Blasted Lands"},
    [2583]={1419,"Bloodmage Drazial in the Blasted Lands"},
    [2584]={1419,"Bloodmage Drazial in the Blasted Lands"},
    [2585]={1419,"Bloodmage Drazial in the Blasted Lands"},
    [2586]={1419,"Bloodmage Drazial in the Blasted Lands"},
    [2601]={1419,"Bloodmage Lynnore in the Blasted Lands"},
    [2602]={1419,"Bloodmage Lynnore in the Blasted Lands"},
    [2603]={1419,"Bloodmage Lynnore in the Blasted Lands"},
    [2604]={1419,"Bloodmage Lynnore in the Blasted Lands"},
    [98815]={false,"James Halloran in Menethil Harbor"}, -- native quest text; no routable endpoint
    [80411]={false,"Fahrad at Ravenholdt Manor"}, -- native quest text, no map point or floor
    [77]={1425,"Gilveradin Sunchaser in the Hinterlands"},
    [471]={1437,"James Halloran in Menethil Harbor"},
    [484]={1437,"James Halloran in Menethil Harbor"},
    [4504]={1446,"Tran'rek in Gadgetzan"},
    [7738]={1444,"Jangdor Swiftstrider at Camp Mojache","Horde"}, -- #7854, text-only
}

-- Cross-checked Forever finisher references can fill a text-only gap.
-- Do not export the coordinates or alter the recommended quest/map.
local function referenceHandoffCaption(q,origin,destination)
    local refs=AT.ForeverATTQuestNPCReferences
    local rows=refs and refs[q.id]
    if type(rows)~="table" or not positive(origin) or safe(IsInInstance)==true
        or q.journeyDialogActor~=nil or positive(destination) then return end
    local faction=safe(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local m,npc,recipient
    local function consistent(entries,allow)
        for _,r in ipairs(entries or {}) do
            if r[6]==0 or r[6]==side then
                if r[4]~=1 or not positive(r[1]) or not positive(r[5]) or not validName(r[7])
                    or (npc and (m~=r[1] or npc~=r[5] or recipient~=r[7])) then return false end
                if not npc and allow then m,npc,recipient=r[1],r[5],r[7] end
            end
        end
        return true
    end
    if not consistent(rows,true) or not npc or outdoor(m)~=m
        or (positive(q.journeyTurnInMap) and q.journeyTurnInMap~=m)
        or not consistent(AT.ForeverVerifiedEndpointReferences and AT.ForeverVerifiedEndpointReferences[q.id])
        or not consistent(AT.ForeverSupplementalTurnInReferences and AT.ForeverSupplementalTurnInReferences[q.id])
        or not consistent(AT.ForeverQuestNPCReferences and AT.ForeverQuestNPCReferences[q.id]) then return end
    local area=field(mapInfo(m),"name")
    return "Turn in to "..recipient..(validName(area) and (" in "..area) or "").."."
end

-- Only exact scripted counter matches can produce these phase-specific
-- English instructions. Mixed quests keep their native item progress.
local scriptedJourneyActions={
    [92872]={
        faction="Alliance",
        ["Pouch of Tomb Dust thrown into the sea behind Stromgarde"]="Cast the Pouch of Tomb Dust into the sea from the cliffs behind Stromgarde Keep.",
    },
    [93045]={
        ["Dispel the Accursed Skull"]="Dispel the curse on the Accursed Skull at the ritual site by the pond east of Gelkis Village.",
    },
    [93196]={
        ["Khan Jehn resurrected"]="Perform the ritual to resurrect Khan Jehn in the tent beside the central lake in Magram Village.",
    },
    [92840]={
        repeatedID=465667,amount=6,
        ["Gather Data on Elemental Currents"]="Use the Index Esoteria on Windstone Formations at the Overlook Standing Stones. Readings: %d/%d.",
    },
    [92015]={
        faction="Alliance",repeatedID=463938,amount=6,
        ["Skunks repelled"]="Gently drive the skunks away from Johun's equipment. Do not attack them. Repelled: %d/%d.",
    },
    [89053]={
        faction="Alliance",
        ["See what Saria has to show you"]="Stay with Saria and watch what she shows you.",
    },
    [92643]={
        ["Find the secluded house in Shen'dar Highlands"]="Find the secluded house just northwest of Valanaar, inside the Shen'dar Highlands.",
    },
    [93404]={
        ["Woodwyrd extinguished"]="Use the Vial of Earth Song Water to extinguish Woodwyrd at the Forlorn Gardens.",
    },
    [97292]={
        faction="Horde",
        ["Hissing Serum administered"]="Inject the Hissing Serum into the mechanism above Othmar's body.",
    },
    [95198]={
        faction="Alliance",
        ["Relieve Jaina's guard and eavesdrop"]="Use the SI:7 Disguise Kit, then eavesdrop in Theramore's Mage Tower. Keep your distance from Jaina.",
    },
    [96302]={
        ["Warding Ritual performed"]="Light Marn's incense before Archimonde's remains and speak the incantation as the smoke rises.",
    },
    [96979]={
        ["Galvinquam's Drinking Gourd refilled"]="Fill Galvinquam Leafsyre's drinking gourd at the waterfall ahead.",
    },
    [92328]={
        ["Battery cables connected"]="Connect both battery terminals on Kaylaena's Glaive Thrower.",
        ["Left and right gears adjusted"]="Adjust the left and right gears on Kaylaena's Glaive Thrower.",
    },
    [96018]={
        ["Western pylon repaired"]="Once you've collected enough mana with the Mana Sieve, power the western pylon.",
        ["Eastern pylon repaired"]="Once you've collected enough mana with the Mana Sieve, power the eastern pylon.",
    },
    [98252]={
        faction="Horde",
        ["Eye of Kilrogg guided to the road"]="Guide Va'xug's Eye of Kilrogg back to the main Ashenvale road.",
    },
    [97222]={
        faction="Alliance",
        ["Gatehouse Shipment delivered"]="Take the Gatehouse Shipment upstairs in Trias' shop and leave it outside the door.",
    },
    [98059]={
        faction="Alliance",
        ["Sealed Company Request delivered to Hillsbrad council"]="Place the Sealed Company Request on the bookkeeping table in Hillsbrad's town hall.",
    },
    [98071]={
        faction="Alliance",
        ["Fallrook Varietal delivered to Dun Garok"]="Deliver the Fallrook Varietal to Dun Garok in southeast Hillsbrad Foothills.",
    },
}

-- A level-up can make an already-held quest grey, not unheld. Keep progress
-- visible without recommending it for XP or including it in ranking totals.
-- These exact native Forever 71139 credits need more than a plain kill
-- or collection caption to explain the action. This is display-only:
-- no guessed entity, target macro, floor, or waypoint.
local exactNonKillCounterActions={
    [2995]={
        [382531]={144071,1,"burn the highvale records","Burn the Highvale Records inside Quel'Danil Lodge in the Hinterlands.","Horde"},
        [382532]={144072,1,"burn the highvale notes","Burn the Highvale Notes inside Quel'Danil Lodge in the Hinterlands.","Horde"},
        [382533]={144073,1,"burn the highvale report","Burn the Highvale Report inside Quel'Danil Lodge in the Hinterlands.","Horde"},
    },
    [92595]={
        [465192]={251902,1,"listen to illaya","Speak with Illaya Amberwind and listen to her explanation of the Windshapers.","Horde"},
    },
    [92708]={
        [478339]={273972,1,"listen to ayessa","Speak with Ayessa Dawnsinger and listen to her plan for Zephras Isle.","Horde"},
    },
    [92709]={
        [478338]={273972,1,"listen to elaadrin","Speak with Elaadrin Evengale in Valanaar and listen to his plan for Zephras Isle.","Alliance"},
    },
    [96060]={
        [471880]={263491,8,"shen'dralas wildlife slain with the blade","Finish weakened wildlife in Shen'dralas with the Phantasmal Blade. Progress: %d/%d."},
    },
    [96550]={
        [473552]={255038,1,"war veteran's story told","Use the Embroidered Scabbard at the overlook in Elderwild, then listen to the war veteran's story."},
    },
    [97176]={
        [475289]={14564,25,nil,"Use the Exorcism Censer where the ground glows green in Terrordale, then defeat the spirits it reveals. Spirits freed: %d/%d.","Horde"},
    },
    [97663]={
        [476288]={668003,1,"small rock rubbing","Use the recovered supplies to take a rubbing of the small rock etching in the Dustbowl.","Horde"},
        [476289]={668004,1,"large rock rubbing","Use the recovered supplies to take a rubbing of the large rock etching in the Dustbowl.","Horde"},
    },
    [95140]={
        [469966]={259897,1,nil,"Use the Moonsilver Blade to defeat Old Fire-Eye near the gates of Gilneas.","Horde"},
    },
    [92894]={
        [465787]={253446,10,"summon or slay haggard bones","Use the Enhanced Necromancy Staff on Haggard Bones in the Valley of Bones. Defeat any that fight back. Progress: %d/%d."},
    },
    [93547]={
        [466733]={613773,1,"thorn seed planted near inn","Plant a thorn seed by the inn at the loyalist druid camp."},
        [475072]={659199,1,"thorn seed planted near storage tower","Plant a thorn seed by the storage tower at the loyalist druid camp."},
        [475073]={659200,1,"thorn seed planted near group of trees","Plant a thorn seed by the trees near the road at the loyalist druid camp."},
    },
    [96003]={
        [471800]={263427,1,"bethra'zel slain","Siphon Bethra'zel's power with the Eye of Endless Influence before delivering the killing blow."},
        [471805]={263426,1,"mazzogore slain","Siphon Mazzogore's power with the Eye of Endless Influence before delivering the killing blow."},
    },
    [96303]={
        [472842]={264715,5,"wisp released","Use the Enchanted Branch on wisps under Nordrassil's root canopy. Wisps released: %d/%d."},
    },
    [5211]={
        [382881]={11064,15,"darrowshire spirits freed","Hunt Cannibal Ghouls, Gibbering Ghouls and Diseased Flayers around Plaguewood and Corin's Crossing. Darrowshire Spirits freed: %d/%d."},
    },
    [2681]={
        [382016]={7668,9,"servants of razelikh freed","Shatter the stones binding the Servants of Razelikh and stay close until they are freed: %d/%d."},
        [382017]={7669,3,"servants of grol freed","Shatter the stones binding the Servants of Grol and stay close until they are freed: %d/%d."},
        [382018]={7670,3,"servants of allistarj freed","Shatter the stones binding the Servants of Allistarj and stay close until they are freed: %d/%d."},
        [382019]={7671,3,"servants of sevine freed","Shatter the stones binding the Servants of Sevine and stay close until they are freed: %d/%d."},
    },
    [94907]={
        [470203]={271293,1,"twilight thrall captured","Summon a Twilight Thrall at a conduit in the Twilight Shroud, then capture it with Amberhall's Soulstone.","Alliance",258652},
    },
    [95163]={
        [470096]={266883,10,"young paletusk returned","Use the Swineherd's Staff on Young Paletusks across the river to send them back to Na'zok's farm near Bolder'ok. Returned: %d/%d.","Horde",258331},
    },
    [93058]={
        [466020]={254825,5,"gelkis captive rescued","Free the Gelkis Captives in the Valley of Bones. Rescued: %d/%d."},
    },
    [94489]={
        [468886]={257964,7,"injured druids healed","Use the poultices to heal Injured Druids in Nightfang Den. Healed: %d/%d."},
        [468803]={258130,1,"find jorel windsinger","Find Jorel Windsinger in Shadowgale Forest."},
    },
    [95432]={
        [470581]={260417,5,"ogre miners recruited","Free and recruit the Ogre Miners. Recruited: %d/%d.","Horde",260995},
    },
    [90902]={
        [461780]={259377,5,"injured deathguard healed","Cast Holy Light on Injured Deathguards. Healed: %d/%d.","Horde"},
    },
    [96674]={
        [473857]={265988,6,"escaped sheep","Capture and return the Escaped Sheep: %d/%d.","Alliance",265962},
    },
    [98389]={
        [477518]={271961,6,"webbed forsaken freed","Free the Webbed Victims in Night's Web Hollow: %d/%d.","Horde"},
    },
    [96082]={
        [472119]={263614,3,"wounded soldier treated","Use the Makeshift Bandages on Wounded Soldiers: %d/%d.","Alliance"},
    },
    [95108]={
        [470230]={260373,1,"first cauldron destroyed","Destroy the first Deadwood Cauldron in Deadwood Den. Cauldron: %d/%d."},
        [470229]={260374,1,"second cauldron destroyed","Destroy the second Deadwood Cauldron in Deadwood Den. Cauldron: %d/%d."},
    },
    [95602]={
        [471034]={272603,5,"twilight ritual circle destroyed","Destroy the Twilight Ritual Circles in the caves underneath Sunnyglade. Circles destroyed: %d/%d."},
    },
    [98386]={
        [477504]={271912,6,"tarantula egg destroyed","Destroy the Tarantula Eggs at Alther's Mill. Eggs destroyed: %d/%d."},
    },
}
local captureQuestTools={
    [97176]={18752,"Exorcism Censer","the ","Make sure you have the Exorcism Censer before continuing.",475290},
    [97663]={278515,"Mus'hale's Stolen Supplies",nil,"Recover Mus'hale's Stolen Supplies from the Dustbowl ogres first.",476287},
    [95140]={268484,"Moonsilver Blade","the ","If you lost the Moonsilver Blade, buy a replacement from Ott in Tarren Mill before facing Old Fire-Eye.",470085},
    [96303]={273857,"Enchanted Branch","the "},
    [94907]={268646,"Amberhall's Soulstone"},
    [95163]={268521,"Swineherd's Staff"},
}
local function exactNonKillCounterAction(actions,objective,text,allowExactCaption)
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local kind=field(objective,"type")
    if kind~="monster" and kind~="kill" and kind~="event" and kind~="object" then return end
    local a,b=field(objective,"objectiveID"),field(objective,"objectiveId")
    if a~=nil and b~=nil and a~=b then return end
    local id=a or b
    local action=positive(id) and actions[id]
    if id==nil and allowExactCaption and validName(text) and field(objective,"finished")==false then
        local label,amount,total=text:lower():match("^(.+):%s*(%d+)%s*/%s*(%d+)%s*$")
        if label and tonumber(amount)==field(objective,"numFulfilled")
            and tonumber(total)==field(objective,"numRequired") then
            for _,candidate in pairs(actions) do
                if label==candidate[3] and tonumber(total)==candidate[2] then
                    if action then return end
                    action=candidate
                end
            end
        end
    end
    if not action or field(objective,"numRequired")~=action[2]
        or action[5] and safe(UnitFactionGroup,"player")~=action[5] then return end
    local count=field(objective,"numFulfilled")
    if not number(count) or count>=action[2] or count~=floor(count) then return end
    local credit
    for _,name in ipairs({"npcID","creatureID","monsterID","objectID","objectId"}) do
        local value=field(objective,name)
        if value~=nil then
            if value~=action[1] and value~=action[6] then return end
            credit=true
        end
    end
    if action[3] and validName(text) and text:find("%S") then
        local label=text:lower():gsub("%s*:?%s*%d+%s*/%s*%d+%s*$",""):gsub("^%s+",""):gsub("[%s.!]+$","")
        if label~=action[3] then return end
    elseif not credit then return end
    return action[4]:format(count,action[2])
end

-- Native 71139 tools must be checked before choosing the next action:
-- the item row can come before the event counter on the native list.
function AT.GetFieldToolJourneyAction(quest,list)
    if type(list)~="table" or #list~=2 then return end
    local actionID,itemObjective,item,name,sub
    if quest==3520 then
        actionID,itemObjective,item,name=382468,382469,10699,"Yeh'kinya's Bramble"
        sub={8612,3,"screecher spirits collected","Use Yeh'kinya's Bramble on fallen vale screechers in Feralas, then touch the revealed spirits. Spirits collected: %d/%d."}
    elseif quest==974 then
        actionID,itemObjective,item,name=380862,380863,12472,"Krakle's Thermometer"
        sub={10541,1,"find the hottest area of fire plume ridge","Use Krakle's Thermometer at hot spots on Fire Plume Ridge until you find the hottest one. Find the hottest area of Fire Plume Ridge: %d/%d."}
    else return end
    local action,toolRow
    for _,o in ipairs(list) do
        if field(o,"type")=="item" then
            local a,b=field(o,"objectiveID"),field(o,"objectiveId")
            if toolRow or a~=nil and a~=itemObjective or b~=nil and b~=itemObjective then return end
            toolRow=true
        elseif field(o,"finished")==false then
            action=exactNonKillCounterAction({[actionID]=sub},o,field(o,"text"),true)
        end
    end
    if not action or not toolRow then return end
    local state=verifiedMixedItem(list,item,1,name)
    if state=="pending" then return "Make sure you have "..name.." before continuing." end
    if state=="done" then return action end
end

-- Native Forever 71139 quests 5097/5098 share the Beacon Torch but
-- have separate objective IDs. The ordered list is by tower number,
-- not the order the client returns. No walking point is inferred.
function AT.GetWatchtowerJourneyAction(quest,list)
    if quest~=5097 and quest~=5098 then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local alliance=quest==5097
    if safe(UnitFactionGroup,"player")~=(alliance and "Alliance" or "Horde")
        or type(list)~="table" or #list~=4 then return end
    local first=alliance and 382627 or 382816
    local names={"One","Two","Three","Four"}
    local seen,marked,nextTower={},0,nil
    for _,objective in ipairs(list) do
        local a,b=field(objective,"objectiveID"),field(objective,"objectiveId")
        local id=a or b
        local kind=field(objective,"type")
        if a~=nil and b~=nil and a~=b
            or kind~="monster" and kind~="event" and kind~="object" then return end
        local count,done=field(objective,"numFulfilled"),field(objective,"finished")
        local i
        if id==nil and (count==0 or count==1) then
            local caption=field(objective,"text")
            if validName(caption) then
                local label,n,total=caption:lower():match("^(.+):%s*(%d+)%s*/%s*(%d+)%s*$")
                if tonumber(n)==count and tonumber(total)==1 then
                    for j,name in ipairs(names) do
                        if label=="tower "..name:lower().." marked" then i=j;break end
                    end
                end
            end
        elseif positive(id) then i=id-first+1 end
        local name=i and names[i]
        if not name or seen[i] or field(objective,"numRequired")~=1
            or count~=0 and count~=1 or done~=(count==1) then return end
        local verifiedActor=false
        for _,key in ipairs({"npcID","creatureID","monsterID","objectID","objectId"}) do
            local actor=field(objective,key)
            if actor~=nil then
                if actor~=10901+i then return end
                verifiedActor=true
            end
        end
        local caption=field(objective,"text")
        if validName(caption) and caption:find("%S") then
            local label=caption:lower():gsub("%s*:?%s*%d+%s*/%s*%d+%s*$",""):gsub("^%s+",""):gsub("[%s.!]+$","")
            if label~="tower "..name:lower().." marked" then return end
        elseif not verifiedActor then return end
        seen[i]=true
        if done then marked=marked+1
        elseif not nextTower or i<nextTower then nextTower=i end
    end
    if nextTower then
        return ("Use the Beacon Torch from the doorway of Tower %s in Andorhal. Towers marked: %d/4.")
            :format(names[nextTower],marked)
    end
end

local function incenseJourneyAction(list)
    local locale=safe(GetLocale)
    if (locale~="enUS" and locale~="enGB") or safe(UnitFactionGroup,"player")~="Horde"
        or type(list)~="table" or safe(Q and Q.IsOnQuest,97485)~=true then return end
    local craft,ritual
    for _,o in ipairs(list) do
        local a,b=field(o,"objectiveID"),field(o,"objectiveId")
        local item,item2=field(o,"itemID"),field(o,"itemId")
        if a==476015 or b==476015 or item==278078 or item2==278078 then
            if craft~=nil or (a~=nil and a~=476015) or (b~=nil and b~=476015)
                or (item~=nil and item~=278078) or (item2~=nil and item2~=278078)
                or field(o,"type")~="item" or field(o,"numRequired")~=1 then return end
            local done,finished=field(o,"numFulfilled"),field(o,"finished")
            if (done~=0 and done~=1) or finished~=(done==1) then return end
            craft=finished
        elseif a==476016 or b==476016 then
            if ritual~=nil then return end
            ritual=exactNonKillCounterAction({[476016]={269255,1,"spread incense",
                "Use the Prepared Incense on the south-facing cliff of Hunter's Rise."}},o,field(o,"text")) or false
            if field(o,"finished")~=false then ritual=false end
        end
    end
    if craft==false then
        local missing,known=safe(AT.GetMissingQuestVendorComponents,97485,list)
        if type(missing)~="table" then return end
        local nextItem=missing[1]
        if nextItem and validName(nextItem.name) and validName(nextItem.vendor) then
            return "Buy "..nextItem.name.." from "..nextItem.vendor.."."
        end
        if known==true then return "Combine the four ingredients to make Prepared Incense." end
    elseif craft==true and validName(ritual) then
        local count=(C_Item and C_Item.GetItemCount) or GetItemCount
        if positive(safe(count,278078,false,false)) then return ritual end
    end
end

-- #4282 uses two different native item credits with very similar names.
-- Do not use row order or the shared inventory item caption to pick a boss.
local windsorInformation={
    {383461,11464,"General Angerforge"},
    {383462,11465,"Golem Lord Argelmach"},
}
local function windsorInformationStep(list)
    if type(list)~="table" or #list~=2 or safe(UnitFactionGroup,"player")~="Alliance" then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local opened,done={},0
    for _,o in ipairs(list) do
        if field(o,"type")~="item" or field(o,"numRequired")~=1 then return end
        local f,n=field(o,"finished"),field(o,"numFulfilled")
        if type(f)~="boolean" or n~=(f and 1 or 0) then return end
        local oid,other=field(o,"objectiveID"),field(o,"objectiveId")
        local item,alias=field(o,"itemID"),field(o,"itemId")
        local label=field(o,"text")
        local match
        for i,spec in ipairs(windsorInformation) do
            if (oid==spec[1] or other==spec[1] or item==spec[2] or alias==spec[2]
                or label=="Marshal Windsor's Lost Information from "..spec[3]..": "..n.."/1")
                and (oid==nil or oid==spec[1]) and (other==nil or other==spec[1])
                and (item==nil or item==spec[2]) and (alias==nil or alias==spec[2]) then
                match=i
                break
            end
        end
        if not match or opened[match]~=nil then return end
        opened[match]=f
        if f then done=done+1 end
    end
    if done==0 then return "Loot Windsor's information from General Angerforge and Golem Lord Argelmach in Blackrock Depths: 0/2." end
    if done==1 then
        local remaining=windsorInformation[opened[1] and 2 or 1][3]
        return "Loot the remaining information from "..remaining.." in Blackrock Depths: 1/2."
    end
end

-- These counters are deliveries/dialogue, not monster kills. NPC credit
-- variants below are the matching IDs already distinguished in NQTDB.
local poulticeSteps={
    [473759]={"Poultice Delivered to Enho",265899,265862,"Enho in the camp infirmary"},
    [473760]={"Poultice Delivered to Maruke",265900,265895,"Maruke by the mounts north of camp"},
}
local function exactDialogueCredit(row,id,step)
    if field(row,"type")~="monster" or field(row,"numRequired")~=1 then return end
    local done,count=field(row,"finished"),field(row,"numFulfilled")
    if type(done)~="boolean" or count~=(done and 1 or 0) then return end
    local a,b=field(row,"objectiveID"),field(row,"objectiveId")
    if (a~=nil and a~=id) or (b~=nil and b~=id) then return end
    for _,key in ipairs({"npcID","creatureID","monsterID","objectID","objectId"}) do
        local npc=field(row,key)
        if npc~=nil and npc~=step[2] and npc~=step[3] then return end
    end
    local caption=field(row,"text")
    if caption~=step[1] and caption~=step[1]..": "..count.."/1" then return end
    return done
end
-- Native 71139 #5163: three separate friends and the retained item.
-- Prefer an unfinished friend in the player's zone, not the first row
-- or a completed visit. This is text guidance, never a new waypoint.
function AT.GetYetiTourJourneyAction(list)
    local locale=safe(GetLocale)
    if (locale~="enUS" and locale~="enGB") or type(list)~="table" or #list~=4 then return end
    local visits={
        {"Scare Legacki",10978,10978,1452,"Legacki in Everlook"},
        {"Scare Sprinkle",7583,7583,1446,"Sprinkle in Gadgetzan"},
        {"Scare Quixxil",10977,10977,1449,"Quixxil at Marshal's Refuge"},
    }
    local state,itemRows={},0
    for _,o in ipairs(list) do
        if field(o,"type")=="item" then
            local a,b=field(o,"objectiveID"),field(o,"objectiveId")
            if (a~=nil and a~=382714) or (b~=nil and b~=382714) then return end
            itemRows=itemRows+1
        else
            -- Match the exact native caption and require agreement with
            -- progress and any IDs exposed by this client.
            local i,done
            for j,step in ipairs(visits) do
                done=exactDialogueCredit(o,382710+j,step)
                if done~=nil then i=j;break end
            end
            if not i or state[i]~=nil then return end
            state[i]=done
        end
    end
    if itemRows~=1 or state[1]==nil or state[2]==nil or state[3]==nil then return end
    local item=verifiedMixedItem(list,12928,1,"Umi's Mechanical Yeti")
    if item=="pending" then return "Get Umi's Mechanical Yeti before visiting her friends." end
    if item~="done" then return end
    local here=outdoorForPlayer()
    local sameZone,nextVisit,done
    done=0
    for i,v in ipairs(visits) do
        if state[i] then done=done+1
        else
            nextVisit=nextVisit or v
            if v[4]==here then sameZone=v end
        end
    end
    local v=sameZone or nextVisit
    if v then return ("Use Umi's Mechanical Yeti on %s. Friends surprised: %d/3."):format(v[5],done) end
end

-- Native 71139 item-use/escort steps do not have a separate item row.
-- The Elixir is #11243; #11136 is Linken's sword, not the consumable.
function AT.GetEscortedQuestJourneyAction(q,list)
    local locale=safe(GetLocale)
    if (locale~="enUS" and locale~="enGB") or type(list)~="table" or #list~=1 then return end
    local id,credit,item,caption,missing,step
    if q==3912 then
        id,credit,item,caption=477491,271897,11243,"Videre Elixir Used at Gravestone"
        missing="Check your bags for the Videre Elixir before going to the graveyard."
        step="Use the Videre Elixir in the graveyard just outside Gadgetzan. Then head north to find Gaeriyan."
    elseif q==2078 and safe(UnitFactionGroup,"player")=="Alliance" then
        id,credit,item,caption=382065,6669,7442,"Gelkak's First Mate"
        missing="Check your bags for Gelkak's key before starting the escort."
        step="Use Gelkak's key on the Threshwackonator 4100 and escort it back to Gelkak Gyromast."
    else return end
    local done=exactDialogueCredit(list[1],id,{caption,credit,credit})
    if done==nil then return end
    if done then
        if q==3912 then return "Find Gaeriyan in the rocky crevices north of Gadgetzan while the elixir's effect is active." end
        return
    end
    local count=safe((C_Item and C_Item.GetItemCount) or GetItemCount,item,false,false)
    if number(count) and count==0 then return missing end
    return step
end

-- Wetlands: the two held quests use different same-name stones.
-- Match each native item credit rather than choosing by objective row order.
do
    local goaz={
        [98216]={279996,1307423,477035,279993,{"the Goaz Warder in Whelgar's Excavation"}},
        [98310]={280394,1308528,477338,280395,{"Ados at the Dragonmaw Gates", "Modr outside Dun Modr",
            "Golm beneath Grim Batol, east of Dun Algaz", "Neru behind Direforge Hill"}},
    }
    local objectiveCaptions={
        [279993]="Titanic Keystone", [280395]="Heart of Ados", [280396]="Heart of Modr",
        [280397]="Heart of Golm", [280398]="Heart of Neru",
    }
    function AT.GetGoazJourneyAction(q,list)
        local spec=goaz[q.id]
        local locale=safe(GetLocale)
        if not spec or (locale~="enUS" and locale~="enGB") or safe(UnitFactionGroup,"player")~="Alliance"
            or type(list)~="table" or #list~=#spec[5] or safe(Q and Q.IsOnQuest,q.id)~=true then return end
        local seen,remaining={},{}
        for _,o in ipairs(list) do
            local a,b=field(o,"objectiveID"),field(o,"objectiveId")
            local x,y=field(o,"itemID"),field(o,"itemId")
            local object,other=field(o,"objectID"),field(o,"objectId")
            local oid,item=a or b,x or y or object or other
            local n,done=field(o,"numFulfilled"),field(o,"finished")
            if field(o,"type")~="item" or field(o,"numRequired")~=1
                or type(done)~="boolean" or n~=(done and 1 or 0) then return end
            local i=number(oid) and oid-spec[3]+1 or number(item) and item-spec[4]+1
            local caption=field(o,"text")
            local captionID
            for j=1,#spec[5] do
                local label=objectiveCaptions[spec[4]+j-1]
                if caption==label or caption==label..": "..n.."/1" then captionID=j;break end
                if validName(caption) and caption:sub(1,#label+1)==label..":" then return end
            end
            if oid==nil and item==nil then i=captionID end
            if not i or not spec[5][i] or seen[i] or (captionID and captionID~=i) then return end
            local expectedOID,expectedItem=spec[3]+i-1,spec[4]+i-1
            if (a~=nil and a~=expectedOID) or (b~=nil and b~=expectedOID)
                or (x~=nil and x~=expectedItem) or (y~=nil and y~=expectedItem)
                or (object~=nil and object~=expectedItem) or (other~=nil and other~=expectedItem) then return end
            seen[i]=true
            if not done then remaining[i]=spec[5][i] end
        end
        local names={}
        for i=1,#spec[5] do if remaining[i] then names[#names+1]=remaining[i] end end
        if #names==0 then return end
        local count=safe((C_Item and C_Item.GetItemCount) or GetItemCount,spec[1],false,false)
        if count==0 then
            local name=q.id==98216 and "Understanding Our Present" or "Gleaning Our Future"
            return "Check your bags for the Goaz Stone for "..name..". The other stone has the same name."
        end
        local _,spell=safe((C_Item and C_Item.GetItemSpell) or GetItemSpell,spec[1])
        if not positive(count) or spell~=spec[2] then return end
        if q.id==98216 then
            return "Use the Goaz Stone in Whelgar's Excavation. Activate the Goaz Warder to collect its Titanic Keystone."
        end
        return ("Use the Goaz Stone near %s. Defeat the remaining constructs and collect their hearts. %d/4 hearts collected.")
            :format(table.concat(names,"; "),4-#names)
    end
end

-- Native Forever 71139 capital introductions. The instructions must
-- precede the later visits, which may arrive in any objective row order.
do
    local tours={
        [93739]={"Horde","Get directions from Nazgrel in Grommash Hold.",{
            {467266,3230,"Obtain Instructions from Nazgrel",1454,"Nazgrel in Grommash Hold","monster"},
            {479025,10540,"Speak with Vol'jin",1454,"Vol'jin in Orgrimmar","talkTo"},
            {479026,3057,"Speak with Cairne Bloodhoof",1456,"Cairne Bloodhoof in Thunder Bluff","talkTo"},
            {479027,10181,"Speak with Lady Sylvanas Windrunner",1458,"Lady Sylvanas Windrunner in the Undercity","monster"},
        }},
        [93963]={"Alliance","Get directions from Randal Emerson in Stormwind Keep.",{
            {479017,275491,"Receive Instructions from Randal Emerson",1453,"Randal Emerson in Stormwind Keep","monster"},
            {479018,7937,"Speak with High Tinker Mekkatorque",1455,"High Tinker Mekkatorque in Ironforge","talkTo"},
            {479019,2784,"Speak with King Magni Bronzebeard",1455,"King Magni Bronzebeard in Ironforge","talkTo"},
            {479020,7999,"Speak with Tyrande Whisperwind",1457,"Tyrande Whisperwind in Darnassus","talkTo"},
        }},
    }
    function AT.GetCapitalTourJourneyAction(qid,list)
        local tour=tours[qid]
        local locale=safe(GetLocale)
        if not tour or (locale~="enUS" and locale~="enGB") or safe(UnitFactionGroup,"player")~=tour[1]
            or safe(Q and Q.IsOnQuest,qid)~=true or type(list)~="table" or #list~=4 then return end
        local states={}
        for _,row in ipairs(list) do
            local done,n=field(row,"finished"),field(row,"numFulfilled")
            if type(done)~="boolean" or n~=(done and 1 or 0) or field(row,"numRequired")~=1 then return end
            local caption,k=field(row,"text"),field(row,"type")
            local found
            for i,step in ipairs(tour[3]) do
                if caption==step[3] or caption==step[3]..": "..n.."/1" then
                    if k~=step[6] and not (step[6]=="talkTo" and k=="talk") then return end
                    for _,key in ipairs({"objectiveID","objectiveId","npcID","creatureID","monsterID","objectID","objectId"}) do
                        local v=field(row,key)
                        local expected=(key=="objectiveID" or key=="objectiveId") and step[1] or step[2]
                        if v~=nil and v~=expected then return end
                    end
                    if states[i]~=nil then return end
                    states[i],found=done,true
                    break
                end
            end
            if not found then return end
        end
        if states[1]==false then return tour[2] end
        local city=safe(C_Map and C_Map.GetBestMapForUnit,"player")
        local here,away={},{}
        for i=2,4 do
            if states[i]==false then
                local step=tour[3][i]
                local bucket=city==step[4] and here or away
                bucket[#bucket+1]=step[5]
            end
        end
        for _,name in ipairs(away) do here[#here+1]=name end
        if #here>0 then return "Speak with "..table.concat(here,"; ").."." end
    end
end

local farsenStep={"Use Farsen's Far Sight",264936}
local function exactDialogueAction(id,list)
    local locale=safe(GetLocale)
    if (locale~="enUS" and locale~="enGB") or type(list)~="table" or safe(IsInInstance)~=false then return end
    local faction=safe(UnitFactionGroup,"player")
    if (id==6402 or id==99435) and #list==1 and faction=="Alliance" then
        local row=list[1]
        if field(row,"finished")~=false then return end
        local label=id==6402 and "Speak with Squire Rowe" or "Reginald's March"
        local text=field(row,"text")
        -- Don't replace new instructions from the client. These are
        -- passive notes, not evidence that the scene or hand-in has started.
        if validName(text) and text~=label and text~=label..": 0/1" then return end
        if AT.GetHeldLevelGuideInteractionProgressText(id,row)~=label..": 0/1" then return end
        if id==6402 then return "Speak with Squire Rowe at the gates of Stormwind so he can tell Reginald Windsor you've arrived." end
        return "Follow and protect Reginald Windsor through Stormwind. If you lose him, speak to Squire Rowe."
    end
    if id==96392 and #list==1 and faction=="Alliance" and exactDialogueCredit(list[1],473136,farsenStep)==false then
        return "Speak with Earthseer Farsen and ask to use his far sight to observe the Dark Iron threat."
    end
    if id~=96622 or #list~=2 or faction~="Horde" then return end
    local states={}
    for _,row in ipairs(list) do
        local oid=field(row,"objectiveID") or field(row,"objectiveId")
        -- Stock QuestObjectiveInfo can omit the IDs; match only the exact
        -- English delivery text, then verify counts and any available IDs.
        if oid==nil then
            local caption,count=field(row,"text"),field(row,"numFulfilled")
            if count~=0 and count~=1 then return end
            for id,spec in pairs(poulticeSteps) do
                if caption==spec[1] or caption==spec[1]..": "..count.."/1" then
                    oid=id
                    break
                end
            end
        end
        local step=positive(oid) and poulticeSteps[oid]
        if not step or states[oid]~=nil then return end
        local done=exactDialogueCredit(row,oid,step)
        if done==nil then return end
        states[oid]=done
    end
    local enho,maruke=states[473759],states[473760]
    if enho==false and maruke==false then
        return "Deliver the Hyjal Silphium Poultice to "..poulticeSteps[473759][4].." and "..poulticeSteps[473760][4].."."
    end
    if enho~=maruke then
        return "Deliver the Hyjal Silphium Poultice to "..poulticeSteps[enho and 473760 or 473759][4].."."
    end
end

-- Forever hotfix #24315281 confirms healer assist for this exact
-- non-scripted kill objective. Read live quest credit; never emulate it.
function AT.GetYashiroHealerCreditAction(list)
    local locale=safe(GetLocale)
    if (locale~="enUS" and locale~="enGB") or type(list)~="table" or #list~=1 then return end
    local row=list[1]
    local kind=field(row,"type")
    if (kind~="monster" and kind~="kill") or field(row,"numRequired")~=1
        or field(row,"numFulfilled")~=0 or field(row,"finished")~=false then return end
    local a,b=field(row,"objectiveID"),field(row,"objectiveId")
    if (a~=nil and a~=474651) or (b~=nil and b~=474651) then return end
    for _,key in ipairs({"npcID","creatureID","monsterID","objectID","objectId"}) do
        local actor=field(row,key)
        if actor~=nil and actor~=267439 then return end
    end
    local caption=field(row,"text")
    if caption~="Doomguard Xarkul slain" and caption~="Doomguard Xarkul slain: 0/1" then return end
    return "Help Yashiro defeat Doomguard Xarkul in Dae'gun: 0/1. Healers who assist Yashiro during the fight can earn kill credit."
end

-- The Sleeper Has Awakened: Horn #13536 and the scripted escort
-- are separate native credits. The monster-shaped row is not a kill.
function AT.GetKerlonianJourneyAction(list)
    local locale=safe(GetLocale)
    if (locale~="enUS" and locale~="enGB") or safe(UnitFactionGroup,"player")~="Alliance"
        or safe(Q and Q.IsOnQuest,5321)~=true or type(list)~="table" or #list~=2 then return end
    local horn,escort
    for _,o in ipairs(list) do
        local a,b=field(o,"objectiveID"),field(o,"objectiveId")
        local id=a or b
        local kind=field(o,"type")
        if a~=nil and b~=nil and a~=b then return end
        local caption=field(o,"text")
        local named=validName(caption) and caption:find("Kerlonian",1,true)
        if (id==383260 or id==nil) and kind=="item" and not horn then
            horn=o
        elseif (id==476783 or id==nil and named) and (kind=="monster" or kind=="event" or kind=="kill") and not escort then
            for _,key in ipairs({"npcID","creatureID","monsterID","objectID","objectId"}) do
                local actor=field(o,key)
                if actor~=nil and actor~=11218 then return end
            end
            escort=o
        else return end
    end
    if not escort or not horn or field(escort,"finished")~=false or field(escort,"numFulfilled")~=0
        or field(escort,"numRequired")~=1 then return end
    local state=verifiedMixedItem({horn},13536,1,"Horn of Awakening")
    if state=="pending" then return "Get the Horn of Awakening from the chest by Kerlonian. You'll need it if he falls asleep." end
    if state=="done" then return "Stay with Kerlonian on the road south and use the Horn of Awakening if he falls asleep." end
end

do
local feralasDeliveries={
    [2903]={"Horde",9266,380361,"Woodpaw Battle Plans"},
    [4281]={"Alliance",11463,383436,"Undelivered Parcel"},
    [2976]={"Horde",9462,382129,"Crate of Grimtotem Horns"},
    [7732]={"Horde",19020,383853,"Camp Mojache Zukk'ash Report"},
}
local hyjalKittens={
    {466998,255685,"Solstice"},
    {467060,255771,"Whisperfur"},
    {467061,255773,"Brie"},
}
local function remainingHyjalKittens(list)
    local locale=safe(GetLocale)
    if (locale~="enUS" and locale~="enGB") or not plain(list) or type(list)~="table" or #list~=3 then return end
    local state={}
    for _,o in ipairs(list) do
        if not plain(o) or type(o)~="table" then return end
        local kind=field(o,"type")
        local done=field(o,"finished")
        if (kind~="talk" and kind~="talkTo" and kind~="event") or type(done)~="boolean" then return end
        local caption=field(o,"text")
        if validName(caption) then caption=caption:gsub(":%s*%d+%s*/%s*%d+%s*$","") end
        local resolved
        for i,r in ipairs(hyjalKittens) do
            local exact=validName(caption) and caption==r[3].." found"
            local agrees=true
            for _,key in ipairs({"objectiveID","objectiveId","npcID","creatureID","objectID","objectId"}) do
                local v=o[key]
                if not plain(v) then return end
                local want=(key=="objectiveID" or key=="objectiveId") and r[1] or r[2]
                if v~=nil then
                    if v~=want then agrees=false;break end
                    exact=true
                end
            end
            if agrees and exact and (not validName(caption) or not caption:find("%S") or caption==r[3].." found") then
                resolved=i;break
            end
        end
        if not resolved or state[resolved]~=nil then return end
        state[resolved]=done
    end
    local pending={}
    for i,r in ipairs(hyjalKittens) do if state[i]==false then pending[#pending+1]=r[3] end end
    if #pending>0 then return ("Check on the remaining kittens in Mount Hyjal: %s (%d/3 found)."):format(table.concat(pending,", "),3-#pending) end
end
local hyjalGather={
    [93831]={"Gather Bear Berries in the shade of trees in Mount Hyjal", "Bear Berry", 262818, 470335, 30},
    [97009]={"Collect Felhound Spikes from Defiling Hounds in Dae'gun", "Felhound Spike", 276100, 474726, 12},
    [91754]={"Look for Untainted Soil in the uncorrupted foothills southeast of Hyacinth", "Untainted Soil", 247889, 463376, 6},
    [91755]={"Collect Verdant Leaves from Tainted Shrubbery in the Hyjal foothills", "Verdant Leaf", 247892, 463378, 12},
    [95569]={"Search abandoned nests at the base of trees north and east of Ketharas for Hyjal Owl Eggs", "Hyjal Owl Egg", 269920, 470950, 12},
    [92335]={"Look for Azgalor's Ashes in the middle of the ruins of Dae'gun", "Azgalor's Ashes", 253239, 472547, 1},
    [92500]={"Search in or near the Wormwing harpy nests for the Jewel of the Horizon", "Jewel of the Horizon", 272974, 472539, 1},
}
-- December 8 hotfix: apply the new trades chain only to a live, matching
-- quest. The older packaged catalog has none of these four entries.
function AT.GetLevelGuideWritHotfixContext(id,title)
    local hired=id==100360 or id==100361
    if not hired and id~=100362 and id~=100363 then return end
    local locale=safe(GetLocale)
    if (locale~="enUS" and locale~="enGB") or not validName(title)
        or key(title)~=(hired and "you're hired!" or "special deliveries") then return end
    local alliance=id==100360 or id==100362
    if safe(UnitFactionGroup,"player")~=(alliance and "Alliance" or "Horde") then return end
    local expected=alliance and 1433 or 1413
    local actual=safe(Q and Q.GetQuestUiMapID,id,false)
    if not positive(actual) or actual~=expected then return end
    return expected,hired
end

-- 16941 is the new Forever writ catalog, not the older Argent Dawn
-- writ group. The hotfix exposes a live destination even when goods are
-- missing. A native chart identifies an area, not an exact route or readiness.
function AT.GetLevelGuideCraftWritMap(id)
    local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[id]
    if not d or d[3]~=16941 or not validName(d[9]) or not d[9]:find("Craftsman's Writ:",1,true)
        or safe(Q and Q.IsOnQuest,id)~=true then return end
    local map=safe(Q and Q.GetQuestUiMapID,id,false)
    local zone,name=outdoor(map)
    if positive(zone) and zone==map and validName(name) then return zone,name end
end

-- Native 71139: exact Westfall handoff and the separately witnessed
-- floorboard interaction. A live chart does not authorize an indoor path.
function AT.GetLevelGuideConneryMap()
    local q=96337
    return safe(Q and Q.IsOnQuest,q)==true
        and safe(Q and Q.GetQuestUiMapID,q,false)==1436
        and outdoor(1436)==1436
end

-- These three Forever variants share the Document Box. The Alcaz
-- catalog category does not replace the exact live destination, nor
-- does possessing a box prove that any contact is offering a quest.
function AT.GetLevelGuideStateSecretsContact(id)
    local side=safe(UnitFactionGroup,"player")
    local chart,actor
    if id==96376 and side=="Horde" then chart,actor=1454,"Nazgrel in Orgrimmar"
    elseif id==96377 and side=="Alliance" then chart,actor=1453,'Renzik "The Shiv" in Stormwind City'
    elseif id==96379 and (side=="Alliance" or side=="Horde") then chart,actor=1434,"Rix Xizzix in Booty Bay"
    else return end
    if safe(Q and Q.IsOnQuest,id)==true
        and safe(Q and Q.GetQuestUiMapID,id,false)==chart and outdoor(chart)==chart then
        return chart,actor
    end
end

-- Native Forever quest 96335 names the item/source and the player-facing
-- handoff, but not a fixed indoor location for the moving prisoner.
function AT.GetAlcazChainsGuideText(q)
    if q.id~=96335 or not q.held or safe(Q and Q.IsOnQuest,q.id)~=true then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local chart=safe(Q and Q.GetQuestUiMapID,q.id,false)
    local info=positive(chart) and mapInfo(chart)
    if field(info,"mapType")~=(Enum and Enum.UIMapType and Enum.UIMapType.Dungeon or 4)
        or field(info,"name")~="Alcaz Prison" then return end
    if q.status=="Turn in" then
        if positive(q.journeyTurnInMap) and q.journeyTurnInMap~=chart
            or validName(q.journeyDialogActor) and q.journeyDialogActor~="Mason Connery" then return end
        local ready=safe(Q and Q.ReadyForTurnIn,q.id)
        local rows=safe(Q and Q.GetQuestObjectives,q.id)
        if plain(ready) and (ready==true or ready==1)
            and safe(Q and Q.IsFailed,q.id)~=true
            and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor=="Mason Connery")
            and verifiedMixedItem(rows,274029,1,"Ornate Shackle Key")=="done" then
            -- Dec 9 Blizzard hotfix: the entrance hand-in is only available
            -- after the prisoner is freed, not upon acquiring the key alone.
            return "After you free Mason Connery from his cell near the final boss, turn in to him at the Alcaz Prison entrance."
        end
        return "Return the Ornate Shackle Key to Mason Connery in Alcaz Prison."
    end
    if q.status~="In log" then return end
    local rows=safe(Q and Q.GetQuestObjectives,q.id)
    local progress=verifiedMixedItem(rows,274029,1,"Ornate Shackle Key")
    if progress=="pending" then
        return "Loot the Ornate Shackle Key from The Questioner in Alcaz Prison, then return to Mason Connery."
    elseif progress=="done" then
        return "Ornate Shackle Key: 1/1. Return to Mason Connery in Alcaz Prison when the quest is ready."
    end
end

-- Native Forever 71139 report texts distinguish the two outdoor recipients.
-- A current map name/type corroborates only the destination, not a route.
function AT.GetLevelGuideAlcazReport(id)
    if id~=95263 and id~=95483 then return end
    if safe(Q and Q.IsOnQuest,id)~=true then return end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    if ready~=true and ready~=1 then return end
    local faction=safe(UnitFactionGroup,"player")
    if faction~=(id==95263 and "Alliance" or "Horde") then return end
    local chart=safe(Q and Q.GetQuestUiMapID,id,false)
    if not positive(chart) then return end
    if outdoor(chart)~=chart then return end
    if id==95263 and chart==1445 then return chart,"Sully McCleary in Dustwallow Marsh" end
    if id==95483 and chart==1454 then return chart,"Thrall in Orgrimmar" end
end

-- Native 71139 hand-in references: #95283 ends with Nazeer in
-- Brackenwall; #95284 and #95285 end with Ulka on Alcaz Isle.
-- These dialogue/handoff stages are not Alcaz Prison kill objectives.
function AT.GetLevelGuideAlcazBriefing(id)
    if id~=95283 and id~=95284 and id~=95285 then return end
    if safe(UnitFactionGroup,"player")~="Horde" or safe(Q and Q.IsOnQuest,id)~=true
        or safe(Q and Q.IsFailed,id)==true then return end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    if (ready~=true and ready~=1) or safe(Q and Q.GetQuestUiMapID,id,false)~=1445
        or outdoor(1445)~=1445 then return end
    if id==95283 then return 1445,"Nazeer Bloodpike","Brackenwall Village" end
    return 1445,"Sergeant Ulka","Alcaz Isle"
end

-- Native Forever Alcaz objectives: the two investigation variants share
-- a boss, but the other counter is the note interaction, never an NPC kill.
function AT.GetLevelGuideAlcazRewards(id)
    local faction=safe(UnitFactionGroup,"player")
    local map,recipient
    if id==96381 and faction=="Alliance" then map,recipient=1445,"Sully McCleary in Dustwallow Marsh"
    elseif id==96332 and faction=="Horde" then map,recipient=1445,"Sergeant Ulka in Dustwallow Marsh"
    elseif id==96334 and faction=="Horde" then map,recipient=1454,"Eitrigg in Orgrimmar"
    elseif id==96772 and faction=="Alliance" then map,recipient=1416,"Archmage Lan'dalock in Alterac Mountains"
    else return end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    if (ready==true or ready==1) and safe(Q and Q.IsOnQuest,id)==true
        and safe(Q and Q.GetQuestUiMapID,id,false)==map and outdoor(map)==map then
        return map,recipient
    end
end

function AT.GetAlcazDungeonObjectivesGuideText(q)
    local id=q.id
    if (id~=95262 and id~=95454 and id~=96381 and id~=96332 and id~=96334 and id~=95309 and id~=96772)
        or not q.held or safe(Q and Q.IsOnQuest,id)~=true then return end
    local mixed=id==96381 or id==96332
    local locale=safe(GetLocale)
    if (locale~="enUS" and locale~="enGB")
        or safe(UnitFactionGroup,"player")~=((id==95262 or id==96381 or id==96772) and "Alliance" or "Horde") then return end
    if q.status=="Turn in" and (mixed or id==96334 or id==96772) then
        local map,recipient=AT.GetLevelGuideAlcazRewards(id)
        if map and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==map) then return "Turn in to "..recipient.."." end
        return
    end
    local chart=safe(Q and Q.GetQuestUiMapID,id,false)
    local info=positive(chart) and mapInfo(chart)
    if field(info,"mapType")~=(Enum and Enum.UIMapType and Enum.UIMapType.Dungeon or 4)
        or field(info,"name")~="Alcaz Prison" then return end
    if q.status=="Turn in" and (id==95262 or id==95454) and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==chart)
        and (not validName(q.journeyDialogActor) or q.journeyDialogActor=="Perfumed Note") then
        return "Turn in at the Perfumed Note in Alcaz Prison."
    end
    if q.status~="In log" then return end
    local list=safe(Q and Q.GetQuestObjectives,id)
    if type(list)~="table" or #list~=(mixed and 3 or (id==96334 or id==95309 or id==96772) and 1 or 2) then return end
    local function score(o,label,count,kind,npc,objective)
        local k=field(o,"type")
        if k~=kind and not (kind=="monster" and k=="kill")
            and not (objective and (k=="gameObject" or k=="event")) then return end
        local n,done=field(o,"numFulfilled"),field(o,"finished")
        if field(o,"numRequired")~=count or not number(n) or n<0 or n>count or n~=floor(n)
            or type(done)~="boolean" or done~=(n==count) then return end
        local text=field(o,"text")
        local named=text==label or text==label..": "..n.."/"..count
        local identified=false
        for _,k in ipairs({"npcID","creatureID","monsterID"}) do
            local v=field(o,k)
            if v~=nil then
                if v~=npc then return end
                identified=true
            end
        end
        local a,b=field(o,"objectiveID"),field(o,"objectiveId")
        if a~=nil and b~=nil and a~=b
            or objective and (a~=nil and a~=objective or b~=nil and b~=objective) then return end
        if not named and not identified and not (objective and (a==objective or b==objective)) then return end
        return n
    end
    if id==96772 then
        local progress=verifiedMixedItem(list,276890,1,"Zarla's Journal")
        if progress=="pending" then
            return "Loot Zarla's Journal from Blazeroar in Alcaz Prison."
        elseif progress=="done" then
            return "Zarla's Journal: 1/1. Return to Archmage Lan'dalock in Alterac Mountains when the quest is ready."
        end
        return
    end
    if id==96334 then
        local progress=verifiedMixedItem(list,274028,8,"Blood Red Bandana")
        if progress=="pending" then
            return ("Collect Blood Red Bandanas from the human guards in Alcaz Prison: %d/8."):format(field(list[1],"numFulfilled"))
        elseif progress=="done" then
            return "Blood Red Bandanas: 8/8. Bring them to Eitrigg in Orgrimmar when the quest is ready."
        end
        return
    end
    if id==95309 then
        local credit=score(list[1],"Find Commander Folkar",1,"monster",257016,472860)
        if credit==0 then return "Defeat Katerina the Cleaner in Alcaz Prison, then find Commander Folkar." end
        if credit==1 then return "Return to Commander Folkar in Alcaz Prison when the quest is ready." end
        return
    end
    if mixed then
        local soldiers,enchantresses,head
        for _,row in ipairs(list) do
            local a=score(row,"Strashaz Soldier slain",15,"monster",255995)
            local b=score(row,"Strashaz Enchantress slain",8,"monster",255373)
            if a~=nil and soldiers==nil then soldiers=a
            elseif b~=nil and enchantresses==nil then enchantresses=b
            elseif head==nil then head=verifiedMixedItem({row},273883,1,"Ca'zass's Head")
            else return end
        end
        if soldiers==nil or enchantresses==nil or not head then return end
        local next={}
        if soldiers<15 then next[#next+1]="Strashaz Soldiers "..soldiers.."/15" end
        if enchantresses<8 then next[#next+1]="Strashaz Enchantresses "..enchantresses.."/8" end
        if head=="pending" then next[#next+1]="Ca'zass's Head from Tidemistress Ca'zass 0/1" end
        if #next>0 then return "Remaining in Alcaz Prison: "..table.concat(next,"; ").."." end
        local recipient=id==96381 and "Sully McCleary" or "Sergeant Ulka"
        return "All objectives credited. Report to "..recipient.." in Dustwallow Marsh when the quest is ready."
    end
    local boss,note
    for _,row in ipairs(list) do
        local a=score(row,"Blazeroar slain",1,"monster",255702)
        local b=score(row,id==95454 and "Read the note on the ground" or "Learn what became of Varian Wrynn",
            1,"monster",264861,id==95454 and 472990 or 470213)
        if a~=nil and boss==nil then boss=a
        elseif b~=nil and note==nil then note=b
        else return end
    end
    if boss==0 and note==0 then return "Defeat Blazeroar, then read the Perfumed Note in Alcaz Prison." end
    if boss==0 and note==1 then return "Defeat Blazeroar in Alcaz Prison. The note is already credited." end
    if boss==1 and note==0 then return "Read the Perfumed Note in Alcaz Prison. Blazeroar is already credited." end
end

do
local warlordObjectives={
    {383256,9568,"Highlord Omokk"},
    {383257,9196,"War Master Voone"},
    {383258,9237,"Overlord Wyrmthalak"},
    {383259,12562,"Important Blackrock Documents"},
}
function AT.GetHeldWarlordsCommandAction(list)
    local qid=4903
    local locale=safe(GetLocale)
    if (locale~="enUS" and locale~="enGB") or safe(UnitFactionGroup,"player")~="Horde"
        or not exactVisibleProgressHold(qid) or safe(Q and Q.IsFailed,qid)==true
        or not plain(list) or type(list)~="table" or #list~=#warlordObjectives then return end
    local info=mapInfo(safe(Q and Q.GetQuestUiMapID,qid,false))
    local name=field(info,"name")
    if field(info,"mapType")~=(Enum and Enum.UIMapType and Enum.UIMapType.Dungeon or 4)
        or not validName(name) or (dungeonKey(name)~="blackrock spire" and dungeonKey(name)~="lower blackrock spire") then return end
    local seen={}
    for _,row in ipairs(list) do
        if not plain(row) or type(row)~="table" then return end
        local a,b=row.objectiveID,row.objectiveId
        if not plain(a) or not plain(b) or a~=nil and b~=nil and a~=b then return end
        local id=a or b
        local j
        for i,spec in ipairs(warlordObjectives) do if spec[1]==id then j=i;break end end
        if not j or seen[j]~=nil then return end
        local typ,done,count=field(row,"type"),field(row,"finished"),field(row,"numFulfilled")
        if (j==4 and typ~="item" or j~=4 and typ~="monster" and typ~="kill") or type(done)~="boolean"
            or field(row,"numRequired")~=1 or count~=(done and 1 or 0) then return end
        local matched
        for _,k in ipairs(j==4 and yetiItemFields or yetiActorFields) do
            local v=row[k]
            if not plain(v) or v~=nil and v~=warlordObjectives[j][2] then return end
            matched=matched or v~=nil
        end
        if not matched or not plain(row.text) then return end
        local text=field(row,"text")
        if validName(text) then
            local cleanText=text:gsub(":%s*[01]/1$",""):gsub(" slain$","")
            if cleanText~=warlordObjectives[j][3] then return end
        end
        seen[j]=done
    end
    local remain={}
    for j=1,3 do if seen[j]==false then remain[#remain+1]=warlordObjectives[j][3] end end
    if #remain==0 then
        if seen[4]==false then return "Recover the Important Blackrock Documents in Lower Blackrock Spire. All three bosses are already credited." end
    else
        if seen[4]==false then remain[#remain+1]=warlordObjectives[4][3] end
        return "Still needed in Lower Blackrock Spire: "..table.concat(remain,"; ").."."
    end
end
end

do
local onyxiaSkullPhases={
    [6582]={382560,16869,1452,"Scryer","in Winterspring"},
    [6583]={382353,16870,1435,"Somnus","in the Swamp of Sorrows"},
    [6584]={382437,16871,1446,"Chronalis","at the Caverns of Time in Tanaris"},
    [6585]={383082,16872,1437,"Axtroz","at Grim Batol in the Wetlands"},
}
function AT.GetHeldOnyxiaSkullPhase(qid,list)
    local sp=onyxiaSkullPhases[qid]
    if not sp or not exactVisibleProgressHold(qid) or safe(Q and Q.IsFailed,qid)==true
        or safe(UnitFactionGroup,"player")~="Horde" or not plain(list) or type(list)~="table" or #list~=1 then return end
    local row=list[1]
    if not plain(row) or type(row)~="table" or field(row,"type")~="item" then return end
    local a,b=row.objectiveID,row.objectiveId
    if not plain(a) or not plain(b) or a~=nil and a~=sp[1] or b~=nil and b~=sp[1] or not (a or b) then return end
    local matched
    for _,k in ipairs(yetiItemFields) do
        local v=row[k]
        if not plain(v) or v~=nil and v~=sp[2] then return end
        matched=matched or v~=nil
    end
    local done,count=field(row,"finished"),field(row,"numFulfilled")
    if not matched or field(row,"numRequired")~=1 or type(done)~="boolean" or count~=(done and 1 or 0) then return end
    local ready=safe(Q and Q.ReadyForTurnIn,qid)
    local nativeTag=field(safe(Q and Q.GetQuestTagInfo,qid),"tagID")
    local map=done and 1445 or sp[3]
    if not plain(ready) or positive(nativeTag) and nativeTag~=62
        or done and ready~=true and ready~=1 or not done and ready~=false and ready~=0
        or safe(Q and Q.GetQuestUiMapID,qid,false)~=map or outdoor(map)~=map then return end
    local locale=safe(GetLocale)
    local action
    if not done then
        if not plain(row.text) then return map end
        local caption=field(row,"text")
        if validName(caption) and caption:find("%S") then
            local label=caption:gsub(":%s*0/1$","")
            if label~="The Skull of "..sp[4] and label~="Skull of "..sp[4]
                and label~=objectiveItemName(sp[2]) then return map end
        end
    end
    if locale=="enUS" or locale=="enGB" then
        action=done and "Return the skull to Emberstrife in Dustwallow Marsh."
            or "Find "..sp[4].." "..sp[5].." and collect the skull."
    end
    return map,action
end
end

function AT.GetHeldOnyxiaAttunementHandoff(qid,list)
    if qid~=6502 and qid~=6601 and qid~=6602 then return end
    local credit,item,map,faction,actor=382356,16888,1443,"Horde","Rexxar"
    if qid==6602 then credit,item=382571,16663 end
    if qid==6502 then credit,item,map,faction,actor=383849,16663,1452,"Alliance","Haleh" end
    if not exactVisibleProgressHold(qid) or safe(UnitFactionGroup,"player")~=faction
        or safe(Q and Q.IsFailed,qid)==true or not plain(list) or type(list)~="table" or #list~=1 then return end
    local ready=safe(Q and Q.ReadyForTurnIn,qid)
    if not plain(ready) or ready~=true and ready~=1
        or safe(Q and Q.GetQuestUiMapID,qid,false)~=map or outdoor(map)~=map then return end
    local row=list[1]
    if not plain(row) or type(row)~="table" or field(row,"type")~="item" or field(row,"finished")~=true
        or field(row,"numFulfilled")~=1 or field(row,"numRequired")~=1 then return end
    local a,b=row.objectiveID,row.objectiveId
    if not plain(a) or not plain(b) or a~=nil and a~=credit or b~=nil and b~=credit or not (a or b) then return end
    local matched
    for _,k in ipairs(yetiItemFields) do
        local value=row[k]
        if not plain(value) or value~=nil and value~=item then return end
        matched=matched or value~=nil
    end
    if matched then return map,actor end
end

local dungeonExteriorHandoffs={
    [704]={1432,"Alliance","Prospector Ironband",nil,4610,4,"Bring the four Carved Stone Urns to Prospector Ironband in Loch Modan."},
    [2198]={1455,"Alliance","Talvash del Kissel",nil,7666,1,"Bring the Shattered Necklace to Talvash del Kissel in Ironforge."},
    [2199]={1455,"Alliance","Talvash del Kissel",nil,2842,5,"Bring five Silver Bars to Talvash del Kissel in Ironforge."},
    [2283]={1454,"Horde","Dran Droffers",nil,7666,1,"Bring the Shattered Necklace to Dran Droffers in Orgrimmar."},
    -- These exact Horde Journal and courier hand-ins end outdoors.
    [2318]={1418,"Horde","Jarkal Mossmeld",nil,nil,nil,"Find Jarkal Mossmeld in Kargath to translate the paladin's journal."},
    [2338]={1418,"Horde","Jarkal Mossmeld",nil,7886,1,"Bring the Untranslated Journal to Jarkal Mossmeld in Kargath."},
    [2340]={1454,"Horde","Dran Droffers",nil,7887,1,"Deliver the Necklace and Gem Salvage to Dran Droffers in Orgrimmar."},
    [2341]={1418,"Horde","Jarkal Mossmeld",nil,nil,nil,"Speak to Jarkal Mossmeld in Kargath to finish Necklace Recovery."},
    [5214]={1423,false,"Smokey LaRue",nil,13172,1,"Bring Grimm's Premium Tobacco to Smokey LaRue in Eastern Plaguelands."},
    [4123]={1428,false,"Maxwort Uberglint",383232,11309,1,"Bring the Heart of the Mountain to Maxwort Uberglint in the Burning Steppes."},
    [4132]={1418,"Horde","Warlord Goretooth",383598,9033,1,"Report General Angerforge's defeat to Warlord Goretooth in Kargath.","monster"},
    [4134]={1418,"Horde","Shadowmage Vivian Lagrave",383315,11312,1,"Bring the Lost Thunderbrew Recipe to Shadowmage Vivian Lagrave in Kargath."},
    [4136]={1428,false,"Yuka Screwspigot",383507,11313,1,"Bring Ribbly's Head to Yuka Screwspigot in the Burning Steppes."},
    [7201]={1418,"Horde","Shadowmage Vivian Lagrave",383799,11129,10,"Bring the 10 Essence of the Elements to Shadowmage Vivian Lagrave in Kargath."},
    [7064]={1443,"Horde","Selendra",383875,12201,1,"Report Princess Theradras's defeat to Selendra at Shadowprey Village.","monster"},
    [7065]={1443,"Alliance","Keeper Marandis",383876,12201,1,"Report Princess Theradras's defeat to Keeper Marandis at Nijel's Point.","monster"},
    [7066]={1450,false,"Keeper Remulos",383932,17760,1,"Bring the Seed of Life to Keeper Remulos in Moonglade."},
    [7068]={1454,"Horde","Uthel'nay",384055,17756,10,"Bring the 10 Shadowshard Fragments to Uthel'nay in Orgrimmar."},
    [7070]={1445,"Alliance","Archmage Tervosh",384275,17756,10,"Bring the 10 Shadowshard Fragments to Archmage Tervosh in Theramore."},
    [7067]={1443,false,"Centaur Pariah",383776,17758,1,"Bring the Amulet of Union to the Centaur Pariah in southern Desolace."},
    [3636]={1453,"Alliance","Archbishop Benedictus",382445,7358,1,"Report Amnennar's defeat to Archbishop Benedictus at the Cathedral of Light in Stormwind.","monster"},
    [6521]={1458,"Horde","Varimathras",383467,17009,1,"Bring Ambassador Malcin's head to Varimathras in Undercity."},
    [6626]={1413,false,"Myriam Moonsinger",nil,nil,8,"Return to Myriam Moonsinger near the Razorfen Downs entrance in the Barrens.","monster"},
    [3341]={1458,"Horde","Andrew Brownell",382762,10420,1,"Bring Amnennar's skull to Andrew Brownell in Undercity."},
    [96773]={1416,"Alliance","Archmage Lan'dalock",475419,276916,1,"Bring the Coldbringer's Eye to Archmage Lan'dalock in Alterac Mountains."},
    [97196]={1412,"Horde","Sutara Plainstalker",475472,276916,1,"Bring the Coldbringer's Eye to Sutara Plainstalker in Mulgore."},
    [6565]={1440,"Horde","Je'neu Sancrea",382180,12902,1,"Report Lorgus Jett's defeat to Je'neu Sancrea at Zoram'gar Outpost in Ashenvale.","monster"},
    [6563]={1440,"Horde","Je'neu Sancrea",382201,16784,20,"Bring the 20 Sapphires of Aku'Mai to Je'neu Sancrea at Zoram'gar Outpost in Ashenvale."},
    [6564]={1440,"Horde","Je'neu Sancrea",382489,16790,1,"Bring the Damp Note to Je'neu Sancrea at Zoram'gar Outpost in Ashenvale. Lorgus Jett is a separate follow-up."},
    [6921]={1440,"Horde","Je'neu Sancrea",383873,16762,1,"Bring the Fathom Core to Je'neu Sancrea at Zoram'gar Outpost in Ashenvale."},
    [1199]={1457,"Alliance","Argent Guard Manados",381279,5879,10,"Bring the 10 Twilight Pendants to Argent Guard Manados in Darnassus."},
    [1200]={1457,"Alliance","Dawnwatcher Selgorm",380963,5881,1,"Bring Twilight Lord Kelris's head to Dawnwatcher Selgorm in Darnassus."},
    [6561]={1456,"Horde","Bashana Runetotem",383222,5881,1,"Bring Twilight Lord Kelris's head to Bashana Runetotem in Thunder Bluff."},
}
local razorfenHostCredits={[382347]=7873,[382348]=7874,[382349]=7872}
-- Native Forever #704 describes the dig site outside Uldaman. Let
-- the held quest chart and exact incomplete item row prove this phase.
function AT.GetHeldAgmondExteriorPhase()
    local id=704
    if safe(UnitFactionGroup,"player")~="Alliance" or not exactVisibleProgressHold(id)
        or safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true
        or safe(Q and Q.GetQuestUiMapID,id,false)~=1418 or outdoor(1418)~=1418 then return end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    if ready~=false and ready~=0 then return end
    local live=safe(Q and Q.GetQuestObjectives,id)
    if type(live)~="table" or #live~=1 then return end
    local item,have,need=heldItemProgressIdentity(id,live[1])
    if item==4610 and need==4 and have>=0 and have<4 then return 1418,have end
end

function AT.GetHeldDungeonExteriorHandoff(qid)
    local spec=dungeonExteriorHandoffs[qid]
    if not spec or not exactVisibleProgressHold(qid) then return end
    local faction=safe(UnitFactionGroup,"player")
    if (faction~="Alliance" and faction~="Horde") or spec[2] and faction~=spec[2]
        or safe(Q and Q.IsFailed,qid)==true or safe(Q and Q.GetQuestUiMapID,qid,false)~=spec[1]
        or outdoor(spec[1])~=spec[1] then return end
    local ready=safe(Q and Q.ReadyForTurnIn,qid)
    if not plain(ready) or ready~=true and ready~=1 then return end
    local list=safe(Q and Q.GetQuestObjectives,qid)
    if not plain(list) or type(list)~="table" then return end
    if qid==2318 or qid==2341 then
        -- These native records are conversations, not collection counters.
        if next(list)==nil then return spec[1],spec[3],spec[7] end
        return
    end
    if qid==704 or qid==5214 or qid==2198 or qid==2199 or qid==2283 or qid==2338 or qid==2340 then
        -- This objective is verified by the typed quest item, not an
        -- assumed private objective record ID. Require the whole row.
        if #list~=1 then return end
        local item,have,need=heldItemProgressIdentity(qid,list[1])
        if item==spec[5] and have==spec[6] and need==spec[6] then return spec[1],spec[3],spec[7] end
        return
    end
    if qid==6626 then
        if #list~=3 then return end
        local seen={}
        for _,row in ipairs(list) do
            if not plain(row) or type(row)~="table" or field(row,"type")~="monster"
                or field(row,"finished")~=true or field(row,"numFulfilled")~=8
                or field(row,"numRequired")~=8 then return end
            local a,b=row.objectiveID,row.objectiveId
            if not plain(a) or not plain(b) or a~=nil and b~=nil and a~=b then return end
            local credit=a or b
            if not positive(credit) or not razorfenHostCredits[credit] or seen[credit] then return end
            for _,key in ipairs(yetiActorFields) do
                local id=row[key]
                if not plain(id) or id~=nil and id~=razorfenHostCredits[credit] then return end
            end
            seen[credit]=true
        end
        return spec[1],spec[3],spec[7]
    end
    local row=list[1]
    if qid==7067 and #list==2 then
        -- Some clients list the Spirit amulet separately. Treat either
        -- order as valid only when that exact typed row is complete.
        local function spirit(o)
            if not plain(o) or type(o)~="table" or field(o,"type")~="item"
                or field(o,"finished")~=true or field(o,"numFulfilled")~=1
                or field(o,"numRequired")~=1 then return false end
            local exact=false
            for _,key in ipairs(yetiItemFields) do
                local id=o[key]
                if not plain(id) or id~=nil and id~=17757 then return false end
                exact=exact or id==17757
            end
            local a,b=o.objectiveID,o.objectiveId
            return exact and plain(a) and plain(b)
                and (a==nil or positive(a) and a==floor(a) and a~=spec[4])
                and (b==nil or positive(b) and b==floor(b) and b~=spec[4])
                and (a==nil or b==nil or a==b)
        end
        if spirit(list[1]) then row=list[2]
        elseif not spirit(list[2]) then return end
    elseif #list~=1 then return end
    local kind=spec[8] or "item"
    if not plain(row) or type(row)~="table" or field(row,"type")~=kind or field(row,"finished")~=true
        or field(row,"numFulfilled")~=spec[6] or field(row,"numRequired")~=spec[6] then return end
    local a,b=row.objectiveID,row.objectiveId
    if not plain(a) or not plain(b) or a~=nil and a~=spec[4] or b~=nil and b~=spec[4] or not (a or b) then return end
    -- A single exact monster credit already identifies this kill even on
    -- clients without a creature field; reject any contradictory typed ID.
    local matched=kind=="monster"
    for _,key in ipairs(kind=="monster" and yetiActorFields or yetiItemFields) do
        local id=row[key]
        if not plain(id) or id~=nil and id~=spec[5] then return end
        matched=matched or id~=nil
    end
    if matched then return spec[1],spec[3],spec[7] end
end

-- Scarlet Subterfuge uses the Hearthglen Scarlet Illusion (17961),
-- not the similarly named Tyr's Hand disguise. Only live aura evidence
-- changes the instruction; this does not change quest or route state.
function AT.LevelGuideHasScarletIllusion()
    if safe(Q and Q.IsOnQuest,5862)~=true or not exactVisibleProgressHold(5862) then return end
    local aura=safe(C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID,17961)
    return field(aura,"spellId")==17961
end

-- Forever #7843: item #19036 uses spell #23514 to credit this quest.
-- The spawned object is the result, not the target of an interaction.
function AT.GetHeldWildhammerMessagePhase(id)
    id=id or 7843
    if (id~=7842 and id~=7843) or safe(UnitFactionGroup,"player")~="Horde" or not exactVisibleProgressHold(id)
        or safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true
        or safe(Q and Q.GetQuestUiMapID,id,false)~=1425 or outdoor(1425)~=1425 then return end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    local count
    if id==7842 then
        local list=safe(Q and Q.GetQuestObjectives,id)
        if not plain(list) or type(list)~="table" or #list~=1 then return end
        local item,have,need=heldItemProgressIdentity(id,list[1])
        if item~=4589 or need~=10 or not number(have) or have<0 or have>10 then return end
        if (ready==true or ready==1) and have~=10 then return end
        count=have
    end
    if ready==true or ready==1 then return "ready",count end
    if ready==false or ready==0 then return "pending",count end
end

-- Verified Hinterlands kill groups. Native rows can arrive in any order
-- and rows with identical totals must still identify different creatures.
local heldHinterlandsKills={
    [7861]={place="Atop Jintha'Alor",actor="Primal Torntusk",faction="Horde",family="Vilebranch",mobs={
        {7995,1,"Vile Priestess Hexx","Vile Priestess Hexx"},{2648,20,"Vilebranch Aman'zasi Guard","Vilebranch Aman'zasi Guards"},
    }},
    [7862]={place="In the Hinterlands",actor="Primal Torntusk",faction="Horde",family="Vilebranch",mobs={
        {2643,20,"Vilebranch Berserker","Vilebranch Berserkers"},{2645,20,"Vilebranch Shadow Hunter","Vilebranch Shadow Hunters"},
        {2646,20,"Vilebranch Blood Drinker","Vilebranch Blood Drinkers"},{2647,20,"Vilebranch Soul Eater","Vilebranch Soul Eaters"},
    }},
    [2877]={place="At Skulk Rock",actor="Fraggar Thundermantle",faction="Alliance",turnInPlace="Aerie Peak",family="ooze",mobs={
        {2655,10,"Green Sludge","Green Sludges"},{2656,10,"Jade Ooze","Jade Oozes"},
    }},
    [7828]={place="In the Hinterlands",actor="Huntsman Markhor",faction="Horde",family="Silvermane",mobs={
        {2925,15,"Silvermane Howler","Silvermane Howlers"},{2926,15,"Silvermane Stalker","Silvermane Stalkers"},
    }},
    [7829]={place="In the Hinterlands",actor="Huntsman Markhor",faction="Horde",family="Savage Owlbeast",mobs={
        {2929,20,"Savage Owlbeast","Savage Owlbeasts"},
    }},
    [7841]={place="At Quel'Danil Lodge",actor="Otho Moji'ko",faction="Horde",mobs={
        {2691,15,"Highvale Outrunner","Highvale Outrunners"},{2692,15,"Highvale Scout","Highvale Scouts"},
        {2693,15,"Highvale Marksman","Highvale Marksmen"},{2694,15,"Highvale Ranger","Highvale Rangers"},
    }},
    [7844]={place="Around Shaol'watha and Agol'watha",actor="Mystic Yayo'jin",faction="Horde",mobs={
        {4466,30,"Vilebranch Scalper","Vilebranch Scalpers"},{4467,15,"Vilebranch Soothsayer","Vilebranch Soothsayers"},
    }},
}
local function heldHinterlandsKillAction(q,id)
    local spec=heldHinterlandsKills[id]
    if not spec or safe(UnitFactionGroup,"player")~=spec.faction or not exactVisibleProgressHold(id)
        or safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true
        or safe(Q and Q.GetQuestUiMapID,id,false)~=1425 or outdoor(1425)~=1425 then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local list=safe(Q and Q.GetQuestObjectives,id)
    if not plain(list) or type(list)~="table" or #list~=#spec.mobs then return end
    local counts,seen={},{}
    for _,row in ipairs(list) do
        if not plain(row) or type(row)~="table" or field(row,"type")~="monster" then return end
        local needed,have=field(row,"numRequired"),field(row,"numFulfilled")
        if not positive(needed) or not number(have) or have~=floor(have) or have<0 or have>needed
            or field(row,"finished")~=(have==needed) then return end
        local typed
        for _,k in ipairs(yetiActorFields) do
            local v=row[k]
            if not plain(v) or v~=nil and (not positive(v) or v~=floor(v) or typed and v~=typed) then return end
            typed=v or typed
        end
        local a,b=row.objectiveID,row.objectiveId
        if not plain(a) or not plain(b) or a~=nil and b~=nil and a~=b then return end
        local credit=a or b
        if credit~=nil then
            if not positive(credit) or credit~=floor(credit) or seen[credit] then return end
            seen[credit]=true
        end
        local text=field(row,"text")
        local named,selected
        for _,mob in ipairs(spec.mobs) do
            local prefix=mob[3].." slain"
            if text==prefix or text==(prefix..": "..have.."/"..needed) then named=mob end
            if mob[1]==typed then selected=mob end
        end
        if typed and (not selected or named and named~=selected) then return end
        selected=selected or named
        if not selected or selected[2]~=needed or counts[selected[1]]~=nil then return end
        counts[selected[1]]=have
    end
    local remaining={}
    for _,mob in ipairs(spec.mobs) do
        local have=counts[mob[1]]
        if have==nil then return end
        if have<mob[2] then remaining[#remaining+1]=("%s (%d/%d)"):format(mob[4],have,mob[2]) end
    end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    if q.status=="In log" and (ready==false or ready==0) and #remaining>0 then
        return spec.place..", defeat "..table.concat(remaining,#remaining>2 and ", " or " and ").."."
    elseif q.status=="Turn in" and (ready==true or ready==1) and #remaining==0
        and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1425)
        and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==spec.actor)
        and (not validName(q.journeyDialogActor) or q.journeyDialogActor==spec.actor) then
        return ("Report the %s kills to %s in %s."):format(spec.family or (id==7841 and "Highvale" or "Vilebranch"),spec.actor,spec.turnInPlace or "Revantusk Village")
    end
end
function AT.GetHeldCannibalisticCousinsAction(q) return heldHinterlandsKillAction(q,7844) end

-- Do not confuse the object pickup with a kill or accept a ready
-- hand-in from bag state. Existing verified walking destinations stay as-is.
local hinterlandsDeliveries={
    [7830]={19025,384075,"the Skylord Plume","Collect the Skylord Plume from Razorbeak Skylords in the Hinterlands (0/1).","Huntsman Markhor"},
    [7839]={19033,false,"Slagtree's Lost Tools","Look for Slagtree's Lost Tools among the objects at Agol'watha, Shaol'watha, or Skulk Rock (0/1).","Smith Slagtree"},
    [7840]={19034,384159,"Lard's Lunch","Recover Lard's Lunch from the island north of Revantusk Village (0/1). Watch for Vilebranch trolls.","Lard"},
}
local function heldHinterlandsDeliveryAction(q)
    local id=q.id
    local spec=hinterlandsDeliveries[id]
    if not spec or safe(UnitFactionGroup,"player")~="Horde" or not exactVisibleProgressHold(id)
        or safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true
        or safe(Q and Q.GetQuestUiMapID,id,false)~=1425 or outdoor(1425)~=1425 then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local list=safe(Q and Q.GetQuestObjectives,id)
    if not plain(list) or type(list)~="table" or #list~=1 then return end
    local row=list[1]
    if not plain(row) or type(row)~="table" then return end
    local item,have,need=heldItemProgressIdentity(id,row)
    if item~=spec[1] or need~=1 or (have~=0 and have~=1) then return end
    local a,b=row.objectiveID,row.objectiveId
    if not plain(a) or not plain(b) or a~=nil and b~=nil and a~=b then return end
    local credit=a or b
    if credit~=nil and (not positive(credit) or credit~=floor(credit) or spec[2] and credit~=spec[2]) then return end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    if q.status=="In log" and (ready==false or ready==0) and have==0 then
        return spec[4]
    elseif q.status=="Turn in" and (ready==true or ready==1) and have==1
        and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1425)
        and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==spec[5])
        and (not validName(q.journeyDialogActor) or q.journeyDialogActor==spec[5]) then
        return ("Bring %s to %s in Revantusk Village."):format(spec[3],spec[5])
    end
end

-- Feralas handoffs can reuse an item across different quests and NPCs.
-- Match the held quest and completed native row, not the bag.
local feralasItemHandoffs={
    [2871]={9248,"the Mysterious Relic",1444,"Vestia Moonspear","Feathermoon Stronghold"},
    [3791]={11040,"10 Morrowgrain",1444,"Quintis Jonespyre","Feathermoon Stronghold",nil,nil,10},
    [92858]={254692,"the Staff of Ohk'zi",1444,"Latronicus Moonspear","Feathermoon Stronghold"},
    [2869]={9247,"10 Hatecrest Naga Scales",1444,"Latronicus Moonspear","Feathermoon Stronghold",nil,nil,10},
    [2870]={9248,"the Mysterious Relic",1444,"Latronicus Moonspear","Feathermoon Stronghold"},
    [2942]={9306,"the Sparkling Stone and the Stave of Equinex",1444,"Troyas Moonbreeze","Feathermoon Stronghold",nil,nil,1,9307},
    [2941]={9329,"A Short Note",1446,"Curgle Cranklehop","Tanaris","Alliance",382236},
    [2943]={9331,"Feralas: A History",1444,"Troyas Moonbreeze","Feathermoon Stronghold","Alliance",382145},
    [3122]={9628,"Neeru's Herb Pouch",1444,"Witch Doctor Uzer'i","Feralas","Horde",382317},
    [2978]={9370,"the Gordunni Scroll",1444,"Rok Orhan","Camp Mojache","Horde",382289},
    [3002]={9371,"the Gordunni Orb",1454,"Uthel'nay","Orgrimmar","Horde",382397},
    [4127]={11462,"the Discarded Knife",1444,"Ginro Hearthkindle","Feathermoon Stronghold"},
    [4129]={11462,"the Discarded Knife",1444,"Quintis Jonespyre","Feathermoon Stronghold"},
    [4267]={11466,"Raschal's Report",1457,"Gracina Spiritmight","Darnassus"},
}
local function heldFeralasItemHandoff(q)
    local id=q.id
    local spec=feralasItemHandoffs[id]
    if not spec or not q.held or q.status~="Turn in"
        or safe(UnitFactionGroup,"player")~=(spec[6] or "Alliance") or not exactVisibleProgressHold(id)
        or safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local map=safe(Q and Q.GetQuestUiMapID,id,false)
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    if (map~=1444 and map~=spec[3]) or outdoor(1444)~=1444 or (ready~=true and ready~=1)
        or (positive(q.journeyTurnInMap) and q.journeyTurnInMap~=spec[3])
        or (validName(q.journeyTurnInActor) and q.journeyTurnInActor~=spec[4])
        or (validName(q.journeyDialogActor) and q.journeyDialogActor~=spec[4]) then return end
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if not plain(rows) or type(rows)~="table" or #rows~=(spec[9] and 2 or 1) then return end
    local first,second
    for _,row in ipairs(rows) do
        local item,have,need=heldItemProgressIdentity(id,row)
        if spec[7] then
            local x,y=field(row,"objectiveID"),field(row,"objectiveId")
            if (x~=nil and x~=spec[7]) or (y~=nil and y~=spec[7]) then return end
        end
        if not have or have~=need or field(row,"finished")~=true then return end
        if item==spec[1] and need==(spec[8] or 1) and not first then
            first=true
        elseif item==spec[9] and need==1 and not second then
            second=true
        else
            return
        end
    end
    if first and (not spec[9] or second) then
        return ("Bring %s to %s in %s."):format(spec[2],spec[4],spec[5])
    end
end

-- These native Feathermoon quests have no objectives beyond speaking
-- to the recorded NPC. Never replace a different live quest or its pin.
local feathermoonDialogueActors={
    [2867]="Shandris Feathermoon",[3130]="Latronicus Moonspear",
    [4124]="Ginro Hearthkindle",[4130]="Ginro Hearthkindle",[4266]="Shandris Feathermoon",
    [3787]="Quintis Jonespyre",[3788]="Quintis Jonespyre",
}
local function heldFeathermoonDialogue(q)
    local id=q.id
    local actor=feathermoonDialogueActors[id]
    if not actor or not q.held or q.status~="Turn in" or not exactVisibleProgressHold(id)
        or safe(UnitFactionGroup,"player")~="Alliance" or safe(Q and Q.IsFailed,id)==true
        or safe(Q and Q.IsQuestDisabledForSession,id)==true then return end
    local locale=safe(GetLocale)
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    if (locale~="enUS" and locale~="enGB") or (ready~=true and ready~=1)
        or safe(Q and Q.GetQuestUiMapID,id,false)~=1444 or outdoor(1444)~=1444
        or (positive(q.journeyTurnInMap) and q.journeyTurnInMap~=1444)
        or (validName(q.journeyTurnInActor) and q.journeyTurnInActor~=actor)
        or (validName(q.journeyDialogActor) and q.journeyDialogActor~=actor) then return end
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if not plain(rows) or rows~=nil and (type(rows)~="table" or next(rows)) then return end
    local records=AT.ForeverSupplementalTurnInReferences and AT.ForeverSupplementalTurnInReferences[id]
    local r=type(records)=="table" and #records==1 and records[1]
    if not r or r[1]~=1444 or r[4]~=1 or r[6]~=1 or r[7]~=actor then return end
    return (id==2867 and "Report your findings to " or "Speak to ")..actor.." in Feathermoon Stronghold."
end

-- Native quest details distinguish the item's collection and use from
-- the subsequent object hand-in, and the hive rescue from its report.
local function heldFeralasPhase(q)
    local id=q.id
    if id~=2879 and id~=4265 or not q.held or not exactVisibleProgressHold(id)
        or safe(UnitFactionGroup,"player")~="Alliance" or safe(Q and Q.IsFailed,id)==true
        or safe(Q and Q.IsQuestDisabledForSession,id)==true
        or safe(Q and Q.GetQuestUiMapID,id,false)~=1444 or outdoor(1444)~=1444 then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    local turnIn=q.status=="Turn in" and (ready==true or ready==1)
    local pending=q.status=="In log" and (ready==false or ready==0)
    if not turnIn and not pending then return end
    local actor=id==2879 and "Equinex Monolith" or "Ginro Hearthkindle"
    if (positive(q.journeyTurnInMap) and q.journeyTurnInMap~=1444)
        or (validName(q.journeyTurnInActor) and q.journeyTurnInActor~=actor)
        or (validName(q.journeyDialogActor) and q.journeyDialogActor~=actor) then return end
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if not plain(rows) then return end
    if id==2879 then
        if type(rows)~="table" or #rows~=1 then return end
        local row=rows[1]
        local item,have,need=heldItemProgressIdentity(id,row)
        local a,b=field(row,"objectiveID"),field(row,"objectiveId")
        if item~=9306 or need~=1 or (a~=nil and a~=382181)
            or (b~=nil and b~=382181) then return end
        if turnIn and have==1 then
            return "Use the energized Stave of Equinex to unlock the Equinex Monolith in the Ruins of Ravenwind."
        elseif pending and have==0 then
            return "Collect the essences of Samha, Imbel, Byltan, and Lahassa in the Ruins of Ravenwind. Use Troyas' Stave beside the Equinex Monolith."
        end
        return
    end
    if rows~=nil and (type(rows)~="table" or #rows>1) then return end
    if rows and next(rows) then
        local row=rows[1]
        if field(row,"type")~="event" or field(row,"finished")~=turnIn then return end
    end
    if turnIn then return "Report Raschal's rescue to Ginro Hearthkindle in Feathermoon Stronghold." end
    return "Free Raschal from his pod in the Zukk'ash hive in Feralas."
end

-- Natural Materials has four independently counted drops. The 71139
-- quest text identifies creature families, not exact corpse probabilities.
do
local naturalMaterials={
    {382280,9590,2,"Splintered Log","Feralas treants"},
    {382281,9589,6,"Encrusted Minerals","mountain giants or faerie dragons"},
    {382282,9591,20,"Resilient Sinew","Hinterlands owlbeasts or Feralas hippogryphs"},
    {382283,9592,40,"Metallic Fragments","treants, giants, faerie dragons, owlbeasts, hippogryphs"},
}
function AT.GetHeldNaturalMaterialsAction(q)
    local id=q.id
    local actor="Witch Doctor Uzer'i"
    if id~=3128 or not q.held or not exactVisibleProgressHold(id)
        or safe(UnitFactionGroup,"player")~="Horde" or safe(Q and Q.IsFailed,id)==true
        or safe(Q and Q.IsQuestDisabledForSession,id)==true
        or safe(Q and Q.GetQuestUiMapID,id,false)~=1444 or outdoor(1444)~=1444
        or (positive(q.journeyTurnInMap) and q.journeyTurnInMap~=1444)
        or (validName(q.journeyTurnInActor) and q.journeyTurnInActor~=actor)
        or (validName(q.journeyDialogActor) and q.journeyDialogActor~=actor) then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    local pending=q.status=="In log" and (ready==false or ready==0)
    local turnIn=q.status=="Turn in" and (ready==true or ready==1)
    if not pending and not turnIn then return end
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if not plain(rows) or type(rows)~="table" or #rows~=4 then return end
    local progress={}
    for _,row in ipairs(rows) do
        if not plain(row) or type(row)~="table" or field(row,"type")~="item" then return end
        local match
        for i,spec in ipairs(naturalMaterials) do
            if exactWorkCredit(row,{spec[1],spec[2],spec[4]},yetiItemFields,false,spec[3]) then match=i;break end
        end
        if not match or progress[match]~=nil then return end
        local have,need,done=field(row,"numFulfilled"),field(row,"numRequired"),field(row,"finished")
        if need~=naturalMaterials[match][3] or not number(have) or have~=floor(have)
            or have<0 or have>need or done~=(have==need) then return end
        progress[match]=have
    end
    local remaining={}
    for i,spec in ipairs(naturalMaterials) do
        if progress[i]<spec[3] then
            remaining[#remaining+1]=("%s (%d/%d): %s"):format(spec[4],progress[i],spec[3],spec[5])
        end
    end
    if pending and #remaining>0 then return table.concat(remaining,"; ").."." end
    if turnIn and #remaining==0 then return "Take all four materials to Witch Doctor Uzer'i in Camp Mojache." end
end
end

-- Each of Rhapsody's three ingredients has a separate native item counter.
-- A mixed-zone quest must not send the player back for ingredients they have.
do
local ingredients={
    {6257,"Roc Gizzard","rocs in Tanaris"},
    {6259,"Groddoc Liver","groddoc apes in Feralas"},
    {6258,"Ironfur Liver","Ironfur bears in Feralas",381435},
}
local function matchIngredient(row,have,ingredient,required)
    local witnessed=false
    for _,key in ipairs(yetiItemFields) do
        local v=row[key]
        if not plain(v) or v~=nil and v~=ingredient[1] then return false end
        witnessed=witnessed or v~=nil
    end
    local id,alias=row.objectiveID,row.objectiveId
    if not plain(id) or not plain(alias) or id~=nil and alias~=nil and id~=alias then return false end
    id=id or alias
    if id~=nil and (not positive(id) or id~=floor(id)
        or ingredient[4] and id~=ingredient[4] or id==381435 and not ingredient[4]) then return false end
    witnessed=witnessed or ingredient[4]~=nil and id==ingredient[4]
    if not plain(row.text) then return false end
    if validName(row.text) then
        local label,got,need=row.text:match("^(.-)%s*:%s*(%d+)%s*/%s*(%d+)%s*$")
        if label and (label~=ingredient[2] or tonumber(got)~=have or tonumber(need)~=required) then return false end
        if not label and row.text~=ingredient[2] then return false end
        witnessed=true
    end
    return witnessed
end
function AT.GetHeldKocktailAction(q)
    local id,actor=q.id,"Rhapsody Shindigger"
    if id~=1452 or not q.held or not exactVisibleProgressHold(id)
        or safe(UnitFactionGroup,"player")~="Alliance"
        or safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    local pending=q.status=="In log" and (ready==false or ready==0)
    local turnIn=q.status=="Turn in" and (ready==true or ready==1)
    if not pending and not turnIn then return end
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if not plain(rows) or type(rows)~="table" or #rows~=3 then return end
    local counts={}
    for _,row in ipairs(rows) do
        if not plain(row) or type(row)~="table" or field(row,"type")~="item" then return end
        local have,need,done=field(row,"numFulfilled"),field(row,"numRequired"),field(row,"finished")
        if not number(have) or have~=floor(have) or have<0 or have>3 or need~=3 or done~=(have==3) then return end
        local index
        for i,v in ipairs(ingredients) do
            if matchIngredient(row,have,v,3) then
                if index then return end
                index=i
            end
        end
        if not index or counts[index]~=nil then return end
        counts[index]=have
    end
    local parts={}
    for i,v in ipairs(ingredients) do
        if counts[i]<3 then parts[#parts+1]=("%s (%d/3): %s"):format(v[2],counts[i],v[3]) end
    end
    if pending and #parts>0 then return table.concat(parts,"; ").."." end
    if turnIn and #parts==0 and safe(Q and Q.GetQuestUiMapID,id,false)==1425 and outdoor(1425)==1425
        and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1425)
        and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor)
        and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor) then
        local refs=AT.ForeverSupplementalTurnInReferences and AT.ForeverSupplementalTurnInReferences[id]
        local r=refs and #refs==1 and refs[1]
        if r and r[1]==1425 and r[4]==1 and r[5]==5634 and r[6]==1 and r[7]==actor then
            return "Return all three ingredients to Rhapsody Shindigger in the Hinterlands."
        end
    end
end

-- Native item groups for the original Bloodmage quests and their repeatable
-- versions. Counts come from each exact quest, not a shared per-item total.
AT.GetHeldBloodmageIngredientAction=(function()
local bloodmageSource={
    [8391]={8391,"Snickerfang Jowl","Starving Snickerfang or Snickerfang Hyena"},
    [8392]={8392,"Blasted Boar Lung","Ashmane Boar"},
    [8393]={8393,"Scorpok Pincer","Scorpok Stinger"},
    [8394]={8394,"Basilisk Brain","Redstone Basilisk or Redstone Crystalhide"},
    [8396]={8396,"Vulture Gizzard","Black Slayer"},
}
return function(q)
    local id=q.id
    local drazial=id>=2581 and id<=2586 and id==floor(id)
    local lynnore=id>=2601 and id<=2604 and id==floor(id)
    if not (drazial or lynnore) or not q.held or not exactVisibleProgressHold(id)
        or safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true then return end
    local side,locale=safe(UnitFactionGroup,"player"),safe(GetLocale)
    if (side~="Alliance" and side~="Horde") or (locale~="enUS" and locale~="enGB") then return end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    local pending=q.status=="In log" and (ready==false or ready==0)
    local turnIn=q.status=="Turn in" and (ready==true or ready==1)
    if not pending and not turnIn then return end
    local data=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[id]
    local recipe=data and data[10]
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if not plain(rows) or type(rows)~="table" or not recipe
        or #recipe~=(drazial and 3 or 2) or #rows~=#recipe then return end
    local counts={}
    for _,row in ipairs(rows) do
        if not plain(row) or type(row)~="table" or field(row,"type")~="item" then return end
        local have,need,done=field(row,"numFulfilled"),field(row,"numRequired"),field(row,"finished")
        if not positive(need) or need~=floor(need) or not number(have) or have~=floor(have)
            or have<0 or have>need or done~=(have==need) then return end
        local match
        for _,r in ipairs(recipe) do
            local v=bloodmageSource[r[2]]
            if r[1]~=2 or not v then return end
            if r[3]==need and matchIngredient(row,have,v,need) then
                if match then return end
                match=r[2]
            end
        end
        if not match or counts[match]~=nil then return end
        counts[match]=have
    end
    local parts={}
    for _,r in ipairs(recipe) do
        local v=bloodmageSource[r[2]]
        local have=counts[r[2]]
        if have==nil then return end
        if have<r[3] then parts[#parts+1]=("%s (%d/%d): %s"):format(v[2],have,r[3],v[3]) end
    end
    if pending and #parts>0 then return table.concat(parts,"; ").."." end
    local actor=drazial and "Bloodmage Drazial" or "Bloodmage Lynnore"
    local npc=drazial and 7505 or 7506
    if turnIn and #parts==0 and safe(Q and Q.GetQuestUiMapID,id,false)==1419 and outdoor(1419)==1419
        and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1419)
        and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor)
        and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor) then
        local refs=AT.ForeverATTQuestNPCReferences and AT.ForeverATTQuestNPCReferences[id]
        local r=refs and #refs==1 and refs[1]
        if r and r[1]==1419 and r[4]==1 and r[5]==npc and r[6]==0 and r[7]==actor then
            return "Bring the collected ingredients to "..actor.." in the Blasted Lands."
        end
    end
end
end)()

-- Exact native collection steps in Un'Goro and Stranglethorn. These
-- source and turn-in names do not authorize a new pin or drop chance.
AT.GetHeldVerifiedCollectionAction=(function()
local function greenHills(chapter,ids,labels)
    local name="Green Hills of Stranglethorn - "
    local rows={}
    for i,id in ipairs(ids) do
        rows[i]={id,name..(chapter and ("Page "..labels[i]) or labels[i]),nil,nil,1}
    end
    return {map=1434,actor="Barnil Stonepot",npc=716,rows=rows,labels=labels,
        pendingPrefix=chapter and "Missing pages: " or "Missing chapters: ",
        readyText=chapter
            and ("Bring the pages for "..chapter.." to Barnil Stonepot at Nesingwary's Expedition.")
            or "Bring all four completed chapters to Barnil Stonepot at Nesingwary's Expedition."}
end
local wildRecipes={
    {{8173,"Thick Armor Kit",6},{8153,"Wildvine",1}},
    {{8189,"Turtle Scale Breastplate",2},{8187,"Turtle Scale Gloves",2},{8153,"Wildvine",1}},
    {{8175,"Nightscape Tunic",2},{8176,"Nightscape Headband",2},{8153,"Wildvine",1}},
    {{8193,"Nightscape Pants",2},{8197,"Nightscape Boots",2},{8153,"Wildvine",2}},
    {{8191,"Turtle Scale Helm",2},{8198,"Turtle Scale Bracers",2},{8153,"Wildvine",2}},
}
local function wildLeather(a,recipe)
    local rows={}
    for i,r in ipairs(recipe) do
        rows[i]={r[1],r[2],r[1]==8153 and "for example, Skullsplitter Warriors or Axe Throwers in Stranglethorn Vale"
            or "Leatherworking or trade",nil,r[3]}
    end
    return {map=1444,alliance=a,horde=not a,actor=a and "Pratt McGrubben" or "Jangdor Swiftstrider",
        npc=a and 7852 or 7854,observedTurnInFaction=a and 1 or 2,supplemental=a,rows=rows,
        readyText=a and "Bring the requested armor and Wildvine to Pratt McGrubben in Feathermoon Stronghold."
            or "Bring the requested armor and Wildvine to Jangdor Swiftstrider in Camp Mojache."}
end
local crafting="Leatherworking or trade"
local dragonscale={{8203,"Tough Scorpid Breastplate",crafting,nil,2},
    {8204,"Tough Scorpid Gloves",crafting,nil,2},{8165,"Worn Dragonscale",nil,nil,10}}
local elemental={{7077,"Heart of Fire",nil,nil,2},{7079,"Globe of Water",nil,nil,2},
    {7075,"Core of Earth",nil,nil,2},{7081,"Breath of Wind",nil,nil,2}}
local tribal={{8211,"Wild Leather Vest",crafting,nil,1},{8214,"Wild Leather Helmet",crafting,nil,1}}
local function specialization(map,npc,actor,zone,side,school,rows)
    return {map=map,npc=npc,actor=actor,alliance=side==1,horde=side==2,
        observedTurnInFaction=side,supplemental=true,specialization=true,rows=rows,
        readyText="Bring the materials to "..actor.." in "..zone..". Turning in this quest chooses "
            ..school.." Leatherworking over the other specializations."}
end
local facts={
    [5141]=specialization(1447,7866,"Peter Galen","Azshara",1,"Dragonscale",dragonscale),
    [5143]=specialization(1444,7870,"Caryssia Moonhunter","Feralas",1,"Tribal",tribal),
    [5144]=specialization(1427,7868,"Sarah Tanner","Searing Gorge",1,"Elemental",elemental),
    [5145]=specialization(1418,7867,"Thorkaf Dragoneye","the Badlands",2,"Dragonscale",dragonscale),
    [5146]=specialization(1417,7869,"Brumn Winterhoof","Arathi Highlands",2,"Elemental",elemental),
    [5148]=specialization(1434,7871,"Se'Jib","Stranglethorn Vale",2,"Tribal",tribal),
    [338]=greenHills(nil,{2756,2757,2758,2759},{"Chapter I","Chapter II","Chapter III","Chapter IV"}),
    [339]=greenHills("Chapter I",{2725,2728,2730,2732},{1,4,6,8}),
    [340]=greenHills("Chapter II",{2734,2735,2738,2740},{10,11,14,16}),
    [341]=greenHills("Chapter III",{2742,2744,2745,2748},{18,20,21,24}),
    [342]=greenHills("Chapter IV",{2749,2750,2751},{25,26,27}),
    [570]={map=1434,horde=true,actor="Far Seer Mok'thardin",npc=2465,
        readyText="Bring the claw and fang collection to Far Seer Mok'thardin at Grom'gol Base Camp.",rows={
        {3838,"Shadowmaw Claw","Shadowmaw Panther or Elder Shadowmaw Panther",nil,8},
        {3839,"Pristine Tigress Fang","Stranglethorn Tigress",nil,1},
    }},
    [584]={map=1434,horde=true,actor="Bubbling Cauldron",
        nativeHandoff="bubbling cauldron at the Grom'gol Base Camp",
        readyText="Bring both heads to the Bubbling Cauldron at Grom'gol Base Camp.",rows={
        {3904,"Gan'zulah's Head","Gan'zulah in Zul'Kunda",nil,1},
        {3905,"Nezzliok's Head","Nezzliok the Dire in Zul'Kunda",nil,1},
    }},
    [515]={map=1424,horde=true,actor="Apothecary Lydon",npc=2216,observedTurnInFaction=2,
        readyText="Bring the ingredients to Apothecary Lydon in Tarren Mill.",rows={
        {3508,"Mudsnout Mixture","quest supplies from Master Apothecary Faranell",nil,1},
        {3388,"Lesser Troll's Blood Elixir","Alchemy or trade",nil,1},
        {3509,"Daggerspine Scale","Daggerspine nagas along the Hillsbrad coast",nil,5},
        {3510,"Torn Fin Eye","Torn Fin murlocs along the Hillsbrad coast",nil,5},
    }},
    [565]={map=1424,alliance=true,actor="Bartolo Ginsetti",npc=2438,observedTurnInFaction=1,
        readyText="Bring the materials to Bartolo Ginsetti in Southshore.",rows={
        {2997,"Bolt of Woolen Cloth","Tailoring or trade",nil,1},
        {2321,"Fine Thread","trade supplies",nil,1},
        {3719,"Hillman's Cloak","Leatherworking or trade",nil,1},
        {3720,"Yeti Fur","Cave Yetis and Ferocious Yetis in Hillsbrad",nil,10},
    }},
    [685]={map=1417,alliance=true,actor="Captain Nials",npc=2700,observedTurnInFaction=1,
        readyText="Bring both heads to Captain Nials at Refuge Pointe.",rows={
        {4516,"Otto's Head","Otto at Stromgarde Keep",nil,1},
        {4517,"Falconcrest's Head","Lord Falconcrest at Stromgarde Keep",nil,1},
    }},
    [691]={map=1417,alliance=true,actor="Apprentice Kryten",npc=2788,observedTurnInFaction=1,
        readyText="Bring the troll items to Apprentice Kryten at Refuge Pointe.",rows={
        {4503,"Witherbark Tusk","Witherbark trolls in Arathi Highlands",nil,10},
        {4522,"Witherbark Medicine Pouch","Witherbark Witch Doctor",nil,4},
        {5040,"Shadow Hunter Knife","Witherbark Shadow Hunter",nil,1},
    }},
    [692]={map=1418,actor="Theldurin the Lost",npc=2785,observedTurnInFaction=0,
        readyText="Bring all three scroll fragments to Theldurin the Lost in the Badlands.",rows={
        {4518,"Torn Scroll Fragment","Enraged Rock Elementals in the Badlands",nil,1},
        {4519,"Crumpled Scroll Fragment","Enraged Rock Elementals in the Badlands",nil,1},
        {4520,"Singed Scroll Fragment","Enraged Rock Elementals in the Badlands",nil,1},
    }},
    [609]={map=1434,actor='"Sea Wolf" MacKinley',npc=2501,
        readyText='Bring the three items to "Sea Wolf" MacKinley in Booty Bay.',rows={
        {3924,"Maury's Clubbed Foot",'Maury "Club Foot" Wilkins',nil,1},
        {3925,"Jon-Jon's Golden Spyglass","Jon-Jon the Crow",nil,1},
        {3926,"Chucky's Huge Ring",'Chucky "Ten Thumbs"',nil,1},
    }},
    [736]={map=1458,horde=true,actor="Keeper Bel'dugur",npc=2934,
        readyText="Bring the three relics to Keeper Bel'dugur in the Undercity.",rows={
        {4646,"Star of Xil'yeh","Grel'borg the Miser",nil,1},
        {4641,"Hand of Dagun","Dagun the Ravenous",nil,1},
        {4644,"The Legacy Heart","Mogh the Undying",nil,1},
    }},
    [1164]={map=1458,horde=true,actor="Genavie Callow",npc=4486,observedTurnInFaction=2,
        readyText="Bring all three heads to Genavie Callow in the Undercity.",rows={
        {5830,"Kenata's Head","Kenata Dabyrie",nil,1},
        {5832,"Marcel's Head","Marcel Dabyrie",nil,1},
        {5831,"Fardel's Head","Fardel Dabyrie",nil,1},
    }},
    [2258]={map=1418,horde=true,actor="Jarkal Mossmeld",npc=6868,observedTurnInFaction=2,
        readyText="Bring the reagents to Jarkal Mossmeld in Kargath.",rows={
        {7847,"Buzzard Gizzard","Buzzards in the Badlands",nil,5},
        {7846,"Crag Coyote Fang","Crag Coyotes in the Badlands",nil,10},
        {7848,"Rock Elemental Shard","Rock Elementals in the Badlands",nil,5},
    }},
    [6610]={map=1446,actor="Dirge Quikcleave",npc=8125,observedTurnInFaction=0,
        readyText="Bring all three ingredients to Dirge Quikcleave in Gadgetzan.",rows={
        {12207,"Giant Egg","large birds such as Tanaris rocs",nil,12},
        {7974,"Zesty Clam Meat","clams",nil,10},
        {8932,"Alterac Swiss","a cheese vendor",nil,20},
    }},
    [1104]={map=1441,actor="Fizzle Brassbolts",npc=4454,observedTurnInFaction=0,
        readyText="Bring the collected materials to Fizzle Brassbolts in the Shimmering Flats.",rows={
        {5794,"Salty Scorpid Venom","Scorpid Terrors or Scorpid Reavers in the Shimmering Flats",nil,6},
    }},
    [1105]={map=1441,actor="Wizzle Brassbolts",npc=4453,observedTurnInFaction=0,
        readyText="Bring the collected materials to Wizzle Brassbolts in the Shimmering Flats.",rows={
        {5795,"Hardened Tortoise Shell","Sparkleshell tortoises, snappers or borers in the Shimmering Flats",nil,9},
    }},
    [1107]={map=1441,actor="Wizzle Brassbolts",npc=4453,observedTurnInFaction=0,
        readyText="Bring the fins to Wizzle Brassbolts in the Shimmering Flats.",rows={
        {5796,"Encrusted Tail Fin","elite Saltscale naga off the coast of Stranglethorn Vale",nil,10},
    }},
    [1108]={map=1418,actor="Martek the Exiled",npc=4618,observedTurnInFaction=0,
        readyText="Bring the flakes to Martek the Exiled in the Badlands.",rows={
        {5797,"Indurium Flake","Stonevault Bonesnappers or Stonevault Shamans in the Badlands",nil,10},
    }},
    [1110]={map=1441,actor="Kravel Koalbeard",npc=4452,observedTurnInFaction=0,
        readyText="Bring the collected materials to Kravel Koalbeard in the Shimmering Flats.",rows={
        {5798,"Rocket Car Parts","Rocket Car Rubble around the Shimmering Flats raceway",nil,30},
    }},
    [1116]={map=1434,actor="Krazek",npc=773,observedTurnInFaction=0,
        readyText="Bring the Dream Dust to Krazek in Booty Bay.",rows={
        {5803,"Speck of Dream Dust","Adolescent Whelps or Dreaming Whelps in the Swamp of Sorrows",nil,10},
    }},
    [1135]={map=1445,alliance=true,actor="Fiora Longears",npc=4456,observedTurnInFaction=1,nativeReference=true,
        readyText="Bring the venom sacs to Fiora Longears in Theramore.",rows={
        {5809,"Highperch Venom Sac","Highperch Patriarchs in Thousand Needles",nil,10},
    }},
    [1141]={map=1439,alliance=true,actor="Gubber Blump",npc=10216,observedTurnInFaction=1,
        readyText="Bring the grouper to Gubber Blump in Auberdine.",rows={
        {12238,"Darkshore Grouper","fish off Auberdine in Darkshore",nil,6},
    }},
    [1148]={map=1413,horde=true,actor="Korran",npc=3428,observedTurnInFaction=2,
        readyText="Bring the silithid parts to Korran at the Crossroads in the Barrens.",rows={
        {5855,"Silithid Heart","Silithid Searcher or Silithid Hive Drone in southeastern Thousand Needles",nil,1},
        {5854,"Silithid Talon","Silithids in southeastern Thousand Needles",nil,5},
        {5853,"Intact Silithid Carapace","Silithids in southeastern Thousand Needles",nil,3},
    }},
    [1153]={map=1413,horde=true,actor="Tatternack Steelforge",npc=3433,observedTurnInFaction=2,
        readyText="Bring the ore sample to Tatternack Steelforge at Camp Taurajo.",rows={
        {5842,"Unrefined Ore Sample","Gravelsnout Diggers or Surveyors in Thousand Needles",nil,1},
    }},
    [1177]={map=1445,actor="Mudcrush Durtfeet",npc=4503,observedTurnInFaction=0,
        readyText="Bring the heads to Mudcrush Durtfeet in northern Dustwallow Marsh.",rows={
        {5847,"Mirefin Head","Mirefin murlocs in Dustwallow Marsh",nil,12},
    }},
    [1202]={map=1445,horde=true,actor="Nazeer Bloodpike",npc=4791,observedTurnInFaction=2,
        readyText="Bring the documents to Nazeer Bloodpike in Brackenwall Village.",rows={
        {5882,"Captain's Documents","Captain's Footlocker at the Theramore docks",nil,1},
    }},
    [1205]={map=1456,horde=true,actor="Melor Stonehoof",npc=3441,observedTurnInFaction=2,
        readyText="Bring Deadmire's Tooth to Melor Stonehoof in Thunder Bluff.",rows={
        {5945,"Deadmire's Tooth","Deadmire in Dustwallow Marsh",nil,1},
    }},
    [1206]={map=1445,actor='"Swamp Eye" Jarl',npc=4792,observedTurnInFaction=0,
        readyText="Bring the eyes to Swamp Eye Jarl at Swamplight Manor.",rows={
        {5884,"Unpopped Darkmist Eye","Darkmist spiders in northern Dustwallow Marsh",nil,40},
    }},
    [1218]={map=1445,actor='"Swamp Eye" Jarl',npc=4792,observedTurnInFaction=0,
        readyText="Bring the spices to Swamp Eye Jarl at Swamplight Manor.",rows={
        {3713,"Soothing Spices","bring spices, not frog legs",nil,3},
    }},
    [914]={map=1456,actor="Nara Wildmane",npc=5770,horde=true,fang=true,observedTurnInFaction=2,
        readyText="Bring all four gems to Nara Wildmane in Thunder Bluff.",rows={
        {9738,"Gem of Cobrahn","defeat Lord Cobrahn in Wailing Caverns",nil,1},
        {9739,"Gem of Anacondra","defeat Lady Anacondra in Wailing Caverns",nil,1},
        {9740,"Gem of Pythas","defeat Lord Pythas in Wailing Caverns",nil,1},
        {9741,"Gem of Serpentis","defeat Lord Serpentis in Wailing Caverns",nil,1},
    }},
    [1100]={map=1444,actor="Falfindel Waywarder",npc=4048,alliance=true,supplemental=true,observedTurnInFaction=1,
        readyText="Bring the journal to Falfindel Waywarder at Thalanaar in Feralas. Ask about The Crone of the Kraul after turning it in.",rows={
        {5790,"Lonebrow's Journal",nil,nil,1},
    }},
    [1101]={map=1444,actor="Falfindel Waywarder",npc=4048,alliance=true,rfk=true,supplemental=true,observedTurnInFaction=1,
        readyText="Bring the medallion to Falfindel Waywarder at Thalanaar in Feralas.",rows={
        {5792,"Razorflank's Medallion","defeat Charlga Razorflank in Razorfen Kraul",nil,1},
    }},
    [1102]={map=1456,actor="Auld Stonespire",npc=4451,horde=true,rfk=true,observedTurnInFaction=2,
        readyText="Bring Razorflank's heart to Auld Stonespire in Thunder Bluff.",rows={
        {5793,"Razorflank's Heart","defeat Charlga Razorflank in Razorfen Kraul",nil,1},
    }},
    [1142]={map=1457,actor="Treshala Fallowbrook",npc=4521,alliance=true,rfk=true,supplemental=true,observedTurnInFaction=1,
        readyText="Bring the pendant to Treshala Fallowbrook in Darnassus.",rows={
        {5825,"Treshala's Pendant","recover it from the attackers in Razorfen Kraul",nil,1},
    }},
    [1221]={map=1413,actor="Mebok Mizzyrix",npc=3446,observedTurnInFaction=0,
        readyText="Bring the tubers, crate and command stick to Mebok Mizzyrix in Ratchet.",rows={
        {5876,"Blueleaf Tuber",nil,nil,6},
        {5880,"Crate With Holes",nil,nil,1},
        {5897,"Snufflenose Owner's Manual",nil,nil,1},
        {6684,"Snufflenose Command Stick",nil,nil,1},
    }},
    [6161]={map=1443,actor="Rackmore's Chest",objectHandoff=177786,
        readyText="Use both keys to open Rackmore's Chest in Desolace.",rows={
        {15878,"Rackmore's Silver Key","Drysnap Pincer or Drysnap Crawler",nil,1},
        {15881,"Rackmore's Golden Key","Slitherblade Oracle or Slitherblade Myrmidon",nil,1},
    }},
    [4284]={actor="J.D. Collie",npc=9117,place="Marshal's Refuge",items="four sets of Power Crystals",rows={
        {11186,"Red Power Crystal","Un'Goro Crater",nil,7},
        {11184,"Blue Power Crystal","blue crystal deposits in Un'Goro Crater",383625,7},
        {11188,"Yellow Power Crystal","Un'Goro Crater",nil,7},
        {11185,"Green Power Crystal","Un'Goro Crater",nil,7},
    }},
    [4496]={map=1446,actor="Alchemist Pestlezugg",npc=5594,observedTurnInFaction=0,
        readyText="Bring the Gorishi gland and soil samples to Alchemist Pestlezugg in Gadgetzan.",rows={
        {11837,"Gorishi Scent Gland","Gorishi silithids in the Un'Goro hive",nil,1},
        {11018,"Un'Goro Soil","soil piles or creature drops in Un'Goro Crater",nil,5},
    }},
    [4503]={map=1449,actor="Shizzle",npc=9998,observedTurnInFaction=0,
        readyText="Bring both sets of scales to Shizzle at Marshal's Refuge.",rows={
        {11830,"Webbed Diemetradon Scale","Young Diemetradons, Diemetradons and Elder Diemetradons in Un'Goro",nil,8},
        {11831,"Webbed Pterrordax Scale","Pterrordaxes and Frenzied Pterrordaxes in Un'Goro",nil,8},
    }},
    [4289]={actor="Torwa Pathfinder",npc=9619,place="the Un'Goro Crater entrance",items="three kinds of pelts",rows={
        {11478,"Un'Goro Gorilla Pelt","Un'Goro Gorilla",nil,2},
        {11479,"Un'Goro Stomper Pelt","Un'Goro Stomper",nil,2},
        {11480,"Un'Goro Thunderer Pelt","Un'Goro Thunderer",nil,2},
    }},
}
for i,r in ipairs(wildRecipes) do facts[2847+i]=wildLeather(true,r);facts[2854+i]=wildLeather(false,r) end
local function recordedCollectionHandoff(id,f)
    local source
    if f.supplemental then source=AT.ForeverSupplementalTurnInReferences
    elseif f.nativeReference then source=AT.ForeverATTQuestNPCReferences
    else source=AT.ObservedQuestTurnIns end
    local refs=source and source[id]
    local r=refs and #refs==1 and refs[1]
    return r and r[1]==f.map and r[4]==1 and r[5]==f.npc
        and r[6]==f.observedTurnInFaction and r[7]==f.actor
end
function AT.GetHeldWildLeatherMap(id)
    local f=facts[id]
    if not f or not f.supplemental or f.specialization or safe(UnitFactionGroup,"player")~="Alliance"
        or not exactVisibleProgressHold(id) or safe(IsInInstance)~=false
        or safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true
        or safe(Q and Q.GetQuestUiMapID,id,false)~=1444 or outdoor(1444)~=1444
        or not recordedCollectionHandoff(id,f) then return end
    return f.map
end
function AT.GetHeldLeatherSpecializationMap(id)
    local f=facts[id]
    if not f or not f.specialization or safe(UnitFactionGroup,"player")~=(f.alliance and "Alliance" or "Horde")
        or not exactVisibleProgressHold(id) or safe(IsInInstance)~=false
        or safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true
        or safe(Q and Q.GetQuestUiMapID,id,false)~=f.map or outdoor(f.map)~=f.map
        or not recordedCollectionHandoff(id,f) then return end
    return f.map
end
local function collectionEvidence(id,f)
    if not f or (f.horde and safe(UnitFactionGroup,"player")~="Horde")
        or (f.alliance and safe(UnitFactionGroup,"player")~="Alliance")
        or not exactVisibleProgressHold(id) or safe(Q and Q.IsFailed,id)==true
        or safe(Q and Q.IsQuestDisabledForSession,id)==true then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if not plain(rows) or type(rows)~="table" or #rows~=#f.rows then return end
    local counts={}
    for _,row in ipairs(rows) do
        if not plain(row) or type(row)~="table" or field(row,"type")~="item" then return end
        local have,need,done=field(row,"numFulfilled"),field(row,"numRequired"),field(row,"finished")
        if not positive(need) or not number(have) or have~=floor(have) or have<0 or have>need or done~=(have==need) then return end
        local credit,alias=field(row,"objectiveID"),field(row,"objectiveId")
        local match
        for i,r in ipairs(f.rows) do
            if r[5]==need and ((credit~=383625 and alias~=383625) or r[1]==11184)
                and matchIngredient(row,have,r,need) then
                if match then return end
                match=i
            end
        end
        if not match or counts[match]~=nil then return end
        counts[match]=have
    end
    local incomplete=false
    for i,r in ipairs(f.rows) do
        if counts[i]==nil then return end
        if counts[i]<r[5] then incomplete=true end
    end
    return counts,incomplete
end
function AT.GetHeldDeadmireMap(id)
    if id~=1205 or safe(IsInInstance)~=false then return end
    local f=facts[id]
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    local logMap=safe(Q and Q.GetQuestUiMapID,id,false)
    local chartType=field(mapInfo(1456),"mapType")
    if (ready~=1 and ready~=true) or (logMap~=1445 and logMap~=1456)
        or (chartType~=2 and chartType~=3) or not recordedCollectionHandoff(id,f) then return end
    local counts,incomplete=collectionEvidence(id,f)
    if counts and not incomplete then return 1456 end
end
function AT.GetHeldRFKChainExteriorMap(id)
    if id~=1100 and id~=1101 and id~=1102 and id~=1142 then return end
    if safe(IsInInstance)~=false then return end
    local f=facts[id]
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    if (ready~=true and ready~=1) or not recordedCollectionHandoff(id,f) then return end
    local chart=safe(Q and Q.GetQuestUiMapID,id,false)
    local info=mapInfo(chart)
    local chartType=field(info,"mapType")
    local destinationType=field(mapInfo(f.map),"mapType")
    if f.map==1444 and destinationType~=3
        or f.map~=1444 and destinationType~=2 and destinationType~=3 then return end
    local validChart=chart==f.map or id==1100 and chart==1441 and outdoor(1441)==1441
        or id~=1100 and chartType==4 and field(info,"name")=="Razorfen Kraul"
    if not validChart then return end
    local counts,incomplete=collectionEvidence(id,f)
    if counts and not incomplete then return f.map end
end
do
local uldamanHandoffs={
    [1139]={map=1455,actor="Advisor Belgrum",npc=2918,alliance=true,supplemental=true,observedTurnInFaction=1,
        rows={{5824,"Tablet of Will",nil,nil,1}}},
    [1956]={map=1445,actor="Tabetha",npc=6546,supplemental=true,observedTurnInFaction=0,
        rows={{8053,"Obsidian Power Source",nil,nil,1}}},
    [2204]={map=1455,actor="Talvash del Kissel",npc=6826,alliance=true,supplemental=true,observedTurnInFaction=1,
        rows={{7672,"Shattered Necklace Power Source",nil,nil,1}}},
}
function AT.GetHeldUldamanItemExteriorMap(id)
    local f=uldamanHandoffs[id]
    if not f or safe(IsInInstance)~=false then return end
    local faction=safe(UnitFactionGroup,"player")
    local _,_,class=safe(UnitClass,"player")
    if (faction~="Alliance" and faction~="Horde") or id==1956 and class~=8 then return end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    if (ready~=true and ready~=1) or not recordedCollectionHandoff(id,f) then return end
    local chart=safe(Q and Q.GetQuestUiMapID,id,false)
    local info=mapInfo(chart)
    local destinationType=field(mapInfo(f.map),"mapType")
    if (f.map==1445 and destinationType~=3) or (f.map==1455 and destinationType~=2 and destinationType~=3)
        or (chart~=f.map and (field(info,"mapType")~=4 or field(info,"name")~="Uldaman")) then return end
    local counts,incomplete=collectionEvidence(id,f)
    if counts and not incomplete then return f.map end
end
end
function AT.HasExactIncompleteGuideCollection(id)
    -- This positive witness is only used against an explicit native
    -- not-ready result. Unknown readiness keeps the native log fallback.
    local f=facts[id]
    if f then
        local _,incomplete=collectionEvidence(id,f)
        return incomplete==true
    end
end
return function(q)
    local id=q.id
    local f=facts[id]
    if not f or not q.held then return end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    local pending=q.status=="In log" and (ready==false or ready==0)
    local turnIn=q.status=="Turn in" and (ready==true or ready==1)
    if not pending and not turnIn then return end
    local counts=collectionEvidence(id,f)
    if not counts then return end
    local parts={}
    for i,r in ipairs(f.rows) do
        if counts[i]==nil then return end
        if counts[i]<r[5] then
            local counter=("%s (%d/%d)"):format(r[2],counts[i],r[5])
            parts[#parts+1]=f.labels and tostring(f.labels[i]) or (r[3] and (counter..": "..r[3]) or counter)
        end
    end
    local map=f.map or 1449
    local fangChart
    if f.fang then
        local chart=safe(Q and Q.GetQuestUiMapID,id,false)
        local info=mapInfo(chart)
        local kind=field(info,"mapType")
        fangChart=kind==4 and field(info,"name")=="Wailing Caverns"
            or turnIn and chart==map and (kind==2 or kind==3)
        if not fangChart then return end
        if pending and #parts==0 then
            return "All four gems collected. Check that the quest is ready before leaving Wailing Caverns."
        end
    end
    local journalChart
    if id==1100 then
        local chart=safe(Q and Q.GetQuestUiMapID,id,false)
        journalChart=chart==1441 and outdoor(1441)==1441
            or turnIn and chart==1444 and outdoor(1444)==1444
        if not journalChart then return end
        if pending and counts[1]==1 then
            return "Read Henrig Lonebrow's Journal. Wait for the quest to be ready before heading to Thalanaar."
        end
    end
    local rfkChart
    if f.rfk then
        local chart=safe(Q and Q.GetQuestUiMapID,id,false)
        local info=mapInfo(chart)
        local chartType=field(info,"mapType")
        rfkChart=chartType==4 and field(info,"name")=="Razorfen Kraul"
            or turnIn and chart==map and (chartType==2 or chartType==3)
        if not rfkChart then return end
        if pending and #parts==0 then
            return "Item collected (1/1). Check that the quest is ready before leaving Razorfen Kraul."
        end
    end
    local tuberChart
    if id==1221 then
        local chart=safe(Q and Q.GetQuestUiMapID,id,false)
        local info=mapInfo(chart)
        tuberChart=chart==1413 and outdoor(1413)==1413
            or field(info,"mapType")==4 and field(info,"name")=="Razorfen Kraul"
        if not tuberChart then return end
        if pending then
            if counts[2]<1 or counts[3]<1 or counts[4]<1 then
                local missing={}
                for i=2,4 do if counts[i]<1 then missing[#missing+1]=f.rows[i][2] end end
                return "Collect the missing gopher supplies first: "..table.concat(missing,", ").."."
            end
            if counts[1]<6 then
                return ("Blueleaf Tubers (%d/6). In Razorfen Kraul, use the crate to summon a Snufflenose Gopher and use the command stick on it to look for tubers."):format(counts[1])
            end
            return "You have 6/6 Blueleaf Tubers and the supplies. Check that the quest is ready before returning to Ratchet."
        end
    end
    if pending and #parts>0 then return (f.pendingPrefix or "")..table.concat(parts,f.labels and ", " or "; ").."." end
    local readyChart=turnIn and #parts==0 and (id==1205 and AT.GetHeldDeadmireMap(id)==map
        or id==1221 and tuberChart
        or f.rfk and rfkChart
        or id==1100 and journalChart
        or f.fang and fangChart
        or id~=1205 and id~=1221 and not f.rfk and not f.fang and safe(Q and Q.GetQuestUiMapID,id,false)==map and outdoor(map)==map)
    if readyChart
        and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==map)
        and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==f.actor)
        and (not validName(q.journeyDialogActor) or q.journeyDialogActor==f.actor) then
        -- The quest's native summary names the hand-in; the exact NPC
        -- reference confirms the actor. Use neither to create a new pin.
        if f.objectHandoff then
            -- Exact native objective and same-quest object reference.
            -- The log starts this quest; the chest, not the log, ends it.
            local summary=AT.LevelGuideObjectiveSummaries and AT.LevelGuideObjectiveSummaries[id]
            local refs=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id]
            local r=refs and #refs==1 and refs[1]
            if validName(summary) and summary:find(f.actor,1,true) and r and r[1]==map
                and r[4]==2 and r[5]==f.objectHandoff and r[6]==0
                and (r[7]=="" or r[7]==f.actor) then return f.readyText end
            return
        end
        if f.nativeHandoff then
            -- #584's starter is not its ender. Use the exact native
            -- object instruction only; another quest's object pin
            -- cannot supply a destination for this quest.
            local goal=AT.LevelGuideObjectiveSummaries and AT.LevelGuideObjectiveSummaries[id]
            if validName(goal) and goal:find(f.nativeHandoff,1,true) then return f.readyText end
            return
        end
        if f.observedTurnInFaction then
            -- Some mixed-source quests have a different starter. The
            -- exact faction-scoped quest turn-in, not the start, is proof.
            if recordedCollectionHandoff(id,f) then return f.readyText end
            return
        end
        local refs=AT.LevelGuideQuestGivers and AT.LevelGuideQuestGivers[id]
        local r=refs and #refs==1 and refs[1]
        if r and r[1]==map and r[5]==f.npc and r[6]==f.actor then
            return f.readyText or ("Bring the "..f.items.." to "..f.actor.." at "..f.place..".")
        end
    end
end
end)()
end

-- Cuergo's Key is a reward from the dig-site encounter, not a
-- general pirate farm. The recorded turn-in is the treasure object.
local function heldCuergoTreasure(q)
    local id=q.id
    local actor="Pirate's Treasure!"
    if id~=2882 or not q.held or not exactVisibleProgressHold(id)
        or safe(Q and Q.IsFailed,id)==true or safe(Q and Q.IsQuestDisabledForSession,id)==true
        or safe(Q and Q.GetQuestUiMapID,id,false)~=1446 or outdoor(1446)~=1446
        or (positive(q.journeyTurnInMap) and q.journeyTurnInMap~=1446)
        or (validName(q.journeyTurnInActor) and q.journeyTurnInActor~=actor)
        or (validName(q.journeyDialogActor) and q.journeyDialogActor~=actor) then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local rows=safe(Q and Q.GetQuestObjectives,id)
    local o=plain(rows) and type(rows)=="table" and #rows==1 and rows[1]
    if not o or not plain(o) or type(o)~="table" or field(o,"type")~="item"
        or not exactWorkCredit(o,{382210,9275,"Cuergo's Key"},yetiItemFields,false,1)
        or field(o,"numRequired")~=1 then return end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    local count,finished=field(o,"numFulfilled"),field(o,"finished")
    if q.status=="In log" and count==0 and finished==false and (ready==false or ready==0) then
        return "Dig at the mast, flag and bones on Tanaris's southern beach. Fight the treasure hunters for Cuergo's Key."
    end
    if q.status=="Turn in" and count==1 and finished==true and (ready==true or ready==1) then
        local refs=AT.NQTDB and AT.NQTDB.TurnIns and AT.NQTDB.TurnIns[id]
        local r=refs and #refs==1 and refs[1]
        if r and r[1]==1446 and r[4]==2 and r[5]==142194 and r[6]==0 and r[7]==actor then
            return "Use Cuergo's Key on Pirate's Treasure! at the dig site."
        end
    end
end

local kravelDeliveries={
    [1106]={5827,"Fizzle Brassbolts' Letter",1441,1418,4618,"Martek the Exiled","the Badlands"},
    [1111]={5799,"Kravel's Parts Order",1441,1413,3453,"Wharfmaster Dizzywig","Ratchet"},
    [1112]={5800,"Kravel's Parts",1413,1441,4452,"Kravel Koalbeard","the Shimmering Flats"},
    [1114]={5802,"Delicate Car Parts",1441,1441,4454,"Fizzle Brassbolts","the Shimmering Flats"},
    [1115]={false,false,1441,1434,773,"Krazek","Booty Bay"},
    [1117]={5804,"Goblin Rumors",1434,1441,4452,"Kravel Koalbeard","the Shimmering Flats",true},
    [1118]={5826,"Kravel's Scheme",1434,1434,2498,"Crank Fizzlebub","Booty Bay",true},
    [1178]={false,false,1441,1413,3391,"Gazlowe","Ratchet"},
    [1179]={5849,"Crate of Crash Helmets",1441,1441,4453,"Wizzle Brassbolts","the Shimmering Flats",true},
    [1180]={false,false,1413,1434,4631,"Wharfmaster Lozgil","Booty Bay"},
    [1181]={false,false,1434,1434,2496,"Baron Revilgaz","Booty Bay"},
    [1182]={5852,"Fuel Regulator Blueprints",1434,1434,2496,"Baron Revilgaz","Booty Bay"},
    [1183]={5852,"Fuel Regulator Blueprints",1434,1441,4630,"Pozzik","the Shimmering Flats"},
    [1238]={5917,"Spy's Report",1445,1445,4791,"Nazeer Bloodpike","Brackenwall Village",false,2},
    [1239]={5918,"Defiant Orc Head",1445,1445,4791,"Nazeer Bloodpike","Brackenwall Village",false,2},
    [1240]={5918,"Defiant Orc Head",1445,1434,2519,"Kin'weelay","Grom'gol Base Camp",false,2},
}
function AT.GetHeldKravelDelivery(id)
    local spec=kravelDeliveries[id]
    if not spec then return end
    local faction=safe(UnitFactionGroup,"player")
    if (faction~="Alliance" and faction~="Horde") or (spec[9]==2 and faction~="Horde")
        or not exactVisibleProgressHold(id)
        or safe(IsInInstance)~=false or safe(Q and Q.IsFailed,id)==true
        or safe(Q and Q.IsQuestDisabledForSession,id)==true then return end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    local live=safe(Q and Q.GetQuestUiMapID,id,false)
    if (ready~=true and ready~=1) or (live~=spec[3] and live~=spec[4]) or outdoor(spec[4])~=spec[4] then return end
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if spec[1] then
        if not plain(rows) or type(rows)~="table" or #rows~=1 or verifiedMixedItem(rows,spec[1],1,spec[2])~="done" then return end
    elseif not plain(rows) or rows~=nil and (type(rows)~="table" or next(rows)) then return end
    local source=spec[8] and AT.ForeverQuestNPCReferences or not spec[8] and AT.ObservedQuestTurnIns
    local refs=source and source[id]
    local r=type(refs)=="table" and #refs==1 and refs[1]
    if r and r[1]==spec[4] and r[4]==1 and r[5]==spec[5] and r[6]==(spec[9] or 0)
        and r[7]==spec[6] and validPoint(r[2],r[3]) then return spec[4],spec[2],spec[6],spec[7] end
end

function AT.GetHeldSwarmReportMap(id)
    if id~=1184 or safe(UnitFactionGroup,"player")~="Horde" or not exactVisibleProgressHold(id)
        or safe(IsInInstance)~=false or safe(Q and Q.IsFailed,id)==true
        or safe(Q and Q.IsQuestDisabledForSession,id)==true then return end
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    local map=safe(Q and Q.GetQuestUiMapID,id,false)
    -- The exact Orgrimmar chart can be a city chart (kind 2), not a
    -- generic outdoor zone. Do not normalize it through its parent.
    local cityKind=field(mapInfo(1454),"mapType")
    if (ready~=true and ready~=1) or (map~=1413 and map~=1441 and map~=1454)
        or (cityKind~=2 and cityKind~=3) then return end
    local rows=safe(Q and Q.GetQuestObjectives,id)
    if not plain(rows) or rows~=nil and (type(rows)~="table" or next(rows)) then return end
    local refs=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id]
    local r=type(refs)=="table" and #refs==1 and refs[1]
    if r and r[1]==1454 and r[4]==1 and r[5]==4485 and r[6]==2
        and r[7]=="Belgrom Rockmaul" and validPoint(r[2],r[3]) then return 1454 end
end

-- Read-only objective preview, keyed to a quest ID rather than a
-- shared title. Never claim progress or derive a destination from prose.
function AT.GetLevelingFieldGoal(qid)
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local text=exactColdGoals[qid]
    -- Authored decisions remain strongest. Supplement only the previously
    -- generic summary, only for the exact audited native quest template.
    local approach=not text and field(AT.ForeverExactApproachDirections,qid)
    local stage=not text and (field(AT.ForeverNativeFieldDirections,qid) or approach)
    if stage then
        local version,reportedBuild=safe(GetBuildInfo)
        local n=plain(reportedBuild) and (type(reportedBuild)=="string" or type(reportedBuild)=="number") and tonumber(reportedBuild)
        local faction=safe(UnitFactionGroup,"player")
        local side=faction=="Alliance" and 1 or faction=="Horde" and 2
        local _,_,race=safe(UnitRace,"player")
        local _,_,class=safe(UnitClass,"player")
        local def=field(AT.ForeverLevelGuideQuests,qid)
        local exactApproach=stage==approach
        local supported=exactApproach and stage[8][n]
            or not exactApproach and (n==71139 or n==71346 or n==71309 and stage[5])
        local currentTitle=exactApproach and safe(Q and Q.GetTitleForQuestID,qid)
        if plain(version) and version=="1.60.1" and supported
            and side and positive(race) and positive(class) and race==floor(race) and class==floor(class)
            and (not exactApproach or ((stage[9]==0 or stage[9]==side) and (not currentTitle or currentTitle==stage[1])))
            and def and def[9]==stage[1] and def[3]==stage[2] and def[5]==stage[3] and def[8]==stage[4]
            and AT.QuestCatalogRaceAllows(def[5],race,side) and maskHas(recordedClassMask[qid] or def[8],class)
            and type(def[10])=="table" and #def[10]==#stage[6] then
            local compatible=true
            for i,row in ipairs(stage[6]) do
                local current=def[10][i]
                if type(current)~="table" or current[1]~=row[1] or current[2]~=row[2] or current[3]~=row[3] then
                    compatible=false;break
                end
            end
            if compatible then text=stage[7] end
        end
    end
    text=text or AT.LevelGuideObjectiveSummaries and AT.LevelGuideObjectiveSummaries[qid]
    if type(text)=="string" and text~="" and not text:find("[|$%c]") then return text end
end

-- Two audited outdoor quests can use recorded copy while the current
-- native objective text is cold. This is not a live progress claim.
function AT.GetLevelGuideHeldRecordedBrief(q)
    local id=field(q,"id")
    local map=id==275 and 1437 or id==3883 and 1449
    if not map or not q.confirmed or not q.held or q.status~="In log" or q.journeyUnavailable or q.journeyFailed
        or characterAcceptances()[id]==false or not exactVisibleProgressHold(id)
        or safe(IsInInstance)~=false or safe(Q and Q.IsQuestDisabledForSession,id)==true
        or safe(Q and Q.IsFailed,id)==true or completionFlag(id)==true
        or safe(Q and Q.GetQuestUiMapID,id,false)~=map or outdoor(map)~=map then return end
    local faction=safe(UnitFactionGroup,"player")
    local locale=safe(GetLocale)
    local version,build=safe(GetBuildInfo)
    local ready=safe(Q and Q.ReadyForTurnIn,id)
    if (id==275 and faction~="Alliance") or (faction~="Alliance" and faction~="Horde")
        or (locale~="enUS" and locale~="enGB") or version~="1.60.1"
        or (build~="71139" and build~="71309" and build~="71346")
        or (ready~=false and ready~=0) then return end
    local source=Q and Q.GetQuestObjectives
    if type(source)~="function" then return end
    local ok,list=pcall(source,id)
    if not ok or not plain(list) or list~=nil and type(list)~="table" then return end
    if list and next(list) then
        local o=list[1]
        if #list~=1 or next(list,1)~=nil or type(o)~="table" or not plain(o)
            or field(o,"finished")~=false or not plain(o.text) or validName(o.text) and o.text:find("%S") then return end
        local kind=field(o,"type")
        if not plain(o.type) or kind~=nil and kind~="unknown"
            and not (id==275 and (kind=="monster" or kind=="kill") or id==3883 and kind=="item") then return end
        for _,k in ipairs({"npcID","creatureID","monsterID","itemID","itemId","objectiveID","objectiveId",
            "objectID","objectId","gameObjectID","gameObjectId","spellID","areaTriggerID","numRequired","numFulfilled"}) do
            -- Any populated identity or counter is native progress to
            -- inspect, not a reason to substitute a static field brief.
            if not plain(o[k]) or o[k]~=nil then return end
        end
    end
    return exactColdGoals[id]
end

-- Planning-only text. A named, recorded future recipient is neither a
-- currently available offer nor a currently ready turn-in. Never send this
-- result to a marker, route, tracking or ranking function.
function AT.GetLevelingFieldFinish(qid)
    if not positive(qid) or qid~=floor(qid) then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local faction=safe(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side then return end
    local function name(value)
        return validName(value) and #value<150 and not value:find("[|$%c]")
    end
    local result
    local function compare(refs,admit)
        local rows=field(refs,qid)
        for _,r in ipairs(type(rows)=="table" and rows or {}) do
            local owner=field(r,6)
            if owner==0 or owner==side then
                local map,kind,entity,actor=field(r,1),field(r,4),field(r,5),field(r,7)
                if not positive(map) or map~=floor(map) or (kind~=1 and kind~=2)
                    or not positive(entity) or entity~=floor(entity) then return false end
                if result and (result.map~=map or result.entity~=entity or result.kind~=kind
                    or name(actor) and actor~=result.actor) then return false end
                if not result and admit and name(actor) then result={map=map,entity=entity,kind=kind,actor=actor} end
            elseif owner~=1 and owner~=2 then return false end
        end
        return true
    end
    local observed=AT.ObservedQuestTurnIns
    local verified=AT.ForeverVerifiedEndpointReferences
    local db=AT.NQTDB
    local exactCompletion=field(db,"VerifiedCompletionTurnIns")
    local curated=field(db,"TurnIns")
    -- Only exact hand-in witnesses can establish an ending. Nearby actors
    -- seen for a different quest and legacy references may veto, not promote.
    if not compare(observed,true) or not compare(verified,true)
        or not compare(exactCompletion,true) or not compare(curated,true)
        or not result or not compare(observed,false) or not compare(verified,false)
        or not compare(exactCompletion,false) or not compare(curated,false)
        or not compare(AT.ForeverSupplementalTurnInReferences,false)
        or not compare(AT.ForeverQuestNPCReferences,false)
        or not compare(AT.ForeverATTQuestNPCReferences,false) then return end
    local info=mapInfo(result.map)
    local kind,area=field(info,"mapType"),field(info,"name")
    if (kind~=2 and kind~=3) or not name(area) then return end
    return result.actor,area,result.map
end


-- A newly corroborated native completion contact is a Steps preview only.
-- Older packaged endpoints or a live incompatible context can veto it.
function AT.GetLevelGuideNativeHandInPreview(qid,finisher,finishMap)
    if not positive(qid) or qid~=floor(qid) or finisher~=nil or finishMap~=nil then return end
    local profiles=field(AT.ForeverNamedHandInPreviews,qid)
    if type(profiles)~="table" then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local version,rawBuild=safe(GetBuildInfo)
    local build=plain(rawBuild) and (type(rawBuild)=="string" or type(rawBuild)=="number") and tonumber(rawBuild)
    if not plain(version) or version~="1.60.1" or not positive(build) or build~=floor(build)
        or (build~=71139 and build~=71309 and build~=71346) then return end
    local side=safe(UnitFactionGroup,"player")
    side=side=="Alliance" and 1 or side=="Horde" and 2
    local r=side and field(profiles,side)
    if type(r)~="table" or build<r[4] then return end
    local _,_,class=safe(UnitClass,"player")
    local _,_,race=safe(UnitRace,"player")
    local def=field(AT.ForeverLevelGuideQuests,qid)
    if type(def)~="table" or field(def,9)~=r[5] or not positive(class) or class~=floor(class) or not positive(race)
        or race~=floor(race) or not AT.QuestCatalogRaceAllows(def[5],race,side)
        or (r[6]>0 and class~=r[6]) or not maskHas(recordedClassMask[qid] or def[8],class)
        or safe(Q and Q.IsOnQuest,qid)~=false or completionFlag(qid)~=false
        or safe(Q and Q.IsQuestDisabledForSession,qid)==true or safe(Q and Q.IsFailed,qid)==true
        or safe(Q and Q.ReadyForTurnIn,qid)==true then return end
    local npc,m,actor=r[1],r[2],r[3]
    local chart=mapInfo(m)
    local label=field(chart,"name")
    if field(chart,"mapType")~=3 or not validName(actor) or not validName(label)
        or #actor>92 or #label>72 or actor:find("[|$%c]") or label:find("[|$%c]") then return end
    local function agrees(records)
        local list=field(records,qid)
        for _,x in ipairs(type(list)=="table" and list or {}) do
            local owner=field(x,6)
            if owner==side or owner==0 then
                local expected=field(x,7)
                if field(x,1)~=m or field(x,4)~=1 or field(x,5)~=npc
                    or validName(expected) and expected~=actor then return false end
            elseif owner~=1 and owner~=2 then return false end
        end
        return true
    end
    local db=AT.NQTDB
    if not agrees(AT.ObservedQuestTurnIns) or not agrees(AT.ForeverVerifiedEndpointReferences)
        or not agrees(field(db,"VerifiedCompletionTurnIns")) or not agrees(field(db,"TurnIns"))
        or not agrees(AT.ForeverSupplementalTurnInReferences) or not agrees(AT.ForeverQuestNPCReferences)
        or not agrees(AT.ForeverATTQuestNPCReferences) then return end
    local old=field(AT.ForeverTurnInAreaReferences,qid)
    local oldSide=field(old,4)
    local oldName=field(old,2)
    if (oldSide==side or oldSide==0) and validName(oldName) and oldName~=actor then return end
    return actor.." in "..label,m
end

-- Keep existing authored descriptions first. Their neighborhood label can
-- be more useful than the chart (Feathermoon Stronghold instead of Feralas).
function AT.GetLevelingFieldHandoff(qid,finisher,finishMap)
    local handoff=positive(qid) and exactColdHandoffs[qid]
    if not handoff then return AT.GetLevelGuideNativeHandInPreview(qid,finisher,finishMap) end
    if not positive(handoff[1]) then return end
    -- The Fallen Hero's old border wording names the Blasted Lands while
    -- this exact recorded recipient is on the Swamp of Sorrows chart.
    -- Keep the planning claim withheld instead of choosing a side.
    if qid==2681 then return end
    local locale=safe(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local faction=safe(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side or handoff[3] and handoff[3]~=faction then return end
    local _,_,class=safe(UnitClass,"player")
    local _,_,race=safe(UnitRace,"player")
    local def=field(AT.ForeverLevelGuideQuests,qid)
    if type(def)~="table" or not positive(class) or not positive(race)
        or handoff[4] and class~=handoff[4] or handoff[5] and race~=handoff[5]
        or not AT.QuestCatalogRaceAllows(def[5],race,side) or not maskHas(recordedClassMask[qid] or def[8],class)
        or safe(Q and Q.IsQuestDisabledForSession,qid)==true or safe(Q and Q.IsOnQuest,qid)==true
        or safe(Q and Q.IsFailed,qid)==true or completionFlag(qid)==true then return end
    local map,caption=handoff[1],handoff[2]
    local chart=mapInfo(map)
    local kind,chartName=field(chart,"mapType"),field(chart,"name")
    if (kind~=2 and kind~=3) or not validName(chartName) or not validName(caption)
        or #caption>150 or caption:find("[|$%c]") then return end

    local normalized=lower(caption):gsub("^the%s+","")
    local function matches(candidate)
        if not validName(candidate) then return false end
        local actor=lower(candidate):gsub("^the%s+","")
        local suffix=normalized:sub(#actor+1)
        return normalized:sub(1,#actor)==actor and (suffix=="" or suffix:match("^ in ")
            or suffix:match("^ at ") or suffix:match("^ near ") or suffix:match("^ on ") or suffix:match("^ outside "))
    end
    if finisher~=nil and (finishMap~=map or not matches(finisher)) then return end

    local entity,matched,matchedActor,xMin,xMax,yMin,yMax
    local function agree(refs)
        local rows=field(refs,qid)
        for _,r in ipairs(type(rows)=="table" and rows or {}) do
            local owner=field(r,6)
            if owner==0 or owner==side then
                local npc,actor=field(r,5),field(r,7)
                local x,y=field(r,2),field(r,3)
                if field(r,1)~=map or field(r,4)~=1 or not positive(npc) or npc~=floor(npc)
                    or entity and npc~=entity or validName(actor) and not matches(actor)
                    or not (number(x) and number(y) and x>0 and x<1 and y>0 and y<1) then return false end
                xMin,xMax=min(xMin or x,x),max(xMax or x,x)
                yMin,yMax=min(yMin or y,y),max(yMax or y,y)
                -- A single chart may still have multiple possible neighborhoods.
                -- This is a consistency veto, not a waypoint or a distance estimate.
                if xMax-xMin+yMax-yMin>.015 then return false end
                entity=npc
                if matches(actor) then matched,matchedActor=true,actor end
            elseif owner~=1 and owner~=2 then return false end
        end
        return true
    end
    local db=AT.NQTDB
    if not agree(AT.ObservedQuestTurnIns) or not agree(AT.ForeverVerifiedEndpointReferences)
        or not agree(field(db,"VerifiedCompletionTurnIns")) or not agree(field(db,"TurnIns"))
        or not agree(AT.ForeverSupplementalTurnInReferences) or not agree(AT.ForeverQuestNPCReferences)
        or not agree(AT.ForeverATTQuestNPCReferences) or not matched then return end
    -- Same exact recipient with no more specific context should keep the
    -- existing authoritative line, not inflate the coverage by rewording it.
    if finisher and (normalized==lower(finisher):gsub("^the%s+","")
        or normalized==lower(finisher.." in "..chartName):gsub("^the%s+","")) then return end

    if normalized==lower(matchedActor):gsub("^the%s+","") then caption=caption.." in "..chartName end
    return caption,map
end

function AT.GetLevelGuideActionText(q)
    if type(q)~="table" or not positive(q.id) then return end
    if q.journeyFailed then return "Quest failed. Check the quest log to retry." end
    if q.journeyUnavailable then return "Quest unavailable in this session." end
    if q.levelingReputationHint and not q.held then return q.levelingReputationHint end
    if q.waitingForWool then return "Collect 60 Wool Cloth before turning in this quest." end
    if q.waitingForSilk then return "Collect 60 Silk Cloth before turning in this quest." end
    if q.waitingForSpace=="batch" then return "Later pickup. You can use the open slot for this quest instead." end
    if q.waitingForSpace=="unknown" then return "Quest-log space is unknown. Check your quest log before picking up this quest." end
    if q.waitingForSpace then return "Free a quest-log slot before picking up this quest." end
    local treasure=heldCuergoTreasure(q)
    if treasure then return treasure end
    local kocktail=AT.GetHeldKocktailAction(q)
    if kocktail then return kocktail end
    local bloodmage=AT.GetHeldBloodmageIngredientAction(q)
    if bloodmage then return bloodmage end
    local crater=AT.GetHeldVerifiedCollectionAction(q)
    if crater then return crater end
    local materials=AT.GetHeldNaturalMaterialsAction(q)
    if materials then return materials end
    local feralasHandoff=heldFeralasItemHandoff(q)
    if feralasHandoff then return feralasHandoff end
    if kravelDeliveries[q.id] and q.held and q.status=="Turn in" then
        local map,item,actor,place=AT.GetHeldKravelDelivery(q.id)
        local locale=safe(GetLocale)
        if map and (locale=="enUS" or locale=="enGB")
            and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==map)
            and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor)
            and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor) then
            if not item then return ("Talk to %s in %s."):format(actor,place) end
            return ("Deliver %s to %s in %s."):format(item,actor,place)
        end
    end
    if q.id==1184 and q.held and q.status=="Turn in" and AT.GetHeldSwarmReportMap(q.id)==1454
        and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1454)
        and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor=="Belgrom Rockmaul")
        and (not validName(q.journeyDialogActor) or q.journeyDialogActor=="Belgrom Rockmaul") then
        local locale=safe(GetLocale)
        if locale=="enUS" or locale=="enGB" then return "Report to Belgrom Rockmaul in Orgrimmar." end
    end
    local dialogue=heldFeathermoonDialogue(q)
    if dialogue then return dialogue end
    local feralasPhase=heldFeralasPhase(q)
    if feralasPhase then return feralasPhase end
    if (q.id==2862 or q.id==2863) and q.held and exactVisibleProgressHold(q.id)
        and safe(UnitFactionGroup,"player")=="Horde" and safe(Q and Q.IsFailed,q.id)~=true
        and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true
        and safe(Q and Q.GetQuestUiMapID,q.id,false)==1444 and outdoor(1444)==1444
        and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1444)
        and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor=="Hadoken Swiftstrider")
        and (not validName(q.journeyDialogActor) or q.journeyDialogActor=="Hadoken Swiftstrider") then
        local locale=safe(GetLocale)
        local rows=safe(Q and Q.GetQuestObjectives,q.id)
        local ready=safe(Q and Q.ReadyForTurnIn,q.id)
        if (locale=="enUS" or locale=="enGB") and plain(rows) and type(rows)=="table" and #rows==1 then
            local alpha=q.id==2863
            local o=rows[1]
            local credit,object,need,kind=382057,9237,10,"item"
            if alpha then credit,object,need,kind=382209,5258,5,"monster" end
            if plain(o) and type(o)=="table" and (field(o,"type")==kind or alpha and field(o,"type")=="kill") then
                local a,b=o.objectiveID,o.objectiveId
                local consistent=plain(a) and plain(b) and (a==nil or a==credit) and (b==nil or b==credit)
                local witnessed=consistent and (a~=nil or b~=nil)
                for _,key in ipairs(alpha and yetiActorFields or yetiItemFields) do
                    if not consistent then break end
                    local v=o[key]
                    consistent=plain(v) and (v==nil or v==object)
                    witnessed=witnessed or consistent and v~=nil
                end
                if consistent and witnessed then
                    local n,have,done=field(o,"numRequired"),field(o,"numFulfilled"),field(o,"finished")
                    if n==need and number(have) and have==floor(have) and have>=0 and have<=need and done==(have==need) then
                        if q.status=="Turn in" and (ready==true or ready==1) and have==need then
                            return alpha and "Report the Woodpaw Alpha kills to Hadoken Swiftstrider in Camp Mojache before the quest timer expires."
                                or "Bring 10 Woodpaw Gnoll Manes to Hadoken Swiftstrider in Camp Mojache."
                        elseif q.status=="In log" and (ready==false or ready==0) and have<need then
                            return (alpha and "Defeat Woodpaw Alphas in Feralas (%d/5). Return to Hadoken Swiftstrider before the quest timer expires."
                                or "Collect Woodpaw Gnoll Manes from Woodpaw gnolls in Feralas (%d/10)."):format(have)
                        end
                    end
                end
            end
        end
    end
    -- Zorbin's two original quests are neutral, with different exact
    -- native item counters. Do not apply their totals to repeatables.
    if (q.id==7003 or q.id==7721) and q.held and exactVisibleProgressHold(q.id)
        and safe(Q and Q.IsFailed,q.id)~=true and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true
        and safe(Q and Q.GetQuestUiMapID,q.id,false)==1444 and outdoor(1444)==1444
        and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1444)
        and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor=="Zorbin Fandazzle"
            or q.journeyTurnInActor=="Zorbin Fandazzle at the Forgotten Coast docks")
        and (not validName(q.journeyDialogActor) or q.journeyDialogActor=="Zorbin Fandazzle") then
        local locale=safe(GetLocale)
        local rows=safe(Q and Q.GetQuestObjectives,q.id)
        local ready=safe(Q and Q.ReadyForTurnIn,q.id)
        if (locale=="enUS" or locale=="enGB") and type(rows)=="table" and plain(rows) and #rows==1 then
            local zapped=q.id==7003
            local expectedItem,expectedObjective,total
            if zapped then expectedItem,expectedObjective,total=18956,383268,15
            else expectedItem,expectedObjective,total=18958,384151,10 end
            local o=rows[1]
            local match=field(o,"objectiveID") or field(o,"objectiveId")
            local conflict=not plain(o) or type(o)~="table"
            for _,key in ipairs({"objectiveID","objectiveId","itemID","itemId","objectID","objectId"}) do
                if conflict then break end
                local v=o[key]
                if not plain(v) or v~=nil and v~=((key=="objectiveID" or key=="objectiveId") and expectedObjective or expectedItem) then
                    conflict=true;break
                end
            end
            local item,have,need=heldItemProgressIdentity(q.id,o)
            if not conflict and not item and match==expectedObjective then
                item,have,need=heldItemProgressIdentity(q.id,{type=field(o,"type"),itemID=expectedItem,
                    numFulfilled=field(o,"numFulfilled"),numRequired=field(o,"numRequired"),finished=field(o,"finished")})
            end
            if not conflict and item==expectedItem and need==total and number(have) and have>=0 then
                if q.status=="Turn in" and (ready==true or ready==1) and have==need then
                    return ("Bring %d %s to Zorbin Fandazzle at the Forgotten Coast docks."):format(need,
                        zapped and "Miniaturization Residues" or "Water Elemental Cores")
                elseif q.status=="In log" and (ready==false or ready==0) and have<need then
                    return (zapped and "Use Zorbin's Ultra-Shrinker on Feralas giants and collect their Miniaturization Residues (%d/%d)."
                        or "Collect Water Elemental Cores from Sea Elementals and Sea Sprays along the Forgotten Coast (%d/%d)."):format(have,need)
                end
            end
        end
    end
    if q.id==704 and q.held and q.status=="In log" then
        local locale=safe(GetLocale)
        local chart,have=AT.GetHeldAgmondExteriorPhase()
        if chart and (locale=="enUS" or locale=="enGB") then
            return ("Collect Carved Stone Urns at the dig site outside Uldaman in the Badlands (%d/4)."):format(have)
        end
    end
    if (q.id==7842 or q.id==7843) and q.held then
        local locale=safe(GetLocale)
        local phase,feathers=AT.GetHeldWildhammerMessagePhase(q.id)
        if (locale=="enUS" or locale=="enGB") and phase then
            if phase=="ready" and q.status=="Turn in"
                and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1425)
                and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor=="Otho Moji'ko")
                and (not validName(q.journeyDialogActor) or q.journeyDialogActor=="Otho Moji'ko") then
                if q.id==7842 then return "Bring the ten Long Elegant Feathers to Otho Moji'ko in Revantusk Village." end
                return "Report the message placement to Otho Moji'ko in Revantusk Village."
            elseif phase=="pending" and q.status=="In log" then
                if q.id==7842 then
                    if feathers==10 then return "Ten feathers collected. Wait for this quest to be ready before returning to Otho." end
                    return ("Collect Long Elegant Feathers from gryphons in the Hinterlands (%d/10)."):format(feathers)
                end
                local count=safe((C_Item and C_Item.GetItemCount) or GetItemCount,19036,false,false)
                if number(count) and count>0 then
                    return "Use the supplied spear beside the well at Aerie Peak to place the Final Message to the Wildhammer."
                end
                return "Check your bags for the supplied spear. Use it beside the well at Aerie Peak."
            end
        end
    end
    -- Native item objectives #383844/#383845 are distinct object pickups,
    -- not corpse drops. The signed approaches and object IDs are already
    -- recorded in NQTDB; do not invent a new route or NPC target here.
    if q.id==7849 and q.held and exactVisibleProgressHold(q.id)
        and safe(UnitFactionGroup,"player")=="Horde" and safe(Q and Q.IsFailed,q.id)~=true
        and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true
        and safe(Q and Q.GetQuestUiMapID,q.id,false)==1425 and outdoor(1425)==1425 then
        local locale=safe(GetLocale)
        local ready=safe(Q and Q.ReadyForTurnIn,q.id)
        local list=safe(Q and Q.GetQuestObjectives,q.id)
        if (locale=="enUS" or locale=="enGB") and plain(list) and type(list)=="table" and #list==2 then
            local skull,bones
            for _,row in ipairs(list) do
                local item,have,need=heldItemProgressIdentity(q.id,row)
                local objective=field(row,"objectiveID")
                if need~=1 or (have~=0 and have~=1) then break end
                if item==19069 and skull==nil and (objective==nil or objective==383844) then skull=have
                elseif item==19070 and bones==nil and (objective==nil or objective==383845) then bones=have
                else break end
            end
            if skull~=nil and bones~=nil then
                if q.status=="In log" and (ready==false or ready==0) then
                    if skull==0 and bones==0 then return "At Jintha'Alor, search the Pile of Skulls for the skull (0/1) and the Pile of Bones for the bones (0/1)." end
                    if skull==0 then return "Recover the remaining skull from the Pile of Skulls at Jintha'Alor (0/1)." end
                    if bones==0 then return "Recover the remaining bones from the Pile of Bones at Jintha'Alor (0/1)." end
                elseif q.status=="Turn in" and (ready==true or ready==1) and skull==1 and bones==1
                    and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1425)
                    and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor=="Huntsman Markhor")
                    and (not validName(q.journeyDialogActor) or q.journeyDialogActor=="Huntsman Markhor") then
                    return "Bring both of Malkhor's remains to Huntsman Markhor in Revantusk Village."
                end
            end
        end
    end
    if hinterlandsDeliveries[q.id] and q.held then
        local guidance=heldHinterlandsDeliveryAction(q)
        if guidance then return guidance end
    end
    if heldHinterlandsKills[q.id] and q.held then
        local guidance=heldHinterlandsKillAction(q,q.id)
        if guidance then return guidance end
    end
    -- Dark Vessels credits world object #179922, not a Vilebranch mob.
    if q.id==7850 and q.held and exactVisibleProgressHold(q.id)
        and safe(UnitFactionGroup,"player")=="Horde" and safe(Q and Q.IsFailed,q.id)~=true
        and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true
        and safe(Q and Q.GetQuestUiMapID,q.id,false)==1425 and outdoor(1425)==1425 then
        local locale=safe(GetLocale)
        local ready=safe(Q and Q.ReadyForTurnIn,q.id)
        local list=safe(Q and Q.GetQuestObjectives,q.id)
        if (locale=="enUS" or locale=="enGB") and plain(list) and type(list)=="table" and #list==1 then
            local item,have,need=heldItemProgressIdentity(q.id,list[1])
            local objective=field(list[1],"objectiveID")
            if item==19071 and need==10 and number(have) and have>=0 and have<=10
                and (objective==nil or objective==383874) then
                if q.status=="In log" and (ready==false or ready==0) and have<10 then
                    return ("Collect Vessels of Tainted Blood from the vessel objects at Jintha'Alor (%d/10)."):format(have)
                elseif q.status=="Turn in" and (ready==true or ready==1) and have==10
                    and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1425)
                    and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor=="Primal Torntusk")
                    and (not validName(q.journeyDialogActor) or q.journeyDialogActor=="Primal Torntusk") then
                    return "Bring all ten Vessels of Tainted Blood to Primal Torntusk in Revantusk Village."
                end
            end
        end
    end
    -- Three separate Horde entries: locate Elder Torntusk, recover his
    -- key, then report the rescue to Primal Torntusk. No inferred pickup.
    if q.id>=7845 and q.id<=7847 and q.id==floor(q.id) and q.held
        and exactVisibleProgressHold(q.id) and safe(UnitFactionGroup,"player")=="Horde"
        and safe(Q and Q.IsFailed,q.id)~=true and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true
        and safe(Q and Q.GetQuestUiMapID,q.id,false)==1425 and outdoor(1425)==1425 then
        local locale=safe(GetLocale)
        local ready=safe(Q and Q.ReadyForTurnIn,q.id)
        if locale=="enUS" or locale=="enGB" then
            local actor=q.id==7847 and "Primal Torntusk" or "Elder Torntusk"
            local handoff=q.status=="Turn in" and (ready==true or ready==1)
                and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1425)
                and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor)
                and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor)
            if handoff and q.id==7845 then
                return "Find Elder Torntusk at the top of Jintha'Alor in the southern Hinterlands."
            elseif handoff and q.id==7847 then
                return "Tell Primal Torntusk in Revantusk Village that Elder Torntusk was rescued."
            elseif q.id==7846 then
                local list=safe(Q and Q.GetQuestObjectives,q.id)
                if plain(list) and type(list)=="table" and #list==1 then
                    local item,have,need=heldItemProgressIdentity(q.id,list[1])
                    if item==19064 and need==1 then
                        if handoff and have==1 then return "Bring the Shackle Key to Elder Torntusk at Jintha'Alor." end
                        if q.status=="In log" and (ready==false or ready==0) and have==0 then
                            return "Defeat Hitah'ya the Keeper near the captive Elder Torntusk and loot the Shackle Key (0/1)."
                        end
                    end
                end
            end
        end
    end
    -- The Hinterlands catalog separates the Snapjaw kills from the lure.
    -- Keep the lure's live counter and never infer a follow-up offer or pin
    -- from the turtle kills, bag contents, or an unverified NPC.
    if (q.id==7815 or q.id==7816) and q.held and exactVisibleProgressHold(q.id)
        and safe(UnitFactionGroup,"player")=="Horde" and safe(Q and Q.IsFailed,q.id)~=true
        and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true
        and safe(Q and Q.GetQuestUiMapID,q.id,false)==1425 and outdoor(1425)==1425 then
        local locale=safe(GetLocale)
        if locale=="enUS" or locale=="enGB" then
            local ready=safe(Q and Q.ReadyForTurnIn,q.id)
            if q.status=="Turn in" and (ready==true or ready==1)
                and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1425)
                and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor=="Katoom the Angler")
                and (not validName(q.journeyDialogActor) or q.journeyDialogActor=="Katoom the Angler") then
                if q.id==7815 then return "Report the 15 Saltwater Snapjaw kills to Katoom the Angler in Revantusk Village." end
                return "Bring Katoom's Best Lure to Katoom the Angler in Revantusk Village."
            elseif q.id==7816 and q.status=="In log" and (ready==false or ready==0) then
                local list=safe(Q and Q.GetQuestObjectives,q.id)
                if plain(list) and type(list)=="table" and #list==1 then
                    local item,have,need=heldItemProgressIdentity(q.id,list[1])
                    if item==19023 and have==0 and need==1 then
                        return "Defeat Gammerita among the turtles on the Hinterlands coast and loot Katoom's Best Lure (0/1)."
                    end
                end
            end
        end
    end
    -- Exact Forever Ironband contacts; do not redirect the active
    -- Murdaloc kill to Loch Modan while an objective is still pending.
    if (q.id==707 or q.id==738 or q.id==739) and q.held and q.status=="Turn in"
        and exactVisibleProgressHold(q.id) and safe(UnitFactionGroup,"player")=="Alliance"
        and safe(Q and Q.IsFailed,q.id)~=true and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true then
        local locale=safe(GetLocale)
        local ready=safe(Q and Q.ReadyForTurnIn,q.id)
        local skeleton=q.id==738
        local chart,actor=skeleton and 1418 or 1432,skeleton and "Battered Dwarven Skeleton" or "Prospector Ironband"
        local observed=safe(Q and Q.GetQuestUiMapID,q.id,false)
        if (locale=="enUS" or locale=="enGB") and (ready==true or ready==1)
            and (observed==chart or q.journeyTurnInMap==chart and q.journeyTurnInActor==actor)
            and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==chart)
            and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor)
            and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor) then
            if skeleton then return "Inspect Agmond's Battered Dwarven Skeleton at the dig site in the Badlands." end
            if q.id==707 then return "Speak to Prospector Ironband at his excavation site in Loch Modan." end
            return "Report Murdaloc's defeat and the twelve Stonevault Bonesnappers to Prospector Ironband in Loch Modan."
        end
    end
    -- Prospect of Faith reuses Hammertoe's Amulet across two separate
    -- deliveries. This text never treats bag possession as a quest offer.
    if (q.id==723 or q.id==724) and q.held and exactVisibleProgressHold(q.id)
        and safe(Q and Q.IsFailed,q.id)~=true then
        local locale=safe(GetLocale)
        local first=q.id==723
        local map,actor,area=first and 1418 or 1455,
            first and "Prospector Ryedol" or "Historian Karnik",first and "the Badlands" or "Ironforge"
        if safe(UnitFactionGroup,"player")=="Alliance" and (locale=="enUS" or locale=="enGB")
            and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==map)
            and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor)
            and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor) then
            local ready=safe(Q and Q.ReadyForTurnIn,q.id)
            local live=safe(Q and Q.GetQuestObjectives,q.id)
            local phase=type(live)=="table" and #live==1 and verifiedMixedItem(live,4635,1,"Hammertoe's Amulet")
            local action="Deliver Hammertoe's Amulet to "..actor.." in "..area
            if q.status=="Turn in" and phase=="done" and (ready==true or ready==1) then return action.."." end
            if q.status=="In log" and phase=="done" then return action.." when the quest is ready." end
        end
    end
    -- Forever #2398 is a conversation with Baelog at Dig Two, not
    -- the neighboring chest, journal, or a boss-kill objective.
    if q.id==2398 and q.held and exactVisibleProgressHold(q.id)
        and safe(UnitFactionGroup,"player")=="Alliance" and safe(Q and Q.IsFailed,q.id)~=true then
        local locale=safe(GetLocale)
        local m=safe(Q and Q.GetQuestUiMapID,q.id,false)
        local map=positive(m) and field(mapInfo(m),"name")
        local turnout=q.journeyTurnInMap
        if (locale=="enUS" or locale=="enGB")
            and validName(map) and dungeonKey(map)=="uldaman"
            and (not positive(turnout) or dungeonKey(field(mapInfo(turnout),"name"))=="uldaman")
            and (not validName(q.journeyDialogActor) or q.journeyDialogActor=="Baelog")
            and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor=="Baelog") then
            local ready=safe(Q and Q.ReadyForTurnIn,q.id)
            if q.status=="Turn in" and (ready==true or ready==1) then
                return "Turn in to Baelog at Dig Two inside Uldaman."
            elseif q.status=="In log" and (ready==false or ready==0) then
                return "Find and speak to Baelog at Dig Two inside Uldaman."
            end
        end
    end
    -- The live clue quest uses the same interactable for both factions.
    if (q.id==2200 or q.id==2284) and q.held and exactVisibleProgressHold(q.id)
        and safe(Q and Q.IsFailed,q.id)~=true then
        local locale=safe(GetLocale)
        local actor="Remains of a Paladin"
        local map=q.journeyTurnInMap
        local place=positive(map) and field(mapInfo(map),"name")
        if safe(UnitFactionGroup,"player")== (q.id==2200 and "Alliance" or "Horde")
            and (locale=="enUS" or locale=="enGB")
            and (not positive(map) or validName(place) and dungeonKey(place)=="uldaman")
            and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor)
            and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor) then
            local ready=safe(Q and Q.ReadyForTurnIn,q.id)
            if q.status=="Turn in" and (ready==true or ready==1) then
                return "Inspect the Remains of a Paladin inside Uldaman to turn in the clue quest."
            elseif q.status=="In log" and ready~=true and ready~=1 then
                return "Find the Remains of a Paladin inside Uldaman, near the main entrance."
            end
        end
    end
    -- The two necklace quests share three gems, but only the Horde
    -- version needs the power source on this step.
    if (q.id==2201 or q.id==2339) and q.held and exactVisibleProgressHold(q.id)
        and safe(Q and Q.IsFailed,q.id)~=true then
        local alliance=q.id==2201
        local locale=safe(GetLocale)
        if safe(UnitFactionGroup,"player")== (alliance and "Alliance" or "Horde")
            and (locale=="enUS" or locale=="enGB") then
            local live=safe(Q and Q.GetQuestObjectives,q.id)
            if plain(live) and type(live)=="table" and #live==(alliance and 3 or 4) then
                local specs={
                    {"Ruby","Ruby from the cache near Galgann Firehammer"},
                    {"Sapphire","Sapphire from Grimlok"},
                    {"Topaz","Topaz from the urn near Baelog"},
                    {"Power Source","Power Source from Archaedas"},
                }
                local missing,valid={},true
                for i=1,#live do
                    local state=verifiedMixedItem(live,7668+i,1,"Shattered Necklace "..specs[i][1])
                    if not state then valid=false;break end
                    if state=="pending" then missing[#missing+1]=specs[i][2] end
                end
                if valid then
                    local ready=safe(Q and Q.ReadyForTurnIn,q.id)
                    local actor=alliance and "Talvash del Kissel" or "Jarkal Mossmeld"
                    if q.status=="In log" and #missing>0 and ready~=true and ready~=1 then
                        return "Still needed: "..table.concat(missing,"; ").."."
                    elseif #missing==0
                        and (alliance or not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1418)
                        and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor)
                        and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor) then
                        local action=alliance and "Use the Phial of Scrying to contact Talvash del Kissel"
                            or "Bring the gems and power source to Jarkal Mossmeld in Kargath"
                        if q.status=="Turn in" and (ready==true or ready==1) then return action.."." end
                        if q.status=="In log" then return action.." when the quest is ready." end
                    end
                end
            end
        end
    end
    if q.held and (q.id==5761 or q.id==6522)
        and safe(UnitFactionGroup,"player")=="Horde" and exactVisibleProgressHold(q.id)
        and safe(Q and Q.IsFailed,q.id)~=true and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true then
        local id=q.id
        local rfc=id==5761
        local dungeon=rfc and "Ragefire Chasm" or "Razorfen Kraul"
        local item=rfc and 14540 or 17008
        local label=rfc and "Taragaman the Hungerer's Heart" or "Small Scroll"
        local city,cityName=rfc and 1454 or 1458,rfc and "Orgrimmar" or "Undercity"
        local npc,actor=rfc and 3216 or 2425,rfc and "Neeru Fireblade" or "Varimathras"
        local chart=safe(Q and Q.GetQuestUiMapID,id,false)
        local info=mapInfo(chart)
        local inside=field(info,"mapType")==4 and field(info,"name")==dungeon
        local siteType=field(mapInfo(city),"mapType")
        local locale=safe(GetLocale)
        local ready=safe(Q and Q.ReadyForTurnIn,id)
        local live=safe(Q and Q.GetQuestObjectives,id)
        if (locale=="enUS" or locale=="enGB") and (inside or chart==city and (siteType==2 or siteType==3)) then
            local phase=plain(live) and type(live)=="table" and #live==1 and verifiedMixedItem(live,item,1,label)
            if phase=="pending" and inside and q.status=="In log" and (ready==false or ready==0) then
                local boss=rfc and "Taragaman the Hungerer" or "Charlga Razorflank"
                return label.." (0/1). Defeat "..boss.." in "..dungeon.."."
            end
            if phase=="done" and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==city)
                and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor)
                and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor) then
                local refs=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id]
                local exact=type(refs)=="table" and #refs>0
                -- Two sampled positions of Varimathras are one actor,
                -- but a different actor or map invalidates the text.
                if exact then for _,r in ipairs(refs) do
                    if r[1]~=city or r[4]~=1 or r[5]~=npc or r[6]~=2 or r[7]~=actor then exact=false;break end
                end end
                if exact then
                    local nextStep="Bring the "..label.." to "..actor.." in "..cityName.."."
                    if q.status=="Turn in" and (ready==true or ready==1) then return nextStep end
                    if q.status=="In log" and (ready==false or ready==0) then
                        return label.." (1/1). When the quest is ready, "..nextStep:gsub("^Bring","bring")
                    end
                end
            end
        end
    end
    if q.held and (q.id==900 or q.id==901 or q.id==902 or q.id==905 or q.id==906)
        and safe(UnitFactionGroup,"player")=="Horde" and exactVisibleProgressHold(q.id)
        and safe(Q and Q.IsFailed,q.id)~=true and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true
        and safe(Q and Q.GetQuestUiMapID,q.id,false)==1413 and outdoor(1413)==1413 then
        local id=q.id
        local locale=safe(GetLocale)
        local live=safe(Q and Q.GetQuestObjectives,id)
        if (locale=="enUS" or locale=="enGB") and plain(live) and type(live)=="table" then
            local state,action,pending
            if (id==900 or id==905) and #live==3 then
                local nest=id==905
                local labels=nest and {"Blue Raptor Nest","Yellow Raptor Nest","Red Raptor Nest"}
                    or {"Main Control Valve","Fuel Control Valve","Regulator Valve"}
                local nativeIDs=nest and {380716,380717,380718} or {380816,380817,380818}
                local objects=nest and {6907,6908,6906} or {4072,61936,61935}
                local seen,remain={},{}
                local exact=true
                for _,o in ipairs(live) do
                    local count,need,done,kind=field(o,"numFulfilled"),field(o,"numRequired"),field(o,"finished"),field(o,"type")
                    local text=field(o,"text")
                    local which
                    if (kind=="event" or kind=="object" or kind=="log" or kind=="gameObject" or kind=="gameobject")
                        and (count==0 or count==1) and need==1 and done==(count==1) and plain(o) and type(o)=="table"
                        and plain(o.objectiveID) and plain(o.objectiveId) and plain(o.objectID) and plain(o.objectId) then
                        local key,alias=field(o,"objectiveID"),field(o,"objectiveId")
                        local object,objectAlias=field(o,"objectID"),field(o,"objectId")
                        for i,name in ipairs(labels) do
                            local label=(nest and "Visit " or "Shut off ")..name
                            local named=text==label or text==label..": "..count.."/1"
                            if (key==nil or key==nativeIDs[i]) and (alias==nil or alias==nativeIDs[i])
                                and (object==nil or object==objects[i]) and (objectAlias==nil or objectAlias==objects[i])
                                and (named or not validName(text) and (key==nativeIDs[i] or alias==nativeIDs[i])
                                     and (object==objects[i] or objectAlias==objects[i])) then which=i;break end
                        end
                    end
                    if not which or seen[which] then exact=false;break end
                    seen[which]=true
                    if not done then remain[#remain+1]=labels[which] end
                end
                if exact then
                    state=#remain==0 and "done" or "pending"
                    if nest then
                        pending="Still to mark: "..table.concat(remain,"; ")..". Use feathers from Sunscale raptors at those nests."
                        action="report to Sergra Darkthorn at the Crossroads."
                    else
                        pending="Still to shut off: "..table.concat(remain,"; ").."."
                        action="use the Control Console at the Venture Co. research site."
                    end
                end
            elseif id==901 and #live==1 then
                state=verifiedMixedItem(live,5089,1,"Console Key")
                pending="Console Key (0/1). Loot it from Tinkerer Sniggles."
                action="bring the Console Key to the Control Console at the Venture Co. research site."
            elseif id==902 and #live==1 then
                state=verifiedMixedItem(live,5054,1,"Samophlange")
                pending="Samophlange (0/1). Check the Control Console for the recovered device."
                action="bring the Samophlange to Sputtervalve in Ratchet."
            elseif id==906 and #live==1 then
                state=verifiedMixedItem(live,5072,1,"Lok's Skull")
                pending="Lok's Skull (0/1). It comes from Lok Orcbane."
                action="bring Lok's Skull to Thork at the Crossroads."
            end
            local ready=safe(Q and Q.ReadyForTurnIn,id)
            if state=="pending" and q.status=="In log" and (ready==false or ready==0) then return pending end
            if state=="done" then
                local refs=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id]
                local r=type(refs)=="table" and #refs==1 and refs[1]
                local actor,npc,kind,side="Control Console",4141,2,0
                if id==902 then actor,npc,kind="Sputtervalve",3442,1 end
                if id==905 then actor,npc,kind,side="Sergra Darkthorn",3338,1,2 end
                if id==906 then actor,npc,kind,side="Thork",3429,1,2 end
                if r and r[1]==1413 and r[4]==kind and r[5]==npc and r[6]==side
                    and (r[7]==actor or kind==2 and r[7]=="")
                    and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1413)
                    and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor)
                    and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor) then
                    if q.status=="Turn in" and (ready==true or ready==1) then return (action:gsub("^%l",string.upper)) end
                    if q.status=="In log" and (ready==false or ready==0) then return "When the quest is ready, "..action end
                end
            end
        end
    end
    if q.held and (q.id==3921 or q.id==3922 or q.id==3923 or q.id==3924)
        and safe(UnitFactionGroup,"player")=="Horde" and exactVisibleProgressHold(q.id)
        and safe(Q and Q.IsFailed,q.id)~=true and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true then
        local id=q.id
        local locale=safe(GetLocale)
        local chart=safe(Q and Q.GetQuestUiMapID,id,false)
        local live=safe(Q and Q.GetQuestObjectives,id)
        if (locale=="enUS" or locale=="enGB") and (chart==1413 or (id>=3923 and chart==1454))
            and plain(live) and type(live)=="table" and #live==1 then
            local item,need,label,missing,npc,actor,m,side,where
            if id==3921 then
                item,need,label,missing=11142,1,"Broken Samophlange","Check that you still have the item from Sputtervalve."
            elseif id==3922 then
                item,need,label,missing=11143,15,"Nugget Slug","Search the Venture Co. tool buckets in Sludge Fen."
            elseif id==3923 then
                item,need,label,missing=11146,1,"Broken and Battered Samophlange","Check that you still have Wenikee's item."
            else
                item,need,label,missing=11149,1,"Samophlange Manual","Look for the manual and any missing pages at Boulder Lode Mine."
            end
            if id<=3922 then npc,actor,m,side,where=9316,"Wenikee Boltbucket",1413,0,"just south of Mor’shan Rampart"
            else npc,actor,m,side,where=9317,"Rilli Greasygob",1454,2,"in Orgrimmar" end
            local goods=id==3922 and "Nugget Slugs" or label
            local state=verifiedMixedItem(live,item,need,label,goods)
            local ready=safe(Q and Q.ReadyForTurnIn,id)
            local have=field(live[1],"numFulfilled")
            if state=="pending" and number(have) and have>=0 and q.status=="In log" and (ready==false or ready==0) then
                return ("%s (%d/%d). %s"):format(goods,have,need,missing)
            end
            if state=="done" then
                local refs=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id]
                local r=type(refs)=="table" and #refs==1 and refs[1]
                if r and r[1]==m and r[4]==1 and r[5]==npc and r[6]==side and r[7]==actor
                    and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==m)
                    and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor)
                    and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor) then
                    local action=("bring the %s to %s %s."):format(goods,actor,where)
                    if q.status=="Turn in" and (ready==true or ready==1) then return (action:gsub("^%l",string.upper)) end
                    if q.status=="In log" and (ready==false or ready==0) then return "When the quest is ready, "..action end
                end
            end
        end
    end
    if q.held and (q.id==878 or q.id==879 or q.id==880 or q.id==887 or q.id==888 or q.id==890 or q.id==891 or q.id==892 or q.id==893 or q.id==896 or q.id==899
            or q.id==889 or q.id==895)
        and safe(UnitFactionGroup,"player")=="Horde" and exactVisibleProgressHold(q.id)
        and safe(Q and Q.IsFailed,q.id)~=true and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true
        and safe(Q and Q.GetQuestUiMapID,q.id,false)==1413 and outdoor(1413)==1413 then
        local id=q.id
        local locale=safe(GetLocale)
        local live=safe(Q and Q.GetQuestObjectives,id)
        local kills=id==878 or id==887
        local ledger=id==890 or id==892
        local spec=id==878 and {{3260,6,"Bristleback Water Seeker"},{3261,12,"Bristleback Thornweaver"},{3263,12,"Bristleback Geomancer"}}
            or id==879 and {{5073,1,"Nak's Skull","Nak"},{5074,1,"Kuz's Skull","Kuz"},{5072,1,"Lok's Skull","Lok Orcbane"}}
            or id==887 and {{3381,12,"Southsea Brigand"},{3382,6,"Southsea Cannoneer"}}
            or id==888 and {{5076,1,"Shipment of Boots","Drizzlik's Emporium"},{5077,1,"Telescopic Lens","Fragile - Do Not Drop"}}
            or id==891 and {{3393,1,"Captain Fairmount",nil,"kill"},{3455,1,"Cannoneer Whessan",nil,"kill"},
                {3454,1,"Cannoneer Smythe",nil,"kill"},{5078,10,"Theramore Medal","Northwatch Hold defenders"}}
            or ledger and {{5080,1,"Gazlowe's Ledger"}}
            or id==893 and {{5093,1,"Razormane Backstabber","Razormane Pathfinders or Stalkers"},
                {5092,1,"Charred Razormane Wand","Razormane Seers"},{5094,1,"Razormane War Shield","Razormane Warfrenzies"}}
            or id==896 and {{5097,1,"Cats Eye Emerald","Venture Co. Enforcers or Overseers"}}
            or id==899 and {{5085,60,"Bristleback Quilboar Tusk","Bristleback quilboar"}}
            or id==889 and {{5075,10,"Blood Shard","Bristleback quilboar"}}
            or id==895 and {{5084,1,"Baron Longshore's Head","Baron Longshore"}}
            or {{5098,8,"Altered Snapjaw Shell","Oasis Snapjaws"}}
        if (locale=="enUS" or locale=="enGB") and plain(live) and type(live)=="table" and #live==#spec then
            local seen,remaining,valid={},{},true
            for _,o in ipairs(live) do
                local count,want=field(o,"numFulfilled"),field(o,"numRequired")
                local index
                if not (number(count) and count>=0 and count==floor(count)) then valid=false;break end
                for i,r in ipairs(spec) do
                    if kills or r[5]=="kill" then
                        local entity,alias=field(o,"npcID"),field(o,"npcId")
                        local line,kind=field(o,"text"),field(o,"type")
                        local named=validName(line) and (line==r[3]..": "..count.."/"..r[2]
                            or line==r[3].." slain: "..count.."/"..r[2])
                        if plain(o) and type(o)=="table" and plain(o.npcID) and plain(o.npcId)
                            and (kind=="monster" or kind=="kill") and (entity==nil or entity==r[1])
                            and (alias==nil or alias==r[1]) and (entity==r[1] or alias==r[1] or named)
                            and (not validName(line) or named) and want==r[2] and count<=want
                            and field(o,"finished")== (count==want) then index=i;break end
                    elseif verifiedMixedItem({o},r[1],r[2],r[3],id==880 and "Altered Snapjaw Shells" or id==891 and "Theramore Medals" or id==899 and "Bristleback Quilboar Tusks" or id==889 and "Blood Shards" or nil) then
                        index=i;break
                    end
                end
                if not index or seen[index] then valid=false;break end
                seen[index]=true
                if count<want then
                    local r=spec[index]
                    local label=id==880 and "Altered Snapjaw Shells" or id==891 and r[1]==5078 and "Theramore Medals" or id==899 and "Bristleback Quilboar Tusks" or id==889 and "Blood Shards" or r[3]
                    if id==891 and r[5]=="kill" then label="Defeat "..label end
                    remaining[#remaining+1]=("%s (%d/%d)%s"):format(label,count,want,r[4] and " from "..r[4] or "")
                end
            end
            local ready=safe(Q and Q.ReadyForTurnIn,id)
            if valid and #remaining>0 and q.status=="In log" and (ready==false or ready==0) then
                return (id==891 and "Remaining at Northwatch Hold: " or kills and "Still to defeat: " or "Still to collect: ")..table.concat(remaining,"; ").."."
            end
            if valid and #remaining==0 then
                local npc,actor,place=id==880 and 3448 or 3430,id==880 and "Tonga Runetotem" or "Mangletooth",
                    id==880 and "at the Crossroads" or "at Camp Taurajo"
                local faction=2
                if id==887 or id==888 then npc,actor,place,faction=3391,"Gazlowe","in Ratchet",0 end
                if id==890 then npc,actor,place,faction=3453,"Wharfmaster Dizzywig","at the Ratchet docks",0 end
                if id==891 then npc,actor,place,faction=3339,"Captain Thalo'thas Brightsun","in Ratchet",0 end
                if id==892 then npc,actor,place,faction=3391,"Gazlowe","in Ratchet",0 end
                if id==893 then npc,actor,place=3433,"Tatternack Steelforge","at Camp Taurajo" end
                if id==896 then npc,actor,place,faction=3453,"Wharfmaster Dizzywig","at the Ratchet docks",0 end
                if id==899 then npc,actor,place=3432,"Mankrik","at the Crossroads" end
                if id==895 then npc,actor,place,faction=3391,"Gazlowe","in Ratchet",0 end
                if id==889 then npc,actor,place=3430,"Mangletooth","at Camp Taurajo" end
                local refs=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id]
                local exact=type(refs)=="table" and #refs>0
                if exact then for _,r in ipairs(refs) do
                    if r[1]~=1413 or r[4]~=1 or r[5]~=npc or r[6]~=faction or r[7]~=actor then exact=false;break end
                end end
                if exact and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1413)
                    and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor)
                    and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor) then
                    local action=(ledger and "bring Gazlowe's Ledger to " or "report to ")..actor.." "..place.."."
                    if q.status=="Turn in" and (ready==true or ready==1) then return (action:gsub("^%l",string.upper)) end
                    if q.status=="In log" and (ready==false or ready==0) then return "When the quest is ready, "..action end
                end
            end
        end
    end
    if q.held and (q.id==849 or q.id==850 or q.id==851 or q.id==852 or q.id==855 or q.id==4021
        or q.id==869 or q.id==881 or q.id==882 or q.id==883 or q.id==884 or q.id==885
        or q.id==903 or q.id==907 or q.id==913)
        and safe(UnitFactionGroup,"player")=="Horde"
        and exactVisibleProgressHold(q.id) and safe(Q and Q.IsFailed,q.id)~=true
        and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true and safe(Q and Q.GetQuestUiMapID,q.id,false)==1413
        and outdoor(1413)==1413 then
        local id=q.id
        local locale=safe(GetLocale)
        local live=safe(Q and Q.GetQuestObjectives,id)
        if (locale=="enUS" or locale=="enGB") and plain(live) and type(live)=="table" and #live==1 then
            local step,phase,actor,npc,place,goods
            if id==849 then
                local counter=live[1]
                if plain(counter) and type(counter)=="table"
                   and plain(counter.objectiveID) and plain(counter.objectiveId)
                   and plain(counter.objectID) and plain(counter.objectId) then
                    local a,b=field(counter,"objectiveID"),field(counter,"objectiveId")
                    local oa,ob=field(counter,"objectID"),field(counter,"objectId")
                    local have,want,kind=field(counter,"numFulfilled"),field(counter,"numRequired"),field(counter,"type")
                    local caption=field(counter,"text")
                    local label="Bael Modan Flying Machine destroyed"
                    local named=(have==0 or have==1) and (caption==label or caption==label..": "..have.."/1")
                    if (kind=="object" or kind=="event") and want==1 and (have==0 or have==1)
                        and field(counter,"finished")== (have==1)
                        and (a==nil or a==380666) and (b==nil or b==380666)
                        and (oa==nil or oa==3644) and (ob==nil or ob==3644)
                        and (a==380666 or b==380666 or named)
                        and (not validName(caption) or named) then
                        phase=have==1 and "done" or "pending"
                    end
                end
                step="Destroy the Flying Machine (0/1) at Bael Modan."
                actor,npc,place="Gann Stonespire",3341,"in the southern Barrens"
            else
                local item,need,label,source
                if id==869 then
                    item,need,label,goods,source=5062,12,"Raptor Head","Raptor Heads","Loot them from Barrens raptors."
                    actor,npc,place="Gazrog",3464,"at the Crossroads"
                elseif id==881 then
                    item,need,label,goods,source=5100,1,"Echeyakee's Hide","Echeyakee's Hide","Use the horn at the giant kodo bones northeast of the Crossroads. Defeat Echeyakee and loot the hide."
                    actor,npc,place="Sergra Darkthorn",3338,"at the Crossroads"
                elseif id==882 then
                    item,need,label,goods,source=5101,1,"Ishamuhale's Fang","Ishamuhale's Fang","Bring a zhevra carcass to the dead tree northwest of Ratchet to lure Ishamuhale. Defeat him and loot the fang."
                    actor,npc,place="Jorn Skyseer",3387,"at Camp Taurajo"
                elseif id==883 or id==884 or id==885 then
                    if id==883 then item,label,source=5099,"Hoof of Lakota'mani","Loot the hoof from Lakota'mani in the Barrens."
                    elseif id==884 then item,label,source=5102,"Owatanka's Tailspike","Loot the tailspike from Owatanka in the Barrens."
                    else item,label,source=5103,"Washte Pawne's Feather","Loot the feather from Washte Pawne in the Barrens." end
                    need,goods=1,label
                    actor,npc,place="Jorn Skyseer",3387,"at Camp Taurajo"
                elseif id==903 then
                    item,need,label,goods,source=5096,7,"Prowler Claws","Prowler Claws","Loot them from Savannah Prowlers."
                    actor,npc,place="Sergra Darkthorn",3338,"at the Crossroads"
                elseif id==907 then
                    item,need,label,goods,source=5143,3,"Thunder Lizard Blood","Thunder Lizard Blood","Collect it from Stormsnouts, Thunderheads or Stormhides."
                    actor,npc,place="Jorn Skyseer",3387,"at Camp Taurajo"
                elseif id==913 then
                    item,need,label,goods,source=5164,1,"Thunderhawk Wings","Thunderhawk Wings","Loot them from Thunderhawks."
                    actor,npc,place="Jorn Skyseer",3387,"at Camp Taurajo"
                elseif id==850 then
                    item,need,label,goods,source=5022,1,"Barak's Head","Barak's Head","Loot it from Barak Kodobane near the Forgotten Pools."
                elseif id==851 then
                    item,need,label,goods,source=5023,1,"Verog's Head","Verog's Head","Loot it from Verog the Dervish."
                elseif id==852 then
                    item,need,label,goods,source=5025,1,"Hezrul's Head","Hezrul's Head","Loot it from Hezrul Bloodmark."
                elseif id==855 then
                    item,need,label,goods,source=5030,15,"Centaur Bracer","Centaur Bracers","Collect them from Kolkar centaur in the Barrens."
                else
                    item,need,label,goods,source=11227,1,"Piece of Krom'zar's Banner","Piece of Krom'zar's Banner","Recover the banner after defeating Warlord Krom'zar."
                end
                local counter=live[1]
                if plain(counter) and type(counter)=="table" and plain(counter.objectID) and plain(counter.objectId) then
                    local oa,ob=field(counter,"objectID"),field(counter,"objectId")
                    local allowed=id==4021 and 164690 or nil
                    if (oa==nil or oa==allowed) and (ob==nil or ob==allowed) then
                        phase=verifiedMixedItem(live,item,need,label,goods)
                        local have=field(counter,"numFulfilled")
                        if phase=="pending" and number(have) and have>=0 then
                            step=("%s (%d/%d). %s"):format(goods,have,need,source)
                        elseif phase=="pending" then phase=nil end
                    end
                end
                if not actor then actor,npc,place="Regthar Deathgate",3389,"west of the Crossroads" end
            end
            local ready=safe(Q and Q.ReadyForTurnIn,id)
            if phase=="pending" and q.status=="In log" and (ready==false or ready==0) then return step end
            if phase=="done" then
                local refs=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id]
                local exact=type(refs)=="table" and #refs>0
                if exact then for _,r in ipairs(refs) do
                    if r[1]~=1413 or r[4]~=1 or r[5]~=npc or r[6]~=2 or r[7]~=actor then exact=false;break end
                end end
                if exact and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1413)
                    and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor)
                    and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor) then
                    local action=goods and ("Bring %s to %s %s."):format(goods,actor,place)
                        or ("Report the destruction to %s %s."):format(actor,place)
                    if q.status=="Turn in" and (ready==true or ready==1) then return action end
                    if q.status=="In log" and (ready==false or ready==0) then
                        return "When the quest is ready, "..action:gsub("^%u",string.lower)
                    end
                end
            end
        end
    end
    if q.held and (q.id==843 or q.id==846) and safe(UnitFactionGroup,"player")=="Horde"
        and exactVisibleProgressHold(q.id) and safe(Q and Q.IsFailed,q.id)~=true
        and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true and safe(Q and Q.GetQuestUiMapID,q.id,false)==1413
        and outdoor(1413)==1413 then
        local id=q.id
        local locale=safe(GetLocale)
        local live=safe(Q and Q.GetQuestObjectives,id)
        if (locale=="enUS" or locale=="enGB") and plain(live) and type(live)=="table" and #live==3 then
            local specs=id==843 and {
                {"monster",3374,15,"Bael'dun Excavator","Bael'dun Excavators"},
                {"monster",3375,5,"Bael'dun Foreman","Bael'dun Foremen"},
                {"item",5006,1,"Khazgorm's Journal","Khazgorm's Journal"},
            } or {
                {"item",5017,6,"Nitroglycerin","Nitroglycerin"},
                {"item",5018,6,"Wood Pulp","Wood Pulp"},
                {"item",5019,6,"Sodium Nitrate","Sodium Nitrate"},
            }
            local values,ok={},true
            for _,rr in ipairs(live) do
                if not plain(rr) or type(rr)~="table" then ok=false;break end
                local kind,have,want=field(rr,"type"),field(rr,"numFulfilled"),field(rr,"numRequired")
                if not number(have) or have~=floor(have) or have<0 or not positive(want)
                    or have>want or field(rr,"finished")~=(have==want) then ok=false;break end
                local npc
                if kind=="monster" then
                    for _,k in ipairs(yetiActorFields) do
                        local v=rr[k]
                        if not plain(v) or v~=nil and (not positive(v) or v~=floor(v) or npc and npc~=v) then ok=false;break end
                        npc=v or npc
                    end
                end
                if not ok then break end
                local matched
                for j,e in ipairs(specs) do
                    if kind==e[1] and want==e[3] then
                        if kind=="item" and verifiedMixedItem({rr},e[2],e[3],e[4],e[5]) then matched=j
                        elseif kind=="monster" then
                            local text=field(rr,"text")
                            local caption=e[4].." slain"
                            local exactText=text==caption or text==("%s: %d/%d"):format(caption,have,want)
                            if npc==e[2] or not npc and exactText then matched=j end
                        end
                    end
                end
                -- Repeated or conflicting rows are not evidence of the remaining work.
                if not matched or values[matched]~=nil then ok=false;break end
                values[matched]=have
            end
            if ok then
                local remaining={}
                for j,e in ipairs(specs) do
                    if values[j]<e[3] then
                        local label=("%s (%d/%d)"):format(e[5],values[j],e[3])
                        remaining[#remaining+1]=id==843 and (j==3 and "loot "..label.." from Prospector Khazgorm" or "defeat "..label) or label
                    end
                end
                local ready=safe(Q and Q.ReadyForTurnIn,id)
                if q.status=="In log" and (ready==false or ready==0) and #remaining>0 then
                    local plan=table.concat(remaining,"; ")
                    if id==843 then return "At the Bael Modan excavation: "..plan.."." end
                    return "Collect from dwarves at Bael Modan: "..plan.."."
                end
                if #remaining==0 then
                    local actor="Gann Stonespire"
                    local refs=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id]
                    local exact=type(refs)=="table" and #refs>0
                    if exact then for _,r in ipairs(refs) do
                        if r[1]~=1413 or r[4]~=1 or r[5]~=3341 or r[6]~=2 or r[7]~=actor then exact=false;break end
                    end end
                    if exact and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1413)
                        and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor)
                        and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor) then
                        local goods=id==843 and "the journal" or "the supplies"
                        if q.status=="Turn in" and (ready==true or ready==1) then
                            return "Bring "..goods.." to Gann Stonespire in the southern Barrens."
                        end
                        if q.status=="In log" and (ready==false or ready==0) then
                            return "When the quest is ready, bring "..goods.." to Gann Stonespire in the southern Barrens."
                        end
                    end
                end
            end
        end
    end
    if q.held and (q.id==867 or q.id==875 or q.id==876)
        and safe(UnitFactionGroup,"player")=="Horde" and exactVisibleProgressHold(q.id)
        and safe(Q and Q.IsFailed,q.id)~=true and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true then
        local id=q.id
        local locale=safe(GetLocale)
        if (locale=="enUS" or locale=="enGB") and safe(Q and Q.GetQuestUiMapID,id,false)==1413 and outdoor(1413)==1413 then
            local live=safe(Q and Q.GetQuestObjectives,id)
            if plain(live) and type(live)=="table" and #live==1 then
                local item,need,label,plural,source
                if id==867 then
                    item,need,label,plural,source=5064,8,"Witchwing Talon","Witchwing Talons","Gather them from Witchwing harpies in the northern Barrens."
                elseif id==875 then
                    item,need,label,plural,source=5065,6,"Harpy Lieutenant Ring","Harpy Lieutenant Rings","Loot them from Witchwing Slayers in the northern Barrens."
                else
                    item,need,label,plural,source=5067,1,"Serena's Head","Serena's Head","Defeat Serena Bloodfeather in the northern Barrens and loot her head."
                end
                local phase=verifiedMixedItem(live,item,need,label,plural)
                local ready=safe(Q and Q.ReadyForTurnIn,id)
                if phase=="pending" and q.status=="In log" and (ready==false or ready==0) then
                    local count=field(live[1],"numFulfilled")
                    if number(count) and count>=0 then return ("%s (%d/%d). %s"):format(plural,count,need,source) end
                end
                if phase=="done" then
                    local actor="Darsok Swiftdagger"
                    local tableByQuest=id==876 and AT.ForeverSupplementalTurnInReferences or id~=876 and AT.ObservedQuestTurnIns
                    local refs=tableByQuest and tableByQuest[id]
                    local r=refs and #refs==1 and refs[1]
                    if r and r[1]==1413 and r[4]==1 and r[5]==3449 and r[6]==2 and r[7]==actor
                       and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1413)
                       and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor)
                       and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor) then
                        if q.status=="Turn in" and (ready==true or ready==1) then
                            return "Bring the "..plural.." to Darsok Swiftdagger at the Crossroads."
                        end
                        if q.status=="In log" and (ready==false or ready==0) then
                            return ("%s (%d/%d). When the quest is ready, bring %s to Darsok Swiftdagger at the Crossroads."):format(plural,need,need,need==1 and "it" or "them")
                        end
                    end
                end
            end
        end
    end
    if q.held and q.id==962 and safe(UnitFactionGroup,"player")=="Horde" and exactVisibleProgressHold(962)
        and safe(Q and Q.IsFailed,962)~=true and safe(Q and Q.IsQuestDisabledForSession,962)~=true then
        local locale=safe(GetLocale)
        local chart=safe(Q and Q.GetQuestUiMapID,962,false)
        local info=mapInfo(chart)
        local cave=field(info,"mapType")==4 and field(info,"name")=="Wailing Caverns"
        local ready=safe(Q and Q.ReadyForTurnIn,962)
        local live=safe(Q and Q.GetQuestObjectives,962)
        if (locale=="enUS" or locale=="enGB") and (cave or chart==1413 and outdoor(1413)==1413
                or chart==1456 and field(info,"name")=="Thunder Bluff" and field(info,"mapType")==2)
            and plain(live) and type(live)=="table" and #live==1 then
            local phase=verifiedMixedItem(live,5339,10,"Serpentbloom")
            if phase=="pending" and cave and q.status=="In log" and (ready==false or ready==0) then
                local count=field(live[1],"numFulfilled")
                if number(count) and count>=0 then
                    return ("Serpentbloom (%d/10). Gather Serpentbloom plants in Wailing Caverns."):format(count)
                end
            end
            if phase=="done" then
                local actor="Apothecary Zamah"
                local refs=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[962]
                local r=refs and #refs==1 and refs[1]
                if r and r[1]==1456 and r[4]==1 and r[5]==3419 and r[6]==2 and r[7]==actor
                   and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor)
                   and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor)
                   and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1456) then
                    if q.status=="Turn in" and (ready==true or ready==1) then
                        return "Bring the Serpentbloom to Apothecary Zamah in Thunder Bluff."
                    end
                    if q.status=="In log" and (ready==false or ready==0) then
                        return "Serpentbloom (10/10). When the quest is ready, bring it to Apothecary Zamah in Thunder Bluff."
                    end
                end
            end
        end
    end
    if q.held and (q.id==1491 or q.id==1486) and exactVisibleProgressHold(q.id)
        and safe(Q and Q.IsFailed,q.id)~=true and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true then
        local id=q.id
        local smart=id==1491
        local locale=safe(GetLocale)
        local chart=safe(Q and Q.GetQuestUiMapID,id,false)
        local info=mapInfo(chart)
        local cave=field(info,"mapType")==4 and field(info,"name")=="Wailing Caverns"
        local item,need=smart and 6464 or 6443,smart and 6 or 20
        local label=smart and "Wailing Essence" or "Deviate Hide"
        local plural=smart and label or "Deviate Hides"
        local actor,map,npc=smart and "Mebok Mizzyrix" or "Nalpak",smart and 1413 or 1414,smart and 3446 or 5767
        local place=smart and "Ratchet" or "Wailing Caverns"
        local ready=safe(Q and Q.ReadyForTurnIn,id)
        local live=safe(Q and Q.GetQuestObjectives,id)
        if (locale=="enUS" or locale=="enGB") and (cave or chart==1413 and outdoor(1413)==1413) then
            local phase=plain(live) and type(live)=="table" and #live==1 and verifiedMixedItem(live,item,need,label,plural)
            if phase=="pending" and cave and q.status=="In log" and (ready==false or ready==0) then
                local count=field(live[1],"numFulfilled")
                if number(count) and count>=0 then
                    local source=smart and "ectoplasmic creatures" or "deviate creatures"
                    return ("%s (%d/%d). Collect from %s in Wailing Caverns."):format(plural,count,need,source)
                end
            end
            if phase=="done" and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor)
                and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor)
                and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==map or not smart and q.journeyTurnInMap==chart and cave) then
                -- Nalpak's observed chart is zoomed out. Its matching
                -- actor identifies the handoff, not a usable cave pin.
                local refs=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id]
                local r=refs and #refs==1 and refs[1]
                if r and r[1]==map and r[4]==1 and r[5]==npc and r[6]==0 and r[7]==actor then
                    local action="Bring the "..plural.." to "..actor.." in "..place.."."
                    if q.status=="Turn in" and (ready==true or ready==1) then return action end
                    if q.status=="In log" and (ready==false or ready==0) then
                        return ("%s (%d/%d). When the quest is ready, "):format(plural,need,need)..action:gsub("^Bring","bring")
                    end
                end
            end
        end
    end
    if q.held and (q.id==1487 or q.id==959) and exactVisibleProgressHold(q.id)
        and safe(Q and Q.IsFailed,q.id)~=true and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true then
        local id=q.id
        local port=id==959
        local locale=safe(GetLocale)
        local chart=safe(Q and Q.GetQuestUiMapID,id,false)
        local info=mapInfo(chart)
        local cave=field(info,"mapType")==4 and field(info,"name")=="Wailing Caverns"
        local ready=safe(Q and Q.ReadyForTurnIn,id)
        local live=safe(Q and Q.GetQuestObjectives,id)
        if (locale=="enUS" or locale=="enGB") and (cave or chart==1413 and outdoor(1413)==1413)
            and plain(live) and type(live)=="table" then
            local phase
            local remaining={}
            if port then
                phase=#live==1 and verifiedMixedItem(live,5334,1,"99-Year-Old Port")
                if phase=="pending" then remaining[1]="Loot the 99-Year-Old Port (0/1) from Mad Magglish in Wailing Caverns." end
            elseif #live==4 then
                local targets={
                    {381389,3636,"Deviate Ravager"},{381390,5755,"Deviate Viper"},
                    {381391,5761,"Deviate Shambler"},{381392,5056,"Deviate Dreadfang"},
                }
                local counts,ok={},true
                for _,r in ipairs(live) do
                    if not plain(r) or type(r)~="table" or field(r,"type")~="monster"
                        or not plain(r.objectiveID) or not plain(r.objectiveId) then ok=false;break end
                    local a,b=field(r,"objectiveID"),field(r,"objectiveId")
                    if a~=nil and b~=nil and a~=b then ok=false;break end
                    local credit=a or b
                    local mapped
                    for j,t in ipairs(targets) do if credit==t[1] then mapped=j;break end end
                    local count,need,done=field(r,"numFulfilled"),field(r,"numRequired"),field(r,"finished")
                    if not mapped or counts[mapped]~=nil or not number(count) or count~=floor(count)
                        or count<0 or count>7 or need~=7 or done~=(count==7) then ok=false;break end
                    for _,k in ipairs(yetiActorFields) do
                        local evidence=r[k]
                        if not plain(evidence) or evidence~=nil and evidence~=targets[mapped][2] then ok=false;break end
                    end
                    if not ok then break end
                    counts[mapped]=count
                end
                if ok then
                    for j,t in ipairs(targets) do
                        if counts[j]<7 then remaining[#remaining+1]=("%s (%d/7)"):format(t[3],counts[j]) end
                    end
                    phase=#remaining==0 and "done" or "pending"
                end
            end
            if phase=="pending" and cave and q.status=="In log" and (ready==false or ready==0) then
                return port and remaining[1] or "Still needed in Wailing Caverns: "..table.concat(remaining,"; ").."."
            end
            if phase=="done" then
                local actor,map,npc=port and "Crane Operator Bigglefuzz" or "Ebru",port and 1413 or 1414,port and 3665 or 5768
                local refs=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id]
                local r=refs and #refs==1 and refs[1]
                if r and r[1]==map and r[4]==1 and r[5]==npc and r[6]==0 and r[7]==actor
                    and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor)
                    and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor)
                    and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==map or not port and q.journeyTurnInMap==chart and cave) then
                    if q.status=="Turn in" and (ready==true or ready==1) then
                        return port and "Bring the 99-Year-Old Port to Crane Operator Bigglefuzz in Ratchet."
                            or "Report the four completed hunts to Ebru in Wailing Caverns."
                    end
                    if q.status=="In log" and (ready==false or ready==0) then
                        return port and "Port collected (1/1). Check that the quest is ready before returning to Ratchet."
                            or "All four hunts are complete. Check that the quest is ready before speaking to Ebru."
                    end
                end
            end
        end
    end
    -- These Uldaman quests use different sources despite sharing a
    -- dungeon. Use exact live item credit; never infer an indoor pin.
    if (q.id==709 or q.id==1139 or q.id==1956 or q.id==17 or q.id==2202 or q.id==2204) and q.held
        and exactVisibleProgressHold(q.id) and safe(Q and Q.IsFailed,q.id)~=true then
        local locale=safe(GetLocale)
        local faction=safe(UnitFactionGroup,"player")
        local _,_,class=safe(UnitClass,"player")
        if (locale=="enUS" or locale=="enGB")
            and (q.id~=1139 and q.id~=17 and q.id~=2204 or faction=="Alliance")
            and (q.id~=2202 or faction=="Horde") and (q.id~=1956 or class==8) then
            local item,label,actor,map,area,collect
            local required,alias=1,nil
            if q.id==709 then
                item,label,actor,map,area=4631,"Tablet of Ryun'eh","Theldurin the Lost",1418,"the Badlands"
                collect="Loot the "..label.." from the Ancient Chest in the Sealed Hall, before the instance portal."
            elseif q.id==1139 then
                item,label,actor,map,area=5824,"Tablet of Will","Advisor Belgrum",1455,"Ironforge"
                collect="Loot the Tablet of Will near Galgann Firehammer inside the Uldaman instance."
            elseif q.id==1956 then
                item,label,actor,map,area=8053,"Obsidian Power Source","Tabetha",1445,"Dustwallow Marsh"
                collect="Defeat the Obsidian Sentinel in Uldaman and loot its Obsidian Power Source."
            elseif q.id==2204 then
                item,label,actor,map,area=7672,"Shattered Necklace Power Source","Talvash del Kissel",1455,"Ironforge"
                collect="Defeat Archaedas in Uldaman and loot the Shattered Necklace Power Source."
            else
                local alliance=q.id==17
                item,label,required,alias=8047,"Magenta Fungus Cap",12,"Magenta Fungus Caps"
                actor,map,area=alliance and "Ghak Healtouch" or "Jarkal Mossmeld",
                    alliance and 1432 or 1418,alliance and "Thelsamar" or "Kargath"
                collect="Gather Magenta Fungus Caps from Magenta Cap Clusters in the Uldaman dig-site tunnels."
            end
            local live=safe(Q and Q.GetQuestObjectives,q.id)
            if plain(live) and type(live)=="table" and #live==1 then
                local phase=verifiedMixedItem(live,item,required,label,alias)
                local ready=safe(Q and Q.ReadyForTurnIn,q.id)
                local count=field(live[1],"numFulfilled")
                if q.status=="In log" and phase=="pending" and number(count) and count>=0
                    and ready~=true and ready~=1 then
                    return required>1 and (count.."/"..required..". "..collect) or collect
                end
                if phase=="done"
                    and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==map)
                    and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor)
                    and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor) then
                    local action="Bring the "..(alias and (required.." "..alias) or label).." to "..actor.." in "..area
                    if q.status=="Turn in" and (ready==true or ready==1) then return action.."." end
                    if q.status=="In log" then return action.." when the quest is ready." end
                end
            end
        end
    end
    -- The same quest title covers two items and four separate contacts.
    if q.held and (q.id==2279 or q.id==2280 or q.id==2439 or q.id==2440) then
        local alliance=q.id==2279 or q.id==2439
        local voucher=q.id==2439 or q.id==2440
        local locale=safe(GetLocale)
        if safe(UnitFactionGroup,"player")== (alliance and "Alliance" or "Horde")
            and (locale=="enUS" or locale=="enGB") then
            local item=voucher and 8070 or 6064
            local label=voucher and "Reward Voucher" or "Miniature Platinum Discs"
            local actor=alliance and (voucher and "Dinita Stonemantle" or "High Explorer Magellas")
                or (voucher and "Bena Winterhoof" or "Sage Truthseeker")
            local map=alliance and 1455 or 1456
            local place=alliance and (voucher and "the Vault of Ironforge" or "Ironforge") or "Thunder Bluff"
            local action="Bring the "..label.." to "..actor.." in "..place
            if (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==map)
                and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor)
                and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor) then
                if q.status=="Turn in" then
                    local ready=safe(Q and Q.ReadyForTurnIn,q.id)
                    if plain(ready) and (ready==true or ready==1) then return action.."." end
                elseif q.status=="In log" then
                    local list=safe(Q and Q.GetQuestObjectives,q.id)
                    if type(list)=="table" and #list==1 then
                        local phase=verifiedMixedItem(list,item,1,label)
                        if phase=="pending" and field(list[1],"numFulfilled")==0 then
                            return "0/1. "..action.."."
                        elseif phase=="done" then
                            return action.." when the quest is ready."
                        end
                    end
                end
            end
        end
    end
    if q.id==5862 and q.held and q.status=="In log" and exactVisibleProgressHold(5862)
        and safe(Q and Q.IsFailed,5862)~=true then
        local locale=safe(GetLocale)
        if (locale=="enUS" or locale=="enGB") and AT.LevelGuideHasScarletIllusion() then
            return "Scarlet Illusion is active. Take Tirion's Gift to Highlord Taelan Fordring inside Mardenholde Keep in Hearthglen."
        end
    end
    do
        if q.id==722 and q.held and exactVisibleProgressHold(q.id)
            and safe(Q and Q.IsFailed,q.id)~=true then
            local locale=safe(GetLocale)
            local chart=safe(Q and Q.GetQuestUiMapID,q.id,false)
            local info=positive(chart) and mapInfo(chart)
            local name=field(info,"name")
            local uldaman=field(info,"mapType")==(Enum and Enum.UIMapType and Enum.UIMapType.Dungeon or 4)
                and validName(name) and dungeonKey(name)=="uldaman"
            local objectives=safe(Q and Q.GetQuestObjectives,q.id)
            if (locale=="enUS" or locale=="enGB")
                and (uldaman or chart==1418 and outdoor(chart)==chart)
                and plain(objectives) and type(objectives)=="table" and #objectives==1 then
                local row=objectives[1]
                if field(row,"type")=="item" and field(row,"numRequired")==1
                    and exactWorkCredit(row,{380435,4635,"Hammertoe's Amulet"},yetiItemFields,false,1) then
                    local ready=safe(Q and Q.ReadyForTurnIn,q.id)
                    local have,done=field(row,"numFulfilled"),field(row,"finished")
                    if q.status=="Turn in" and (ready==true or ready==1) and have==1 and done==true
                        and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==chart or q.journeyTurnInMap==1418)
                        and (not validName(q.journeyDialogActor) or q.journeyDialogActor=="Hammertoe Grez")
                        and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor=="Hammertoe Grez") then
                        return "Return Hammertoe's Amulet to Hammertoe Grez in Uldaman."
                    elseif q.status~="Turn in" and (ready==false or ready==0) and have==0 and done==false then
                        return "Defeat Magregan Deepshadow in the Uldaman ruins and loot Hammertoe's Amulet."
                    end
                end
            end
        end
        if q.id==3372 and q.held and exactVisibleProgressHold(q.id)
            and safe(Q and Q.IsFailed,q.id)~=true and safe(IsInInstance)==false
            and safe(Q and Q.GetQuestUiMapID,q.id,false)==1427 and outdoor(1427)==1427 then
            local locale=safe(GetLocale)
            local objectives=safe(Q and Q.GetQuestObjectives,q.id)
            if (locale=="enUS" or locale=="enGB") and plain(objectives) and type(objectives)=="table" and #objectives==1 then
                local row=objectives[1]
                if field(row,"type")=="item" and field(row,"numRequired")==1
                    and exactWorkCredit(row,{382354,10442,"Mysterious Artifact"},yetiItemFields,false,1) then
                    local ready=safe(Q and Q.ReadyForTurnIn,q.id)
                    local have,done=field(row,"numFulfilled"),field(row,"finished")
                    if q.status=="Turn in" and (ready==true or ready==1) and have==1 and done==true
                        and (not q.journeyTurnInMap or q.journeyTurnInMap==1427)
                        and (not validName(q.journeyDialogActor) or q.journeyDialogActor=="Altar of Suntara")
                        and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor=="Altar of Suntara") then
                        return "Place the Mysterious Artifact on the Altar of Suntara in Searing Gorge."
                    elseif q.status~="Turn in" and (ready==false or ready==0) and have==0 and done==false then
                        return "Loot the Twilight Artifact in the northwest hills above the cave in Searing Gorge. The Idolaters guard it; the artifact itself is the objective."
                    end
                end
            end
        end
        if q.id==5214 and q.held and q.status~="Turn in" and exactVisibleProgressHold(q.id)
            and safe(Q and Q.IsFailed,q.id)~=true and safe(IsInInstance)==true then
            local locale=safe(GetLocale)
            local chart=safe(Q and Q.GetQuestUiMapID,q.id,false)
            local info=positive(chart) and mapInfo(chart)
            local name=field(info,"name")
            if (locale=="enUS" or locale=="enGB")
                and chart==safe(M and M.GetBestMapForUnit,"player")
                and field(info,"mapType")==(Enum and Enum.UIMapType and Enum.UIMapType.Dungeon or 4)
                and validName(name) and dungeonKey(name)=="stratholme" then
                local list=safe(Q and Q.GetQuestObjectives,q.id)
                if plain(list) and type(list)=="table" and #list==1 then
                    local item,have,need=heldItemProgressIdentity(q.id,list[1])
                    if item==13172 and have==0 and need==1 then
                        return "Interact with the tobacco at Ezra Grimm's smoke shop to summon him. Defeat Ezra Grimm and loot Grimm's Premium Tobacco."
                    end
                end
            end
        end
        local dungeon=AT.GetAlcazDungeonObjectivesGuideText(q)
        if dungeon then return dungeon end
        local alcaz=AT.GetAlcazChainsGuideText(q)
        if alcaz then return alcaz end
    end
    if AT.IsLevelGuideClueQuest(q.id) and q.status=="Turn in" and q.held then
        local locale=safe(GetLocale)
        local map,actor=AT.GetLevelGuideClueHandoff(q.id)
        if map and (locale=="enUS" or locale=="enGB")
            and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==map)
            and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor)
            and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor) then
            if q.id==79007 then
                return "Interact with the Burned-Out Remains in Westfall to turn in the note. Look for the Nailed Plank nearby to start Stepping Stones."
            end
            if q.id==79008 then
                return "Interact with the Burned-Out Remains in The Barrens to turn in the note. Look for the Nailed Plank nearby to start Stepping Stones."
            end
            if q.id==79192 then
                return "Interact with the Pocket Litter at the mountainside campsite in Stonetalon Mountains to turn in Stepping Stones."
            end
            if q.id==79975 then
                return "Interact with the Messenger Bag inside Thoradin's Wall to turn in Eagle's Fist. Approach from Hillsbrad Foothills and use the broken cart to climb up."
            end
            if q.id==79976 then
                return "Interact with the Hastily Rolled-Up Satchel in the same room as the Messenger Bag inside Thoradin's Wall to finish This Must Be The Place."
            end
            if q.id==79980 then
                return "Interact with the Mound of Dirt on the ledge north of the Pocket Litter campsite in Stonetalon Mountains to turn in Scramble. Watch your footing on the descent."
            end
            return "Interact with the Carved Figurine in Loch Modan to turn in Wet Job."
        end
    end
    if q.status=="Turn in" and q.held then
        if q.id==2278 then
            local ready,locale=safe(Q and Q.ReadyForTurnIn,2278),safe(GetLocale)
            if plain(ready) and (ready==true or ready==1) and (locale=="enUS" or locale=="enGB") then
                return "Activate the same Discs of Norgannon to turn this in. Check the Discs for the follow-up before leaving Uldaman."
            end
        end
        if (q.id==3523 or q.id==3525) and exactVisibleProgressHold(q.id)
            and safe(Q and Q.IsFailed,q.id)~=true and safe(IsInInstance)==true then
            local locale=safe(GetLocale)
            local ready=safe(Q and Q.ReadyForTurnIn,q.id)
            local map=safe(M and M.GetBestMapForUnit,"player")
            local chart=safe(Q and Q.GetQuestUiMapID,q.id,false)
            local info=positive(map) and mapInfo(map)
            local name=field(info,"name")
            local actor=q.id==3523 and "Belnistrasz" or "Belnistrasz's Brazier"
            if (locale=="enUS" or locale=="enGB") and plain(ready) and (ready==true or ready==1)
                and positive(map) and chart==map and field(info,"mapType")==(Enum and Enum.UIMapType and Enum.UIMapType.Dungeon or 4)
                and validName(name) and dungeonKey(name)=="razorfen downs"
                and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==map)
                and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor)
                and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor) then
                if q.id==3525 then
                    -- The scripted escort has no consistently indexed objective.
                    -- Native readiness authorizes guidance, never a room pin.
                    return "Interact with Belnistrasz's Brazier in Razorfen Downs to turn in Extinguishing the Idol."
                end
                local list=safe(Q and Q.GetQuestObjectives,q.id)
                if plain(list) and type(list)=="table" and #list==1 then
                    local row=list[1]
                    if plain(row) and type(row)=="table" and field(row,"type")=="item"
                        and field(row,"finished")==true and field(row,"numFulfilled")==1
                        and exactWorkCredit(row,{382583,10682,"Belnistrasz's Oathstone"},yetiItemFields,false,1) then
                        return "Give Belnistrasz his Oathstone to unlock Extinguishing the Idol."
                    end
                end
            end
        end
        if dungeonExteriorHandoffs[q.id] then
            local map,actor,message=AT.GetHeldDungeonExteriorHandoff(q.id)
            local locale=safe(GetLocale)
            if map and (locale=="enUS" or locale=="enGB")
                and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==map)
                and (not validName(q.journeyDialogActor) or q.journeyDialogActor==actor)
                and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==actor) then return message end
        end
        -- The lift is a landmark, not a known boarding point or a path
        -- through the cliff. Don't infer whether the player is on top.
        if q.id==4542 and safe(UnitFactionGroup,"player")=="Horde"
            and exactVisibleProgressHold(q.id) and safe(Q and Q.IsFailed,q.id)~=true
            and safe(IsInInstance)==false and outdoor(safe(M and M.GetBestMapForUnit,"player"))==1441
            and safe(Q and Q.GetQuestUiMapID,q.id,false)==1441
            and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1441)
            and (not validName(q.journeyDialogActor) or q.journeyDialogActor=="Cliffwatcher Longhorn")
            and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor=="Cliffwatcher Longhorn") then
            local ready=safe(Q and Q.ReadyForTurnIn,q.id)
            local locale=safe(GetLocale)
            if plain(ready) and (ready==true or ready==1) and (locale=="enUS" or locale=="enGB") then
                return "Bring the Urgent Message to Cliffwatcher Longhorn at Freewind Post. If you're below the outpost, take the Freewind Post lift up."
            end
        end
        local onyxiaMap,onyxiaActor
        if q.id==6502 or q.id==6601 or q.id==6602 then
            onyxiaMap,onyxiaActor=AT.GetHeldOnyxiaAttunementHandoff(q.id,safe(Q and Q.GetQuestObjectives,q.id))
        end
        if onyxiaMap and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==onyxiaMap)
            and (not validName(q.journeyDialogActor) or q.journeyDialogActor==onyxiaActor)
            and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==onyxiaActor) then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                if q.id==6502 then
                    return "Bring the Blood of the Black Dragon Champion to Haleh in Winterspring. Keep the Drakefire Amulet reward in your bags for Onyxia's Lair."
                end
                if q.id==6602 then
                    return "Find Rexxar on the roads of Desolace and give him the Blood of the Black Dragon Champion. Keep the Drakefire Amulet reward in your bags for Onyxia's Lair."
                end
                return "Find Rexxar on the roads of Desolace and show him the Dull Drakefire Amulet."
            end
        end
        if q.id>=6582 and q.id<=6585 then
            local map,action=AT.GetHeldOnyxiaSkullPhase(q.id,safe(Q and Q.GetQuestObjectives,q.id))
            if action and map==1445 and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==map)
                and (not validName(q.journeyDialogActor) or q.journeyDialogActor=="Emberstrife")
                and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor=="Emberstrife") then return action end
        end
        if q.id==95283 or q.id==95284 or q.id==95285 then
            local locale=safe(GetLocale)
            local chart,recipient,place=AT.GetLevelGuideAlcazBriefing(q.id)
            if chart and (locale=="enUS" or locale=="enGB")
                and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==chart)
                and (not validName(q.journeyDialogActor) or q.journeyDialogActor==recipient)
                and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor==recipient) then
                return "Turn in to "..recipient..(q.id==95283 and " in " or " on ")..place.."."
            end
        end
        if q.id==95263 or q.id==95483 then
            local locale=safe(GetLocale)
            local chart,recipient=AT.GetLevelGuideAlcazReport(q.id)
            if chart and (locale=="enUS" or locale=="enGB")
                and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==chart) then
                return "Deliver the report to "..recipient.."."
            end
        end
        if q.id==95267 and q.held and exactVisibleProgressHold(95267)
            and safe(Q and Q.IsFailed,95267)~=true then
            local locale=safe(GetLocale)
            local ready=safe(Q and Q.ReadyForTurnIn,95267)
            if (locale=="enUS" or locale=="enGB") and (ready==true or ready==1)
                and safe(Q and Q.GetQuestUiMapID,95267,false)==2548 and outdoor(2548)==2548
                and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==2548)
                and (not validName(q.journeyDialogActor) or q.journeyDialogActor=="Argo Brinewhistle")
                and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor=="Argo Brinewhistle")
                and verifiedMixedItem(safe(Q and Q.GetQuestObjectives,95267),268633,1,"Sea Monster's Head")=="done" then
                return "Bring the Sea Monster's Head to Argo Brinewhistle in Powderfuse Port."
            end
        end
        local function withTurnInTips(instruction)
            -- Blizzard's Dec 8 Forever fix is conditional, not a diagnosis.
            -- These three exact final lessons teach the level-40 class mount.
            if q.id==1661 or q.id==94971 or q.id==4490 then
                local locale=safe(GetLocale)
                local _,_,class=safe(UnitClass,"player")
                local faction=safe(UnitFactionGroup,"player")
                local _,_,race=safe(UnitRace,"player")
                if locale=="enUS" or locale=="enGB" then
                    local mount
                    if q.id==4490 and class==9 and (faction=="Alliance" or faction=="Horde") then mount="Felsteed"
                    elseif class==2 and (q.id==1661 and faction=="Alliance" or q.id==94971 and faction=="Horde" and race==5) then mount="Warhorse" end
                    if mount then
                        return instruction.." If Apprentice Riding is missing after the lesson, try summoning your "..mount.."."
                    end
                end
                return instruction
            end
            if q.id==6032 then
                local locale=safe(GetLocale)
                if (locale=="enUS" or locale=="enGB")
                    and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1448)
                    and (not validName(q.journeyDialogActor) or q.journeyDialogActor=="Meilosh")
                    and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor=="Meilosh") then
                    -- Blizzard's Dec 8 Forever hotfix: this is a recovery
                    -- threshold, not evidence a character lacks the recipe.
                    return instruction.." If you're missing Mooncloth Boots after turning this in, speak to Meilosh with Tailoring above 240."
                end
                return instruction
            end
            if q.id~=6502 and q.id~=6602 then return instruction end
            local locale=safe(GetLocale)
            local faction=safe(UnitFactionGroup,"player")
            if (locale=="enUS" or locale=="enGB") and faction==(q.id==6502 and "Alliance" or "Horde") then
                return instruction.." Keep the Drakefire Amulet reward in your bags to enter Onyxia's Lair; you don't need to equip it."
            end
            return instruction
        end
        if q.id==96337 and AT.GetLevelGuideConneryMap()
            and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1436) then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                return "Turn in at Connery's Trunk in Westfall."
            end
        end
        if q.id==96376 or q.id==96377 or q.id==96379 then
            local locale=safe(GetLocale)
            local map,contact=AT.GetLevelGuideStateSecretsContact(q.id)
            if map and (locale=="enUS" or locale=="enGB")
                and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==map) then
                return "Turn in the Document Box to "..contact.."."
            end
        end
        local actor=q.journeyDialogActor or q.journeyTurnInActor
        if validName(actor) then return withTurnInTips("Turn in to "..actor..".") end
        -- This is a passive handoff label. A verified recipient/area is
        -- useful even when there is no legal waypoint for the step.
        local origin=outdoorForPlayer()
        local destination,recipient=safe(AT.GetLevelGuideReadyHandoff,q,origin)
        if positive(destination) and validName(recipient) then
            local area=destination~=origin and field(mapInfo(destination),"name")
            return withTurnInTips("Turn in to "..recipient..(validName(area) and (" in "..area) or "")..".")
        end
        local garments=heldPriestGarments[q.id]
        local locale=safe(GetLocale)
        local faction=safe(UnitFactionGroup,"player")
        local _,_,class=safe(UnitClass,"player")
        if garments and class==5 and faction==(garments[2]==1 and "Alliance" or "Horde")
            and (locale=="enUS" or locale=="enGB") and safe(IsInInstance)==false
            and (not destination or destination==garments[1])
            and (not q.journeyTurnInMap or q.journeyTurnInMap==garments[1]) then
            return "Turn in to "..garments[6].."."
        end
        if q.id==2240 and faction=="Alliance" and (locale=="enUS" or locale=="enGB")
            and (not positive(destination) or destination==1455)
            and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1455) then
            return "Turn in to Prospector Stormpike in Ironforge."
        end
        if (q.id==1360 and faction=="Alliance" or q.id==2342 and faction=="Horde")
            and (locale=="enUS" or locale=="enGB") then
            local map=q.id==1360 and 1455 or 1458
            if (not positive(destination) or destination==map)
                and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==map) then
                return q.id==1360 and "Turn in to Krom Stoutarm in Ironforge."
                    or "Turn in to Patrick Garrett in the Undercity."
            end
        end
        if q.id==2418 and (locale=="enUS" or locale=="enGB")
            and (not positive(destination) or destination==1418)
            and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1418) then
            return "Turn in to Rigglefuzz in the Badlands."
        end
        if q.id==2991 and faction=="Alliance" and (locale=="enUS" or locale=="enGB")
            and (not positive(destination) or destination==1419)
            and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==1419)
            and (not validName(q.journeyDialogActor) or q.journeyDialogActor=="Thadius Grimshade")
            and (not validName(q.journeyTurnInActor) or q.journeyTurnInActor=="Thadius Grimshade") then
            return "Turn in to Thadius Grimshade in the Blasted Lands."
        end
        local handoff=exactColdHandoffs[q.id]
        if handoff and (not handoff[4] or handoff[4]==class and (faction=="Alliance" or faction=="Horde"))
            and (not handoff[3] or faction==handoff[3])
            and (not handoff[5] or handoff[5]==select(3,safe(UnitRace,"player")))
            and (not positive(destination) or destination==handoff[1])
            and (not positive(q.journeyTurnInMap) or q.journeyTurnInMap==handoff[1]) then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then return withTurnInTips("Turn in to "..handoff[2]..".") end
        end
        if not handoff then
            local caption=referenceHandoffCaption(q,origin,destination)
            if caption then return withTurnInTips(caption) end
        end
        return withTurnInTips("Turn in this quest.")
    end
    if q.status=="In log" and q.held then
        if q.id==2278 then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                return "Speak with the Lore Keeper of Norgannon and finish the dialogue in Uldaman."
            end
        end
        local scoped,_,legCaption=verifiedDungeonLeg(q)
        if scoped then return legCaption end
        if mixedDungeonQuests[q.id] then local _,caption=mixedDungeonObjective(q);return caption end
        local split=q.journeySplitDungeonProgress
        if split~=nil then
            if (q.id==96075 or q.id==96076 or q.id==96087 or q.id==96088) and exactVisibleProgressHold(q.id) and safe(Q and Q.IsFailed,q.id)~=true
                and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true then
                local locale=safe(GetLocale)
                local ready=safe(Q and Q.ReadyForTurnIn,q.id)
                if (locale=="enUS" or locale=="enGB") and ready~=true and ready~=1 then
                    local fresh=splitDungeonProgress(q.id,AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q.id],
                        safe(Q and Q.GetQuestObjectives,q.id))
                    local map=fresh and fresh.verifiedBossSources
                    local exact=map and map[q.journeySplitDungeonID]
                    if validName(exact) then return exact end
                end
            end
            local text=type(split)=="table" and type(split.pendingText)=="table" and split.pendingText[q.journeySplitDungeonID]
            if type(split)=="table" and split[q.journeySplitDungeonID]==false
                and split.pending==1 and validName(split.remainingDungeon) then
                return "Objectives complete here. Continue in "..split.remainingDungeon.."."
            end
            return validName(text) and ("Next objective: "..text) or "Open the quest log to check remaining objectives."
        end
        local list=safe(Q and Q.GetQuestObjectives,q.id)
        -- Three distinct Galak counters. Live counts beat the static full list.
        if q.id==4841 and exactVisibleProgressHold(4841)
            and safe(UnitFactionGroup,"player")=="Horde" and safe(IsInInstance)==false
            and safe(Q and Q.IsFailed,4841)~=true
            and safe(Q and Q.GetQuestUiMapID,4841,false)==1441 and outdoor(1441)==1441
            and plain(list) and type(list)=="table" and #list==3 then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local function count(spec)
                    local have
                    for _,o in ipairs(list) do
                        if plain(o) and type(o)=="table" then
                            local t=field(o,"text")
                            local label,n,goal
                            if validName(t) then label,n,goal=t:match("^(.+) slain:%s*(%d+)%s*/%s*(%d+)%s*$") end
                            local actual=field(o,"numFulfilled")
                            local done=field(o,"finished")
                            local kind=field(o,"type")
                            if label==spec[2] then
                                if have~=nil or (kind~="monster" and kind~="kill") or not number(actual)
                                    or actual~=tonumber(n) or field(o,"numRequired")~=spec[3]
                                    or tonumber(goal)~=spec[3] or actual>spec[3]
                                    or type(done)~="boolean" or done~=(actual==spec[3]) then return end
                                for _,key in ipairs({"npcID","creatureID","monsterID","objectID","objectId"}) do
                                    local id=o[key]
                                    if not plain(id) or id~=nil and id~=spec[1] then return end
                                end
                                have=actual
                            end
                        end
                    end
                    return have and spec[3]-have
                end
                local pending,valid={},true
                for _,spec in ipairs({{4094,"Galak Scout",12},{4093,"Galak Wrangler",10},{4096,"Galak Windchaser",6}}) do
                    local remaining=count(spec)
                    if remaining==nil then valid=false;break end
                    if remaining>0 then pending[#pending+1]=remaining.." "..spec[2]..(remaining==1 and "" or "s") end
                end
                if valid and #pending>0 then
                    if #pending>1 then pending[#pending-1]=pending[#pending-1].." and "..table.remove(pending) end
                    return "Remaining: "..table.concat(pending,", ").."."
                end
            end
        end
        local loreChart,loreInstruction=AT.GetLevelGuideLoreTravelChart(q)
        if loreChart then return loreInstruction end
        -- The catalog area and hand-in are not where the book is found.
        if q.id==1154 and exactVisibleProgressHold(1154)
            and safe(IsInInstance)==false and safe(Q and Q.IsFailed,1154)~=true
            and type(list)=="table" and #list==1 then
            local locale=safe(GetLocale)
            local chart=safe(Q and Q.GetQuestUiMapID,1154,false)
            if (chart==1440 or chart==1441 or chart==1442) and outdoor(chart)==chart
                and (locale=="enUS" or locale=="enGB") and verifiedMixedItem(list,5860,1,"Legacy of the Aspects")=="pending" then
                return "Find Legacy of the Aspects deep inside Dor'danil Barrow Den in southern Ashenvale."
            end
        end
        -- Quest #1151 needs the fragments from creature #4499, not a kill counter.
        if q.id==1151 and exactVisibleProgressHold(1151)
            and safe(IsInInstance)==false and safe(Q and Q.IsFailed,1151)~=true
            and safe(Q and Q.GetQuestUiMapID,1151,false)==1441 and outdoor(1441)==1441
            and type(list)=="table" and #list==1 then
            local locale=safe(GetLocale)
            if (locale=="enUS" or locale=="enGB") and verifiedMixedItem(list,5844,1,"Fragments of Rok'Alim")=="pending" then
                return "Defeat Rok'Alim the Pounder in Thousand Needles and loot the Fragments of Rok'Alim."
            end
        end
        -- Grenka is summoned by the food interaction; the item count alone does not explain it.
        if q.id==1150 and exactVisibleProgressHold(1150)
            and safe(UnitFactionGroup,"player")=="Horde" and safe(IsInInstance)==false
            and safe(Q and Q.IsFailed,1150)~=true
            and safe(Q and Q.GetQuestUiMapID,1150,false)==1441 and outdoor(1441)==1441
            and type(list)=="table" and #list==1 then
            local locale=safe(GetLocale)
            if (locale=="enUS" or locale=="enGB") and verifiedMixedItem(list,5843,1,"Grenka's Claw")=="pending" then
                return "Enter Roguefeather Den west of Freewind Post and destroy the harpies' food. Survive the attack, defeat Grenka Bloodscreech, and loot her claw."
            end
        end
        -- #4821 describes two possible search areas, not one exact egg spawn.
        if q.id==4821 and exactVisibleProgressHold(4821)
            and safe(UnitFactionGroup,"player")=="Horde" and safe(IsInInstance)==false
            and safe(Q and Q.IsFailed,4821)~=true
            and safe(Q and Q.GetQuestUiMapID,4821,false)==1441 and outdoor(1441)==1441
            and type(list)=="table" and #list==1 then
            local locale=safe(GetLocale)
            if (locale=="enUS" or locale=="enGB") and verifiedMixedItem(list,12467,1,"Alien Egg")=="pending" then
                return "Search the serpent dens south or northeast of Freewind Post for the Alien Egg."
            end
        end
        -- #5064 is three distinct items, not an ordered sequence or a kill.
        if q.id==5064 and exactVisibleProgressHold(5064)
            and safe(UnitFactionGroup,"player")=="Horde" and safe(IsInInstance)==false
            and safe(Q and Q.IsFailed,5064)~=true
            and safe(Q and Q.GetQuestUiMapID,5064,false)==1441 and outdoor(1441)==1441
            and type(list)=="table" and #list==3 then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local one=verifiedMixedItem(list,12765,1,"Secret Note #1")
                local two=verifiedMixedItem(list,12766,1,"Secret Note #2")
                local three=verifiedMixedItem(list,12768,1,"Secret Note #3")
                if one and two and three then
                    local pending={}
                    if one=="pending" then pending[#pending+1]="#1" end
                    if two=="pending" then pending[#pending+1]="#2" end
                    if three=="pending" then pending[#pending+1]="#3" end
                    if #pending==3 then return "Look for all three Secret Notes in Darkcloud Pinnacle." end
                    if #pending==2 then return "Look for Secret Notes "..table.concat(pending," and ").." in Darkcloud Pinnacle." end
                    if #pending==1 then return "Look for Secret Note "..pending[1].." in Darkcloud Pinnacle." end
                end
            end
        end
        -- Blizzard's Forever hotfix confirms the nest interaction at sub-60.
        -- Use the actual feather objective; do not substitute a kill or guessed nest pin.
        if (q.id==92609 or q.id==95027) and exactVisibleProgressHold(q.id)
            and safe(UnitFactionGroup,"player")== (q.id==92609 and "Horde" or "Alliance")
            and safe(IsInInstance)==false and safe(Q and Q.IsFailed,q.id)~=true
            and safe(Q and Q.GetQuestUiMapID,q.id,false)==2482 and outdoor(2482)==2482
            and type(list)=="table" and #list==1 then
            local locale=safe(GetLocale)
            if (locale=="enUS" or locale=="enGB")
                and verifiedMixedItem(list,253341,9,"Hyjal Owl Feather")=="pending" then
                local where=q.id==95027 and " south into the valley" or " in Mount Hyjal"
                return ("Loot Hyjal Owl Nests%s for Hyjal Owl Feathers: %d/9."):format(where,field(list[1],"numFulfilled"))
            end
        end
        if q.id==2459 and exactVisibleProgressHold(2459)
            and safe(UnitFactionGroup,"player")=="Alliance"
            and safe(Q and Q.IsFailed,2459)~=true
            and safe(Q and Q.GetQuestUiMapID,2459,false)==1438 and outdoor(1438)==1438
            and type(list)=="table" and #list==2 then
            local locale=safe(GetLocale)
            local jewel=verifiedMixedItem(list,8050,1,"Tallonkai's Jewel")
            if (locale=="enUS" or locale=="enGB") and jewel then
                local kills
                for _,o in ipairs(list) do
                    local caption=field(o,"text")
                    local n,need=field(o,"numFulfilled"),field(o,"numRequired")
                    local kind,done=field(o,"type"),field(o,"finished")
                    local label="Gnarlpine Mystic slain"
                    if (kind=="monster" or kind=="kill") and number(n) and n==floor(n)
                        and n<=7 and need==7 and done==(n==7)
                        and (caption==label or caption==label..": "..n.."/7") then
                        local exact=true
                        for _,k in ipairs(yetiActorFields) do
                            local v=o[k]
                            if not plain(v) or v~=nil and v~=7235 then exact=false;break end
                        end
                        if exact then kills=n end
                    end
                end
                if kills then
                    local progress=kills<7 and (" Gnarlpine Mystics: %d/7."):format(kills) or ""
                    if jewel=="pending" then
                        local count=safe((C_Item and C_Item.GetItemCount) or GetItemCount,8049,false,false,false)
                        if positive(count) then return "Open the Gnarlpine Necklace in your bags to get Tallonkai's Jewel."..progress end
                        if count==0 then return "Defeat Ferocitas and loot the Gnarlpine Necklace. Open it for Tallonkai's Jewel."..progress end
                        return "Get Tallonkai's Jewel by opening the Gnarlpine Necklace dropped by Ferocitas."..progress
                    elseif kills<7 then
                        return ("Finish defeating Gnarlpine Mystics: %d/7. Tallonkai's Jewel is already collected."):format(kills)
                    end
                end
            end
        end
        -- Ti'ik's head is party loot for players with this exact quest.
        -- Do not promote one of the scripted actors into a cave waypoint.
        if q.id==98203 and exactVisibleProgressHold(98203)
            and safe(UnitFactionGroup,"player")=="Horde"
            and safe(Q and Q.IsFailed,98203)~=true
            and safe(Q and Q.GetQuestUiMapID,98203,false)==1425 and outdoor(1425)==1425
            and type(list)=="table" and #list==1 then
            local locale=safe(GetLocale)
            local ready=safe(Q and Q.ReadyForTurnIn,98203)
            if (locale=="enUS" or locale=="enGB") and (ready==false or ready==0)
                and verifiedMixedItem(list,279913,1,"Ti'ik's Head")=="pending" then
                return "Defeat Witch Doctor Ti'ik in the cave west of Hiri'watha. Group members on this quest can each loot his head."
            end
        end
        -- Only the current, held Alliance escort can get this hint.
        if q.id==94927 and exactVisibleProgressHold(94927)
            and safe(UnitFactionGroup,"player")=="Alliance"
            and safe(Q and Q.IsFailed,94927)~=true
            and safe(Q and Q.GetQuestUiMapID,94927,false)==2548 and outdoor(2548)==2548
            and type(list)=="table" and #list==1 then
            local locale=safe(GetLocale)
            local row=list[1]
            local text=field(row,"text")
            local suffix="Help Dunston break out of Bolder'ok"
            local kind=field(row,"type")
            if (locale=="enUS" or locale=="enGB") and (kind=="event" or kind=="monster")
                and (text==suffix or text==suffix..": 0/1")
                and field(row,"numFulfilled")==0 and field(row,"numRequired")==1 and field(row,"finished")==false then
                return "Stay with Dunston as he escapes Bolder'ok. Keep following when he runs near the end."
            end
        end
        -- Native quest 95267: the bait is a provided tool, not the drop.
        -- The official party-loot hotfix does not change objective completion.
        if q.id==95267 and exactVisibleProgressHold(95267) and safe(Q and Q.IsFailed,95267)~=true then
            local locale=safe(GetLocale)
            local ready=safe(Q and Q.ReadyForTurnIn,95267)
            if (locale=="enUS" or locale=="enGB") and (ready==false or ready==0)
                and plain(list) and type(list)=="table" and (#list==1 or #list==2)
                and verifiedMixedItem(list,268633,1,"Sea Monster's Head")=="pending" then
                return "Use the Big Ball o' Bait at the fresh wreckage by the murloc islands. Defeat the sea monster and loot its head. Party members can each loot the quest item."
            end
        end
        if q.id==7728 and exactVisibleProgressHold(7728) and safe(Q and Q.IsFailed,7728)~=true then
            local locale=safe(GetLocale)
            if (locale=="enUS" or locale=="enGB") and type(list)=="table" and #list==2 then
                local tuyere=verifiedMixedItem(list,18959,1,"Smithing Tuyere")
                local spyglass=verifiedMixedItem(list,18960,1,"Lookout's Spyglass")
                if tuyere and spyglass then
                    local tools={}
                    if tuyere=="pending" then tools[#tools+1]="Loot the Smithing Tuyere from a Dark Iron Steamsmith." end
                    if spyglass=="pending" then tools[#tools+1]="Loot the Lookout's Spyglass from a Dark Iron Lookout." end
                    if #tools>0 then return table.concat(tools," ") end
                end
            end
        end
        if q.id==7044 and exactVisibleProgressHold(7044) and safe(Q and Q.IsFailed,7044)~=true then
            local locale=safe(GetLocale)
            local ready=safe(Q and Q.ReadyForTurnIn,7044)
            if (locale=="enUS" or locale=="enGB") and plain(ready) and ready~=true and ready~=1
                and type(list)=="table" and #list==2 then
                local diamond=verifiedMixedItem(list,17703,1,"Celebrian Diamond")
                local rod=verifiedMixedItem(list,17702,1,"Celebrian Rod")
                local function component(o)
                    if not plain(o) or type(o)~="table" then return end
                    local a,b=o.objectiveID,o.objectiveId
                    if not plain(a) or not plain(b) or a~=nil and b~=nil and a~=b then return end
                    local id=a or b
                    if id~=383743 and id~=383744 then return end
                    if exactWorkCredit(o,{id,17703,"Celebrian Diamond"},yetiItemFields,true,1)
                        or exactWorkCredit(o,{id,17702,"Celebrian Rod"},yetiItemFields,true,1) then return id end
                end
                local a,b=component(list[1]),component(list[2])
                if diamond and rod and a and b and a~=b then
                    if diamond=="pending" and rod=="pending" then
                        return "Loot the Celebrian Diamond from Lord Vyletongue and the Celebrian Rod from Noxxion."
                    elseif diamond=="pending" then
                        return "Loot the remaining Celebrian Diamond from Lord Vyletongue."
                    elseif rod=="pending" then
                        return "Loot the remaining Celebrian Rod from Noxxion."
                    end
                    return "Both scepter pieces are collected. Check that the quest is ready, then speak to Celebras the Redeemed."
                end
            end
        end
        if (q.id==7029 or q.id==7041) and exactVisibleProgressHold(q.id) and safe(Q and Q.IsFailed,q.id)~=true
            and safe(UnitFactionGroup,"player")== (q.id==7029 and "Horde" or "Alliance") then
            local locale=safe(GetLocale)
            local ready=safe(Q and Q.ReadyForTurnIn,q.id)
            if (locale=="enUS" or locale=="enGB") and plain(ready) and ready~=true and ready~=1
                and type(list)=="table" and #list==2 then
                local credit=q.id==7029 and 383835 or 383899
                local vines,vial
                for _,o in ipairs(list) do
                    if field(o,"type")=="monster" and exactWorkCredit(o,{credit,13696,"Vylestem Vines healed"},yetiActorFields,true,8) then
                        vines=o
                    elseif field(o,"type")=="item" and exactWorkCredit(o,{credit+1,17696,"Filled Cerulean Vial"},yetiItemFields,true,1) then
                        vial=o
                    end
                end
                local phase=vial and verifiedMixedItem(list,17696,1,"Filled Cerulean Vial")
                local n,done=field(vines,"numFulfilled"),field(vines,"finished")
                local text=field(vines,"text")
                if phase and number(n) and n==floor(n) and n>=0 and n<=8
                    and done==(n==8) and field(vines,"numRequired")==8
                    and (not text or text=="Vylestem Vines healed" or text==("Vylestem Vines healed: %d/8"):format(n)) then
                    if phase=="pending" then
                        return "Use the Coated Cerulean Vial at Maraudon's orange crystal pool."
                    elseif n<8 then
                        return ("%d/8 vines healed. Use the Filled Cerulean Vial on Vylestem Vines, then defeat each Noxxious Scion."):format(n)
                    end
                    return "8/8 vines healed. Check that the quest is ready before returning to "
                        ..(q.id==7029 and "Vark Battlescar in Shadowprey Village." or "Talendria in Nijel's Point.")
                end
            end
        end
        if q.id==7067 and exactVisibleProgressHold(7067) and safe(Q and Q.IsFailed,7067)~=true then
            local locale=safe(GetLocale)
            local ready=safe(Q and Q.ReadyForTurnIn,7067)
            if (locale=="enUS" or locale=="enGB") and plain(ready) and ready~=true and ready~=1
                and type(list)=="table" and (#list==1 or #list==2)
                and verifiedMixedItem(list,17758,1,"Amulet of Union")=="pending"
                and (#list==1 or verifiedMixedItem(list,17757,1,"Amulet of Spirits")) then
                for _,row in ipairs(list) do
                    if exactWorkCredit(row,{383776,17758,"Amulet of Union"},yetiItemFields,true,1) then
                        -- Client spell 21957 combines all five distinct gems
                        -- with the Amulet of Spirits. Bags are not quest credit.
                        local count=(C_Item and C_Item.GetItemCount) or GetItemCount
                        local union=safe(count,17758,false,false,false)
                        if positive(union) then
                            return "Amulet of Union is in your bags. Check that the quest is ready before returning to the Centaur Pariah."
                        end
                        local spirit=safe(count,17757,false,false,false)
                        if spirit==0 then
                            return "Loot the Amulet of Spirits from the Nameless Prophet near the Maraudon entrance."
                        end
                        if positive(spirit) then
                            local names={"Kolk","Gelk","Magra","Maraudos","Veng"}
                            local missing,readable={},true
                            for i,name in ipairs(names) do
                                local n=safe(count,17760+i,false,false,false)
                                if n==0 then missing[#missing+1]=name
                                elseif not positive(n) then readable=false;break end
                            end
                            if readable then
                                if #missing==0 then return "Use any Khan gem to make the Amulet of Union." end
                                local last=table.remove(missing)
                                local remainder=#missing==0 and last or table.concat(missing,", ").." and "..last
                                return ("%d/5 Khan gems. Use the Amulet of Spirits on the spirits of %s."):format(4-#missing,remainder)
                            end
                        end
                        return "Use the Amulet of Spirits on the five Khan spirits, then use one of their gems once you have all five."
                    end
                end
            end
        end
        if q.id==94829 then
            local action=AT.GetLevelGuideMementosAction(list)
            if action then return action end
        end
        if q.id>=6582 and q.id<=6585 then
            local map,action=AT.GetHeldOnyxiaSkullPhase(q.id,list)
            if action and map~=1445 then return action end
        end
        if q.id==4903 then
            local action=AT.GetHeldWarlordsCommandAction(list)
            if action then return action end
        end
        if q.id==79963 then
            local action=AT.GetHeldAeonasHealingAction(list)
            if action then return action end
        end
        if q.id==79946 then
            local action=AT.GetHeldAeonasBriefingAction(list)
            if action then return action end
        end
        if q.id==79945 then
            local action=AT.GetHeldKatherineOrdersAction(list)
            if action then return action end
        end
        local groupAction=AT.GetHeldDiscoveryGroupAction(q.id,list)
        if groupAction then return groupAction end
        local discovery=AT.GetNativeDiscoveryStep(q.id)
        if discovery and type(list)=="table" and #list==1 then
            local row=list[1]
            local caption=discovery[3]
            local live=field(row,"text")
            if field(row,"finished")==false and field(row,"type")== (discovery[9] or "talkTo")
                and (not validName(live) or live==caption or live==caption..": 0/1")
                and AT.GetHeldLevelGuideInteractionProgressText(q.id,row)==caption..": 0/1" then
                return discovery[4]
            end
        end
        do
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local map,name=AT.GetLevelGuideCraftWritMap(q.id)
                if map then
                    local reminder="Delivery area: "..name..". Keep the writ with you."
                    if list==nil or type(list)=="table" and next(list)==nil then
                        return "Gather the requested goods. "..reminder
                    end
                    if type(list)=="table" then
                        for _,o in ipairs(list) do
                            local line=field(o,"text")
                            if field(o,"finished")==false and validName(line) and line:find("%S") then
                                return "Next objective: "..line..". "..reminder
                            end
                        end
                    end
                end
            end
        end
        if q.id==96337 and AT.GetLevelGuideConneryMap() and type(list)=="table" and #list==1 then
            local locale=safe(GetLocale)
            local row=list[1]
            local id,alias=field(row,"objectiveID"),field(row,"objectiveId")
            local object,other=field(row,"objectID"),field(row,"objectId")
            local caption=field(row,"text")
            if (locale=="enUS" or locale=="enGB") and (id==472910 or alias==472910)
                and (id==nil or id==472910) and (alias==nil or alias==472910)
                and (object==nil or object==653847) and (other==nil or other==653847)
                and field(row,"type")=="gameObject" and field(row,"finished")==false
                and (caption=="Find Mason Connery's Treasure" or caption=="Find Mason Connery's Treasure: 0/1") then
                return "Follow Mason Connery's note to the Loose Floorboard in Westfall. Interact with the floorboard first."
            end
        end
        if q.id==96376 or q.id==96377 or q.id==96379 then
            local locale=safe(GetLocale)
            if (locale=="enUS" or locale=="enGB") and AT.GetLevelGuideStateSecretsContact(q.id)
                and verifiedMixedItem(list,274041,1,"Document Box")=="pending"
                and safe((C_Item and C_Item.GetItemCount) or GetItemCount,274041,false,false)==0 then
                return "The Document Box comes from Connery's Trunk in Westfall. If you already claimed it, check your bags or bank."
            end
        end
        -- Official Dec 8 hotfix: only post-change fulfilled writs carry
        -- into Special Deliveries. Never reconstruct that tally from items.
        do
            local area,hired=AT.GetLevelGuideWritHotfixContext(q.id,q.name)
            if area then
                local noun=hired and "stocked Waylaid Crates" or "Craftsman's Writs"
                local reminder=hired and "Deliver three more stocked Waylaid Crates."
                    or "Fulfill three Craftsman's Writs. Writs fulfilled since the hotfix can already count."
                if list==nil or type(list)=="table" and next(list)==nil then return reminder end
                if type(list)=="table" and #list==1 then
                    local row=list[1]
                    local n,total,done=field(row,"numFulfilled"),field(row,"numRequired"),field(row,"finished")
                    local label,kind=field(row,"text"),field(row,"type")
                    if number(n) and n>=0 and n<=3 and n==floor(n) and total==3
                        and type(done)=="boolean" and done==(n==3)
                        and (kind=="event" or kind=="object" or kind=="gameObject") and validName(label) then
                        local l=key(label)
                        local need=hired and l:find("crate",1,true) or not hired and l:find("writ",1,true)
                        local count,max=label:match(":%s*(%d+)%s*/%s*(%d+)%s*$")
                        if need and (not count or tonumber(count)==n and tonumber(max)==3) then
                            return ("%d/3 %s. "):format(n,noun)..(done and "Turn in when the quest is ready." or reminder)
                        end
                    end
                end
            end
        end
        -- Three exact Dalaran combat quests. Power Overwhelming's
        -- generic “Mana Elemental” description means Arcanic Enigma,
        -- not Mana Echoes or any other mana enemy.
        do
            local id=q.id
            local alliance=id==92457 or id==92489
            if (alliance or id==96986) and safe(UnitFactionGroup,"player")== (alliance and "Alliance" or "Horde") then
                local locale=safe(GetLocale)
                if locale=="enUS" or locale=="enGB" then
                    local targets,action,recipient
                    if id==92457 then
                        targets={{247003,"Seeking Remnant",8},{247001,"Saturated Remnant",8},{246600,"Mana Echo",8}}
                        action="Defeat 8 Seeking Remnants, 8 Saturated Remnants and 8 Mana Echoes"
                        recipient="the Image of Archmage Modera outside Dalaran"
                    elseif id==92489 then
                        targets={{246016,"Arcanic Enigma",1}};action="Defeat Arcanic Enigma"
                        recipient="High Sorcerer Andromath in Stormwind City"
                    else
                        targets={{247126,"Atrexis the Grave Knight",1}};action="Defeat Atrexis the Grave Knight"
                        recipient="Melisara in Tarren Mill"
                    end
                    if list==nil or type(list)=="table" and next(list)==nil then
                        return action.." in the City of Dalaran. Return to "..recipient.."."
                    end
                    if type(list)=="table" and #list==#targets then
                        local seen,ok={},true
                        for _,o in ipairs(list) do
                            if not plain(o) or type(o)~="table" then ok=false;break end
                            local kind,label=field(o,"type"),field(o,"text")
                            local n,need,done=field(o,"numFulfilled"),field(o,"numRequired"),field(o,"finished")
                            if (kind~="monster" and kind~="kill") or not number(n) or n<0 or n~=floor(n)
                                or not positive(need) or n>need or type(done)~="boolean" or done~=(n==need) then ok=false;break end
                            local idx
                            for j,s in ipairs(targets) do
                                local name=s[2].." slain"
                                if s[3]==need and (label==name or label==name..": "..n.."/"..need) then idx=j;break end
                            end
                            if not idx or seen[idx]~=nil then ok=false;break end
                            for _,k in ipairs({"npcID","creatureID","monsterID","objectID","objectId"}) do
                                local v=o[k]
                                if not plain(v) or v~=nil and v~=targets[idx][1] then ok=false;break end
                            end
                            local a,b=o.objectiveID,o.objectiveId
                            if not plain(a) or not plain(b) or a~=nil and b~=nil and a~=b then ok=false end
                            if not ok then break end
                            seen[idx]=n
                        end
                        if ok then
                            local remaining={}
                            for i,t in ipairs(targets) do
                                if seen[i]<t[3] then remaining[#remaining+1]=("%s %d/%d"):format(t[2],seen[i],t[3]) end
                            end
                            if #remaining==0 then return "All objectives are credited. Return to "..recipient.." when the quest is ready." end
                            return "Remaining: "..table.concat(remaining,"; ").." in the City of Dalaran."
                        end
                    end
                end
            end
        end
        -- The same Arcane Mote is exchanged with different recipients.
        -- Quest ID owns the handoff. These verified item hints do not
        -- locate a Dalaran floor or establish a waypoint.
        do
            local id=q.id
            local alliance=id==92456 or id==92458
            if (alliance or id==96984 or id==96987 or id==96988)
                and safe(UnitFactionGroup,"player")== (alliance and "Alliance" or "Horde") then
                local locale=safe(GetLocale)
                if locale=="enUS" or locale=="enGB" then
                    local item,label,recipient,needed
                    if id==92456 then
                        item,label,recipient=251983,"Fel Infused Blossom","Shylamiir in Stormwind City"
                    elseif id==92458 then
                        item,label,recipient=251961,"Arcane Mote","the Image of Archmage Modera outside Dalaran"
                    elseif id==96984 then
                        item,label,recipient=251961,"Arcane Mote","Magus Wordeen Voidglare in Tarren Mill"
                    elseif id==96987 then
                        item,label,recipient=275996,"The Founding of Dalaran","Rexxie Copperclutch near the sewer entrance"
                    else
                        item,label,recipient,needed=275997,"Cracked Sentry Core","Doctor Martin Felben in the Undercity",6
                    end
                    needed=needed or 1
                    local action="Collect "..label..(needed>1 and "s" or "").." in the City of Dalaran."
                    if list==nil or type(list)=="table" and next(list)==nil then return action end
                    if type(list)=="table" and #list==1 then
                        local phase=verifiedMixedItem(list,item,needed,label)
                        if phase=="pending" then
                            return ("%d/%d. "):format(field(list[1],"numFulfilled"),needed)..action
                        elseif phase=="done" then
                            return ("%d/%d collected. Return to "):format(needed,needed)..recipient.."."
                        end
                    end
                end
            end
        end
        -- The two native Scarlet Monastery clears name the same four
        -- objective NPCs. Show only unfinished targets once all live rows
        -- agree; partial, conflicting, or altered rows stay native.
        do
            local id=q.id
            local alliance=id==1053
            if (alliance or id==1048) and safe(UnitFactionGroup,"player")== (alliance and "Alliance" or "Horde") then
                local locale=safe(GetLocale)
                if locale=="enUS" or locale=="enGB" then
                    local bosses={
                        {3974,"Houndmaster Loksey","the Library"},
                        {3975,"Herod","the Armory"},
                        {3976,"Scarlet Commander Mograine","the Cathedral"},
                        {3977,"High Inquisitor Whitemane","the Cathedral"},
                    }
                    local recipient=alliance and "Raleigh the Devout in Southshore" or "Varimathras in the Undercity"
                    if list==nil or type(list)=="table" and next(list)==nil then
                        return "Defeat Houndmaster Loksey in the Library, Herod in the Armory, and Scarlet Commander Mograine and High Inquisitor Whitemane in the Cathedral. Report to "..recipient.."."
                    end
                    if type(list)=="table" and #list==4 then
                        local seen,ok={},true
                        for _,o in ipairs(list) do
                            if not plain(o) or type(o)~="table" then ok=false;break end
                            local count,done=field(o,"numFulfilled"),field(o,"finished")
                            local kind,text=field(o,"type"),field(o,"text")
                            if (kind~="monster" and kind~="kill") or field(o,"numRequired")~=1
                                or type(done)~="boolean" or count~=(done and 1 or 0) then ok=false;break end
                            local match
                            for i,step in ipairs(bosses) do
                                local label=step[2].." slain"
                                if text==label or text==label..": "..count.."/1" then match=i;break end
                            end
                            if not match or seen[match]~=nil then ok=false;break end
                            for _,k in ipairs({"npcID","creatureID","monsterID","objectID","objectId"}) do
                                local v=o[k]
                                if not plain(v) or v~=nil and v~=bosses[match][1] then ok=false;break end
                            end
                            local a,b=o.objectiveID,o.objectiveId
                            if not plain(a) or not plain(b) or a~=nil and b~=nil and a~=b then ok=false end
                            if not ok then break end
                            seen[match]=done
                        end
                        if ok then
                            local pending={}
                            for i,step in ipairs(bosses) do
                                if not seen[i] then pending[#pending+1]=step[2].." in "..step[3] end
                            end
                            if #pending==0 then return "All four bosses are credited. Report to "..recipient.." when the quest is ready." end
                            return "Remaining: "..table.concat(pending,"; ").."."
                        end
                    end
                end
            end
        end
        -- The native quest gives a journal and exploration sequence but
        -- only credits exploration; do not invent separate journal progress.
        if q.id==2240 and safe(UnitFactionGroup,"player")=="Alliance" then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local action="Read Baelog's Journal in Uldaman. Then explore the hidden chamber."
                if list==nil or type(list)=="table" and next(list)==nil then return action end
                if type(list)=="table" and #list==1 then
                    local o=list[1]
                    local kind,label=field(o,"type"),field(o,"text")
                    local n,need,done=field(o,"numFulfilled"),field(o,"numRequired"),field(o,"finished")
                    local exact="Explore the hidden chamber"
                    if (kind=="event" or kind=="object") and need==1 and (n==0 or n==1)
                        and done==(n==1) and (label==exact or label==(exact..": "..n.."/1")) then
                        if done then
                            return "Exploration credited. Return to Prospector Stormpike in Ironforge when the quest is ready."
                        end
                        return action
                    end
                end
            end
        end
        -- Same quest title, different faction, chest, item and contact.
        if q.id==1360 or q.id==2342 then
            local alliance=q.id==1360
            local locale=safe(GetLocale)
            if safe(UnitFactionGroup,"player")== (alliance and "Alliance" or "Horde")
                and (locale=="enUS" or locale=="enGB") then
                local item=alliance and 8027 or 8026
                local label=alliance and "Krom Stoutarm's Treasure" or "Garrett Family Treasure"
                local collect=alliance and "Open Krom Stoutarm's chest in the North Common Hall of Uldaman."
                    or "Open the Garrett family chest in the South Common Hall of Uldaman."
                local handoff=alliance and "Krom Stoutarm in Ironforge" or "Patrick Garrett in the Undercity"
                if list==nil or type(list)=="table" and next(list)==nil then return collect end
                if type(list)=="table" and #list==1 then
                    local phase=verifiedMixedItem(list,item,1,label)
                    if phase=="pending" and field(list[1],"numFulfilled")==0 then return "0/1. "..collect end
                    if phase=="done" then return "Treasure collected. When the quest is ready, return to "..handoff.."." end
                end
            end
        end
        -- Power Stones uses two independent item counters. Forever
        -- observations confirm Surveyors for Dentrium only.
        if q.id==2418 then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local dent,alle="Dentrium Power Stone","An'Alleum Power Stone"
                local source="Shadowforge Surveyors in Uldaman can drop Dentrium Power Stones."
                if list==nil or type(list)=="table" and next(list)==nil then
                    return "Collect 8 Dentrium and 8 An'Alleum Power Stones in Uldaman. "..source
                end
                if type(list)=="table" and #list==2 then
                    local a=verifiedMixedItem(list,8009,8,dent,"Dentrium Power Stones")
                    local b=verifiedMixedItem(list,8052,8,alle,"An'Alleum Power Stones")
                    local n,m=field(list[1],"numFulfilled"),field(list[2],"numFulfilled")
                    if a and b and number(n) and n>=0 and number(m) and m>=0 then
                        if a=="done" and b=="done" then
                            return "Both stone types collected. Return to Rigglefuzz in the Badlands when the quest is ready."
                        end
                        local pending={}
                        for i,item in ipairs({8009,8052}) do
                            local name=i==1 and dent or alle
                            for _,o in ipairs(list) do
                                if verifiedMixedItem({o},item,8,name,name.."s")=="pending" then
                                    pending[#pending+1]=("%s %d/8"):format(name,field(o,"numFulfilled"))
                                end
                            end
                        end
                        return "Still needed in Uldaman: "..table.concat(pending,"; ").."."..(a=="pending" and " "..source or "")
                    end
                end
            end
        end
        if q.id==3527 then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local first,second="First Mosh'aru Tablet","Second Mosh'aru Tablet"
                local theka="Loot the "..first.." from Theka the Martyr."
                local velratha="Loot the "..second.." from Hydromancer Velratha near Gahz'rilla's pool."
                if list==nil or type(list)=="table" and next(list)==nil then return theka.." "..velratha end
                if type(list)=="table" and #list==2 then
                    local a=verifiedMixedItem(list,10660,1,first)
                    local b=verifiedMixedItem(list,10661,1,second)
                    if a and b then
                        if a=="done" and b=="done" then return "Both tablets collected. Return to Yeh'kinya at Steamwheedle Port." end
                        if a=="done" then return "Still needed: "..velratha end
                        if b=="done" then return "Still needed: "..theka end
                        return theka.." "..velratha
                    end
                end
            end
        end
        if q.id==2865 or q.id==3042 then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local scarabs=q.id==2865
                local item,needed=scarabs and 9238 or 9523,scarabs and 5 or 20
                local label=scarabs and "Uncracked Scarab Shell" or "Troll Temper"
                local alias=scarabs and "Uncracked Scarab Shells" or "Vials of Troll Temper"
                local collect=scarabs and "Loot Uncracked Scarab Shells from Scarabs in Zul'Farrak."
                    or "Loot Troll Temper from Zul'Farrak trolls, including Sandfury Blood Drinkers, Shadowcasters and Witch Doctors."
                local recipient=scarabs and "Tran'rek" or "Trenton Lighthammer"
                if list==nil or type(list)=="table" and next(list)==nil then
                    return ("Collect %d. %s"):format(needed,collect)
                end
                if type(list)=="table" and #list==1 then
                    local phase=verifiedMixedItem(list,item,needed,label,alias)
                    if phase=="pending" then return ("%d/%d. %s"):format(field(list[1],"numFulfilled"),needed,collect) end
                    if phase=="done" then return ("%d/%d collected. Return to %s in Gadgetzan."):format(needed,needed,recipient) end
                end
            end
        end
        -- The Alliance rescue chain's Medallion is a loot objective,
        -- not credit for any one of the other pyramid-event trolls.
        if q.id==2991 and safe(UnitFactionGroup,"player")=="Alliance" then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local collect="Defeat Nekrum Gutchewer in Zul'Farrak and loot Nekrum's Medallion."
                if list==nil or type(list)=="table" and next(list)==nil then return collect end
                if type(list)=="table" and #list==1 then
                    local phase=verifiedMixedItem(list,9471,1,"Nekrum's Medallion")
                    if phase=="pending" then return "0/1. "..collect end
                    if phase=="done" then
                        return "Medallion collected. When the quest is ready, return to Thadius Grimshade in the Blasted Lands."
                    end
                end
            end
        end
        -- Zul'Farrak's Tiara and Mosh'aru's second tablet can come
        -- from the same boss, but they are different quest items.
        if q.id==2846 then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local tiara="Tiara of the Deep"
                local collect="Defeat Hydromancer Velratha near Gahz'rilla's pool in Zul'Farrak and loot the Tiara of the Deep."
                if list==nil or type(list)=="table" and next(list)==nil then return collect end
                if type(list)=="table" and #list==1 then
                    local state=verifiedMixedItem(list,9234,1,tiara)
                    if state=="pending" then return "0/1. "..collect end
                    if state=="done" then return "Tiara collected. When the quest is ready, return to Tabetha in Dustwallow Marsh." end
                end
            end
        end
        if q.id==2770 then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local scale="Gahz'rilla's Electrified Scale"
                local state=type(list)=="table" and #list==1 and verifiedMixedItem(list,8707,1,scale)
                if state=="done" then return "Scale collected. When the quest is ready, return to Wizzle Brassbolts at the Shimmering Flats." end
                if state=="pending" or list==nil or type(list)=="table" and next(list)==nil then
                    local step="Have someone in your party bring the Mallet of Zul'Farrak."
                    local stage=AT.GetGahzrillaMalletStage()
                    if stage=="sacred" then
                        step="Unless a party member already has the finished mallet, use your Sacred Mallet at the altar atop Jintha'Alor in the Hinterlands to make the Mallet of Zul'Farrak."
                    elseif stage=="missing" then
                        step="If no one in your party has the Mallet of Zul'Farrak, loot a Sacred Mallet from Qiaga the Keeper at the Altar of Zul, then use it at the altar atop Jintha'Alor in the Hinterlands."
                    elseif stage=="finished" then
                        step="Bring your Mallet of Zul'Farrak to the sacred pool."
                    end
                    return step.." Ring the gong at the pool in Zul'Farrak, defeat Gahz'rilla, and loot the scale."
                end
            end
        end
        if q.id==2768 then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local collect="Finish the pyramid event in Zul'Farrak, then confront Sergeant Bly and loot the Divino-matic Rod."
                if list==nil or type(list)=="table" and next(list)==nil then return collect end
                if type(list)=="table" and #list==1 then
                    local state=verifiedMixedItem(list,8548,1,"Divino-matic Rod")
                    if state=="pending" then return "0/1. "..collect end
                    if state=="done" then return "1/1 collected. When the quest is ready, return to Chief Engineer Bilgewhizzle in Gadgetzan." end
                end
            end
        end
        if q.id==1109 then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local collect="Loot Kraul Guano from Kraul Bats or Greater Kraul Bats in Razorfen Kraul."
                if list==nil or type(list)=="table" and next(list)==nil then return collect end
                if type(list)=="table" and #list==1 then
                    local phase=verifiedMixedItem(list,5801,1,"Kraul Guano")
                    if phase=="pending" then return "0/1. "..collect end
                    if phase=="done" then return "1/1 collected. When the quest is ready, return to Master Apothecary Faranell in the Undercity." end
                end
            end
        end
        if q.id==2821 or q.id==2822 or q.id==7733 or q.id==7734 then
            local improved=q.id==7733 or q.id==7734
            local alliance=q.id==2821 or q.id==7733
            local locale=safe(GetLocale)
            if (locale=="enUS" or locale=="enGB")
                and safe(UnitFactionGroup,"player")== (alliance and "Alliance" or "Horde") then
                local recipient=alliance and "Pratt McGrubben at Feathermoon Stronghold"
                    or "Jangdor Swiftstrider in Camp Mojache"
                local itemID=improved and 18947 or 8973
                local item=improved and "Rage Scar Yeti Hide" or "Thick Yeti Hide"
                local sources=improved and "Rage Scar Yetis, Elder Rage Scars, Ferocious Rage Scars, or Lurking Feral Scars in Rage Scar Hold."
                    or "Feral Scar Yetis, Hulking Feral Scars, or Enraged Feral Scars in Feral Scar Vale."
                local collect="Loot "..item.."s from "..sources
                if list==nil or type(list)=="table" and next(list)==nil then
                    return "Loot 10 "..item.."s from "..sources
                end
                if type(list)=="table" and #list==1 then
                    local state=verifiedMixedItem(list,itemID,10,item,item.."s")
                    if state=="pending" then return ("%d/10. "):format(field(list[1],"numFulfilled"))..collect end
                    if state=="done" then return "10/10 collected. Return to "..recipient.."." end
                end
            end
        end
        -- Heart of Zeal is a loot objective, not a kill counter. Preserve
        -- the native count and fall back for incompatible objective shapes.
        if q.id==1113 then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local collect="Collect Hearts of Zeal from Scarlet Crusaders near or inside Scarlet Monastery. Try Scarlet Magicians, Scouts, or Preservers."
                if list==nil or type(list)=="table" and next(list)==nil then
                    return (collect:gsub("^Collect Hearts","Collect 20 Hearts"))
                end
                if type(list)=="table" and #list==1 then
                    local phase=verifiedMixedItem(list,5805,20,"Heart of Zeal","Hearts of Zeal")
                    if phase=="pending" then
                        return ("%d/20. "):format(field(list[1],"numFulfilled"))..collect
                    end
                    if phase=="done" then return "20/20 collected. Return to Master Apothecary Faranell in the Undercity." end
                end
            end
        end
        -- Scarlet Monastery books belong to separate quests and turn-ins.
        -- The general dungeon name doesn't establish a specific wing.
        do
            local id=q.id
            local alliance=id==96800 or id==1050
            if id==1951 or (alliance or id==1049 or id==1160)
                and safe(UnitFactionGroup,"player")== (alliance and "Alliance" or "Horde") then
                local locale=safe(GetLocale)
                if locale=="enUS" or locale=="enGB" then
                    local title,item,recipient
                    if id==1951 then
                        title,item,recipient="Rituals of Power",7274,"Tabetha in Dustwallow Marsh"
                    elseif id==96800 then
                        title,item,recipient="The Lost Magic of the Runemasters",273169,"Magus Olvek in Dalaran"
                    elseif id==1049 then
                        title,item,recipient="Compendium of the Fallen",5535,"Sage Truthseeker in Thunder Bluff"
                    elseif id==1050 then
                        title,item,recipient="Mythology of the Titans",5536,"Librarian Mae Paledust in Ironforge"
                    else
                        title,item,recipient="Beginnings of the Undead Threat",5861,"Parqual Fintallas in the Undercity"
                    end
                    local collect=id==1951 and "Interact with Rituals of Power in the Scarlet Monastery Library. It is not a corpse drop."
                        or "Retrieve "..title.." in Scarlet Monastery."
                    if list==nil or type(list)=="table" and next(list)==nil then return collect end
                    if type(list)=="table" and #list==1 then
                        local phase=verifiedMixedItem(list,item,1,title,id==1160 and "The Beginnings of the Undead Threat" or nil)
                        if phase=="pending" then
                            -- These two native quest descriptions explicitly
                            -- name the library. Do not infer an interior pin.
                            if id==1160 or id==1050 then
                                return "0/1. Retrieve "..title.." in the Scarlet Monastery Library."
                            end
                            if id==96800 then
                                return "0/1. Find Arcanist Doan in Scarlet Monastery and interact with the book, "..title..". It is not a corpse drop."
                            end
                            if id==1049 then
                                return "0/1. Interact with the "..title.." deep in Scarlet Monastery."
                            end
                            return "0/1. "..collect
                        end
                        if phase=="done" then return "1/1 collected. Bring the book to "..recipient.."." end
                    end
                end
            end
        end
        -- Use exact quest/item IDs from the neutral Shimmering Flats chain.
        -- Explicit incompatible objective rows stay native.
        do
            local id=q.id
            if id==1106 or id==1107 or id==1108 or id==1137 then
                local locale=safe(GetLocale)
                if locale=="enUS" or locale=="enGB" then
                    local letter="Take Fizzle's Letter to Martek the Exiled in the Badlands."
                    local fins=id==1107
                    local collect=fins and "Collect Encrusted Tail Fins, then return to Wizzle Brassbolts in the Shimmering Flats."
                        or "Collect Indurium Flakes from Stonevault Bonesnappers or Stonevault Shamans in the Badlands. Return to Martek the Exiled."
                    if list==nil or type(list)=="table" and next(list)==nil then
                        if id==1137 then return "Go to Fizzle Brassbolts in the Shimmering Flats to relay Martek's news." end
                        if id==1106 then return letter end
                        return collect
                    end
                    if id~=1137 and type(list)=="table" and #list==1 then
                        local need=id==1106 and 1 or 10
                        local item=id==1106 and 5827 or fins and 5796 or 5797
                        local name=id==1106 and "Fizzle's Letter" or fins and "Encrusted Tail Fin" or "Indurium Flake"
                        local phase=verifiedMixedItem(list,item,need,name)
                        if id==1106 then
                            if phase=="done" then return letter end
                        elseif phase=="pending" then
                            return ("%d/%d. "):format(field(list[1],"numFulfilled"),need)..collect
                        elseif phase=="done" then
                            return "10/10 collected. Return to "..(fins and "Wizzle Brassbolts in the Shimmering Flats." or "Martek the Exiled in the Badlands.")
                        end
                    end
                end
            end
        end
        -- Badlands Reagent Run II is an item use, not a loot drop.
        -- Scope the two native IDs to their own faction and turn-in.
        do
            local h=q.id==2203
            if (h or q.id==2501) and safe(UnitFactionGroup,"player")== (h and "Horde" or "Alliance") then
                local locale=safe(GetLocale)
                if locale=="enUS" or locale=="enGB" then
                    local collect="Use an Empty Thaumaturgy Vessel on living Scorched Guardians in the Badlands. Let each channel finish."
                    local recipient=h and "Jarkal Mossmeld in Kargath" or "Ghak Healtouch in Thelsamar"
                    if list==nil or type(list)=="table" and next(list)==nil then
                        return "Open the Thaumaturgy Vessel Lockbox if you have not unpacked it. "..collect
                    end
                    if type(list)=="table" and #list==1 then
                        local phase=verifiedMixedItem(list,7867,3,"Vessel of Dragon's Blood")
                        if phase=="pending" then
                            return ("Vessels of Dragon's Blood: %d/3. "):format(field(list[1],"numFulfilled"))..collect
                        elseif phase=="done" then
                            return "Vessels of Dragon's Blood: 3/3. Bring the filled vessels to "..recipient.."."
                        end
                    end
                end
            end
        end
        do
            local delivery=feralasDeliveries[q.id]
            if delivery and type(list)=="table" and #list==1 and safe(UnitFactionGroup,"player")==delivery[1] then
                local loc=safe(GetLocale)
                local o=list[1]
                if (loc=="enUS" or loc=="enGB") and plain(o) and type(o)=="table"
                    and plain(o.objectiveID) and plain(o.objectiveId)
                    and (o.objectiveID==nil or o.objectiveID==delivery[3])
                    and (o.objectiveId==nil or o.objectiveId==delivery[3])
                    and verifiedMixedItem(list,delivery[2],1,delivery[4])=="done" then
                    return exactColdGoals[q.id]
                end
            end
        end
        if (q.id==5088 or q.id==98069 or q.id==4767) and type(list)=="table" and safe(UnitFactionGroup,"player")=="Horde" then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                if q.id==5088 and #list==2 then
                    local powder,skin
                    for _,o in ipairs(list) do
                        local a,b=field(o,"objectiveID"),field(o,"objectiveId")
                        if (a==nil or a==382792) and (b==nil or b==382792) then
                            powder=verifiedMixedItem({o},12785,1,"Incendia Powder") or powder
                        end
                        if (a==nil or a==382793) and (b==nil or b==382793) then
                            skin=verifiedMixedItem({o},12925,1,"Arikara Serpent Skin") or skin
                        end
                    end
                    if powder=="done" and skin=="pending" then return exactColdGoals[q.id] end
                elseif (q.id==98069 or q.id==4767) and #list==1 then
                    local supplies=q.id==98069
                    local oid,item,need,label=supplies and 476828 or 383544,supplies and 279383 or 12356,
                        supplies and 8 or 10,supplies and "Stolen Freewind Supplies" or "Highperch Wyvern Egg"
                    local a,b=field(list[1],"objectiveID"),field(list[1],"objectiveId")
                    local count=field(list[1],"numFulfilled")
                    if (a==nil or a==oid) and (b==nil or b==oid) and number(count)
                        and verifiedMixedItem(list,item,need,label)=="pending" then
                        if supplies then return ("Recover supplies from harpies west of Freewind Post: %d/8."):format(count) end
                        return ("Take the ramp northwest of Freewind Post into Highperch. Wyvern eggs: %d/10."):format(count)
                    end
                end
            end
        end
        if q.id==93615 then
            local pending=remainingHyjalKittens(list)
            if pending then return pending end
        end
        if q.id==93759 and type(list)=="table" and #list==2 then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local venison,tubers
                for _,o in ipairs(list) do
                    if plain(o) and type(o)=="table" and plain(o.objectiveID) and plain(o.objectiveId) then
                        local a,b=o.objectiveID,o.objectiveId
                        local n=field(o,"numFulfilled")
                        if number(n) then
                            if (a==nil or a==467337) and (b==nil or b==467337)
                                and verifiedMixedItem({o},251641,2,"Hyjal Venison Cut") then venison=n
                            elseif (a==nil or a==467338) and (b==nil or b==467338)
                                and verifiedMixedItem({o},267289,6,"Scarlet Dart Tuber") then tubers=n end
                        end
                    end
                end
                if venison==2 and tubers and tubers<6 then
                    return ("Venison collected. Gather Scarlet Dart Tubers in the green areas near Ketharas: %d/6."):format(tubers)
                elseif tubers==6 and venison and venison<2 then
                    return ("Tubers collected. Gather Hyjal Venison Cuts from untainted Hyjal Stags: %d/2."):format(venison)
                elseif venison and venison<2 and tubers and tubers<6 then
                    return ("Gather Hyjal Venison Cuts from untainted Hyjal Stags (%d/2) and Scarlet Dart Tubers from the nearby green areas (%d/6)."):format(venison,tubers)
                end
            end
        end
        if q.id==96959 and type(list)=="table" and #list==2 then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                -- These are object interactions, not creature targets. Use
                -- both exact rows before suppressing a finished bonfire.
                local south,southeast
                local function matchBonfire(o,objective,object,caption)
                    if not plain(o) or type(o)~="table" then return end
                    local kind=field(o,"type")
                    if kind~="object" and kind~="gameObject" then return end
                    local found,hasID=false,false
                    for _,key in ipairs({"objectiveID","objectiveId","objectID","objectId"}) do
                        local v=o[key]
                        if not plain(v) then return end
                        if v~=nil then
                            local want=(key=="objectiveID" or key=="objectiveId") and objective or object
                            if v~=want then return end
                            hasID=true
                        end
                    end
                    local raw=field(o,"text")
                    if validName(raw) and raw:find("%S") then
                        if raw:gsub(":%s*%d+%s*/%s*%d+%s*$","")~=caption then return end
                        found=true
                    end
                    local done=field(o,"finished")
                    if (hasID or found) and type(done)=="boolean" then return done end
                end
                for _,o in ipairs(list) do
                    local a=matchBonfire(o,474601,656668,"South Bonfire lit")
                    local b=matchBonfire(o,474648,656669,"Southeast Bonfire lit")
                    if a~=nil and south==nil then south=a
                    elseif b~=nil and southeast==nil then southeast=b end
                end
                if south==false and southeast==true then return "Light the south bonfire in Dae'gun." end
                if south==true and southeast==false then return "Light the southeast bonfire in Dae'gun." end
                if south==false and southeast==false then return exactColdGoals[q.id] end
            end
        end
        if q.id==92009 and type(list)=="table" and #list==2 then
            -- The shipment, its timed arrival, and the NPC turn-in are not
            -- interchangeable. Don't override unreadable or conflicting rows.
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local crate,arrival
                for _,o in ipairs(list) do
                    local id,alias=field(o,"objectiveID"),field(o,"objectiveId")
                    local label=field(o,"text")
                    local kind=field(o,"type")
                    if (id==nil or id==464541) and (alias==nil or alias==464541)
                        and verifiedMixedItem({o},250725,1,"Crate of Parts and Baubles")=="done" then
                        crate=true
                    elseif (kind=="event" or kind=="areatrigger" or kind=="areaTriggerEnter")
                        and (id==nil or id==463923) and (alias==nil or alias==463923)
                        and (id==463923 or alias==463923 or label=="Shipment delivered to Mount Hyjal before it expires")
                        and field(o,"finished")==false then
                        arrival=true
                    end
                end
                if crate and arrival then return exactColdGoals[q.id] end
            end
        end
        do
            local guide=hyjalGather[q.id]
            if guide and type(list)=="table" and #list==1 then
                local locale=safe(GetLocale)
                local a,b=field(list[1],"objectiveID"),field(list[1],"objectiveId")
                local count=field(list[1],"numFulfilled")
                if (locale=="enUS" or locale=="enGB") and (a==nil or a==guide[4]) and (b==nil or b==guide[4])
                    and number(count) and count>=0 and verifiedMixedItem(list,guide[3],guide[5],guide[2])=="pending" then
                    return ("%s: %d/%d."):format(guide[1],count,guide[5])
                end
            end
        end
        if (q.id==92014 or q.id==96992) and type(list)=="table" and safe(UnitFactionGroup,"player")=="Alliance" then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                if q.id==92014 and #list==1 then
                    local a,b=field(list[1],"objectiveID"),field(list[1],"objectiveId")
                    local count=field(list[1],"numFulfilled")
                    if (a==nil or a==473383) and (b==nil or b==473383) and number(count) and count>=0
                        and verifiedMixedItem(list,274586,9,"Rustleaf Fox Tail")=="pending" then
                        return ("Collect Rustleaf Fox Tails near Johun's camp in Hyjal: %d/9."):format(count)
                    end
                elseif q.id==96992 and #list==2 then
                    local nails,brackets
                    for _,o in ipairs(list) do
                        local a,b=field(o,"objectiveID"),field(o,"objectiveId")
                        local count=field(o,"numFulfilled")
                        if number(count) and count>=0 then
                            if nails==nil and (a==nil or a==474668) and (b==nil or b==474668)
                                and verifiedMixedItem({o},276087,30,"Nail") then nails=count
                            elseif brackets==nil and (a==nil or a==474707) and (b==nil or b==474707)
                                and verifiedMixedItem({o},276088,6,"Metal Bracket") then brackets=count end
                        end
                    end
                    if nails~=nil and brackets~=nil and (nails<30 or brackets<6) then
                        return ("Search the burned buildings at the Cradle of Tranquility. Nails: %d/30; Metal Brackets: %d/6."):format(nails,brackets)
                    end
                end
            end
        end
        if q.id==1498 and type(list)=="table" and #list==1 and safe(UnitFactionGroup,"player")=="Horde" then
            local _,_,class=safe(UnitClass,"player")
            local locale=safe(GetLocale)
            local item=list[1]
            local a,b=field(item,"objectiveID"),field(item,"objectiveId")
            local count=field(item,"numFulfilled")
            if class==1 and (locale=="enUS" or locale=="enGB") and (a==nil or a==381578)
                and (b==nil or b==381578) and number(count) and count>=0
                and verifiedMixedItem(list,6486,5,"Singed Scale")=="pending" then
                return ("Hunt lightning hides and thunder lizards at Thunder Ridge in Durotar. Singed Scales: %d/5."):format(count)
            end
        end
        -- Forever 71139 objectives and Blizzard's Dec 8 hotfix name
        -- Danitha for the replacement Symbol; only a readable empty bag
        -- and the exact Forsaken Paladin lesson warrant the detour.
        if q.id==94436 or q.id==94438 then
            local _,_,class=safe(UnitClass,"player")
            local _,_,race=safe(UnitRace,"player")
            local locale=safe(GetLocale)
            local complete=type(list)=="table" and #list>0
            if complete then
                for _,objective in ipairs(list) do
                    if field(objective,"finished")~=true then complete=false;break end
                end
            end
            if not complete and class==2 and race==5 and safe(UnitFactionGroup,"player")=="Horde"
                and (locale=="enUS" or locale=="enGB")
                and safe((C_Item and C_Item.GetItemCount) or GetItemCount,6866,false,false)==0 then
                return "Ask Danitha Morr at Bandarion Keep to replace your missing Symbol of Life."
            end
        end
        if q.id==91548 or q.id==95805 then
            local locale=safe(GetLocale)
            if (locale=="enUS" or locale=="enGB") and safe(UnitFactionGroup,"player")=="Horde" then
                if q.id==91548 and verifiedMixedItem(list,246780,1,"Heart of Vek'zol")=="pending" then
                    return exactColdGoals[q.id].." Heart of Vek'zol: 0/1."
                end
                if q.id==95805 and verifiedMixedItem(list,277199,1,"Pouch of Smoldering Incense")=="pending" then
                    return exactColdGoals[q.id]
                end
            end
        end
        if q.id==79677 and type(list)=="table" and #list==2 then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local haunch=verifiedMixedItem(list,213526,1,"Hybrid Haunch")
                local spice=verifiedMixedItem(list,213527,1,"Smuggler's Spice Blend")
                if haunch and spice and (haunch=="pending" or spice=="pending") then
                    -- Exact native source IDs #2347 and #422911; the
                    -- barrel's chart/position is not independently verified.
                    local a=haunch=="pending" and "Hybrid Haunch: 0/1 (Wild Gryphon in Hillsbrad Foothills)"
                    local b=spice=="pending" and "Smuggler's Spice Blend: 0/1 (Sealed Barrel)"
                    local remaining=a and b and (a.."; "..b) or a or b
                    return "Still needed: "..remaining..". Party members can read Skonk's list."
                end
            end
        end
        if q.id==96983 then
            local step=AT.GetYashiroHealerCreditAction(list)
            if step then return step end
        end
        if q.id==93739 or q.id==93963 then
            local step=AT.GetCapitalTourJourneyAction(q.id,list)
            if step then return step end
        end
        if q.id==98216 or q.id==98310 then
            local step=AT.GetGoazJourneyAction(q,list)
            if step then return step end
        end
        if q.id==2078 or q.id==3912 then
            local step=AT.GetEscortedQuestJourneyAction(q.id,list)
            if step then return step end
        end
        if q.id==3520 or q.id==974 then
            local step=AT.GetFieldToolJourneyAction(q.id,list)
            if step then return step end
        end
        if q.id==5163 then
            local step=AT.GetYetiTourJourneyAction(list)
            if step then return step end
        end
        if q.id==5097 or q.id==5098 then
            local step=AT.GetWatchtowerJourneyAction(q.id,list)
            if step then return step end
        end
        if q.id==97485 then
            local step=incenseJourneyAction(list)
            if step then return step end
        end
        if q.id==96622 or q.id==96392 or q.id==6402 or q.id==99435 then
            local step=exactDialogueAction(q.id,list)
            if step then return step end
        end
        if q.id==5321 then
            local step=AT.GetKerlonianJourneyAction(list)
            if step then return step end
        end
        if q.id==4282 then
            local step=windsorInformationStep(list)
            if step then return step end
        end
        if q.id==92693 then
            local phase=safe(AT.GetStandingOurGroundGuidePhase,list)
            if phase=="talk" then return "Speak with Aamelia Windfield when you're ready to confront the bandit leader." end
            if phase=="follow" then return "Follow Aamelia Windfield to confront the bandit leader." end
        end
        -- The two native Onyxia quests share blood item #16663 but not
        -- objective IDs or faction hand-ins. Keep the exact pending count.
        if (q.id==6502 or q.id==6602) and type(list)=="table" and #list==1 then
            local locale=safe(GetLocale)
            local faction=safe(UnitFactionGroup,"player")
            local row=list[1]
            local id=q.id==6502 and 383849 or 382571
            local a,b=field(row,"objectiveID"),field(row,"objectiveId")
            if (locale=="enUS" or locale=="enGB")
                and faction==(q.id==6502 and "Alliance" or "Horde")
                and (a==nil or a==id) and (b==nil or b==id)
                and verifiedMixedItem(list,16663,1,"Blood of the Black Dragon Champion")=="pending" then
                local step="Defeat General Drakkisath in Upper Blackrock Spire and loot the Blood of the Black Dragon Champion: 0/1."
                -- A group reminder, not an inventory or eligibility check.
                if safe(IsInInstance)==false then
                    step=step.." Before you go, make sure someone in your group has the Seal of Ascension."
                end
                return step
            end
        end
        -- Blizzard Dec 7 Forever hotfix (news #24315281). Keep Velarok's
        -- original handoff in #4022 and never borrow this text for #4024.
        if q.id==4022 or q.id==4023 then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local party="If the Frenzied Black Drake drops the Molt, every party member can loot it."
                if verifiedMixedItem(list,10575,1,"Black Dragonflight Molt")=="pending" then
                    return "Black Dragonflight Molt: 0/1. "..party
                end
                if list==nil or type(list)=="table" and next(list)==nil then
                    local goal=AT.LevelGuideObjectiveSummaries and AT.LevelGuideObjectiveSummaries[q.id]
                    if validName(goal) then return "Quest objective: "..goal.." "..party end
                end
            end
        end
        if q.id==2937 and type(list)=="table" and #list==1 and safe(UnitFactionGroup,"player")=="Horde" then
            local locale=safe(GetLocale)
            local objective=list[1]
            local a,b=field(objective,"objectiveID"),field(objective,"objectiveId")
            if (locale=="enUS" or locale=="enGB") and (a==nil or a==382148) and (b==nil or b==382148)
                and verifiedMixedItem(list,9324,1,"Shadra's Venom")=="pending" then
                return "Read the parchment at the altar of Shadra'Alor in the Hinterlands, then defeat Shadra and collect her venom: 0/1."
            end
        end
        if q.id==8318 and type(list)=="table" and #list==1 then
            local locale=safe(GetLocale)
            local objective=list[1]
            local a,b=field(objective,"objectiveID"),field(objective,"objectiveId")
            if (locale=="enUS" or locale=="enGB") and (a==nil or a==381817) and (b==nil or b==381817)
                and verifiedMixedItem(list,20404,10,"Encrypted Twilight Text")=="pending" then
                return ("Collect Encrypted Twilight Texts from Twilight's Hammer cultists in Silithus: %d/10. Then return to Bor Wildmane at Cenarion Hold."):format(field(objective,"numFulfilled"))
            end
        end
        if q.id==7761 and (list==nil or type(list)=="table" and next(list)==nil) then
            -- Native Forever quest text specifies the final boss and the
            -- separate Orb prerequisite, but no target coordinate.
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                return "Find General Drakkisath in Upper Blackrock Spire. Seek the Mark of Drakkisath to use the Orb of Command."
            end
        end
        local coldGoal=exactColdGoals[q.id] or outdoorDungeonLead(q.id)
        if q.id==96812 and safe(UnitFactionGroup,"player")~="Alliance" then coldGoal=nil end
        if q.id==1053 and safe(UnitFactionGroup,"player")~="Alliance" then coldGoal=nil end
        if (q.id>=96797 and q.id<=96799 or q.id==96811)
            and safe(UnitFactionGroup,"player")~="Alliance" then coldGoal=nil end
        do
            local delivery=feralasDeliveries[q.id]
            local faction=delivery and delivery[1] or q.id==2902 and "Horde"
            if faction and safe(UnitFactionGroup,"player")~=faction then coldGoal=nil end
        end
        if (q.id==4542 or q.id==4767 or q.id==98069 or q.id==98070 or q.id==5088)
            and safe(UnitFactionGroup,"player")~="Horde" then coldGoal=nil end
        if (q.id==87491 or q.id==93585 or q.id==94969 or q.id==96494 or q.id==96529 or q.id==91688
            or q.id==92014 or q.id==96992 or q.id==92593 or q.id==96676)
            and safe(UnitFactionGroup,"player")~="Alliance"
            or (q.id==94556 or q.id==95248) and safe(UnitFactionGroup,"player")~="Horde" then coldGoal=nil end
        if (q.id==4121 or q.id==4122 or q.id==4770 or q.id==898 or q.id==6523 or q.id==6641 or q.id==6482 or q.id==6544) and safe(UnitFactionGroup,"player")~="Horde" then coldGoal=nil end
        if (q.id==155 or q.id==219 or q.id==938) and safe(UnitFactionGroup,"player")~="Alliance"
            or q.id==435 and safe(UnitFactionGroup,"player")~="Horde" then coldGoal=nil end
        if (q.id==994 or q.id==995 or q.id==5713)
            and safe(UnitFactionGroup,"player")~="Alliance" then coldGoal=nil end
        if q.id==2782 and safe(UnitFactionGroup,"player")~="Horde" then coldGoal=nil end
        if q.id==1222 and safe(UnitFactionGroup,"player")~="Alliance"
            or q.id==1270 and safe(UnitFactionGroup,"player")~="Horde" then coldGoal=nil end
        if (q.id==2932 or q.id==2937 or q.id==2995 or q.id==7840)
            and safe(UnitFactionGroup,"player")~="Horde" then coldGoal=nil end
        local training=heldTrainingZones[q.id]
        if training and (training[3]==1 or training[3]==2 or training[3]==9 or training[3]==11 or training[4]) then
            local _,_,class=safe(UnitClass,"player")
            local faction=safe(UnitFactionGroup,"player")
            if class~=training[3]
                or training[4] and training[4]~=select(3,safe(UnitRace,"player"))
                or training[2]==0 and faction~="Alliance" and faction~="Horde"
                or training[2]~=0 and faction~=(training[2]==1 and "Alliance" or "Horde") then coldGoal=nil end
        end
        if coldGoal and (q.id==4962 or q.id==4963) then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then
                local felhound=q.id==4962
                local spirit=felhound and "Imprisoned Felhound Spirit" or "Imprisoned Infernal Spirit"
                local phase=verifiedMixedItem(list,felhound and 12648 or 12649,1,spirit)
                if phase=="pending" then return coldGoal.." "..spirit..": 0/1." end
                if phase=="done" then
                    return spirit..": 1/1. Bring the "..(felhound and "Felhas Ruby" or "Infus Emerald")
                        .." and trapped spirit back to Menara Voidrender in the Barrens."
                end
            end
        end
        if q.id==94013 or q.id==94978 or q.id==94979 then
            local _,_,class=safe(UnitClass,"player")
            local _,_,race=safe(UnitRace,"player")
            if class~=3 or (race~=95 and race~=96 and race~=33 and race~=34) then coldGoal=nil end
        end
        if q.id==94913 or q.id==94914 then
            local faction=safe(UnitFactionGroup,"player")
            local _,class=safe(UnitClass,"player")
            if class=="DRUID" and faction==(q.id==94913 and "Horde" or "Alliance") then
                -- Both native objectives explicitly direct Druids to use
                -- Teleport: Moonglade and then speak to Dendrite (#11802).
                -- A known arrival changes the instruction, not the pin.
                local chart=safe(C_Map and C_Map.GetBestMapForUnit,"player")
                local meet="Speak with Dendrite Starblaze in Nighthaven."
                if chart==1450 then coldGoal=meet
                elseif positive(chart) then coldGoal="Cast Teleport: Moonglade, then speak with Dendrite Starblaze in Nighthaven."
                else coldGoal="If you are outside Moonglade, cast Teleport: Moonglade. "..meet end
            end
        end
        local owlPlacement=q.id==98067 and safe(UnitFactionGroup,"player")=="Alliance"
        local scriptedAction=q.id==95316 and "workstation" or q.id==95925 and "landmark"
        local phaseActions=scriptedJourneyActions[q.id]
        if phaseActions and phaseActions.faction and safe(UnitFactionGroup,"player")~=phaseActions.faction then
            phaseActions=nil
        end
        if (owlPlacement or scriptedAction or phaseActions) and (list==nil or type(list)=="table" and next(list)==nil) then
            -- No location is selected until the exact live counter appears.
            local authored=AT.LevelGuideObjectiveSummaries and AT.LevelGuideObjectiveSummaries[q.id]
            if validName(authored) then coldGoal=authored end
        end
        if (q.id==7738 or q.id==91548 or q.id==95805) and safe(UnitFactionGroup,"player")~="Horde" then coldGoal=nil end
        -- These exact Blasted Lands collection pairs have corroborated
        -- item counts and recipients. Show the authored goal when live
        -- progress text is unavailable, without routing to its recipient.
        if not coldGoal and (q.id>=2581 and q.id<=2586 or q.id>=2601 and q.id<=2604) then
            local authored=AT.LevelGuideObjectiveSummaries and AT.LevelGuideObjectiveSummaries[q.id]
            if validName(authored) then coldGoal=authored end
        end
        -- Stalvan's same-title phases cross several towns. Only the
        -- exact held Alliance phase can borrow its native text while cold.
        if not coldGoal and stalvanColdPhases[q.id] and safe(UnitFactionGroup,"player")=="Alliance" then
            local authored=AT.LevelGuideObjectiveSummaries and AT.LevelGuideObjectiveSummaries[q.id]
            if validName(authored) then coldGoal=authored end
        end
        -- These verified dungeon interactions can briefly provide an empty
        -- list or an unfinished row without usable text while objectives load.
        -- Use the same authored, English-only fallback in both cases.
        if not coldGoal and (q.id==5722 or q.id==7046) then
            local recorded=AT.LevelGuideObjectiveSummaries and AT.LevelGuideObjectiveSummaries[q.id]
            if validName(recorded) then coldGoal=recorded end
        end
        if coldGoal and (list==nil or type(list)=="table" and next(list)==nil) then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then return "Quest objective: "..coldGoal end
        end
        local knownUnfinished=false
        if type(list)=="table" then
            for _,objective in ipairs(list) do
                local unfinished=field(objective,"finished")==false
                knownUnfinished=knownUnfinished or unfinished
                local text=field(objective,"text")
                local garments=heldPriestGarments[q.id]
                if garments and unfinished then
                    local locale=safe(GetLocale)
                    local faction=safe(UnitFactionGroup,"player")
                    local _,_,class=safe(UnitClass,"player")
                    local a,b=field(objective,"objectiveID"),field(objective,"objectiveId")
                    local npc=field(objective,"npcID")
                    local label=validName(text) and text:gsub("%s*:?%s*%d+%s*/%s*%d+%s*$","")
                    if class==5 and faction==(garments[2]==1 and "Alliance" or "Horde")
                        and (locale=="enUS" or locale=="enGB") and field(objective,"type")=="monster"
                        and (a or b)==garments[3] and (a==nil or b==nil or a==b)
                        and (npc==nil or npc==garments[4]) and label=="Heal and fortify "..garments[5]
                        and field(objective,"numRequired")==1 and field(objective,"numFulfilled")==0 then
                        return "Cast Lesser Heal (Rank 2) on "..garments[5]..", then cast Power Word: Fortitude on them."
                    end
                end
                local actions=exactNonKillCounterActions[q.id]
                local tool=captureQuestTools[q.id]
                if tool and tool[5] and unfinished and field(objective,"type")=="item"
                    and safe(UnitFactionGroup,"player")=="Horde" then
                    local locale=safe(GetLocale)
                    local a,b=field(objective,"objectiveID"),field(objective,"objectiveId")
                    if (locale=="enUS" or locale=="enGB") and (a or b)==tool[5] and (a==nil or b==nil or a==b)
                        and verifiedMixedItem(list,tool[1],1,tool[2])=="pending" then return tool[4] end
                end
                if actions and unfinished then
                    local action=exactNonKillCounterAction(actions,objective,text,q.id==5211 and #list==1)
                    if action and tool then
                        local state=verifiedMixedItem(list,tool[1],1,tool[2])
                        if state=="pending" then return tool[4] or ("Make sure you have "..(tool[3] or "")..tool[2].." before continuing.") end
                        if state~="done" then action=nil end
                    end
                    if action and q.id==96082 then
                        -- The quest has a native bandage-acquisition row.
                        -- If it is still open, prepare before treating.
                        local bandages=verifiedMixedItem(list,272126,1,"Makeshift Bandages")
                        if bandages=="pending" then return "Get the Makeshift Bandages from Brother Lowley." end
                        if bandages~="done" then action=nil end
                    end
                    if action then return action end
                end
                -- This native monster-shaped counter tracks freeing souls, not kills.
                -- Reuse Rank Quest's exact actor/caption guard and retain the native count.
                if q.id==5282 and unfinished and field(objective,"numRequired")==15
                    and (field(objective,"objectiveID")==382541 or field(objective,"objectiveId")==382541) then
                    local count=field(objective,"numFulfilled")
                    if number(count) and count>=0 and count<15 and count==floor(count)
                        and safe(AT.GetQuestObjectiveTargetChoices,q.id,objective,text) then
                        return "Use Egan's Blaster on ghostly or spectral citizens, then use it again on each released soul. Souls freed: "..count.."/15."
                    end
                end
                if owlPlacement and unfinished and field(objective,"numRequired")==1
                    and field(objective,"numFulfilled")==0 then
                    -- The four native counters are owl placements, not kills.
                    -- Use the exact scripted ID/caption match, never list order.
                    local scripted,location=safe(AT.IsScriptedQuestObjective,q.id,objective,text)
                    if scripted==true and validName(location) then
                        return "Place a Sentinel Owl at the "..location.."."
                    end
                end
                if phaseActions and phaseActions.repeatedID and unfinished
                    and field(objective,"numRequired")==phaseActions.amount
                    and (field(objective,"objectiveID")==phaseActions.repeatedID
                        or field(objective,"objectiveId")==phaseActions.repeatedID) then
                    -- Known repeated interactions keep the exact native count.
                    local count=field(objective,"numFulfilled")
                    local scripted,name=safe(AT.IsScriptedQuestObjective,q.id,objective,text)
                    local format=scripted==true and phaseActions[name]
                    if validName(format) and number(count) and count>=0 and count<phaseActions.amount and count==floor(count) then
                        return format:format(count,phaseActions.amount)
                    end
                end
                if (scriptedAction or phaseActions) and unfinished and field(objective,"numRequired")==1
                    and field(objective,"numFulfilled")==0
                    and (positive(field(objective,"objectiveID")) or positive(field(objective,"objectiveId"))) then
                    -- Author imperative text only when the native ID agrees
                    -- with the scripted counter; a caption alone is not proof.
                    local scripted,name=safe(AT.IsScriptedQuestObjective,q.id,objective,text)
                    if scripted==true and validName(name) then
                        if scriptedAction=="workstation" then
                            return "Use the pinecones to disrupt the "..name:gsub(" disrupted$","").."."
                        end
                        if scriptedAction=="landmark" then return "Fill out the explorer's map at "..name.."." end
                        if phaseActions and not phaseActions.repeatedID and phaseActions[name] then return phaseActions[name] end
                    end
                end
                -- A cold native row can contain whitespace instead of its
                -- title. It must not mask a later readable objective or
                -- prevent the exact progress and authored-goal fallbacks.
                if not validName(text) or not text:find("%S") then
                    text=heldItemProgressText(q.id,objective)
                end
                if not validName(text) then
                    text=heldMonsterProgressText(q.id,objective,AT.QuestMobData and AT.QuestMobData.creatures)
                end
                if unfinished and not validName(text) then text=AT.GetHeldLevelGuideInteractionProgressText(q.id,objective) end
                if unfinished then
                    local _,objectAction=AT.GetLevelGuideVerifiedObjectCounter(q.id,objective)
                    if objectAction then return objectAction end
                end
                if unfinished and validName(text) then
                    return "Next objective: "..text
                end
            end
        end
        -- An explicit unfinished row may lack readable text and counters during
        -- client refresh. Keep the authored directions usable; never substitute
        -- directions for an all-complete or unreadable completion state.
        if knownUnfinished and coldGoal then
            local locale=safe(GetLocale)
            if locale=="enUS" or locale=="enGB" then return "Quest objective: "..coldGoal end
        end
        return "Open the quest log to check remaining objectives."
    end
    if q.status=="Pick up" and q.confirmed then
        local item=q.journeyCarriedStartItem
        if positive(item) then
            local name=objectiveItemName(item) or ("item #"..item)
            return "Use "..name.." from your bags to open the quest."
        end
        -- Keep the explanatory action in sync with the verified pickup.
        -- A catalogue name alone is not evidence of an active quest giver.
        local actor=q.journeyLiveOfferActor
        if validName(actor) and actor:find("%S") then return "Accept from "..actor.."." end
        actor=q.journeyLocalMapOfferActor
        if validName(actor) and actor:find("%S") then return "Accept from "..actor.."." end
        local giver,offers=q.giver,q.journeyOffers
        local chart=field(giver,"map")
        actor=field(giver,"nativeActor")
        if field(giver,"nativeStart")==true and field(giver,"displayOnly")~=true
            and positive(chart) and field(offers,"zone:"..chart)=="map_offer"
            and validName(actor) and actor:find("%S") then
            return "Accept from "..actor.."."
        end
        return "Accept this quest from its quest giver."
    end
    if not q.confirmed then
        if q.id==81766 and field(q.giver,"missiveReplacement")==true and AT.IsLevelGuideBloodyMissiveRecovery() then
            return "If you need a replacement Bloody Missive, buy one from Bartender Lillian at the Theramore Inn."
        end
        return "Recorded lead: confirm availability in game."
    end
end
end

-- Filters are a view, not a new quest selection. Keep only the explicit
-- area/quest pair, and retire it if fresh gameplay evidence invalidates it.
local function rankedRecipientDetail(result,choice)
    local map=choice and choice.recipientChart
    local payout=choice and remoteOutdoorPayout[choice.id]
    if not (positive(map) and choice.place=="zone:"..map
        and choice.owner==AT.char and validName(choice.guid) and choice.guid==safe(UnitGUID,"player")) then return end
    if choice.recipientActor then
        local q=safe(AT.GetLevelGuideSharedReadyRecipient,result,map,choice.id,true)
        if q and (q.journeyTurnInActor or q.journeyDialogActor)==choice.recipientActor then return q end
        return
    end
    if not (payout and payout[2]==map) then return end
    local q=(result.readyTurnInsElsewhere or {})[choice.id] or (result.readyTurnInsHere or {})[choice.id]
    if q and q.held and q.confirmed and q.status=="Turn in" and not q.journeyFailed and not q.journeyUnavailable
        and (q.journeyRankedReadyMap==map or q.journeyTurnInMap==map) then return q end
end
local function rememberedBrowseQuest(w,result)
    local choice=w.browseQuest
    if not choice then return end
    choice.pending=nil
    if choice.recipientChart then
        if rankedRecipientDetail(result,choice) then return choice end
        w.browseQuest,w.selectedQuest=nil,nil
        return
    end
    local heldDungeon
    if choice.owner==AT.char then
        for _,p in ipairs(result.places) do
            if p.id==choice.place then
                if choice.held and p.kind=="dungeon" then
                    for _,name in ipairs(safe(AT.ForeverDungeonsForQuest,choice.id) or {}) do
                        if dungeonKey(p.name)==dungeonKey(name) then heldDungeon=true;break end
                    end
                end
                for _,q in ipairs(p.quests) do
                    if q.id==choice.id and (not choice.held or q.held)
                        and (not choice.confirmed or q.confirmed) then
                        choice.held,choice.confirmed=q.held==true,q.confirmed==true
                        return choice
                    end
                end
                break
            end
        end
    end
    local id=choice.id
    if choice.owner==AT.char and validName(choice.guid) and choice.guid==safe(UnitGUID,"player")
        and choice.confirmed and (heldDungeon or not choice.held and result.pendingAccepted and result.pendingAccepted[id])
        and not (result.hiddenQuestIDs and result.hiddenQuestIDs[id])
        and not (result.retiredPending and result.retiredPending[id])
        and not (result.completed and result.completed[id]==true)
        and characterAcceptances()[id]~=false and safe(Q and Q.IsOnQuest,id)==true
        and safe(Q and Q.IsQuestDisabledForSession,id)~=true and safe(Q and Q.IsFailed,id)~=true then
        -- The exact held quest may still exist while one native log row
        -- catches up. Keep only the selection, with no stale actions.
        choice.pending=true
        return choice
    end
    w.browseQuest,w.selectedQuest=nil,nil
end
function AT.GetDungeonGuideQuestList(p,hideHeld)
    local rows={}
    if not p or p.kind~="dungeon" then return rows end
    local unique=AT.GetUniqueDungeonQuestRows and AT.GetUniqueDungeonQuestRows(p) or p.quests or {}
    for _,q in ipairs(unique) do
        -- Keep an exact held failed quest readable for retry, not actionable.
        local failedHeld=q.held and q.confirmed and q.journeyFailed and positive(q.id)
            and safe(Q and Q.IsQuestDisabledForSession,q.id)~=true
        local usable=(not q.journeyActiveRepeat or pixDungeonWeekly[q.id]) and not q.locked and not q.dungeonNeedsPrior
            and (failedHeld or not q.journeyUnavailable and not q.journeyFailed)
        -- Browse keeps held quests in all their real dungeon memberships.
        -- Journey separately filters the remaining objectives worth recommending.
        if usable and (q.held and not hideHeld or not q.held and (q.availableHere or q.dungeonBrowseLowXP) and
            (q.confirmed or q.dungeonHistoryKnown and q.status=="Recorded start")) then
            rows[#rows+1]=q
        end
    end
    return rows
end
local function currentQuestView(p,mode,hideHeld)
    if mode=="dungeons" then return AT.GetDungeonGuideQuestList(p,hideHeld) end
    local out={}
    for _,q in ipairs(p.quests) do
        if not (hideHeld and (q.status=="In log" or q.status=="Turn in"))
            and (mode~="forYou" or not q.journeyUnavailable and (not q.waitingForSpace or q.waitingForSpace=="batch"))
            and (q.held and q.confirmed or mode=="forYou" and q.confirmed and q.fits or mode~="forYou" and q.availableHere) then out[#out+1]=q end
    end
    return out
end
-- Summaries honor the displayed filters and do not count a held or unlocked
-- chain step twice; only separately counted locked steps go in the later total.
function AT.SummarizeLevelGuideArea(p,rows,mode,kind)
    local r={starts=0,unclassified=0,chain=0,confirmed=0,waitingForSpace=0,leads=0,locked=0,deferredDungeonXP=0,availableXP=0,verifiedXP=0,laterXP=0,unknown=0,laterUnknown=0,estimated=false,laterEstimated=false}
    local ids,variants={},{}
    local function reward(q,later)
        if q.id then ids[q.id]=true end
        if q.variantKey then variants[q.variantKey]=true end
        -- A known excluded XP reward is not missing reward data.
        if q.lowXP then return end
        local xp=q.exactXP or q.estimatedXP
        if later then
            if xp then r.laterXP=r.laterXP+xp;r.laterEstimated=r.laterEstimated or not q.exactXP
            else r.laterUnknown=r.laterUnknown+1 end
        else
            if xp then
                r.availableXP=r.availableXP+xp;r.estimated=r.estimated or not q.exactXP
                if q.exactXP then r.verifiedXP=r.verifiedXP+q.exactXP end
            else r.unknown=r.unknown+1 end
        end
    end
    local ready={}
    for _,q in ipairs(rows) do
        if q.held and q.confirmed and q.fits and q.status=="Turn in" then ready[q.id]=true end
    end
    local paymentWaits=AT.GetLevelGuidePaymentWaits(p,function(q)return ready[q] end)
    for _,q in ipairs(rows) do
        if q.waitingForSpace then
            r.waitingForSpace=r.waitingForSpace+1
            if q.id then ids[q.id]=true end
            if q.variantKey then variants[q.variantKey]=true end
        elseif q.confirmed and not q.journeyUnavailable and not q.journeyFailed and not q.levelingReputationDelay then
            r.confirmed=r.confirmed+1
            if q.chain then r.chain=r.chain+1
            elseif q.status=="Pick up" then r.starts=r.starts+1
            else r.unclassified=r.unclassified+1 end
            local waiting=paymentWaits[q.id]
            if not waiting and not (q.held and not q.fits) then
                local gate=safe(AT.GetLevelGuideDungeonRewardGate,q,p)
                if gate then
                    if q.id then ids[q.id]=true end
                    if q.variantKey then variants[q.variantKey]=true end
                    if gate~="done_here" then r.deferredDungeonXP=r.deferredDungeonXP+1 end
                else reward(q,false) end
            end
        elseif not q.confirmed and not q.levelingReputationDelay then
            r.leads=r.leads+1
        end
    end
    for _,q in ipairs(p.lockedChains or {}) do
        if not ids[q.id] and not (q.variantKey and variants[q.variantKey]) and (not kind or kind==q.kind)
            and (mode=="forYou" and q.fits or mode~="forYou" and q.availableHere) then
            r.locked=r.locked+1;reward(q,true)
        end
    end
    return r
end
local function xpText(value,missing,estimated)
    if value==0 and missing>0 then return "XP unknown" end
    return (estimated and "Est. " or "")..value..(missing>0 and "+ XP" or " XP")
end
function AT.ProjectLevelGuideLevels(level,xp,progress,threshold,allowFuture)
    if not positive(level) or not number(xp) then return end
    if level>=60 then return 0,60,true end
    if not number(progress) or not positive(threshold) or progress>=threshold then return end
    local gain,at=0,level
    while at<60 do
        if xp<threshold-progress then return gain+xp/threshold,at,true end
        xp=xp-(threshold-progress);gain=gain+(threshold-progress)/threshold
        at=at+1;progress=0
        if at==60 or xp==0 then return gain,at,true end
        if allowFuture==false then return gain,at,false end
        threshold=(AT.NQTDB and AT.NQTDB.GuideLevelXP or {})[at]
        if not positive(threshold) then return gain,at,false end
    end
end
local function fitLine(t,width)
    width=max(20,width);t:SetWidth(width)
    if not t.guideFont then
        local face,size,flags=safe(t.GetFont,t)
        if face and positive(size) then t.guideFont={face,size,flags} end
    end
    local base=t.guideFont
    if not base or not t.SetFont or not t.GetUnboundedStringWidth then return end
    local prior=t.guideFontSize or base[2]
    local natural=safe(t.GetUnboundedStringWidth,t)
    if not positive(natural) then return end
    natural=natural*base[2]/prior
    local size=max(base[2]*.74,min(base[2],floor(base[2]*width/natural*10)/10))
    if abs(prior-size)>.04 and safe(t.SetFont,t,base[1],size,base[3])~=false then t.guideFontSize=size end
end
function AT.ProjectLevelGuideCurrentLevels(level,xp)
    if not positive(level) or safe(UnitLevel,"player")~=level then return end
    local progress,threshold=safe(UnitXP,"player"),safe(UnitXPMax,"player")
    local _,nativeBuild=safe(GetBuildInfo)
    local levels=AT.NQTDB and AT.NQTDB.GuideLevelXP
    -- The current native bar is usable on its own. Future thresholds
    -- require both the observed Forever build and a matching curve.
    -- Native LevelExperience is identical through 71346 (all 59 steps).
    -- An unknown future build or mismatched live XP bar still stops at the current threshold.
    local matches=(nativeBuild==71139 or nativeBuild=="71139" or nativeBuild==71309 or nativeBuild=="71309"
        or nativeBuild==71346 or nativeBuild=="71346")
        and levels and positive(threshold) and levels[level]==threshold
    return AT.ProjectLevelGuideLevels(level,xp,progress,threshold,matches==true)
end
local function renderAreaReward(w,level)
    local sum=w.rewardSummary
    local rewards=""
    if sum and w.rewardQuestCount>0 then
        local currentXP=level>=60 and 0 or sum.availableXP
        local deferred=level<60 and (sum.deferredDungeonXP or 0) or 0
        if currentXP>0 or sum.unknown>0 or deferred==0 then
            rewards="XP at current level: "..xpText(currentXP,level>=60 and 0 or sum.unknown,sum.estimated)
        end
        if deferred>0 then
            rewards=rewards..(rewards~="" and "  |  " or "")..deferred.." "..(deferred==1 and "reward deferred" or "rewards deferred")
        end
        local exact=level>=60 and 0 or sum.verifiedXP
        local gain,endLevel,full=AT.ProjectLevelGuideCurrentLevels(level,exact)
        if gain and (exact>0 or level>=60) then
            if not full then
                rewards=rewards..("  |  Est. reaches level %d; later thresholds unknown"):format(endLevel)
            else
                local partial=sum.unknown>0 or sum.estimated
                rewards=rewards..("  |  Est. %.1f levels%s"):format(floor(gain*10)/10,partial and " (partial)" or "")
                if endLevel>level then rewards=rewards..(" (level %d)"):format(endLevel) end
            end
        end
    end
    if sum and sum.confirmed>0 and sum.locked>0 then
        local later=level>=60 and "0 XP" or xpText(sum.laterXP,sum.laterUnknown,sum.laterEstimated)
        rewards=rewards..(rewards~="" and "  |  " or "")..("%d follow-ups: %s later"):format(sum.locked,later)
    end
    w.heroXP:SetText(rewards)
    fitLine(w.heroXP,w.hero:GetWidth()-25)
end
-- Blizzard lists these opening quests, not a complete entrance predicate:
-- https://news.blizzard.com/en-us/article/24301455/explore-the-new-dungeons-of-world-of-warcraft-forever
-- Exact IDs, min levels and contacts come from NQT's admitted Forever
-- 71139 catalog. Completing the intro is never proof of instance access.
function AT.GetLevelGuideDungeonPrep(result,place)
    if not (place and place.id=="dungeon:city of dalaran" and place.kind=="dungeon" and result) then return end
    local inside,kind=safe(IsInInstance)
    local instanceID=type(GetInstanceInfo)=="function" and safe(function() return select(8,GetInstanceInfo()) end)
    if inside==true and kind=="party" and instanceID==2959 then
        return {stage="inside",fact="Inside City of Dalaran",action="You are already inside. Use the dungeon quest list.",
            note="Entry verified for this visit only."}
    end
    local faction=safe(UnitFactionGroup,"player")
    local spec=faction=="Alliance" and {side=1,ids={92432},npc=247264,city="Southshore"}
        or faction=="Horde" and {side=2,ids={93680,544},npc=2410,city="Tarren Mill"}
    local unknown={stage="unknown",fact="Entry status unknown",action="Check attunement with your faction's contact.",
        note="Instance access is not verified."}
    if not spec then return unknown end
    local pending,priority,complete=nil,-1,0
    for _,id in ipairs(spec.ids) do
        local row=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[id]
        if not (row and validName(row[9]) and positive(row[1])) then return unknown end
        local item={id=id,title=row[9],min=row[1]}
        for _,r in ipairs(AT.LevelGuideQuestGivers and AT.LevelGuideQuestGivers[id] or {}) do
            if r[1]==1424 and r[4]==spec.side and r[5]==spec.npc and validName(r[6]) then item.actor=r[6];break end
        end
        if not item.actor then return unknown end
        local on=safe(Q and Q.IsOnQuest,id)
        local held=on==true or result.listedQuestIDs and result.listedQuestIDs[id]==true
            or result.pendingAccepted and result.pendingAccepted[id]
        local done=completionFlag(id)
        if result.completed and result.completed[id]==true
            or AT.char and AT.char.levelGuideTurnIns and AT.char.levelGuideTurnIns[id]==true then done=true end
        local stage,rank
        if held then
            if safe(Q and Q.IsFailed,id)==true then stage,rank="retry",4
            elseif safe(Q and Q.ReadyForTurnIn,id)==true or safe(Q and Q.IsComplete,id)==true then stage,rank="turnin",6
            else stage,rank="continue",5 end
        elseif done==true then complete=complete+1
        elseif safe(Q and Q.IsQuestDisabledForSession,id)==true then stage,rank="blocked",1
        elseif done~=false then stage,rank="unknown",0
        elseif not positive(result.level) or result.level<item.min then stage,rank="level",2
        else stage,rank="ask",3 end
        if stage and rank>priority then
            item.stage=stage;pending,priority=item,rank
        end
    end
    if complete==#spec.ids then
        return {stage="introduced",fact="Opening quests done",action="Verify sewer access before traveling to the dungeon.",
            note="Opening quests are not proof the entrance is unlocked."}
    end
    local p=pending or unknown
    if not pending then return unknown end
    p.faction,p.owner,p.guid=faction,AT.char,safe(UnitGUID,"player")
    p.fact="Entry prep"
    local at=p.actor.." in "..spec.city
    if p.stage=="turnin" then
        p.action="Turn in "..p.title..". Check the recipient in your quest log."
    elseif p.stage=="continue" then
        p.action="Continue "..p.title.." in your quest log."
    elseif p.stage=="retry" then
        p.action="Check how to retry "..p.title.." in your quest log."
    elseif p.stage=="ask" then
        p.action="Ask "..at.." about "..p.title.."."
        if positive(safe(M and M.GetBestMapForUnit,"player")) and validName(field(mapInfo(1424),"name")) then p.map=1424 end
    elseif p.stage=="level" then
        p.fact="Entry prep from Lv "..p.min
        p.action="At level "..p.min..", ask "..at.." about "..p.title.."."
    elseif p.stage=="blocked" then
        p.action=p.title.." is unavailable in this session. Check with "..p.actor.."."
    else
        p.fact="Entry status unknown"
        p.action="Check attunement with "..at.."."
    end
    p.note=faction=="Horde" and complete==0 and "Horde opening: Key to the City and Prison Break In." or "Instance access is not verified."
    p.explain=faction=="Horde"
        and "The Horde introduction starts with Key to the City and Prison Break In. Finishing them does not confirm sewer access."
        or "An Alarming Request begins the Alliance attunement. Check your quest log for the next stage and verify sewer access."
    return p
end
render=function()
    local w=guide
    if not w or not w:IsShown() or not w.result then return end
    w.scarletIllusionActive=AT.LevelGuideHasScarletIllusion()
    local journey=w.batchView and w.batchView:IsShown()
    if not journey then
        if w.mode=="dungeons" then
            w.hideHeld=w.dungeonHideHeld
            if w.HasDungeonBrowseLogChanged and w:HasDungeonBrowseLogChanged(w.selection or w.renderedPlaceID)
                and w.RefreshJourneyEvidence then w:RefreshJourneyEvidence() end
        else w.hideHeld=w.zoneHideHeld end
        if w.inQuestLog then w.inQuestLog:SetChecked(w.hideHeld) end
    end
    local result=w.result
    local ranking=journey and w.batchView.IsTopZonesShown and w.batchView:IsTopZonesShown()
    -- Separate tab ownership, not an overlay: Browse rows and map controls
    -- must neither draw outside Journey nor receive input behind it.
    w.browseLayer:SetShown(not journey)
    if w.inQuestLog then w.inQuestLog:SetShown(not journey) end
    if journey then w.npcMenu:Hide() end
    -- Party pace is shared by Journey and Browse; update the header before
    -- Journey returns to its own renderer.
    for i,b in ipairs(w.group) do active(b,i==w.size) end
    w.partyChoice.caption:SetText(w.size==1 and "Solo" or (w.size.." players"))
    w.sectionNav:Paint(journey and (ranking and "rank" or "leveling") or w.mode)
    local levelText=not positive(result.level) and "Level unavailable" or ("Level %d"):format(result.level)
    local section=journey and (ranking and "Top 10 Zones" or "Leveling")
        or w.mode=="dungeons" and "Dungeons" or "Zone details"
    w.headerSub:SetText(section.."   /   "..levelText)
    if journey then w.dalaranBrowseAccess=nil;w.batchView:Update();return end
    local manual=w.mode~="forYou"
    local browseChoice=manual and rememberedBrowseQuest(w,result)
    for _,f in ipairs(w.filters) do f:SetShown(manual) end
    local entries=AT.FilterLevelGuide(result,w.mode,w.search:GetText(),tonumber(w.low:GetText()),tonumber(w.high:GetText()))
    local views,visibleScores,originalOrder,tabsByPlace,summaries={},{},{},{},{}
    for i=#entries,1,-1 do
        local p=entries[i]
        local all=currentQuestView(p,w.mode,w.hideHeld)
        local recipient=browseChoice and browseChoice.place==p.id and rankedRecipientDetail(result,browseChoice)
        if recipient then
            local payout
            if browseChoice.recipientActor and not recipient.fits and result.level<60 then
                payout=safe(AT.GetLevelGuideSharedReadyRecipient,result,browseChoice.recipientChart,recipient.id)
            end
            if payout and positive(payout.exactXP) and payout.exactXP==recipient.exactXP then
                -- Credit this exact outdoor hand-in in Browse only. The
                -- underlying dungeon record and its band stay unchanged.
                local cached=w.exteriorAwardBrowse
                if not cached or cached.source~=recipient then
                    local outdoorReward={}
                    for k,v in pairs(recipient) do outdoorReward[k]=v end
                    outdoorReward.fits=true
                    cached={source=recipient,row=outdoorReward}
                    w.exteriorAwardBrowse=cached
                end
                recipient=cached.row
            end
            local listed
            for _,q in ipairs(all) do if q.id==recipient.id then listed=true;break end end
            if not listed then all[#all+1]=recipient end
        elseif w.hideHeld and browseChoice and browseChoice.inspectHeld and browseChoice.held
            and browseChoice.place==p.id then
            -- Explicit inspection reveals only the selected held quest,
            -- without changing the saved In Quest Log filter.
            for _,q in ipairs(currentQuestView(p,w.mode,false)) do
                if q.id==browseChoice.id and q.held then all[#all+1]=q;break end
            end
        end
        tabsByPlace[p.id]=all
        if w.questKind then
            local relevant={}
            for _,q in ipairs(all) do if q.kind==w.questKind then relevant[#relevant+1]=q end end
            views[p.id]=relevant
        else views[p.id]=all end
        summaries[p.id]=AT.SummarizeLevelGuideArea(p,views[p.id],w.mode,w.questKind)
        originalOrder[p.id]=i
        local score=p.score
        if w.hideHeld or w.questKind then
            score=0
            for _,q in ipairs(views[p.id]) do if q.confirmed and not q.journeyUnavailable and not q.waitingForSpace and not q.waitingForWool and not q.waitingForSilk then score=score+q.efficiency+q.potential*.10 end end
        end
        visibleScores[p.id]=score
        if w.mode=="forYou" and #views[p.id]==0 then table.remove(entries,i) end
    end
    if (w.hideHeld or w.questKind) and w.mode=="forYou" then
        table.sort(entries,function(a,b)
            local x,y=visibleScores[a.id],visibleScores[b.id]
            if x~=y then return x>y end
            return originalOrder[a.id]<originalOrder[b.id]
        end)
    end
    -- The client may only publish offers for a loaded map or open gossip,
    -- and filters may remove every known candidate. Keep the zone map/browser
    -- usable without inventing counts for quests with no verified starts.
    local browseOnly=w.mode=="forYou" and #entries==0
    if browseOnly then
        entries=AT.FilterLevelGuide(result,"zones","",1,60)
        table.sort(entries,function(a,b)
            if a.here~=b.here then return a.here end
            if a.inBand~=b.inBand then return a.inBand end
            return a.name<b.name
        end)
        for _,p in ipairs(entries) do
            views[p.id],tabsByPlace[p.id],visibleScores[p.id]={},{},0
            summaries[p.id]=AT.SummarizeLevelGuideArea(p,views[p.id],w.mode,w.questKind)
        end
    end
    local top=entries[1]
    local chosen,where
    for i,p in ipairs(entries) do if p.id==w.selection then chosen,where=p,i;break end end
    if chosen==nil and w.mode=="zones" and w.search:GetText()=="" then
        for i,p in ipairs(entries) do if p.here then chosen,where=p,i;break end end
    end
    if chosen==nil then chosen,where=top,1 end
    w.renderedPlaceID=chosen and chosen.id
    local areaLimit,questLimit=w.areaLimit or 5,w.questLimit or 6
    local restore=w.restoreBrowseAreaAnchor
    w.restoreBrowseAreaAnchor=nil
    local restored
    if restore then
        for i,p in ipairs(entries) do
            if p.id==restore then w.areaOffset=i;restored=true;break end
        end
        if not restored then w.browseAreaScroll[w.mode]=nil end
    end
    if not restored and where and w.followSelection then w.areaOffset=where end
    w.followSelection=nil
    w.areaOffset=max(1,min(max(1,#entries-areaLimit+1),w.areaOffset))
    local missingLevel=result.contextMissing=="level"
    w.heroTop:SetText(browseOnly and "BROWSE ZONES" or w.mode=="zones" and "EXPLORE A ZONE" or w.mode=="dungeons" and "PLAN A DUNGEON RUN" or "")
    w.heroName:SetText(chosen and chosen.name or missingLevel and "Waiting for character level" or "No matching areas")
    local band=chosen and range(chosen)
    local here=chosen and chosen.here and chosen.kind=="zone"
    w.heroBand:SetText((band and ("LEVELS  "..band) or "")..(here and (band and "   /   YOU ARE HERE" or "YOU ARE HERE") or ""))
    local list=chosen and views[chosen.id] or {}
    local total,offers,turnIns,recorded,waiting,unavailable=0,0,0,0,0,0
    local mix={kill=0,collect=0,mixed=0,other=0}
    local selectedQuest,selectedIndex
    local readyPayments={}
    for _,q in ipairs(list) do
        if q.held and q.confirmed and q.status=="Turn in" and not q.journeyUnavailable and not q.journeyFailed then readyPayments[q.id]=true end
    end
    local browsePaymentWaits=AT.GetLevelGuidePaymentWaits(chosen,function(q)return readyPayments[q] end)
    w.dungeonRewardWaits=w.mode=="dungeons" and browsePaymentWaits or nil
    local wanted=w.selectedQuest
    if browseChoice then wanted=chosen and chosen.id==browseChoice.place and browseChoice.id or nil end
    for i,q in ipairs(list) do
        total=total+1
        if q.journeyUnavailable or q.journeyFailed or q.levelingReputationDelay then unavailable=unavailable+1
        else
            if q.waitingForSpace then waiting=waiting+1
            elseif q.status=="Pick up" then offers=offers+1 elseif not q.confirmed then recorded=recorded+1 end
            if q.status=="Turn in" and not browsePaymentWaits[q.id] then turnIns=turnIns+1 end
        end
        if q.id==wanted then selectedQuest,selectedIndex=q,i end
    end
    if browseChoice and selectedQuest and w.selectedQuest~=selectedQuest.id
        and (selectedIndex<w.questOffset or selectedIndex>=w.questOffset+questLimit) then
        w.questOffset=selectedIndex
    end
    w.selectedQuest=selectedQuest and selectedQuest.id or nil
    for _,q in ipairs(chosen and tabsByPlace[chosen.id] or {}) do
        if q.confirmed and not q.journeyUnavailable and not q.journeyFailed then mix[q.kind]=mix[q.kind]+1 end
    end
    local confirmed=total-unavailable-recorded-waiting
    local fact=chosen and (browseOnly and "No confirmed pickups right now" or w.questKind and ((waiting>0 and not result.pickupCapacity and "%d first-batch matches" or "%d confirmed matches"):format(confirmed))
        or ("%d confirmed quests"):format(confirmed)) or ""
    if chosen and chosen.kind=="dungeon" then
        local recommended,legsDone=false,0
        for _,q in ipairs(list) do
            if q.confirmed and not q.waitingForSpace and not q.journeyFailed and not q.journeyUnavailable then
                -- Keep the held quest inspectable, but don't recommend
                -- travel for this dungeon's positively finished leg.
                if q.held and q.status=="In log" and safe(AT.GetLevelGuideDungeonRewardGate,q,chosen)=="done_here" then
                    legsDone=legsDone+1
                elseif not q.held and q.status=="Pick up" and q.fits and not q.lowXP then recommended=true end
            end
        end
        confirmed=confirmed-legsDone
        fact=((result.level>=chosen.lo and result.level<=chosen.hi) and (recommended and "Recommended  |  " or "In level range  |  ") or "Outside level band  |  ")..("%d confirmed  |  %d in log  |  %d cataloged"):format(confirmed,chosen.heldCount,chosen.catalogCount)
        if legsDone>0 then fact=fact..("  |  %d %s done"):format(legsDone,legsDone==1 and "leg" or "legs") end
    elseif offers>0 then fact=fact..("  |  %d ready to pick up"):format(offers) end
    if waiting>0 then
        fact=fact..(result.pickupCapacity=="unknown" and ("  |  %d need a space check"):format(waiting)
            or result.pickupCapacity=="full" and ("  |  %d waiting for space"):format(waiting)
            or ("  |  %d later pickups"):format(waiting))
    end
    if recorded>0 then fact=fact..("  |  %d unverified lead%s"):format(recorded,recorded==1 and "" or "s") end
    local entryPrep=w.mode=="dungeons" and AT.GetLevelGuideDungeonPrep(result,chosen)
    local access
    if w.mode=="dungeons" and chosen and chosen.id=="dungeon:city of dalaran" then
        local cached=w.dalaranBrowseAccess
        if not cached or cached.result~=result or cached.place~=chosen then
            local keyState=safe(AT.GetLevelGuideDalaranKeyState)
            cached={result=result,place=chosen,keyState=keyState,
                detail=safe(AT.GetLevelGuideDalaranAccessEvidence,result,chosen,keyState)}
            w.dalaranBrowseAccess=cached
        end
        access=cached.detail
    else w.dalaranBrowseAccess=nil end
    local dungeonPlan=w.mode=="dungeons" and chosen and safe(AT.GetLevelGuideDungeonPlan,result,chosen,
        selectedQuest and selectedQuest.id or nil,{intent=selectedQuest~=nil,entryPrep=entryPrep,accessEvidence=access})
    local accessStep=dungeonPlan and field(dungeonPlan.accessEvidence,"next")
    local starterSlotUnverified=dungeonPlan and (dungeonPlan.blackfathomQuest
        and dungeonPlan.blackfathomQuest.stage=="starter_unconfirmed"
        or dungeonPlan.kroldokQuest and dungeonPlan.kroldokQuest.stage=="starter_unconfirmed"
        or dungeonPlan.lowerSpireQuest and dungeonPlan.lowerSpireQuest.stage=="starter_unconfirmed"
        or dungeonPlan.deadminesQuest and dungeonPlan.deadminesQuest.stage=="starter_unconfirmed"
        or dungeonPlan.razorfenChain and dungeonPlan.razorfenChain.stage=="starter_unconfirmed"
        or dungeonPlan.wailingQuest and dungeonPlan.wailingQuest.stage=="starter_unconfirmed"
        or dungeonPlan.alcazQuest and dungeonPlan.alcazQuest.stage=="starter_unconfirmed"
        or dungeonPlan.ragefireQuest and dungeonPlan.ragefireQuest.stage=="starter_unconfirmed"
        or dungeonPlan.uldamanNecklace and dungeonPlan.uldamanNecklace.stage=="starter_unconfirmed")
    local accessAction=accessStep and (not selectedQuest or selectedQuest.id==accessStep.questID)
        and not (browseChoice and browseChoice.pending) and accessStep.label or nil
    if dungeonPlan then
        local shown=dungeonPlan
        local counts=("%d pickup  |  %d active  |  %d ready  |  %d locked"):format(shown.readyPickupCount,
            shown.inLogCount,shown.readyToTurnIn,shown.locked)
        local state=shown.arrival.inside and (entryPrep and entryPrep.fact or "Inside this dungeon")
            or access and access.personalKey.state=="owned" and "Sewer key carried"
            or accessStep and accessStep.questID==access.terminalQuestID and "Attunement quest"
            or entryPrep and entryPrep.fact
            or (shown.belowBand or shown.aboveBand) and "Outside level band"
        fact=state and (state.."  |  "..counts) or counts
        w.dungeonPlan=shown
    elseif entryPrep then
        fact=entryPrep.fact.."  |  "..(fact:match("^.-  |  (.*)$") or fact)
        w.dungeonPlan=nil
    else w.dungeonPlan=nil end
    local hiddenHeld=false
    if chosen and w.hideHeld and total==0 then
        for _,q in ipairs(chosen.quests) do
            if q.held and not q.journeyUnavailable then hiddenHeld=true;break end
        end
    end
    w.heroFact:SetText(fact)
    local sum=not browseOnly and chosen and summaries[chosen.id]
    w.rewardSummary,w.rewardQuestCount=sum,confirmed
    renderAreaReward(w,result.level)
    local selectedStart=selectedQuest and selectedQuest.giver
    local dest=selectedStart and positive(selectedStart.map) and validPoint(selectedStart.x,selectedStart.y) and selectedStart or nil
    local heldPreview,location,pinKey=nil,nil,selectedQuest and selectedQuest.id
    local selectedHeld=selectedQuest and selectedQuest.held
    local dungeonPrep=w.mode=="dungeons" and selectedQuest and not selectedHeld
    local pickupProof=dungeonPrep and not starterSlotUnverified and AT.GetDungeonBrowsePickupProof(selectedQuest,chosen,result)
    if dungeonPrep then
        dest=pickupProof and pickupProof.kind=="point" and {map=pickupProof.map,x=pickupProof.x,y=pickupProof.y,
            name=pickupProof.actor,entity=pickupProof.entity,nativeStart=true} or nil
        local area=pickupProof and field(mapInfo(pickupProof.map),"name")
        local actor=pickupProof and pickupProof.actor or selectedQuest.journeyLiveOfferActor
        location=pickupProof and pickupProof.kind=="lead" and ("Recorded lead in "..area..". Confirm the offer before traveling.")
            or dest and ("Pick up before starting: "..startDescription(dest))
            or area and ((validName(actor) and ("Ask "..actor.." in "..area) or "Pickup area: "..area)..". Exact position not verified.")
            or selectedStart and selectedStart.carried and startDescription(selectedStart)
            or validName(actor) and ("Ask "..actor..". No verified pickup map.")
            or "No verified pickup map. Check the quest giver before entering."
    end
    if selectedHeld and not selectedQuest.journeyFailed then
        -- A census refresh returns fresh quest records. Pan, layout and
        -- navigation-only redraws can reuse the proof for the same record.
        local cache=w.heldBrowse
        if not cache or cache.q~=selectedQuest then
            local m,p,caption=heldBrowseLocation(selectedQuest)
            cache={q=selectedQuest,map=m,pin=p,text=caption}
            w.heldBrowse=cache
        end
        heldPreview,dest,location=cache.map,cache.pin,cache.text
        if dest then
            location=(dest.phase=="turn_in" and dest.name~="Turn in" and "Turn in: " or "")..startDescription(dest)
            pinKey=("%d:%s:%.3f:%.3f"):format(selectedQuest.id,dest.phase,dest.x,dest.y)
        end
    else w.heldBrowse=nil end
    if dungeonPlan and dungeonPlan.uldamanNecklace and dungeonPlan.uldamanNecklace.noRecipientMap then
        -- This is a remote conversation, not a trip to Talvash's city pin.
        heldPreview,dest,pinKey=nil,nil,nil
        location=dungeonPlan.next.label
    end
    if selectedQuest then
        local start=dungeonPrep and location or startDescription(selectedStart)
        w.heroAction:SetText(accessAction or dungeonPlan and dungeonPlan.next.kind~="scout" and dungeonPlan.next.label
            or selectedQuest.levelingReputationHint
            or not selectedQuest.waitingForSpace and start and start~="" and start or AT.GetLevelGuideActionText(selectedQuest) or "")
    else
        w.heroAction:SetText(missingLevel and "Zone and dungeon checks resume when the game reports your level."
            or accessAction or entryPrep and entryPrep.action or dungeonPlan and dungeonPlan.next.label or browseChoice and browseChoice.pending and chosen and chosen.id==browseChoice.place
            and "Waiting for the quest log to update." or browseOnly and (w.hideHeld and "Uncheck In Quest Log to show your objectives and turn-ins." or "Quest offers appear as the game confirms them.") or not chosen and suggestion(chosen) or turnIns>0 and ("Turn in %d first, then pick up the next batch."):format(turnIns)
            or offers>0 and ("Start with %d ready to pick up."):format(offers)
            or waiting>0 and (result.pickupCapacity=="unknown" and "Check your quest-log space before picking up more quests."
                or result.pickupCapacity=="full" and "Free a quest-log slot to pick up more quests."
                or "These are later pickups. You can use the open slot for one instead.")
            or hiddenHeld and "Uncheck In Quest Log to show your objectives and turn-ins."
            or recorded>0 and "Unverified leads are not confirmed pickups."
            or total>0 and (mix.kill>=mix.collect and "Start with the kill quests; group them by route." or "Start with the fastest quests; save slow drops for last.")
            or suggestion(nil))
    end
    local questPreparation=dungeonPlan and dungeonPlan.preparation
    w.heroNote:SetText(questPreparation and questPreparation.note
        or access and not access.arrival.inside and "Instance access is not verified."
        or entryPrep and entryPrep.note or chosen and chosen.note or "")
    for _,line in ipairs({w.heroName,w.heroBand,w.heroFact,w.heroAction,w.heroXP,w.heroNote}) do fitLine(line,w.hero:GetWidth()-25) end
    for _,badge in ipairs(w.badges) do
        local value=mix[badge.key]
        badge.label:SetText(value.." "..badge.typeLabel)
        badge.bg:SetColorTexture(w.questKind==badge.key and .27 or .08,w.questKind==badge.key and .195 or .095,.10,1)
        badge.label:SetTextColor(unpack(w.questKind==badge.key and palette.gold or badge.baseInk))
        fitLine(badge.label,badge:GetWidth()-29)
        badge:SetShown(chosen~=nil)
    end
    w.objectives:Show()
    w.objectives.scroll:SetShown(selectedQuest~=nil)
    w.objectives.empty:SetShown(selectedQuest==nil)
    w.objectives.start:SetShown(selectedQuest~=nil)
    if selectedQuest then
        local detailQuest=selectedQuest
        if starterSlotUnverified then
            detailQuest={}
            for k,v in pairs(selectedQuest) do detailQuest[k]=v end
            detailQuest.status,detailQuest.confirmed,detailQuest.giver,detailQuest.journeyCarriedStartItem="Recorded start",false,nil,nil
            location="Check the actual quest offer on this item."
        end
        drawGuideObjectives(w,detailQuest,location,chosen);fitLine(w.objectives.title,w.questWidth-18)
    else
        w.objectives.title:SetText(entryPrep and "Dungeon preparation" or "Quest Details")
        w.objectives.empty:SetText(accessAction or entryPrep and (entryPrep.explain or entryPrep.action)
            or "Select a quest to see its starting point and objectives.")
        fitLine(w.objectives.title,w.questWidth-18)
    end
    w.art:SetHeight(w.mapHeight)
    local map=heldPreview or dest and dest.map or chosen and (chosen.artMap or chosen.map)
    if pickupProof then map=pickupProof.map end
    -- Do not reuse the old faction starter's map for a newer attunement
    -- step. Access advice is not a verified point or an instruction to route.
    local prepMap=not accessAction and entryPrep and not selectedQuest and not (browseChoice and browseChoice.pending) and entryPrep.map
    if prepMap then map=prepMap end
    local mixedSelection=selectedHeld and mixedDungeonQuests[selectedQuest.id] and selectedQuest.status=="In log"
    if mixedSelection then map=heldPreview end
    local viewMap=map
    if selectedHeld then viewMap=heldPreview end
    if dungeonPrep then viewMap=pickupProof and pickupProof.map end
    local recipientProof=selectedQuest and browseChoice and browseChoice.recipientChart and browseChoice
    if recipientProof then viewMap=recipientProof.recipientChart end
    if browseChoice and browseChoice.pending and not selectedQuest then viewMap=nil end
    w.mapButton:SetShown(positive(viewMap) and not (selectedQuest and selectedQuest.journeyFailed))
    w.mapButton.map=viewMap
    w.mapButton.dungeonPickupProof=pickupProof or nil
    w.mapButton.entryPrep=prepMap and entryPrep or nil
    w.mapButton.caption:SetText(prepMap and "Prep map" or pickupProof and (pickupProof.kind=="point" and "Pickup map"
        or pickupProof.kind=="area" and "Pickup area" or "Lead map") or "View map")
    w.mapButton:SetWidth(pickupProof and 94 or 72)
    w.mapButton.quest=selectedHeld and selectedQuest or nil
    w.mapButton.pickup=not dungeonPrep and not selectedHeld and selectedQuest and selectedQuest.confirmed
        and selectedQuest.status=="Pick up" and dest and dest.map==viewMap and selectedQuest.id or nil
    w.mapButton.recipientProof=recipientProof
    if w.nextDungeonMap then
        local target,chart
        if w.mode=="dungeons" and chosen then target,chart=nextDungeonStep(selectedQuest,result) end
        local guid=safe(UnitGUID,"player")
        w.nextDungeonMap.proof=target and validName(guid) and {owner=AT.char,guid=guid,place=chosen.id,id=target.id,map=chart} or nil
        w.nextDungeonMap:SetShown(w.nextDungeonMap.proof~=nil)
    end
    local starts,considered={},{}
    if positive(map) then
        for _,p in ipairs(result.places) do
            for _,q in ipairs(currentQuestView(p,w.mode,w.hideHeld)) do
                local g=q.giver
                -- Do not put an exact marker over an instance or a zone
                -- based on a neighboring recorded lead in the dungeon view.
                if w.mode=="dungeons" then
                    local start=AT.GetDungeonBrowsePickupProof(q,p,result)
                    g=start and start.kind=="point" and {map=start.map,x=start.x,y=start.y,name=start.actor} or nil
                end
                if not considered[q.id] and g and g.map==map and validPoint(g.x,g.y) then
                    considered[q.id]=true;starts[#starts+1]=g
                end
            end
        end
    end
    w.art.starts=starts
    local serviceKey=map or false
    if w.art.serviceMap~=serviceKey then
        w.art.serviceMap=serviceKey
        w.art.services,w.art.serviceCounts=guideServicePoints(map,w.npcOptions)
    end
    local displayMap=positive(map) and field(mapInfo(map),"name")
    local mapLabel=prepMap and "PREP AREA" or dungeonPrep and (pickupProof and (pickupProof.kind=="lead" and "LEAD AREA" or "PICKUP AREA")
        or "DUNGEON OVERVIEW") or "QUEST MAP"
    w.mapHeading:SetText(not prepMap and validName(displayMap) and (mapLabel.."  |  "..displayMap) or mapLabel)
    local mapBand=band
    local exteriorPickup=(prepMap or pickupProof) and outdoor(map)==map
    if chosen and (exteriorPickup or (dest and chosen.kind=="zone" or selectedHeld and heldPreview)
        and map~=chosen.map and map~=chosen.artMap) then
        local root=outdoor(map) or map
        if selectedHeld or exteriorPickup then mapBand=nil end
        for _,p in ipairs(result.places) do
            if p.kind=="zone" and p.map==root then mapBand=range(p);break end
        end
    end
    w.mapBand:SetText(mapBand and ("LEVELS "..mapBand) or "")
    w.mapBandFrame:SetShown(mapBand~=nil)
    w.art.hasServiceOptions=false
    for kind,text in ipairs(w.npcCheckLabels) do
        local n=w.art.serviceCounts[kind] or 0
        text:SetText(npcIcons[kind][1].." ("..n..")")
        text:SetTextColor(unpack(n>0 and palette.ink or palette.dim))
        if w.npcOptions[kind] then w.art.hasServiceOptions=true end
    end
    art(w.art,map,not exteriorPickup and not (mixedSelection and not heldPreview) and chosen and chosen.kind=="dungeon"
        and (not selectedHeld or not heldPreview or heldPreview==chosen.artMap),
        dest,pinKey)
    for i,row in ipairs(w.areas) do
        local idx=w.areaOffset+i-1
        local p=i<=areaLimit and entries[idx] or nil;row.place=p;row:SetShown(p~=nil)
        if p then
            row.name:SetText(p.name)
            local areaBand=range(p)
            local here=p.here and p.kind=="zone"
            row.detail:SetText((areaBand and ("Levels "..areaBand) or "")..(here and (areaBand and "   |   Here now" or "Here now") or ""))
            row.index:SetText(w.mode=="forYou" and not browseOnly and ("%02d"):format(idx) or "")
            local inset=w.mode=="forYou" and not browseOnly and 25 or 8
            row.name:ClearAllPoints();row.name:SetPoint("TOPLEFT",inset,-3)
            fitLine(row.name,w.areaWidth-inset-68)
            row.detail:ClearAllPoints();row.detail:SetPoint("TOPLEFT",inset,-17)
            row.detail:SetWordWrap(false);fitLine(row.detail,w.areaWidth-inset-68)
            local sum=summaries[p.id]
            row.summary=sum
            if w.mode=="dungeons" then
                -- The visible quest list alone neither describes the catalog
                -- nor proves that a quest can be picked up on this character.
                row.total:SetText(("%d listed"):format(#views[p.id]))
                row.chain:SetText(("%d known"):format(p.catalogCount or 0))
            else
                row.total:SetText(sum and ("%d start%s"):format(sum.starts,sum.starts==1 and "" or "s") or "")
                row.chain:SetText(sum and ("%d chain%s"):format(sum.chain,sum.chain==1 and "" or "s") or "")
            end
            local relative=(entries[1] and visibleScores[entries[1].id] or 0)
            row.bar:SetWidth(max(1,min(1,visibleScores[p.id]/max(1,relative))*(w.areaWidth-42)))
            row.bar:SetShown(visibleScores[p.id]>0)
            row.isSelected=p==chosen
            row.bg:SetColorTexture(row.isSelected and .215 or .09,row.isSelected and .18 or .10,row.isSelected and .13 or .11,1)
        end
    end
    w.questOffset=max(1,min(max(1,#list-questLimit+1),w.questOffset))
    w.questEmpty:SetText(missingLevel and "Quest eligibility needs your character level."
        or browseOnly and "No confirmed quests to list here." or w.questKind and "No quests match this type." or "No eligible quests confirmed here.")
    w.questEmpty:SetShown(#list==0)
    for i,row in ipairs(w.quests) do
        local q=i<=questLimit and list[w.questOffset+i-1] or nil
        row:SetShown(q~=nil)
        row.record=q
        if q then
            local picked=selectedQuest==q
            row.back:SetColorTexture(picked and .25 or .078,picked and .18 or .091,picked and .105 or .10,1)
            row.icon:SetTexture(q.kind=="kill" and "Interface\\Icons\\INV_Sword_04" or q.kind=="collect" and "Interface\\Icons\\INV_Misc_Bag_10" or GUIDE_BOOK)
            row.name:SetText((q.verifiedLevel and ("[%d] "):format(q.level) or "")..q.name)
            row.detail:SetText((caption[q.kind] or "Quest")..rateLine(q)..
                (q.journeyFailed and "  |  Quest failed" or q.waitingForSpace and (q.waitingForSpace=="unknown" and "  |  Quest-log space unknown" or q.waitingForSpace=="batch" and "  |  Later pickup" or "  |  Quest log full") or q.min>result.level and ("  |  Requires level "..q.min) or q.held and q.lowXP and "  |  In log: not an XP recommendation" or not q.fits and "  |  Outside leveling band" or ""))
            local g=q.giver
            local heldTrack=heldTrackState(q)
            row.heldTrack=heldTrack
            local canTrack=heldTrack~=nil or g and not q.levelingReputationDelay and not q.dungeonBrowseLowXP and not g.displayOnly and positive(g.map) and validPoint(g.x,g.y)
            row.dungeonPickupProof=nil
            local preparing=w.mode=="dungeons" and not q.held
            local start=preparing and AT.GetDungeonBrowsePickupProof(q,chosen,result)
            if preparing then
                row.dungeonPickupProof=start and start.kind=="point" and start or nil
                canTrack=row.dungeonPickupProof~=nil and not q.dungeonBrowseLowXP and not q.waitingForSpace
            end
            row.waypoint:SetShown(canTrack and true or false)
            if q.levelingReputationHint then row.detail:SetText(q.levelingReputationHint)
            elseif q.waitingForSpace then -- Keep the capacity warning visible; the detail panel shows the giver.
            elseif start and start.kind=="point" then row.detail:SetText(startDescription({map=start.map,x=start.x,y=start.y,name=start.actor}))
            elseif start and start.kind=="area" then row.detail:SetText("Pickup area known; exact position not verified")
            elseif start and start.kind=="lead" then row.detail:SetText("Confirm this recorded lead before traveling")
            elseif preparing and q.confirmed and not field(g,"carried") then row.detail:SetText("No verified pickup map")
            elseif g then row.detail:SetText(startDescription(g))
            elseif chosen and chosen.kind=="dungeon" and q.held then
                row.detail:SetText(AT.GetLevelGuideActionText(q) or row.detail:GetText())
            elseif chosen and chosen.kind=="dungeon" then
                row.detail:SetText(row.detail:GetText().."  |  Start not recorded")
            end
            if q.chain then row.detail:SetText("Follow-up  |  "..row.detail:GetText())
            elseif not q.confirmed then row.detail:SetText("Unverified lead  |  "..row.detail:GetText()) end
            local payout=safe(AT.GetLevelGuideDungeonRewardGate,q,chosen)
            if payout then
                local reason=payout=="mixed" and "XP requires work outside this dungeon"
                    or payout=="done_here" and "This dungeon leg is done"
                    or payout=="split" and "XP requires both dungeons" or "Dungeon progress unverified"
                row.detail:SetText(reason.."  |  "..row.detail:GetText())
            elseif q.exactXP then row.detail:SetText(("%d XP  |  "):format(q.exactXP)..row.detail:GetText())
            elseif q.estimatedXP then row.detail:SetText(("Est. %d XP  |  "):format(q.estimatedXP)..row.detail:GetText()) end
            if w.mode=="dungeons" and q.lowXP then row.detail:SetText("Low XP  |  "..row.detail:GetText()) end
            local selected=heldTrack=="active" or not heldTrack and canTrack and trackedGiver and trackedGiver.id==q.id
            row.waypoint.caption:SetText(heldTrack and (heldTrack=="active" and "Active" or "Track") or selected and "Stop" or "Track")
            active(row.waypoint,selected)
            local width=w.questWidth-(canTrack and 88 or 32)
            local showHeld=w.mode=="dungeons" and q.held==true
            fitLine(row.name,max(45,width-(showHeld and 117 or 0)))
            fitLine(row.detail,width)
            local status=picked and starterSlotUnverified and "Recorded start" or q.status
            if picked and starterSlotUnverified then row.detail:SetText("Check the quest offer on this item.") end
            row.status:SetText(showHeld and AT.GetDungeonBrowseStatusText(q,browsePaymentWaits[q.id]) or status)
            row.status:SetShown(showHeld)
            if showHeld then
                row.status:ClearAllPoints();row.status:SetPoint("TOPRIGHT",canTrack and -68 or -8,-4)
            end
            row.name:SetTextColor(unpack(status=="Pick up" and palette.teal or status=="Turn in" and palette.gold or palette.ink))
            row.status:SetTextColor(unpack(status=="Turn in" and palette.gold or status=="Pick up" and palette.teal or palette.dim))
        end
    end
end
local function update()
    if not guide or not guide:IsShown() then return end
    guide.result=AT.BuildLevelGuide(nil,guide.size)
    render()
end
local function queueRefresh(force,navigationOnly)
    if not guide or not guide:IsShown() then return end
    if force or not (C_Timer and C_Timer.After) then
        local full=not navigationOnly or refreshQueued and refreshQueued.full
        refreshQueued=nil
        if full or not guide.result then update() else render() end
        return
    end
    if refreshQueued then
        -- A genuine quest/zone signal always wins over route-only redraws.
        if not navigationOnly then refreshQueued.full=true end
        return
    end
    local ticket={full=not navigationOnly}
    refreshQueued=ticket
    C_Timer.After(.23,function()
        if refreshQueued~=ticket then return end
        refreshQueued=nil
        if ticket.full or not guide.result then update() else render() end
    end)
end
refreshGuideNavigation=function() queueRefresh(false,true) end
function AT.RefreshLevelGuide()
    queueRefresh()
end
-- Journey owns a separate map surface. Share NQT's native tile and pin
-- renderer, never the Browse frame or its filters, pins, and zoom state.
local function createJourneyChart(parent)
    local f=CreateFrame("Frame",nil,parent)
    f.tiles,f.startMarks,f.areaRing,f.serviceMarks={},{},{},{}
    if f.SetClipsChildren then f:SetClipsChildren(true) end
    fill(f,"BACKGROUND",{.055,.071,.077,1}):SetAllPoints()
    f:EnableMouse(true)
    guideWheel(f,function(self,delta) zoomGuideMap(self,delta) end)
    f.fallback=f:CreateTexture(nil,"ARTWORK")
    f.fallback:SetSize(54,54);f.fallback:SetPoint("CENTER",0,14)
    f.pin=CreateFrame("Frame",nil,f)
    f.pin:SetFrameLevel(f:GetFrameLevel()+3)
    f.pin:SetSize(20,24)
    f.pin.marker=f.pin:CreateTexture(nil,"OVERLAY")
    f.pin.marker:SetAllPoints()
    f.pin.ring=CreateFrame("Frame",nil,f.pin)
    f.pin.ring:SetAllPoints()
    for i=1,20 do
        local d=f.pin.ring:CreateTexture(nil,"OVERLAY")
        d:SetSize(2.5,2.5);d:SetColorTexture(1,.73,.28,1)
        local a=i*math.pi/10
        d:SetPoint("CENTER",f.pin.ring,"CENTER",13*math.cos(a),13*math.sin(a))
    end
    f.pin:Hide()
    f.zoomIn=button(f,"+",22,22,0,0,function() zoomGuideMap(f,1) end)
    f.zoomOut=button(f,"-",22,22,0,0,function() zoomGuideMap(f,-1) end)
    for i,b in ipairs({f.zoomOut,f.zoomIn}) do
        b:ClearAllPoints();b:SetPoint("TOPRIGHT",f,"TOPRIGHT",-(6+(2-i)*26),-6)
        b:SetFrameLevel(f:GetFrameLevel()+4)
        guideWheel(b,function(_,d) zoomGuideMap(f,d) end)
    end
    f.caption=label(f,"GameFontHighlightSmall","",palette.ink)
    f.caption:SetPoint("BOTTOMLEFT",9,8);f.caption:SetWordWrap(false)
    f.artMessage=label(f,"GameFontHighlightSmall","",palette.dim)
    f.artMessage:SetPoint("CENTER",0,-23)
    function f:ShowFieldMap(map,x,y)
        -- Same native tile renderer, independent viewport and zoom. The
        -- field desk paints advisory markers, never a native quest pin.
        self.caption:Hide()
        self.shownMap=map
        if not self.baseArt then self.artKey=nil end
        local key=tostring(map)..":"..tostring(x)..":"..tostring(y)
        if self.pinKey~=key or self.lastWidth~=self:GetWidth() or self.lastHeight~=self:GetHeight()
            or not self.baseArt then
            self.lastWidth,self.lastHeight=self:GetWidth(),self:GetHeight()
            art(self,map,nil,nil,key)
            if self.baseArt and x and y then
                self.centerX,self.centerY=x,y
                if self.zoom>1 then drawGuideMap(self) end
            end
        end
        self.artMessage:SetText("Map art unavailable")
        self.artMessage:SetShown(not self.baseArt)
        self:DrawStops()
    end
    function f:ShowStep(q,phase,area,snapshot)
        local qid=type(q)=="table" and q.id
        if self.census~=snapshot or self.questID~=qid or self.phase~=phase or self.area~=area then
            self.census,self.questID,self.phase,self.area=snapshot,qid,phase,area
            local map,x,y,exact,name
            if positive(qid) and phase=="turn_in" and q.held then
                map,x,y,exact,name=readyJourneyReference(qid,snapshot and snapshot.currentMap or q.journeyMap,
                    snapshot and snapshot.capturedPOIs or noRankedPOIs)
                if not exact then x,y=nil,nil end
                map=map or q.journeyTurnInMap or namedReadyBrowseMap(qid)
            elseif positive(qid) and phase=="objectives" and q.held then
                map,x,y=journeyDestination(q,phase)
                map=map or q.journeyBrowseMap or q.journeyMap
            elseif positive(qid) and phase=="pick_up" and not q.journeyCarriedStartItem then
                map,x,y=journeyDestination(q,phase)
                map=map or q.journeyOfferMap
            end
            if not positive(map) then map=area end
            self.shownMap=map
            self.location=positive(map) and field(mapInfo(map),"name") or nil
            self.journeyMarker=positive(map) and validPoint(x,y) and {x=x,y=y,phase=phase,name=name} or nil
            self.cacheKey=tostring(qid)..":"..tostring(phase)..":"..tostring(map)..":"..tostring(x)..":"..tostring(y)
        end
        local width,height=self:GetWidth(),self:GetHeight()
        if self.lastPaint~=self.cacheKey or self.lastWidth~=width or self.lastHeight~=height then
            self.lastPaint,self.lastWidth,self.lastHeight=self.cacheKey,width,height
            art(self,self.shownMap,nil,self.journeyMarker,self.cacheKey)
        end
        self.caption:SetWidth(max(1,width-18))
        local areaName=validName(self.location) and self.location or ""
        self.caption:SetText(areaName..(areaName~="" and not self.journeyMarker and "  |  Area overview" or ""))
        self.artMessage:SetText(self.shownMap and "Map art unavailable" or "No area verified yet")
        self.artMessage:SetShown(not self.baseArt)
    end
    return f
end
local function trackBrowseQuest(self,row)
    local q=row.record
    if not q then return end
    if q.held then
        if not (self:IsShown() and row:IsShown() and row.waypoint:IsShown())
            or heldTrackState(q)~="available" then return end
        local shown=q.status=="Turn in" and "turn_in" or "objectives"
        local phase=heldGuideLivePhase(q.id,shown)
        if phase~=shown or safe(Q and Q.IsQuestDisabledForSession,q.id)==true then
            -- A click on the old phase is not consent to track a different
            -- destination. Repaint the actual phase before another click.
            if self:RefreshJourneyEvidence() then render() end
            return
        end
        trackHeld(q);return
    end
    if self.mode=="dungeons" then
        local shown=row.dungeonPickupProof
        if not (shown and shown.kind=="point" and row:IsShown() and row.waypoint:IsShown()) then return end
        if trackedGiver and trackedGiver.id==q.id and shown.owner==AT.char and shown.guid==safe(UnitGUID,"player") then
            AT.TrackLevelGuideGiver(q);return
        end
        local evidence,fresh=AT.RefreshDungeonBrowsePickup(self,shown)
        if evidence and not fresh.dungeonBrowseLowXP and not fresh.waitingForSpace then
            local pickup={}
            for k,v in pairs(fresh) do pickup[k]=v end
            pickup.giver={map=evidence.map,x=evidence.x,y=evidence.y,name=evidence.actor,
                npc=evidence.method~="map_offer" or field(fresh.giver,"npc")==true,entity=evidence.entity}
            if AT.TrackLevelGuideGiver(pickup) then return end
        end
        render();return
    end
    local expected=q.giver
    if not expected or not q.confirmed or q.status~="Pick up" or type(q.journeyOffers)~="table"
        or trackedGiver and trackedGiver.id==q.id then
        -- Ordinary recorded starts and explicit Stop keep their usual semantics.
        AT.TrackLevelGuideGiver(q);return
    end
    if not (self:IsShown() and row:IsShown() and row.waypoint:IsShown()) then return end
    if not positive(q.id) or blockedGuidePickup(q.id) or safe(InCombatLockdown)==true then return end
    local selected=self.renderedPlaceID
    local owner,guid=AT.char,safe(UnitGUID,"player")
    if not (self:RefreshJourneyEvidence() and owner==AT.char and safe(UnitGUID,"player")==guid) then return end
    for _,place in ipairs(self.result.places or {}) do
        if place.id==selected then
            for _,fresh in ipairs(place.quests or {}) do
                if fresh.id==q.id then
                    local actual=fresh.giver
                    if fresh.confirmed and not fresh.held and fresh.status=="Pick up"
                        and not fresh.levelingReputationDelay and type(fresh.journeyOffers)=="table" and actual
                        and expected.map==actual.map and expected.entity==actual.entity and expected.name==actual.name
                        and validPoint(expected.x,expected.y) and validPoint(actual.x,actual.y)
                        and abs(expected.x-actual.x)<.0001 and abs(expected.y-actual.y)<.0001
                        and AT.TrackLevelGuideGiver(fresh) then return end
                    break
                end
            end
            break
        end
    end
    -- A refreshed different actor is a new choice, not permission to route.
    render()
end
-- A zone notification can precede the actual map change. The visible
-- guide checks only the player's chart, never the user's world map.
-- For a few seconds after arrival, compare just local starter witnesses
-- so a late POI batch can recover even without a second game event.
function AT.FollowLevelingLocation(self)
    local snap=self.result
    if not snap or not positive(snap.level) or self:HasQueuedGuideCensus() or not self:IsShown() then return end
    local raw=safe(M and M.GetBestMapForUnit,"player")
    local probe=self.levelingProbe
    if not probe or probe.map~=snap.currentMap or probe.raw~=snap.rawPlayerMap then
        probe={map=snap.currentMap,raw=snap.rawPlayerMap,left=5};self.levelingProbe=probe
    end
    local changed=raw~=snap.rawPlayerMap
    if changed and not positive(raw) and not probe.transient then
        probe.transient=true;return true -- tolerate one nil frame during a handoff
    end
    probe.transient=nil
    if not changed and positive(raw) then
        local zone,name=AT.GetLevelGuidePlayerZoneChart(raw)
        changed=zone and (zone~=snap.currentMap or validName(name) and name~=snap.currentPlaceName)
            or not zone and field(mapInfo(raw),"mapType")==4 and snap.currentPlaceID
                and snap.currentPlaceID:match("^zone:")
    end
    if not changed and probe.left>0 and positive(snap.currentMap) then
        probe.left=probe.left-1
        -- An eligible profile can hydrate after the arrival event. Reuse
        -- the five initial probes; stationary complete profiles do no work.
        changed=snap.awaitingRace and AT.ReadLevelGuideRaceIdentity()~=nil
            or snap.awaitingClass and AT.ReadLevelGuideClassIdentity()~=nil
        if not changed then
            local function keyFor(chart) return AT.LevelingOfferKey(safe(Q and Q.GetQuestsOnMap,chart)) end
            changed=keyFor(snap.currentMap)~=snap.offerKey or snap.microKey and keyFor(raw)~=snap.microKey
        end
    end
    if changed then
        if self:RefreshJourneyEvidence() then render() end
        return true
    end
end
local function buildWindow()
    -- The Guide and Options share the NQT visual vocabulary: warm surfaces,
    -- bronze rule, gold category stripe. This is a persistent shell, not a
    -- reimplementation of any mode or an independent quest controller.
    local function guideNavigation(canvas)
        local n=CreateFrame("Frame",nil,canvas,"BackdropTemplate")
        local warm={.063,.056,.044,1}
        local accent={.92,.70,.35,1}
        local dim={.76,.69,.57,1}
        fill(n,"BACKGROUND",warm):SetAllPoints()
        local function place(o,parent,x,y,width,height)
            o:ClearAllPoints();o:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
            o:SetSize(width,height)
        end
        local function textSize(o,size)
            local face,_,flags=safe(o.GetFont,o)
            if face then o:SetFont(face,size,flags) end
        end
        local header=label(n,"GameFontHighlightSmall","LEVEL GUIDE",accent);textSize(header,11)
        local footer=label(n,"GameFontHighlightSmall","WOW FOREVER",dim);textSize(footer,10)
        local rule=fill(n,"BORDER",{.37,.29,.19,1})
        local selection,sidebar="leveling",false
        n.sections={}
        function n:Attach(b,key,caption,subtitle,order)
            -- Preserve the caller's exact callbacks and ownership rules.
            b.key,b.guideOrder=key,order
            b.caption:SetWordWrap(false);textSize(b.caption,14)
            b.caption:SetJustifyH("LEFT")
            b.subline=label(b,"GameFontHighlightSmall",subtitle,dim);textSize(b.subline,11)
            b.subline:SetWordWrap(false)
            b.stripe=fill(b,"BORDER",accent)
            b.rim=fill(b,"BORDER",{.45,.36,.23,1})
            b.wash:SetColorTexture(.98,.84,.58,.10)
            self.sections[#self.sections+1]=b
            if AT.AttachSettingsTooltip then
                AT.AttachSettingsTooltip(b,caption,subtitle,"ANCHOR_RIGHT")
            end
        end
        function n:Paint(activeKey)
            selection=activeKey
            self.current=activeKey
            for _,b in ipairs(self.sections) do
                local picked=b.key==selection
                b.bg:SetColorTexture(picked and .223 or .090,picked and .163 or .078,picked and .095 or .058,1)
                b.rim:SetColorTexture(picked and .60 or .29,picked and .46 or .24,picked and .28 or .17,1)
                b.stripe:SetShown(picked)
                b.caption:SetTextColor(unpack(picked and {1,.88,.66,1} or palette.ink))
            end
        end
        function n:Layout(ww,hh)
            table.sort(self.sections,function(a,b) return a.guideOrder<b.guideOrder end)
            -- A compact row uses the same button instances/callbacks instead of
            -- crossing or cloning hit targets as the viewport is resized.
            sidebar=ww>=1078
            local span=sidebar and 145 or 0
            self.railWidth=span
            place(self,canvas,13,sidebar and 66 or 55,sidebar and 143 or ww-26,
                sidebar and hh-82 or 29)
            header:SetShown(sidebar);footer:SetShown(sidebar);rule:SetShown(sidebar)
            if sidebar then
                place(header,self,12,12,120,15)
                place(rule,self,12,31,119,1)
                place(footer,self,12,hh-108,120,15)
            end
            local compactWidth=math.floor((self:GetWidth()-16)/#self.sections)
            for i,b in ipairs(self.sections) do
                local bw,bh=sidebar and 127 or compactWidth,sidebar and 49 or 27
                place(b,self,sidebar and 8 or (i-1)*(bw+5),sidebar and (42+(i-1)*55) or 0,bw,bh)
                place(b.rim,b,0,bh-1,bw,1)
                place(b.stripe,b,0,1,3,bh-2)
                place(b.caption,b,12,sidebar and 7 or 4,bw-19,19)
                place(b.subline,b,12,27,bw-18,15)
                b.subline:SetShown(sidebar)
            end
            return span
        end
        return n
    end

    if not CreateFrame or not UIParent then return end
    local w=CreateFrame("Frame","NQTLevelGuide",UIParent,"BackdropTemplate")
    guide=w
    local savedSize=tonumber(AT.char and AT.char.levelGuidePartySize) or 1
    w.mode,w.size,w.areaOffset,w.questOffset="zones",min(3,max(1,floor(savedSize))),1,1
    w:SetFrameStrata("FULLSCREEN_DIALOG")
    w:SetClampedToScreen(true);w:SetMovable(true);w:SetResizable(true);w:EnableMouse(true)
    w:SetPoint("CENTER",UIParent,"CENTER")
    local pref=AT.db or AT.char or {}
    local fittedWidth,fittedHeight
    local function fitViewport(onlyIfChanged)
        local sw,sh=safe(UIParent.GetWidth,UIParent),safe(UIParent.GetHeight,UIParent)
        if onlyIfChanged and sw==fittedWidth and sh==fittedHeight then return false end
        fittedWidth,fittedHeight=sw,sh
        local scale=positive(sw) and positive(sh) and max(.1,min(1,(sw-28)/750,(sh-36)/526)) or 1
        w:SetScale(scale)
        local maxW=positive(sw) and max(750,floor((sw-8)/scale)) or 1250
        local maxH=positive(sh) and max(526,floor((sh-8)/scale)) or 860
        if w.SetResizeBounds then w:SetResizeBounds(750,526,maxW,maxH)
        elseif w.SetMinResize then w:SetMinResize(750,526);w:SetMaxResize(maxW,maxH) end
        w:SetSize(w.maximized and maxW or min(maxW,max(750,tonumber(pref.levelGuideWidth) or 870)),
            w.maximized and maxH or min(maxH,max(526,tonumber(pref.levelGuideHeight) or 642)))
        return true
    end
    fitViewport()
    local canvas=CreateFrame("Frame",nil,w,"BackdropTemplate")
    w.canvas=canvas
    canvas:SetPoint("TOPLEFT",w,"TOPLEFT")
    if canvas.SetBackdrop then
        local solid="Interface\\Buttons\\WHITE8X8"
        canvas:SetBackdrop({bgFile=solid,edgeFile=solid,
            edgeSize=1,insets={left=1,right=1,top=1,bottom=1}})
        canvas:SetBackdropColor(.036,.031,.024,.99);canvas:SetBackdropBorderColor(.60,.47,.28,1)
    end
    w.zoneHideHeld=pref.levelGuideHideHeld~=false
    -- The Dungeon guide is also a checklist for the run you are in.
    -- Don't inherit the other Browse tab's default "hide accepted" state.
    w.dungeonHideHeld=pref.levelGuideDungeonHideHeld==true
    w.hideHeld=w.zoneHideHeld
    local preferredScale=tonumber(pref.levelGuideScale)
    w.scalePercent=positive(preferredScale) and max(70,min(160,floor(preferredScale+.5))) or 100
    w.npcOptions=type(pref.levelGuideNPCIcons)=="table" and pref.levelGuideNPCIcons or {}
    pref.levelGuideNPCIcons=w.npcOptions
    local mast=CreateFrame("Frame",nil,canvas)
    mast:SetPoint("TOPLEFT",9,-8);mast:SetPoint("TOPRIGHT",-9,-8);mast:SetHeight(44)
    mast:EnableMouse(true);mast:RegisterForDrag("LeftButton")
    mast:SetScript("OnDragStart",function() if not w.maximized then w:StartMoving() end end)
    mast:SetScript("OnDragStop",function() w:StopMovingOrSizing() end)
    local mastBG=fill(mast,nil,{.074,.065,.049,1});mastBG:SetAllPoints()
    w.mastRule=rect(canvas,"BORDER",palette.edge,16,-53,838,1)
    local crest=mast:CreateTexture(nil,"ARTWORK")
    crest:SetSize(37,37);crest:SetPoint("TOPLEFT",9,-3)
    crest:SetTexture("Interface\\AddOns\\NQT\\MinimapAT.tga")
    local title=label(mast,"GameFontNormalLarge","Nexus Quest Tools",palette.gold);title:SetPoint("TOPLEFT",54,-3)
    local font,_,flags=safe(title.GetFont,title)
    if font then title:SetFont(font,21,flags) end
    w.headerSub=label(mast,"GameFontHighlightSmall","",palette.dim);w.headerSub:SetPoint("TOPLEFT",55,-27)
    local close=CreateFrame("Button",nil,canvas,"UIPanelCloseButton")
    close:SetSize(28,28);close:SetPoint("TOPRIGHT",-10,-8)
    w.closeButton=close
    close:SetFrameLevel(mast:GetFrameLevel()+4)
    close:SetScript("OnClick",function() w:Hide() end)
    local maximize=CreateFrame("Button",nil,canvas)
    w.maximizeButton=maximize
    maximize:SetSize(28,28)
    maximize:SetPoint("RIGHT",close,"LEFT",-3,0)
    -- The movable mast occupies this same screen region. Keep both actions
    -- above its mouse-enabled drag surface, regardless of creation order.
    maximize:SetFrameLevel(close:GetFrameLevel())
    maximize:EnableMouse(true)
    maximize:RegisterForClicks("LeftButtonUp")
    if maximize.SetHitRectInsets then maximize:SetHitRectInsets(3,3,3,3) end
    maximize:SetScript("OnClick",function(_,mouseButton)
        if mouseButton==nil or mouseButton=="LeftButton" then w.toggleMaximize() end
    end)
    local sprite="Interface\\AddOns\\NQT\\LevelGuideWindowControls.tga"
    maximize:SetNormalTexture(sprite)
    maximize:SetPushedTexture(sprite)
    maximize:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD")
    close:SetNormalTexture(sprite);close:SetPushedTexture(sprite);close:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD")
    local step=1/8
    close:GetNormalTexture():SetTexCoord(4*step,5*step,0,1)
    close:GetPushedTexture():SetTexCoord(5*step,6*step,0,1)
    local function updateMaximizeArt()
        local left=w.maximized and 2*step or 0
        maximize:GetNormalTexture():SetTexCoord(left,left+step,0,1)
        maximize:GetPushedTexture():SetTexCoord(left+step,left+2*step,0,1)
    end
    updateMaximizeArt()
    maximize:SetScript("OnEnter",function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
        GameTooltip:SetText(w.maximized and "Restore window" or "Maximize Level Guide")
        GameTooltip:Show()
    end)
    maximize:SetScript("OnLeave",function(self)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    local check=CreateFrame("CheckButton",nil,canvas,"UICheckButtonTemplate")
    w.inQuestLog=check
    check:SetSize(24,24);check:SetPoint("TOPRIGHT",-329,-10)
    check:SetFrameLevel(close:GetFrameLevel())
    check:EnableMouse(true);check:SetChecked(w.hideHeld)
    local checkText=label(check,"GameFontHighlightSmall","Hide In-Log Quests",palette.ink)
    checkText:SetPoint("LEFT",check,"RIGHT",2,0)
    if check.SetHitRectInsets then check:SetHitRectInsets(0,-110,0,0) end
    check:SetScript("OnClick",function(self)
        w.hideHeld=self:GetChecked() and true or false
        if w.mode=="dungeons" then
            w.dungeonHideHeld=w.hideHeld
            pref.levelGuideDungeonHideHeld=w.hideHeld
        else
            w.zoneHideHeld=w.hideHeld
            pref.levelGuideHideHeld=w.hideHeld
        end
        w.questOffset=1;render()
    end)
    check:SetScript("OnEnter",function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
        GameTooltip:SetText("Hide In-Log Quests")
        GameTooltip:AddLine("Checked: hide quests already in your quest log.",.88,.88,.88,true)
        GameTooltip:Show()
    end)
    check:SetScript("OnLeave",function(self)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    if UISpecialFrames then
        local found
        for _,frameName in ipairs(UISpecialFrames) do if frameName=="NQTLevelGuide" then found=true end end
        if not found then UISpecialFrames[#UISpecialFrames+1]="NQTLevelGuide" end
    end
    local page=CreateFrame("Frame",nil,canvas)
    w.guidePage=page
    w.sectionNav=guideNavigation(canvas)
    w.tabs={}
    local browseTabs,browseFilters,browseAreas={},{},{}
    w.browseAreaScroll={}
    local function chooseBrowseArea(id)
        local guid=safe(UnitGUID,"player")
        if validName(guid) and (w.mode=="zones" or w.mode=="dungeons") then
            browseAreas[w.mode]={id=id,owner=AT.char,guid=guid}
            -- Explicit area selection takes precedence over past scrolling.
            w.browseAreaScroll[w.mode]=nil
        end
    end
    local function rememberedBrowseArea(mode)
        local choice=browseAreas[mode or w.mode]
        if choice and choice.owner==AT.char and choice.guid==safe(UnitGUID,"player") then return choice.id end
    end
    local function rememberCurrentBrowseTab()
        -- Only the explicit choice belongs to the tab; an automatically
        -- displayed row, a Journey selection, or a route never does.
        if w.mode=="zones" or w.mode=="dungeons" then
            browseTabs[w.mode]=w.browseQuest
            browseFilters[w.mode]={w.search:GetText(),w.low:GetText(),w.high:GetText(),objectiveKind=w.questKind}
        end
    end
    function w:HasGuideLevelChanged()
        return self.result and AT.GetLiveLevelGuideLevel()~=self.result.level
    end
    w.dynamicLevelGuide=true
    local tabs={{"dungeons","Dungeons",78}}
    for _,d in ipairs(tabs) do
        local mode=d[1]
        w.tabs[mode]=button(w.sectionNav,d[2],d[3],21,0,0,function()
            -- Dungeon recommendations depend on level bands. An explicit
            -- tab click can precede the queued level-up redraw.
            if mode=="dungeons" and (w:HasQueuedGuideCensus() or w:HasGuideLevelChanged()
                or w.HasJourneyCapacityOpened and w:HasJourneyCapacityOpened()
                or w.HasDungeonBrowseLogChanged and w:HasDungeonBrowseLogChanged(rememberedBrowseArea(mode))
                or w.HasSelectedDungeonPhaseChanged and w:HasSelectedDungeonPhaseChanged(rememberedBrowseArea(mode)))
                and not w:RefreshJourneyEvidence() then return end
            if mode=="zones" and w.HasSelectedZoneReadyChanged
                and w:HasSelectedZoneReadyChanged(rememberedBrowseArea(mode))
                and not w:RefreshJourneyEvidence() then return end
            if w.batchView then
                local p=w.batchView.areaPicker
                if p and p.expeditionFollow then p.expeditionFollow:PauseForReview() end
                w.batchView:Hide()
            end
            rememberCurrentBrowseTab()
            local choice=browseTabs[mode]
            w.mode,w.areaOffset,w.questOffset=mode,1,1
            local filters=browseFilters[mode]
            w.questKind=filters and filters.objectiveKind or nil
            local previousBatch=w.batch
            w.batch=true
            w.search:SetText(filters and filters[1] or "")
            w.low:SetText(filters and filters[2] or "")
            w.high:SetText(filters and filters[3] or "")
            w.batch=previousBatch
            -- The normal Browse renderer revalidates owner and quest
            -- phase against its current census, then applies user filters.
            w.selection,w.selectedQuest,w.browseQuest=choice and choice.place or rememberedBrowseArea(),nil,choice
            w.followSelection=w.selection~=nil
            local anchor=w.browseAreaScroll[mode]
            w.restoreBrowseAreaAnchor=nil
            if anchor then
                local who=safe(UnitGUID,"player")
                if anchor.owner==AT.char and validName(who) and anchor.guid==who and anchor.selection==w.selection
                    and anchor.search==w.search:GetText() and anchor.low==w.low:GetText()
                    and anchor.high==w.high:GetText() and anchor.kind==w.questKind then
                    w.restoreBrowseAreaAnchor=anchor.id
                else w.browseAreaScroll[mode]=nil end
            end
            if w.partyMenu then w.partyMenu:Hide() end
            w.search:ClearFocus();w.low:ClearFocus();w.high:ClearFocus()
            if w.layout then w.layout() end
            render()
        end)
        w.sectionNav:Attach(w.tabs[mode],mode,d[2],"Instance quests",3)
    end
    function w:HasJourneyLocationChanged()
        local result=self.result
        if type(result)~="table" then return true end
        local raw=safe(M and M.GetBestMapForUnit,"player")
        local normalized=AT.GetLevelGuidePlayerZoneChart(raw)
        if not normalized and type(result.currentPlaceID)=="string" and result.currentPlaceID:match("^dungeon:") and positive(raw) then
            normalized=raw
        end
        return normalized~=result.currentMap
    end
    function w:HasQueuedGuideCensus()
        return refreshQueued and refreshQueued.full or false
    end
    function w:HasDungeonBrowseLogChanged(area)
        if not area or not self.result or not AT.GetDungeonGuideNativeLogEvidence then return false end
        for _,place in ipairs(self.result.places or {}) do
            if place.id==area and place.kind=="dungeon" then
                local rows=AT.GetUniqueDungeonQuestRows(place,true)
                for _,q in ipairs(rows) do
                    local owns,done=safe(AT.GetDungeonGuideNativeLogEvidence,q.id,not q.held)
                    if owns==true and not q.held or owns=="hidden" and not q.held
                        or owns==true and done==true and q.held and q.status=="In log" and not q.journeyFailed
                        or not (self.result.completed and self.result.completed[q.id]==true)
                        and safe(Q and Q.IsQuestFlaggedCompleted,q.id)==true
                        and not safe(AT.IsLevelGuideActiveRepeat,q.id) then return true end
                end
                break
            end
        end
        return false
    end
    function w:RefreshJourneyEvidence()
        local result=safe(AT.BuildLevelGuide,nil,self.size)
        if type(result)~="table" then return false end
        self.result=result
        -- An explicit click just read the full census. Consume its older
        -- queued redraw; subsequent events still enqueue fresh work.
        refreshQueued=nil
        return true
    end
    w.OnJourneyViewChanged=render
    if AT.CreateLevelGuideBatchView then
        w.batchView=AT.CreateLevelGuideBatchView(w,page,{fill=fill,label=label,button=button,wheel=guideWheel,journeyChart=createJourneyChart})
        if w.batchView then
            w.batchTab=button(w.sectionNav,"Leveling",107,21,0,0,function()
                -- Browse can retain a snapshot while the zone or level-up
                -- notification is queued. Use only a valid native level.
                -- An already-queued quest/gossip event may unlock the next
                -- step even when there was no previous step to revalidate.
                if (w:HasQueuedGuideCensus()
                    or w:HasGuideLevelChanged() or w:HasJourneyLocationChanged()
                    or w.HasJourneyDisplayedPhaseChanged and w:HasJourneyDisplayedPhaseChanged()
                    or w.HasJourneyNewHeldEvidence and w:HasJourneyNewHeldEvidence()
                    or w.HasJourneyCapacityOpened and w:HasJourneyCapacityOpened())
                    and not w:RefreshJourneyEvidence() then return end
                rememberCurrentBrowseTab()
                if w.partyMenu then w.partyMenu:Hide() end
                if w.scaleMenu then w.scaleMenu:Hide() end
                w.search:ClearFocus();w.low:ClearFocus();w.high:ClearFocus()
                if w.batchView.ShowLeveling then w.batchView:ShowLeveling()
                else w.batchView:ShowJourney() end
                render()
            end)
            w.sectionNav:Attach(w.batchTab,"leveling","Leveling","What to do next",1)
            if w.batchView.ShowTopZones then
                w.rankTab=button(w.sectionNav,"Top 10 Zones",105,21,0,0,function()
                    rememberCurrentBrowseTab()
                    if w.partyMenu then w.partyMenu:Hide() end
                    if w.scaleMenu then w.scaleMenu:Hide() end
                    w.search:ClearFocus();w.low:ClearFocus();w.high:ClearFocus()
                    if w.batchView:ShowTopZones() then render() end
                end)
                w.sectionNav:Attach(w.rankTab,"rank","Top 10 Zones","Compare areas",2)
            end
        end
    end
    w.ShowJourneyAreaInBrowser=function(place,quest)
        if type(place)~="table" or not place.id then return end
        if w.batchView then w.batchView:Hide() end
        rememberCurrentBrowseTab()
        w.mode=place.kind=="dungeon" and "dungeons" or "zones"
        -- Browsing a newly chosen recommendation deliberately replaces
        -- this tab's prior selection, not the other Browse tab's.
        browseTabs[w.mode]=nil
        browseFilters[w.mode]=nil
        chooseBrowseArea(place.id)
        -- A prior area badge must not hide the new recommendation.
        w.questKind=nil
        local previousBatch=w.batch
        w.batch=true
        w.search:SetText("");w.low:SetText("1");w.high:SetText("60")
        w.batch=previousBatch
        w.areaOffset,w.questOffset,w.selection,w.selectedQuest,w.browseQuest,w.followSelection=1,1,place.id,nil,nil,true
        if quest and positive(quest.id) then
            w.browseQuest={id=quest.id,place=place.id,owner=AT.char,guid=safe(UnitGUID,"player"),
                held=quest.held==true,confirmed=true,inspectHeld=quest.held==true}
            if quest.status=="Turn in" and quest.journeyRankedReadyMap==place.map and remoteOutdoorPayout[quest.id] then
                w.browseQuest.recipientChart=place.map
            elseif place.kind=="zone" and quest.status=="Turn in" and quest.journeyTurnInMap==place.map then
                local native=safe(AT.GetLevelGuideSharedReadyRecipient,w.result,place.map,quest.id)
                local actor=native and (native.journeyTurnInActor or native.journeyDialogActor)
                if validName(actor) then w.browseQuest.recipientChart,w.browseQuest.recipientActor=place.map,actor end
            end
        end
        if w.layout then w.layout() end
        render()
    end
    w.group={}
    local menu=CreateFrame("Frame",nil,canvas)
    w.partyMenu=menu
    menu:SetSize(74,70);menu:SetPoint("TOPRIGHT",-81,-37)
    menu:SetFrameLevel(close:GetFrameLevel()+15)
    menu:EnableMouse(true)
    local menuBg=fill(menu,nil,{.10,.10,.093,1});menuBg:SetAllPoints()
    menu:Hide()
    w.partyChoice=button(canvas,"Solo",74,23,0,0,function()
        menu:SetShown(not menu:IsShown())
        if w.scaleMenu then w.scaleMenu:Hide() end
    end)
    w.partyChoice:ClearAllPoints();w.partyChoice:SetPoint("TOPRIGHT",-81,-10)
    w.partyChoice:SetFrameLevel(close:GetFrameLevel())
    -- The popup belongs to the fixed outer window, never the scaled canvas.
    local scaleMenu=CreateFrame("Frame",nil,w)
    w.scaleMenu=scaleMenu
    scaleMenu:SetSize(252,86);scaleMenu:SetPoint("TOPRIGHT",w,"TOPRIGHT",-60,-50)
    scaleMenu:SetFrameLevel(w:GetFrameLevel()+40);scaleMenu:EnableMouse(true)
    local scaleBack=fill(scaleMenu,"BACKGROUND",{.115,.105,.087,1});scaleBack:SetAllPoints()
    rect(scaleMenu,"ARTWORK",{.55,.40,.23,1},0,0,252,1)
    local scaleTitle=label(scaleMenu,"GameFontNormal","Interface scale",palette.gold)
    scaleTitle:SetPoint("TOPLEFT",10,-8)
    w.scaleLabel=label(scaleMenu,"GameFontHighlightSmall","",palette.ink);w.scaleLabel:SetPoint("TOPRIGHT",-10,-11)
    w.scaleHint=label(scaleMenu,"GameFontHighlightSmall","",palette.dim);w.scaleHint:SetPoint("BOTTOMLEFT",10,5)
    local slider=CreateFrame("Slider",nil,scaleMenu)
    w.scaleSlider=slider
    slider:SetOrientation("HORIZONTAL")
    slider:SetPoint("TOPLEFT",40,-30);slider:SetSize(172,24)
    slider:SetFrameLevel(scaleMenu:GetFrameLevel()+2)
    local track=fill(slider,"ARTWORK",{.46,.36,.24,1});track:SetPoint("LEFT");track:SetPoint("RIGHT");track:SetHeight(5)
    slider:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
    local thumb=slider:GetThumbTexture()
    if thumb then
        thumb:SetSize(12,18)
        if thumb.SetVertexColor then thumb:SetVertexColor(.98,.78,.43,1) end
        if thumb.SetDrawLayer then thumb:SetDrawLayer("OVERLAY") end
    end
    slider:SetMinMaxValues(70,160);slider:SetValueStep(5)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    slider:SetValue(w.scalePercent)
    slider:EnableMouse(true)
    slider:SetScript("OnValueChanged",function(_,value)
        if not positive(value) then return end
        w.scalePercent=max(70,min(160,floor(value+.5)))
        pref.levelGuideScale=w.scalePercent
        if w.layout then w.layout();render() end
    end)
    w.scaleDown=button(scaleMenu,"-",24,24,10,-30,function() slider:SetValue(max(70,w.scalePercent-5)) end)
    w.scaleUp=button(scaleMenu,"+",24,24,218,-30,function() slider:SetValue(min(160,w.scalePercent+5)) end)
    w.scaleReset=button(scaleMenu,"Reset",55,20,187,-59,function() slider:SetValue(100) end)
    scaleMenu:Hide()
    w.scaleButton=button(canvas,"Scale",74,23,0,0,function()
        scaleMenu:SetShown(not scaleMenu:IsShown())
        menu:Hide()
        if w.npcMenu then w.npcMenu:Hide() end
    end)
    w.scaleButton:ClearAllPoints();w.scaleButton:SetPoint("TOPRIGHT",-163,-10)
    w.scaleButton:SetFrameLevel(close:GetFrameLevel())
    guideWheel(w.scaleButton,function() end)
    local function scaleWheel(_,delta)
        if type(delta)=="number" and delta~=0 then slider:SetValue(max(70,min(160,w.scalePercent+(delta>0 and 5 or -5)))) end
    end
    guideWheel(slider,scaleWheel);guideWheel(scaleMenu,scaleWheel)
    w.scaleButton:SetScript("OnEnter",function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_BOTTOM");GameTooltip:SetText("Level Guide interface scale");GameTooltip:Show()
    end)
    w.scaleButton:SetScript("OnLeave",function(self)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    for i,n in ipairs({"Solo","2 players","3 players"}) do
        local size=i
        w.group[i]=button(menu,n,70,21,2,-2-(i-1)*22,function()
            menu:Hide();w.size=size
            if AT.char then AT.char.levelGuidePartySize=size end
            if w.mode=="forYou" or not w.selection then
                w.areaOffset,w.questOffset,w.selection,w.selectedQuest=1,1,nil,nil
            end
            queueRefresh(true)
        end)
    end
    local browse=CreateFrame("Frame",nil,page)
    browse:SetAllPoints(page)
    if browse.SetClipsChildren then browse:SetClipsChildren(true) end
    browse:Hide()
    w.browseLayer=browse
    local rule=rect(browse,nil,{.31,.25,.18,1},17,-114,836,1);w.filterRule=rule
    local filterTitle=label(browse,"GameFontHighlightSmall","FIND",palette.gold);filterTitle:SetPoint("TOPLEFT",19,-93)
    w.search=rangeEntry(browse,70,-85,197,54)
    local at=label(browse,"GameFontHighlightSmall","LEVELS",palette.dim);at:SetPoint("TOPLEFT",285,-93)
    w.low=rangeEntry(browse,339,-85,34,2,true)
    local sep=label(browse,"GameFontHighlight","-",palette.dim);sep:SetPoint("TOPLEFT",378,-91)
    w.high=rangeEntry(browse,395,-85,34,2,true)
    local filterChange=function()
        if w.batch then return end
        local choice=w.browseQuest
        local place=choice and choice.place or rememberedBrowseArea()
        w.areaOffset,w.questOffset,w.selection,w.followSelection=1,1,place,place~=nil
        render()
    end
    for _,e in ipairs({w.search,w.low,w.high}) do e:SetScript("OnTextChanged",filterChange) end
    local mine=button(browse,"Around my level",118,24,449,-85,function()
        local level=AT.GetLiveLevelGuideLevel()
        if not level then return end
        w.batch=true;w.low:SetText(tostring(max(1,level-3)));w.high:SetText(tostring(min(60,level+3)));w.batch=nil
        filterChange()
    end)
    local clear=button(browse,"Clear filters",100,24,574,-85,function()
        w.batch=true;w.search:SetText("");w.low:SetText("");w.high:SetText("");w.batch=nil
        w.questKind=nil -- this tab only; keep the shared In Quest Log preference
        filterChange()
    end)
    w.filters={filterTitle,w.search,at,w.low,sep,w.high,mine,clear,rule}
    local hero=CreateFrame("Frame",nil,browse)
    w.hero=hero
    hero:SetSize(836,176);hero:SetPoint("TOPLEFT",17,-149)
    local background=fill(hero,nil,{.11,.123,.126,1});background:SetAllPoints()
    w.heroEdge=rect(hero,"ARTWORK",{.65,.44,.22,1},0,0,2,176)
    w.art=CreateFrame("Frame",nil,browse)
    w.art:SetSize(215,150);w.art:SetPoint("TOPRIGHT",0,0)
    w.art.tiles,w.art.startMarks,w.art.areaRing,w.art.serviceMarks={},{},{},{}
    local artBack=fill(w.art,nil,{.075,.089,.095,1});artBack:SetAllPoints()
    local mapLevel=CreateFrame("Frame",nil,w.art)
    w.mapBandFrame=mapLevel
    mapLevel:SetSize(125,20);mapLevel:SetPoint("TOP",w.art,"TOP",0,-5)
    mapLevel:SetFrameLevel(w.art:GetFrameLevel()+8)
    local mapLevelBG=fill(mapLevel,"BACKGROUND",{.05,.06,.07,.90});mapLevelBG:SetAllPoints()
    w.mapBand=label(mapLevel,"GameFontHighlightSmall","",palette.gold);w.mapBand:SetPoint("CENTER")
    w.mapBand:SetJustifyH("CENTER")
    w.art.fallback=w.art:CreateTexture(nil,"ARTWORK");w.art.fallback:SetSize(82,82);w.art.fallback:SetPoint("CENTER")
    local tint=fill(w.art,"OVERLAY",{.12,.14,.15,.1});tint:SetAllPoints()
    w.mapHeading=label(w.art,"GameFontHighlightSmall","QUEST MAP",palette.gold)
    w.mapHeading:SetPoint("BOTTOMLEFT",5,5)
    w.art.serviceStatus=label(w.art,"GameFontHighlightSmall","",palette.teal)
    w.art.serviceStatus:SetPoint("BOTTOMLEFT",7,23);w.art.serviceStatus:SetWordWrap(false)
    w.heroTop=label(hero,"GameFontHighlightSmall","",palette.teal);w.heroTop:SetPoint("TOPLEFT",16,-11)
    w.heroName=label(hero,"GameFontNormalHuge","",palette.gold);w.heroName:SetPoint("TOPLEFT",15,-27);w.heroName:SetWidth(594);w.heroName:SetWordWrap(false)
    w.heroBand=label(hero,"GameFontHighlightSmall","",palette.gold);w.heroBand:SetPoint("TOPLEFT",16,-57)
    w.heroFact=label(hero,"GameFontHighlight","",palette.ink);w.heroFact:SetPoint("TOPLEFT",16,-76)
    w.heroXP=label(hero,"GameFontHighlight","",palette.gold);w.heroXP:SetWordWrap(false)
    w.heroAction=label(hero,"GameFontHighlightSmall","",palette.teal);w.heroAction:SetPoint("TOPLEFT",16,-90);w.heroAction:SetWordWrap(false)
    w.heroNote=label(hero,"GameFontHighlightSmall","",palette.dim);w.heroNote:SetPoint("TOPLEFT",16,-101);w.heroNote:SetWordWrap(false)
    w.badges={}
    for i,meta in ipairs(badges) do
        local kind=meta[1]
        local tile=button(hero,"",74,24,16+(i-1)*79,-113,function()
            w.selection=w.browseQuest and w.browseQuest.place or w.renderedPlaceID or w.selection
            w.questKind=w.questKind~=kind and kind or nil
            w.questOffset=1
            render()
        end)
        tile:EnableMouse(true)
        local icon=tile:CreateTexture(nil,"ARTWORK");icon:SetSize(17,17);icon:SetPoint("LEFT",6,0);setIcon(icon,meta[3])
        tile.label=label(tile,"GameFontHighlight","",meta[4]);tile.label:SetPoint("LEFT",27,0)
        tile.label:SetWordWrap(false)
        tile.key,tile.typeLabel,tile.baseInk=meta[1],meta[2],meta[4]
        w.badges[i]=tile
    end
    w.mapButton=button(w.art,"View map",72,21,0,0,function(self)
        local proof=self.recipientProof
        if proof then
            if w.browseQuest~=proof or not w:IsShown() or not self:IsShown() or not w:RefreshJourneyEvidence() then return end
            local current=rankedRecipientDetail(w.result,proof)
            if current then AT.ViewLevelGuideJourneyStep(current,"turn_in",proof.recipientChart,true) end
            render()
            return
        end
        local prep=self.entryPrep
        if prep then
            if not (w:IsShown() and self:IsShown() and w.mode=="dungeons" and not w.selectedQuest
                and w.renderedPlaceID=="dungeon:city of dalaran" and prep.stage=="ask" and prep.owner==AT.char
                and validName(prep.guid) and prep.guid==safe(UnitGUID,"player")) then return end
            if not (w:RefreshJourneyEvidence() and prep.owner==AT.char and prep.guid==safe(UnitGUID,"player")) then return end
            for _,p in ipairs(w.result.places or {}) do
                if p.id==w.renderedPlaceID then
                    local fresh=AT.GetLevelGuideDungeonPrep(w.result,p)
                    if fresh and fresh.stage==prep.stage and fresh.faction==prep.faction and fresh.id==prep.id
                        and fresh.map==prep.map and fresh.actor==prep.actor then openMap(fresh.map) end
                    break
                end
            end
            render();return
        end
        local shown=self.dungeonPickupProof
        if shown then
            if not (self:IsShown() and w.selectedQuest==shown.id) then return end
            local evidence,fresh=AT.RefreshDungeonBrowsePickup(w,shown)
            if evidence then
                if evidence.kind=="lead" then openMap(evidence.map)
                else AT.ViewLevelGuideJourneyStep(fresh,"pick_up",evidence.map) end
            end
            render();return
        end
        local pickup=self.pickup
        if pickup then
            local chart,placeID=self.map,w.renderedPlaceID
            if not (w:IsShown() and self:IsShown() and w:RefreshJourneyEvidence()) then return end
            AT.ViewFreshLevelGuideBrowsePickup(w.result,placeID,pickup,chart)
            render()
            return
        end
        local q=self.quest
        if q then
            local expected=q.status=="In log" and mixedDungeonQuests[q.id] and self.map or nil
            local split=q.status=="In log" and q.journeySplitDungeonProgress
            if type(split)=="table" and split[q.journeySplitDungeonID]==true then
                -- A pending quest leg is not a historical atlas click.
                -- Let the active next-dungeon control repaint first.
                if AT.IsLevelGuideSplitDungeonStepCurrent(q)~=true then
                    w:RefreshJourneyEvidence();render();return
                end
                expected=self.map
            end
            local scoped,chart=verifiedDungeonLeg(q)
            if scoped then
                if not chart or chart~=self.map then return end
                expected=chart
            end
            if q.status=="In log" and q.journeyWingMap~=nil then
                if not positive(q.journeyWingMap) or q.journeyWingMap~=self.map then return end
                expected=q.journeyWingMap
            end
            AT.ViewLevelGuideJourneyStep(q,q.status=="Turn in" and "turn_in" or "objectives",expected)
        else openMap(self.map) end
    end)
    w.mapButton:ClearAllPoints();w.mapButton:SetPoint("BOTTOMRIGHT",-10,9)
    w.mapButton:SetFrameLevel(w.art:GetFrameLevel()+2)
    w.nextDungeonMap=button(w.art,"Next dungeon map",115,21,0,0,function(self)
        local proof=self.proof
        if not (proof and self:IsShown() and w:IsShown() and w.mode=="dungeons"
            and not (w.batchView and w.batchView:IsShown()) and proof.owner==AT.char
            and proof.guid==safe(UnitGUID,"player") and w.renderedPlaceID==proof.place and w.selectedQuest==proof.id) then return end
        if not w:RefreshJourneyEvidence() then return end
        local fresh,chart
        for _,p in ipairs(w.result.places or {}) do
            if p.id==proof.place and p.kind=="dungeon" then
                for _,q in ipairs(p.quests or {}) do
                    if q.id==proof.id then fresh,chart=nextDungeonStep(q,w.result);break end
                end
                break
            end
        end
        if fresh and chart==proof.map then AT.ViewLevelGuideJourneyStep(fresh,"objectives",chart,true) end
        render()
    end)
    w.nextDungeonMap:ClearAllPoints();w.nextDungeonMap:SetPoint("RIGHT",w.mapButton,"LEFT",-7,0)
    w.nextDungeonMap:SetFrameLevel(w.art:GetFrameLevel()+2);w.nextDungeonMap:Hide()
    local preview=w.art
    preview:EnableMouse(true)
    guideWheel(preview,function(self,delta) zoomGuideMap(self,delta) end)
    preview.zoomIn=button(preview,"+",20,20,0,0,function() zoomGuideMap(preview,1) end)
    preview.zoomOut=button(preview,"-",20,20,0,0,function() zoomGuideMap(preview,-1) end)
    for i,control in ipairs({preview.zoomOut,preview.zoomIn}) do
        control:ClearAllPoints();control:SetPoint("TOPRIGHT",-5-(2-i)*23,-5)
        control:SetFrameLevel(preview:GetFrameLevel()+4)
    end
    local optionsPanel=CreateFrame("Frame",nil,preview)
    w.npcMenu=optionsPanel
    optionsPanel:SetSize(155,12+#npcIcons*19);optionsPanel:SetPoint("TOPLEFT",5,-28)
    optionsPanel:SetFrameLevel(preview:GetFrameLevel()+12);optionsPanel:EnableMouse(true)
    local panelBg=fill(optionsPanel,nil,{.095,.095,.078,.99});panelBg:SetAllPoints()
    optionsPanel:Hide()
    w.npcButton=button(preview,"NPC Icons",76,20,5,-5,function()
        optionsPanel:SetShown(not optionsPanel:IsShown())
        if w.partyMenu then w.partyMenu:Hide() end
        if w.scaleMenu then w.scaleMenu:Hide() end
    end)
    w.npcButton:SetFrameLevel(preview:GetFrameLevel()+5)
    guideWheel(w.npcButton,function(_,d) zoomGuideMap(preview,d) end)
    guideWheel(optionsPanel,function() end)
    w.npcChecks,w.npcCheckLabels={},{}
    for i,option in ipairs(npcIcons) do
        local key=i
        local check=CreateFrame("CheckButton",nil,optionsPanel,"UICheckButtonTemplate")
        w.npcChecks[i]=check
        check:SetSize(18,18);check:SetPoint("TOPLEFT",7,-5-(i-1)*19)
        if check.SetHitRectInsets then check:SetHitRectInsets(0,-122,0,0) end
        check:SetChecked(w.npcOptions[i]==true)
        local title=label(check,"GameFontHighlightSmall",option[1],palette.ink);title:SetPoint("LEFT",check,"RIGHT",4,0)
        w.npcCheckLabels[i]=title
        guideWheel(check,function() end)
        check:SetScript("OnClick",function(self)
            w.npcOptions[key]=self:GetChecked() and true or nil
            preview.serviceMap=nil;render()
        end)
    end
    local pin=CreateFrame("Frame",nil,preview)
    preview.pin=pin
    pin:SetSize(18,20);pin:SetFrameLevel(preview:GetFrameLevel()+9);pin:EnableMouse(true)
    local mark=pin:CreateTexture(nil,"ARTWORK")
    mark:SetSize(12,15);mark:SetPoint("CENTER")
    mark:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
    local ring=CreateFrame("Frame",nil,pin);ring:SetAllPoints(pin);ring:EnableMouse(false)
    ring:SetFrameLevel(pin:GetFrameLevel())
    pin.marker,pin.ring=mark,ring
    for i=1,36 do
        local t=ring:CreateTexture(nil,"OVERLAY");local angle=i*math.pi/18
        t:SetColorTexture(1,.78,.22,1);t:SetSize(2.6,2.6)
        t:SetPoint("CENTER",ring,"CENTER",13*math.cos(angle),13*math.sin(angle))
    end
    pin:SetScript("OnUpdate",function(self,elapsed)
        self.pulse=((self.pulse or 0)+elapsed)%2.2
        local light=.5+.5*math.cos(self.pulse*math.pi/1.1)
        self.marker:SetAlpha(.30+.70*light);self.ring:SetAlpha(.68+.32*light)
    end)
    pin:Hide()
    guideWheel(pin,function(_,delta) zoomGuideMap(preview,delta) end)
    guideWheel(w.mapButton,function(_,delta) zoomGuideMap(preview,delta) end)
    for _,control in ipairs({preview.zoomOut,preview.zoomIn}) do
        guideWheel(control,function(_,delta) zoomGuideMap(preview,delta) end)
    end
    pin:SetScript("OnEnter",function(self)
        local g=preview.destination
        if not g or not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_LEFT")
        GameTooltip:SetText(g.pickup and "Item pickup area" or g.name or "Quest start")
        GameTooltip:AddLine(startDescription(g),.88,.88,.88,true)
        GameTooltip:Show()
    end)
    pin:SetScript("OnLeave",function(self)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    preview:SetScript("OnMouseDown",function(self,mouse)
        if mouse~="LeftButton" or not self.mapGeometry or (self.zoom or 1)<=1 then return end
        local x,y=safe(GetCursorPosition)
        if x and y then self.panning={x=x,y=y} end
    end)
    preview:SetScript("OnMouseUp",function(self) self.panning=nil end)
    preview:SetScript("OnHide",function(self) self.panning=nil end)
    preview:SetScript("OnUpdate",function(self)
        local drag,g=self.panning,self.mapGeometry
        if not drag or not g then return end
        if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then self.panning=nil;return end
        local x,y=safe(GetCursorPosition)
        if not x or not y or (x==drag.x and y==drag.y) then return end
        local scale=safe(self.GetEffectiveScale,self) or 1
        self.centerX=max(0,min(1,(preview:GetWidth()/2-g.x-(x-drag.x)/scale)/g.w))
        self.centerY=max(0,min(1,(preview:GetHeight()/2-g.y+(y-drag.y)/scale)/g.h))
        drag.x,drag.y=x,y
        drawGuideMap(self)
    end)
    local details=CreateFrame("Frame",nil,browse)
    w.objectives=details
    details.rows={}
    local detailsBG=fill(details,nil,{.085,.077,.065,1});detailsBG:SetAllPoints()
    details.rule=rect(details,"ARTWORK",{.58,.42,.25,1},0,0,310,1)
    details.title=label(details,"GameFontNormal","",palette.gold)
    details.title:SetPoint("TOPLEFT",9,-8);details.title:SetWordWrap(false)
    details.start=label(details,"GameFontHighlightSmall","",palette.teal)
    details.start:SetPoint("TOPLEFT",9,-25);details.start:SetWordWrap(true)
    details.empty=label(details,"GameFontHighlightSmall","Select a quest to see its starting point and objectives.",palette.dim)
    details.empty:SetPoint("TOPLEFT",9,-28);details.empty:SetWordWrap(true)
    local scroll=CreateFrame("ScrollFrame",nil,details)
    details.scroll=scroll
    scroll:SetPoint("TOPLEFT",9,-29);scroll:SetPoint("BOTTOMRIGHT",-9,6)
     local content=CreateFrame("Frame",nil,scroll)
    w.objectivesContent=content
    content:SetSize(310,2)
    scroll:SetScrollChild(content)
    guideWheel(scroll,function(self,delta)
        local limit=max(0,content:GetHeight()-self:GetHeight())
        self:SetVerticalScroll(max(0,min(limit,self:GetVerticalScroll()-delta*24)))
    end)
    details.text=label(content,"GameFontHighlightSmall","",palette.ink)
    details.text:SetPoint("TOPLEFT",0,-1);details.text:SetWordWrap(true)
    details:Hide()
    w.areaTitle=label(browse,"GameFontNormal","Location",palette.gold)
    w.questTitle=label(browse,"GameFontNormal","Quests",palette.gold)
    w.areaRule=rect(browse,"BORDER",{.33,.27,.19,1},17,-335,286,1)
    w.questRule=rect(browse,"BORDER",{.33,.27,.19,1},316,-335,537,1)
    w.areaPanel=fill(browse,"BORDER",{.075,.085,.09,1})
    w.questPanel=fill(browse,"BACKGROUND",{.058,.068,.069,1})
    w.areaSurface=CreateFrame("Frame",nil,browse)
    w.questSurface=CreateFrame("Frame",nil,browse)
    guideWheel(w.areaSurface,listWheel("area"));guideWheel(w.questSurface,listWheel("quest"))
    guideWheel(w,listWheel("quest"))
    guideWheel(canvas,listWheel("quest"))
    guideWheel(menu,function() end)
    guideWheel(w.partyChoice,function() end)
    for _,child in ipairs({mast,hero,details,check,close,maximize}) do guideWheel(child,listWheel("quest")) end
    w.areas={}
    for i=1,60 do
        local row=button(browse,"",286,32,17,-342-(i-1)*34,function(self)
            if not self.place then return end
            menu:Hide();chooseBrowseArea(self.place.id)
            w.selection=self.place.id;w.questOffset=1;w.selectedQuest,w.browseQuest=nil,nil;render()
        end)
        row.index=label(row,"GameFontHighlightSmall","",palette.gold);row.index:SetPoint("LEFT",8,0)
        row.name=label(row,"GameFontHighlight","");row.name:SetPoint("TOPLEFT",30,-4);row.name:SetWidth(247);row.name:SetWordWrap(false)
        row.detail=label(row,"GameFontHighlightSmall","",palette.dim);row.detail:SetPoint("TOPLEFT",30,-18)
        row.total=label(row,"GameFontHighlightSmall","",palette.teal);row.total:SetPoint("TOPRIGHT",-8,-3);row.total:SetJustifyH("RIGHT")
        row.chain=label(row,"GameFontHighlightSmall","",palette.dim);row.chain:SetPoint("TOPRIGHT",-8,-16);row.chain:SetJustifyH("RIGHT")
        row:SetScript("OnEnter",function(self)
            local v=self.summary
            if not self.place or not v or not GameTooltip then return end
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText(self.place.name)
            GameTooltip:AddLine(("%d confirmed starts"):format(v.starts),.8,.9,.9)
            GameTooltip:AddLine(("%d confirmed chain quests"):format(v.chain),.8,.9,.9)
            if v.unclassified>0 then GameTooltip:AddLine(("%d held quests without a documented chain"):format(v.unclassified),.8,.9,.9) end
            if v.locked>0 then GameTooltip:AddLine(("%d locked follow-ups, not counted"):format(v.locked),.74,.72,.67) end
            if v.leads>0 then GameTooltip:AddLine(("%d unverified leads, not counted"):format(v.leads),.74,.72,.67) end
            if v.confirmed==0 then
                GameTooltip:AddLine("No quests confirmed with the current filters. Counts update as WoW reports offers.",.74,.72,.67,true)
            end
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave",function(self)
            if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        row.bar=rect(row,"ARTWORK",{.63,.49,.30,.5},30,-31,1,2)
        guideWheel(row,listWheel("area"))
        w.areas[i]=row
    end
    w.quests={}
    for i=1,24 do
        local row=CreateFrame("Button",nil,browse)
        row:EnableMouse(true);row:RegisterForClicks("LeftButtonUp")
        row:SetScript("OnClick",function(self)
            if not self.record then return end
            menu:Hide()
            if w.mode=="dungeons" and w:HasDungeonBrowseLogChanged(w.renderedPlaceID or w.selection) then
                local id,placeID=self.record.id,w.renderedPlaceID or w.selection
                if w:RefreshJourneyEvidence() then
                    for _,p in ipairs(w.result.places or {}) do
                        if p.kind=="dungeon" and p.id==placeID then
                            for _,q in ipairs(AT.GetDungeonGuideQuestList(p,false)) do
                                if q.id==id then selectGuideQuest(w,q);render();return end
                            end
                            break
                        end
                    end
                end
                render();return
            end
            selectGuideQuest(w,self.record);render()
        end)
        row:SetScript("OnEnter",function(self)
            local q=self.record
            if not q or not GameTooltip then return end
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT");GameTooltip:SetText(q.name)
            local start=startDescription(q.giver)
            if start~="" then GameTooltip:AddLine(start,.88,.88,.88,true) end
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave",function(self)
            if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        row:SetSize(537,28);row:SetPoint("TOPLEFT",316,-342-(i-1)*30)
        row.back=fill(row,nil,{.078,.091,.10,1});row.back:SetAllPoints()
        row.icon=row:CreateTexture(nil,"ARTWORK");row.icon:SetPoint("LEFT",5,0);row.icon:SetSize(17,17)
        row.name=label(row,"GameFontHighlight","");row.name:SetPoint("TOPLEFT",29,-3);row.name:SetWidth(400);row.name:SetWordWrap(false)
        row.detail=label(row,"GameFontHighlightSmall","",palette.dim);row.detail:SetPoint("TOPLEFT",29,-16)
        row.status=label(row,"GameFontHighlightSmall","",palette.teal);row.status:SetPoint("TOPRIGHT",-90,-4);row.status:SetJustifyH("RIGHT")
        row.waypoint=button(row,"Track",53,20,0,0,function()trackBrowseQuest(w,row) end)
        local trackIcon=row.waypoint:CreateTexture(nil,"ARTWORK")
        trackIcon:SetSize(12,12);trackIcon:SetPoint("LEFT",4,0)
        if not safe(function()
            if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("Waypoint-MapPin-Untracked") then
                trackIcon:SetAtlas("Waypoint-MapPin-Untracked");return true
            end
        end) then trackIcon:SetTexture("Interface\\Minimap\\POIIcons");trackIcon:SetTexCoord(.5,.5625,0,.0625) end
        row.waypoint.caption:ClearAllPoints();row.waypoint.caption:SetPoint("CENTER",6,0)
        row.waypoint:ClearAllPoints();row.waypoint:SetPoint("RIGHT",-4,0)
        row.waypoint:SetFrameLevel(row:GetFrameLevel()+2)
        row.waypoint:SetScript("OnEnter",function(self)
            local q=row.record;local g=q and q.giver
            if not GameTooltip then return end
            if q and q.held then
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                GameTooltip:SetText(q.status=="Turn in" and "Track turn-in" or "Track quest objective")
                local state=heldTrackState(q)
                local detail=state=="active" and "This quest is already being tracked."
                    or state=="waypoint" and "Your active waypoint has priority. This button will not clear it."
                    or state=="other" and "Another quest is being tracked. This button will not replace it."
                    or state=="combat" and "Tracking cannot be changed during combat."
                    or state=="available" and "Track this quest without setting a map pin."
                    or "Quest tracking is unavailable."
                GameTooltip:AddLine(detail,.85,.85,.85,true)
                GameTooltip:Show()
                return
            end
            if w.mode=="dungeons" then g=row.dungeonPickupProof end
            if not g then return end
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:SetText(g.pickup and "Track pickup area" or "Track quest start")
            GameTooltip:AddLine(startDescription(g.kind=="point" and {name=g.actor,map=g.map,x=g.x,y=g.y} or g),.88,.88,.88,true)
            local selected=trackedGiver and trackedGiver.id==q.id
            local block=not selected and not g.pickup and giverWaypointBlock()
            local detail=selected and "Stop tracking this start." or g.pickup and "Highlights the pickup area."
                or block=="waypoint" and "Your existing waypoint stays active. Clear it first to track this start."
                or block=="unavailable" and "The game cannot verify your current waypoint."
                or "Sets a waypoint to the quest start."
            GameTooltip:AddLine(detail,.85,.85,.85,true)
            GameTooltip:Show()
        end)
        row.waypoint:SetScript("OnLeave",function(self)
            if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        guideWheel(row,listWheel("quest"));guideWheel(row.waypoint,listWheel("quest"))
        w.quests[i]=row
    end
    w.questEmpty=label(browse,"GameFontHighlight","No unfinished quests found here for this view.",palette.dim);w.questEmpty:SetPoint("TOPLEFT",326,-356)
    for _,child in ipairs({w.search,w.low,w.high,mine,clear}) do guideWheel(child,listWheel("quest")) end
    for _,child in ipairs(w.sectionNav.sections) do guideWheel(child,function() end) end
    for _,child in ipairs(w.badges) do guideWheel(child,listWheel("quest")) end
    for _,child in ipairs(w.group) do guideWheel(child,function() end) end
    local legend=label(browse,"GameFontHighlightSmall","Pick up = shown by the game. In range = fits your level and known unlocks.",palette.dim)
    legend:SetPoint("BOTTOMLEFT",20,14)
    local grip=CreateFrame("Button",nil,w)
    w.grip=grip
    grip:SetSize(19,19);grip:SetPoint("BOTTOMRIGHT",-4,4)
    local t=grip:CreateTexture(nil,"ARTWORK");t:SetAllPoints()
    t:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetScript("OnMouseDown",function(_,key)
        if key~="LeftButton" or w.maximized then return end
        w.resizing=true;w:StartSizing("BOTTOMRIGHT")
    end)
    local function finishResize()
        if not w.resizing then return end
        w.resizing=false;w:StopMovingOrSizing()
        pref.levelGuideWidth,pref.levelGuideHeight=floor(w:GetWidth()+.5),floor(w:GetHeight()+.5)
    end
    grip:SetScript("OnMouseUp",finishResize)
    local function anchor(o,x,y)
        o:ClearAllPoints();o:SetPoint("TOPLEFT",browse,"TOPLEFT",x,y)
    end
    local function layout()
        local width,height=w:GetWidth(),w:GetHeight()
        if not positive(width) or not positive(height) then return end
        local top=w.mode=="forYou" and 86 or 120
        local pct=w.scalePercent
        local rowCap=min(20,max(6,10+floor((100-pct)/3)))
        if pct>100 then rowCap=max(6,10-floor((pct-100)/15)) end
        -- Tie automatic scale to the actual vertical row budget. At 100%
        -- a full list shows ten entries; at 70% it can show twenty.
        local rowStride=32
        -- Reserve the selected-quest panel in the right column, so selecting a
        -- row does not swap the page or resize the center map.
        local heroH,bodyGap,bodyBottom,heading,listPadding,splitGap=121,6,8,34,3,8
        local bodyTop=top+heroH+bodyGap
        local function heightForRows(n)
            return bodyTop+bodyBottom+splitGap+ceil((heading+listPadding+n*rowStride)/.70)
        end
        local defaultZoom=min(width/900,height/heightForRows(10))
        local requested=defaultZoom*pct/100
        -- Row caps describe the display, not a second throttle on the slider.
        -- Shrink the row count before clamping the interface at its minimum usable size.
        local zoom=pct<=100 and min(width/900,height/heightForRows(rowCap),requested)
            or min(width/900,height/heightForRows(4),requested)
        w.scaleLabel:SetText(("%d%%"):format(pct))
        w.scaleHint:SetText(requested>zoom+.001 and "Adjusted to fit this window" or "")
        local ww,hh=width/zoom,height/zoom
        canvas:SetScale(zoom);canvas:SetSize(ww,hh)
        grip:SetSize(19*zoom,19*zoom);w.contentZoom=zoom
        local rail=w.sectionNav:Layout(ww,hh)
        page:ClearAllPoints();page:SetPoint("TOPLEFT",canvas,"TOPLEFT",rail,0)
        page:SetSize(ww-rail,hh)
        local gutter,edge=8,17
        local usable=ww-rail-edge*2-gutter*2
        -- Match the traced section boundaries: Location 20%, Map 52%, right rail 28%.
        local areaW=floor(usable*.20+.5)
        local questW=floor(usable*.28+.5)
        local mapWidth=usable-areaW-questW
        local areaX,mapX,questX=edge,edge+areaW+gutter,edge+areaW+gutter+mapWidth+gutter
        local summaryWidth=ww-rail-2*edge
        w.hero:SetSize(summaryWidth,heroH);anchor(w.hero,edge,-top)
        w.heroEdge:SetHeight(heroH)
        w.heroTop:Hide();w.heroNote:Hide()
        local function heroLabel(f,x,y) f:ClearAllPoints();f:SetPoint("TOPLEFT",w.hero,"TOPLEFT",x,y) end
        heroLabel(w.heroName,11,-5)
        heroLabel(w.heroBand,12,-26)
        heroLabel(w.heroFact,12,-39)
        heroLabel(w.heroXP,12,-53)
        heroLabel(w.heroAction,12,-68)
        local gap=6
        local badgeW=max(68,min(116,floor((summaryWidth-24-3*gap)/4)))
        for i,b in ipairs(w.badges) do
            b:ClearAllPoints();b:SetPoint("TOPLEFT",w.hero,"TOPLEFT",12+(i-1)*(badgeW+gap),-87)
            b:SetSize(badgeW,28)
            b.label:SetWidth(badgeW-29)
        end
        w.mastRule:SetWidth(ww-32);w.filterRule:SetWidth(ww-rail-34)
        local bodyHeight=floor(hh-bodyTop-bodyBottom)
        local questHeight=floor((bodyHeight-splitGap)*.70+.5)
        w.detailsHeight=bodyHeight-questHeight-splitGap
        w.mapHeight=bodyHeight
        local detailsY=-bodyTop-questHeight-splitGap
        anchor(w.areaPanel,areaX,-bodyTop);w.areaPanel:SetSize(areaW,bodyHeight)
        anchor(w.questPanel,questX,-bodyTop);w.questPanel:SetSize(questW,questHeight)
        anchor(w.art,mapX,-bodyTop);w.art:SetSize(mapWidth,w.mapHeight)
        anchor(w.objectives,questX,detailsY)
        w.objectives:SetSize(questW,w.detailsHeight)
        w.objectives.rule:SetWidth(questW)
        w.objectives.title:SetWidth(questW-18)
        w.objectives.start:SetWidth(questW-18)
        w.objectives.empty:SetWidth(questW-18)
        w.objectivesContent:SetWidth(questW-18)
        w.objectives.text:SetWidth(questW-18)
        local first=bodyTop+heading
        local stride=rowStride
        local available=floor((questHeight-heading-listPadding+.01)/stride)
        w.areaLimit=min(#w.areas,max(1,floor((bodyHeight-heading-listPadding)/stride)))
        w.questLimit=min(#w.quests,rowCap,max(1,available))
        w.areaWidth,w.questWidth=areaW,questW
        anchor(w.areaTitle,areaX+4,-first+21)
        anchor(w.questTitle,questX+4,-first+21)
        anchor(w.areaRule,areaX,-first+3);w.areaRule:SetWidth(areaW)
        anchor(w.questRule,questX,-first+3);w.questRule:SetWidth(questW)
        anchor(w.areaSurface,areaX,-bodyTop);w.areaSurface:SetSize(areaW,bodyHeight)
        anchor(w.questSurface,questX,-bodyTop);w.questSurface:SetSize(questW,questHeight)
        for i,row in ipairs(w.areas) do
            anchor(row,areaX,-first-(i-1)*stride)
            row:SetSize(areaW,stride-2)
            row.bar:ClearAllPoints();row.bar:SetPoint("TOPLEFT",4,-stride+3)
        end
        for i,row in ipairs(w.quests) do
            anchor(row,questX,-first-(i-1)*stride)
            row:SetSize(questW,stride-2);row.detail:SetWordWrap(false)
            row.name:ClearAllPoints();row.name:SetPoint("TOPLEFT",27,-3)
            row.detail:ClearAllPoints();row.detail:SetPoint("TOPLEFT",27,-17)
        end
        anchor(w.questEmpty,questX+5,-first-9)
        legend:Hide()
    end
    w.layout=layout
    local function refreshLayout()
        layout();render()
    end
    w:SetScript("OnSizeChanged",refreshLayout)
    w.toggleMaximize=function()
        finishResize()
        if not w.maximized then
            local point,relative,relativePoint,x,y
            if w.GetPoint then point,relative,relativePoint,x,y=w:GetPoint(1) end
            w.restoreWindow={width=w:GetWidth(),height=w:GetHeight(),p=point,r=relative,rp=relativePoint,x=x,y=y}
            w.maximized=true
            w:ClearAllPoints();w:SetPoint("CENTER",UIParent,"CENTER")
        else
            local previous=w.restoreWindow
            w.maximized,w.restoreWindow=false,nil
            w:ClearAllPoints()
            w:SetPoint(previous.p or "CENTER",previous.r or UIParent,previous.rp or "CENTER",previous.x or 0,previous.y or 0)
        end
        fitViewport()
        grip:SetShown(not w.maximized)
        updateMaximizeArt()
        refreshLayout()
    end
    w:SetScript("OnHide",function()
        w.levelingProbe=nil
        w.dalaranBrowseAccess=nil
        local who=safe(UnitGUID,"player")
        local section=w.sectionNav.current
        -- Remember only the visible section within this character/session.
        -- A transient zone detail and a quest preview never become a default.
        w.closedSection=(section=="rank" or section=="dungeons") and validName(who)
            and {name=section,character=who,owner=AT.char} or nil
        if w.batchView then
            safe(w.batchView.RememberClosedBagOffer,w.batchView)
            local follow=w.batchView.areaPicker and w.batchView.areaPicker.expeditionFollow
            if follow then follow:ParkForWindowClose() end
        end
        finishResize();menu:Hide();scaleMenu:Hide();optionsPanel:Hide();w:SetFrameStrata("FULLSCREEN_DIALOG");w.search:ClearFocus();w.low:ClearFocus();w.high:ClearFocus()
    end)
    w:SetScript("OnEvent",function(_,event,qid,second)
        if event=="FACTION_STANDING_CHANGED" then
            if positive(qid) and (qid==92 or qid==93) then queueRefresh() end
            return
        end
        if event=="UNIT_LEVEL" and (qid~="player" or not w:HasGuideLevelChanged()) then return end
        if event=="PLAYER_TARGET_CHANGED" or event=="PLAYER_REGEN_ENABLED" then
            if w:IsShown() and w.mode=="dungeons" and w.selectedQuest==4123 and w.dungeonPlan and w.dungeonPlan.blackVault
                and not (w.batchView and w.batchView:IsShown()) then
                local witness=safe(AT.GetBlackVaultTargetWitness)
                if witness and witness~=w.dungeonPlan.blackVault.witness then queueRefresh(false,true) end
            end
            return
        end
        if event=="UNIT_AURA" then
            if qid=="player" and w:IsShown() and w.result then
                local active=AT.LevelGuideHasScarletIllusion()
                if active~=nil and w.scarletIllusionActive~=active then
                    w.scarletIllusionActive=active
                    render() -- update text only; never recensus offers for an aura
                end
            end
            return
        end
        if event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED" then
            if fitViewport(true) and w:IsShown() then refreshLayout() end
            return
        end
        if event=="SKILL_LINES_CHANGED" or event=="SPELLS_CHANGED" then
            if AT.db and AT.db.enabled~=false and w:IsShown()
                and (AT.LevelGuideLeatherChanged(w.result,event=="SPELLS_CHANGED")
                    or event=="SKILL_LINES_CHANGED" and AT.LevelGuideCampingSkillChanged(w.result)) then queueRefresh() end
            return
        end
        if event=="PLAYER_XP_UPDATE" then
            if qid=="player" and w:IsShown() and w.result then
                local journey=w.batchView
                if journey and journey:IsShown() and journey.UpdateAreaProgress then
                    journey:UpdateAreaProgress()
                    if journey.UpdateLiveLevelAdvice then journey:UpdateLiveLevelAdvice() end
                else renderAreaReward(w,w.result.level) end
            end
            return
        end
        if event=="PLAYER_MONEY" then
            if w:IsShown() and w.result and w.mode=="dungeons" and w.selectedQuest==2951
                and w.dungeonPlan and w.dungeonPlan.gnomereganGate and not (w.batchView and w.batchView:IsShown())
                and safe(AT.CheckGnomereganGateMoneyChange,w.result)==true then
                queueRefresh(false,true) -- optional machine's affordability only
            end
            return
        end
        if event=="BAG_UPDATE_DELAYED" then
            safe(AT.InvalidateLevelGuideBagStarts)
            local result=w.result
            if w:IsShown() and result then
                if w.mode=="dungeons" and w.renderedPlaceID=="dungeon:blackrock spire"
                    and w.dungeonPlan and w.dungeonPlan.upperWing and not (w.batchView and w.batchView:IsShown())
                    and safe(AT.CheckBlackrockSpireSealChange,result)==true then
                    queueRefresh(false,true) -- two exact key-state items, no recensus
                end
                if w.mode=="dungeons" and w.renderedPlaceID=="dungeon:blackrock depths"
                    and w.dungeonPlan and w.dungeonPlan.shadowforge and not (w.batchView and w.batchView:IsShown())
                    and safe(AT.CheckShadowforgeKeyBagChange,result)==true then
                    queueRefresh(false,true) -- two exact carried items, no recensus
                end
                local dire=w.dungeonPlan and w.dungeonPlan.direMaulChoice
                if w.mode=="dungeons" and w.renderedPlaceID=="dungeon:dire maul" and dire and dire.questWing=="north"
                    and not (w.batchView and w.batchView:IsShown()) and safe(AT.CheckDireMaulNorthBagChange,result)==true then
                    queueRefresh(false,true) -- selected North quest's carried materials only, no recensus
                end
                local charger=w.dungeonPlan and w.dungeonPlan.paladinCharger
                if w.mode=="dungeons" and charger and w.selectedQuest==charger.questID
                    and not (w.batchView and w.batchView:IsShown())
                    and safe(AT.CheckPaladinChargerBagChange,result,charger.questID)==true then
                    queueRefresh(false,true) -- visible mount quest, exact carried items only
                end
                if w.mode=="dungeons" and w.selectedQuest==80411 and w.dungeonPlan and w.dungeonPlan.kazdorSolo
                    and not (w.batchView and w.batchView:IsShown()) and safe(AT.CheckKazdorSoloBagChange,result)==true then
                    queueRefresh(false,true) -- redraw only; one exact carried item
                end
                if w.mode=="dungeons" and w.selectedQuest==4123 and w.dungeonPlan and w.dungeonPlan.blackVault
                    and not (w.batchView and w.batchView:IsShown()) and safe(AT.CheckBlackVaultBagChange,result)==true then
                    queueRefresh(false,true) -- selected Lower Vault quest, not the census
                end
                local altar=w.dungeonPlan and w.dungeonPlan.sunkenAltar
                if w.mode=="dungeons" and altar and w.selectedQuest==altar.questID
                    and not (w.batchView and w.batchView:IsShown())
                    and safe(AT.CheckSunkenAltarBagChange,result,altar.questID)==true then
                    queueRefresh(false,true) -- exact selected temple quest items, no recensus
                end
                local maraudon=w.dungeonPlan and w.dungeonPlan.maraudonQuest
                if w.mode=="dungeons" and maraudon and maraudon.bagItem and w.selectedQuest==maraudon.questID
                    and not (w.batchView and w.batchView:IsShown())
                    and safe(AT.CheckMaraudonQuestBagChange,result,maraudon.questID)==true then
                    queueRefresh(false,true) -- selected exact tool only, no census
                end
                local lower=w.dungeonPlan and w.dungeonPlan.lowerSpireQuest
                if w.mode=="dungeons" and lower and w.selectedQuest==lower.questID
                    and not (w.batchView and w.batchView:IsShown()) and safe(AT.CheckLowerSpireQuestBagChange,result,lower.questID,lower.state)==true then
                    queueRefresh(false,true) -- selected exact document or belongings only, no census
                end
                local blackmaw=w.dungeonPlan and w.dungeonPlan.blackmawQuest
                if w.mode=="dungeons" and blackmaw and w.selectedQuest==blackmaw.questID
                    and not (w.batchView and w.batchView:IsShown()) and safe(AT.CheckBlackmawQuestBagChange,result,blackmaw.questID,blackmaw.state)==true then
                    queueRefresh(false,true) -- exact selected quest items, no census
                end
                local kroldok=w.dungeonPlan and w.dungeonPlan.kroldokQuest
                if w.mode=="dungeons" and kroldok and w.selectedQuest==kroldok.questID
                    and not (w.batchView and w.batchView:IsShown()) and safe(AT.CheckKroldokQuestBagChange,result,kroldok.questID,kroldok.state)==true then
                    queueRefresh(false,true) -- selected quest's exact materials or item only
                end
                local bfd=w.dungeonPlan and w.dungeonPlan.blackfathomQuest
                if w.mode=="dungeons" and bfd and w.selectedQuest==bfd.questID
                    and not (w.batchView and w.batchView:IsShown()) and safe(AT.CheckBlackfathomQuestBagChange,result,bfd.questID,bfd.state)==true then
                    queueRefresh(false,true) -- exact selected item only; no quest census
                end
                local hall=w.dungeonPlan and w.dungeonPlan.hallOfThanes
                if w.mode=="dungeons" and hall and w.selectedQuest==hall.questID
                    and not (w.batchView and w.batchView:IsShown()) and safe(AT.CheckHallOfThanesBagChange,result,hall.questID,hall.state)==true then
                    queueRefresh(false,true) -- exact head or cultural heirloom only; no recensus
                end
                local strath=w.dungeonPlan and w.dungeonPlan.stratholmeQuest
                if w.mode=="dungeons" and strath and w.selectedQuest==strath.questID
                    and not (w.batchView and w.batchView:IsShown()) and safe(AT.CheckStratholmeQuestBagChange,result,strath.questID,strath.state)==true then
                    queueRefresh(false,true) -- exact selected head; no quest census
                end
                local ruins=w.dungeonPlan and w.dungeonPlan.lordaeronQuest
                if w.mode=="dungeons" and ruins and w.selectedQuest==ruins.questID
                    and not (w.batchView and w.batchView:IsShown()) and safe(AT.CheckLordaeronQuestBagChange,result,ruins.questID,ruins.state)==true then
                    queueRefresh(false,true) -- selected exact quest item only; no recensus
                end
                local gnome=w.dungeonPlan and w.dungeonPlan.gnomereganGate
                if w.mode=="dungeons" and gnome and w.selectedQuest==gnome.questID
                    and not (w.batchView and w.batchView:IsShown())
                    and safe(AT.CheckGnomereganGateBagChange,result,gnome.questID)==true then
                    queueRefresh(false,true) -- exact quest materials only; no recensus
                end
                local access=w.dalaranBrowseAccess
                if access and w.mode=="dungeons" and w.renderedPlaceID=="dungeon:city of dalaran"
                    and not (w.batchView and w.batchView:IsShown()) then
                    local keyState=safe(AT.GetLevelGuideDalaranKeyState)
                    if keyState~=access.keyState then
                        access.keyState=keyState
                        access.detail=safe(AT.GetLevelGuideDalaranAccessEvidence,result,access.place,keyState)
                        queueRefresh(false,true) -- update the open panel, not the quest census
                    end
                end
                if w.mode=="dungeons" and w.renderedPlaceID=="dungeon:scholomance"
                    and w.dungeonPlan and w.dungeonPlan.entryBarrier and not (w.batchView and w.batchView:IsShown())
                    and safe(AT.CheckScholomanceDoorBagChange,result)==true then
                    queueRefresh(false,true) -- one carried item, no quest census
                end
                local previous=result.carriedStarts or {}
                local current=safe(AT.GetLevelGuideCarriedStarts) or {}
                local changed
                for q,item in pairs(previous) do if current[q]~=item then changed=true;break end end
                if not changed then
                    for q,item in pairs(current) do if previous[q]~=item then changed=true;break end end
                end
                local cached=w.heldBrowse
                local held=cached and cached.q
                if not changed and held and w.selectedQuest==held.id and w.mode=="dungeons"
                    and not (w.batchView and w.batchView:IsShown())
                    and held.status=="In log" and mixedDungeonQuests[held.id] then
                    -- Inventory can update before the quest-log event.
                    -- Re-read only the visible exact phase; unrelated bag
                    -- activity must not restart the quest census.
                    local chart,_,caption=heldBrowseLocation(held)
                    changed=chart~=cached.map or caption~=cached.text
                end
                if changed or result.woolTier~=nil and result.woolTier~=woolPaymentTier()
                    or result.silkTier~=nil and result.silkTier~=woolPaymentTier(4306) then queueRefresh()
                elseif w.batchView and w.batchView:IsShown()
                    and (w.batchView.areaMode=="leveling" or w.batchView.areaMode=="topZones")
                    and safe(AT.CheckLevelingMaterialChange,result)==true then
                    safe(w.batchView.InvalidateLevelingMaterialProspects,w.batchView)
                    queueRefresh(false,true) -- exact carried-material evidence on the visible forecast only
                elseif (w.batchView and w.batchView:IsShown()
                    and (w.batchView.nextQuest==2770 or w.selectedQuest==2770)
                    or w.mode=="dungeons" and (w.renderedPlaceID=="dungeon:zul'farrak" or w.selectedQuest==2770)
                        and not (w.batchView and w.batchView:IsShown()))
                    and safe(Q and Q.IsOnQuest,2770)==true then
                    local stage=AT.GetGahzrillaMalletStage()
                    if stage~=w.gahzrillaMalletStage then
                        w.gahzrillaMalletStage=stage
                        queueRefresh(false,true)
                    end
                elseif (w.batchView and w.batchView:IsShown() and w.batchView.nextQuest==7067
                    or w.mode=="dungeons" and w.selectedQuest==7067
                        and not (w.batchView and w.batchView:IsShown()))
                    and safe(Q and Q.IsOnQuest,7067)==true then
                    queueRefresh(false,true)
                elseif w.batchView and w.batchView:IsShown()
                    and (safe(Q and Q.IsOnQuest,97485)==true
                        or safe(Q and Q.IsOnQuest,94436)==true
                        or safe(Q and Q.IsOnQuest,94438)==true
                        or (w.batchView.nextQuest==98216 or w.batchView.nextQuest==98310
                            or w.selectedQuest==98216 or w.selectedQuest==98310)
                            and safe(Q and Q.IsOnQuest,(w.selectedQuest==98216 or w.selectedQuest==98310)
                                and w.selectedQuest or w.batchView.nextQuest)==true
                        or (w.batchView.nextQuest==2459 or w.selectedQuest==2459)
                            and safe(Q and Q.IsOnQuest,2459)==true
                        or (w.batchView.nextQuest==3912 or w.batchView.nextQuest==2078)
                        and safe(Q and Q.IsOnQuest,w.batchView.nextQuest)==true) then
                    -- Visible quest tools can change before quest-log objectives.
                    -- Redraw the visible Journey without a new quest census.
                    queueRefresh(false,true)
                end
            end
            return
        end
        if event=="QUEST_ITEM_UPDATE" then
            local detail,accept=_G.QuestFrameDetailPanel,_G.QuestFrameAcceptButton
            if w:IsShown() and safe(detail and detail.IsVisible,detail)==true and safe(accept and accept.IsVisible,accept)==true
                and safe(UnitExists,"questnpc")==true and safe(UnitIsPlayer,"questnpc")==false then
                queueRefresh()
            end
            return
        end
        if event=="PLAYER_ENTERING_WORLD" then safe(AT.InvalidateLevelGuideBagStarts) end
        if event=="GET_ITEM_INFO_RECEIVED" then
            local phase=positive(qid) and requestedPhaseItems[qid]
            if phase=="pending" or phase=="failed" then
                -- A failed request remains terminal for retries, not for
                -- a genuine later result from the client item cache.
                local succeeded=plain(second) and (second==true or second==1)
                if succeeded then
                    requestedPhaseItems[qid]="loaded"
                    queueRefresh()
                elseif phase=="pending" and plain(second) and (second==false or second==0) then
                    requestedPhaseItems[qid]="failed"
                end
            elseif requestedItems[qid] then render() end
            return
        end
        if event=="GOSSIP_SHOW" then
            local guid,actor,chart=safe(UnitGUID,"player"),safe(UnitName,"npc"),safe(M and M.GetBestMapForUnit,"player")
            newGossipOffer=type(guid)=="string" and validName(actor) and positive(chart)
                and {owner=AT.char,guid=guid,actor=actor,chart=chart} or nil
        elseif event=="GOSSIP_CLOSED" or event=="QUEST_FINISHED" then newGossipOffer=nil end
        local acceptedID=event=="QUEST_ACCEPTED" and acceptedEventQuestID(qid,second)
        local batchView=w.batchView
        if batchView and not w:IsShown() then
            if event=="PLAYER_ENTERING_WORLD" then
                safe(batchView.ForgetClosedBagOffer,batchView,false,true)
                local follow=batchView.areaPicker and batchView.areaPicker.expeditionFollow
                if follow then follow:ValidateClosedOwner() end
            elseif event=="ZONE_CHANGED_NEW_AREA" or event=="ZONE_CHANGED_INDOORS" then
                safe(batchView.ForgetClosedBagOffer,batchView,outdoorForPlayer(),true)
            end
        end
        if positive(acceptedID) and acceptedID==floor(acceptedID) then
            AT.ForgetLevelGuideColdCompletion(acceptedID)
            characterAcceptances()[acceptedID]=true
            if batchView then
                safe(batchView.ObserveLocalAcceptance,batchView,acceptedID,true,function()
                    if safe(IsInInstance)~=true then return AT.GetLevelGuidePlayerZoneChart(safe(M and M.GetBestMapForUnit,"player")) end
                end)
            end
        elseif (event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN") and positive(qid) then
            if event=="QUEST_REMOVED" then AT.ForgetLevelGuideColdCompletion(qid) end
            if w.browseQuest and w.browseQuest.id==qid then w.browseQuest,w.selectedQuest=nil,nil end
            for mode,choice in pairs(browseTabs) do
                if choice.id==qid then browseTabs[mode]=nil end
            end
            if batchView then safe(batchView.ObserveLocalAcceptance,batchView,qid,false,nil,event) end
            local accepted=characterAcceptances()
            -- The exact removal event wins over the previous held row even
            -- after an ordinary quest has finished its acceptance transition.
            if qid==WATER_POUCH_REPEAT or pixDungeonWeekly[qid] or event=="QUEST_REMOVED" then accepted[qid]=false
            else accepted[qid]=nil end
        end
        local tracking=trackedGiver
        if tracking and not settingWaypoint then
            if (event=="QUEST_ACCEPTED" and acceptedID==tracking.id)
                or (event=="QUEST_TURNED_IN" and qid==tracking.id) then stopGiver(true)
            elseif not tracking.native and type(tracking.owner)=="string"
                and tracking.owner==safe(UnitGUID,"player")
                and (event=="QUEST_LOG_UPDATE" or event=="QUEST_POI_UPDATE" or event=="QUEST_QUERY_COMPLETE"
                    or event=="PLAYER_ENTERING_WORLD")
                and (safe(Q and Q.IsQuestDisabledForSession,tracking.id)==true
                    or event=="QUEST_LOG_UPDATE" and nativePickupWasAccepted(tracking.id)) then
                -- Browse can also highlight a recorded item pickup area. Retire
                -- that exact route when the client withdraws it; never clear
                -- a native/user waypoint or infer withdrawal from absent POIs.
                stopGiver(false)
            elseif event=="USER_WAYPOINT_UPDATED" and tracking.native and not sameWaypoint(tracking) then stopGiver(false)
            elseif event=="SUPER_TRACKING_CHANGED" and not tracking.native then
                local selected=safe(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID)
                if positive(selected) and selected~=tracking.prior then stopGiver(false) end
            end
        end
        if event=="QUEST_TURNED_IN" and positive(qid) then AT.InvalidateZoneQuestProgress(qid)
        elseif event=="QUEST_QUERY_COMPLETE" then zoneBulkLoaded=nil;zoneCompletionMisses={} end
        -- A pin or native tracker change affects ownership and route
        -- controls, not eligibility, objective progress or the catalog.
        queueRefresh(false,event=="USER_WAYPOINT_UPDATED" or event=="SUPER_TRACKING_CHANGED")
    end)
    layout()
    for _,e in ipairs({"DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED","PLAYER_ENTERING_WORLD","PLAYER_LEVEL_UP","UNIT_LEVEL","PLAYER_XP_UPDATE","SKILL_LINES_CHANGED","SPELLS_CHANGED","UNIT_AURA","PLAYER_TARGET_CHANGED","PLAYER_REGEN_ENABLED","QUEST_LOG_UPDATE","QUEST_ACCEPTED","QUEST_REMOVED","QUEST_TURNED_IN",
        "QUEST_COMPLETE","QUEST_ITEM_UPDATE","QUEST_QUERY_COMPLETE","GOSSIP_SHOW","GOSSIP_CLOSED","QUEST_GREETING","QUEST_FINISHED","QUEST_DETAIL","QUEST_PROGRESS","QUEST_DATA_LOAD_RESULT","QUEST_POI_UPDATE","QUESTLINE_UPDATE","ZONE_CHANGED","ZONE_CHANGED_INDOORS","ZONE_CHANGED_NEW_AREA","GROUP_ROSTER_UPDATE","UNIT_FACTION","UPDATE_FACTION","FACTION_STANDING_CHANGED","USER_WAYPOINT_UPDATED","SUPER_TRACKING_CHANGED","GET_ITEM_INFO_RECEIVED","QUEST_WATCH_UPDATE","PLAYER_MONEY","BAG_UPDATE_DELAYED"}) do
        pcall(w.RegisterEvent,w,e)
    end
    return w
end
-- Witness exact native lifecycle events between login and the first open.
-- No window, quest census or navigation work is needed at startup.
do
    local witness=safe(CreateFrame,"Frame")
    if witness then
        for _,event in ipairs({"QUEST_TURNED_IN","QUEST_ACCEPTED","QUEST_REMOVED"}) do
            safe(witness.RegisterEvent,witness,event)
        end
        safe(witness.SetScript,witness,"OnEvent",function(_,event,qid,second)
            if guide or not observedGuideCompletions() then return end
            if event=="QUEST_ACCEPTED" then
                local accepted=acceptedEventQuestID(qid,second)
                if accepted then
                    AT.ForgetLevelGuideColdCompletion(accepted)
                    characterAcceptances()[accepted]=true
                end
            elseif positive(qid) and qid==floor(qid) then
                if event=="QUEST_REMOVED" then
                    AT.ForgetLevelGuideColdCompletion(qid)
                    characterAcceptances()[qid]=false
                elseif event=="QUEST_TURNED_IN" then
                    local accepted=characterAcceptances()
                    if qid==WATER_POUCH_REPEAT or pixDungeonWeekly[qid] then accepted[qid]=false
                    else accepted[qid]=nil end
                    AT.InvalidateZoneQuestProgress(qid)
                end
            end
        end)
    end
end
function AT.ToggleLevelGuide()
    if guide and guide:IsShown() then guide:Hide();return end
    local w=guide or buildWindow()
    if w then
        safe(AT.InvalidateLevelGuideBagStarts)
        w:Show()
        if w.batchView then
            safe(w.batchView.ForgetClosedBagOffer,w.batchView)
            local saved=w.closedSection
            w.closedSection=nil
            local same=saved and saved.owner==AT.char and saved.character==safe(UnitGUID,"player")
            local resume=same and (saved.name=="rank" and w.batchView:IsShown() and w.batchView:IsTopZonesShown()
                or saved.name=="dungeons" and not w.batchView:IsShown() and w.mode=="dungeons")
            if not resume then
                if w.batchView.ShowLeveling then w.batchView:ShowLeveling()
                elseif w.batchView.ShowJourney then w.batchView:ShowJourney()
                else w.batchView.areaPicker:Hide();w.batchView:Show() end
            end
        end
        queueRefresh(true)
        local view=w.batchView
        local follow=view and view.areaPicker and view.areaPicker.expeditionFollow
        if follow then follow:ResumeFromWindow() end
    end
end
