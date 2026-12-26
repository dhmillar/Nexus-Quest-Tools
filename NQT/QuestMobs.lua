local _,AT=...
local function public(value,kind)
    return (not issecretvalue or not issecretvalue(value)) and type(value)==kind
end
local function pos(value)
    return public(value,"number") and value>0 and value%1==0
end
local function value(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and (not issecretvalue or not issecretvalue(v)) then return v end
end
local function english()
    local locale=GetLocale and GetLocale();return locale=="enUS" or locale=="enGB"
end
local function normalize(name)
    if not public(name,"string") then return end
    return (name:match("^%s*(.-)%s*$"):gsub("%s+"," "):lower())
end
local function cleanObjective(label)
    if not public(label,"string") then return end
    label=label:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    label=label:gsub("^%s*%d+%s*/%s*%d+[%s:]+",""):gsub("[%s:(]*%d+%s*/%s*%d+%)?%s*$","")
    return normalize(label)
end
-- Corroborated exact NPC/item sources; a source name does not imply a rate.
local exactDropSources={[266148]=256952,[266252]=259258}
local function mob(id)
    local data=AT.QuestMobData
    local row=data and data.creatures[id]
    if row and pos(row[5]) then return row end
    local variants=AT.NQTDB and AT.NQTDB.CreaturePortraitVariants
    local native=variants and variants[id]
    if native and pos(native[2]) and (not row or normalize(row[1])==normalize(native[1])) then
        -- An actual variant for this Forever creature, not the model of another NPC.
        return row and {row[1],row[2],row[3],row[4],native[2]} or {native[1],0,0,"",native[2]}
    end
    local classic=AT.ClassicQuestCreatureProfiles
    local ref=classic and classic[id]
    if row and ref and normalize(row[1])==normalize(ref[1]) and pos(ref[5]) then
        -- Use the exact ID's model without changing the live name or level.
        return {row[1],row[2],row[3],row[4],ref[5]}
    end
    return row or ref
end
-- Exact Forever quest/item/merchant relationships. Not a general item-vendor
-- table: a vendor who merely resells an item is not necessarily a quest source.
local questVendors={
    [116]={[1939]={465,"Barkeep Dobbins",1},[1941]={277,"Roberto Pupellyverbos",1},[1942]={274,"Barkeep Hann",1}},
    [288]={[2594]={1464,"Innkeeper Helbrek",1}},
    [619]={[4595]={2832,"Nixxrax Fillamug",0}},
    -- Forever #7625 explicitly names the merchant; no model or entrance is inferred.
    [7625]={[18687]={14522,"Ur'dan",0}},
    [79236]={[4600]={2832,"Nixxrax Fillamug",0}},
    [81790]={[220168]={9499,"Plugger Spazzring",0}},
    [97583]={[278265]={4612,"Boyle",2}},
    [8928]={[21939]={16015,"Vi'el",0}},
    [95988]={
        [271657]={260487,"Gritta Chumwater",0},
        [271653]={260565,"Kor'gar",0},
        [271654]={260560,"Krikshank",0},
    },
}
-- Quest 97485 explicitly names the four merchants and its crafting ingredients.
-- https://www.wowhead.com/forever/quest=97485/traditions-of-the-bluff
local questVendorComponents={
    [97485]={result=278078,objective=476015,label="incense created",zone=1456,parts={
        {278079,"Bundle of Herbs",3014,"Nida Winterhoof",2},
        {278080,"Bundle of Dried Cedar Twigs",3012,"Nata Dawnstrider",2},
        {278081,"Sinew Thread",3005,"Mahu",2},
        {278083,"Ceremonial Flint and Tinder",3027,"Naal Mistrunner",2},
    }},
}
local observedVendors={}
local function allowedVendor(v)
    return v[3]==0 or UnitFactionGroup and UnitFactionGroup("player")== (v[3]==1 and "Alliance" or "Horde")
end
local function vendorValue(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and (not issecretvalue or not issecretvalue(v)) then return v end
end
local function nearbyObservedVendor(qid,item)
    local db=AT.NQTDB
    local exact=db and db.VendorObjectives and db.VendorObjectives[qid]
    local rows=exact and exact[item] and db.ObjectiveVendors and db.ObjectiveVendors[item]
    local maps=C_Map
    local faction=vendorValue(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not rows or not maps or not side then return end
    local map=vendorValue(maps.GetBestMapForUnit,"player")
    for _=1,4 do
        if not pos(map) then return end
        local p=vendorValue(maps.GetPlayerMapPosition,map,"player")
        local x,y
        if public(p,"table") then
            if p.GetXY then
                local ok,px,py=pcall(p.GetXY,p)
                if ok and public(px,"number") and public(py,"number") and px>=0 and py>=0 and px<=1 and py<=1 then
                    x,y=px,py
                end
            elseif public(p.x,"number") and public(p.y,"number") and p.x>=0 and p.y>=0 and p.x<=1 and p.y<=1 then
                x,y=p.x,p.y
            end
        end
        local best,r2,nMatches
        for _,r in ipairs(rows) do
            if r[4]==map and (r[3]==side or r[3]==0) then
                nMatches=(nMatches or 0)+1
                if x then
                    local d=(x-r[5])^2+(y-r[6])^2
                    if not r2 or d<r2 then best,r2=r,d end
                elseif not best then best=r end
            end
        end
        if best then
            if x or nMatches==1 then return best end
            return
        end
        local info=vendorValue(maps.GetMapInfo,map)
        map=public(info,"table") and info.parentMapID
    end
end
local missingVendorComponents
-- Exact typed item objectives with a verified held manual encounter item.
-- item, objective, held tool, spell, hint[, second held item, type, native creature credit, exact caption].
local witnessedEncounterUses={
    [6134]={15849,382287,15848,19588,"Place a Ghost Magnet between the Dead Goliaths in the Valley of Bones"},
    [3062]={9528,381981,9530,11840,"Blow the Hatetalon Horn by the Hatetalon stones to summon Edana"},
    [3528]={10662,382655,10465,12346,"Use the Egg of Hakkar in the Sanctum of the Fallen God"},
    [272]={15885,380044,15883,19720,"Combine both pendant halves at the Shrine of Remulos",15882},
    [94888]={nil,469299,265821,1277271,"Use the Twilight Cage Key on a Twilight Cage in Twilight's Shroud",nil,"monster",272737,"farholde scouts rescued"},
    [94748]={nil,469111,265821,1277271,"Use the Twilight Cage Key to free Rog'mar scouts in Twilight's Shroud",nil,"monster",272737,"rog'mar scout rescued"},
}
local function witnessedEncounterHint(qid,item,objective,proof)
    local r=proof or (pos(qid) and witnessedEncounterUses[qid])
    if not r or not english() or item~=r[1] or not public(objective,"table")
        or not public(objective.type,"string") or objective.type~=(r[7] or "item")
        or not public(objective.finished,"boolean") or objective.finished
        or (r[9] and cleanObjective(objective.text)~=r[9]) then return end
    for _,key in ipairs({"objectiveID","objectiveId"}) do
        local v=objective[key]
        if not public(v,"nil") and (not pos(v) or v~=r[2]) then return end
    end
    for _,key in ipairs({"itemID","itemId","objectID","objectId","npcID","monsterID","creatureID"}) do
        local v=objective[key]
        local want
        if key=="itemID" or key=="itemId" then want=r[1]
        elseif key=="objectID" or key=="objectId" then want=r[8] or r[1]
        else want=r[8] end
        if not public(v,"nil") and (not pos(v) or v~=want) then return end
    end
    local count=C_Item and C_Item.GetItemCount or GetItemCount
    local getSpell=C_Item and C_Item.GetItemSpell or GetItemSpell
    if pos(value(count,r[3],false,false)) and (not r[6] or pos(value(count,r[6],false,false)))
        and type(getSpell)=="function" then
        local ok,_,spell=pcall(getSpell,r[3])
        if ok and public(spell,"number") and spell==r[4] then return r[5] end
    end
end
local ectoplasmToolProof={
    [21935]={21935,383824,21946,27433,"Place the Ectoplasmic Distiller near the undead in the Eastern Plaguelands"},
    [21936]={21936,383823,21946,27433,"Place the Ectoplasmic Distiller near highborne spirits in Winterspring"},
    [21937]={21937,383822,21946,27433,"Place the Ectoplasmic Distiller near undead night elves in Silithus"},
}
function AT.GetQuestLootPreparationHint(qid,item,objective)
    if qid==3062 or qid==6134 then return witnessedEncounterHint(qid,item,objective) end
    if qid==8924 then return witnessedEncounterHint(qid,item,objective,pos(item) and ectoplasmToolProof[item]) end
    -- Exact Gloomrise sample objective; the sibling extractor ownership row remains separate.
    if english() and qid==96241 and item==273001 and value(UnitFactionGroup,"player")=="Horde"
        and public(objective,"table") and public(objective.type,"string") and objective.type=="item"
        and public(objective.finished,"boolean") and not objective.finished then
        for _,key in ipairs({"objectiveID","objectiveId"}) do
            local id=objective[key]
            if not public(id,"nil") and (not pos(id) or id~=472575) then return end
        end
        for _,key in ipairs({"itemID","itemId","objectID","objectId"}) do
            local id=objective[key]
            if not public(id,"nil") and (not pos(id) or id~=273001) then return end
        end
        local count=C_Item and C_Item.GetItemCount or GetItemCount
        local getSpell=C_Item and C_Item.GetItemSpell or GetItemSpell
        if pos(value(count,273015,false,false)) and type(getSpell)=="function" then
            local ok,_,spell=pcall(getSpell,273015)
            if ok and public(spell,"number") and spell==1291549 then
                return "Use the Toxin Extractor on Gnawed Corpses at Gloomrise"
            end
        end
    end
    -- Exact Horde Final Death: observed Survivor's Torch use; the amulet still comes from the encounter.
    if english() and qid==92592 and item==268573 and value(UnitFactionGroup,"player")=="Horde"
        and public(objective,"table") and public(objective.type,"string") and objective.type=="item"
        and public(objective.finished,"boolean") and not objective.finished then
        for _,key in ipairs({"objectiveID","objectiveId"}) do
            local id=objective[key]
            if not public(id,"nil") and (not pos(id) or id~=465180) then return end
        end
        for _,key in ipairs({"itemID","itemId","objectID","objectId"}) do
            local id=objective[key]
            if not public(id,"nil") and (not pos(id) or id~=268573) then return end
        end
        local count=C_Item and C_Item.GetItemCount or GetItemCount
        local getSpell=C_Item and C_Item.GetItemSpell or GetItemSpell
        if pos(value(count,274411,false,false)) and type(getSpell)=="function" then
            local ok,_,spell=pcall(getSpell,274411)
            if ok and public(spell,"number") and spell==1293966 then
                return "Use the Survivor's Torch on the bone pile in the ruins"
            end
        end
    end
    -- Forever #95267's authored wreckage location applies to the encounter, not the bait objective.
    if english() and qid==95267 and item==268633 and public(objective,"table")
        and public(objective.type,"string") and objective.type=="item"
        and public(objective.finished,"boolean") and not objective.finished then
        for _,key in ipairs({"objectiveID","objectiveId"}) do
            local id=objective[key]
            if not public(id,"nil") and (not pos(id) or id~=470205) then return end
        end
        for _,key in ipairs({"itemID","itemId","objectID","objectId"}) do
            local id=objective[key]
            if not public(id,"nil") and (not pos(id) or id~=268633) then return end
        end
        local count=C_Item and C_Item.GetItemCount or GetItemCount
        local getSpell=C_Item and C_Item.GetItemSpell or GetItemSpell
        if pos(value(count,268647,false,false)) and type(getSpell)=="function" then
            local ok,_,spell=pcall(getSpell,268647)
            if ok and public(spell,"number") and spell==1283137 then
                return "Throw the bait at fresh wreckage near the murloc islands"
            end
        end
    end
    -- Authored Alliance trial #95986: observed caller use #271779 / #1289490 in 71139.
    if english() and qid==95986 and item==281052 and value(UnitFactionGroup,"player")=="Alliance"
        and public(objective,"table") and public(objective.type,"string") and objective.type=="item"
        and public(objective.finished,"boolean") and not objective.finished then
        for _,key in ipairs({"objectiveID","objectiveId"}) do
            local id=objective[key]
            if not public(id,"nil") and (not pos(id) or id~=471755) then return end
        end
        for _,key in ipairs({"itemID","itemId","objectID","objectId"}) do
            local id=objective[key]
            if not public(id,"nil") and (not pos(id) or id~=281052) then return end
        end
        local count=C_Item and C_Item.GetItemCount or GetItemCount
        local getSpell=C_Item and C_Item.GetItemSpell or GetItemSpell
        if pos(value(count,271779,false,false)) and type(getSpell)=="function" then
            local ok,_,spell=pcall(getSpell,271779)
            if ok and public(spell,"number") and spell==1289490 then
                return "Use Tallstrider Call on the hill with the lions"
            end
        end
    end
    -- Forever #2882: the key portraits are the summoned pirates, not fixed ambient sources.
    if english() and qid==2882 and item==9275 and public(objective,"table")
        and public(objective.type,"string") and objective.type=="item"
        and public(objective.finished,"boolean") and not objective.finished then
        for _,key in ipairs({"objectiveID","objectiveId"}) do
            local id=objective[key]
            if not public(id,"nil") and (not pos(id) or id~=382210) then return end
        end
        for _,key in ipairs({"itemID","itemId","objectID","objectId"}) do
            local id=objective[key]
            if not public(id,"nil") and (not pos(id) or id~=9275) then return end
        end
        return "Dig at the flagged mast to summon the pirates"
    end
    -- Forever #91751 explicitly asks for Elwynn wolf skinning; don't imply a loot window alone completes it.
    if english() and qid==91751 and item==247877 and public(objective,"table")
        and public(objective.type,"string") and objective.type=="item"
        and public(objective.finished,"boolean") and not objective.finished then
        for _,key in ipairs({"objectiveID","objectiveId"}) do
            local id=objective[key]
            if not public(id,"nil") and (not pos(id) or id~=463372) then return end
        end
        for _,key in ipairs({"itemID","itemId","objectID","objectId"}) do
            local id=objective[key]
            if not public(id,"nil") and (not pos(id) or id~=247877) then return end
        end
        return "Skin wolves after looting"
    end
    -- 71139: parchment #9323 / spell #11548 summons Shadra; it does not award venom.
    if english() and qid==2937 and item==9324 and public(objective,"table")
        and public(objective.type,"string") and objective.type=="item"
        and public(objective.finished,"boolean") and not objective.finished then
        for _,key in ipairs({"objectiveID","objectiveId"}) do
            local id=objective[key]
            if not public(id,"nil") and (not pos(id) or id~=382148) then return end
        end
        for _,key in ipairs({"itemID","itemId","objectID","objectId"}) do
            local id=objective[key]
            if not public(id,"nil") and (not pos(id) or id~=9324) then return end
        end
        local count=C_Item and C_Item.GetItemCount or GetItemCount
        if pos(value(count,9323,false,false)) then
            return "Read the parchment at the altar of Shadra'Alor to summon Shadra"
        end
    end
    -- Separate the required summoning step from Kragaru’s existing corpse source.
    -- https://www.wowhead.com/forever/quest=6027/book-of-the-ancients
    if english() and qid==6027 and item==15803 then
        return "Place the Gem of the Serpent on the Serpent Statue at Ranazjar Isle"
    elseif english() and qid==3123 and item==9594 then
        -- Forever 71139 tracks the vessel use as progress, not a corpse drop.
        return "Use the Muisek Vessel on a slain owlbeast"
    elseif english() and qid==3124 and item==9595 then
        return "Use the Muisek Vessel on a slain Frayfeather hippogryph"
    elseif english() and qid==3125 and item==9596 then
        return "Use the Muisek Vessel on a slain Sprite Darter or Sprite Dragon"
    elseif english() and qid==7003 and item==18956 then
        -- Native Forever 71139 objective #383268 requires the provided item #18904.
        return "Use Zorbin's Ultra-Shrinker on a giant before looting its zapped form"
    elseif english() and qid==8414 and item==12840 then
        return "Equip an Argent Dawn Commission before looting"
    end
end
-- Exact supplied workflows in the observed Forever 71139 quest records.
local suppliedWorkflows={
    -- Two 71139 casts of item #17761/21957 each progressed this exact result objective.
    [7067]={383776,17758,"amulet of union","Use a Khan gem to combine all five gems with the Amulet of Spirits",17761},
    -- 71139 native bowl instructions and witnessed item use; the final loot object is unlabelled.
    [4763]={380359,12355,"talisman of corruption","Fill the bowl at Auberdine's moonwell. Gather fruit, nuts, and grain from the northern camps, then place the mixed bowl by the bonfire near Cliffspring River",12346},
    [1861]={381655,7206,"mirror lake water sample","Fill the supplied flask at the base of the Mirror Lake waterfall",7207},
    [6122]={383464,15845,"filled cliffspring falls sampler","Fill the sampler at the cave mouth by Cliffspring Falls in Darkshore",15844},
    [93830]={467551,263030,"waterskin filled","Fill Fennar's supplied waterskin at the pond outside the Deadwood Furbolg den",263029},
    [95293]={470286,268824,"friz's package delivered","Deliver The Friz Special to Captain Bentcoin in Eastwind Shore",268824},
    [96084]={472121,281228,"filled freshwater phial","Fill the supplied phial at the pools in the plains north of Farholde Keep",281229},
}
-- Unlike a quest container, these observed herb nodes are optional sources for trade goods.
local questHerbRows={
    [8503]={stranglekelp={384087,3820,"stranglekelp","Herbalism: gather Stranglekelp",nil,20}},
    [8549]={peacebloom={381424,2447,"peacebloom","Herbalism: gather Peacebloom or Wilted Peacebloom",nil,20}},
    [92109]={
        peacebloom={464213,2447,"peacebloom","Herbalism: gather Peacebloom or Wilted Peacebloom",nil,5},
        silverleaf={464214,765,"silverleaf","Herbalism: gather Silverleaf or Stunted Silverleaf",nil,5},
    },
    [6123]={earthroot={383541,2449,"earthroot","Herbalism: gather Earthroot",nil,5}},
    [6128]={earthroot={383678,2449,"earthroot","Herbalism: gather Earthroot",nil,5}},
}
local function scopedSuppliedStep(row,item,o)
    if not row or not public(o,"table") or not public(o.type,"string") or o.type~="item"
        or not public(o.text,"string") or cleanObjective(o.text)~=row[3] then return end
    if (issecretvalue and issecretvalue(item)) or (item~=nil and item~=row[2]) then return end
    local required=row[6] or 1
    for _,k in ipairs({"objectiveID","objectiveId","itemID","itemId","objectID","objectId","numRequired"}) do
        local v=o[k]
        local expected=k=="numRequired" and required or (k=="objectiveID" or k=="objectiveId") and row[1] or row[2]
        if (issecretvalue and issecretvalue(v)) or (v~=nil and v~=expected) then return end
    end
    local count=tonumber(o.text:match("%d+%s*/%s*(%d+)"))
    if count and count~=required then return end
    if not (count or o.numRequired or o.objectiveID or o.objectiveId) then return end
    return row[4],row[5]
end
-- Forever 71139 quest 96873 explicitly names the disenchant reagent and result.
-- 71139: these legacy area captions have no numbered objective identity.
-- Native instructions and witnessed item use corroborate each placement.
local observedAreaPlacements={
    [7843]={19036,23514,"message to the wildhammer delivered","Plant the Final Message by the well in the center of Aerie Peak"},
    [2932]={15002,18887,"place the grim message","Once the Witherbark Skulls are gathered, plant Nimboya's Laden Pike at Hiri'watha or Zun'watha"},
}
-- Forever 71139 names the correct campfire in each variant's native
-- instructions; each caption has its own criteria tree, not a world object ID.
local campfireCriteria={
    [95998]={"Sam",{471841,225069},{471934,225134}},
    [96607]={"Eleanor",{473701,227693},{473702,227696}},
}
local function campfireAcquisitionHint(qid,item,objective)
    local camp=pos(qid) and campfireCriteria[qid]
    if not camp or not english() or not public(item,"nil") or not public(objective,"table")
        or not public(objective.type,"string") or objective.type~="criteriaTree"
        or not public(objective.finished,"boolean") or objective.finished then return end
    local caption=cleanObjective(objective.text)
    local phase=caption=="sit near the campfire" and 2 or caption=="gain the boosted rest buff" and 3
    if not phase then return end
    local ids=camp[phase]
    for _,k in ipairs({"objectiveID","objectiveId"}) do
        local v=objective[k]
        if not public(v,"nil") and (not pos(v) or v~=ids[1]) then return end
    end
    for _,k in ipairs({"objectID","objectId","criteriaTreeID","criteriaTreeId"}) do
        local v=objective[k]
        if not public(v,"nil") and (not pos(v) or v~=ids[2]) then return end
    end
    for _,k in ipairs({"itemID","itemId","npcID","creatureID","monsterID"}) do
        if not public(objective[k],"nil") then return end
    end
    local fire=camp[1].."'s Basic Campfire"
    if phase==2 then return "Sit beside "..fire end
    return "Stay by "..fire.." until Boosted Rest appears"
end
-- Verified 71139 world-object actions, not loot, NPC encounters, or items to cast.
local function samophlangeValveHint(valve)
    return "Close the "..valve.." at the Venture Company research site. After all three valves are closed, use the Control Console again."
end
local observedObjectActions={
    -- Same-build observed outdoor area objectives; the native text gives the approach.
    [62]={
        ["scout through the fargodeep mine"]={385474,44590,"Scout the Fargodeep Mine south of Goldshire, between the Stonefield and Maclure homesteads","areaTriggerEnter"},
    },
    [870]={
        ["explore the waters of the forgotten pools"]={385484,216,"Search the waters of the Forgotten Pools northwest of the Crossroads","areaTrigger"},
    },
    -- Typed area-entry credit points to the shrine, not a clickable world object.
    [93341]={
        ["pedestal examined"]={466465,40275,"Find the enchanted pedestal inside the small shrine at the Forlorn Gardens near Shen'dralas, then return to Mithera at the nearby temple","areaTriggerEnter"},
    },
    -- 71139 records six advances for the tracks; the quest text names the Goldshire handoff.
    [91772]={
        ["followed kobold tracks"]={463417,563442,"Follow the tracks, then report to Marshal Dughan in Goldshire with your Kobold Tracking Kit"},
    },
    -- 71139 explicitly places this observed shipment chest outside Booty Bay.
    [95322]={
        ["bloodsail trunk examined"]={470256,639870,"Examine the Bloodsail Trunk on the hill outside Booty Bay"},
    },
    -- The witnessed treasure action is the loose floorboard, not the ready trunk.
    [96337]={
        ["find mason connery's treasure"]={472910,653847,"Follow Mason Connery's note to the Loose Floorboard"},
    },
    -- 71139 records two distinct Scholomance burn actions after the named fight.
    [5382]={
        ["remains of eva sarkhoff burned"]={383385,176544,"After defeating Doctor Theolen Krastinov, burn Eva Sarkhoff's remains in Scholomance"},
        ["remains of lucien sarkhoff burned"]={383386,176545,"After defeating Doctor Theolen Krastinov, burn Lucien Sarkhoff's remains in Scholomance"},
    },
    -- The Scarlet Archive is an observed world-object action, separate from Galford combat.
    [5251]={
        ["archive burned"]={380142,176245,"After defeating Archivist Galford, burn the Scarlet Archive in Stratholme"},
    },
    -- Each valve advanced independently in 71139. Only the console is sequenced last.
    [900]={
        ["shut off main control valve"]={380816,4072,samophlangeValveHint("Main Control Valve")},
        ["shut off fuel control valve"]={380817,61936,samophlangeValveHint("Fuel Control Valve")},
        ["shut off regulator valve"]={380818,61935,samophlangeValveHint("Regulator Valve")},
    },
    [2995]={
        ["burn the highvale records"]={382531,144071,"Burn the Highvale Records at Quel'Danil Lodge in the Hinterlands"},
        ["burn the highvale notes"]={382532,144072,"Burn the Highvale Notes at Quel'Danil Lodge in the Hinterlands"},
        ["burn the highvale report"]={382533,144073,"Burn the Highvale Report at Quel'Danil Lodge in the Hinterlands"},
    },
}
-- Static object proof identifies the counter, not whether the quest is still
-- actionable while the visible log/UI catches up after a phase change.
local objectQuestStatuses={"ReadyForTurnIn","IsFailed","IsQuestDisabledForSession","IsComplete"}
local function currentRankObjectState(qid,o)
    local Q=C_QuestLog
    if value(Q and Q.IsOnQuest,qid)~=true then return false end
    local index=value(Q.GetLogIndexForQuestID,qid)
    local info=pos(index) and value(Q.GetInfo,index)
    local title=value(Q.GetTitleForQuestID,qid)
    if not public(info,"table") or not public(info.questID,"number") or info.questID~=qid
        or not public(title,"string") or title=="" or not public(info.title,"string")
        or info.title~=title or not (public(info.isHidden,"nil") or public(info.isHidden,"boolean") and not info.isHidden)
        or not (public(info.isComplete,"nil") or public(info.isComplete,"boolean") and not info.isComplete
            or public(info.isComplete,"number") and info.isComplete==0) then return false end
    for _,key in ipairs(objectQuestStatuses) do
        local reader=Q[key]
        if reader~=nil then
            if type(reader)~="function" then return false end
            local ok,state=pcall(reader,qid)
            if not ok or not (public(state,"nil") or public(state,"boolean") and not state
                or public(state,"number") and state==0) then return false end
        end
    end
    -- A lifetime flag can be true on a newly held repeatable.
    if value(Q.IsRepeatableQuest,qid)==false and value(Q.IsQuestFlaggedCompleted,qid)==true then return false end
    for _,key in ipairs({"questID","questId"}) do
        if not public(o[key],"nil") and (not public(o[key],"number") or o[key]~=qid) then return false end
    end
    for _,key in ipairs({"hidden","isHidden","isLocked","isAvailable"}) do
        local flag=o[key]
        if not public(flag,"nil") and (not public(flag,"boolean") or flag==(key~="isAvailable")) then return false end
    end
    if o.type=="gameObject" or o.type=="object" then
        for _,key in ipairs({"objectiveType","typeId","typeID"}) do
            if not public(o[key],"nil") and (not public(o[key],"number") or o[key]~=2) then return false end
        end
    end
    return true
end

local function worldObjectAcquisitionHint(qid,item,objective)
    local actions=pos(qid) and observedObjectActions[qid]
    if not actions or not english() or not public(item,"nil") or not public(objective,"table")
        or not public(objective.type,"string")
        or not public(objective.finished,"boolean") or objective.finished then return end
    local label=cleanObjective(objective.text)
    local action=label and actions[label:gsub("[%.!]+$","")]
    if not action then return end
    if action[4] then
        if objective.type~="event" and objective.type~=action[4] then return end
        for _,k in ipairs({"areaTriggerID","areaTriggerId","areaTriggerEnterID","areaTriggerEnterId"}) do
            local v=objective[k]
            if not public(v,"nil") and (not pos(v) or v~=action[2]) then return end
        end
        if not public(objective.gameObjectID,"nil") or not public(objective.gameObjectId,"nil") then return end
    elseif objective.type~="gameObject" and objective.type~="object" then return end
    for _,k in ipairs({"objectiveID","objectiveId"}) do
        local v=objective[k]
        if not public(v,"nil") and (not pos(v) or v~=action[1]) then return end
    end
    for _,k in ipairs({"objectID","objectId","gameObjectID","gameObjectId"}) do
        local v=objective[k]
        if not public(v,"nil") and (not pos(v) or v~=action[2]) then return end
    end
    for _,k in ipairs({"itemID","itemId","npcID","creatureID","monsterID"}) do
        if not public(objective[k],"nil") then return end
    end
    if currentRankObjectState(qid,objective) then return action[3] end
end
function AT.GetQuestObjectiveAcquisitionHint(qid,item,objective,campingView)
    if qid==3528 or qid==272 or qid==94888 or qid==94748 then return witnessedEncounterHint(qid,item,objective) end
    local training,skill=AT.GetRankQuestNativeTrainingHint(qid,item,objective,campingView)
    if training then return training,nil,skill end
    local objectAction=worldObjectAcquisitionHint(qid,item,objective)
    if objectAction then return objectAction end
    -- Native Ley of the Land: this collection is performed with the supplied wand.
    if english() and qid==91685 and item==246938 and value(UnitFactionGroup,"player")=="Horde"
        and public(objective,"table") and public(objective.type,"string") and objective.type=="item"
        and public(objective.finished,"boolean") and not objective.finished then
        for _,key in ipairs({"objectiveID","objectiveId"}) do
            local v=objective[key]
            if not public(v,"nil") and (not pos(v) or v~=463174) then return end
        end
        for _,key in ipairs({"itemID","itemId","objectID","objectId"}) do
            local v=objective[key]
            if not public(v,"nil") and (not pos(v) or v~=246938) then return end
        end
        for _,key in ipairs({"npcID","monsterID","creatureID"}) do
            if not public(objective[key],"nil") then return end
        end
        local count=C_Item and C_Item.GetItemCount or GetItemCount
        local getSpell=C_Item and C_Item.GetItemSpell or GetItemSpell
        if pos(value(count,247238,false,false)) and type(getSpell)=="function" then
            local ok,_,spell=pcall(getSpell,247238)
            if ok and public(spell,"number") and spell==1244625 then
                return "Use the Mana-Siphoning Wand on the Leyline Rift in Lake Mennar"
            end
        end
    end
    -- Bone Raising is a hybrid summon/slay objective, not an ordinary kill-only target.
    if english() and qid==92894 and public(item,"nil") and public(objective,"table")
        and public(objective.type,"string") and objective.type=="monster"
        and public(objective.finished,"boolean") and not objective.finished
        and cleanObjective(objective.text)=="summon or slay haggard bones" then
        for _,key in ipairs({"objectiveID","objectiveId"}) do
            local v=objective[key]
            if not public(v,"nil") and (not pos(v) or v~=465787) then return end
        end
        for _,key in ipairs({"npcID","creatureID","monsterID","objectID","objectId"}) do
            local v=objective[key]
            if not public(v,"nil") and (not pos(v) or v~=253446) then return end
        end
        if not public(objective.itemID,"nil") or not public(objective.itemId,"nil") then return end
        local count=C_Item and C_Item.GetItemCount or GetItemCount
        local getSpell=C_Item and C_Item.GetItemSpell or GetItemSpell
        if pos(value(count,255403,false,false)) and type(getSpell)=="function" then
            local ok,_,spell=pcall(getSpell,255403)
            if ok and public(spell,"number") and spell==1259093 then
                return "Use the Enhanced Necromancy Staff on the emerging undead in the Valley of Bones"
            end
        end
    end
    local campfire=campfireAcquisitionHint(qid,item,objective)
    if campfire then return campfire end
    local placement=pos(qid) and observedAreaPlacements[qid]
    if placement and english() and public(item,"nil") and public(objective,"table")
        and public(objective.type,"string") and (objective.type=="event" or objective.type=="object")
        and public(objective.finished,"boolean") and not objective.finished then
        local caption=cleanObjective(objective.text)
        if not caption or caption:gsub("[%.!]+$","")~=placement[3] then return end
        for _,k in ipairs({"itemID","itemId","objectID","objectId","npcID","creatureID","monsterID"}) do
            if not public(objective[k],"nil") then return end
        end
        local count=C_Item and C_Item.GetItemCount or GetItemCount
        local getSpell=C_Item and C_Item.GetItemSpell or GetItemSpell
        if pos(value(count,placement[1],false,false)) and type(getSpell)=="function" then
            local ok,_,spell=pcall(getSpell,placement[1])
            if ok and public(spell,"number") and spell==placement[2] then return placement[4] end
        end
    end
    if english() and qid==92753 and public(item,"nil") and public(objective,"table")
        and public(objective.itemID,"nil") and public(objective.itemId,"nil")
        and public(objective.text,"string") and cleanObjective(objective.text)=="explosives placed"
        and AT.IsScriptedQuestObjective(qid,objective,objective.text) then
        -- The witnessed #254553 cast progressed placement, not possession of the explosives.
        return "Plant the Extra-Destructive Explosives by the hidden forge in the Deadmines"
    end
    -- The observed #271882 cast increments one matching repair counter per pylon.
    if english() and qid==96018 and public(item,"nil") and public(objective,"table")
        and public(objective.itemID,"nil") and public(objective.itemId,"nil")
        and public(objective.text,"string") then
        local caption=cleanObjective(objective.text)
        local side=caption=="western pylon repaired" and "western" or caption=="eastern pylon repaired" and "eastern"
        if side and AT.IsScriptedQuestObjective(qid,objective,objective.text) then
            return "Collect Ancient Mana Crystals with the Mana Sieve, then use the Pile of Pylon Parts at the "..side.." pylon"
        end
    end
    if english() and qid==93404 and public(item,"nil") and public(objective,"table")
        and public(objective.itemID,"nil") and public(objective.itemId,"nil")
        and public(objective.text,"string") and cleanObjective(objective.text)=="woodwyrd extinguished"
        and AT.IsScriptedQuestObjective(qid,objective,objective.text) then
        -- Witnessed #258296 casts advanced extinguishing, not the separate water pickup.
        return "Use the Vial of Earth Song Water on Woodwyrd at the Forlorn Gardens in Desolace"
    end
    if english() and qid==7029 and public(item,"nil") and public(objective,"table")
        and public(objective.itemID,"nil") and public(objective.itemId,"nil")
        and public(objective.text,"string") and cleanObjective(objective.text)=="vylestem vines healed"
        and (public(objective.objectID,"nil") or public(objective.objectID,"number") and objective.objectID==13696)
        and (public(objective.objectId,"nil") or public(objective.objectId,"number") and objective.objectId==13696)
        and AT.GetQuestCombatSources(qid,objective,objective.text) then
        -- The witnessed vial cast fills the preparation item; native instructions connect it to the combat step.
        return "Fill the vial at Maraudon's orange crystal pool, then use it on the vines to summon a Noxxious Scion"
    end
    if english() and qid==924 and public(item,"nil") and public(objective,"table")
        and public(objective.type,"string") and (objective.type=="gameObject" or objective.type=="object")
        and public(objective.itemID,"nil") and public(objective.itemId,"nil")
        and public(objective.text,"string") and cleanObjective(objective.text)=="destroy the demon seed" then
        for _,key in ipairs({"objectiveID","objectiveId","objectID","objectId","numRequired"}) do
            local v=objective[key]
            local expected=key=="numRequired" and 1 or (key=="objectiveID" or key=="objectiveId") and 380688 or 3525
            if not public(v,"nil") and (not public(v,"number") or v~=expected) then return end
        end
        -- Forever 71139 cast #5099 advances this specific Altar of Fire objective.
        return "Bring a Flawed Power Stone to the Altar of Fire atop Dreadmist Peak before it expires"
    end
    local herbs=pos(qid) and questHerbRows[qid]
    if herbs and english() and public(objective,"table") and public(objective.text,"string") then
        local row=herbs[cleanObjective(objective.text)]
        if row then return scopedSuppliedStep(row,item,objective) end
    end
    if english() and pos(qid) and suppliedWorkflows[qid] then return scopedSuppliedStep(suppliedWorkflows[qid],item,objective) end
    if english() and qid==96873 and item==247884 then
        -- Do not remove the existing verified precursor item from the addon.
        -- Add its recorded source location only for this live objective.
        local method=AT.GetRankQuestItemFieldHint and AT.GetRankQuestItemFieldHint(qid,item,objective)
        return method or "Disenchant Hexed Pendant",275724
    elseif english() and qid==92743 and item==254392 then
        -- The Badlands crypt object label differs from the quest title.
        -- https://playermanual.com/games/world-of-warcraft/forever/answers/where-is-conquerors-helm-badlands/
        return "Loot Conqueror's Helm in the Badlands crypt"
    elseif english() and qid==96087 and item==272025 then
        -- Exact Stratholme encounter, not the separate same-named outdoor NPC.
        -- https://wowbocho.com/forever/dungeon/strat-main/
        return "Stratholme: loot Balnazzar after Dathrohan transforms"
    elseif english() and qid==94897 and item==266434 then
        -- Resaan is already deceased. The open-hand corpse is not a combat target.
        -- https://www.wowhead.com/forever/quest=94897/the-fate-of-a-loved-one
        return "Search Resaan Nimbuswalker's body in Ban'aethal"
    elseif english() and item==238503 and (qid==89013 or qid==91608) then
        -- Both exact native variants teach shooting down Wasp Nests with the supplied tool.
        -- https://www.wowhead.com/forever/quest=89013/gettin-buzzed
        -- https://www.wowhead.com/forever/quest=91608/gettin-buzzed
        return "Use the Pellet Gun on Wasp Nests",238501
    elseif english() and qid==3909 and item==11243 then
        -- Gregan rewards the elixir for Evoroot; the separate Bait purchase does not sell elixir.
        -- https://db.icy-veins.com/wow-forever/quests/4041
        return "Trade Evoroot to Gregan Brewspewer in Feralas"
    elseif english() and qid==3361 then
        -- Native objective IDs and observed pickup areas; no cave floor or source rate assumed.
        -- https://foreverdb.net/fr/quest/3361-a-refugees-quandary
        if item==10438 then return "Recover in the northwestern troll camp" end
        if item==16313 then return "Recover in the middle troll camp" end
        if item==16314 then return "Recover outside the troll cave" end
    elseif english() and item==7867 and (qid==2203 or qid==2501) then
        -- Both factions fill the vessels by using them directly rather than looting corpses.
        -- https://www.wowhead.com/forever/quest=2501/badlands-reagent-run-ii
        return "Open the lockbox, then use a vessel on a living scorched guardian dragon"
    elseif english() and qid==3602 and item==10714 then
        -- Crystals are recovered from deposits; the supplied felhound is optional.
        -- https://www.wowhead.com/forever/quest=3602/azsharite
        return "Collect deposits in southern Azshara. The Felhound Tracker Kit can help"
    elseif english() and qid==2879 and item==9306 then
        -- Use the supplied stave only after gathering the four flame essences.
        -- https://www.wowhead.com/forever/quest=2879/the-stave-of-equinex
        return "Gather all four flames, then use Troyas' Stave at the Equinex Monolith"
    elseif english() and qid==1166 then
        -- Native objective IDs and observed pickup areas; no cave floor or source rate assumed.
        -- https://everlookdb.com/quest/1166/overlord-mokmorokks-concern
        if item==5834 then return "Recover in Stonemaul Ruins" end
        if item==5835 then return "Recover near the Den of Flame entrance" end
        if item==5836 then return "Recover inside the Den of Flame" end
    elseif english() and qid==592 and item==3913 then
        -- Capture the living actor with the supplied Soul Gem, not corpse loot.
        -- https://www.wowhead.com/forever/quest=592/saving-yenniku
        return "Use the Soul Gem on living Yenniku, then collect his soul",3912
    elseif english() and qid==95615 and not item and public(objective,"table") and public(objective.type,"string") and objective.type=="gameObject" and public(objective.objectiveID,"number") and objective.objectiveID==471055 then
        -- Supplied bundle; the player interacts with the candles, not a corpse.
        -- https://www.wowhead.com/forever/quest=95615/in-memoriam
        return "Click memorial candles in the Farholde chapel graveyard"
    elseif english() and qid==99162 then
        -- Three fallen mountaineers; the rifles are recovered, not combat drops.
        -- https://www.wowhead.com/forever/quest=99162/treacherous-cold
        if item==286360 then return "Recover beside Mountaineer Stoneanvil" end
        if item==286359 then return "Recover beside Mountaineer Sunhammer" end
        if item==286358 then return "Recover beside Mountaineer Coalbeard" end
    end
    return AT.GetNativeQuestObjectAction(qid,item,objective)
end
function AT.GetQuestObjectiveVendor(qid,item)
    local locale=GetLocale and GetLocale()
    if locale~="enUS" and locale~="enGB" or not pos(qid) or not pos(item) then return end
    local components=questVendorComponents[qid]
    if components then
        for _,part in ipairs(components.parts) do
            if item==part[1] then
                for _,r in ipairs(missingVendorComponents(qid) or {}) do
                    if r.item==item then return r.vendor,r.npc,r.display end
                end
                return
            end
        end
    end
    local vendors=questVendors[qid]
    local observed=observedVendors[qid]
    local v=observed and observed[item] or vendors and vendors[item]
    if v and not allowedVendor(v) then v=nil end
    v=v or nearbyObservedVendor(qid,item)
    if not v then return end
    local npc=mob(v[1])
    return v[2],v[1],npc and npc[5]
end
-- The live merchant inventory is stronger evidence than an incomplete vendor
-- database. Intersect stock with unfinished objectives by exact item ID.
missingVendorComponents=function(qid,objectives)
    local r=questVendorComponents[qid]
    local q=C_QuestLog
    if not r or not q or not english() or value(UnitFactionGroup,"player")~="Horde"
        or value(q.IsOnQuest,qid)~=true or value(AT.IsQuestReadyForTurnIn or q.ReadyForTurnIn,qid)==true then return end
    local count=C_Item and C_Item.GetItemCount or GetItemCount
    if value(count,r.result,false,false)~=0 then return end
    local live=objectives or value(q.GetQuestObjectives,qid)
    if not public(live,"table") then return end
    local matches=0
    for _,o in ipairs(live) do
        if public(o,"table") and public(o.type,"string") and o.type=="item" and public(o.finished,"boolean") and not o.finished then
            local key=o.objectiveID
            if public(key,"nil") then key=o.objectiveId end
            local item=o.itemID
            if public(item,"nil") then item=o.itemId end
            if (public(key,"nil") or pos(key) and key==r.objective)
                and (public(item,"nil") or pos(item) and item==r.result)
                and (key==r.objective or item==r.result or cleanObjective(o.text)==r.label) then
                matches=matches+1
            end
        end
    end
    if matches~=1 then return end
    local result,allKnown={},true
    for _,part in ipairs(r.parts) do
        local qty=value(count,part[1],false,false)
        if not public(qty,"number") or qty~=qty or qty<0 or qty%1~=0 then allKnown=false end
        if qty==0 then
            local actor=mob(part[3])
            result[#result+1]={item=part[1],name=part[2],npc=part[3],vendor=part[4],display=actor and actor[5],map=r.zone}
        end
    end
    return result,allKnown
end
AT.GetMissingQuestVendorComponents=missingVendorComponents
function AT.GetNeededQuestVendorItems(stock,npcID,npcName)
    local needed,changed={},false
    local q=C_QuestLog
    if not q or not public(stock,"table") or not next(stock) then return needed end
    local rows=value(q.GetNumQuestLogEntries)
    if not pos(rows) or rows>500 then return needed end
    local mayLearn=pos(npcID) and public(npcName,"string") and #npcName>0 and #npcName<=100
        and not npcName:find("[%c;%[%]|]")
    for index=1,rows do
        local info=value(q.GetInfo,index)
        if public(info,"table") and public(info.isHeader,"boolean") and not info.isHeader
            and pos(info.questID) and value(q.ReadyForTurnIn,info.questID)~=true then
            local qid=info.questID
            local list=value(q.GetQuestObjectives,qid)
            for _,part in ipairs(missingVendorComponents(qid,list) or {}) do
                if stock[part.item]==true and (not pos(npcID) or part.npc==npcID) then needed[part.item]=true end
            end
            for _,o in ipairs(public(list,"table") and list or {}) do
                if public(o,"table") and public(o.type,"string") and o.type=="item"
                    and public(o.finished,"boolean") and not o.finished then
                    local item=public(o.itemID,"number") and o.itemID or public(o.itemId,"number") and o.itemId
                    if not pos(item) and public(o.text,"string") then
                        item=value(AT.ResolveRankQuestObjectiveItem,qid,o,o.text)
                    end
                    if pos(item) and stock[item]==true then
                        needed[item]=true
                        if mayLearn then
                            local current=observedVendors[qid]
                            if not current then current={};observedVendors[qid]=current end
                            local row=current[item]
                            if not row or row[1]~=npcID or row[2]~=npcName then
                                current[item]={npcID,npcName,0};changed=true
                            end
                        end
                    end
                end
            end
        end
    end
    return needed,changed
end
local function killSubject(label)
    for _,verb in ipairs({"kill","slay","defeat","destroy"}) do
        local raw=label:match("^"..verb.." +(.+)$")
        if raw then return (raw:gsub("^%d+ +","")) end
    end
    for _,verb in ipairs({"slain","killed","defeated","destroyed"}) do
        local raw=label:match("^(.+) +"..verb.."[%.!]?$")
        if raw then return raw end
    end
end
local function matches(name,wanted)
    local n=normalize(name)
    if n==wanted then return true end
    if not n then return false end
    if n.."s"==wanted or n.."es"==wanted then return true end
    return n:gsub("([^aeiou])y$","%1ies")==wanted
end
local nameIndex, namesByKey, displaysByKey
local function indexed(wanted)
    if not nameIndex then
        nameIndex,namesByKey,displaysByKey={},{},{}
        local function add(id,row)
            local name=normalize(row[1])
            if name then
                nameIndex[name]=nameIndex[name]==nil and id or false
                if namesByKey[name]==nil then namesByKey[name]=row[1]
                elseif namesByKey[name]~=row[1] then namesByKey[name]=false end
                local profile=mob(id)
                local display=profile and pos(profile[5]) and profile[5] or false
                if displaysByKey[name]==nil then displaysByKey[name]=display
                elseif displaysByKey[name]~=display then displaysByKey[name]=false end
            end
        end
        local base=AT.QuestMobData and AT.QuestMobData.creatures or {}
        for id,row in pairs(base) do add(id,row) end
        for id,row in pairs(AT.NQTDB and AT.NQTDB.CreaturePortraitVariants or {}) do
            if not base[id] then add(id,row) end
        end
    end
    return nameIndex[wanted] or nil
end
-- Only explicit interaction objectives whose subject resolves to a creature.
-- Do not use giver/turn-in names or zone text to infer an objective NPC.
local npcObjectiveOverrides={[94887]={["marshal ryan"]=257250}}
local npcObjectiveKinds={monster=true,event=true,interact=true,npc=true,talk=true,talkTo=true,escort=true,object=true,area=true,progressbar=true}
-- Explicit Forever quest instructions require using Egan's Blaster first on either citizen, then on the released soul.
local questTargetChoices={
    [5282]={382541,11122,"souls freed",{
        {10385,"Use Egan's Blaster first"},
        {10384,"Use Egan's Blaster first"},
        {11122,"Use Egan's Blaster again"},
    }},
}
function AT.GetQuestObjectiveTargetChoices(qid,objective,label)
    if not english() or not pos(qid) or not public(objective,"table") then return end
    local r=questTargetChoices[qid]
    local kind=objective.type
    if not r or not public(kind,"string") or kind~="monster" then return end
    local line=cleanObjective(label)
    if not line or line:gsub("[%.!]+$","")~=r[3] then return end
    for _,field in ipairs({"objectiveID","objectiveId","npcID","creatureID","monsterID"}) do
        local v=objective[field]
        local want=(field=="objectiveID" or field=="objectiveId") and r[1] or r[2]
        if not public(v,"nil") and (not pos(v) or v~=want) then return end
    end
    local choices={}
    for _,step in ipairs(r[4]) do
        local actor=mob(step[1])
        if not actor then return end
        choices[#choices+1]={name=actor[1],npc=step[1],display=actor[5],instruction=step[2],action="soul"}
    end
    return choices
end
-- Some quest objectives use monster-shaped counters for a scripted action, not a kill.
-- Progress is always native. Current 71139 records for discovery and refuse: Efficient Games, CC BY 4.0.
local scriptedObjectives={
    [92646]={466100,256634,"Confront Lorthuna"}, [93835]={467563,256634,"Confront Lorthuna"},
    [984]={385490,277995,"Find a corrupt furbolg camp"},
    [97536]={476060,269319,"Experimental Refuse discarded"},
}
-- Exact monster-shaped interaction/discovery credits from WoW: Forever
-- client build 71139, Efficient Games (CC BY 4.0). Preserve native counters.
local scriptedCreditSets={
    [93739]={{467266,3230,"Obtain Instructions from Nazgrel"},{479027,10181,"Speak with Lady Sylvanas Windrunner"}},
    [93963]={{479017,275491,"Receive Instructions from Randal Emerson"}},
    [92595]={{465192,251902,"Listen to Illaya"}},
    [92708]={{478339,273972,"Listen to Ayessa"}},
    [92709]={{478338,273972,"Listen to Elaadrin"}},
    -- Native monster-shaped action credits, not hostile units: exact 71139
    -- enUS quest-cache objective/credit IDs and explicit player instructions.
    [92679]={{465403,252448,"Listen to Alvarion Windfield's Story"}},
    [93737]={{467280,256083,"Listen to what Riaani Nightwind has to say"}},
    [974]={{380862,10541,"Find the hottest area of Fire Plume Ridge"}},
    [9419]={{381845,17090,"Return Silithyst"}},
    [9422]={{381953,18199,"Deliver Silithyst"}},
    [3912]={{477491,271897,"Videre Elixir Used at Gravestone"}},
    [92753]={{465741,253370,"Explosives placed"}},
    [92819]={{474501,266995,"Detonator used"}},
    [92872]={{476295,269668,"Pouch of Tomb Dust thrown into the sea behind Stromgarde"}},
    [93045]={{465999,253754,"Dispel the Accursed Skull"}},
    [93196]={{466302,254362,"Khan Jehn resurrected"}},
    [93383]={{466461,254777,"Personal Survival Pack safely discharged"}},
    [96302]={{472782,264528,"Warding Ritual performed"}},
    [96435]={{474262,266513,"Warlock Bones Thrown on Slime Altar"}},
    [96979]={{474629,267213,"Galvinquam's Drinking Gourd refilled"}},
    [97485]={{476016,269255,"Spread incense"}},
    [98252]={{477150,271182,"Eye of Kilrogg guided to the road"}},
    [98067]={{476834,270418,"Cenarion Hold depths entrance"},{476835,270419,"Darnassus Bank"},{476836,270420,"Craftsman's Terrace Inn"},{476837,270421,"City Gate"}},
    [95316]={{472684,263806,"Vessel Workstation disrupted"},{472685,263808,"Disease Workstation disrupted"},{472686,263807,"Alchemy Workstation disrupted"},{472687,264352,"Slime Workstation disrupted"}},
    [95925]={{471744,263458,"Pillar of Assimilation"},{471746,263277,"The Achromatic Crystal"},{471870,263461,"The Western Gates"},{471871,263460,"The Regrowth Vestibule"},{471872,263462,"The Unearthed Stone Watcher"}},
    -- Exact 71139 passive counters. Mixed quests keep their separate native
    -- kill/item counters, including the boss objective in both Alcaz variants.
    [81885]={{448972,221838,"Complete the Ritual"}},
    [84414]={{452570,229037,"Send Orthas' Spirit On His Way"}},
    [89053]={{459589,239831,"See what Saria has to show you"}},
    [92015]={{463938,249845,"Skunks repelled"}},
    [92328]={{464410,251340,"Battery cables connected"},{475063,267917,"Left and right gears adjusted"}},
    [92528]={{464975,252078,"Learn about the cultists' plans"}},
    [92643]={{466639,255013,"Find the secluded house in Shen'dar Highlands"}},
    [92840]={{465667,253306,"Gather Data on Elemental Currents"}},
    [93404]={{466929,255638,"Woodwyrd extinguished"}},
    [95198]={{470485,260146,"Relieve Jaina's guard and eavesdrop"}},
    [95262]={{470213,264861,"Learn what became of Varian Wrynn"}},
    [95454]={{472990,264861,"Read the note on the ground"}},
    [96018]={{471842,263435,"Western pylon repaired"},{471843,263436,"Eastern pylon repaired"}},
    [97222]={{475500,268571,"Gatehouse Shipment delivered"}},
    [97292]={{475750,272513,"Hissing Serum administered"}},
    [98059]={{476843,270424,"Sealed Company Request delivered to Hillsbrad council"}},
    [98071]={{476846,270426,"Fallrook Varietal delivered to Dun Garok"}},
}
local scriptedCreditFields={"objectiveID","objectiveId","npcID","creatureID","monsterID","objectId","objectID"}
local function matchScriptedCreditSet(choices,objective,label)
    local localeOK=english()
    local caption=localeOK and cleanObjective(label)
    if caption then caption=caption:gsub("[%.!]+$","") end
    local labelChoice
    for _,choice in ipairs(choices) do
        if caption==choice[3]:lower() then labelChoice=choice;break end
    end
    for _,choice in ipairs(choices) do
        if not labelChoice or labelChoice==choice then
            local consistent,found=true,false
            for _,key in ipairs(scriptedCreditFields) do
                local v=objective[key]
                if not public(v,"nil") then
                    local wanted=(key=="objectiveID" or key=="objectiveId") and choice[1] or choice[2]
                    if not pos(v) or v~=wanted then consistent=false;break end
                    found=true
                end
            end
            if consistent and (found or labelChoice==choice) then return true,localeOK and choice[3] or nil end
        end
    end
    return false
end
function AT.IsScriptedQuestObjective(qid,objective,label)
    local choices=pos(qid) and scriptedCreditSets[qid]
    if choices then
        if not public(objective,"table") then return false end
        local kind=objective.type
        if not public(kind,"string") or (kind~="monster" and kind~="kill" and kind~="event") then return false end
        return matchScriptedCreditSet(choices,objective,label)
    end
    local expected=pos(qid) and scriptedObjectives[qid]
    if not expected or not public(objective,"table") then return false end
    local kind=objective.type
    if not public(kind,"string") or (kind~="monster" and kind~="kill" and kind~="event") then return false end
    local found=false
    for _,key in ipairs({"objectiveID","objectiveId","npcID","creatureID","monsterID","objectId","objectID"}) do
        local v=objective[key]
        if not public(v,"nil") then
            local wanted=(key=="objectiveID" or key=="objectiveId") and expected[1] or expected[2]
            if not pos(v) or v~=wanted then return false end
            found=true
        end
    end
    local localeOK=english()
    local name=localeOK and cleanObjective(label)
    local caption=expected[3]:lower():gsub("[%.!]+$","")
    if found or name and name:gsub("[%.!]+$","")==caption then return true,localeOK and expected[3] or nil end
    return false
end
local npcPrefixes={"find","found","locate","located","seek out","meet","speak to","speak with","talk to","talk with","report to","return to","rescue","free","escort","protect","aid","help","interact with","check on"}
local npcSuffixes={"found","located","met","spoken to","talked to","reported to","rescued","freed","escorted","protected","helped","aided","interacted with","checked on"}
-- Patience awards these reports through dialogue, not kills or a vendor.
-- Exact current 71139 objective/item pairs and the three named Forever actors.
local reportSources={[99141]={
    {479429,286200,"dillinger's report",1496},
    {479430,286201,"kristof's report",251001},
    {479431,286202,"gordo's report",10666},
},[6543]={
    {383641,16764,"warsong scout update",12862},
    {383642,16763,"warsong runner update",12863},
    {383643,16765,"warsong outrider update",12864},
},[95036]={
    -- Forever 71139 explicitly instructs speaking to Trevan Rol for the note.
    -- Keep this exact one-item dialogue separate from the other three materials.
    {469963,267454,"collect the note from trevan",248840,"exact",1},
},[2944]={
    -- Exact Forever snapshot output; keep the supplied camera and the target separate.
    -- https://www.wowhead.com/forever/quest=2944/the-super-snapper-fx
    {382300,9330,"snapshot of gammerita",7977,"photo"},
},[93176]={
    -- Current Forever objective cache (Efficient Games, CC BY 4.0) and
    -- observed capture: https://www.wowhead.com/forever/quest=93176/my-little-friends
    {466283,213566,"arbor tarantula specimen",217588,"capture"},
    {466284,213568,"hay weevil specimen",217589,"capture"},
    {466285,213567,"flesh picker specimen",217590,"capture"},
}}
function AT.HasQuestDialogueItems(qid) return pos(qid) and reportSources[qid]~=nil end
local function reportNPC(qid,objective,label)
    local sources=reportSources[qid]
    if not public(objective.finished,"boolean") or objective.finished then return end
    local cleaned=cleanObjective(label)
    local namedItem
    for _,r in ipairs(sources) do if cleaned==r[3] then namedItem=r[2] end end
    for _,r in ipairs(sources) do
        local matches=cleaned==r[3]
        local mismatch=false
        for _,field in ipairs({"objectiveID","objectiveId","itemID","itemId","objectID","objectId"}) do
            local v=objective[field]
            if not public(v,"nil") then
                local wanted=(field=="objectiveID" or field=="objectiveId") and r[1] or r[2]
                if not pos(v) or v~=wanted then mismatch=true;break end
                matches=true
            end
        end
        if r[6] then
            local required=objective.numRequired
            local count=public(label,"string") and tonumber(label:match("%d+%s*/%s*(%d+)"))
            if not public(required,"nil") and (not pos(required) or required~=r[6])
                or count and count~=r[6]
                or not count and not pos(required) and not pos(objective.objectiveID) and not pos(objective.objectiveId)
                then mismatch=true end
        end
        if matches and not mismatch and (not namedItem or namedItem==r[2])
            and (not r[5] or cleaned==r[3]) then
            local npc=mob(r[4])
            if npc then return npc[1],r[4],npc[5],r[5] or "exact" end
        end
    end
end
local windHollowCombatCaption="wind hollow freed"
local aameliaFollowCaption="follow aamelia and make your final stand"
local function isStandingOurGroundPhase(objective,label,objectiveID,objectID,caption,finished)
    if not public(objective,"table") or not public(objective.type,"string") or objective.type~="monster"
        or not public(objective.finished,"boolean") or objective.finished~=finished or cleanObjective(label)~=caption then return end
    for _,k in ipairs({"objectiveID","objectiveId"}) do
        local v=objective[k]
        if not public(v,"nil") and (not pos(v) or v~=objectiveID) then return end
    end
    for _,k in ipairs({"objectID","objectId","npcID","creatureID","monsterID"}) do
        local v=objective[k]
        if not public(v,"nil") and (not pos(v) or v~=objectID) then return end
    end
    return true
end
-- Do not infer the escort phase from row order or the final credit actor.
function AT.GetStandingOurGroundGuidePhase(objectives)
    if not english() or not public(objectives,"table") then return end
    local readiness,follow
    for _,o in ipairs(objectives) do
        if not public(o,"table") then return end
        local exactID=public(o.objectiveID,"number") and o.objectiveID
            or public(o.objectiveId,"number") and o.objectiveId
        if exactID==474454 then
            if readiness then return end
            readiness=o
        elseif exactID==465421 then
            if follow then return end
            follow=o
        end
    end
    if not readiness or not follow
        or not isStandingOurGroundPhase(follow,follow.text,465421,252863,aameliaFollowCaption,false)
        or not public(follow.numRequired,"number") or follow.numRequired~=1
        or not public(follow.numFulfilled,"number") or follow.numFulfilled~=0
        or not public(readiness.numRequired,"number") or readiness.numRequired~=1
        or not public(readiness.numFulfilled,"number") then return end
    local done=readiness.numFulfilled==1
    if readiness.numFulfilled~=0 and not done then return end
    if not isStandingOurGroundPhase(readiness,readiness.text,474454,252800,"speak with aamelia windfield",done) then return end
    return done and "follow" or "talk"
end
-- Exact native 71139 criterion-to-trainer bindings. The criterion object
-- is not a creature and none of these portraits is a combat target.
local criteriaTrainers={
    [97074]={475024,231896,4753,"learn: apprentice riding"}, -- Jartsam, trainer gossip #98352
    [96655]={473835,227879,3191,"learn cooking from cook torka in razor hill"},
    [96661]={473847,227886,3067,"learn cooking from pyall silentstride in bloodhoof village"},
}
-- Exact beginner cooking and riding criteria matched to the named trainer
-- in current Forever b71346 quest prose (Efficient Games, CC BY 4.0).
-- The criterion-tree subject is not a unit. Only the named trainer from
-- the independently recorded service/creature identity can be selected.
local currentCriteriaTrainers={
    [96626]={"Camping 101: Cooking",0,"55155555b1354c4d",1,473779,227802,1,"learn cooking from tomas in goldshire",1430,"Tomas",1293},
    [96629]={"Camping 101: Cooking",0,"55155555b1354c4d",1,473781,227854,0,"learn cooking from gremlock pilsnor in kharanos",1699,"Gremlock Pilsnor",3435},
    [96634]={"Camping 101: Cooking",0,"55155555b1354c4d",1,473804,227868,1,"learn cooking from zarrin in dolanaar",6286,"Zarrin",0},
    [96646]={"Camping 101: Cooking",0,"ffffffffffffffff",0,473818,227877,0,"learn cooking from zerril softbreeze in shen'dar village",251905,"Zerril Softbreeze",137343},
    [96658]={"Camping 101: Cooking",0,"aa2aaaaa4e0ab3b2",2,473843,227884,1,"learn cooking from william pickman in brill",265944,"William Pickman",144675},
    [97018]={"Learning to Ride",1,"0000000000000004",1,474788,231888,0,"learn: apprentice riding",4772,"Ultham Ironhorn",3410},
    [97170]={"Learning to Ride",12,"0000000000000001",1,475266,231898,0,"learn: apprentice riding",4732,"Randal Hunter",3274},
    [97188]={"Learning to Ride",1,"0000000000000040",1,475341,231900,0,"learn: apprentice riding",7954,"Binjy Featherwhistle",7038},
    [97194]={"Learning to Ride",1637,"0000000000000002",2,475349,231902,0,"learn: apprentice riding",4752,"Kildar",4464},
    [97200]={"Learning to Ride",1637,"0000000000000080",2,475358,231904,0,"learn: apprentice riding",7953,"Xar'Ti",7040},
    [97203]={"Learning to Ride",85,"0000000000000010",2,475372,231906,0,"learn: apprentice riding",4773,"Velma Warnam",3945},
    [97204]={"Learning to Ride",215,"0000000000000020",2,475374,231908,0,"learn: apprentice riding",3690,"Kar Stormsinger",4298},
    [97205]={"Learning to Ride",16593,"0000000300000000",0,475376,231910,0,"learn: apprentice riding",265756,"Genn Fairweather",144629},
    [99201]={"Swift as the Wind",1637,"0000000000000080",2,479615,234945,1,"learn: journeyman riding",7953,"Xar'Ti",7040},
    [99202]={"Swift as the Wind",215,"0000000000000020",2,479617,234949,1,"learn: journeyman riding",3690,"Kar Stormsinger",4298},
    [99203]={"Swift as the Wind",16593,"0000000300000000",0,479618,234953,1,"learn: journeyman riding",265756,"Genn Fairweather",144629},
    [99204]={"Swift as the Wind",1637,"0000000000000002",2,479619,234957,1,"learn: journeyman riding",4752,"Kildar",4464},
    [99205]={"Swift as the Wind",1657,"0000000000000008",1,479620,234961,1,"learn: journeyman riding",4753,"Jartsam",5070},
    [99206]={"Swift as the Wind",12,"0000000000000001",1,479621,234965,1,"learn: journeyman riding",4732,"Randal Hunter",3274},
    [99207]={"Swift as the Wind",1,"0000000000000040",1,479622,234969,1,"learn: journeyman riding",7954,"Binjy Featherwhistle",7038},
    [99208]={"Swift as the Wind",85,"0000000000000010",2,479623,234973,1,"learn: journeyman riding",4773,"Velma Warnam",3945},
    [99209]={"Swift as the Wind",1,"0000000000000004",1,479624,234977,1,"learn: journeyman riding",4772,"Ultham Ironhorn",3410},
}
local function currentTrainer(p,qid,objective,label,list)
    if not public(list,"table") or next(list)~=1 or next(list,1)~=nil or list[1]~=objective
        or not public(objective.finished,"boolean") or objective.finished
        or not public(objective.numFulfilled,"number") or objective.numFulfilled~=0
        or not public(objective.numRequired,"number") or objective.numRequired~=1
        or not public(label,"string") or #label>180 or cleanObjective(label)~=p[8] then return end
    local caption=label:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    local a,b=caption:match("(%d+)%s*/%s*(%d+)")
    if a and (tonumber(a)~=0 or tonumber(b)~=1) then return end
    local aliases={
        {p[5],"objectiveID","objectiveId"},
        {p[6],"objectID","objectId","criteriaTreeID","criteriaTreeId"},
        {p[7],"storageIndex","objectiveStorageIndex"},
        {14,"objectiveType","typeId","typeID"},
        {qid,"questID","questId"},
        {p[9],"npcID","npcId","creatureID","creatureId","monsterID","monsterId"},
    }
    for _,f in ipairs(aliases) do
        for i=2,#f do
            local v=objective[f[i]]
            if not public(v,"nil") and (not public(v,"number") or v~=f[1]) then return end
        end
    end
    for _,key in ipairs({"itemID","itemId","worldObjectID","worldObjectId","gameObjectID","gameObjectId",
        "areaTriggerID","areaTriggerId","spellID","spellId"}) do
        if not public(objective[key],"nil") then return end
    end
    if type(GetBuildInfo)~="function" then return end
    local ok,version,build=pcall(GetBuildInfo)
    if not ok or not public(version,"string") or version~="1.60.1"
        or not (public(build,"number") or public(build,"string")) or tonumber(build)~=71346 then return end
    local Q=C_QuestLog
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not def or def[9]~=p[1] or def[3]~=p[2] or def[5]~=p[3]
        or not Q or value(Q.IsOnQuest,qid)~=true or value(Q.GetTitleForQuestID,qid)~=p[1]
        or value(Q.ReadyForTurnIn,qid)~=false then return end
    local idx=value(Q.GetLogIndexForQuestID,qid)
    local info=pos(idx) and value(Q.GetInfo,idx)
    if not public(info,"table") or not pos(info.questID) or info.questID~=qid
        or not public(info.title,"string") or info.title~=p[1] then return end
    for _,key in ipairs({"isComplete","isHidden","isHeader"}) do
        local v=info[key]
        if not public(v,"nil") and not (public(v,"boolean") and not v
            or key=="isComplete" and public(v,"number") and v==0) then return end
    end
    for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","IsComplete","IsQuestFlaggedCompleted"}) do
        local f=Q[key]
        if type(f)=="function" then
            local ok,v=pcall(f,qid)
            if not ok or not (public(v,"nil") or public(v,"boolean") and not v
                or public(v,"number") and v==0) then return end
        elseif f~=nil then return end
    end
    local faction=value(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side or p[4]~=0 and side~=p[4] then return end
    if p[3]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
            or value(AT.QuestCatalogRaceAllows,p[3],race,side)~=true then return end
    end
    local trainer=mob(p[9])
    if trainer and normalize(trainer[1])~=normalize(p[10]) then return end
    -- A missing certified model gets the existing generic portrait, not
    -- another creature's art. No macro or training purchase is created.
    return p[10],p[9],trainer and trainer[5] or (pos(p[11]) and p[11] or nil),"exact",true
end
-- TalkTo completion can advance its native counter before the finished bit.
-- Accept the original counted or countless unfinished contact, but do not
-- show or bind one whose exact counter is full or contradicts the log label.
local function rankTalkObjectivePending(o,label)
    if not public(o.finished,"boolean") or o.finished or not public(label,"string") then return end
    local have,need=o.numFulfilled,o.numRequired
    if not (public(have,"nil") or public(have,"number") and have>=0 and have<math.huge and have%1==0)
        or not (public(need,"nil") or pos(need)) then return end
    local raw=label:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    local h,n=raw:match("^%s*(%d+)%s*/%s*(%d+)[%s:]+")
    local endHave,endNeed=raw:match("[%s:(](%d+)%s*/%s*(%d+)%)?%s*$")
    if h and endHave and (tonumber(h)~=tonumber(endHave) or tonumber(n)~=tonumber(endNeed)) then return end
    h,n=h or endHave,n or endNeed
    if h then
        h,n=tonumber(h),tonumber(n)
        if not (h and h<math.huge and pos(n)) or have and have~=h or need and need~=n then return end
        have,need=have or h,need or n
    end
    return not (have and need and have>=need)
end

local signedRankContact
function AT.GetRankQuestObjectiveNPC(qid,objective,label,objectives)
    if signedRankContact then
        local claimed,name,npc,display=signedRankContact(qid,objective,label,objectives)
        if claimed then
            if name then return name,npc,display,"exact" end
            return
        end
    end
    if public(objective,"table") and public(objective.type,"string") and objective.type=="talkTo"
        and not rankTalkObjectivePending(objective,label) then return end
    return AT.GetQuestObjectiveNPC(qid,objective,label,objectives)
end

function AT.GetQuestObjectiveNPC(qid,objective,label,objectives)
    -- Exact dialogue counters retain the verified interaction portraits;
    -- the normal exact-data matcher below still checks their identity.
    if qid~=92679 and qid~=93737 and AT.IsScriptedQuestObjective(qid,objective,label) then return end
    local locale=GetLocale and GetLocale()
    if (locale~="enUS" and locale~="enGB") or not pos(qid) or not public(objective,"table") then return end
    local kind=objective.type
    if not public(kind,"string") then return end
    if reportSources[qid] and kind=="item" then return reportNPC(qid,objective,label) end
    if qid==79492 then
        -- The Alliance rescue variant shares Metzen, not a kill credit. Its
        -- supported build and exact active scene are already verified there.
        if kind~="monster" or not AT.GetRankQuestManualSceneHint
            or not value(AT.GetRankQuestManualSceneHint,qid,objective) then return end
        local metzen=mob(15664)
        if metzen and metzen[1]=="Metzen the Reindeer" then return metzen[1],15664,metzen[5],"exact" end
        return
    end
    if qid==92693 and cleanObjective(label)==aameliaFollowCaption then
        -- 71139: #474454 is Aamelia's readiness dialogue, then #465421
        -- credits Ferauu but directs the player to follow Aamelia #252800.
        if not isStandingOurGroundPhase(objective,label,465421,252863,aameliaFollowCaption,false)
            or not public(objectives,"table") then return end
        for _,prior in ipairs(objectives) do
            if public(prior,"table") and isStandingOurGroundPhase(prior,prior.text,474454,252800,"speak with aamelia windfield",true) then
                local unit=mob(252800)
                if unit then return unit[1],252800,unit[5],"exact" end
                return
            end
        end
        return
    end
    local trainer=currentCriteriaTrainers[qid]
    if trainer and kind=="criteriaTree" then return currentTrainer(trainer,qid,objective,label,objectives) end
    local binding=criteriaTrainers[qid]
    if binding and kind=="criteriaTree" then
        if cleanObjective(label)~=binding[4] or not public(objective.finished,"boolean") or objective.finished then return end
        if qid~=97074 then
            local required=objective.numRequired
            if not public(required,"nil") and (not pos(required) or required~=1) then return end
            local caption=label:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
            local leading=caption:match("^%s*%d+%s*/%s*(%d+)[%s:]+")
            local trailing=caption:match("[%s:(]*%d+%s*/%s*(%d+)%)?%s*$")
            if leading and tonumber(leading)~=1 or trailing and tonumber(trailing)~=1 then return end
        end
        for _,k in ipairs({"objectiveID","objectiveId"}) do
            local v=objective[k]
            if not public(v,"nil") and (not pos(v) or v~=binding[1]) then return end
        end
        for _,k in ipairs({"objectID","objectId","criteriaTreeID","criteriaTreeId"}) do
            local v=objective[k]
            if not public(v,"nil") and (not pos(v) or v~=binding[2]) then return end
        end
        for _,k in ipairs({"npcID","creatureID","monsterID"}) do
            local v=objective[k]
            if not public(v,"nil") and (not pos(v) or v~=binding[3]) then return end
        end
        local trainer=mob(binding[3])
        if trainer then return trainer[1],binding[3],trainer[5],"exact" end
        return
    end
    if not npcObjectiveKinds[kind] then return end
    local line=cleanObjective(label)
    if not line or line=="" then return end
    line=line:gsub("[%.!]+$","")
    -- This exact caption says "freed", but the native quest requires a kill.
    if qid==93172 and line==windHollowCombatCaption then return end
    -- The client often gives only a role or story phrase (e.g. “the
    -- Innkeeper”) rather than the creature's exact target name.
    local facts=AT.NQTDB and AT.NQTDB.ExactInteractionObjectives
    local rawID=objective.objectiveID
    if public(rawID,"nil") then rawID=objective.objectiveId end
    for _,fact in ipairs(facts and facts[qid] or {}) do
        local exact=normalize(fact[3]):gsub("[%.!]+$","")
        if exact==line then
            if not public(rawID,"nil") and (not pos(rawID) or rawID~=fact[1]) then return end
            if fact[6]=="object" then
                for _,field in ipairs({"objectID","objectId"}) do
                    local v=objective[field]
                    if not public(v,"nil") and (not pos(v) or v~=fact[4]) then return end
                end
            end
            for _,field in ipairs({"npcID","creatureID","monsterID"}) do
                local v=objective[field]
                if not public(v,"nil") and (not pos(v) or (v~=fact[2] and v~=fact[4])) then return end
            end
            local row=mob(fact[2])
            if row then return row[1],fact[2],row[5],fact[5] end
            return
        end
    end
    local subject
    for _,verb in ipairs(npcSuffixes) do
        subject=line:match("^(.+) +"..verb.."$")
        if subject then break end
    end
    if not subject then
        for _,verb in ipairs(npcPrefixes) do
            subject=line:match("^"..verb.." +(.+)$")
            if subject then break end
        end
    end
    if not subject then return end
    local explicit
    for _,field in ipairs({"npcID","creatureID","monsterID"}) do
        local v=objective[field]
        if pos(v) then explicit=v;break end
    end
    local function resolve(wanted)
        local override=npcObjectiveOverrides[qid]
        local exact=override and override[wanted]
        local id=explicit or exact or indexed(wanted)
        if exact and explicit and exact~=explicit then return end
        local row=id and mob(id)
        if row and normalize(row[1])==wanted then return row[1],id,row[5] end
    end
    local name,id,display=resolve(subject)
    if name then return name,id,display end
    for _,prep in ipairs({" within "," at "," in "," near "," to "}) do
        local bare=subject:match("^(.+)"..prep..".+$")
        if bare then
            local n,i,d=resolve(bare)
            if n then return n,i,d end
        end
    end
end
-- Some monster counters credit a proxy (a spirit or a whole encounter),
-- not the living enemy the player should target. Exact Forever quest-cache
-- and item-use witnesses, Efficient Games CC BY 4.0:
-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/62b0bbc6786fb719ace03c57b39f3255e908f06f/data/wowf
local combatSources={
    -- Both field-rescue quests explicitly source their cage keys from Twilight Champions.
    [94748]={469111,272737,"rog'mar scout rescued",{256799}},
    [94888]={469299,272737,"farholde scouts rescued",{256799}},
    -- The Forever tincture instructions require weakening either of these two named beasts.
    [86812]={457452,236987,"satyrweed tincture tested",{8761,6378}},
    -- Both Forever quest pages link the story label directly to encounter boss Blazeroar (255702).
    [95262]={470212,255702,"explore alcaz prison",{255702}},
    [95454]={472986,255702,"find varian wrynn",{255702}},
    -- Current quest instructions name the three live mobs that release spirits.
    [5211]={382881,11064,"darrowshire spirits freed",{8530,8531,8532}},
    -- Bramble #10699: five advancing casts on #5307/#5308 in builds 70938/71091.
    [3520]={382468,8612,"screecher spirits collected",{5307,5308}},
    -- The cached quest orders players to slay Theldren in the Ring of Law.
    [9015]={381116,16166,"theldren's team defeated",{16059}},
    -- Summoned hostile encountered before the seed is planted; the counter
    -- represents the seed action, not credit for a personal killing blow.
    [92959]={475157,268220,"seed planted in sunderbark's remains",{248709}},
    -- Native instructions explicitly say to kill Skyhoppers in Valanaar.
    -- Both observed Forever Skyhoppers use the same name and display.
    [93949]={468000,257066,"enchanted skyhopper exterminated",{251314,251727}},
    -- The public Forever quest objective's linked targets (not creature
    -- names inferred from the zone): https://www.wowhead.com/forever/quest=96060/tempered-expectations
    [96060]={471880,263491,"shen'dralas wildlife slain with the blade",{255174,255207,263681}},
}
-- These nonstandard combat counters keep their real objective text instead of using a slain label.
local combatBranches={
    -- 71139: eliminate the upstream contaminant, Krek #263615.
    [96085]={["contaminant eliminated"]={472122,263615,"contaminant eliminated",{263615},"strictMonster"}},
    -- 71139 native exact objective IDs and one portrait per named Southwind spirit.
    [1125]={
        ["tortured druid"]={381245,12178,"tortured druid",{12178}},
        ["tortured druid slain"]={381245,12178,"tortured druid slain",{12178}},
        ["tortured sentinel"]={381246,12179,"tortured sentinel",{12179}},
        ["tortured sentinel slain"]={381246,12179,"tortured sentinel slain",{12179}},
    },
    -- 71139 instructions and combat observations both confirm this is a hostile kill.
    [93172]={[windHollowCombatCaption]={466278,251676,windHollowCombatCaption,{251676}}},
    -- Katerina is the fight required to reach Folkar; the commander is not a hostile target.
    -- https://www.method.gg/wow-forever/full-quest-guide-for-alcaz-prison-in-wow-forever-how-to-get-complete-all-quests
    [95309]={["find commander folkar"]={472860,257016,"find commander folkar",{257016}}},
    -- Assist Walton credits Terry Longdrink; Walton is not a combat target.
    -- https://www.wowhead.com/forever/quest=95508/unwelcome-guests
    [95508]={["assist walton"]={470749,261367,"assist walton",{261367}}},
    -- The portal tool summons a real guardian; retain the portal usage objective.
    [5581]={["portals banished"]={383165,11937,"portals banished",{11937}}},
    -- In both faction variants, using the prepared vial forces out the scion.
    [7029]={["vylestem vines healed"]={383835,13696,"vylestem vines healed",{13696}}},
    [7041]={["vylestem vines healed"]={383899,13696,"vylestem vines healed",{13696}}},
    -- Each guardian caption refers to one separately summoned hostile avatar.
    [81924]={
        ["guardian of feralas"]={449002,221935,"guardian of feralas",{221935}},
        ["guardian of the hinterlands"]={449003,221933,"guardian of the hinterlands",{221933}},
    },
    [2681]={
        ["servants of razelikh freed"]={382016,7668,"servants of razelikh freed",{7668}},
        ["servants of grol freed"]={382017,7669,"servants of grol freed",{7669}},
        ["servants of allistarj freed"]={382018,7670,"servants of allistarj freed",{7670}},
        ["servants of sevine freed"]={382019,7671,"servants of sevine freed",{7671}},
    },
}
function AT.GetQuestCombatSources(qid,objective,label)
    if AT.IsScriptedQuestObjective(qid,objective,label) then return end
    if AT.GetRankQuestManualSceneHint and value(AT.GetRankQuestManualSceneHint,qid,objective) then return end
    if not english() or not pos(qid) or not public(objective,"table") then return end

    local kind=objective.type
    if not public(kind,"string") or (kind~="monster" and kind~="kill" and kind~="event") then return end
    local line=cleanObjective(label)
    line=line and line:gsub("[%.!]+$","")
    local r=combatSources[qid] or combatBranches[qid] and combatBranches[qid][line]
    if not r or line~=r[3] then return end
    if AT.GetExactOutdoorQuestMobRows then
        local exact,owned=AT.GetExactOutdoorQuestMobRows(qid,objective,label)
        if owned and not exact then return end
    end
    -- This exact observed counter uses its native object field as the
    -- creature identity. Older branches retain their original checks.
    if qid==1125 then
        local need=objective.numRequired
        if kind=="event" or (not public(need,"nil") and (not public(need,"number") or need~=8)) then return end
    end
    if r[5]=="strictMonster" and (kind=="event" or public(objective.finished,"boolean") and objective.finished) then return end
    if qid==93172 or qid==1125 or r[5]=="strictMonster" then
        for _,k in ipairs({"objectId","objectID"}) do
            local v=objective[k]
            if not public(v,"nil") and (not pos(v) or v~=r[2]) then return end
        end
    end
    for _,k in ipairs({"objectiveID","objectiveId","npcID","creatureID","monsterID"}) do
        local v=objective[k]
        local want=(k=="objectiveID" or k=="objectiveId") and r[1] or r[2]
        if not public(v,"nil") and (not pos(v) or v~=want) then return end
    end
    local names,ids={},{}
    for _,id in ipairs(r[4]) do
        local row=mob(id)
        if row then
            local name=row[1]
            if ids[name]==nil then
                names[#names+1]=name
                ids[name]=id
            else
                -- A name-based macro can intentionally cover equivalent
                -- targets, but don't claim a specific ID for that name.
                ids[name]=false
            end
        end
    end
    if #names>0 then return names,ids end
end

-- Native 71139 Nightmare Incursion: exact quest/objective/NPC identity and
-- official objective names. Model IDs are intentionally absent; use the
-- ordinary generic targeting icon unless a verified live portrait is present.
local incursionTargets={
    -- Exact Forever NPC template names are independently checked against
    -- the quest-catalog records, not assigned by text order or amount.
    [81730]={{"Nightmare Runner",221171,448713,10},{"Nightmare Weaver",221172,448714,10}},
    [81731]={{"Deranged Ogre",221174,448715,3},{"Demented Fire Weaver",221175,448716,3}},
    [81768]={{"Dreamfire Hellcaller",221262,448801,10},{"Dreamfire Betrayer",221261,448802,10}},
    [81770]={{"Wyrmkin Nightstalker",221259,448804,3},{"Terror Whelp",221260,448805,10}},
    [81838]={{"Doomkin",221333,448878,1}},
    [81855]={{"Lost Daughter",221375,448899,10},{"Vengeful Son",221377,448900,10}},
    [81856]={{"Dreamspring Roguefeather",221370,448901,10},{"Dreamspring Stormcaller",221371,448902,10}},
    [81857]={{"Frenzied Whelp",221369,448903,10},{"Wyrmkin Berserker",221367,448904,3}},
    [81871]={{"Slirena",221391,448931,1}},
    [81732]={{"Wyrmkin Terrorwalker",221200,448717,3},{"Nightterror Whelp",221176,448718,10}},
    [81742]={{"Ylanthrius",221204,448730,1}},
    [81743]={{"Vvarc'zul",221206,448731,1}},
    [81744]={{"Amokarok",221207,448736,1}},
    [81769]={{"Vengeful Ancient",221263,448803,7}},
    [81780]={{"Larsera",221265,448815,1}},
    [81781]={{"Zalius",221266,448816,1}},
    [81782]={{"Shredder 9000",221267,448817,1}},
    [81786]={{"Fallen Moonkin",221330,448821,20}},
    [81787]={{"Dreamwater Visejaw",221328,448822,20}},
    [81788]={{"Wrath Whelp",221326,448823,10},{"Wyrmkin Starhunter",221325,448824,3}},
    [81837]={{"Florius",221331,448877,1}},
    [81839]={{"Ghamoo-Raja",221334,448882,1}},
    [81868]={{"Tyrannikus",221393,448927,1}},
    [81870]={{"Alondrius",221389,448930,1}},
}
-- Native quest-cache identities: Efficient Games (CC BY 4.0), builds
-- 71139 / 71309 / 71346. Independently checked NPC records by exact ID.
-- A cached mission does not prove it is currently offered or in phase.
-- These rows are used only for a character's held, unfinished objective.
local incursionTargetProof={
    [81730]={71309,"Duskwood Mission I: Defeat Worgen"},
    [81731]={71139,"Duskwood Mission II: Defeat Ogres"},
    [81768]={71139,"Ashenvale Mission I: Defeat Satyrs"},
    [81770]={71309,"Ashenvale Mission III: Defeat Dragonkin"},
    [81838]={71139,"Hinterlands Mission XIV: Defeat Doomkin"},
    [81855]={71139,"Feralas Mission I: Defeat Children of Cenarius"},
    [81856]={71139,"Feralas Mission II: Defeat Harpies"},
    [81857]={71309,"Feralas Mission III: Defeat Dragonkin"},
    [81871]={71309,"Feralas Mission XV: Defeat Slirena"},
}
local function incursionProvenKill(qid,proof,objective,label,line)
    if AT.db and (AT.db.enabled==false or AT.db.questHUDEnabled==false) then return end
    if type(GetBuildInfo)~="function" then return end
    local ok,version,raw=pcall(GetBuildInfo)
    local build=ok and (public(raw,"string") or public(raw,"number")) and tonumber(raw)
    if not public(version,"string") or version~="1.60.1" or not pos(build)
        or (build~=71139 and build~=71309 and build~=71346) or build<proof[1] then return end
    local q=C_QuestLog
    if not q or value(q.IsOnQuest,qid)~=true or value(q.GetTitleForQuestID,qid)~=proof[2]
        or value(q.IsFailed,qid)==true or value(q.IsQuestDisabledForSession,qid)==true
        or value(q.ReadyForTurnIn,qid)==true then return end
    local have,need=objective.numFulfilled,objective.numRequired
    if not public(objective.finished,"boolean") or objective.finished
        or not public(have,"number") or have%1~=0 or have<0 or not pos(need) or have>=need then return end
    local a,b=label:match("^%s*(%d+)%s*/%s*(%d+)[%s:]+")
    local x,y=label:match("(%d+)%s*/%s*(%d+)%)?%s*$")
    if a and (tonumber(a)~=have or tonumber(b)~=need)
        or x and (tonumber(x)~=have or tonumber(y)~=need) then return end
    for _,field in ipairs({"objectiveType","typeID","typeId"}) do
        local v=objective[field]
        if not public(v,"nil") and (not public(v,"number") or v~=0) then return end
    end
    for _,field in ipairs({"itemID","itemId","gameObjectID","gameObjectId","spellID","spellId",
        "areaTriggerID","areaTriggerId","criteriaTreeID","criteriaTreeId"}) do
        if not public(objective[field],"nil") then return end
    end
    local subject=killSubject(line) or line
    local generic=line=="monsters slain" or line=="enemies slain"
    for _,r in ipairs(incursionTargets[qid]) do
        local name,npc,oid,amount=r[1],r[2],r[3],r[4]
        if amount==need and (matches(name,subject) or generic) then
            local exact,consistent=false,true
            for _,field in ipairs({"objectiveID","objectiveId","npcID","npcId","creatureID","creatureId",
                "monsterID","monsterId","objectID","objectId"}) do
                local v=objective[field]
                local want=(field=="objectiveID" or field=="objectiveId") and oid or npc
                if not public(v,"nil") then
                    if not pos(v) or v~=want then consistent=false;break end
                    exact=true
                end
            end
            if consistent and (not generic or exact) then return name,npc end
        end
    end
end
local function incursionKill(targets,objective,line)
    local subject=killSubject(line) or line
    local function agrees(key,wanted)
        local supplied=objective[key]
        return public(supplied,"nil") or pos(supplied) and supplied==wanted
    end
    for _,r in ipairs(targets) do
        local name,npc,oid,amount=r[1],r[2],r[3],r[4]
        local named=matches(name,subject)
        local identified=pos(objective.objectiveID) or pos(objective.npcID)
            or pos(objective.creatureID) or pos(objective.monsterID)
        if (named or identified and (line=="monsters slain" or line=="enemies slain"))
            and agrees("npcID",npc) and agrees("creatureID",npc)
            and agrees("monsterID",npc) and agrees("objectiveID",oid)
            and agrees("numRequired",amount)
            and (named or objective.npcID==npc or objective.creatureID==npc
                or objective.monsterID==npc or objective.objectiveID==oid) then
            return name,npc
        end
    end
end

function AT.GetQuestKillMobName(qid,objective,label)
    if AT.IsScriptedQuestObjective(qid,objective,label) then return end
    if AT.GetRankQuestManualSceneHint and value(AT.GetRankQuestManualSceneHint,qid,objective) then return end
    if not english() or not pos(qid) or not public(objective,"table") then return end
    local kind=objective.type
    if not public(kind,"string") or (kind~="monster" and kind~="kill") then return end
    local line=cleanObjective(label)
    if not line or line=="" then return end
    if AT.GetExactOutdoorQuestMobRows then
        local rows,owned,build=AT.GetExactOutdoorQuestMobRows(qid,objective,label)
        if rows or owned then
            local names,ids=AT.GetExactOutdoorQuestMobLabels(rows,build)
            local name=names and names[1]
            return name,name and ids[name]
        end
    end
    if qid==92693 and line==aameliaFollowCaption then return end
    local proof=incursionTargetProof[qid]
    if proof then return incursionProvenKill(qid,proof,objective,label,line) end
    local incursion=incursionTargets[qid]
    if incursion then return incursionKill(incursion,objective,line) end
    -- A monster-shaped dialogue/capture counter is not a combat target.
    -- Reject its exact quest-scoped caption even when supplied identity
    -- disagrees with the interaction record instead of falling back to kill.
    local interactions=AT.NQTDB and AT.NQTDB.ExactInteractionObjectives
    local caption=line:gsub("[%.!]+$","")
    local branch=combatBranches[qid] and combatBranches[qid][caption]
    -- A strict native combat branch owns this caption, including rejected IDs.
    if branch and branch[5]=="strictMonster" then
        local names,ids=AT.GetQuestCombatSources(qid,objective,label)
        local name=names and names[1]
        return name,name and ids[name]
    end
    for _,r in ipairs(interactions and interactions[qid] or {}) do
        if caption==normalize(r[3]):gsub("[%.!]+$","") then return end
    end
    for _,verb in ipairs(npcPrefixes) do if line:find(verb.." ",1,true)==1 then return end end
    for _,verb in ipairs(npcSuffixes) do
        if line:match(" "..verb.."[%.!]?$") then return end
    end
    local data=AT.QuestMobData
    local subject=killSubject(line) or (kind=="kill" and line)
    local exact=data and data.killLabels[qid] and data.killLabels[qid][line]
    if exact then
        -- Quest-scoped labels can abbreviate a creature's full name.
        -- Accept the mapping only when every supplied identity agrees.
        for _,key in ipairs({"npcID","creatureID","monsterID"}) do
            local candidate=objective[key]
            if not public(candidate,"nil") and (not pos(candidate) or candidate~=exact) then return end
        end
        local e=mob(exact)
        return e and e[1],e and exact
    end
    -- Generic kill objectives require the supplied live creature aliases
    -- to agree. Quest-scoped proxy and interaction handling above is separate.
    local identity
    for _,key in ipairs({"npcID","creatureID","monsterID"}) do
        local candidate=objective[key]
        if pos(candidate) then
            if identity and identity~=candidate then return end
            identity=candidate
        end
    end
    for _,key in ipairs({"npcID","creatureID","monsterID"}) do
        local candidate=objective[key]
        if pos(candidate) then
            local e=mob(candidate)
            if subject then
                if e and matches(e[1],subject) then return e[1],candidate end
                return
            end
            local catalog=AT.ForeverLevelGuideQuests
            local quest=catalog and catalog[qid]
            for _,o in ipairs(quest and quest[10] or {}) do
                if o[1]==1 and o[2]==candidate and e then return e[1],candidate end
            end
            break
        end
    end
    -- Some live monster objectives give only a creature name and count.
    -- Resolve those labels against this quest's exact listed targets only.
    local bare=not subject
    subject=subject or line
    local names=not bare and data and data.questMobs[qid]
    local found,foundID,conflict
    for _,id in ipairs(names or {}) do
        local e=mob(id)
        if e and matches(e[1],subject) then
            if found and found~=e[1] then return end
            if foundID and foundID~=id then conflict=true end
            found,foundID=e[1],id
        end
    end
    if found and not conflict then return found,foundID end
    -- The exported Forever objectives name the precise target IDs even if
    -- the older label index has no entry for this quest.
    local live=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local checked={}
    local named,resolved,ambiguous
    for _,o in ipairs(live and live[10] or {}) do
        local npc=o[2]
        if o[1]==1 and pos(npc) and not checked[npc] then
            checked[npc]=true
            local e=mob(npc)
            if e and matches(e[1],subject) then
                if named and named~=e[1] then return end
                if resolved and resolved~=npc then ambiguous=true end
                named,resolved=e[1],npc
            end
        end
    end
    if named then return named,not ambiguous and resolved or nil end
    if found then return found end
    if bare then return end
    -- A live objective explicitly calling for a kill can safely use an
    -- exact unique database name. Never turn an unknown plural into a name.
    indexed(subject)
    return namesByKey[subject] or nil
end
function AT.GetKnownQuestDropItem(qid,label)
    if not pos(qid) or not public(label,"string") then return end
    local data=AT.QuestMobData
    local candidates=data and data.questItems and data.questItems[qid]
    if not candidates then return end
    local match
    for _,id in ipairs(candidates) do
        local name=C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
        if public(name,"string") and name==label then
            if match and match~=id then return end
            match=id
        end
    end
    -- Exact Forever catalog record plus observed corpse loot for this item.
    if not match and english() and qid==95789 and (label=="Voodoo-Infused Artifact" or label=="Voodoo Infused Artifact") then
        return 270333
    end
    return match
end
-- Only list unlike labels together when each exact object is independently
-- observed supplying the same native quest item. Never return a single ID.
-- https://www.foreverdb.app/en/forever/quests/97538/pigments-for-paints
local verifiedObjectAlternatives={
    [97538]={[278201]={667362,667364}},
    -- Native 71346 separately observed both the singular and plural labels.
    [98246]={[280132]={671892,671931,label="Razormaw Egg"}},
}
-- Object loot cannot be macro-targeted like an NPC. Only use an exact,
-- qualified current objective item and a single observed named object.
local function cohortClientBuild()
    if type(GetBuildInfo)~="function" then return end
    local ok,version,raw=pcall(GetBuildInfo)
    local build=ok and (public(raw,"string") or public(raw,"number")) and tonumber(raw)
    if pos(build) and build==math.floor(build) and build<=71346 then return build,version end
end
-- A typed counter is not proof that a nearby creature is involved. Only
-- show this short direction after the exact native object record matches.
local nativeActionRecords={"objectiveID","objectiveId"}
local nativeActionSubjects={"worldObjectID","worldObjectId","gameObjectID","gameObjectId","objectID","objectId"}
local nativeActionNotObjects={"itemID","itemId","npcID","npcId","creatureID","creatureId","monsterID","monsterId",
    "spellID","spellId","areaTriggerID","areaTriggerId","areaTriggerEnterID","areaTriggerEnterId"}
local function nativeActionIdentity(o,fields,expected)
    local found
    for _,k in ipairs(fields) do
        local v=o[k]
        if not public(v,"nil") then
            if not pos(v) or v~=expected then return false end
            found=true
        end
    end
    return true,found
end

-- Verified world-object actions for exact held native objective records.
-- Efficient Games Forever native cache (CC BY 4.0); see source/license notices.
-- Raw ID/amount and instructions separately qualify. No positions or actions.
local rankExactObjectWork={
    [498]={"The Rescue","ffffffffffffffff","",
        {381177,1721,1,"rescue drull","At Durnholde Keep, unlock the ball and chain holding Drull with the Dull Iron Key or Lockpicking 100.",{[71139]=true,[71309]=true,[71346]=true}},
        {381178,1722,1,"rescue tog'thar","At Durnholde Keep, unlock the ball and chain holding Tog'thar with the Burnished Gold Key or Lockpicking 100.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    [532]={"Battle of Hillsbrad","ffffffffffffffff","H",
        {380563,1761,1,"hillsbrad proclamation destroyed","Destroy the proclamation in the Hillsbrad Fields town hall. The Town Registry is a separate objective.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    [786]={"Thwarting Kolkar Aggression","ffffffffffffffff","H",
        {380847,3189,1,"attack plan: valley of trials destroyed","Destroy the Valley of Trials plan inside Kolkar Crag, not at the Valley of Trials. Check the tents for the other two plans.",{[71139]=true,[71309]=true,[71346]=true}},
        {380848,3190,1,"attack plan: sen'jin village destroyed","Destroy the Sen'jin Village plan inside Kolkar Crag, not in Sen'jin Village. Check the tents for the other two plans.",{[71139]=true,[71309]=true,[71346]=true}},
        {380849,3192,1,"attack plan: orgrimmar destroyed","Destroy the Orgrimmar plan inside Kolkar Crag, not in the city. Check the tents for the other two plans.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    [1172]={"The Brood of Onyxia","ffffffffffffffff","H",
        {381035,20359,5,"egg of onyxia destroyed","Break the eggs in Wyrmbog, southern Dustwallow Marsh. This is an outdoor objective, not an Onyxia raid.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    -- Location is from native quest prose, not a destination pin or evidence
    -- that the holiday is now active. Only a currently held counter qualifies.
    [9322]={"Wild Fires in Kalimdor","ffffffffffffffff","",
        {381732,181342,1,"flame of azshara","Visit the blue festival fire in northeastern Azshara.",{[71139]=true,[71309]=true,[71346]=true}},
        {381733,181339,1,"flame of silithus","Visit the blue festival fire near Valor's Rest in Silithus.",{[71139]=true,[71309]=true,[71346]=true}},
        {381734,181343,1,"flame of un'goro","Visit the blue festival fire by the entrance to Un'Goro Crater.",{[71139]=true,[71309]=true,[71346]=true}},
        {381735,181340,1,"flame of winterspring","Visit the blue festival fire in western Winterspring.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    [9323]={"Wild Fires in the Eastern Kingdoms","ffffffffffffffff","",
        {382155,181344,1,"flame of the blasted lands","Visit the blue fire along the way to the Dark Portal in the Blasted Lands.",{[71139]=true,[71346]=true}},
        {382156,181338,1,"flame of the plaguelands","Look for the blue fire by a ruined town deep in the Eastern Plaguelands.",{[71139]=true,[71346]=true}},
        {382157,181345,1,"flame of the hinterlands","Look for the blue fire along the road toward the cliffs in the Hinterlands.",{[71139]=true,[71346]=true}},
        {382158,181341,1,"flame of searing gorge","Look for the blue fire in Searing Gorge just north of Blackrock Spire.",{[71139]=true,[71346]=true}},
    },
    [9388]={"Flickering Flames in Kalimdor","ffffffffffffffff","",
        {383311,181561,1,"flame of ashenvale","Find the green fire by the bridge near Silverwing Outpost in Ashenvale.",{[71139]=true,[71309]=true,[71346]=true}},
        {383312,181560,1,"flame of the barrens","Find the green fire near Ratchet in the Barrens.",{[71139]=true,[71309]=true,[71346]=true}},
        {383313,181563,1,"flame of darkshore","Find the green fire close to the Master's Glaive in Darkshore.",{[71139]=true,[71309]=true,[71346]=true}},
        {383314,181562,1,"flame of stonetalon","Find the green fire off the Stonetalon main road near the turn toward Windshear Crag.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    [9389]={"Flickering Flames in the Eastern Kingdoms","ffffffffffffffff","",
        {381485,181566,1,"flame of hillsbrad","Look for the green fire beside the ruined tower in Hillsbrad Foothills.",{[71139]=true,[71309]=true,[71346]=true}},
        {381486,181564,1,"flame of silverpine","Look for the green fire close to Pyrewood Village in Silverpine Forest.",{[71139]=true,[71309]=true,[71346]=true}},
        {381487,181565,1,"flame of westfall","Look for the green fire on the cliffs overlooking the lighthouse in Westfall.",{[71139]=true,[71309]=true,[71346]=true}},
        {381488,181567,1,"flame of the wetlands","Look for the green fire near Dun Modr in the Wetlands.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    [3701]={"The Smoldering Ruins of Thaurissan","ffffffffffffffff","A",
        {382856,153556,12,"information recovered","Inspect Thaurissan Relics scattered through the ruins in Burning Steppes, not at the Ironforge hand-in.",{[71139]=true,[71309]=true}},
    },
    [6395]={"Marla's Last Wish","ffffffffffffffff","H",
        {383005,178090,1,"samuel's remains buried","Recover Samuel Fipps' remains at the ruined camp northeast of Deathknell. Bury them at Marla's grave in the first row of the Deathknell graveyard.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    [93828]={"Herbs of the Hollow","ffffffffffffffff","",
        {467540,617129,10,"","Collect the herbs hanging throughout Barkskin Burrow. Look among the roots inside the den.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    [94843]={"From Seed to Sprout","55155555b1354c4d","A",
        {469232,621767,5,"sapling planted","Use Halligan Turner's tree-sprouting kit at planting spots near the lumber camp work sites.",{[71309]=true}},
    },
    [96296]={"Fetid Corruption","ffffffffffffffff","",
        {472745,651430,6,"","Remove the Corrupted Knots from infected trees near the pulsing nodule in Mount Hyjal.",{[71139]=true,[71309]=true,[71346]=true}},
    },
}

-- Verified Native Forever World Objects with required carried supplies.
-- Follow the held objective and player bags; no cast, item counts-to-charges, or routing claim.
local rankExactInventoryObjectWork={
    [849]={"Revenge of Gann","ffffffffffffffff","H",item=5021,
        {380666,3644,1,"bael modan flying machine destroyed","Not in bags: Explosive Stick. Bring it to the flying machine at Bael Modan.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    [877]={"The Stagnant Oasis","ffffffffffffffff","H",item=5068,
        {380853,3737,1,"test the dried seeds","Not in bags: Dried Seeds. Bring them to the Bubbling Fissure at the Stagnant Oasis.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    [957]={"Bashal'Aran","ffffffffffffffff","A",item=5338,
        {380821,16393,1,"destroy the seal at the ancient flame","Not in bags: Ancient Moonstone Seal. Bring the seal to the blue flame at Ameth'Aran.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    [2994]={"Saving Sharpbeak","ffffffffffffffff","A",item=9472,
        {382233,144070,1,"open sharpbeak's cage","Not in bags: Hexx's Key. Get the key from Vile Priestess Hexx before opening the cage atop Jintha'Alor.",{[71139]=true,[71309]=true,[71346]=true},"Use Hexx's Key from your bags to open Sharpbeak's cage atop Jintha'Alor.","In your bank: Hexx's Key. Retrieve it before opening Sharpbeak's cage atop Jintha'Alor."},
    },
    [3463]={"Set Them Ablaze!","ffffffffffffffff","",item=10515,
        {382262,149025,1,"western tower ablaze","Not in bags: Torch of Retribution. Take it inside the western sentry tower to light it.",{[71139]=true,[71309]=true,[71346]=true}},
        {382263,149030,1,"southern tower ablaze","Not in bags: Torch of Retribution. Take it inside the southern sentry tower to light it.",{[71139]=true,[71309]=true,[71346]=true}},
        {382264,149031,1,"eastern tower ablaze","Not in bags: Torch of Retribution. Take it inside the eastern sentry tower to light it.",{[71139]=true,[71309]=true,[71346]=true}},
        {382265,149032,1,"northern tower ablaze","Not in bags: Torch of Retribution. Take it inside the northern sentry tower to light it.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    [3825]={"Ogre Head On A Stick = Party","ffffffffffffffff","A",item=11079,
        {381999,160840,1,"gor'tesh head planted","Not in bags: Gor'tesh's head on a pike. Plant the pike in the soft dirt at the top of Dreadmaul Rock.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    [5165]={"Dousing the Flames of Protection","ffffffffffffffff","",item=12906,
        {383128,176158,1,"extinguish the brazier of pain","Not in bags: Purified Moonwell Water. Bring it to the Brazier of Pain inside Shadow Hold, Jaedenar.",{[71139]=true,[71309]=true,[71346]=true}},
        {383129,176159,1,"extinguish the brazier of malice","Not in bags: Purified Moonwell Water. Bring it to the Brazier of Malice inside Shadow Hold, Jaedenar.",{[71139]=true,[71309]=true,[71346]=true}},
        {383130,176160,1,"extinguish the brazier of suffering","Not in bags: Purified Moonwell Water. Bring it to the Brazier of Suffering inside Shadow Hold, Jaedenar.",{[71139]=true,[71309]=true,[71346]=true}},
        {383131,176161,1,"extinguish the brazier of hatred","Not in bags: Purified Moonwell Water. Bring it to the Brazier of Hatred inside Shadow Hold, Jaedenar.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    [6381]={"New Life","ffffffffffffffff","H",item=16208,
        {383476,177929,10,"gaea seed planted","Not in bags: Enchanted Gaea Seeds. Bring them to the dirt mounds in the Charred Vale; keep any remaining seeds for Tammra.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    [93547]={"A Thorny Solution","ffffffffffffffff","",item=259268,
        {466733,613773,1,"thorn seed planted near inn","Not in bags: thorn seeds. Bring a seed for the planting spot by the loyalist camp inn.",{[71139]=true,[71309]=true,[71346]=true}},
        {475072,659199,1,"thorn seed planted near storage tower","Not in bags: thorn seeds. Bring a seed for the planting spot near the loyalist camp storage tower.",{[71139]=true,[71309]=true,[71346]=true}},
        {475073,659200,1,"thorn seed planted near group of trees","Not in bags: thorn seeds. Bring a seed for the planting spot near the trees by the loyalist camp road.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    [94829]={"What We Lost","55155555b1354c4d","A",item=266148,
        {469212,621813,5,"mementos buried","Not in bags: Farmers' Mementos. Recover them from Twilight Raiders before returning to the graves west of Elbrim's Farm.",{[71139]=true,[71309]=true,[71346]=true},"Use your carried Farmers' Mementos at the graves west of Elbrim's Farm. Follow the remaining count to see if you need more.","In your bank: Farmers' Mementos. Retrieve them before returning to the graves west of Elbrim's Farm."},
    },
    [95615]={"In Memoriam","55155555b1354c4d","A",item=269997,
        {471055,642517,3,"candles replaced","Not in bags: Bundle of Candles. Take the candle bundle to the Farholde chapel graveyard and replace candles that have gone out.",{[71139]=true,[71309]=true,[71346]=true}},
    },
    [97663]={"Supplies and Studies","ffffffffffffffff","H",item=278515,
        {476288,668003,1,"small rock rubbing","Not in bags: Mus'hale's Stolen Supplies. Recover the supplies from Dustbowl ogres before making the small etched-stone rubbing.",{[71139]=true,[71309]=true,[71346]=true},"Use the recovered supplies in your bags at the small etched stone in the Dustbowl.","In your bank: Mus'hale's Stolen Supplies. Retrieve them before making the small etched-stone rubbing in the Dustbowl."},
        {476289,668004,1,"large rock rubbing","Not in bags: Mus'hale's Stolen Supplies. Recover the supplies from Dustbowl ogres before making the large etched-stone rubbing.",{[71139]=true,[71309]=true,[71346]=true},"Use the recovered supplies in your bags at the large etched stone in the Dustbowl.","In your bank: Mus'hale's Stolen Supplies. Retrieve them before making the large etched-stone rubbing in the Dustbowl."},
    },
}

local function exactRankObjectWork(lookup,qid,o)
    local p=pos(qid) and lookup[qid]
    if not p or not english() or not public(o,"table") or not public(o.type,"string")
        or (o.type~="gameObject" and o.type~="object")
        or not public(o.finished,"boolean") or o.finished then return end
    local b,v=cohortClientBuild()
    if not public(v,"string") or v~="1.60.1" or not b then return end
    local side=value(UnitFactionGroup,"player")
    if side~="Alliance" and side~="Horde" or p[3]~="" and side:sub(1,1)~=p[3] then return end
    if p[2]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
            or value(AT.QuestCatalogRaceAllows,p[2],race,side=="Alliance" and 1 or 2)~=true then return end
    end
    local Q=C_QuestLog
    local ready=value(Q and Q.ReadyForTurnIn,qid)
    local complete=value(Q and Q.IsComplete,qid)
    if value(Q and Q.IsOnQuest,qid)~=true or ready~=false
        or complete==true or complete==1 or value(Q and Q.IsFailed,qid)==true
        or value(Q and Q.IsQuestFlaggedCompleted,qid)==true
        or value(Q and Q.IsQuestDisabledForSession,qid)==true
        or value(Q and Q.GetTitleForQuestID,qid)~=p[1] then return end
    for _,key in ipairs({"objectiveType","typeId","typeID"}) do
        local field=o[key]
        if not public(field,"nil") and (not public(field,"number") or field~=2) then return end
    end
    for _,key in ipairs(nativeActionNotObjects) do
        if not public(o[key],"nil") then return end
    end
    -- Lower-case and strip only stock progress/color form. A truly
    -- unlabeled native objective needs an exact objective/object identity.
    local label=o.text
    if not public(label,"nil") and (not public(label,"string") or #label>180) then return end
    local caption=public(label,"string") and cleanObjective(label) or ""
    if caption~="" then caption=caption:gsub("[%.!]+$","") end
    local have,need=o.numFulfilled,o.numRequired
    if not public(have,"number") or have<0 or have%1~=0 or not pos(need) or have>=need then return end
    if public(label,"string") then
        local done,total=label:match("^%s*(%d+)%s*/%s*(%d+)[%s:]+")
        local tail,tailTotal=label:match("(%d+)%s*/%s*(%d+)%)?%s*$")
        if done and (tonumber(done)~=have or tonumber(total)~=need)
            or tail and (tonumber(tail)~=have or tonumber(tailTotal)~=need) then return end
    end
    local match
    for k=4,#p do
        local r=p[k]
        if r[3]==need and r[6][b] and r[4]==caption then
            local a,record=nativeActionIdentity(o,nativeActionRecords,r[1])
            local c,object=nativeActionIdentity(o,nativeActionSubjects,r[2])
            if a and c and (caption~="" or record or object) then
                if match then return end
                match=r
            end
        end
    end
    if match and currentRankObjectState(qid,o) then return match,p end
end

function AT.GetRankQuestExactObjectWork(qid,o)
    local match=exactRankObjectWork(rankExactObjectWork,qid,o)
    return match and match[5]
end

-- Actual English object labels from the current Forever client, not
-- target names or coordinates. Efficient Games (CC BY 4.0) pinned
-- d74e924305bd6b602a99ee6973e0d3b0c6b6ea89. Quest 6870e125d9e7f0b19f3a300e18d5bc9f1edea639;
-- object details f2475bfc6558e81be3cfeba45141fd8eaa6c8710.
local exactRankObjectNames={
    [1043]={"The Scythe of Elune","ffffffffffffffff","A",
        {381080,19030,1,"find evidence of the scythe of elune","Mound of Dirt"},
    },
    [3463]={"Set Them Ablaze!","ffffffffffffffff","",
        {382262,149025,1,"western tower ablaze","Sentry Brazier"},
        {382263,149030,1,"southern tower ablaze","Sentry Brazier"},
        {382264,149031,1,"eastern tower ablaze","Sentry Brazier"},
        {382265,149032,1,"northern tower ablaze","Sentry Brazier"},
    },
    [6381]={"New Life","ffffffffffffffff","H",
        {383476,177929,10,"gaea seed planted","Gaea Dirt Mound"},
    },
    [93547]={"A Thorny Solution","ffffffffffffffff","",
        {466733,613773,1,"thorn seed planted near inn","Ashen Soil"},
        {475072,659199,1,"thorn seed planted near storage tower","Ashen Soil"},
        {475073,659200,1,"thorn seed planted near group of trees","Ashen Soil"},
    },
    [96296]={"Fetid Corruption","ffffffffffffffff","",
        {472745,651430,6,"","Corrupted Growth"},
    },
    [97663]={"Supplies and Studies","ffffffffffffffff","H",
        {476288,668003,1,"small rock rubbing","Etched Stone"},
        {476289,668004,1,"large rock rubbing","Etched Stone"},
    },
}
function AT.GetRankQuestHeldObjectName(qid,o,list)
    local p=pos(qid) and exactRankObjectNames[qid]
    if not p or not public(list,"table") or #list>32
        or not public(o,"table") or not public(o.type,"string")
        or (o.type~="gameObject" and o.type~="object")
        or not public(o.finished,"boolean") or o.finished or not english() then return end
    local b,v=cohortClientBuild()
    if not public(v,"string") or v~="1.60.1" or b~=71346 then return end
    local have,need=o.numFulfilled,o.numRequired
    if not public(have,"number") or have<0 or have%1~=0 or not pos(need) or have>=need then return end
    local label=o.text
    if not public(label,"nil") and (not public(label,"string") or #label>180) then return end
    local s=public(label,"string") and cleanObjective(label) or ""
    if not s then return end
    s=s:gsub("[%.!]+$","")
    if public(label,"string") then
        local a,n=label:match("^%s*(%d+)%s*/%s*(%d+)[%s:]+")
        if not a then a,n=label:match("(%d+)%s*/%s*(%d+)%)?%s*$") end
        if a and (tonumber(a)~=have or tonumber(n)~=need) then return end
    end
    for _,k in ipairs(nativeActionNotObjects) do
        if not public(o[k],"nil") then return end
    end
    for _,k in ipairs({"objectiveType","typeId","typeID","questID","questId"}) do
        local raw=o[k]
        local want=(k=="questID" or k=="questId") and qid or 2
        if not public(raw,"nil") and (not public(raw,"number") or raw~=want) then return end
    end
    for _,k in ipairs({"hidden","isHidden","isLocked","isAvailable"}) do
        local val=o[k]
        if not public(val,"nil") and (not public(val,"boolean") or val==(k~="isAvailable")) then return end
    end
    local found
    for i=4,#p do
        local rule=p[i]
        if rule[3]==need and rule[4]==s then
            local r,record=nativeActionIdentity(o,nativeActionRecords,rule[1])
            local a,object=nativeActionIdentity(o,nativeActionSubjects,rule[2])
            if r and a and (s~="" or record and object) then
                if found then return end
                found=rule
            end
        end
    end
    if not found then return end
    local instance=0
    for _,sibling in ipairs(list) do
        if not public(sibling,"table") then return end
        if sibling==o then
            instance=instance+1
        else
            for _,k in ipairs(nativeActionRecords) do
                if public(sibling[k],"number") and sibling[k]==found[1] then return end
            end
            if s~="" and public(sibling.type,"string")
                and (sibling.type=="gameObject" or sibling.type=="object") then
                local other=cleanObjective(sibling.text)
                if other and other:gsub("[%.!]+$","")==s then return end
            end
        end
    end
    if instance~=1 then return end
    local Q=C_QuestLog
    if value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.GetTitleForQuestID,qid)~=p[1] then return end
    local catalog=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not catalog or catalog[9]~=p[1] or catalog[5]~=p[2] then return end
    for _,k in ipairs({"IsFailed","IsQuestDisabledForSession","IsComplete","IsQuestFlaggedCompleted","ReadyForTurnIn"}) do
        local fn=Q[k]
        if type(fn)=="function" then
            local ok,state=pcall(fn,qid)
            if not ok or not public(state,"nil") and not (public(state,"boolean") and not state
                or public(state,"number") and state==0) then return end
        elseif fn~=nil then return end
    end
    local faction=value(UnitFactionGroup,"player")
    local side=faction=="Alliance" and "A" or faction=="Horde" and "H"
    if not side or p[3]~="" and side~=p[3] or type(UnitRace)~="function" then return end
    local ok,_,_,race=pcall(UnitRace,"player")
    if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
        or value(AT.QuestCatalogRaceAllows,p[2],race,side=="H" and 2 or 1)~=true then return end
    if currentRankObjectState(qid,o) then return found[5],have,need end
end

function AT.GetRankQuestObjectItemState(qid,o)
    -- This augments Nexus Quest only. Keep the stock item action and original
    -- acquisition directions when carried count is absent or unreadable.
    if not pos(qid) or not rankExactInventoryObjectWork[qid] or not AT.db
        or AT.db.enabled==false or AT.db.questHUDEnabled~=true or AT.db.questHUDCollapsed then return end
    local r,profile=exactRankObjectWork(rankExactInventoryObjectWork,qid,o)
    if not r then return end
    for _,field in ipairs({"criteriaTreeID","criteriaTreeId","questItemID","questItemId"}) do
        if not public(o[field],"nil") then return end
    end
    local getCount=C_Item and C_Item.GetItemCount or GetItemCount
    local count=value(getCount,profile.item,false,false,false,false)
    if not public(count,"number") or count%1~=0 or count<0 then return end
    if count==0 then
        if r[8] then
            local includingBank=value(getCount,profile.item,true,false,false,false)
            if pos(includingBank) then return r[8] end
        end
        return r[5]
    end
    return r[7]
end


-- Native quest checks adapted from Efficient Games 71139/71309/71346 (CC BY 4.0).
-- Exact criterion, prereq caption, eligibility mask and authored trainer/camp name.
-- Place labels are directions from the published native quest text; riding places
-- use independently cross-checked bundled service charts, never new coordinates.
local nativeTrainingObjectives={
    [96031]={{473729,227814,"raise your leatherworking skill to 20"},false,71139,"Camping 101: Leatherworking","55155555b1354c4d","Gretta Finespindle","in Ironforge",0},
    [96044]={{473723,227800,"raise your blacksmithing skill to 20"},false,71139,"Camping 101: Blacksmithing","55155555b1354c4d","Tognus Flintfire","in Kharanos",0},
    [96045]={{473722,227798,"raise your alchemy skill to 20"},false,71139,"Camping 101: Alchemy","55155555b1354c4d","Vosur Brakthel","in Ironforge",0},
    [96046]={{473730,227816,"raise your mining skill to 20"},false,71139,"Camping 101: Mining","55155555b1354c4d","Yarr Hammerstone","in Kharanos",0},
    [96047]={{473726,227808,"raise your first aid skill to 20"},false,71139,"Camping 101: First Aid","55155555b1354c4d","Thamner Pol","in Kharanos",0},
    [96050]={{473727,227810,"raise your fishing skill to 20"},false,71139,"Camping 101: Fishing","55155555b1354c4d","Paxton Ganter","near Iceflow Lake in Dun Morogh",0},
    [96055]={{473728,227812,"raise your herbalism skill to 20"},false,71309,"Camping 101: Herbalism","55155555b1354c4d","Reyna Stonebranch","in Ironforge",0},
    [96056]={{473731,227818,"raise your skinning skill to 20"},false,71139,"Camping 101: Skinning","55155555b1354c4d","Balthus Stoneflayer","in Ironforge",0},
    [96057]={{471923,225132,"raise your tailoring skill to 20"},false,71139,"Camping 101: Tailoring","55155555b1354c4d","Uthrar Threx","in Ironforge",0},
    [96058]={{473725,227806,"raise your engineering skill to 20"},false,71139,"Camping 101: Engineering","55155555b1354c4d","Bronk Guzzlegear","in Kharanos",0},
    [96059]={{473724,227804,"raise your enchanting skill to 20"},false,71139,"Camping 101: Enchanting","55155555b1354c4d","Thonys Pillarstone","in Ironforge",0},
    [96101]={{472272,225212,"sit near the campfire"},{472273,225215,"gain the boosted rest buff"},71139,"The Great Outdoors","ffffffffffffffff","Raan","",0},
    [96604]={{473689,227678,"sit near the campfire"},{473690,227681,"gain the boosted rest buff"},71139,"The Great Outdoors","aa2aaaaa4e0ab3b2","Brakk","",0},
    [96605]={{473693,227683,"sit near the campfire"},{473694,227686,"gain the boosted rest buff"},71139,"The Great Outdoors","aa2aaaaa4e0ab3b2","Kaga","",0},
    [96606]={{473697,227688,"sit near the campfire"},{473698,227691,"gain the boosted rest buff"},71139,"The Great Outdoors","55155555b1354c4d","Lyreena","",0},
    [96608]={{473705,227698,"sit near the campfire"},{473706,227701,"gain the boosted rest buff"},71139,"The Great Outdoors","55155555b1354c4d","Eric","",0},
    [97018]={{474788,231888,"learn: apprentice riding"},false,71139,"Learning to Ride","0000000000000004","Ultham Ironhorn","",1},
    [97170]={{475266,231898,"learn: apprentice riding"},false,71139,"Learning to Ride","0000000000000001","Randal Hunter","in Elwynn Forest",1},
    [97188]={{475341,231900,"learn: apprentice riding"},false,71139,"Learning to Ride","0000000000000040","Binjy Featherwhistle","",1},
    [97194]={{475349,231902,"learn: apprentice riding"},false,71139,"Learning to Ride","0000000000000002","Kildar","in Orgrimmar",1},
    [97200]={{475358,231904,"learn: apprentice riding"},false,71139,"Learning to Ride","0000000000000080","Xar'ti","in Durotar",1},
    [97203]={{475372,231906,"learn: apprentice riding"},false,71139,"Learning to Ride","0000000000000010","Velma Warnam","in Tirisfal Glades",1},
    [97204]={{475374,231908,"learn: apprentice riding"},false,71139,"Learning to Ride","0000000000000020","Kar Stormsinger","in Mulgore",1},
    [97205]={{475376,231910,"learn: apprentice riding"},false,71139,"Learning to Ride","0000000300000000","Genn Fairweather","on Zephras Isle",1},
    [97899]={{476482,231021,"raise your alchemy skill to 20"},false,71139,"Camping 101: Alchemy","aa2aaaaa4e0ab3b2","Whuut","in Orgrimmar",0},
    [97900]={{476484,231023,"raise your blacksmithing skill to 20"},false,71139,"Camping 101: Blacksmithing","aa2aaaaa4e0ab3b2","Dwukk","in Razor Hill",0},
    [97901]={{476486,231027,"raise your enchanting skill to 20"},false,71139,"Camping 101: Enchanting","aa2aaaaa4e0ab3b2","Jhag","in Orgrimmar",0},
    [97902]={{476488,231029,"raise your engineering skill to 20"},false,71139,"Camping 101: Engineering","aa2aaaaa4e0ab3b2","Mukdrak","in Razor Hill",0},
    [97903]={{476490,231031,"raise your first aid skill to 20"},false,71139,"Camping 101: First Aid","aa2aaaaa4e0ab3b2","Rawrk","in Razor Hill",0},
    [97904]={{476492,231033,"raise your fishing skill to 20"},false,71139,"Camping 101: Fishing","aa2aaaaa4e0ab3b2","Lau'Tiki","near Sen'jin Village",0},
    [97905]={{476494,231035,"raise your herbalism skill to 20"},false,71139,"Camping 101: Herbalism","aa2aaaaa4e0ab3b2","Jandi","in Orgrimmar",0},
    [97906]={{476496,231050,"raise your leatherworking skill to 20"},false,71139,"Camping 101: Leatherworking","aa2aaaaa4e0ab3b2","Karolek","in Orgrimmar",0},
    [97907]={{476498,231052,"raise your mining skill to 20"},false,71346,"Camping 101: Mining","aa2aaaaa4e0ab3b2","Krunn","in Razor Hill",0},
    [97908]={{476500,231054,"raise your skinning skill to 20"},false,71139,"Camping 101: Skinning","aa2aaaaa4e0ab3b2","Thuwd","in Orgrimmar",0},
    [97915]={{476513,231064,"raise your alchemy skill to 20"},false,71139,"Camping 101: Alchemy","55155555b1354c4d","Alchemist Mallory","in Elwynn Forest near Stormwind",0},
    [97916]={{476515,231066,"raise your blacksmithing skill to 20"},false,71139,"Camping 101: Blacksmithing","55155555b1354c4d","Smith Argus","in Goldshire",0},
    [97917]={{476517,231070,"raise your enchanting skill to 20"},false,71139,"Camping 101: Enchanting","55155555b1354c4d","Betty Quin","in Stormwind",0},
    [97918]={{476519,231072,"raise your engineering skill to 20"},false,71309,"Camping 101: Engineering","55155555b1354c4d","Sprite Jumpsprocket","in Stormwind",0},
    [97919]={{476521,231074,"raise your first aid skill to 20"},false,71139,"Camping 101: First Aid","55155555b1354c4d","Michelle Belle","in Goldshire",0},
    [97920]={{476523,231076,"raise your fishing skill to 20"},false,71139,"Camping 101: Fishing","55155555b1354c4d","Lee Brown","near Goldshire",0},
    [97921]={{476525,231078,"raise your herbalism skill to 20"},false,71139,"Camping 101: Herbalism","55155555b1354c4d","Herbalist Pomeroy","in Elwynn Forest",0},
    [97922]={{476527,231080,"raise your leatherworking skill to 20"},false,71139,"Camping 101: Leatherworking","55155555b1354c4d","Adele Fielder","in Goldshire",0},
    [97923]={{476529,231082,"raise your mining skill to 20"},false,71346,"Camping 101: Mining","55155555b1354c4d","Gelman Stonehand","in Stormwind",0},
    [97924]={{476531,231084,"raise your skinning skill to 20"},false,71139,"Camping 101: Skinning","55155555b1354c4d","Helene Peltskinner","in Goldshire",0},
    [97925]={{476533,231086,"raise your tailoring skill to 20"},false,71139,"Camping 101: Tailoring","55155555b1354c4d","Eldrin","in the Eastvale Logging Camp in Elwynn Forest",0},
    [97927]={{476535,231088,"raise your alchemy skill to 20"},false,71139,"Camping 101: Alchemy","aa2aaaaa4e0ab3b2","Kray","in Thunder Bluff",0},
    [97928]={{476537,231090,"raise your blacksmithing skill to 20"},false,71139,"Camping 101: Blacksmithing","aa2aaaaa4e0ab3b2","Thrag Stonehoof","in Thunder Bluff",0},
    [97929]={{476539,231092,"raise your enchanting skill to 20"},false,71139,"Camping 101: Enchanting","aa2aaaaa4e0ab3b2","Mot Dawnstrider","in Thunder Bluff",0},
    [97930]={{476542,231094,"raise your engineering skill to 20"},false,71139,"Camping 101: Engineering","aa2aaaaa4e0ab3b2","Twizwick Sprocketgrind","in the Venture Co. Mine in Mulgore",0},
    [97931]={{476545,231096,"raise your first aid skill to 20"},false,71139,"Camping 101: First Aid","aa2aaaaa4e0ab3b2","Vira Younghoof","in Bloodhoof Village",0},
    [97932]={{476547,231098,"raise your fishing skill to 20"},false,71139,"Camping 101: Fishing","aa2aaaaa4e0ab3b2","Uthan Stillwater","in Bloodhoof Village",0},
    [97934]={{476552,231102,"raise your leatherworking skill to 20"},false,71139,"Camping 101: Leatherworking","aa2aaaaa4e0ab3b2","Chaw Stronghide","in Bloodhoof Village",0},
    [97935]={{476554,231104,"raise your mining skill to 20"},false,71139,"Camping 101: Mining","aa2aaaaa4e0ab3b2","Brek Stonehoof","in Thunder Bluff",0},
    [97936]={{476557,231106,"raise your skinning skill to 20"},false,71139,"Camping 101: Skinning","aa2aaaaa4e0ab3b2","Yonn Deepcut","in Bloodhoof Village",0},
    [97938]={{476564,231110,"raise your alchemy skill to 20"},false,71346,"Camping 101: Alchemy","55155555b1354c4d","Cyndra Kindwhisper","in Dolanaar",0},
    [97939]={{476569,231112,"raise your blacksmithing skill to 20"},false,71139,"Camping 101: Blacksmithing","55155555b1354c4d","Elisa Steelhand","in Auberdine in Darkshore",0},
    [97940]={{476571,231114,"raise your enchanting skill to 20"},false,71139,"Camping 101: Enchanting","55155555b1354c4d","Alanna Raveneye","in the Oracle Glade in Teldrassil",0},
    [97941]={{476574,231116,"raise your engineering skill to 20"},false,71139,"Camping 101: Engineering","55155555b1354c4d","Jenna Lemkenilli","in Auberdine in Darkshore",0},
    [97942]={{476576,231118,"raise your first aid skill to 20"},false,71139,"Camping 101: First Aid","55155555b1354c4d","Byancie","in Dolanaar",0},
    [97943]={{476578,231120,"raise your fishing skill to 20"},false,71139,"Camping 101: Fishing","55155555b1354c4d","Astaia","in Darnassus",0},
    [97944]={{476580,231122,"raise your herbalism skill to 20"},false,71346,"Camping 101: Herbalism","55155555b1354c4d","Malorne Bladeleaf","in Dolanaar",0},
    [97946]={{476583,231124,"raise your leatherworking skill to 20"},false,71139,"Camping 101: Leatherworking","55155555b1354c4d","Nadyia Maneweaver","on the road to Darnassus from Dolanaar",0},
    [97948]={{476585,231126,"raise your mining skill to 20"},false,71139,"Camping 101: Mining","55155555b1354c4d","Kurdram Stonehammer","in Auberdine",0},
    [97949]={{476587,231128,"raise your skinning skill to 20"},false,71139,"Camping 101: Skinning","55155555b1354c4d","Radnaal Maneweaver","on the road to Darnassus from Dolanaar",0},
    [97950]={{476590,231130,"raise your tailoring skill to 20"},false,71139,"Camping 101: Tailoring","55155555b1354c4d","Trianna","in Darnassus",0},
    [97951]={{476592,231134,"raise your alchemy skill to 20"},false,71139,"Camping 101: Alchemy","aa2aaaaa4e0ab3b2","Carolai Anise","in Brill",0},
    [97952]={{476594,231136,"raise your blacksmithing skill to 20"},false,71139,"Camping 101: Blacksmithing","aa2aaaaa4e0ab3b2","Basil Frye","in Undercity",0},
    [97953]={{476596,231138,"raise your enchanting skill to 20"},false,71139,"Camping 101: Enchanting","aa2aaaaa4e0ab3b2","Vance Undergloom","in Brill",0},
    [97954]={{476598,231140,"raise your engineering skill to 20"},false,71139,"Camping 101: Engineering","aa2aaaaa4e0ab3b2","Graham Van Talen","in Undercity",0},
    [97955]={{476601,231142,"raise your first aid skill to 20"},false,71139,"Camping 101: First Aid","aa2aaaaa4e0ab3b2","Nurse Neela","in Brill",0},
    [97956]={{476603,231144,"raise your fishing skill to 20"},false,71309,"Camping 101: Fishing","aa2aaaaa4e0ab3b2","Clyde Kellen","in Brill",0},
    [97957]={{476605,231146,"raise your herbalism skill to 20"},false,71139,"Camping 101: Herbalism","aa2aaaaa4e0ab3b2","Faruza","in Brill",0},
    [97958]={{476607,231148,"raise your leatherworking skill to 20"},false,71139,"Camping 101: Leatherworking","aa2aaaaa4e0ab3b2","Shelene Rhobart","on the road to Undercity from Brill",0},
    [97959]={{476609,231150,"raise your mining skill to 20"},false,71139,"Camping 101: Mining","aa2aaaaa4e0ab3b2","Brom Killian","in Undercity",0},
    [97960]={{476611,231152,"raise your skinning skill to 20"},false,71139,"Camping 101: Skinning","aa2aaaaa4e0ab3b2","Rand Rhobart","on the road to Undercity from Brill",0},
    [97961]={{476613,231154,"raise your tailoring skill to 20"},false,71139,"Camping 101: Tailoring","aa2aaaaa4e0ab3b2","Bowen Brisboise","on the road to Brill from Deathknell",0},
    [97964]={{476624,231158,"raise your blacksmithing skill to 20"},false,71139,"Camping 101: Blacksmithing","ffffffffffffffff","Aedi Thriceforged","in Shen'dar Village",0},
    [97965]={{476626,231162,"raise your first aid skill to 20"},false,71139,"Camping 101: First Aid","ffffffffffffffff","Naleeia Tattermend","in Shen'dar Village",0},
    [97967]={{476628,231164,"raise your fishing skill to 20"},false,71139,"Camping 101: Fishing","ffffffffffffffff","Fenn Fairweather","in Shen'dar Village",0},
    [97968]={{476630,231166,"raise your herbalism skill to 20"},false,71346,"Camping 101: Herbalism","ffffffffffffffff","Halassa Fernbreeze","in Shen'dar Village",0},
    [97969]={{476632,231168,"raise your leatherworking skill to 20"},false,71139,"Camping 101: Leatherworking","ffffffffffffffff","Indari Sunseam","in Shen'dar Village",0},
    [97970]={{476634,231170,"raise your mining skill to 20"},false,71139,"Camping 101: Mining","ffffffffffffffff","Messana Crestwind","in Shen'dar Village",0},
    [97971]={{476636,231172,"raise your skinning skill to 20"},false,71139,"Camping 101: Skinning","ffffffffffffffff","Mendalass Tattermend","in Shen'dar Village",0},
    [97972]={{476639,231174,"raise your tailoring skill to 20"},false,71139,"Camping 101: Tailoring","aa2aaaaa4e0ab3b2","Taleen Shimmerthread","in Shen'dar Village",0},
    [97973]={{476641,231176,"raise your tailoring skill to 20"},false,71139,"Camping 101: Tailoring","55155555b1354c4d","Taleen Shimmerthread","in Shen'dar Village",0},
    [98284]={{477266,231647,"raise your enchanting skill to 20"},false,71139,"Camping 101: Enchanting","aa2aaaaa4e0ab3b2","Nasalanna Windsinger","in Shen'dar Village",0},
    [98285]={{477267,231649,"raise your engineering skill to 20"},false,71139,"Camping 101: Engineering","ffffffffffffffff","Strange Hermit","in Shadowgale Forest",0},
    [98286]={{477268,231651,"raise your enchanting skill to 20"},false,71346,"Camping 101: Enchanting","55155555b1354c4d","Nasalanna Windsinger","in Shen'dar Village",0},
    [98287]={{477270,231653,"raise your engineering skill to 20"},false,71346,"Camping 101: Engineering","55155555b1354c4d","Sprite Jumpsprocket","in Stormwind",0},
    [99201]={{479615,234945,"learn: journeyman riding"},false,71139,"Swift as the Wind","0000000000000080","Xar'ti","in Durotar",2},
    [99202]={{479617,234949,"learn: journeyman riding"},false,71139,"Swift as the Wind","0000000000000020","Kar Stormsinger","in Mulgore",2},
    [99203]={{479618,234953,"learn: journeyman riding"},false,71139,"Swift as the Wind","0000000300000000","Genn Fairweather","on Zephras Isle",2},
    [99204]={{479619,234957,"learn: journeyman riding"},false,71139,"Swift as the Wind","0000000000000002","Kildar","in Orgrimmar",2},
    [99205]={{479620,234961,"learn: journeyman riding"},false,71139,"Swift as the Wind","0000000000000008","Jartsam","in Darnassus",2},
    [99206]={{479621,234965,"learn: journeyman riding"},false,71139,"Swift as the Wind","0000000000000001","Randal Hunter","in Elwynn Forest",2},
    [99207]={{479622,234969,"learn: journeyman riding"},false,71139,"Swift as the Wind","0000000000000040","Binjy Featherwhistle","",2},
    [99208]={{479623,234973,"learn: journeyman riding"},false,71139,"Swift as the Wind","0000000000000010","Velma Warnam","in Tirisfal Glades",2},
    [99209]={{479624,234977,"learn: journeyman riding"},false,71139,"Swift as the Wind","0000000000000004","Ultham Ironhorn","",2},
}
local nativeTrainingFields={"objectiveID","objectiveId"}
local nativeCriterionFields={"objectID","objectId","criteriaTreeID","criteriaTreeId"}
local nativeTrainingNotCriteria={"itemID","itemId","npcID","npcId","monsterID","monsterId","creatureID","creatureId",
    "gameObjectID","gameObjectId","areaTriggerID","areaTriggerId","spellID","spellId"}
local function nativeTrainingProgress(o,group,wantDone)
    if not public(o,"table") or not public(o.type,"string") or o.type~="criteriaTree"
        or not public(o.finished,"boolean") or o.finished~=wantDone
        or cleanObjective(o.text)~=group[3]
        or not nativeActionIdentity(o,nativeTrainingFields,group[1])
        or not nativeActionIdentity(o,nativeCriterionFields,group[2]) then return false end
    for _,k in ipairs(nativeTrainingNotCriteria) do if not public(o[k],"nil") then return false end end
    local n,got=o.numRequired,o.numFulfilled
    if not public(n,"nil") and (not pos(n) or n~=1) then return false end
    if not public(got,"nil") and (not public(got,"number") or got~=(wantDone and 1 or 0)) then return false end
    local left,right=o.text:match("(%d+)%s*/%s*(%d+)")
    if left and (tonumber(left)~=(wantDone and 1 or 0) or tonumber(right)~=1) then return false end
    return true
end
-- Use current unmodified skill ranks, not temporary bonuses or another
-- profession's similarly named line. No learned/ready state is inferred.
local campingSkillLines={
    Alchemy=171,Blacksmithing=164,Enchanting=333,Engineering=202,["First Aid"]=129,Fishing=356,
    Herbalism=182,Leatherworking=165,Mining=186,Skinning=393,Tailoring=197,
}
function AT.ReadRankCampingBaseSkill(skill)
    if not pos(skill) then return end
    local api=C_SkillInfo
    local data=value(api and api.GetSkillLineInfoByID,skill)
    if not public(data,"table") or not pos(data.skillID) or data.skillID~=skill
        or not public(data.isHeader,"boolean") or data.isHeader then return end
    local rank=data.rank
    if public(rank,"number") and rank>=0 and rank<=1000 and rank%1==0 then return rank end
end
local function pendingTrainingQuest(qid,title)
    local Q=C_QuestLog
    local ix=value(Q and Q.GetLogIndexForQuestID,qid)
    local info=pos(ix) and value(Q and Q.GetInfo,ix)
    if not public(info,"table") or not pos(info.questID) or info.questID~=qid
        or not public(info.title,"string") or info.title~=title
        or not (public(info.isHidden,"nil") or public(info.isHidden,"boolean") and not info.isHidden) then return end
    local function clear(status)
        return public(status,"nil") or public(status,"boolean") and not status or public(status,"number") and status==0
    end
    if not clear(info.isComplete) then return end
    for _,flag in ipairs({"ReadyForTurnIn","IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted","IsComplete"}) do
        local fn=Q and Q[flag]
        if public(fn,"function") then
            local ok,state=pcall(fn,qid)
            if not ok or not clear(state) or flag=="ReadyForTurnIn" and public(state,"nil") then return end
        elseif flag=="ReadyForTurnIn" or not public(fn,"nil") then return end
    end
    return true
end
local function readTrainingRank(view,line)
    local rank=view.ranks[line]
    if rank==nil then
        rank=AT.ReadRankCampingBaseSkill(line) or false
        view.ranks[line]=rank
    end
    return rank
end
local function exactCampingSkillCard(qid,o,view,p)
    if not public(view,"table") or not public(view.ranks,"table")
        or not nativeActionIdentity(o,{"questID","questId"},qid)
        or not nativeActionIdentity(o,{"objectiveType","typeId","typeID"},14) then return end
    local name=p[4]:match("^Camping 101: (.+)$")
    local line=campingSkillLines[name]
    if not line or p[1][3]~="raise your "..name:lower().." skill to 20" or not pendingTrainingQuest(qid,p[4]) then return end
    return line,readTrainingRank(view,line)
end
-- Forever #96351 has one uncaptioned native criterion. The current authored
-- quest log describes an OR across three trades, not three prerequisites.
-- The readout is base skill only; native quest state alone grants credit.
local skillIssueLines={164,165,197}
local skillIssueNames={"Blacksmithing","Leatherworking","Tailoring"}
function AT.GetRankQuestSkillIssue(qid,list,view)
    if qid~=96351 or not english() or not public(list,"table") or #list~=1
        or not public(view,"table") or not public(view.ranks,"table") then return end
    local o=list[1]
    if not public(o,"table") or not public(o.text,"string") or cleanObjective(o.text)~=""
        or not public(o.type,"string") or o.type~="criteriaTree"
        or not public(o.finished,"boolean") or o.finished
        or not public(o.numRequired,"number") or o.numRequired~=1
        or not public(o.numFulfilled,"number") or o.numFulfilled~=0
        or not nativeActionIdentity(o,nativeTrainingFields,472960)
        or not nativeActionIdentity(o,nativeCriterionFields,225581)
        or not nativeActionIdentity(o,{"questID","questId"},qid)
        or not nativeActionIdentity(o,{"objectiveType","typeId","typeID"},14) then return end
    for _,k in ipairs(nativeTrainingNotCriteria) do if not public(o[k],"nil") then return end end
    local n,need=o.text:match("(%d+)%s*/%s*(%d+)")
    if n and (tonumber(n)~=0 or tonumber(need)~=1) then return end
    local build,version=cohortClientBuild()
    local faction,level=value(UnitFactionGroup,"player"),value(UnitLevel,"player")
    if build~=71346 or version~="1.60.1" or not (faction=="Alliance" or faction=="Horde")
        or not pos(level) or level<60 then return end
    local Q=C_QuestLog
    if value(Q and Q.IsOnQuest,qid)~=true or not pendingTrainingQuest(qid,"Skill Issue") then return end
    local progress,threshold={},false
    for i,line in ipairs(skillIssueLines) do
        local rank=readTrainingRank(view,line)
        local known=public(rank,"number")
        if known and rank>=300 then threshold=true end
        progress[i]=skillIssueNames[i].." "..(known and (("%d/300"):format(rank)) or "unknown")
    end
    local contact="Speak with Aisarra Nightmeadow atop Mount Hyjal."
    local hint=threshold and "One profession has reached 300 base skill. Waiting for quest credit. "..contact
        or "Reach 300 in any one of these professions. Then speak with Aisarra Nightmeadow atop Mount Hyjal."
    return hint,"Base skill: "..table.concat(progress,"; "),skillIssueLines
end
function AT.GetRankQuestNativeTrainingHint(qid,item,o,campingView)
    local p=pos(qid) and nativeTrainingObjectives[qid]
    if not p or not public(item,"nil") or not english() then return end
    local sit=nativeTrainingProgress(o,p[1],false)
    local rest=p[2] and nativeTrainingProgress(o,p[2],false)
    if not sit and not rest then return end
    local build,version=cohortClientBuild()
    if not public(version,"string") or version~="1.60.1"
        or (build~=71139 and build~=71309 and build~=71346) or build<p[3] then return end
    local Q=C_QuestLog
    if value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.IsFailed,qid)==true
        or value(Q and Q.IsQuestDisabledForSession,qid)==true or value(Q and Q.IsQuestFlaggedCompleted,qid)==true
        or value(Q and Q.ReadyForTurnIn,qid)==true then return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local title=value(Q and Q.GetTitleForQuestID,qid)
    if not def or def[9]~=p[4] or title~=nil and title~=p[4] then return end
    local faction=value(UnitFactionGroup,"player")
    if faction~="Horde" and faction~="Alliance" then return end
    if p[5]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96) or
            value(AT.QuestCatalogRaceAllows,p[5],race,faction=="Horde" and 2 or 1)~=true then return end
    end
    if p[2] then
        if not rest then return "Sit beside "..p[6].."'s Basic Campfire" end
        -- An unfinished rest counter isn't a reason to skip the first step.
        -- Require the exact personal sit counter before showing the wait advice.
        local live=value(Q and Q.GetQuestObjectives,qid)
        if not public(live,"table") or #live~=2 then return end
        local first,second
        for _,row in ipairs(live) do
            if nativeTrainingProgress(row,p[1],true) then
                if first then return end
                first=true
            elseif nativeTrainingProgress(row,p[2],false) then
                if second then return end
                second=true
            end
        end
        if first and second then return "Stay beside "..p[6].."'s Basic Campfire until Boosted Rest appears" end
        return
    end
    local place=p[7]~="" and " "..p[7] or ""
    if p[8]>0 then
        return "Learn "..(p[8]==1 and "Apprentice" or "Journeyman").." Riding from "..p[6]..place
    end
    -- The native criterion is profession skill, not purchased training or
    -- readiness for the recipe. It does not have to be trained at this NPC.
    local trainer=(p[6]=="Strange Hermit" and "the " or "")..p[6]..place
    local line,rank=exactCampingSkillCard(qid,o,campingView,p)
    if public(rank,"number") then
        if rank<20 then
            return ("Base skill %d/20. Then speak with %s for the camping recipe"):format(rank,trainer),line
        end
        -- The objective is still pending. Only WoW can mark it complete.
        return ("Base skill %d (needs 20). Speak with %s for the camping recipe"):format(rank,trainer),line
    end
    return "At skill 20, speak with "..trainer.." for the camping recipe",line
end

-- One read-only next step for exact, active tool quests. Match live identities,
-- not objective position, a nearby actor, or old bag links.
function AT.GetRankQuestHeldItemStep(qid,list)
    local profile=pos(qid) and AT.ForeverHeldItemPhases and AT.ForeverHeldItemPhases[qid]
    if not profile or not english() or not public(list,"table") then return end
    local build,version=cohortClientBuild()
    if not build or not public(version,"string") or version~="1.60.1" or build<profile[2]
        or (build~=71139 and build~=71309 and build~=71346) then return end
    local faction=value(UnitFactionGroup,"player")
    if (faction~="Alliance" and faction~="Horde") or profile[3]~="" and faction~=profile[3] then return end
    local Q=C_QuestLog
    if value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.IsFailed,qid)==true
        or value(Q and Q.IsQuestDisabledForSession,qid)==true
        or value(Q and Q.IsQuestFlaggedCompleted,qid)==true
        or value(Q and Q.ReadyForTurnIn,qid)==true then return end
    local title=value(Q and Q.GetTitleForQuestID,qid)
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not def or def[9]~=profile[1] or title~=nil and title~=profile[1] then return end
    local watched,pending=profile[4],{}
    if #list<#watched or #list>#watched+2 then return end
    for i,expected in ipairs(watched) do
        local caption=normalize(expected[5])
        local complete,found
        for _,o in ipairs(list) do
            if not public(o,"table") then return end
            local oid=public(o.objectiveID,"nil") and o.objectiveId or o.objectiveID
            local observed=cleanObjective(o.text)
            local agree=observed==caption
            -- An exact numeric ID supports the client’s alternate label, but
            -- an incompatible ID on our exact caption vetoes the snapshot.
            if (pos(oid) and oid==expected[1]) or agree then
                if found or not nativeActionIdentity(o,nativeActionRecords,expected[1]) or not public(o.type,"string")
                    or not (o.type==expected[3] or o.type=="object" and expected[3]=="gameObject") then return end
                if not nativeActionIdentity(o,{"objectID","objectId"},expected[2]) then return end
                local fields=expected[3]=="item" and {"itemID","itemId"}
                    or expected[3]=="monster" and {"npcID","npcId","creatureID","creatureId","monsterID","monsterId"}
                    or {"gameObjectID","gameObjectId","worldObjectID","worldObjectId"}
                if not nativeActionIdentity(o,fields,expected[2]) then return end
                -- Numeric IDs never make a cross-kind subject safe.
                for _,keys in ipairs({{"itemID","itemId"},{"npcID","npcId","creatureID","creatureId","monsterID","monsterId"},
                    {"gameObjectID","gameObjectId","worldObjectID","worldObjectId"},{"areaTriggerID","spellID","spellId"}}) do
                    if keys[1]~=fields[1] then
                        for _,k in ipairs(keys) do if not public(o[k],"nil") then return end end
                    end
                end
                local n,got=o.numRequired,o.numFulfilled
                if not pos(n) or n~=expected[4] or not public(got,"number") or got~=math.floor(got) or got<0 or got>n
                    or not public(o.finished,"boolean") or o.finished~=(got==n) then return end
                if public(o.text,"string") then
                    local left,right=o.text:match("(%d+)%s*/%s*(%d+)")
                    if left and (tonumber(left)~=got or tonumber(right)~=n) then return end
                end
                found=true
                complete=o.finished
            end
        end
        if not found then return end
        pending[i]=not complete
    end
    local kind,copy,names,format=profile[5],profile[6],profile[7],profile[8]
    if kind=="single" then if pending[1] then return copy[1] end
    elseif kind=="ordered" then
        for i=1,#watched do
            if pending[i] then return copy[i],qid==3962 and i==1 and profile[9] or nil,profile[10] end
        end
    else
        local start=1
        if kind=="pylons" then
            if pending[1] then return copy[1] end
            start=2
        end
        local remaining={}
        for i=start,#watched do if pending[i] then remaining[#remaining+1]=names[i-start+1] end end
        if #remaining>0 then return format:format(table.concat(remaining,", ")) end
    end
end

-- Starter correspondence combines a possession counter with two pieces of
-- quest prose missing from the tracker: read the letter, then visit its
-- specific class trainer. The read is not a verified requirement or flag.
-- Matched English native profiles (Efficient Games, CC BY 4.0); no new pins.
do
local openingLetters={
 [3065]={"Simple Tablet","0000000000000080","Horde",1,382561,6488,"Simple Tablet","Frang","in the Valley of Trials",{[71139]=true,[71309]=true,[71346]=true}},
 [3083]={"Encrypted Tablet","0000000000000080","Horde",4,381709,9554,"Encrypted Tablet","Rwag","in the Valley of Trials",{[71139]=true,[71346]=true}},
 [3085]={"Hallowed Tablet","0000000000000080","Horde",5,381938,9561,"Hallowed Tablet","Ken'jai","outside the Den, Valley of Trials",{[71139]=true,[71309]=true,[71346]=true}},
 [3086]={"Glyphic Tablet","0000000000000080","Horde",8,382232,9575,"Glyphic Tablet","Mai'ah","near the Den entrance, Valley of Trials",{[71139]=true,[71309]=true,[71346]=true}},
 [3087]={"Etched Parchment","0000000000000002","Horde",3,381972,9553,"Etched Parchment","Jen'shan","in the Valley of Trials",{[71139]=true,[71309]=true,[71346]=true}},
 [3088]={"Encrypted Parchment","0000000000000002","Horde",4,381828,9560,"Encrypted Parchment","Rwag","in the Valley of Trials",{[71139]=true,[71309]=true,[71346]=true}},
 [3090]={"Tainted Parchment","0000000000000002","Horde",9,381864,9579,"Tainted Parchment","Nartok","inside the Den, Valley of Trials",{[71139]=true,[71309]=true,[71346]=true}},
 [3091]={"Simple Note","0000000000000020","Horde",1,382154,9547,"Simple Note","Harutt Thunderhorn","in Camp Narache",{[71139]=true,[71346]=true}},
 [3093]={"Rune-Inscribed Note","0000000000000020","Horde",7,382122,9552,"Rune-Inscribed Note","Meela Dawnstrider","in Camp Narache",{[71139]=true,[71309]=true,[71346]=true}},
 [3094]={"Verdant Note","0000000000000020","Horde",11,382269,9581,"Verdant Note","Gart Mistrunner","in Camp Narache",{[71139]=true,[71309]=true,[71346]=true}},
 [3095]={"Simple Scroll","0000000000000010","Horde",1,381978,9546,"Simple Scroll","Dannal Stern","in Deathknell",{[71139]=true,[71309]=true,[71346]=true}},
 [3096]={"Encrypted Scroll","0000000000000010","Horde",4,381906,9559,"Encrypted Scroll","David Trias","in Deathknell",{[71139]=true,[71309]=true,[71346]=true}},
 [3097]={"Hallowed Scroll","0000000000000010","Horde",5,381997,9569,"Hallowed Scroll","Dark Cleric Duesten","in Deathknell’s church",{[71139]=true,[71346]=true}},
 [3098]={"Glyphic Scroll","0000000000000010","Horde",8,382267,9574,"Glyphic Scroll","Isabella","in Deathknell’s church",{[71139]=true,[71309]=true,[71346]=true}},
 [3099]={"Tainted Scroll","0000000000000010","Horde",9,381896,9578,"Tainted Scroll","Maximillion","in Deathknell",{[71139]=true,[71309]=true,[71346]=true}},
 [3100]={"Simple Letter","0000000000000001","Alliance",1,381848,9542,"Simple Letter","Llane Beshere","in Northshire Abbey",{[71139]=true,[71309]=true,[71346]=true}},
 [3101]={"Consecrated Letter","0000000000000001","Alliance",2,382029,9570,"Consecrated Letter","Brother Sammuel","in Northshire Abbey",{[71139]=true,[71309]=true,[71346]=true}},
 [3102]={"Encrypted Letter","0000000000000001","Alliance",4,382396,9555,"Encrypted Letter","Jorik Kerridan","in the stable behind Northshire Abbey",{[71139]=true,[71309]=true,[71346]=true}},
 [3103]={"Hallowed Letter","0000000000000001","Alliance",5,382171,9548,"Hallowed Letter","Priestess Anetta","in Northshire Abbey",{[71139]=true,[71309]=true,[71346]=true}},
 [3104]={"Glyphic Letter","0000000000000001","Alliance",8,382104,9571,"Glyphic Letter","Khelden Bremen","in Northshire Abbey",{[71139]=true,[71346]=true}},
 [3105]={"Tainted Letter","0000000000000001","Alliance",9,381980,9576,"Tainted Letter","Drusilla La Salle","outside Northshire Abbey",{[71139]=true,[71309]=true,[71346]=true}},
 [3106]={"Simple Rune","0000000000000004","Alliance",1,382021,9543,"Simple Rune","Thran Khorman","in Coldridge Valley",{[71139]=true,[71346]=true}},
 [3107]={"Consecrated Rune","0000000000000004","Alliance",2,382003,9563,"Consecrated Rune","Bromos Grummner","in Coldridge Valley",{[71139]=true,[71309]=true,[71346]=true}},
 [3108]={"Etched Rune","0000000000000004","Alliance",3,381838,9566,"Etched Rune","Thorgas Grimson","in Coldridge Valley",{[71139]=true,[71309]=true,[71346]=true}},
 [3109]={"Encrypted Rune","0000000000000004","Alliance",4,382200,9550,"Encrypted Rune","Solm Hargrin","in Coldridge Valley",{[71139]=true,[71309]=true,[71346]=true}},
 [3110]={"Hallowed Rune","0000000000000004","Alliance",5,382068,9556,"Hallowed Rune","Branstock Khalder","in Anvilmar",{[71139]=true,[71309]=true,[71346]=true}},
 [3112]={"Simple Memorandum","0000000000000040","Alliance",1,382177,9544,"Simple Memorandum","Thran Khorman","in Coldridge Valley",{[71139]=true,[71309]=true,[71346]=true}},
 [3113]={"Encrypted Memorandum","0000000000000040","Alliance",4,381861,9558,"Encrypted Memorandum","Solm Hargrin","in Coldridge Valley",{[71139]=true,[71309]=true,[71346]=true}},
 [3115]={"Tainted Memorandum","0000000000000040","Alliance",9,381876,9577,"Tainted Memorandum","Alamar Grimm","inside Anvilmar, above Coldridge Valley",{[71139]=true,[71309]=true,[71346]=true}},
 [3116]={"Simple Sigil","0000000000000008","Alliance",1,382161,9545,"Simple Sigil","Alyissia","in Shadowglen",{[71139]=true,[71309]=true,[71346]=true}},
 [3117]={"Etched Sigil","0000000000000008","Alliance",3,382329,9567,"Etched Sigil","Ayanna Everstride","at the top of Aldrassil, Shadowglen",{[71139]=true,[71309]=true,[71346]=true}},
 [3118]={"Encrypted Sigil","0000000000000008","Alliance",4,382005,9551,"Encrypted Sigil","Frahun Shadewhisper","in Shadowglen",{[71139]=true,[71309]=true,[71346]=true}},
 [3119]={"Hallowed Sigil","0000000000000008","Alliance",5,382079,9557,"Hallowed Sigil","Shanda","inside Aldrassil, Shadowglen",{[71139]=true,[71309]=true,[71346]=true}},
 [3120]={"Verdant Sigil","0000000000000008","Alliance",11,382221,9580,"Verdant Sigil","Mardant Strongoak","inside Aldrassil, Shadowglen",{[71139]=true,[71309]=true,[71346]=true}},
 [92482]={"The Way of the Hunter","ffffffffffffffff","",3,478267,282421,"Scribbled Note","Tai'ree Farsight","near the village center, Thendal Grove",{[71139]=true,[71309]=true,[71346]=true}},
 [92483]={"At Home in the Shadows","ffffffffffffffff","",4,478268,282422,"Simple Note","Akeri Duskblade","inside the watchtower, Thendal Grove",{[71139]=true,[71309]=true,[71346]=true}},
 [92485]={"A Student of Nature","ffffffffffffffff","",11,478266,282420,"Folded Parchment","Xyton Silverwind","on the great tree’s ground floor, Thendal Grove",{[71139]=true,[71309]=true,[71346]=true}},
 [92532]={"The Warrior's Path","ffffffffffffffff","",1,478264,282419,"Crumpled Note","Blademaster Ren","inside the watchtower, Thendal Grove",{[71139]=true,[71346]=true}},
 [98574]={"Hallowed Memorandum","0000000000000040","Alliance",5,478227,282338,"Hallowed Memorandum","Branstock Khalder","in Anvilmar",{[71139]=true,[71309]=true,[71346]=true}},
 [98575]={"Tainted Tablet","0000000000000080","Horde",9,478230,282346,"Tainted Tablet","Nartok","inside the Den, Valley of Trials",{[71139]=true,[71309]=true,[71346]=true}},
 [98576]={"Glyphic Parchment","0000000000000002","Horde",8,478240,282380,"Glyphic Parchment","Mai'ah","near the Den entrance, Valley of Trials",{[71139]=true,[71309]=true,[71346]=true}},
 [98581]={"Archaic Rune","0000000000000004","Alliance",7,478247,282400,"Archaic Rune","Teo Hammerstorm","in Anvilmar",{[71139]=true,[71309]=true,[71346]=true}},
 [98601]={"A Difficult Path","0000000000000010","Horde",2,478271,282423,"Consecrated Scroll","Aramis Hammerhand","in Deathknell’s church",{[71139]=true,[71309]=true,[71346]=true}},
}
function AT.GetRankQuestOpeningLetterHint(qid,list,ready,recipient)
    local p=pos(qid) and openingLetters[qid]
    if not p or not english() then return end
    local build,version=cohortClientBuild()
    if version~="1.60.1" or not build or not p[10][build] then return end
    if not public(recipient,"nil") and (not public(recipient,"string") or recipient~=p[8]) then return end
    local Q=C_QuestLog
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local known=def and def[10]
    if not def or def[9]~=p[1] or def[5]~=p[2] or not (known and #known==1 and known[1][1]==2
        and known[1][2]==p[6] and known[1][3]==1)
        or value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.GetTitleForQuestID,qid)~=p[1] then return end
    for _,check in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted"}) do
        local fn=Q and Q[check]
        if type(fn)~="function" then return end
        local ok,v=pcall(fn,qid)
        if not ok or not (public(v,"boolean") and v==false or public(v,"number") and v==0) then return end
    end
    if type(Q.ReadyForTurnIn)~="function" then return end
    local readReady,nativeReady=pcall(Q.ReadyForTurnIn,qid)
    if not readReady or not (public(nativeReady,"boolean") or public(nativeReady,"number")
        and (nativeReady==0 or nativeReady==1)) or (nativeReady==true or nativeReady==1)~=ready then return end
    local side=value(UnitFactionGroup,"player")
    if (side~="Alliance" and side~="Horde") or p[3]~="" and p[3]~=side then return end
    if type(UnitClass)~="function" or type(UnitRace)~="function" then return end
    local _,_,_,class=pcall(UnitClass,"player")
    local _,_,_,race=pcall(UnitRace,"player")
    if not pos(class) or class~=p[4] or not pos(race) or (race>64 and race~=95 and race~=96)
        or value(AT.QuestCatalogRaceAllows,p[2],race,side=="Alliance" and 1 or 2)~=true then return end

    -- Ready rows deliberately skip the ordinary objective rendering; only
    -- re-read this one verified intro quest's item when its proof is needed.
    if ready then list=value(Q and Q.GetQuestObjectives,qid) end
    if not public(list,"table") or #list~=1 then return end
    local o=list[1]
    if not public(o,"table") or not public(o.type,"string") or o.type~="item"
        or not nativeActionIdentity(o,nativeActionRecords,p[5])
        or not nativeActionIdentity(o,{"itemID","itemId","objectID","objectId"},p[6])
        or not nativeActionIdentity(o,{"objectiveType","typeId","typeID"},1)
        or not public(o.numRequired,"number") or o.numRequired~=1
        or not public(o.numFulfilled,"number") or (o.numFulfilled~=0 and o.numFulfilled~=1)
        or not public(o.finished,"boolean") or o.finished~=(o.numFulfilled==1)
        or ready and not o.finished then return end
    local itemName=cleanObjective(o.text)
    if itemName~=normalize(p[7]) then return end
    local got,need=o.text:match("(%d+)%s*/%s*(%d+)")
    if got and (tonumber(got)~=o.numFulfilled or tonumber(need)~=1) then return end
    for _,k in ipairs({"npcID","npcId","creatureID","creatureId","spellID","spellId",
        "gameObjectID","gameObjectId","areaTriggerID","areaTriggerId"}) do
        if not public(o[k],"nil") then return end
    end
    local carried=value(C_Item and C_Item.GetItemCount or GetItemCount,p[6],false,false,false,false)
    if not pos(carried) then return end
    local readNote="Read the "..p[7].." if you haven't."
    if recipient then return readNote.." Your trainer is "..p[9].."." end
    return readNote.." Then see "..p[8].." "..p[9].."."
end
end

-- Native Forever b71139/b71309/b71346 quest text and objective identifiers,
-- cross-checked with Efficient Games item-use observations and NQT's native
-- item/spell facts. See README.md (CC BY 4.0 native-cache data).
-- Describe the landmark, not cast radius, navigation, or a mob's loot table.
local heldLandmarkTools={
    [924]={"The Demon Seed","Horde",0,0,4986,5099,"Flawed Power Stone",
        "Carry the Flawed Power Stone to the Altar of Fire atop Dreadmist Peak before it expires.",
        {380688,3525,"gameObject",1,"Destroy the Demon Seed"}},
    [974]={"Finding the Source","",0,0,12472,16378,"Krakle's Thermometer",
        "Take readings at the hot spots on Fire Plume Ridge. Keep checking until you find the hottest one.",
        {380862,10541,"monster",1,"Find the hottest area of Fire Plume Ridge"},{380863,12472,"item",1,"Krakle's Thermometer"}},
    [1861]={"Mirror Lake","Alliance",8,0,7207,8919,"Jennea's Flask",
        "Fill Jennea's Flask at the foot of the Mirror Lake waterfall, southwest of Stormwind's gates.",
        {381655,7206,"item",1,"Mirror Lake Water Sample"}},
    [2937]={"Summoning Shadra","Horde",0,0,9323,11548,"Gadrin's Parchment",
        "Read Gadrin's Parchment at the altar in Shadra'Alor, then defeat Shadra for her venom.",
        {382148,9324,"item",1,"Shadra's Venom"}},
    [3883]={"Alien Ecology","",0,0,11132,13630,"Scraping Vial",
        "Use the Scraping Vial on a hive wall by the hanging larvae in a Gorishi hatchery, southern Un'Goro.",
        {383262,11131,"item",1,"Hive Wall Sample"}},
    [4505]={"Well of Corruption","Horde",0,0,12566,15649,"Hardened Flasket",
        "Fill the flasket at the Jadefire moonwell in the Ruins of Constellas, south of Bloodvenom Post.",
        {383163,12567,"item",1,"Filled Flasket"}},
    [5157]={"Collection of the Corrupt Water","",0,0,12922,17161,"Empty Canteen",
        "Fill the Empty Canteen at the moonwell in the center of Jaedenar, not at the Ruins of Constellas.",
        {382725,12907,"item",1,"Corrupt Moonwell Water"}},
    [6122]={"The Principal Source","Alliance",11,0,15844,19564,"Empty Cliffspring Falls Sampler",
        "Fill the sampler from the water at the cave mouth beside Cliffspring Falls in Darkshore.",
        {383464,15845,"item",1,"Filled Cliffspring Falls Sampler"}},
    [6395]={"Marla's Last Wish","Horde",0,0,16333,20364,"Samuel's Remains",
        "Bury Samuel's Remains at Marla's grave in the first row of the Deathknell graveyard.",
        {383005,178090,"gameObject",1,"Samuel's Remains Buried"}},
    [76160]={"Stalk With The Earthmother","Horde",0,6,206176,412428,"Mortar and Pestle",
        "Use the Mortar and Pestle with eight carried Windfury Cones to make Pine Salve.",
        {436363,206175,"item",1,"Pine Salve"}},
    [91770]={"Bark Bite","",0,0,247963,1246026,"Quest poultice",
        "Apply the poultice to Fraxinus where his damaged bark is split and leaking sap.",
        {463415,248366,"monster",1,"Fraxinus soothed"}},
    [96241]={"Talkin' bout Toxins, Mon","Horde",0,0,273015,1291549,"Toxin Extractor",
        "Use the Toxin Extractor on Gnawed Corpses in Gloomrise, not on nearby living creatures.",
        {472575,273001,"item",5,"Gloomrise Toxin Sample"},{477910,273015,"item",1,"Toxin Extractor"}},
    [96435]={"A Fitting End","",0,0,273296,1292052,"Quest warlock bones",
        "Follow the road west from Felflick to the bone pile by the slime pools. Throw the bones onto the pile.",
        {474262,266513,"monster",1,"Warlock Bones Thrown on Slime Altar"}},
}
-- These quests already show the landmark inline. Preserve that copy; only
-- retire the stale supplemental item when the exact action is complete.
local landmarkExistingHints={[924]=true,[1861]=true,[2937]=true,[6122]=true,[6395]=true}
local landmarkItemFields={"itemID","itemId"}
local landmarkCreatureFields={"npcID","npcId","creatureID","creatureId","monsterID","monsterId"}
local landmarkObjectFields={"gameObjectID","gameObjectId","worldObjectID","worldObjectId"}
local landmarkSubjectFields={landmarkItemFields,landmarkCreatureFields,landmarkObjectFields,
    {"areaTriggerID","areaTriggerId","areaTriggerEnterID","areaTriggerEnterId","spellID","spellId"}}
local landmarkGenericSubject={"objectID","objectId"}
local function landmarkObjective(o,want)
    if not public(o,"table") or not public(o.type,"string") then return end
    if o.type~=want[3] and not (o.type=="object" and want[3]=="gameObject") then return end
    local match,known=nativeActionIdentity(o,nativeActionRecords,want[1])
    local fields=want[3]=="item" and landmarkItemFields or want[3]=="monster" and landmarkCreatureFields or landmarkObjectFields
    local same,subject=nativeActionIdentity(o,fields,want[2])
    local compatible,generic=nativeActionIdentity(o,landmarkGenericSubject,want[2])
    local caption=cleanObjective(o.text)
    if not match or not same or not compatible
        or not (known or subject or generic or caption==normalize(want[5])
            or want[2]==273001 and caption=="gloomrise toxin samples") then return end
    for _,group in ipairs(landmarkSubjectFields) do
        if group~=fields then
            for _,key in ipairs(group) do if not public(o[key],"nil") then return end end
        end
    end
    local need,got=o.numRequired,o.numFulfilled
    if not pos(need) or need~=want[4] or not public(got,"number") or got%1~=0 or got<0
        or not public(o.finished,"boolean") or o.finished~=(got>=need) then return end
    if public(o.text,"string") then
        local left,right=o.text:match("(%d+)%s*/%s*(%d+)")
        if left and (tonumber(left)~=got or tonumber(right)~=need) then return end
    end
    return o.finished
end
function AT.GetRankQuestHeldLandmark(qid,list)
    local p=pos(qid) and heldLandmarkTools[qid]
    if not p or not english() then return end
    local build,version=cohortClientBuild()
    if not public(version,"string") or version~="1.60.1" or (build~=71139 and build~=71309 and build~=71346) then return end
    local faction=value(UnitFactionGroup,"player")
    if (faction~="Alliance" and faction~="Horde") or p[2]~="" and faction~=p[2] then return end
    if p[3]>0 then
        if type(UnitClass)~="function" then return end
        local ok,_,_,class=pcall(UnitClass,"player")
        if not ok or not pos(class) or class~=p[3] then return end
    end
    if p[4]>0 then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or race~=p[4] then return end
    end
    local Q=C_QuestLog
    if value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.IsFailed,qid)==true
        or value(Q and Q.IsQuestDisabledForSession,qid)==true or value(Q and Q.IsQuestFlaggedCompleted,qid)==true
        or value(Q and Q.ReadyForTurnIn,qid)==true then return end
    if public(list,"nil") then list=value(Q and Q.GetQuestObjectives,qid) end
    if not public(list,"table") or #list~=#p-8 then return end
    local title=value(Q and Q.GetTitleForQuestID,qid)
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not def or def[9]~=p[1] or title~=nil and title~=p[1] then return end
    local result
    for i=9,#p do
        local found
        for _,o in ipairs(list) do
            local match=landmarkObjective(o,p[i])
            if match~=nil then
                if found then return end
                found=true
                if i==9 then result=match end
            end
        end
        if not found then return end
    end
    -- The tool itself may be a separate keep-for-turn-in item objective. Check
    -- the action/output, not that item's counter, to stop advertising the action.
    if result then return nil,p[5] end
    local count=C_Item and C_Item.GetItemCount or GetItemCount
    local n=value(count,p[5],false,false,false,false)
    if not public(n,"number") or n%1~=0 or n<0 then return end
    if qid==76160 then
        local cones=value(count,206170,false,false,false,false)
        if not public(cones,"number") or cones%1~=0 or cones<0 then return nil,p[5] end
        if cones<8 then
            return ("Gather Windfury Cones below the harpy nests north of Thunder Bluff (%d/8 carried)."):format(cones),p[5]
        end
    end
    if n==0 then
        if qid==924 then return "Take a Flawed Power Stone from Ak'Zeloth's table before climbing Dreadmist Peak.",p[5] end
        -- Summoning/quest casts can consume the last item before the result;
        -- absence is not a signal to repeat the cast or revisit a quest giver.
        if landmarkExistingHints[qid] then return end
        return p[7].." not detected in your bags. "..p[8],p[5]
    end
    local spellFn=C_Item and C_Item.GetItemSpell or GetItemSpell
    if type(spellFn)~="function" then return end
    local ok,_,spell=pcall(spellFn,p[5])
    if not ok or not pos(spell) or spell~=p[6] then return end
    if not landmarkExistingHints[qid] then return p[8] end
end

-- The Lost Pages has three output objectives, not twelve quest objectives.
-- Exact Forever item casts and spell/reagent records:
-- https://foreverdb.net/spell/20529, /20530 and /20531 (71139--71346 templates).
-- Bag-only readiness and display, never a recipe cast or a quest-start action.
function AT.GetRankQuestShredderChapters(qid,list)
    if not pos(qid) or qid~=6504 or not english() or not public(list,"table") or #list~=3 then return end
    local build,version=cohortClientBuild()
    if not public(version,"string") or version~="1.60.1" or (build~=71139 and build~=71309 and build~=71346)
        or value(UnitFactionGroup,"player")~="Horde" then return end
    local Q=C_QuestLog
    if value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.IsFailed,qid)==true
        or value(Q and Q.IsQuestDisabledForSession,qid)==true or value(Q and Q.ReadyForTurnIn,qid)==true
        or value(Q and Q.IsQuestFlaggedCompleted,qid)==true then return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local catalog=def and def[10]
    local title=value(Q and Q.GetTitleForQuestID,qid)
    if not def or def[9]~="The Lost Pages" or title~=nil and title~=def[9]
        or not public(catalog,"table") or #catalog~=3 then return end
    local count=C_Item and C_Item.GetItemCount or GetItemCount
    local spell=C_Item and C_Item.GetItemSpell or GetItemSpell
    if type(count)~="function" or type(spell)~="function" then return end
    local result={tiles={},requests={}}
    local parts, unfinished={},false
    for chapter=1,3 do
        local record,output,cast=383975+chapter,16641+chapter,20528+chapter
        local caption="shredder operating manual - chapter "..chapter
        local template=catalog[chapter]
        if not template or template[1]~=2 or template[2]~=output or template[3]~=1 then return end
        local complete
        for _,o in ipairs(list) do
            if not public(o,"table") then return end
            local oid=public(o.objectiveID,"nil") and o.objectiveId or o.objectiveID
            if pos(oid) and oid==record or cleanObjective(o.text)==caption then
                if complete~=nil or not nativeActionIdentity(o,nativeActionRecords,record)
                    or not public(o.type,"string") or o.type~="item"
                    or not nativeActionIdentity(o,{"itemID","itemId","objectID","objectId"},output) then return end
                for _,k in ipairs({"npcID","npcId","creatureID","monsterID","gameObjectID","areaTriggerID","spellID"}) do
                    if not public(o[k],"nil") then return end
                end
                local need,got=o.numRequired,o.numFulfilled
                if not pos(need) or need~=1 or not public(got,"number") or got~=math.floor(got) or got<0
                    or not public(o.finished,"boolean") or o.finished~=(got>=need) then return end
                if public(o.text,"string") then
                    local left,right=o.text:match("(%d+)%s*/%s*(%d+)")
                    if left and (tonumber(left)~=got or tonumber(right)~=need) then return end
                end
                complete=o.finished
            end
        end
        if complete==nil then return end
        if not complete then
            local held=value(count,output,false,false,false,false)
            if not public(held,"number") or held<0 or held%1~=0 then return end
            complete=held>0
        end
        if complete then parts[#parts+1]="Ch. "..chapter.." bound"
        else
            unfinished=true
            local missing={}
            local first=(chapter-1)*4+1
            for page=first,first+3 do
                local held=value(count,16644+page,false,false,false,false)
                if not public(held,"number") or held<0 or held%1~=0 then return end
                if held==0 then missing[#missing+1]=page end
            end
            if #missing>0 then
                parts[#parts+1]="Ch. "..chapter.." needs "..table.concat(missing,", ")
            else
                local usable
                for page=first,first+3 do
                    local item=16644+page
                    local ok,_,castID=pcall(spell,item)
                    if ok and pos(castID) and castID==cast then usable=item;break end
                    if ok and public(castID,"nil") then result.requests[#result.requests+1]=item end
                end
                if usable then result.tiles[#result.tiles+1]=usable end
                parts[#parts+1]="Ch. "..chapter..(usable and " ready to bind" or " has all pages; binding unverified")
            end
        end
    end
    if unfinished then result.hint="Manual pages in bags: "..table.concat(parts," / ") end
    return result
end

-- Held faction variants only. The objective is the assembled pendant; the
-- two exact carried halves are separate from the native progress counter.
-- Native Forever templates and a witnessed cast: Efficient Games, CC BY 4.0,
-- commit 4168be383450c5ffe20ee12fbcd751c2c7ba6c65. No GPS or range prediction.
function AT.GetRankQuestSeaLionAssembly(qid,list)
    if not pos(qid) or (qid~=30 and qid~=272) or not english()
        or not public(list,"table") or #list~=1 then return end
    local build,version=cohortClientBuild()
    local currentOK,currentVersion,currentRaw=pcall(GetBuildInfo)
    local currentBuild=currentOK and (public(currentRaw,"string") or public(currentRaw,"number")) and tonumber(currentRaw)
    if currentBuild==71619 and public(currentVersion,"string") and currentVersion=="1.60.1" then
        -- Current live phase is shared with the passive map, including the
        -- two distinct source-backed half areas and exact native held row.
        local state=value(AT.ReadSeaLionObjectivePhase,qid)
        if not public(state,"table") then return end
        local phase=state.phase
        if phase=="turn-in" then return {hint="Pendant assembled. Bring it to Dendrite Starblaze in Nighthaven, Moonglade."} end
        if phase=="pending" then return {hint="Check that the assembled Pendant of the Sea Lion is in your bags."} end
        if phase=="search" then
            if not state.agility and not state.endurance then
                return {hint="Find the Agility half in "..state.agilityZone.." and the Endurance half in "..state.enduranceZone..". Search underwater."}
            elseif not state.agility then
                return {hint="Find the Agility half underwater in "..state.agilityZone.."."}
            elseif not state.endurance then
                return {hint="Find the Endurance half underwater in "..state.enduranceZone.."."}
            end
            return
        end
        if phase~="shrine" then return end
        local result={hint="Both halves are in your bags. Combine them at the Shrine of Remulos in Moonglade."}
        if value(C_Map and C_Map.GetBestMapForUnit,"player")~=1450 then return result end
        local getSpell=C_Item and C_Item.GetItemSpell or GetItemSpell
        if type(getSpell)~="function" then return result end
        local ok,_,spell=pcall(getSpell,15883)
        if ok and pos(spell) and spell==19720 then result.tiles={15883}
        elseif ok and public(spell,"nil") then result.requests={15883} end
        return result
    end
    if not public(version,"string") or version~="1.60.1"
        or (build~=71139 and build~=71309 and build~=71346) then return end
    local faction= qid==30 and "Horde" or "Alliance"
    if value(UnitFactionGroup,"player")~=faction or type(UnitClass)~="function" or type(UnitRace)~="function" then return end
    local classOK,_,_,class=pcall(UnitClass,"player")
    local raceOK,_,_,race=pcall(UnitRace,"player")
    if not classOK or not pos(class) or class~=11 or not raceOK or not pos(race) then return end
    local Q=C_QuestLog
    if value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.IsFailed,qid)==true
        or value(Q and Q.IsQuestDisabledForSession,qid)==true or value(Q and Q.ReadyForTurnIn,qid)==true
        or value(Q and Q.IsQuestFlaggedCompleted,qid)==true then return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local expectedMask=qid==30 and "00000002000000a0" or "0000000100000008"
    local target=def and def[10] and def[10][1]
    local title=value(Q and Q.GetTitleForQuestID,qid)
    if not def or def[9]~="Trial of the Sea Lion" or title~=nil and title~=def[9] or def[5]~=expectedMask
        or not target or #def[10]~=1 or target[1]~=2 or target[2]~=15885 or target[3]~=1
        or value(AT.QuestCatalogRaceAllows,def[5],race,faction=="Horde" and 2 or 1)~=true then return end
    local o=list[1]
    if not public(o,"table") or not public(o.type,"string") or o.type~="item" then return end
    local match,known=nativeActionIdentity(o,nativeActionRecords,qid==30 and 380090 or 380044)
    if not match or not (known or cleanObjective(o.text)=="pendant of the sea lion")
        or not nativeActionIdentity(o,{"itemID","itemId","objectID","objectId"},15885) then return end
    for _,k in ipairs({"npcID","npcId","creatureID","monsterID","gameObjectID","areaTriggerID","spellID"}) do
        if not public(o[k],"nil") then return end
    end
    local need,got=o.numRequired,o.numFulfilled
    if not pos(need) or need~=1 or not public(got,"number") or got~=math.floor(got) or got<0
        or not public(o.finished,"boolean") or o.finished~=(got>=need) then return end
    if public(o.text,"string") then
        local left,right=o.text:match("(%d+)%s*/%s*(%d+)")
        if left and (tonumber(left)~=got or tonumber(right)~=need) then return end
    end
    local count=C_Item and C_Item.GetItemCount or GetItemCount
    local function carried(item)
        local n=value(count,item,false,false,false,false)
        if public(n,"number") and n>=0 and n%1==0 then return n>0 end
    end
    local completed=carried(15885)
    if completed or o.finished then
        return {hint="Pendant assembled. Bring it to Dendrite Starblaze in Nighthaven, Moonglade."}
    end
    local endurance,agility=carried(15882),carried(15883)
    if completed==nil or endurance==nil or agility==nil then return end
    if not endurance and not agility then
        return {hint="Both pendant halves are missing. Ask the residents of Moonglade for clues."}
    elseif not endurance then return {hint="Aquatic Agility half in bags. Find the Half Pendant of Aquatic Endurance."}
    elseif not agility then return {hint="Aquatic Endurance half in bags. Find the Half Pendant of Aquatic Agility."} end
    local result={hint="Both halves are in your bags. Combine them at the Shrine of Remulos in Moonglade."}
    -- Only a known Moonglade chart exposes the fallback tile. This does
    -- not certify cast range: the native Shrine interaction still gates it.
    if value(C_Map and C_Map.GetBestMapForUnit,"player")~=1450 then return result end
    local getSpell=C_Item and C_Item.GetItemSpell or GetItemSpell
    if type(getSpell)~="function" then return result end
    local ok,_,spell=pcall(getSpell,15883)
    if ok and pos(spell) and spell==19720 then result.tiles={15883}
    elseif ok and public(spell,"nil") then result.requests={15883} end
    return result
end
function AT.GetRankQuestHeldAssembly(qid,list)
    if not pos(qid) then return end
    if qid==6504 then return AT.GetRankQuestShredderChapters(qid,list) end
    return AT.GetRankQuestSeaLionAssembly(qid,list)
end

-- Verified native active field instructions: Efficient Games 71139/71309/71346 (CC BY 4.0).
-- Exact captions, typed IDs, witnesses and version limits; no positions or routing data.
local verifiedFieldHints={
    [79242]={"No Honor Among Thieves","ffffffffffffffff",{"found illari duskfeather",445980,215655,"talkTo",3,1,71139,"Look for Illari Duskfeather along the Arathi Highlands coast. Talk to her to get access to the stolen cache."}},
    [84124]={"Legacy of Valor","ffffffffffffffff",{"altar honored",451736,166786,"criteriaTree",14,1,71139,"After the spectral champion yields, return to the Altar of Reverence."}},
    [88812]={"Reclaiming Ravencrest","55155555b1354c4d",{"first power stone",459396,207959,"criteriaTree",14,1,71309,"Use the supplied ward on the remaining power stones by Ravencrest Monument, atop the cliffs at the tip of southern Azshara."},{"second power stone",459397,207961,"criteriaTree",14,1,71309,"Use the supplied ward on the remaining power stones by Ravencrest Monument, atop the cliffs at the tip of southern Azshara."},{"third power stone",459398,207963,"criteriaTree",14,1,71309,"Use the supplied ward on the remaining power stones by Ravencrest Monument, atop the cliffs at the tip of southern Azshara."}},
    [91209]={"Continue Your Training","0000000000000010",{"report to shari stilwell in brill",462329,246152,"talkTo",3,1,71139,"Take the road east out of Deathknell and report to Shari Stilwell in Brill, Tirisfal Glades."}},
    [91294]={"Touring the Grounds","0000000000000010",{"speak with hilda the breaker",462436,246389,"talkTo",3,1,71139,"Speak with Hilda the Breaker in Bandarion Keep."},{"speak with jorin croge",462437,246393,"talkTo",3,1,71139,"Speak with Jorin Croge in Bandarion Keep."},{"speak with ander solliden",462438,246394,"talkTo",3,1,71139,"Speak with Ander Solliden in Bandarion Keep."},{"speak with danitha morr",462439,246378,"talkTo",3,1,71139,"After touring the keep, speak with Danitha Morr, its leader."}},
    [91697]={"Meet the Elders","ffffffffffffffff",{"elder pinespeaker met",463240,256650,"talkTo",3,1,71139,"Find Elder Pinespeaker inside Barkskin Burrow."},{"elder mistpaw met",470295,256627,"talkTo",3,1,71139,"Find Elder Mistpaw inside Barkskin Burrow."}},
    [92009]={"Crate Expectations","ffffffffffffffff",{"shipment delivered to mount hyjal before it expires",463923,39304,"areaTriggerEnter",19,0,71139,"Deliver the crate to Kaylaena Springwhisper in Mount Hyjal before it expires. The sender can refill the cells."}},
    [92016]={"Rootwork","ffffffffffffffff",{"nordrassil's deep roots examined",463944,42746,"areaTriggerEnter",19,0,71139,"Descend into the deepest part of the Well of Eternity to examine Nordrassil's roots."}},
    [92101]={"Lifted by Legacy","00000002000000aa",{"tobin's spot visited",466710,40396,"areaTriggerEnter",19,0,71139,"Look for the carvings at the bottom of the Great Lift in Thousand Needles."}},
    [92102]={"Praise","ffffffffffffffff",{"veteran of the third war met in mount hyjal",477684,265375,"talkTo",3,1,71139,"Bring the Embroidered Scabbard to the broken cannon in Mourning's Rest, Mount Hyjal. Use it there to meet the Veteran."}},
    [92169]={"Paying Back the Pact","ffffffffffffffff",{"test the staff of the mountain",480576,236501,"criteriaTree",14,1,71139,"Use the Staff of the Mountain to strip the Blackthorne Pact druids' wards on Hyjal Summit, then defeat them."}},
    [92593]={"Avalanche of Corruption","55155555b1354c4d",{"dae'gun horde tower scouted",465181,43106,"areaTriggerEnter",19,0,71139,"Enter the ruined Horde base at Dae'gun and scout from a high vantage point. Report back to Johun afterward."}},
    [92597]={"Reading the Leylines","0000000100000000",{"use your read leyline ability near the thendal grove leyline",465190,218373,"criteriaTree",14,1,71139,"Go to the standing stones northeast of Thendal Grove, then use Read Leyline at the exposed leyline."}},
    [92598]={"The Gift of Skysight","0000000200000000",{"use skysight near the elemental convergence",465193,219372,"criteriaTree",14,1,71139,"At the standing stones northeast of Thendal Grove, find the Elemental Convergence and use Skysight there."}},
    [92643]={"The Turncoat","ffffffffffffffff",{"find the al'aketh turncoat",465282,253372,"talkTo",3,1,71139,"Investigate the secluded house just inside the highlands northwest of Valanaar."}},
    [92849]={"The Missing Scholar","55155555b1354c4d",{"find fillion flamebreeze",465686,253002,"talkTo",3,1,71139,"Search the cave just north of the last clue for Fillion Flamebreeze."}},
    [92947]={"Making Our Move","ffffffffffffffff",{"report to hyusaa quickbreeze",465935,253576,"talkTo",3,1,71139,"After fighting the Al'Aketh, report to Hyusaa Quickbreeze by the steps of the Shrine of Akir."}},
    [93065]={"Prepare for Battle","ffffffffffffffff",{"find valennia on the road",466031,253844,"talkTo",3,1,71139,"Meet Valennia Stormfist on the eastern road heading north into the Gustberry Lowlands."}},
    [93510]={"Wake Memories","0000000100000055",{"tobin's spot on lake everstill visited",477683,40407,"areaTriggerEnter",19,0,71139,"Find the shoreline anchor at Lake Everstill in Redridge Mountains. This memory is not found in Hyjal."}},
    [93551]={"Praise","ffffffffffffffff",{"veteran of the third war met in mount hyjal",477682,265375,"talkTo",3,1,71139,"Bring the Embroidered Scabbard to the broken cannon in Mourning's Rest, Mount Hyjal. Use it there to meet the Veteran."}},
    [93836]={"The Fate of Zephras","aa2aaaaa4e0ab3b2",{"speak with talaanis shadowsong",467567,252476,"talkTo",3,1,71139,"Speak with Talaanis Shadowsong in Valanaar to report the danger to Zephras."}},
    [93926]={"The Western Watch","ffffffffffffffff",{"check in on the western watchtower in the shen'dar highlands",467938,252155,"talkTo",3,1,71139,"Find Peacekeeper Vaaniel at the watchtower southwest of Shen'dar Village and relay the order to withdraw."}},
    [94414]={"The Anchors of Zephras","ffffffffffffffff",{"view the anchor pylon",468541,221135,"criteriaTree",14,1,71139,"Speak with Halaan Hawk-Eye and borrow his gift to view the distant anchor pylon."}},
    [94887]={"Saving Marshal Ryan","55155555b1354c4d",{"marshal ryan found",469306,257250,"talkTo",3,1,71139,"Search inside Twilight's Shroud for Field Marshal Ryan and bring his logbook."}},
    [95194]={"Our Man in Theramore","55155555b1354c4d",{"find shaw's agent in theramore",470472,260146,"talkTo",3,1,71139,"Meet Sully, the dwarf SI:7 contact, at the inn on Theramore Isle."}},
    [96494]={"Gathering Storm","55155555b1354c4d",{"find the entrance to hyjal summit",473490,42910,"areaTriggerEnter",19,0,71139,"Scout the Blackthorne reinforcement point at the entrance to Hyjal Summit."}},
    [96799]={"A Heavy Responsibility","55155555b1354c4d",{"speak with sergeant danneth",474290,266593,"talkTo",3,1,71139,"Speak with Sergeant Danneth at Nethergarde Keep."}},
    [98319]={"Secure the Mountain","ffffffffffffffff",{"mountaineer cornelius found",477368,44117,"areaTriggerEnter",19,0,71139,"Enter the Grizzled Den north of Mountaineer Gretchen to look for Cornelius."}},
}
-- Named display-only recipient for an active native-ready quest. No coordinates.
-- Efficient Games original quest-specific completion dialogue and NPC role/zone
-- observations (CC BY 4.0); pinned export and details in README.md.
local recordedRankReadyRecipients={
    [275]={[1]={1437,"Rethiel the Greenwarden",71309,"Blisters on the Land","ffffffffffffffff",0,"Wetlands"}},
    [305]={[1]={1437,"Merrin Rockweaver",71309,"In Search of the Excavation Team","ffffffffffffffff",0,"Wetlands"}},
    [311]={[1]={1426,"Marleth Barleybrew",71139,"Return to Marleth","ffffffffffffffff",0,"Dun Morogh"}},
    [314]={[1]={1426,"Rudra Amberstill",71139,"Protecting the Herd","ffffffffffffffff",0,"Dun Morogh"}},
    [315]={[1]={1426,"Rejold Barleybrew",71139,"The Perfect Stout","ffffffffffffffff",0,"Dun Morogh"}},
    [432]={[1]={1426,"Foreman Stonebrow",71139,"Those Blasted Troggs!","ffffffffffffffff",0,"Dun Morogh"}},
    [433]={[1]={1426,"Senator Mehr Stonehallow",71139,"The Public Servant","ffffffffffffffff",0,"Dun Morogh"}},
    [786]={[2]={1411,"Lar Prowltusk",71139,"Thwarting Kolkar Aggression","ffffffffffffffff",0,"Durotar"}},
    [5481]={[2]={1420,"Junior Apothecary Holland",71139,"Gordo's Task","ffffffffffffffff",0,"Tirisfal Glades"}},
    [5482]={[2]={1420,"Junior Apothecary Holland",71139,"Doom Weed","ffffffffffffffff",0,"Tirisfal Glades"}},
    [8978]={[2]={1454,"Mokvar",71309,"Return to Mokvar","aa2aaaaa4e0ab3b2",0,"Orgrimmar"}},
    [79093]={[1]={1453,"Garion Wendell",71139,"Rumi of Gnomeregan: The Collected Works","ffffffffffffffff",0,"Stormwind City"}},
    [84395]={[2]={1458,"Oran Snakewrithe",71139,"Undead Potatoes","ffffffffffffffff",0,"Undercity"}},
    [92679]={[2]={2521,"Aamelia Windfield",71346,"Blood Tithe","ffffffffffffffff",0,"Zephras Isle"}},
    [92682]={[2]={2521,"Aamelia Windfield",71346,"Make Yourself Useful","ffffffffffffffff",0,"Zephras Isle"}},
    [92683]={[2]={2521,"Aamelia Windfield",71346,"Flutterfly Dust","ffffffffffffffff",0,"Zephras Isle"}},
    [92685]={[1]={2521,"Aamelia Windfield",71139,"The Hills Have Eyes","ffffffffffffffff",0,"Zephras Isle"},[2]={2521,"Aamelia Windfield",71346,"The Hills Have Eyes","ffffffffffffffff",0,"Zephras Isle"}},
    [92693]={[1]={2521,"Aamelia Windfield",71139,"Standing Our Ground","ffffffffffffffff",0,"Zephras Isle"},[2]={2521,"Aamelia Windfield",71346,"Standing Our Ground","ffffffffffffffff",0,"Zephras Isle"}},
    [92698]={[2]={2521,"Aamelia Windfield",71346,"What Is My Purpose?","ffffffffffffffff",0,"Zephras Isle"}},
    [94468]={[1]={1426,"Bruegs Kindleborn",71139,"Call of Fire","55155555b1354c4d",7,"Dun Morogh"}},
    [95212]={[1]={1426,"Rudra Amberstill",71139,"Never Saddle on Quality","ffffffffffffffff",0,"Dun Morogh"}},
    [95213]={[1]={1426,"Quarrymaster Thesten",71139,"Stolen Blasting Powder","ffffffffffffffff",0,"Dun Morogh"}},
    [95214]={[1]={1426,"Quarrymaster Thesten",71139,"Stolen Blasting Powder","ffffffffffffffff",0,"Dun Morogh"}},
    [96390]={[1]={1426,"Earthseer Farsen",71139,"Nip 'Em in the Bud","ffffffffffffffff",0,"Dun Morogh"}},
    [97286]={[1]={1453,"Garion Wendell",71139,"Research Access","ffffffffffffffff",8,"Stormwind City"}},
    [98326]={[1]={1426,"Gretta Ganter",71139,"Frosthowl","ffffffffffffffff",0,"Dun Morogh"}},
    -- Exact Forever build 71346 NPC quest-pane take witnesses (Dec 12 export).
    -- Fully current ready quest labels only; never generate route coordinates.
    [388]={[1]={1453,"Nikova Raskol",71346,"The Color of Blood","ffffffffffffffff",0,"Stormwind City",true}}, -- exact NPC 1721
    [467]={[1]={1426,"Pilot Stonegear",71346,"Stonegear's Search","ffffffffffffffff",0,"Dun Morogh",true}}, -- exact NPC 1377
    [5723]={[2]={1456,"Rahauro",71346,"Testing an Enemy's Strength","ffffffffffffffff",0,"Thunder Bluff",true}}, -- exact NPC 11833
    [5724]={[2]={1456,"Rahauro",71346,"Returning the Lost Satchel","ffffffffffffffff",0,"Thunder Bluff",true}}, -- exact NPC 11833
    [97235]={[1]={1452,"Nelanna Keeneye",71346,"A Ring of Gems","ffffffffffffffff",0,"Winterspring",true},[2]={1452,"Nelanna Keeneye",71346,"A Ring of Gems","ffffffffffffffff",0,"Winterspring",true}}, -- exact NPC 266861
    [97267]={[1]={1452,"Thera Duskwhisper",71346,"Unsullied Owl Statuette","ffffffffffffffff",0,"Winterspring",true},[2]={1452,"Thera Duskwhisper",71346,"Unsullied Owl Statuette","ffffffffffffffff",0,"Winterspring",true}}, -- exact NPC 268606
    -- Build-specific exact recipient evidence independent of Guide availability.
    -- #1268: b71139 pane takes, plus b71346 same chart/name and exact objective.
    [2927]={[1]={1426,"Ozzie Togglevolt",71139,"The Day After","ffffffffffffffff",0,"Dun Morogh",true,{[71139]=true,[71346]=true},"Kharanos"}},
    -- The b71139 Horde pane instead takes this quest at Owen Thadd. Do not borrow it.
    [78142]={[1]={1453,"Garion Wendell",71139,"Bewitchments and Glamours","ffffffffffffffff",0,"Stormwind City",true,{[71139]=true}}},
}
function AT.GetRankQuestRecordedReadyRecipient(qid,resolvedChart,existingArea)
    local rows=pos(qid) and recordedRankReadyRecipients[qid]
    if not rows or not english() then return end
    local faction=value(UnitFactionGroup,"player")
    local s=faction=="Alliance" and 1 or faction=="Horde" and 2
    local p=s and rows[s]
    if not p then return end
    local build,version=cohortClientBuild()
    if not public(version,"string") or version~="1.60.1" or
        (build~=71139 and build~=71309 and build~=71346) or build<p[3] then return end
    if p[9] and not p[9][build] then return end
    local Q=C_QuestLog
    if value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.IsFailed,qid)==true
        or value(Q and Q.IsQuestDisabledForSession,qid)==true then return end
    local ready=value(Q and Q.ReadyForTurnIn,qid)
    if ready~=true and ready~=1 then return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local title=value(Q and Q.GetTitleForQuestID,qid)
    if p[8] then
        -- Current ready-only receipts remain separate from Guide eligibility.
        -- A missing older catalogue row is allowed only with exact live title,
        -- the current verified client, and no contradictory catalogue data.
        if title~=p[4] or p[9] and not def or def and (def[9]~=p[4] or def[5]~=p[5]) then return end
        for _,key in ipairs({"IsFailed","IsQuestDisabledForSession"}) do
            local reader=Q[key]
            if type(reader)=="function" then
                local ok,state=pcall(reader,qid)
                if not ok or not (public(state,"nil") or public(state,"boolean") and not state
                    or public(state,"number") and state==0) then return end
            end
        end
    elseif not def or def[9]~=p[4] or title~=nil and title~=p[4] then return end
    if p[5]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96) or
            value(AT.QuestCatalogRaceAllows,p[5],race,s)~=true then return end
    end
    if p[6]>0 then
        if type(UnitClass)~="function" then return end
        local ok,_,_,class=pcall(UnitClass,"player")
        if not ok or not pos(class) or class~=p[6] then return end
    end
    -- Only a display label. Never compete with a live destination on a
    -- different chart or turn a recorded city/zone into a waypoint.
    if not public(resolvedChart,"nil") and (not pos(resolvedChart) or resolvedChart~=p[1]) then return end
    local instance=value(IsInInstance)
    if instance==true or p[9] and instance~=false then return end
    local info=value(C_Map and C_Map.GetMapInfo,p[1])
    local name=public(info,"table") and info.name
    local area=public(name,"string") and #name<=80 and not name:find("[|%c]") and name~="" and name or p[7]
    if not public(existingArea,"nil") and (not public(existingArea,"string")
        or existingArea~=p[7] and existingArea~=area) then return end
    return p[2],area,p[10]
end

-- The native current quest and exact completion-pane actor agree about
-- these outdoor hand-in landmarks. Quest wording, not navigation geometry.
-- Efficient Games Forever 71346 (CC BY 4.0, pinned in README).
local rankReadyLandmarks={
    [69]={1429,295,"Innkeeper Farley","The Legend of Stalvan","Elwynn Forest","Lion's Pride Inn in Goldshire",1,"ffffffffffffffff",0},
    [91]={1433,900,"Bailiff Conacher","Solomon's Law","Redridge Mountains","Lakeshire Town Hall",1,"ffffffffffffffff",0},
    [157]={1431,289,"Abercrombie","Deliver the Thread","Duskwood","Abercrombie's shack north of Raven Hill Cemetery",1,"ffffffffffffffff",0},
    [161]={1437,1073,"Ashlan Stonesmirk","A Dark Threat Looms","Wetlands","Dun Modr",1,"ffffffffffffffff",0},
    [169]={1433,344,"Magistrate Solomon","WANTED: Gath'Ilzogg","Redridge Mountains","Lakeshire",1,"ffffffffffffffff",0},
    [177]={1431,276,"Viktori Prism'Antras","Look to the Stars","Duskwood","Darkshire",1,"ffffffffffffffff",0},
    [181]={1431,276,"Viktori Prism'Antras","Look to the Stars","Duskwood","Darkshire",1,"ffffffffffffffff",0},
    [226]={1431,893,"Lars","Wolves at Our Heels","Duskwood","Sven's Camp on the western border of Duskwood",1,"ffffffffffffffff",0},
    [337]={1453,1440,"Milton Sheaf","An Old History Book","Stormwind City","Stormwind Library",1,"55155555b1354c4d",0},
    [343]={1453,1440,"Milton Sheaf","Speaking of Fortitude","Stormwind City","Royal Library in Stormwind Keep",1,"ffffffffffffffff",0},
    [365]={1420,1518,"Apothecary Johaan","Fields of Grief","Tirisfal Glades","Brill",2,"ffffffffffffffff",0},
    [378]={1437,1074,"Motley Garmason","The Fury Runs Deep","Wetlands","Dun Modr",1,"ffffffffffffffff",0},
    [383]={1420,1515,"Executor Zygand","Vital Intelligence","Tirisfal Glades","Brill",2,"ffffffffffffffff",0},
    [386]={1433,859,"Guard Berton","What Comes Around...","Redridge Mountains","Lakeshire",1,"ffffffffffffffff",0},
    [391]={1453,1719,"Warden Thelwater","The Stockade Riots","Stormwind City","The Stockade",1,"ffffffffffffffff",0},
    [407]={1420,1931,"Captured Scarlet Zealot","Fields of Grief","Tirisfal Glades","Cellar of the Gallow's End Tavern",2,"ffffffffffffffff",0},
    [470]={1437,2111,"Sida","Digging Through the Ooze","Wetlands","Menethil Harbor",1,"ffffffffffffffff",0},
    [509]={1424,2216,"Apothecary Lydon","Elixir of Agony","Hillsbrad Foothills","Tarren Mill",2,"ffffffffffffffff",0},
    [552]={1424,2429,"Novice Thaivand","Helcular's Revenge","Hillsbrad Foothills","Tarren Mill",2,"ffffffffffffffff",0},
    [556]={1424,2437,"Keeper Bel'varil","Stone Tokens","Hillsbrad Foothills","Tarren Mill",2,"ffffffffffffffff",0},
    [677]={1417,2771,"Drum Fel","Call to Arms","Arathi Highlands","Hammerfall outpost",2,"ffffffffffffffff",0},
    [788]={1411,3143,"Gornek","Cutting Teeth","Durotar","The Den",2,"ffffffffffffffff",0},
    [794]={1411,3145,"Zureetha Fargaze","Burning Blade Medallion","Durotar","Outside the Den",2,"ffffffffffffffff",0},
    [804]={1411,3143,"Gornek","Sarkoth","Durotar","The Den",2,"ffffffffffffffff",0},
    [805]={1411,3188,"Master Gadrin","Report to Sen'jin Village","Durotar","Sen'jin Village",2,"ffffffffffffffff",0},
    [808]={1411,3188,"Master Gadrin","Minshina's Skull","Durotar","Sen'jin Village",2,"ffffffffffffffff",0},
    [817]={1411,3194,"Vel'rin Fang","Practical Prey","Durotar","Sen'jin Village",2,"ffffffffffffffff",0},
    [818]={1411,3304,"Master Vornal","A Solvent Spirit","Durotar","Sen'jin Village",2,"ffffffffffffffff",0},
    [878]={1413,3430,"Mangletooth","Tribes at War","The Barrens","Camp Taurajo",2,"ffffffffffffffff",0},
    [879]={1413,3430,"Mangletooth","Betrayal from Within","The Barrens","Camp Taurajo",2,"ffffffffffffffff",0},
    [882]={1413,3387,"Jorn Skyseer","Ishamuhale","The Barrens","Camp Taurajo",2,"ffffffffffffffff",0},
    [883]={1413,3387,"Jorn Skyseer","Lakota'mani","The Barrens","Camp Taurajo",2,"aa2aaaaa4e0ab3b2",0},
    [884]={1413,3387,"Jorn Skyseer","Owatanka","The Barrens","Camp Taurajo",2,"aa2aaaaa4e0ab3b2",0},
    [907]={1413,3387,"Jorn Skyseer","Enraged Thunder Lizards","The Barrens","Camp Taurajo",2,"ffffffffffffffff",0},
    [913]={1413,3387,"Jorn Skyseer","Cry of the Thunderhawk","The Barrens","Camp Taurajo",2,"ffffffffffffffff",0},
    [1104]={1441,4454,"Fizzle Brassbolts","Salt Flat Venom","Thousand Needles","Shimmering Flats",0,"ffffffffffffffff",0},
    [1110]={1441,4452,"Kravel Koalbeard","Rocket Car Parts","Thousand Needles","Shimmering Flats",0,"ffffffffffffffff",0},
    [3096]={1420,2122,"David Trias","Encrypted Scroll","Tirisfal Glades","Deathknell",2,"0000000000000010",4},
    [4641]={1411,3143,"Gornek","Your Place in the World","Durotar","The Den",2,"ffffffffffffffff",0},
    [5052]={1413,3430,"Mangletooth","Blood Shards of Agamaggan","The Barrens","Camp Taurajo",2,"ffffffffffffffff",0},
    [5162]={1422,10976,"Jeziba","Wrath of the Blue Flight","Western Plaguelands","Andorhal",0,"ffffffffffffffff",0},
    [5441]={1411,11378,"Foreman Thazz'ril","Lazy Peons","Durotar","Valley of Trials",2,"ffffffffffffffff",0},
    [91282]={1420,246349,"Breton Samuels","A Second Home","Tirisfal Glades","Bandarion Keep",2,"0000000000000010",2},
    [92460]={2521,251361,"Rorian the Dayseeker","Coming of Age","Shen'dar Highlands","Thendal Grove",0,"ffffffffffffffff",0},
    [92469]={2521,251361,"Rorian the Dayseeker","Return to Rorian","Shen'dar Highlands","Thendal Grove",0,"ffffffffffffffff",0},
    [92471]={2521,251366,"Aetheen of the Gales","Aetheen of the Gales","Shen'dar Highlands","Thendal Grove",0,"ffffffffffffffff",0},
    [92472]={2521,251523,"Constable Aonda","The Next Step","Shen'dar Highlands","Shen'dar Village",0,"ffffffffffffffff",0},
    [92485]={2521,251373,"Xyton Silverwind","A Student of Nature","Shen'dar Highlands","Thendal Grove",0,"ffffffffffffffff",11},
    [92529]={2521,257065,"Missionary Jasaan","Falaath Village","Shen'dar Highlands","Near the entrance to Falaath Village",0,"ffffffffffffffff",0},
    [92679]={2521,252800,"Aamelia Windfield","Blood Tithe","Shen'dar Highlands","Windfield Orchard",0,"ffffffffffffffff",0},
    [93036]={2521,251904,"Sania Silverstream","Infiltrating the Cult","Shen'dar Highlands","Shen'dar Village",0,"ffffffffffffffff",0},
    [93065]={2521,253844,"Valennia Stormfist","Prepare for Battle","Shen'dar Highlands","Gustberry Lowlands",0,"ffffffffffffffff",0},
    [93159]={2521,251684,"Strange Hermit","The Strange Hermit","Shen'dar Highlands","Shadowgale Forest",0,"ffffffffffffffff",0},
    [93320]={2521,252378,"Yorana Windyreed","Tower Defense","Shen'dar Highlands","Eastern watchtower in the Gustberry Lowlands",0,"ffffffffffffffff",0},
    [93948]={2521,252476,"Talaanis Shadowsong","Deliver the Signet","Shen'dar Highlands","Valanaar",0,"ffffffffffffffff",0},
    [94006]={2521,255853,"Urs'endris","The Great Ursera Spirit","Shen'dar Highlands","Near the falls northeast of Valanaar",0,"0000000300000000",11},
    [94013]={2521,252389,"Quel'ana Quickgale","Taming the Beast","Shen'dar Highlands","Valanaar",0,"0000000300000000",3},
    [94484]={2521,257944,"Elegael Thornpaw","Unnerving Silence","Shen'dar Highlands","Northeastern Shadowgale Forest",0,"ffffffffffffffff",0},
    [94490]={2521,257944,"Elegael Thornpaw","Ripped Missive","Shen'dar Highlands","Shadowgale Forest",0,"ffffffffffffffff",0},
    [94491]={2521,252359,"Lotheluum Starbreeze","The Fate of the Den","Shen'dar Highlands","Valanaar",0,"ffffffffffffffff",0},
    [94978]={2521,252389,"Quel'ana Quickgale","Taming the Beast","Shen'dar Highlands","Valanaar",0,"0000000300000000",3},
    [94979]={2521,252389,"Quel'ana Quickgale","Taming the Beast","Shen'dar Highlands","Valanaar",0,"0000000300000000",3},
    [95328]={1458,4607,"Father Lankester","Whispering Horror Residue","Undercity","War Quarter",2,"aa2aaaaa4e0ab3b2",0},
    [95999]={1433,344,"Magistrate Solomon","WANTED: Incinerator Gar'im","Redridge Mountains","Lakeshire",1,"55155555b1354c4d",0},
    [96075]={1434,227853,"Pix Xizzix","In Demand - Blackrock Legal Records","Stranglethorn Vale","Booty Bay",0,"ffffffffffffffff",0},
    [96638]={2521,263664,"Raan Wildwind","The Adventurer","Shen'dar Highlands","Near Shen'dar Village",0,"ffffffffffffffff",0},
    [96646]={2521,251905,"Zerril Softbreeze","Camping 101: Cooking","Shen'dar Highlands","Shen'dar Village",0,"ffffffffffffffff",0},
    [96652]={1411,265809,"Brakk","The Adventurer","Durotar","Near Razor Hill",2,"aa2aaaaa4e0ab3b2",0},
    [96822]={1411,266940,"Turroc","For Honor","Durotar","Razor Hill",2,"aa2aaaaa4e0ab3b2",0},
    [96825]={1411,3191,"Cook Torka","This Fruit Could Bite Back","Durotar","Razor Hill",2,"aa2aaaaa4e0ab3b2",0},
    [97223]={1411,7953,"Xar'Ti","Bloodtalon Matriarch","Durotar","Sen'jin Village",2,"ffffffffffffffff",0},
    [97234]={1453,2504,"Donyal Tovald","Reading Room","Stormwind City","Stormwind Library",1,"ffffffffffffffff",0},
    [97242]={1454,3348,"Kor'geld","Yelmak's Medley","Orgrimmar","Yelmak's Alchemy and Potions",2,"aa2aaaaa4e0ab3b2",0},
    [97249]={1454,268682,"Migi","Favorite Food","Orgrimmar","Behind Grommash Hold",2,"aa2aaaaa4e0ab3b2",0},
    [97279]={1411,3159,"Kzan Thornslash","Wayward Weapons","Durotar","The Den",2,"ffffffffffffffff",0},
    [97281]={1411,3293,"Rezlak","A Simmering Storm","Durotar","Near Drygulch Ravine",0,"ffffffffffffffff",0},
    [97326]={1454,268684,"Thra","Rocks to Rests","Orgrimmar","Behind Grommash Hold",2,"aa2aaaaa4e0ab3b2",0},
    [97971]={2521,257024,"Mendalass Tattermend","Camping 101: Skinning","Shen'dar Highlands","Shen'dar Village",0,"ffffffffffffffff",0},
    [98189]={1437,2104,"Captain Stoutfist","Return the Statuette","Wetlands","Menethil Keep",1,"55155555b1354c4d",0},
    [98221]={1437,2104,"Captain Stoutfist","From the Ashes","Wetlands","Menethil Keep",1,"55155555b1354c4d",0},
    [98223]={1437,2104,"Captain Stoutfist","Old Habits","Wetlands","Menethil Harbor",1,"55155555b1354c4d",0},
    [98240]={1437,270637,"Howin Kindfeather","Crimson Crate Delivery","Wetlands","Off the road east of Menethil Harbor",1,"55155555b1354c4d",0},
    [98283]={1437,1244,"Rethiel the Greenwarden","Carnage","Wetlands","The Green Belt",1,"ffffffffffffffff",0},
    [98285]={2521,251684,"Strange Hermit","Camping 101: Engineering","Shen'dar Highlands","Shadowgale Forest",0,"ffffffffffffffff",0},
    [98575]={1411,3156,"Nartok","Tainted Tablet","Durotar","Inside the Den in the Valley of Trials",2,"0000000000000080",9},
    [99123]={1411,3304,"Master Vornal","Lost in the Shadows","Durotar","Sen'jin Village",2,"aa2aaaaa4e0ab3b2",0},
}
local function eligibleRankReadyLandmark(qid,r)
    if not english() then return end
    local build,version=cohortClientBuild()
    if version~="1.60.1" or build~=71346 or value(IsInInstance)~=false then return end
    local Q=C_QuestLog
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not def or def[9]~=r[4] or def[5]~=r[8] or value(Q and Q.GetTitleForQuestID,qid)~=r[4]
        or value(Q and Q.IsOnQuest,qid)~=true then return end
    local ready=value(Q and Q.ReadyForTurnIn,qid)
    if ready~=true and ready~=1 then return end
    for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted"}) do
        local reader=Q[key]
        if type(reader)=="function" then
            local ok,state=pcall(reader,qid)
            if not ok or not (public(state,"nil") or public(state,"boolean") and not state
                or public(state,"number") and state==0) then return end
        end
    end
    local faction=value(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side or r[7]~=0 and side~=r[7] then return end
    if r[8]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
            or value(AT.QuestCatalogRaceAllows,r[8],race,side)~=true then return end
    end
    if r[9]>0 then
        if type(UnitClass)~="function" then return end
        local ok,_,_,class=pcall(UnitClass,"player")
        if not ok or not pos(class) or class~=r[9] then return end
    end
    return true
end

function AT.GetRankQuestReadyLandmark(qid,map,area,name,npc)
    local r=pos(qid) and rankReadyLandmarks[qid]
    if not r or not pos(map) or not pos(npc) or npc~=r[2] or map~=r[1]
        or not public(name,"string") or name~=r[3] or not public(area,"string") or area~=r[5] then return end
    if eligibleRankReadyLandmark(qid,r) then return r[6] end
end

-- A read-only display fallback, never a resolved point or live NPC lookup.
-- The signed quest completion-pane witness identifies the recipient even
-- if its POI is absent. It cannot supersede any existing chart or object.
function AT.GetRankQuestLandmarkReference(qid,chart,area)
    local row=pos(qid) and rankReadyLandmarks[qid]
    if not row or not public(chart,"nil")
        or not (public(area,"nil") or public(area,"string") and area==row[5])
        or not eligibleRankReadyLandmark(qid,row) then return end
    return row[3],row[5],row[6]
end

-- Exact physical hand-ins, not NPCs to target. Directions adapt native open
-- Forever quest records, witnessed object quest-pane roles and the shipped
-- endpoint references. No coordinates are encoded here.
local readyObjectActions={
    [67]={1436,"The Legend of Stalvan","Westfall",71309,"A","ffffffffffffffff",0,{"Old Footlocker"},"Search the Old Footlocker inside the Moonbrook Schoolhouse for Stalvan's records.",{}},
    [94]={1433,"A Watchful Eye","Redridge Mountains",71346,"A","ffffffffffffffff",0,{"Old Lion Statue"},"Place the Glyph of Azora at the Old Lion Statue near the Tower of Ilgalar.",{{1083,1}}},
    [95]={1431,"Sven's Revenge","Duskwood",71309,"A","ffffffffffffffff",0,{"Mound of loose dirt"},"Search the mound behind the old stump near Sven's barn at Sven's Farm.",{}},
    [248]={1433,"Looking Further","Redridge Mountains",71346,"A","ffffffffffffffff",0,{"An Empty Jar","Empty Jar"},"Climb the intact watchtower by Stonewatch Keep and place the Glyph of Azora in the jar at the top.",{{1083,1}}},
    [250]={1432,"A Dark Threat Looms","Loch Modan",71139,"A","ffffffffffffffff",0,{"Suspicious Barrel"},"Investigate the Suspicious Barrel near the eastern ramp of the Stonewrought Dam.",{}},
    [281]={1437,"Reclaiming Goods","Wetlands",71309,"A","ffffffffffffffff",0,{"Damaged Crate"},"Check the Damaged Crate among the coastal murloc hovels. This step looks for a clue, not the statuette itself.",{}},
    [284]={1437,"The Search Continues","Wetlands",71309,"A","ffffffffffffffff",0,{"Sealed Barrel"},"Continue north toward the next murloc hovels and inspect the Sealed Barrel for the missing cargo.",{}},
    [321]={1437,"Lightforge Iron","Wetlands",71309,"A","ffffffffffffffff",0,{"Waterlogged Chest"},"Open the Waterlogged Chest at the Flying Osprey wreck, south of Menethil Harbor.",{}},
    [465]={1437,"Nek'rosh's Gambit","Wetlands",71346,"A","ffffffffffffffff",0,{"Dragonmaw Catapult"},"Take the tinder to the Dragonmaw encampment and use it to light the catapult.",{{3339,1}}},
    [477]={1421,"Border Crossings","Silverpine Forest",71139,"H","ffffffffffffffff",0,{"Dalaran Crate"},"Inspect the Dalaran Crate at the supply camp north of Pyrewood Village.",{}},
    [553]={1424,"Helcular's Revenge","Hillsbrad Foothills",71346,"H","ffffffffffffffff",0,{"Helcular's Grave"},"Carry the Rod of Helcular, charged at all three flames, to Helcular's grave in Southshore.",{{3710,1}}},
    [585]={1434,"Speaking with Nezzliok","Stranglethorn Vale",71309,"H","ffffffffffffffff",0,{"Bubbling Cauldron"},"Place all three distinct trophy skulls in the Bubbling Cauldron at Grom'gol Base Camp.",{{3906,1},{3907,1},{3908,1}}},
    [586]={1434,"Speaking with Gan'zulah","Stranglethorn Vale",71309,"H","ffffffffffffffff",0,{"Bubbling Cauldron"},"Bring Ana'thek's broken armor to the Bubbling Cauldron at Grom'gol Base Camp.",{{3909,1}}},
    [595]={1434,"The Bloodsail Buccaneers","Stranglethorn Vale",71139,"","ffffffffffffffff",0,{"Bloodsail Correspondence"},"Look for the Bloodsail Correspondence in the cove just north of Booty Bay along the Savage Coast.",{}},
    [894]={1413,"Samophlange","The Barrens",71139,"H","ffffffffffffffff",0,{"Control Console"},"Use the Control Console at the Venture Company research site southwest of the Sludge Fen.",{}},
    [900]={1413,"Samophlange","The Barrens",71139,"H","ffffffffffffffff",0,{"Control Console"},"Return to the Venture Company Control Console now that all three valves are shut.",{}},
    [901]={1413,"Samophlange","The Barrens",71139,"H","ffffffffffffffff",0,{"Control Console"},"Use Tinkerer Sniggles' Console Key to open the Control Console and retrieve the samophlange.",{{5089,1}}},
    [1002]={1439,"Buzzbox 323","Darkshore",71139,"A","ffffffffffffffff",0,{"Buzzbox 323"},"Deposit the Moonstalker Fangs in Buzzbox 323 by the road bridge north of Auberdine.",{{5413,6}}},
    [2742]={1425,"Rin'ji is Trapped!","The Hinterlands",71139,"H","ffffffffffffffff",0,{"Rin'ji's Secret"},"After helping Rin'ji escape Quel'Danil Lodge, find his secret at the Overlook Cliffs to the east.",{}},
    [2882]={1446,"Cuergo's Gold","Tanaris",71139,"","ffffffffffffffff",0,{"Pirate's Treasure!"},"On the beach with the flagged mast, look for Pirate's Treasure! and open it with Cuergo's Key.",{{9275,1}}},
    [2954]={1446,"The Stone Watcher","Tanaris",71139,"","ffffffffffffffff",0,{"Uldum Pedestal"},"After learning about the Stone Watcher, interact with the Uldum Pedestal at the sealed gates.",{}},
    [2966]={1446,"Seeing What Happens","Tanaris",71139,"H","ffffffffffffffff",0,{"Uldum Pedestal"},"Take the miniature platinum discs to the Uldum Pedestal at the sealed Tanaris gates.",{{6064,1}}},
    [3844]={1449,"It's a Secret to Everybody","Un'Goro Crater",71139,"","ffffffffffffffff",0,{"A Small Pack"},"Look in the pond beside the wrecked raft for the small pack.",{}},
    [3913]={1446,"A Grave Situation","Tanaris",71309,"","ffffffffffffffff",0,{"A Conspicuous Gravestone"},"Once alive, push on the conspicuous gravestone in the Gadgetzan graveyard.",{{11136,1}}},
    [5084]={1448,"Falling to Corruption","Felwood",71139,"","ffffffffffffffff",0,{"Deadwood Cauldron"},"Examine the Deadwood Cauldron in the northern Felwood camp just past Timbermaw Hold.",{}},
    [5164]={1422,"Catalogue of the Wayward","Western Plaguelands",71346,"","ffffffffffffffff",0,{"Catalogue of the Wayward"},"Interact with the Catalogue of the Wayward and read it.",{}},
    [5231]={1422,"Target: Dalson's Tears","Western Plaguelands",71139,"H","ffffffffffffffff",0,{"Scourge Cauldron"},"Use the key at the cauldron in the field at Dalson's Tears north of Andorhal. Bring the matching empty bottle.",{{13195,1},{13187,1}}},
    [5235]={1422,"Target: Gahrron's Withering","Western Plaguelands",71139,"H","ffffffffffffffff",0,{"Scourge Cauldron"},"Use the key at the Gahrron's Withering cauldron near the Eastern Plaguelands border. Bring its own empty bottle.",{{13196,1},{13189,1}}},
    [94467]={1432,"Call of Fire","Loch Modan",71139,"A","55155555b1354c4d",7,{"Brazier of the Dormant Flame"},"Bring the Glowing Ember to the brazier atop the Shrine of Eternal Flame.",{{6653,1},{6655,1}}},
    [95805]={1412,"Grace of An'she and Mu'sha","Mulgore",71139,"H","aa2aaaaa4e0ab3b2",0,{"Ritual Fire"},"Take the Smoldering Incense to the shrine in the hills southeast of the mesa. Keep it dry and finish before it burns out.",{{277199,1}}},
    [96337]={1436,"More Valuable Than Gold","Westfall",71139,"","ffffffffffffffff",0,{"Connery's Trunk"},"After finding the Loose Floorboard, turn in at Connery's Trunk in Westfall, not back at Alcaz Prison.",{}},
    [96435]={2482,"A Fitting End","Mount Hyjal",71346,"","ffffffffffffffff",0,{"Bone Pile"},"Follow the road west of Felflick to the bone pile by the slime pools and finish the quest there.",{}},
    [5942]={1423,"Hidden Treasures","Eastern Plaguelands",71139,"","ffffffffffffffff",0,{"Joseph's Chest"},"Take Joseph's Key to Joseph's Chest behind the house in Darrowshire. Open the chest to finish.",{{15328,1}}},
    [95599]={1444,"The Old Key","Feralas",71139,"","ffffffffffffffff",0,{"Old Chest"},"Take the Old Key to the matching Old Chest. Check the pool southwest of the camp in Feralas.",{{287992,1}}},
    [231]={1431,"A Daughter's Love","Duskwood",71139,"A","ffffffffffffffff",0,{"Morgan Ladimore's Grave","Morgan Ladimore's Tomb"},"Take Sarah Ladimore's ring to Morgan Ladimore's grave in Duskwood.",{{2162,1}}},
    [264]={1421,"Until Death Do Us Part","Silverpine Forest",71139,"H","ffffffffffffffff",0,{"Yuriv's Tomb","Yuriv's Grave"},"Place Clarice's Pendant on Yuriv's Tomb at the Sepulcher, Silverpine Forest.",{{6145,1}}},
    [460]={1421,"Resting in Pieces","Silverpine Forest",71139,"H","aa2aaaaa4e0ab3b2",0,{"Shallow Grave"},"Take Alaric's Head to the unmarked grave near the stable in Fenris Keep.",{{3317,1}}},
    [461]={1421,"The Hidden Niche","Silverpine Forest",71139,"H","ffffffffffffffff",0,{"Dusty Shelf"},"Carry Alaric to the hidden alcove behind the dusty shelf in the southwestern tower of Fenris Keep.",{{3318,1}}},
    [941]={1438,"Planting the Heart","Teldrassil",71139,"A","ffffffffffffffff",0,{"Denalan's Planter"},"Plant the Tainted Heart in Denalan's Planter.",{{5217,1}}},
    [1028]={1440,"Raene's Cleansing","Ashenvale",71346,"A","ffffffffffffffff",0,{"Hidden Shrine"},"Find the shrine in the mountains southeast of Shael'dryn's glade and place Dartol's Rod inside to re-enchant it.",{{5547,1}}},
    [6024]={1423,"Hameya's Plea","Eastern Plaguelands",71139,"","ffffffffffffffff",0,{"Mound of Dirt"},"Use Hameya's Key on the mound beside the wagon behind the Undercroft.",{{15767,1}}},
    -- Exact native-ready NPC-pane object take evidence, Efficient Games CC BY 4.0.
    -- Pinned d74e924305bd6b602a99ee6973e0d3b0c6b6ea89. Names, tool requirements and scope only, no new map points.
    [72]={1453,"The Legend of Stalvan","Stormwind City",71346,"A","ffffffffffffffff",0,{"Sealed Crate"},"Inspect the Sealed Crate in Stormwind for the clue in the packed Flintridge possessions.",{},exactBuilds={[71346]=true}}, -- observed object 1561
    [285]={1437,"Search More Hovels","Wetlands",71309,"A","ffffffffffffffff",0,{"Half-buried Barrel"},"Search the Half-buried Barrel in the next group of murloc hovels to the north for the statuette trail.",{},exactBuilds={[71309]=true}}, -- observed object 259
    [926]={1413,"Flawed Power Stone","The Barrens",71139,"H","ffffffffffffffff",0,{"Flawed Power Stones"},"Collect the quest stone from the pile of Flawed Power Stones in the Barrens.",{},exactBuilds={[71139]=true}}, -- observed object 5620
    [2741]={1446,"The Super Egg-O-Matic","Tanaris",71139,"","ffffffffffffffff",0,{"Egg-O-Matic"},"Use the Egg-O-Matic in Tanaris with a Hippogryph Egg in your bags.",{{8564,1}},exactBuilds={[71139]=true,[71346]=true}}, -- observed object 142071
    [4561]={1458,"Testing for Impurities - Un'Goro Crater","Undercity",71309,"","ffffffffffffffff",0,{"Testing Equipment"},"Take the Un'Goro Slime Sample to the Testing Equipment in the Undercity, not to the Felwood sampling site.",{{12235,1}},exactBuilds={[71309]=true}}, -- observed object 175265
    [4661]={1458,"Testing for Corruption - Felwood","Undercity",71139,"","ffffffffffffffff",0,{"Testing Equipment"},"Take the Felwood Slime Sample to the Testing Equipment in the Undercity.",{{12230,1}},exactBuilds={[71139]=true}}, -- observed object 174848
    [5021]={1422,"Better Late Than Never","Western Plaguelands",71139,"","ffffffffffffffff",0,{"Janice's Parcel"},"Look for Janice's Parcel near where her horse was kept, rather than upstairs with the apparition.",{},exactBuilds={[71139]=true}}, -- observed object 175894
    [5058]={1422,"Mrs. Dalson's Diary","Western Plaguelands",71139,"","ffffffffffffffff",0,{"Mrs. Dalson's Diary"},"Read Mrs. Dalson's Diary in the Western Plaguelands. The outhouse and cabinet are separate interactions.",{},exactBuilds={[71139]=true}}, -- observed object 175926
    [5059]={1422,"Locked Away","Western Plaguelands",71139,"","ffffffffffffffff",0,{"Outhouse"},"Use the Dalson Outhouse Key on the Outhouse. Save the cabinet key for its separate step.",{{12738,1}},exactBuilds={[71139]=true}}, -- observed object 175925
    [5060]={1422,"Locked Away","Western Plaguelands",71139,"","ffffffffffffffff",0,{"Locked Cabinet"},"Use the Dalson Cabinet Key on the Locked Cabinet. The outhouse takes a different key.",{{12739,1}},exactBuilds={[71139]=true}}, -- observed object 175924
    [5229]={1422,"Target: Felstone Field","Western Plaguelands",71139,"H","ffffffffffffffff",0,{"Scourge Cauldron"},"Use the Felstone Field Cauldron Key at the Felstone Field cauldron northwest of Andorhal, with the Empty Felstone Field Bottle ready.",{{13194,1},{13186,1}},exactBuilds={[71139]=true,[71346]=true}}, -- observed object 176361
    [5233]={1422,"Target: Writhing Haunt","Western Plaguelands",71139,"H","ffffffffffffffff",0,{"Scourge Cauldron"},"Use the Writhing Haunt Cauldron Key on the cauldron east of Andorhal, with the Empty Writhing Haunt Bottle ready.",{{13197,1},{13188,1}},exactBuilds={[71139]=true}}, -- observed object 176393
}
local function readyObjectMap(chart,wanted)
    if public(chart,"nil") then return true end
    if not pos(chart) then return false end
    for _=1,4 do
        if chart==wanted then return true end
        local info=value(C_Map and C_Map.GetMapInfo,chart)
        local up=public(info,"table") and info.parentMapID
        if not pos(up) or up==chart then return false end
        chart=up
    end
    return false
end
function AT.GetRankQuestReadyObjectAction(qid,chart,area,name,npcOnly)
    local p=pos(qid) and readyObjectActions[qid]
    if not p or not english() then return end
    local build,version=cohortClientBuild()
    if version~="1.60.1" or (build~=71139 and build~=71309 and build~=71346) or build<p[4] then return end
    local Q=C_QuestLog
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local title=value(Q and Q.GetTitleForQuestID,qid)
    if not def or def[9]~=p[2] or title~=nil and title~=p[2]
        or value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.IsFailed,qid)==true
        or value(Q and Q.IsQuestDisabledForSession,qid)==true or value(Q and Q.IsQuestFlaggedCompleted,qid)==true then return end
    local ready=value(Q and Q.ReadyForTurnIn,qid)
    if ready~=true and ready~=1 then return end
    if p.exactBuilds then
        -- New object-role facts are pinned to independently supported builds.
        -- The ready state must be readable and confirmed for the same native quest.
        if p.exactBuilds[build]~=true or title~=p[2] or def[5]~=p[6] or value(IsInInstance)~=false then return end
        for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted"}) do
            local reader=Q[key]
            if type(reader)=="function" then
                local ok,state=pcall(reader,qid)
                if not ok or not (public(state,"nil") or public(state,"boolean") and not state
                    or public(state,"number") and state==0) then return end
            end
        end
    end
    local faction=value(UnitFactionGroup,"player")
    local side=faction=="Alliance" and "A" or faction=="Horde" and "H"
    if not side or p[5]~="" and p[5]~=side then return end
    if p[7]>0 then
        if type(UnitClass)~="function" then return end
        local ok,_,_,class=pcall(UnitClass,"player")
        if not ok or not pos(class) or class~=p[7] then return end
    end
    if p[6]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
            or value(AT.QuestCatalogRaceAllows,p[6],race,side=="H" and 2 or 1)~=true then return end
    end
    if value(IsInInstance)==true or not readyObjectMap(chart,p[1])
        or not (public(npcOnly,"nil") or public(npcOnly,"boolean") and npcOnly==false) then return end
    if not public(name,"nil") then
        if not public(name,"string") then return end
        local want=normalize(name)
        if want~="" then
            local matched
            for _,alias in ipairs(p[8]) do if want==normalize(alias) then matched=true;break end end
            if not matched then return end
        end
    end
    local chartName
    if public(chart,"nil") and not public(area,"nil") then
        if not public(area,"string") then return end
        if area~="" and area~=p[3] then
            local info=value(C_Map and C_Map.GetMapInfo,p[1])
            chartName=public(info,"table") and info.name
            if not (public(chartName,"string") and chartName==area) then return end
        end
    end
    local getCount=C_Item and C_Item.GetItemCount or GetItemCount
    for _,need in ipairs(p[10]) do
        local count=value(getCount,need[1],false,false,false,false)
        if not public(count,"number") or count%1~=0 or count<need[2] then return end
    end
    if qid==3913 then
        local dead=value(UnitIsDeadOrGhost,"player")
        if dead==true then return "Resurrect first. Then push on the conspicuous gravestone in the Gadgetzan graveyard." end
        if dead==false then return "Push on the conspicuous gravestone in the Gadgetzan graveyard." end
    end
    return p[9]
end

local fieldRecordFields={"objectiveID","objectiveId"}
local fieldGenericSubject={"objectID","objectId"}
local fieldNPCSubject={"npcID","npcId","creatureID","creatureId","monsterID","monsterId"}
local fieldAreaSubject={"areaTriggerID","areaTriggerId","areaTriggerEnterID","areaTriggerEnterId"}
local fieldCriteriaSubject={"criteriaTreeID","criteriaTreeId"}
local fieldItemSubject={"itemID","itemId"}
local fieldNonSubjects={"gameObjectID","gameObjectId","worldObjectID","worldObjectId","spellID","spellId"}
local fieldTypedSubjects={fieldNPCSubject,fieldAreaSubject,fieldCriteriaSubject,fieldItemSubject,fieldNonSubjects}
-- Exact pending dialogue roles from English Forever 1.60.1.71346 native
-- quest templates and corroborated actor identities (Efficient Games, CC BY
-- 4.0). Only the Rank wrapper uses this data. The existing secure exact-ID
-- selector still requires a real nearby creature and a hardware click.
do
local verifiedRankContacts={
    [79242]={"No Honor Among Thieves",405,"ffffffffffffffff","",0,{
        {445980,215655,"found illari duskfeather",3,1,"Illari Duskfeather",1,0},
    }},
    [79970]={"Aeonas the Vindicated",0,"55155555b1354c4d","Alliance",2,{
        {446941,218160,"meet aeonas at the cathedral of light in stormwind",3,0,"Aeonas",1,0},
    }},
    [86326]={"Desert Power",3428,"ffffffffffffffff","",0,{
        {456492,234539,"speak to selestrasza",3,0,"Selestrasza",1,0},
    }},
    [91208]={"Coming to Terms",0,"0000000000000010","Horde",2,{
        {462326,246143,"offer aid to the frightened paladin",0,1,"Frightened Paladin",1,0},
    }},
    [92595]={"The Windshapers",16593,"aa2aaaaa4e0ab3b2","Horde",0,{
        {465192,251902,"listen to illaya",0,0,"Illaya Amberwind",1,0},
    }},
    [92596]={"The High Order",16593,"55155555b1354c4d","Alliance",0,{
        {465191,251903,"listen to rathiril sunlance",0,0,"Rathiril Sunlance",1,0},
    }},
    [93739]={"Exploring the Horde",1637,"0000000200000000","Horde",0,{
        {467266,3230,"obtain instructions from nazgrel",0,0,"Nazgrel",1,0},
        {479027,10181,"speak with lady sylvanas windrunner",0,3,"Lady Sylvanas Windrunner",1,467266},
    }},
    [93963]={"Exploring the Alliance",1519,"0000000100000000","Alliance",0,{
        {479017,275491,"receive instructions from randal emerson",0,0,"Randal Emerson",1,0},
    }},
    [95034]={"The Debt",0,"0000000000000010","Horde",2,{
        {469647,259620,"speak with lumina windsinger",0,3,"Lumina Windsinger",1,0},
    }},
    [96799]={"A Heavy Responsibility",4,"55155555b1354c4d","Alliance",0,{
        {474290,266593,"speak with sergeant danneth",3,0,"Sergeant Danneth",1,0},
    }},

}
local function rankContactCounter(o,q,r,done)
    if not public(o,"table") or not public(o.type,"string") or not public(o.text,"string") or #o.text>190
        or not public(o.finished,"boolean") or o.finished~=done or o.text:find("|H",1,true) then return end
    local t=r[4]
    if t==0 and o.type~="monster" or t==3 and o.type~="talkTo" and o.type~="talk" then return end
    local n,h=o.numRequired,o.numFulfilled
    if not public(n,"number") or n~=r[7] or not public(h,"number") or h~=(done and n or 0)
        or cleanObjective(o.text)~=r[3] then return end
    local sh,sn=o.text:match("(%d+)%s*/%s*(%d+)")
    if sh and (tonumber(sh)~=h or tonumber(sn)~=n) then return end
    if not nativeActionIdentity(o,fieldRecordFields,r[1]) or not nativeActionIdentity(o,fieldNPCSubject,r[2])
        or not nativeActionIdentity(o,fieldGenericSubject,r[2]) or not nativeActionIdentity(o,{"questID","questId"},q) then return end
    for _,fields in ipairs(fieldTypedSubjects) do
        if fields~=fieldNPCSubject then
            for _,k in ipairs(fields) do if not public(o[k],"nil") then return end end
        end
    end
    for _,k in ipairs({"objectiveType","typeID","typeId"}) do
        local v=o[k]
        if not (public(v,"nil") or public(v,"number") and v==t) then return end
    end
    for _,k in ipairs({"storageIndex","objectiveStorageIndex"}) do
        local v=o[k]
        if not (public(v,"nil") or public(v,"number") and v==r[5]) then return end
    end
    for _,k in ipairs({"hidden","isHidden","isLocked","isAvailable"}) do
        local v=o[k]
        if not (public(v,"nil") or public(v,"boolean") and v==(k=="isAvailable")) then return end
    end
    return true
end
signedRankContact=function(q,o,label,list)
    local p=pos(q) and verifiedRankContacts[q]
    if not p then return end
    local locale=value(GetLocale)
    local build,version=cohortClientBuild()
    if locale~="enUS" and locale~="enGB" or build~=71346
        or not public(version,"string") or version~="1.60.1" then return end
    local line=public(label,"string") and #label<=190 and cleanObjective(label)
    local r
    for _,row in ipairs(p[6]) do
        if row[3]==line then r=row;break end
    end
    if not r then return end
    -- A recognized exact current contact never falls back to a different
    -- same-named actor if this particular record is stale or contradictory.
    if not rankContactCounter(o,q,r,false) or not public(list,"table") or #list<1 or #list>12 then return true end
    local Q=C_QuestLog
    if not Q or value(Q.IsOnQuest,q)~=true or value(Q.GetTitleForQuestID,q)~=p[1] then return true end
    for _,key in ipairs({"ReadyForTurnIn","IsQuestFlaggedCompleted","IsFailed","IsQuestDisabledForSession"}) do
        if value(Q[key],q)~=false then return true end
    end
    local complete=value(Q.IsComplete,q)
    if not (public(complete,"boolean") and not complete or public(complete,"number") and complete==0) then return true end
    local index=value(Q.GetLogIndexForQuestID,q)
    local info=pos(index) and value(Q.GetInfo,index)
    if not public(info,"table") or not pos(info.questID) or info.questID~=q
        or not public(info.title,"string") or info.title~=p[1] then return true end
    for _,key in ipairs({"isHidden","isHeader","isBounty","isTask","isAutoComplete","isComplete"}) do
        local v=info[key]
        if not (public(v,"nil") or public(v,"boolean") and not v
            or key=="isComplete" and public(v,"number") and v==0) then return true end
    end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q]
    if def and (def[3]~=p[2] or def[5]~=p[3] or def[9]~=p[1]) then return true end
    local side=value(UnitFactionGroup,"player")
    if not public(side,"string") or side~="Alliance" and side~="Horde" or p[4]~="" and side~=p[4] then return true end
    if p[3]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return true end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
            or value(AT.QuestCatalogRaceAllows,p[3],race,side=="Alliance" and 1 or 2)~=true then return true end
    end
    if p[5]>0 then
        if type(UnitClass)~="function" then return true end
        local ok,_,_,class=pcall(UnitClass,"player")
        if not ok or not pos(class) or class~=p[5] then return true end
    end
    local before
    if r[8]~=0 then
        for _,row in ipairs(p[6]) do if row[1]==r[8] then before=row;break end end
        if not before then return true end
    end
    local occurrences,prior,member=0,0,false
    for index,live in pairs(list) do
        if not pos(index) or index>#list or not public(live,"table") or not public(live.text,"string") then return true end
        if live==o then member=true end
        local caption=cleanObjective(live.text)
        if caption==r[3] then
            occurrences=occurrences+1
        elseif before and caption==before[3] then
            if not rankContactCounter(live,q,before,true) then return true end
            prior=prior+1
        end
    end
    if not member or occurrences~=1 or before and prior~=1 then return true end
    local model=mob(r[2])
    local display=model and normalize(model[1])==normalize(r[6]) and model[5] or nil
    return true,r[6],r[2],display
end
end

-- Exact English Forever MinReputation counters (not rewards, War toggles, or
-- addon gates); extracted from pinned native 71139/71309/71346, CC BY 4.0.
local rankReputationRequirements={
    -- Current exact minimum-standing counters missing from the earlier carryover.
    -- Efficient Games, CC BY 4.0, native quest blobs 67ff21f8 / 514a138d / 6870e125.
    -- Eligibility says nothing about current raid access or unaccepted offers.
    [1367]={"Magram Alliance",405,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},381144,93,5,exact=true},
    [1369]={"Broken Tears",405,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},381562,93,5,exact=true},
    [8059]={"Paragons of Power: The Demoniac's Wraps",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},382925,270,5,exact=true,class=9},
    [8062]={"Paragons of Power: The Predator's Bracers",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},383023,270,5,exact=true,class=3},
    [8064]={"Paragons of Power: The Haruspex's Belt",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},383135,270,6,exact=true,class=11},
    [8074]={"Paragons of Power: The Augur's Belt",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},382980,270,6,exact=true,class=7},
    [8265]={"Defiler's Advanced Care Package",3358,"ffffffffffffffff","Horde",{[71139]=true,[71309]=true,[71346]=true},384717,510,5,exact=true},
    [8485]={"The Brokering of Peace",1769,"aa2aaaaa4e0ab3b2","Horde",{[71139]=true,[71309]=true,[71346]=true},382143,576,8,exact=true},
    [9122]={"The Dread Citadel - Naxxramas",139,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},382874,529,7,exact=true},
    [92841]={"Valley of Bones",16651,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},465669,93,6,exact=true},
    [92894]={"Bone Raising",16651,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},465788,93,6,exact=true},
    [93125]={"Going Home",16651,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},466183,92,6,exact=true},
    [1368]={"Gelkis Alliance",405,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},381185,92,5},
    [1370]={"Stealing Supplies",405,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},381629,92,5},
    [1371]={"Gizmo for Warug",405,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},381762,93,5},
    [1373]={"Ongeku",405,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},381230,92,5},
    [1382]={"Strange Alliance",405,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},381571,92,5},
    [1384]={"Raid on the Kolkar",405,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},381348,92,5},
    [1385]={"Brutal Politics",405,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},381398,93,5},
    [1386]={"Assault on the Kolkar",405,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},381577,93,5},
    [5504]={"Mantles of the Dawn",28,"ffffffffffffffff","",{[71139]=true,[71346]=true},381749,529,7},
    [5507]={"Mantles of the Dawn",28,"ffffffffffffffff","",{[71139]=true,[71346]=true},381773,529,7},
    [5513]={"Mantles of the Dawn",139,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},382839,529,7},
    [5517]={"Chromatic Mantle of the Dawn",139,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},381631,529,8},
    [8057]={"Paragons of Power: The Haruspex's Bracers",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},383093,270,5},
    [8058]={"Paragons of Power: The Vindicator's Armguards",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},383084,270,5},
    [8060]={"Paragons of Power: The Illusionist's Wraps",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},382897,270,5},
    [8061]={"Paragons of Power: The Confessor's Wraps",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},383182,270,5},
    [8065]={"Paragons of Power: The Haruspex's Tunic",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},382986,270,7},
    [8067]={"Paragons of Power: The Predator's Mantle",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},382951,270,7},
    [8068]={"Paragons of Power: The Illusionist's Mantle",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},383120,270,6},
    [8069]={"Paragons of Power: The Illusionist's Robes",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},383184,270,7},
    [8071]={"Paragons of Power: The Confessor's Mantle",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},383141,270,7},
    [8072]={"Paragons of Power: The Madcap's Mantle",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},383025,270,6},
    [8073]={"Paragons of Power: The Madcap's Tunic",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},382899,270,7},
    [8076]={"Paragons of Power: The Demoniac's Mantle",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},383099,270,6},
    [8077]={"Paragons of Power: The Demoniac's Robes",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},383147,270,7},
    [8078]={"Paragons of Power: The Vindicator's Belt",19,"ffffffffffffffff","",{[71139]=true,[71346]=true},383046,270,6},
    [8079]={"Paragons of Power: The Vindicator's Breastplate",19,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},383410,270,7},
    [8261]={"Arathor Standard Care Package",3358,"ffffffffffffffff","Alliance",{[71139]=true,[71309]=true,[71346]=true},384280,509,5},
    [8263]={"Defiler's Basic Care Package",3358,"ffffffffffffffff","Horde",{[71139]=true,[71309]=true,[71346]=true},383722,510,5},
    [8470]={"Deadwood Ritual Totem",361,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},384186,576,4},
    [8471]={"Winterfall Ritual Totem",618,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},384105,576,4},
    [8481]={"The Root of All Evil",1769,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},381714,576,8},
    [92743]={"A Conqueror's Crown",405,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},465539,93,5},
    [92754]={"A New Need for Shadow Protection",405,"ffffffffffffffff","",{[71139]=true,[71346]=true},465560,93,5},
    [92818]={"Big, No, MASSIVE Iron Axes",405,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},465591,93,5},
    [92846]={"Outcast Necromancers",16651,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},465674,93,6},
    [92847]={"Corrupting Tears",16651,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},465681,93,6},
    [92873]={"Proof of Concept",16651,"ffffffffffffffff","",{[71139]=true,[71346]=true},465735,93,6},
    [93034]={"Valley of Bones",16651,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},465977,92,6},
    [93035]={"Ravaging Ravagers",16651,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},465979,92,6},
    [93037]={"Outing Outcasts",16651,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},465981,92,6},
    [93041]={"Facing the Truth",16651,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},465989,92,6},
    [93044]={"A Cleansing Cry",405,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},465992,92,6},
    [93045]={"Test Your Theory",405,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},466000,92,6},
    [93058]={"Saving Our Own",16651,"ffffffffffffffff","",{[71139]=true,[71346]=true},466021,92,6},
    [93066]={"Bristleback Retreat",16651,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},466042,93,6},
    [93128]={"Khan Jehn",405,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},466189,92,6},
    [93129]={"Threat of Starvation",16651,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},466191,93,6},
    [93188]={"Return to Orgrul",16651,"ffffffffffffffff","",{[71139]=true,[71346]=true},473357,93,6},
    [93196]={"Khan Jehn",405,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},466303,93,6},
    [93226]={"Buying Friendship: Magram",405,"ffffffffffffffff","Alliance",{[71139]=true,[71309]=true,[71346]=true},472290,93,4},
    [93227]={"Buying Friendship: Gelkis",405,"ffffffffffffffff","Alliance",{[71139]=true,[71309]=true,[71346]=true},472288,92,4},
    [94504]={"Barkskin Beginnings",616,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},468839,2747,4},
    [94872]={"Buying Friendship: Magram",405,"ffffffffffffffff","Horde",{[71139]=true,[71309]=true,[71346]=true},472291,93,4},
    [94873]={"Buying Friendship: Gelkis",405,"ffffffffffffffff","Horde",{[71139]=true,[71309]=true,[71346]=true},472289,92,4},
    [96666]={"Burrow Bonding",616,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},473851,2747,5},
    [98911]={"Darkspear's Standard Care Package",16606,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},478937,2798,5},
    [98912]={"Darkspear's Advanced Care Package",16606,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},478938,2798,5},
    [98913]={"Theramore Basic Care Package",16606,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},478939,2799,5},
    [98914]={"Theramore Standard Care Package",16606,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},478940,2799,5},
    [98915]={"Theramore Advanced Care Package",16606,"ffffffffffffffff","",{[71139]=true,[71346]=true},478950,2799,5},
}
local rankStandingName={"Hated","Hostile","Unfriendly","Neutral","Friendly","Honored","Revered","Exalted"}
local rankStandingEdge={-42000,-6000,-3000,0,3000,9000,21000,42000}
function AT.ReadRankQuestFactionStanding(factionID)
    if not pos(factionID) then return false end
    local data=value(C_Reputation and C_Reputation.GetFactionDataByID,factionID)
    if not public(data,"table") or not pos(data.factionID) or data.factionID~=factionID
        or not public(data.isHeader,"boolean") or data.isHeader
        or not public(data.name,"string") or data.name=="" or #data.name>160 or data.name:find("[|\n\r]") then return false end
    local current,points=data.reaction,data.currentStanding
    if not pos(current) or not rankStandingName[current] then return false end
    local bottom,top=data.currentReactionThreshold,data.nextReactionThreshold
    -- Ordinary reputation shares these absolute edges. If a client changes
    -- its scale or omits the exact bar fields, keep the native named rank
    -- but do not guess a point deficit. No points are needed at Exalted.
    if not (current<8 and public(bottom,"number") and bottom==rankStandingEdge[current]
        and public(top,"number") and top==rankStandingEdge[current+1] and public(points,"number")
        and points%1==0 and points>=bottom and points<top) then points=nil end
    return {data.name,current,points}
end
local rankFactionFields={"factionID","factionId","reputationFactionID","reputationFactionId","objectID","objectId"}
local rankStandingAliases={reputation=true,minReputation=true,minimumReputation=true,maxReputation=true,maximumReputation=true}
local function rankStandingLiveCompatible(list,p,qid)
    if public(list,"nil") then return true end
    if not public(list,"table") or #list>25 then return false end
    local seen
    for _,o in ipairs(list) do
        if not public(o,"table") then return false end
        local typ,kind=o.objectiveType,o.type
        if not (public(typ,"nil") or public(typ,"number")) or not (public(kind,"nil") or public(kind,"string")) then return false end
        if typ==6 or typ==7 or rankStandingAliases[kind] then
            if p.exact then
                if not rankStandingAliases[kind] and not public(kind,"nil") then return false end
                for _,key in ipairs({"typeId","typeID"}) do
                    local field=o[key]
                    if not public(field,"nil") and (not public(field,"number") or field~=6) then return false end
                end
                for _,key in ipairs({"questID","questId"}) do
                    local raw=o[key]
                    if not public(raw,"nil") and (not pos(raw) or raw~=qid) then return false end
                end
                for _,key in ipairs({"hidden","isHidden","isLocked","isAvailable"}) do
                    local bit=o[key]
                    if not public(bit,"nil") and (not public(bit,"boolean") or bit==(key~="isAvailable")) then return false end
                end
            end
            if seen or typ==7 or kind=="maxReputation" or kind=="maximumReputation"
                or typ~=nil and typ~=6
                or not nativeActionIdentity(o,fieldRecordFields,p[6])
                or not nativeActionIdentity(o,rankFactionFields,p[7]) then return false end
            local n=o.numRequired
            if not (public(n,"nil") or public(n,"number") and (n==1 or n==rankStandingEdge[p[8]])) then return false end
            seen=true
        end
    end
    return true
end
function AT.GetRankQuestStandingGate(qid,list,ready,batch)
    local p=pos(qid) and rankReputationRequirements[qid]
    if not p or not english() or not batch then return end
    local b,v=cohortClientBuild()
    if not public(v,"string") or v~="1.60.1" or not p[5][b] then return end
    local Q=C_QuestLog
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local title=value(Q and Q.GetTitleForQuestID,qid)
    if not def or def[9]~=p[1] or def[3]~=p[2] or def[5]~=p[3] or title~=nil and title~=p[1]
        or value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.IsFailed,qid)==true
        or value(Q and Q.IsQuestDisabledForSession,qid)==true or value(Q and Q.IsQuestFlaggedCompleted,qid)==true then return end
    local side=value(UnitFactionGroup,"player")
    if side~="Alliance" and side~="Horde" or p[4]~="" and p[4]~=side then return end
    if p[3]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
            or value(AT.QuestCatalogRaceAllows,p[3],race,side=="Horde" and 2 or 1)~=true then return end
    end
    if p.exact then
        -- A parent quest and its mode must be genuinely current. Fall back
        -- without new standing claims if this native state is masked.
        if not public(title,"string") or title~=p[1] then return end
        for _,status in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted"}) do
            local read=Q and Q[status]
            if type(read)=="function" then
                local ok,flag=pcall(read,qid)
                if not ok or not public(flag,"nil") and not (public(flag,"boolean") and not flag
                    or public(flag,"number") and flag==0) then return end
            elseif read~=nil then return end
        end
        local readiness=Q and Q.ReadyForTurnIn
        if type(readiness)=="function" then
            local ok,state=pcall(readiness,qid)
            if not ok or not (public(state,"nil") or public(state,"boolean")
                or public(state,"number") and (state==0 or state==1)) then return end
        elseif readiness~=nil then return end
        if p.class then
            if type(UnitClass)~="function" then return end
            local ok,_,_,cls=pcall(UnitClass,"player")
            if not ok or not pos(cls) or cls~=p.class then return end
        end
    end
    if ready then list=value(Q and Q.GetQuestObjectives,qid) end
    if not rankStandingLiveCompatible(list,p,qid) then return end
    local faction,goal=p[7],p[8]
    if batch.snapshot[faction]==nil then batch.snapshot[faction]=AT.ReadRankQuestFactionStanding(faction) end
    local standing=batch.snapshot[faction]
    local old=batch.pointGoals[faction]
    local goalPoints=rankStandingEdge[goal]
    batch.pointGoals[faction]=old and math.max(old,goalPoints) or goalPoints
    local wanted=rankStandingName[goal]
    if not standing then return "Requires "..wanted.." reputation (current standing unavailable).","unknown" end
    local name,reaction,points=standing[1],standing[2],standing[3]
    local current=rankStandingName[reaction]
    if reaction>=goal then return name..": "..current.." (requires "..wanted.." or higher).","met" end
    local nativeReady=value(Q and Q.ReadyForTurnIn,qid)
    if nativeReady==true or nativeReady==1 or ready then
        -- The native Ready state controls the quest, never this annotation.
        return name..": recorded requirement "..wanted..". Verify at hand-in.","unknown"
    end
    local deficit=points and goalPoints-points
    local tail=""
    if deficit and deficit>0 then
        local shown=value(BreakUpLargeNumbers,deficit)
        if not public(shown,"string") or shown=="" then shown=tostring(deficit) end
        tail="; "..shown..(deficit==1 and " point short" or " points short")
    end
    return name..": "..current.." (needs "..wanted..tail..").","below"
end

local function nativeFieldMatch(o,rule,caption)
    if caption~=rule[1] or not public(o.type,"string") then return false end
    local kind,want=o.type,rule[4]
    local area=want=="areaTriggerEnter"
    local counter=want=="monster" or want=="item"
    if kind~=want and not (want=="talkTo" and kind=="talk")
        and not (area and (kind=="event" or kind=="areatrigger" or kind=="areaTrigger")) then return false end
    local typ=o.objectiveType
    if not public(typ,"nil") and not (public(typ,"number") and typ==rule[5]) then return false end
    if not nativeActionIdentity(o,fieldRecordFields,rule[2]) or not nativeActionIdentity(o,fieldGenericSubject,rule[3]) then return false end
    local fields=area and fieldAreaSubject or want=="item" and fieldItemSubject
        or ((want=="talkTo" or counter) and fieldNPCSubject or fieldCriteriaSubject)
    if not nativeActionIdentity(o,fields,rule[3]) then return false end
    for _,family in ipairs(fieldTypedSubjects) do
        if family~=fields then
            for _,k in ipairs(family) do if not public(o[k],"nil") then return false end end
        end
    end
    local n,got=o.numRequired,o.numFulfilled
    local function needs(v)
        -- Native area-entry templates store amount zero. The objective
        -- tracker may represent the same event as a binary counter.
        return public(v,"number") and (v==rule[6] or area and rule[6]==0 and v==1)
    end
    if counter then
        if not needs(n) or not public(got,"number") or got%1~=0 or got<0 or got>=n then return false end
    else
        if not public(n,"nil") and not needs(n) then return false end
        if not public(got,"nil") and not (public(got,"number") and got==0) then return false end
    end
    local a,b=o.text:match("(%d+)%s*/%s*(%d+)")
    if a and (tonumber(a)~=(counter and got or 0) or not needs(tonumber(b)) or n~=nil and tonumber(b)~=n) then return false end
    return true
end
function AT.GetRankQuestNativeFieldHint(qid,o)
    local p=pos(qid) and verifiedFieldHints[qid]
    if not p or not english() or not public(o,"table") or not public(o.finished,"boolean") or o.finished
        or not public(o.text,"string") or #o.text>190 then return end
    local caption=cleanObjective(o.text)
    if not caption then return end
    caption=caption:gsub("[%.!]+$","")
    local rule
    for i=3,#p do
        if nativeFieldMatch(o,p[i],caption) then
            if rule then return end
            rule=p[i]
        end
    end
    if not rule then return end
    local build,version=cohortClientBuild()
    if not public(version,"string") or version~="1.60.1"
        or (build~=71139 and build~=71309 and build~=71346) or build<rule[7] then return end
    local Q=C_QuestLog
    local definition=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local title=value(Q and Q.GetTitleForQuestID,qid)
    if not definition or definition[9]~=p[1] or title~=nil and title~=p[1]
        or value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.IsFailed,qid)==true
        or value(Q and Q.IsQuestDisabledForSession,qid)==true or value(Q and Q.IsQuestFlaggedCompleted,qid)==true
        or value(Q and Q.ReadyForTurnIn,qid)==true then return end
    local faction=value(UnitFactionGroup,"player")
    if faction~="Horde" and faction~="Alliance" then return end
    if p[2]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96) or
            value(AT.QuestCatalogRaceAllows,p[2],race,faction=="Horde" and 2 or 1)~=true then return end
    end
    return rule[8]
end

-- Recorded Forever build 71346 quest descriptions and exact creature IDs.
-- These are verbal landmarks, never spawn positions, routes or target changes.
local exactHuntLandmarks={
    -- Exact native combat preparation / locations for active b71346 objectives.
    -- Efficient Games CC BY 4.0; quests 6870e125d9e7f0b19f3a300e18d5bc9f1edea639.
    -- Ashen Acolyte recorded chart also verified in captured objective progress
    -- 1c29d29407b1ff6449efefce2ed9b7ec18bacf53; not a pin, spawn or tooltip action.
    [4971]={"A Matter of Time",28,"ffffffffffffffff",0,0,{{382090,10717,"Temporal Parasite",15,"Use the Temporal Displacer at an Andorhal silo to reveal the Temporal Parasites."}}},
    [8966]={"The Left Piece of Lord Valthalak's Amulet",1583,"ffffffffffffffff",0,0,{{384919,16080,"Mor Grayhoof",1,"Use the Brazier of Beckoning to summon Mor Grayhoof if he has not appeared yet."}}},
    [8967]={"The Left Piece of Lord Valthalak's Amulet",2557,"ffffffffffffffff",0,0,{{384698,16097,"Isalien",1,"Use the Brazier of Beckoning to summon Isalien if she has not appeared yet."}}},
    [8968]={"The Left Piece of Lord Valthalak's Amulet",2017,"ffffffffffffffff",0,0,{{384404,16101,"Jarien",1,"The Brazier of Beckoning starts Jarien and Sothos's shared encounter. If one is already defeated, finish the remaining boss."},{384405,16102,"Sothos",1,"The Brazier of Beckoning starts Jarien and Sothos's shared encounter. If one is already defeated, finish the remaining boss."}}},
    [8969]={"The Left Piece of Lord Valthalak's Amulet",2057,"ffffffffffffffff",0,0,{{385059,16118,"Kormok",1,"Use the Brazier of Beckoning to summon Kormok if he has not appeared yet."}}},
    [8989]={"The Right Piece of Lord Valthalak's Amulet",1583,"ffffffffffffffff",0,0,{{384565,16080,"Mor Grayhoof",1,"Use the Brazier of Beckoning to summon Mor Grayhoof if he has not appeared yet."}}},
    [8990]={"The Right Piece of Lord Valthalak's Amulet",2557,"ffffffffffffffff",0,0,{{384736,16097,"Isalien",1,"Use the Brazier of Beckoning to summon Isalien if she has not appeared yet."}}},
    [8991]={"The Right Piece of Lord Valthalak's Amulet",2017,"ffffffffffffffff",0,0,{{384602,16101,"Jarien",1,"The Brazier of Beckoning starts Jarien and Sothos's shared encounter. If one is already defeated, finish the remaining boss."},{384603,16102,"Sothos",1,"The Brazier of Beckoning starts Jarien and Sothos's shared encounter. If one is already defeated, finish the remaining boss."}}},
    [8992]={"The Right Piece of Lord Valthalak's Amulet",2057,"ffffffffffffffff",0,0,{{384630,16118,"Kormok",1,"Use the Brazier of Beckoning to summon Kormok if he has not appeared yet."}}},
    [8995]={"Mea Culpa, Lord Valthalak",1583,"ffffffffffffffff",0,0,{{384797,16042,"Lord Valthalak",1,"Use the Brazier of Beckoning to summon Lord Valthalak if he is not already present. Save the amulet for after his defeat."}}},
    [86792]={"Thinning Their Forces",16,"ffffffffffffffff",0,0,{{457426,236874,"Legashi Hellraiser",6,"Search inside Legashi Stronghold in Azshara."},{457428,236867,"Legashi Soulstealer",4,"Search inside Legashi Stronghold in Azshara."},{457427,236876,"Legashi Blackguard",2,"Search inside Legashi Stronghold in Azshara."}}},
    [86814]={"Blackmaw Counter-Offensive",16,"ffffffffffffffff",1,0,{{457456,235892,"Prince Halanox",1,"Plant the Timbermaw War Banner at Legashi Stronghold to draw out Prince Halanox before fighting him."}}},
    [92833]={"Ve'han's Fall",616,"ffffffffffffffff",0,0,{{470343,260674,"Ve'han Talongrasp",1,"Use the Staff of the Mountain to strip Ve'han Talongrasp's stolen power before fighting him."}}},
    [95140]={"Old Fire-Eye",0,"0000000000000010",2,0,{{469966,259897,"Old Fire-Eye",1,"Use the Moonsilver Blade against Old Fire-Eye in Silverpine Forest."}}},
    [95318]={"Taste of Ash",616,"ffffffffffffffff",0,0,{{470268,260422,"Ashen Acolyte",12,"Ashen Acolyte combat was recorded in Mount Hyjal."}}},
    [95379]={"A Revenge So Sweet",616,"ffffffffffffffff",0,0,{{470467,260440,"Brashann Grimdark",1,"Use the pristine crystal to drain Brashann Grimdark's power before defeating him. Check his remains for the soulstone."}}},
    [96255]={"Amalgamated Marrow",616,"ffffffffffffffff",0,0,{{472650,264306,"Awakened Fel Ash Slime",1,"Fight the Awakened Fel Ash Slime near the bone pile in Mount Hyjal."}}},
    [97176]={"Exorcising Terrordale",0,"aa2aaaaa4e0ab3b2",2,2,{{475289,14564,"Terrordale Spirit",25,"Use the Exorcism Censer to reveal the Terrordale Spirits before fighting them."}}},
    [56]={"The Night Watch",10,"ffffffffffffffff",1,0,{{380132,48,"Skeletal Warrior",8,"Start in the Tranquil Gardens just south of Darkshire."},{380133,203,"Skeletal Mage",6,"Start in the Tranquil Gardens just south of Darkshire."}}},
    [57]={"The Night Watch",10,"ffffffffffffffff",1,0,{{380109,531,"Skeletal Fiend",15,"Search Raven Hill graveyard first for Skeletal Fiends and Skeletal Horrors."},{380110,202,"Skeletal Horror",15,"Search Raven Hill graveyard first for Skeletal Fiends and Skeletal Horrors."}}},
    [128]={"Blackrock Bounty",44,"ffffffffffffffff",1,0,{{380005,435,"Blackrock Champion",15,"Check the camp north of Lakeshire, just west of the road into the Burning Steppes."}}},
    [173]={"Worgen in the Woods",10,"ffffffffffffffff",1,0,{{379950,533,"Nightbane Shadow Weaver",6,"Search Brightwood Grove and the Rotting Orchard for the Shadow Weavers."}}},
    [221]={"Worgen in the Woods",10,"ffffffffffffffff",1,0,{{380136,205,"Nightbane Dark Runner",12,"Look for Dark Runners at the Rotting Orchard, southwest of Darkshire."}}},
    [222]={"Worgen in the Woods",10,"ffffffffffffffff",1,0,{{380032,206,"Nightbane Vile Fang",8,"Check the caves and the mine south of Darkshire. Look for the worgen’s bonfires."},{380033,920,"Nightbane Tainted One",8,"Check the caves and the mine south of Darkshire. Look for the worgen’s bonfires."}}},
    [276]={"Tramping Paws",11,"ffffffffffffffff",1,0,{{381273,1007,"Mosshide Gnoll",15,"Look for the Mosshide pack near the Dwarven gate of Algaz in the southern Wetlands."},{381274,1008,"Mosshide Mongrel",10,"Look for the Mosshide pack near the Dwarven gate of Algaz in the southern Wetlands."}}},
    [279]={"Claws from the Deep",11,"ffffffffffffffff",1,0,{{380137,1024,"Bluegill Murloc",12,"Check the huts along the river inlet north of Menethil Harbor for Bluegill Murlocs."}}},
    [356]={"Rear Guard Patrol",85,"ffffffffffffffff",2,0,{{380054,1529,"Bleeding Horror",8,"Patrol Balnir Farmstead east of the Bulwark for the Scourge that slipped through."},{380055,1532,"Wandering Spirit",8,"Patrol Balnir Farmstead east of the Bulwark for the Scourge that slipped through."}}},
    [364]={"The Mindless Ones",154,"ffffffffffffffff",2,0,{{380328,1501,"Mindless Zombie",8,"Search the north side of Deathknell for the zombies."},{380329,1502,"Wretched Zombie",8,"Search the north side of Deathknell for the zombies."}}},
    [380]={"Night Web's Hollow",154,"ffffffffffffffff",2,0,{{380388,1504,"Young Night Web Spider",10,"Check the gold mine northwest of Deathknell for both kinds of Night Web spider."},{380389,1505,"Night Web Spider",8,"Check the gold mine northwest of Deathknell for both kinds of Night Web spider."}}},
    [421]={"Prove Your Worth",130,"ffffffffffffffff",2,0,{{380207,1769,"Moonrage Whitescalp",5,"Check just off the road downhill from the Sepulcher for Moonrage Whitescalps."}}},
    [427]={"At War With The Scarlet Crusade",85,"ffffffffffffffff",2,0,{{381207,1535,"Scarlet Warrior",10,"Head west of Brill to the tower beyond Solliden Farmstead."}}},
    [676]={"The Hammer May Fall",267,"ffffffffffffffff",2,0,{{381290,2562,"Boulderfist Ogre",8,"Search the Boulderfist ogre mound northeast of Stromgarde in Arathi Highlands."},{381291,2564,"Boulderfist Enforcer",10,"Search the Boulderfist ogre mound northeast of Stromgarde in Arathi Highlands."}}},
    [681]={"Northfold Manor",45,"ffffffffffffffff",1,0,{{380534,2586,"Syndicate Highwayman",10,"Look for the Syndicate at Northfold Manor in Arathi Highlands."},{380535,2589,"Syndicate Mercenary",6,"Look for the Syndicate at Northfold Manor in Arathi Highlands."}}},
    [764]={"The Venture Co.",215,"ffffffffffffffff",2,0,{{381276,2978,"Venture Co. Worker",14,"Search the Venture Co. mine northeast of the ravaged caravan in Mulgore."},{381277,2979,"Venture Co. Supervisor",6,"Search the Venture Co. mine northeast of the ravaged caravan in Mulgore."}}},
    [784]={"Vanquish the Betrayers",14,"ffffffffffffffff",2,0,{{380588,3128,"Kul Tiras Sailor",10,"Head south from Razor Hill to Tiragarde Keep, which Benedict’s forces have retaken."},{380589,3129,"Kul Tiras Marine",8,"Head south from Razor Hill to Tiragarde Keep, which Benedict’s forces have retaken."},{380590,3192,"Lieutenant Benedict",1,"Head south from Razor Hill to Tiragarde Keep, which Benedict’s forces have retaken."}}},
    [788]={"Cutting Teeth",363,"ffffffffffffffff",2,0,{{380882,3098,"Mottled Boar",10,"Look north of the Den in the Valley of Trials."}}},
    [792]={"Vile Familiars",363,"ffffffffffffffff",2,0,{{380790,3101,"Vile Familiar",12,"Look around the mouth of the Burning Blade cave in the northeast Valley of Trials."}}},
    [835]={"Securing the Lines",14,"ffffffffffffffff",0,0,{{380644,3117,"Dustwind Savage",12,"Head through the eastern part of Razorwind Canyon into Drygulch Ravine."},{380645,3118,"Dustwind Storm Witch",8,"Head through the eastern part of Razorwind Canyon into Drygulch Ravine."}}},
    [887]={"Southsea Freebooters",17,"ffffffffffffffff",0,0,{{380506,3381,"Southsea Brigand",12,"Search the Southsea camp just south of Ratchet."},{380507,3382,"Southsea Cannoneer",6,"Search the Southsea camp just south of Ratchet."}}},
    [1025]={"An Aggressive Defense",331,"ffffffffffffffff",1,0,{{381357,3746,"Foulweald Den Watcher",1,"Follow the road east toward Falfarren River and check for Foulweald camps south of the road before the crossing."},{381358,3749,"Foulweald Ursa",2,"Follow the road east toward Falfarren River and check for Foulweald camps south of the road before the crossing."},{381359,3750,"Foulweald Totemic",10,"Follow the road east toward Falfarren River and check for Foulweald camps south of the road before the crossing."},{381360,3743,"Foulweald Warrior",12,"Follow the road east toward Falfarren River and check for Foulweald camps south of the road before the crossing."}}},
    [4521]={"Wild Guardians",361,"ffffffffffffffff",0,0,{{383565,7451,"Raging Owlbeast",15,"Search central Winterspring for Raging Owlbeasts."},{383566,7450,"Ragged Owlbeast",15,"Look just south of the Winterspring road for Ragged Owlbeasts."}}},
    [4721]={"Wild Guardians",361,"ffffffffffffffff",0,0,{{382967,7454,"Berserk Owlbeast",10,"Search around the small caves in southern Winterspring."}}},
    [4741]={"Wild Guardians",361,"ffffffffffffffff",0,0,{{383593,7453,"Moontouched Owlbeast",13,"Look for the Moontouched Owlbeasts in northern Winterspring."}}},
    [5055]={"Brumeran of the Chillwind",618,"ffffffffffffffff",0,0,{{382342,10807,"Brumeran",1,"Look among the chimaeras in southern Winterspring for Brumeran."}}},
    [5535]={"Spiritual Unrest",16,"ffffffffffffffff",0,0,{{382694,6116,"Highborne Apparition",6,"Check the Shadowsong Shrine in Azshara for both kinds of Highborne spirit."},{382695,6117,"Highborne Lichling",6,"Check the Shadowsong Shrine in Azshara for both kinds of Highborne spirit."}}},
    [79363]={"Silvia's Sword",10,"55155555b1354c4d",1,0,{{446122,909,"Defias Night Blade",7,"Look at Addle’s Stead, south of Raven Hill, rather than around Darkshire."},{477659,910,"Defias Enchanter",2,"Look at Addle’s Stead, south of Raven Hill, rather than around Darkshire."}}},
    [91285]={"Murlocs at the Gates",0,"0000000000000010",2,0,{{462415,250283,"Vile Fin Attacker",8,"Search the bluffs by the road east of the keep or the camps by the lake to its west."},{462416,250282,"Vile Fin Seer",8,"Search the bluffs by the road east of the keep or the camps by the lake to its west."}}},
    [91317]={"The Tarnished",0,"0000000000000010",2,0,{{469598,259434,"Tarnished Drudge",8,"Look for the Tarnished in Shadowvale, southwest of the quest giver."},{469599,259433,"Tarnished Zealot",6,"Look for the Tarnished in Shadowvale, southwest of the quest giver."}}},
    [92461]={"Harmony in Balance",16593,"ffffffffffffffff",0,0,{{464765,250873,"Juvenile Vuldren",8,"Search the eastern side of Thendal Grove for Juvenile Vuldren."}}},
    [92462]={"Infestation Investigation",16593,"ffffffffffffffff",0,0,{{464767,251169,"Pesky Cirrusfly",8,"Look for the infestation at the eastern end of Thendal Grove."}}},
    [92463]={"The Cirrusfly Queen",16593,"ffffffffffffffff",0,0,{{464771,251404,"Cirrusfly Queen",1,"Go deeper into the forest toward the hive. Look for the queen among the larger soldiers."}}},
    [92470]={"Foul Matriarch",16593,"ffffffffffffffff",0,0,{{464780,250937,"Ursera Scavenger",8,"Search the caves west of the quest giver in Thendal Grove."}}},
    [92516]={"Hippogryph Harassment",16593,"ffffffffffffffff",0,0,{{464908,251291,"Hippogryph Youth",8,"Look for the nests southeast of Shen’dar Village."},{464909,251284,"Hippogryph Protector",6,"Look for the nests southeast of Shen’dar Village."},{464910,251261,"Hippogryph Matriarch",1,"Look for the nests southeast of Shen’dar Village."}}},
    [92517]={"The Criminal Element",16593,"ffffffffffffffff",0,0,{{464914,251918,"Highlands Bandit",10,"Check the cave hidden behind the waterfall to the north for the bandits and Bennic."},{464916,255534,"\"Badwind\" Bennic",1,"Check the cave hidden behind the waterfall to the north for the bandits and Bennic."}}},
    [92544]={"Al'Aketh Thugs",16593,"ffffffffffffffff",0,0,{{464979,251145,"Al'Aketh Brute",6,"Look by the temple ruins southwest of the guard’s post in Thendal Grove."},{464980,251448,"Al'Aketh Neophyte",4,"Look by the temple ruins southwest of the guard’s post in Thendal Grove."},{467909,256935,"Malduko Cloudcrush",1,"Look by the temple ruins southwest of the guard’s post in Thendal Grove."}}},
    [92550]={"Havoc in the Highlands",16593,"ffffffffffffffff",0,0,{{465046,252068,"Al'Aketh Stormcaller",6,"Head to the ruins of Falaath Village for the Stormcallers and Living Lightning."},{465047,251662,"Living Lightning",4,"Head to the ruins of Falaath Village for the Stormcallers and Living Lightning."}}},
    [93826]={"Deal Dread to Deadwood",616,"ffffffffffffffff",0,0,{{467536,252116,"Deadwood Totemic",8,"Search at the Deadwood den for the Totemics and Fel-Tenders."},{469614,252096,"Deadwood Fel-Tender",8,"Search at the Deadwood den for the Totemics and Fel-Tenders."}}},
    [94638]={"Strength and Mercy",0,"0000000300000000",0,11,{{469010,258443,"Ur'endra",1,"Look for Ur’endra’s cave in the bluffs along the border between the Shen’dar Highlands and Gustberry Lowlands."}}},
    [96138]={"Merrick's Bow",10,"55155555b1354c4d",1,0,{{477651,212,"Splinter Fist Warrior",8,"Search for the Splinter Fist ogres south of Raven Hill."},{477652,892,"Splinter Fist Taskmaster",4,"Search for the Splinter Fist ogres south of Raven Hill."}}},
    [96821]={"Legging It",14,"aa2aaaaa4e0ab3b2",2,0,{{474459,266850,"Ridgeshade Creeper",6,"Look for Ridgeshade nests along the road in southern Durotar."},{474460,266849,"Ridgeshade Lurker",6,"Look for Ridgeshade nests along the road in southern Durotar."}}},
    [98512]={"Al'Aketh Assassins",16593,"ffffffffffffffff",0,0,{{477937,254626,"Al'Aketh Assassin",10,"Check the house uphill to the north of the patrol near the Shen’dar Highlands border."}}},
    [99128]={"Slimy Menace",12,"55155555b1354c4d",1,0,{{479405,285,"Murloc",7,"Search the far shore of Crystal Lake from where Jason Mathers sent you."},{479404,735,"Murloc Streamrunner",4,"Search the far shore of Crystal Lake from where Jason Mathers sent you."}}},
    -- Current Forever b71346 native quest journal and exact creature records.
    -- Efficient Games (CC BY 4.0): quests 6870e125d9e7f0b19f3a300e18d5bc9f1edea639,
    -- creatures 55f4e1a4783898322e18dfaab4ef1c847e7b40d4. These are ways to
    -- identify a written landmark, not spawn/rate/route/coordinate evidence.
    [15]={"Investigate Echo Ridge",9,"ffffffffffffffff",1,0,{{380062,257,"Kobold Worker",10,"Look for the workers near Echo Ridge Mine, north of Northshire Abbey.",0}},1429},
    [21]={"Skirmish at Echo Ridge",9,"ffffffffffffffff",1,0,{{380028,80,"Kobold Laborer",12,"Look for the laborers inside Echo Ridge Mine.",0}},1429},
    [25]={"Stonetalon Standstill",331,"ffffffffffffffff",2,0,{{381548,3917,"Befouled Water Elemental",12,"Look for the Befouled Water Elementals at Mystral Lake, east of Talondeep Path. The gazebo is a separate objective.",0}},1440},
    [216]={"Between a Rock and a Thistlefur",331,"ffffffffffffffff",2,0,{{380072,3925,"Thistlefur Avenger",12,"Look for both Thistlefur groups in Thistlefur Village, east of Zoram Strand.",0},{380073,3924,"Thistlefur Shaman",12,"Look for both Thistlefur groups in Thistlefur Village, east of Zoram Strand.",1}},1440},
    [237]={"In Defense of the King's Lands",38,"ffffffffffffffff",1,0,{{381225,1163,"Stonesplinter Skullthumper",10,"Search the southern hills of Loch Modan for the Skullthumpers and Seers.",0},{381226,1166,"Stonesplinter Seer",10,"Search the southern hills of Loch Modan for the Skullthumpers and Seers.",1}},1432},
    [246]={"Assessing the Threat",44,"ffffffffffffffff",1,0,{{380202,423,"Redridge Mongrel",10,"Look for the gnoll camps along the southern road in Redridge.",0},{380203,424,"Redridge Poacher",6,"Look for the gnoll camps along the southern road in Redridge.",1}},1433},
    [275]={"Blisters on the Land",11,"ffffffffffffffff",1,0,{{381205,1040,"Fen Creeper",12,"Look for the Fen Creepers along the Wetlands waterways.",0}},1437},
    [287]={"Frostmane Hold",1,"ffffffffffffffff",1,0,{{379985,1123,"Frostmane Headhunter",5,"Look for the Frostmane Headhunters inside the hold, southwest of Brewnall Village by Iceflow Lake.",0}},1426},
    [294]={"Ormer's Revenge",11,"ffffffffffffffff",1,0,{{379954,1020,"Mottled Raptor",10,"Look just west of the bluff at Whelgar Excavation Site for both raptor groups.",0},{379955,1021,"Mottled Screecher",10,"Look just west of the bluff at Whelgar Excavation Site for both raptor groups.",1}},1437},
    [358]={"Graverobbers",85,"ffffffffffffffff",2,0,{{380273,1941,"Rot Hide Graverobber",8,"Look for Rot Hides at the Mass Graves and Garren's Haunt.",0},{380274,1675,"Rot Hide Mongrel",5,"Look for Rot Hides at the Mass Graves and Garren's Haunt.",1}},1420},
    [370]={"At War With The Scarlet Crusade",85,"ffffffffffffffff",2,0,{{381100,1662,"Captain Perrine",1,"Find Perrine's group at the ruined tower southwest of Brill.",0},{381101,1537,"Scarlet Zealot",3,"Find Perrine's group at the ruined tower southwest of Brill.",1},{381102,1536,"Scarlet Missionary",3,"Find Perrine's group at the ruined tower southwest of Brill.",2}},1420},
    [371]={"At War With The Scarlet Crusade",85,"ffffffffffffffff",2,0,{{380300,1664,"Captain Vachon",1,"Find Vachon and the friars at the southeastern ruined tower near Balnir Farmstead.",0},{380301,1538,"Scarlet Friar",5,"Find Vachon and the friars at the southeastern ruined tower near Balnir Farmstead.",1}},1420},
    [504]={"Crushridge Warmongers",36,"ffffffffffffffff",1,0,{{380499,2287,"Crushridge Warmonger",15,"Hunt the Warmongers inside the Ruins of Alterac.",0}},1416},
    [516]={"Beren's Peril",130,"ffffffffffffffff",2,0,{{381238,1974,"Ravenclaw Drudger",6,"Look for both Ravenclaw groups inside Beren's Peril, a cave in the hills near the Dalaran wizards.",0},{381239,1973,"Ravenclaw Guardian",6,"Look for both Ravenclaw groups inside Beren's Peril, a cave in the hills near the Dalaran wizards.",1}},1421},
    [527]={"Battle of Hillsbrad",267,"ffffffffffffffff",2,0,{{381335,2266,"Hillsbrad Farmer",6,"Search the northernmost farms of Hillsbrad Fields for the farm workers and both landowners.",0},{381336,2360,"Hillsbrad Farmhand",6,"Search the northernmost farms of Hillsbrad Fields for the farm workers and both landowners.",1},{381337,232,"Farmer Ray",1,"Search the northernmost farms of Hillsbrad Fields for the farm workers and both landowners.",2},{381338,2403,"Farmer Getz",1,"Search the northernmost farms of Hillsbrad Fields for the farm workers and both landowners.",3}},1424},
    [528]={"Battle of Hillsbrad",267,"ffffffffffffffff",2,0,{{380543,2267,"Hillsbrad Peasant",15,"Look for the fleeing peasants around the southern orchards of Hillsbrad Fields.",0}},1424},
    [536]={"Down the Coast",267,"ffffffffffffffff",1,0,{{381161,2377,"Torn Fin Tidehunter",10,"Look for the Torn Fin murlocs along the Western Strand.",0},{381162,2376,"Torn Fin Oracle",10,"Look for the Torn Fin murlocs along the Western Strand.",1}},1424},
    [539]={"Battle of Hillsbrad",267,"ffffffffffffffff",2,0,{{380310,2305,"Foreman Bonds",1,"Find the foreman and miners at Azureload Mine, south of Hillsbrad.",0},{380311,2269,"Hillsbrad Miner",10,"Find the foreman and miners at Azureload Mine, south of Hillsbrad.",1}},1424},
    [549]={"WANTED: Syndicate Personnel",267,"ffffffffffffffff",2,0,{{380164,2260,"Syndicate Rogue",10,"Look for Syndicate members in the ruins of Durnholde Keep, southeast of Tarren Mill.",0},{380165,2261,"Syndicate Watchman",10,"Look for Syndicate members in the ruins of Durnholde Keep, southeast of Tarren Mill.",1}},1424},
    [6503]={"Ashenvale Outrunners",331,"ffffffffffffffff",2,0,{{383934,12856,"Ashenvale Outrunner",9,"Look for the outrunners in the forest south of Splintertree Post and east of Silverwing Outpost.",0}},1440},
    [6629]={"Kill Grundig Darkcloud",406,"ffffffffffffffff",2,0,{{382127,11858,"Grundig Darkcloud",1,"Look for Grundig and his brutes in Grimtotem Post, up the path west from Makaba Flathoof.",0},{382128,11912,"Grimtotem Brute",6,"Look for Grundig and his brutes in Grimtotem Post, up the path west from Makaba Flathoof.",1}},1442},
    [91723]={"Delicate Instruments",12,"ffffffffffffffff",0,0,{{463305,476,"Kobold Geomancer",8,"Look for the Kobold Geomancers in Jasperlode Mine. The Tower of Azora is the hand-in.",2}},1429},
    [94483]={"Show Them How It's Done",16591,"aa2aaaaa4e0ab3b2",2,0,{{476938,270667,"Farholde Priest",8,"Look for Farholde Priests and Scouts at the training camps south of the river.",0},{468778,257926,"Farholde Scout",12,"Look for Farholde Priests and Scouts at the training camps south of the river.",1}},2548},
    [94532]={"Gnoll Infestation",16591,"aa2aaaaa4e0ab3b2",2,0,{{468849,255770,"Redridge Mystic",8,"Look for the gnolls in the hills southwest of Rog'mar.",0},{468850,255772,"Redridge Trapper",8,"Look for the gnolls in the hills southwest of Rog'mar.",1},{468851,255769,"Redridge Brute",6,"Look for the gnolls in the hills southwest of Rog'mar.",2}},2548},
    [94614]={"Freshwater Fiends",16591,"55155555b1354c4d",1,0,{{468989,258574,"Mudfin Warrior",8,"Look for the Mudfin murlocs along the river west of Wheeler's Grange.",0},{468990,258573,"Mudfin Oracle",8,"Look for the Mudfin murlocs along the river west of Wheeler's Grange.",1}},2548},
    [94745]={"Carving a Path",16591,"aa2aaaaa4e0ab3b2",2,0,{{469108,256795,"Twilight Fanatic",8,"Look for all three Twilight groups inside the Twilight's Shroud fortress.",1},{469107,256797,"Twilight Corrupter",8,"Look for all three Twilight groups inside the Twilight's Shroud fortress.",0},{470758,256799,"Twilight Champion",8,"Look for all three Twilight groups inside the Twilight's Shroud fortress.",2}},2548},
    [94877]={"Saving Sunnyglade",16591,"55155555b1354c4d",1,0,{{469290,256952,"Twilight Raider",8,"Look for the Twilight groups in Sunnyglade, northwest of Farholde Keep.",2},{469291,254560,"Twilight Shadowmancer",8,"Look for the Twilight groups in Sunnyglade, northwest of Farholde Keep.",3},{469292,256798,"Twilight Neophyte",8,"Look for the Twilight groups in Sunnyglade, northwest of Farholde Keep.",4}},2548},
    [95118]={"Saltwater Savages",16591,"ffffffffffffffff",0,0,{{469848,256801,"Murloc Warrior",8,"Look for the murlocs along the Eastwind Shore.",2},{469849,255898,"Murloc Oracle",8,"Look for the murlocs along the Eastwind Shore.",3}},2548},
    [95119]={"Unfriendly Competition",16591,"ffffffffffffffff",0,0,{{469850,257901,"Eastsea Buccaneer",10,"Look for the pirates along the Eastwind Shore beaches north of Powderfuse Port.",0},{469851,257910,"Eastsea Musketeer",10,"Look for the pirates along the Eastwind Shore beaches north of Powderfuse Port.",1}},2548},
    [95643]={"Indiscriminate Purge",16591,"55155555b1354c4d",1,0,{{471123,261711,"Empowered Brute",5,"Look for the ritualists and empowered brutes in the caves underneath Sunnyglade.",1},{471124,262169,"Twilight Ritualist",5,"Look for the ritualists and empowered brutes in the caves underneath Sunnyglade.",2}},2548},
    [95793]={"Stemming the Demon Tide",616,"ffffffffffffffff",0,0,{{471579,249229,"Felguard Sentinel",12,"Look for the Felguard Sentinels in the ruins of Dae'gun.",2}},2482},
    [97284]={"Vahlarriel's Vengeance",405,"ffffffffffffffff",0,0,{{475729,4663,"Burning Blade Augur",4,"Look for the four Burning Blade groups inside Thunder Axe Fortress.",0},{475730,4664,"Burning Blade Reaver",4,"Look for the four Burning Blade groups inside Thunder Axe Fortress.",1},{475731,4665,"Burning Blade Adept",4,"Look for the four Burning Blade groups inside Thunder Axe Fortress.",2},{475732,4666,"Burning Blade Felsworn",4,"Look for the four Burning Blade groups inside Thunder Axe Fortress.",3}},1443},
    [97453]={"Weed Whacked",33,"aa2aaaaa4e0ab3b2",2,0,{{475953,269175,"Carnivorous Weed",6,"Look for the Carnivorous Weeds just outside the camp, south of Grom'gol.",0}},1434},
    [98070]={"Stop the Screeching",400,"aa2aaaaa4e0ab3b2",2,0,{{476885,4100,"Screeching Harpy",5,"Look for the three harpy groups in Screeching Canyon.",0},{476833,4101,"Screeching Roguefeather",5,"Look for the three harpy groups in Screeching Canyon.",2},{476886,4104,"Screeching Windcaller",5,"Look for the three harpy groups in Screeching Canyon.",1}},1441},
    [98297]={"Stopping the Cycle",11,"55155555b1354c4d",1,0,{{477301,271373,"Subdued Dragonspawn",1,"At the Dragonmaw Gates, deal with any warlocks still holding the dragonspawn before fighting it.",3}},1437},
}
local function uniqueHuntLandmark(o,quest)
    if not public(o,"table") or not public(o.type,"string") or (o.type~="monster" and o.type~="kill")
        or not public(o.finished,"boolean") or o.finished or not public(o.text,"string") or #o.text>190 then return end
    if not public(o.objectiveType,"nil") and (not public(o.objectiveType,"number") or o.objectiveType~=0) then return end
    for _,key in ipairs({"typeID","typeId"}) do
        if not public(o[key],"nil") and (not public(o[key],"number") or o[key]~=0) then return end
    end
    -- The native caption may omit IDs; reject contradictory provided aliases,
    -- cross-family identity and unreadable native counters in either shape.
    for _,family in ipairs(fieldTypedSubjects) do
        if family~=fieldNPCSubject then
            for _,key in ipairs(family) do if not public(o[key],"nil") then return end end
        end
    end
    for _,key in ipairs({"questID","questId"}) do
        if not public(o[key],"nil") and (not pos(o[key]) or o[key]~=quest) then return end
    end
    local need,have=o.numRequired,o.numFulfilled
    if not pos(need) or not public(have,"number") or have%1~=0 or have<0 or have>=need then return end
    local clean=cleanObjective(o.text)
    local subject=clean and (killSubject(clean) or clean)
    if not subject or subject=="" then return end
    local got,count=o.text:match("(%d+)%s*/%s*(%d+)")
    if got and (tonumber(got)~=have or tonumber(count)~=need) then return end
    return subject,need
end
function AT.GetRankQuestVerifiedHuntLandmark(qid,o)
    local p=pos(qid) and exactHuntLandmarks[qid]
    if not p or not english() then return end
    local build,version=cohortClientBuild()
    if not public(version,"string") or version~="1.60.1" or build~=71346 then return end
    local subject,need=uniqueHuntLandmark(o,qid)
    if not need then return end
    local exact
    for _,r in ipairs(p[6]) do
        if r[4]==need and matches(r[3],subject) and nativeActionIdentity(o,fieldRecordFields,r[1])
            and nativeActionIdentity(o,fieldNPCSubject,r[2]) and nativeActionIdentity(o,fieldGenericSubject,r[2]) then
            if exact then return end
            exact=r
        end
    end
    if not exact then return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not def or def[9]~=p[1] or def[3]~=p[2] or def[5]~=p[3] then return end
    local signed
    for _,r in ipairs(def[10] or {}) do
        if r[1]==1 and r[2]==exact[2] and r[3]==exact[4] then signed=true;break end
    end
    if not signed then return end
    local Q=C_QuestLog
    if not Q or value(Q.IsOnQuest,qid)~=true or value(Q.GetTitleForQuestID,qid)~=p[1] then return end
    local ready=value(Q.ReadyForTurnIn,qid)
    if ready~=false and ready~=0 then return end
    for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","IsComplete","IsQuestFlaggedCompleted"}) do
        local reader=Q[key]
        if type(reader)=="function" then
            local ok,state=pcall(reader,qid)
            if not ok or not (public(state,"nil") or public(state,"boolean") and not state
                or public(state,"number") and state==0) then return end
        elseif reader~=nil then return end
    end
    local faction=value(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side or p[4]~=0 and p[4]~=side then return end
    if p[3]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
            or value(AT.QuestCatalogRaceAllows,p[3],race,side)~=true then return end
    end
    if p[5]~=0 then
        if type(UnitClass)~="function" then return end
        local ok,_,_,class=pcall(UnitClass,"player")
        if not ok or not pos(class) or class~=p[5] then return end
    end
    if p[7] then
        -- Exact outdoor base chart only. A selected world map, parent-chart
        -- alias, phase/instance floor, or unreadable chart isn't proof.
        local map=value(C_Map and C_Map.GetBestMapForUnit,"player")
        if map~=p[7] or value(IsInInstance)~=false then return end
        local scene=value(C_Map and C_Map.GetMapInfo,map)
        if not public(scene,"table") or not pos(scene.mapID) or scene.mapID~=map
            or not pos(scene.mapType) or scene.mapType~=3
            or not nativeActionIdentity(o,{"storageIndex"},exact[6]) then return end
        local index=value(Q.GetLogIndexForQuestID,qid)
        local current=pos(index) and value(Q.GetInfo,index)
        if not public(current,"table") or not pos(current.questID) or current.questID~=qid
            or not public(current.title,"string") or current.title~=p[1]
            or not (public(current.isHidden,"nil") or public(current.isHidden,"boolean") and not current.isHidden)
            or not (public(current.isComplete,"nil") or public(current.isComplete,"boolean") and not current.isComplete
                or public(current.isComplete,"number") and current.isComplete==0) then return end
    end
    return exact[5]
end


-- Exact native delivery counters, not new item acquisition stages.
-- Only earlier pickups with direct native/recorded provenance remain listed.
local exactRankDeliveries={
    [351]={"Find OOX-17/TN!",440,"ffffffffffffffff",0,380383,8623,"oox-17/tn distress beacon",false,"Take this beacon to OOX-17/TN near the Gaping Chasm in Tanaris. This step is the robot hand-off."},
    [373]={"The Unsent Letter",1519,"55155555b1354c4d",1,379951,2874,"an unsent letter",true,"Take VanCleef’s letter to Baros Alexston in City Hall at Cathedral Square. The listed source is the original pickup."},
    [485]={"Find OOX-09/HL!",47,"ffffffffffffffff",0,380576,8704,"oox-09/hl distress beacon",true,"Take this beacon to OOX-09/HL by the head of the river near Skulk Rock in the Hinterlands. The listed source is the original pickup."},
    [1188]={"Safety First",400,"ffffffffffffffff",0,380890,5862,"seaforium booster",true,"Take the same booster to Shreev at the Gadgetzan Gizmorium so he can remove its safety. The listed source is the original pickup."},
    [2766]={"Find OOX-22/FE!",357,"ffffffffffffffff",0,381887,8705,"oox-22/fe distress beacon",false,"Take this beacon to OOX-22/FE in the cave near Feral Scar Vale. This is the robot hand-off."},
    [92459]={"Friend of the Kirin Tor",279,"55155555b1354c4d",1,477093,251961,"arcane mote",false,"Take the Arcane Mote from the previous step to Archmage Celindra inside the Violet Citadel."},
    [94891]={"News to Farholde",16591,"55155555b1354c4d",1,469315,265837,"kilgar's head",false,"Take Kilgar’s Head back to Ashe Amberhall in Farholde Keep. Riftan gives the trophy back for this step."},
    [94894]={"The Twilight Threat",16591,"55155555b1354c4d",1,469312,265837,"kilgar's head",false,"Take Kilgar’s Head to Bolvar Fordragon in Stormwind Keep. This is a hand-off of the earlier trophy."},
    [95418]={"Spread the Word",16591,"aa2aaaaa4e0ab3b2",2,470553,265750,"chogg's head",false,"Take Chogg’s Head to Tran’gul in Rog’mar. This is the delivery after Twilight No More!"},
    [95420]={"Land of Giants",16591,"aa2aaaaa4e0ab3b2",2,470555,265750,"chogg's head",false,"Offer Chogg’s Head at the ogres’ stronghold in the hills far to the north. This is the second delivery step."},
    [96391]={"Underground Map",1,"ffffffffffffffff",1,473135,274268,"dark iron map",true,"Take the map that started this quest to Earthseer Farsen in Dun Morogh. The listed source is the original pickup."},
    [97287]={"Shrewd Negotiations",279,"aa2aaaaa4e0ab3b2",2,477083,251961,"arcane mote",false,"Bring the Arcane Mote from the previous step to the Image of Archmage Modera near Dalaran."},
}
-- A supplied quest item in a later hand-off can share its number with an
-- earlier collection objective. The current Forever b71346 quest record
-- and written briefing name this phase's recipient (Efficient Games, CC BY
-- 4.0). Do not pull in the older pick-up target through shared item cache.
local exactRetainedDeliveries={
    [521]={"The Crown of Will",267,"ffffffffffffffff",2,0,{{380420,3554,"crown of will",0}},"Take the crown you recovered to Sharlindra in the Undercity. Mug'thol was the earlier collection step."},
    [723]={"Prospect of Faith",3,"ffffffffffffffff",1,0,{{380647,4635,"hammertoe's amulet",0}},"Take Hammertoe's Amulet to Prospector Ryedol in the Badlands. The Uldaman pickup was the preceding step."},
    [724]={"Prospect of Faith",3,"ffffffffffffffff",1,0,{{380971,4635,"hammertoe's amulet",0}},"Take the same Hammertoe's Amulet to Historian Karnik in Ironforge. Don't return to the earlier Uldaman pickup."},
    [824]={"Je'neu of the Earthen Ring",331,"ffffffffffffffff",2,0,{{380479,16408,"befouled water globe",0}},"Take the Befouled Water Globe to Je'neu Sancrea at Zoram'gar Outpost in Ashenvale. Tideress was its earlier source."},
    [1046]={"Raene's Cleansing",331,"ffffffffffffffff",1,0,{{381232,5388,"ran bloodtooth's skull",0},{381233,5462,"dartol's rod of transformation",1}},"Bring Ran Bloodtooth's Skull and your Dartol's Rod to Raene Wolfrunner in Astranaar. The fight with Ran Bloodtooth was the previous step."},
    [1183]={"Goblin Sponsorship",400,"ffffffffffffffff",0,0,{{381081,5852,"fuel regulator blueprints",0}},"Take the blueprints onward to Pozzik on the Shimmering Flats, not back to Cozzle's Footlocker."},
    [2871]={"Delivering the Relic",357,"ffffffffffffffff",1,0,{{382284,9248,"mysterious relic",0}},"Deliver the relic to Vestia Moonspear in Feathermoon Stronghold. This step gives you the relic to deliver."},
    [3002]={"The Gordunni Orb",357,"ffffffffffffffff",2,0,{{382397,9371,"gordunni orb",0}},"Take the orb to Uthel'nay in Orgrimmar's Darkbriar Lodge. The Gordunni Mage-Lord was the earlier pickup."},
    [79442]={"The Tempest's Weapons",0,"aa2aaaaa4e0ab3b2",2,7,{{446260,212792,"eye of the tempest",0}},"Take the Eye of the Tempest to Bath'rah the Windwatcher in the Alterac Mountains. The elemental encounter was the earlier step."},
    [96016]={"The Tempest's Weapons",0,"55155555b1354c4d",1,7,{{475242,212792,"eye of the tempest",0}},"Take the Eye of the Tempest to Bath'rah the Windwatcher in the Alterac Mountains. The elemental encounter was the earlier step."},
}
local function exactRetainedDelivery(qid,p,o,item,list)
    if not english() or not public(list,"table") or not public(o,"table") or #list~=#p[6]
        or not public(o.finished,"boolean") or o.finished
        or not (public(item,"nil") or pos(item) and item==p[6][1][2]) then return end
    local build,version=cohortClientBuild()
    if build~=71346 or version~="1.60.1" then return end

    -- Match the whole objective shape, never by row order. On the two-item
    -- delivery only the former loot row gains the shared hand-off direction.
    local observed={}
    local count=0
    for key,obj in pairs(list) do
        if not pos(key) or key>#list or not public(obj,"table") or not public(obj.type,"string")
            or obj.type~="item" or not public(obj.text,"string") or #obj.text>190
            or not public(obj.finished,"boolean") or not public(obj.numRequired,"number") or obj.numRequired~=1
            or not public(obj.numFulfilled,"number") or obj.numFulfilled~=(obj.finished and 1 or 0) then return end
        for _,family in ipairs(fieldTypedSubjects) do
            if family~=fieldItemSubject then
                for _,k in ipairs(family) do if not public(obj[k],"nil") then return end end
            end
        end
        if not nativeActionIdentity(obj,{"questID","questId"},qid)
            or not nativeActionIdentity(obj,{"objectiveType","typeId","typeID"},1) then return end
        local raw=obj.text:gsub("|Hitem:%d+[^|]*|h%[([^]|]+)%]|h","%1")
        local got,need=raw:match("(%d+)%s*/%s*(%d+)")
        if got and (tonumber(got)~=obj.numFulfilled or tonumber(need)~=1) then return end
        local name=cleanObjective(raw)
        local found
        for i,r in ipairs(p[6]) do
            if name==r[3] and nativeActionIdentity(obj,fieldRecordFields,r[1])
                and nativeActionIdentity(obj,fieldItemSubject,r[2])
                and nativeActionIdentity(obj,fieldGenericSubject,r[2]) then
                for _,slot in ipairs({"storageIndex","objectiveStorageIndex"}) do
                    local v=obj[slot]
                    if not public(v,"nil") and (not public(v,"number") or v~=r[4]) then return end
                end
                if found then return end
                found=i
                for link in obj.text:gmatch("|Hitem:(%d+)") do
                    if tonumber(link)~=r[2] then return end
                end
            end
        end
        if not found or observed[found] then return end
        observed[found]=obj
        count=count+1
    end
    if count~=#p[6] or observed[1]~=o then return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not def or def[9]~=p[1] or def[3]~=p[2] or def[5]~=p[3] or not def[10]
        or #def[10]~=#p[6] then return end
    for _,r in ipairs(p[6]) do
        local n=0
        for _,entry in ipairs(def[10]) do if entry[1]==2 and entry[2]==r[2] and entry[3]==1 then n=n+1 end end
        if n~=1 then return end
    end
    local Q=C_QuestLog
    if not Q or value(Q.IsOnQuest,qid)~=true or value(Q.ReadyForTurnIn,qid)~=false
        or value(Q.GetTitleForQuestID,qid)~=p[1] then return end
    local index=value(Q.GetLogIndexForQuestID,qid)
    local info=pos(index) and value(Q.GetInfo,index)
    if not public(info,"table") or not pos(info.questID) or info.questID~=qid
        or not public(info.title,"string") or info.title~=p[1] then return end
    for _,key in ipairs({"isHidden","isHeader","isComplete"}) do
        local v=info[key]
        if not public(v,"nil") and not (public(v,"boolean") and not v
            or key=="isComplete" and public(v,"number") and v==0) then return end
    end
    for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","IsComplete","IsQuestFlaggedCompleted"}) do
        local f=Q[key]
        if type(f)=="function" then
            local ok,v=pcall(f,qid)
            if not ok or not (public(v,"nil") or public(v,"boolean") and not v
                or public(v,"number") and v==0) then return end
        elseif f~=nil then return end
    end
    local faction=value(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side or p[4]~=0 and side~=p[4] then return end
    if p[3]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or value(AT.QuestCatalogRaceAllows,p[3],race,side)~=true then return end
    end
    if p[5]>0 then
        if type(UnitClass)~="function" then return end
        local ok,_,_,class=pcall(UnitClass,"player")
        if not ok or not pos(class) or class~=p[5] then return end
    end
    return p[7],true
end
function AT.GetRankQuestDeliveryContext(qid,o,item,list)
    local retained=pos(qid) and exactRetainedDeliveries[qid]
    if retained then return exactRetainedDelivery(qid,retained,o,item,list) end
    local p=pos(qid) and exactRankDeliveries[qid]
    if not p or not english() or not public(o,"table") or not public(list,"table")
        or next(list)~=1 or next(list,1)~=nil or list[1]~=o
        or not public(o.type,"string") or o.type~="item"
        or not public(o.finished,"boolean") or o.finished
        or not public(o.numRequired,"number") or o.numRequired~=1
        or not public(o.numFulfilled,"number") or o.numFulfilled~=0
        or not public(o.text,"string") or #o.text>190
        or not public(item,"nil") and (not pos(item) or item~=p[6]) then return end
    local build,version=cohortClientBuild()
    if not public(version,"string") or version~="1.60.1" or build~=71346 then return end
    if not nativeActionIdentity(o,fieldRecordFields,p[5]) or not nativeActionIdentity(o,fieldItemSubject,p[6])
        or not nativeActionIdentity(o,fieldGenericSubject,p[6]) or not nativeActionIdentity(o,{"questID","questId"},qid) then return end
    for _,family in ipairs(fieldTypedSubjects) do
        if family~=fieldItemSubject then
            for _,key in ipairs(family) do if not public(o[key],"nil") then return end end
        end
    end
    for _,key in ipairs({"objectiveType","typeID","typeId"}) do
        if not public(o[key],"nil") and (not public(o[key],"number") or o[key]~=1) then return end
    end
    local raw=o.text
    for link in raw:gmatch("|Hitem:(%d+)") do if tonumber(link)~=p[6] then return end end
    raw=raw:gsub("|Hitem:%d+[^|]*|h%[([^]|]+)%]|h","%1")
    if cleanObjective(raw)~=p[7] then return end
    local got,need=raw:match("(%d+)%s*/%s*(%d+)")
    if got and (tonumber(got)~=0 or tonumber(need)~=1) then return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not def or def[9]~=p[1] or def[3]~=p[2] or def[5]~=p[3] or not def[10] or #def[10]~=1 then return end
    local proof=def[10][1]
    if proof[1]~=2 or proof[2]~=p[6] or proof[3]~=1 then return end
    local Q=C_QuestLog
    if not Q or value(Q.IsOnQuest,qid)~=true or value(Q.GetTitleForQuestID,qid)~=p[1] then return end
    local ready=value(Q.ReadyForTurnIn,qid)
    if ready~=false and ready~=0 then return end
    for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","IsComplete","IsQuestFlaggedCompleted"}) do
        local reader=Q[key]
        if type(reader)=="function" then
            local ok,state=pcall(reader,qid)
            if not ok or not (public(state,"nil") or public(state,"boolean") and not state
                or public(state,"number") and state==0) then return end
        elseif reader~=nil then return end
    end
    local faction=value(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side or p[4]~=0 and p[4]~=side then return end
    if p[3]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
            or value(AT.QuestCatalogRaceAllows,p[3],race,side)~=true then return end
    end
    -- Ordinary loot fallbacks are not a current objective here. Independently
    -- verified original pickups remain usable as such; leave all engine APIs alone.
    return p[9],not p[8]
end


-- Live bag-only notices for exact pending steps with an independently recorded
-- quest-item action. These profiles do not start routes, create item buttons,
-- guess the nearest source, or interpret a bank item as carried.
local exactQuestToolPrep={
    [553]={"Helcular's Revenge",267,"ffffffffffffffff","Horde",3710,"Rod of Helcular",{[71139]=true,[71309]=true,[71346]=true},{{380545,1768,"flame of azel charged",2,1,{[71139]=true,[71309]=true,[71346]=true}},{380546,1769,"flame of veraz charged",2,1,{[71139]=true,[71309]=true,[71346]=true}},{380547,1770,"flame of uzel charged",2,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [592]={"Saving Yenniku",33,"ffffffffffffffff","Horde",3912,"Soul Gem",{[71139]=true,[71309]=true,[71346]=true},{{380402,3913,"filled soul gem",1,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [924]={"The Demon Seed",14,"ffffffffffffffff","Horde",4986,"Flawed Power Stone",{[71139]=true},{{380688,3525,"destroy the demon seed",2,1,{[71139]=true}}}},
    [974]={"Finding the Source",490,"ffffffffffffffff","",12472,"Krakle's Thermometer",{[71139]=true,[71309]=true,[71346]=true},{{380862,10541,"find the hottest area of fire plume ridge",0,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [1861]={"Mirror Lake",0,"ffffffffffffffff","Alliance",7207,"Mirror Lake sampling flask",{[71139]=true,[71309]=true,[71346]=true},{{381655,7206,"mirror lake water sample",1,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [3123]={"Testing the Vessel",357,"ffffffffffffffff","Horde",9618,"Wildkin Muisek Vessel",{[71139]=true,[71309]=true,[71346]=true},{{381982,9594,"wildkin muisek",1,10,{[71139]=true,[71309]=true,[71346]=true}}}},
    [3124]={"Hippogryph Muisek",357,"ffffffffffffffff","Horde",9619,"Hippogryph Muisek Vessel",{[71139]=true,[71309]=true,[71346]=true},{{381834,9595,"hippogryph muisek",1,10,{[71139]=true,[71309]=true,[71346]=true}}}},
    [3126]={"Treant Muisek",357,"ffffffffffffffff","Horde",9606,"Treant Muisek Vessel",{[71139]=true,[71346]=true},{{381836,9593,"treant muisek",1,3,{[71139]=true,[71346]=true}}}},
    [3127]={"Mountain Giant Muisek",357,"ffffffffffffffff","Horde",9621,"Mountain Giant Muisek Vessel",{[71139]=true,[71346]=true},{{382238,9597,"mountain giant muisek",1,7,{[71139]=true,[71346]=true}}}},
    [3883]={"Alien Ecology",490,"ffffffffffffffff","",11132,"Scraping Vial",{[71139]=true,[71309]=true,[71346]=true},{{383262,11131,"hive wall sample",1,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [4024]={"A Taste of Flame",1584,"ffffffffffffffff","",11231,"Altered Black Dragonflight Molt",{[71139]=true,[71309]=true,[71346]=true},{{382475,11230,"encased fiery essence",1,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [4201]={"The Love Potion",1584,"ffffffffffffffff","",11412,"Nagmara's empty vial",{[71139]=true,[71309]=true,[71346]=true},{{383266,11413,"nagmara's filled vial",1,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [4505]={"Well of Corruption",361,"ffffffffffffffff","Horde",12566,"water sampling container",{[71139]=true,[71309]=true,[71346]=true},{{383163,12567,"filled flasket",1,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [4726]={"Broodling Essence",46,"ffffffffffffffff","",12284,"Draco-Incarcinatrix 900",{[71139]=true,[71309]=true,[71346]=true},{{383361,12283,"broodling essence",1,8,{[71139]=true,[71309]=true,[71346]=true}}}},
    [4729]={"Kibler's Exotic Pets",1583,"ffffffffffffffff","",12262,"worg pup cage",{[71139]=true,[71309]=true,[71346]=true},{{383133,12263,"caged worg pup",1,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [4735]={"Egg Collection",1583,"ffffffffffffffff","",12287,"Collectronic Module",{[71139]=true,[71309]=true,[71346]=true},{{383403,12241,"collected dragon egg",1,8,{[71139]=true,[71309]=true,[71346]=true}}}},
    [5098]={"All Along the Watchtowers",28,"ffffffffffffffff","",12815,"Beacon Torch",{[71139]=true,[71309]=true,[71346]=true},{{382817,10903,"tower two marked",0,1,{[71139]=true,[71309]=true,[71346]=true}},{382818,10904,"tower three marked",0,1,{[71139]=true,[71309]=true,[71346]=true}},{382819,10905,"tower four marked",0,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [5157]={"Collection of the Corrupt Water",361,"ffffffffffffffff","Horde",12922,"Empty Canteen",{[71139]=true,[71309]=true,[71346]=true},{{382725,12907,"corrupt moonwell water",1,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [6122]={"The Principal Source",0,"55155555b1354c4d","Alliance",15844,"Empty Cliffspring Falls Sampler",{[71139]=true,[71309]=true,[71346]=true},{{383464,15845,"filled cliffspring falls sampler",1,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [6395]={"Marla's Last Wish",154,"ffffffffffffffff","Horde",16333,"Samuel Fipps' remains",{[71139]=true,[71346]=true},{{383005,178090,"samuel's remains buried",2,1,{[71139]=true,[71346]=true}}}},
    [7003]={"Zapped Giants",357,"ffffffffffffffff","",18904,"Zorbin's Ultra-Shrinker",{[71139]=true,[71309]=true,[71346]=true},{{383268,18956,"miniaturization residue",1,15,{[71139]=true,[71309]=true,[71346]=true}}}},
    [7029]={"Vyletongue Corruption",2100,"ffffffffffffffff","",17693,"Coated Cerulean Vial",{[71139]=true,[71309]=true,[71346]=true},{{383836,17696,"filled cerulean vial",1,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [76160]={"Stalk With The Earthmother",215,"0000000000000020","Horde",206176,"Mortar and Pestle",{[71139]=true,[71309]=true,[71346]=true},{{436363,206175,"pine salve",1,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [91770]={"Bark Bite",616,"ffffffffffffffff","",247963,"Fraxinus's poultice",{[71139]=true,[71309]=true,[71346]=true},{{463415,248366,"fraxinus soothed",0,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [92753]={"Destruction in Deadmines",1581,"55155555b1354c4d","Alliance",254553,"Extra-Destructive Explosives",{[71139]=true,[71309]=true,[71346]=true},{{465741,253370,"explosives placed",0,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [93747]={"Violence Into Verdure",616,"ffffffffffffffff","",269944,"enchanted seeds",{[71139]=true,[71309]=true,[71346]=true},{{474450,262036,"ruined ballista reclaimed",0,1,{[71139]=true,[71309]=true,[71346]=true}},{474451,266886,"ruined flying machine reclaimed",0,1,{[71139]=true,[71309]=true,[71346]=true}},{474452,266887,"ruined catapult reclaimed",0,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [95165]={"See Ya, Scallywags!",16591,"ffffffffffffffff","",268505,"Remote Explosive Charge",{[71139]=true,[71309]=true,[71346]=true},{{470100,629425,"first ship charge planted",2,1,{[71139]=true,[71309]=true,[71346]=true}},{470101,629426,"second ship charge planted",2,1,{[71139]=true,[71309]=true,[71346]=true}},{470102,629427,"third ship charge planted",2,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [96241]={"Talkin' bout Toxins, Mon",215,"aa2aaaaa4e0ab3b2","Horde",273015,"Toxin Extractor",{[71139]=true,[71309]=true,[71346]=true},{{472575,273001,"gloomrise toxin sample",1,5,{[71139]=true,[71309]=true,[71346]=true}}}},
    [96435]={"A Fitting End",616,"ffffffffffffffff","",273296,"warlock bones",{[71139]=true,[71309]=true,[71346]=true},{{474262,266513,"warlock bones thrown on slime altar",0,1,{[71139]=true,[71309]=true,[71346]=true}}}},
    [99134]={"Discipline",85,"aa2aaaaa4e0ab3b2","Horde",286176,"disciplinary rod",{[71139]=true,[71309]=true,[71346]=true},{{479408,1746,"deathguards motivated",0,5,{[71139]=true,[71309]=true,[71346]=true}}}},
}
-- Current native held objective, start-item identity and authored method
-- (Efficient Games b71346, CC BY 4.0). This is only a missing-tool warning:
-- don't expand the secure tile, bind an item, infer charges or add a route.
local exactMissingToolPrepNow={
    [2118]={"Plagued Lands",148,"ffffffffffffffff","Alliance",7586,"Tharnariun's trap",{[71346]=true},{{381874,11836,"rabid thistle bear captured",0,1,{[71346]=true},0}}},
    [5097]={"All Along the Watchtowers",28,"ffffffffffffffff","Alliance",12815,"Beacon Torch",{[71346]=true},{{382627,10902,"tower one marked",0,1,{[71346]=true},0},{382628,10903,"tower two marked",0,1,{[71346]=true},1},{382629,10904,"tower three marked",0,1,{[71346]=true},2},{382630,10905,"tower four marked",0,1,{[71346]=true},3}}},
    [5163]={"Are We There, Yeti?",618,"ffffffffffffffff","",12928,"Umi's Mechanical Yeti",{[71346]=true},{{382711,10978,"scare legacki",0,1,{[71346]=true},0},{382712,7583,"scare sprinkle",0,1,{[71346]=true},1},{382713,10977,"scare quixxil",0,1,{[71346]=true},2}}},
    [5282]={"The Restless Souls",2017,"ffffffffffffffff","",13289,"Egan's Blaster",{[71346]=true},{{382541,11122,"souls freed",0,15,{[71346]=true},0}}},
    [5441]={"Lazy Peons",363,"ffffffffffffffff","Horde",16114,"Foreman's Blackjack",{[71346]=true},{{383344,10556,"peons awoken",0,5,{[71346]=true},0}}},
    [5561]={"Kodo Roundup",405,"ffffffffffffffff","",13892,"Kodo Kombobulator",{[71346]=true},{{383304,11627,"kodos tamed",0,5,{[71346]=true},0}}},
    [5581]={"Portals of the Legion",405,"ffffffffffffffff","Horde",14547,"Hand of Iruxos",{[71346]=true},{{383165,11937,"portals banished",0,6,{[71346]=true},0}}},
    [6041]={"When Smokey Sings, I Get Violent",139,"ffffffffffffffff","",15736,"Smokey's Special Compound",{[71346]=true},{{381965,12247,"scourge structures destroyed",0,8,{[71346]=true},0}}},
    [6661]={"Deeprun Rat Roundup",2257,"ffffffffffffffff","Alliance",17117,"Rat Catcher's Flute",{[71346]=true},{{383359,13017,"rats captured",0,5,{[71346]=true},0}}},
    [91772]={"Shhh! We're Hunting Kobolds",9,"ffffffffffffffff","Alliance",247970,"Kobold Tracking Kit",{[71346]=true},{{463417,563442,"followed kobold tracks",2,6,{[71346]=true},1}}},
    [92840]={"Catching Wind",16593,"55155555b1354c4d","Alliance",254584,"Index Esoteria",{[71346]=true},{{465667,253306,"gather data on elemental currents",0,6,{[71346]=true},1}}},
    [92872]={"Dutiful Steps",45,"55155555b1354c4d","Alliance",278543,"Pouch of Tomb Dust",{[71346]=true},{{476295,269668,"pouch of tomb dust thrown into the sea behind stromgarde",0,1,{[71346]=true},0}}},
    [94481]={"A Serving of Strength",16591,"aa2aaaaa4e0ab3b2","Horde",265066,"the supplied stew",{[71346]=true},{{468777,256749,"rog'mar trainee fed",0,8,{[71346]=true},0}}},
    [95198]={"The Return of the King?",15,"55155555b1354c4d","Alliance",269000,"SI:7 Disguise Kit",{[71346]=true},{{470485,260146,"relieve jaina's guard and eavesdrop",0,1,{[71346]=true},0}}},
    [95273]={"Water of Hyjal",616,"ffffffffffffffff","",274373,"Barkskin Purification Tonic",{[71346]=true},{{470217,265026,"secrets of the depths discovered",0,1,{[71346]=true},2}}},
    [95316]={"The Experimental Method",616,"ffffffffffffffff","",273323,"the supplied pinecones",{[71346]=true},{{472684,263806,"vessel workstation disrupted",0,1,{[71346]=true},1},{472685,263808,"disease workstation disrupted",0,1,{[71346]=true},2},{472686,263807,"alchemy workstation disrupted",0,1,{[71346]=true},3},{472687,264352,"slime workstation disrupted",0,1,{[71346]=true},4}}},
    [95642]={"Abominable Magics",16591,"55155555b1354c4d","Alliance",269990,"Crystal Catalyst",{[71346]=true},{{471122,262006,"crystal catalyst filled",0,25,{[71346]=true},0}}},
    [95925]={"Mapping the Way Forward",16985,"55155555b1354c4d","Alliance",271770,"the explorer's map",{[71346]=true},{{471744,263458,"pillar of assimilation",0,1,{[71346]=true},0},{471746,263277,"the achromatic crystal",0,1,{[71346]=true},1},{471870,263461,"the western gates",0,1,{[71346]=true},4},{471871,263460,"the regrowth vestibule",0,1,{[71346]=true},5},{471872,263462,"the unearthed stone watcher",0,1,{[71346]=true},6}}},
    [95955]={"Stick 'Em",16591,"aa2aaaaa4e0ab3b2","Horde",271639,"the supplied spears",{[71346]=true},{{471711,263190,"freshwater crocolisk impaled",0,10,{[71346]=true},1}}},
    [96303]={"Memory Mist",616,"ffffffffffffffff","",273857,"Enchanted Branch",{[71346]=true},{{472842,264715,"wisp released",0,5,{[71346]=true},0}}},
    [96979]={"Sacred Refreshment",616,"ffffffffffffffff","",275991,"Galvinquam's Drinking Gourd",{[71346]=true},{{474629,267213,"galvinquam's drinking gourd refilled",0,1,{[71346]=true},2}}},
    [97292]={"Unending Torment",16611,"aa2aaaaa4e0ab3b2","Horde",281327,"Hissing Serum",{[71346]=true},{{475750,272513,"hissing serum administered",0,1,{[71346]=true},1}}},
    [97536]={"Gnomish Garbage",440,"55155555b1354c4d","Alliance",278194,"Crate of Radioactive Refuse",{[71346]=true},{{476060,269319,"experimental refuse discarded",0,5,{[71346]=true},0}}},
    [98067]={"Eyes of the Sentinels",1657,"55155555b1354c4d","Alliance",279378,"Sentinel Owls",{[71346]=true},{{476834,270418,"cenarion hold depths entrance",0,1,{[71346]=true},0},{476835,270419,"darnassus bank",0,1,{[71346]=true},1},{476836,270420,"craftsman's terrace inn",0,1,{[71346]=true},2},{476837,270421,"city gate",0,1,{[71346]=true},3}}},
    [5098]={"All Along the Watchtowers",28,"ffffffffffffffff","Horde",12815,"Beacon Torch",{[71346]=true},{{382816,10902,"tower one marked",0,1,{[71346]=true},0,"Horde"}}},
}
local questToolItemFields={"itemID","itemId","objectID","objectId"}
local questToolNPCFields={"npcID","npcId","creatureID","creatureId","monsterID","monsterId","objectID","objectId"}
local function questToolPending(o,r,build,complete)
    complete=complete==true
    if not r[6][build] or not public(o,"table") or not public(o.type,"string")
        or not public(o.finished,"boolean") or o.finished~=complete or not public(o.text,"string") or #o.text>190 then return false end
    local k,typ=o.type,o.objectiveType
    local idType=r[4]
    if not (public(typ,"nil") or public(typ,"number") and typ==idType) then return false end
    local subjects
    if idType==1 and k=="item" then
        subjects=questToolItemFields
    elseif idType==2 and (k=="gameObject" or k=="object") then
        subjects=nativeActionSubjects
    elseif idType==0 and (k=="monster" or k=="kill") then
        subjects=questToolNPCFields
    else return false end
    if not nativeActionIdentity(o,nativeActionRecords,r[1]) or not nativeActionIdentity(o,subjects,r[2]) then return false end
    if idType==1 then
        for _,f in ipairs(fieldNPCSubject) do if not public(o[f],"nil") then return false end end
        for _,f in ipairs(fieldNonSubjects) do if not public(o[f],"nil") then return false end end
    elseif idType==2 then
        for _,f in ipairs(nativeActionNotObjects) do if not public(o[f],"nil") then return false end end
    elseif idType==0 then
        for _,f in ipairs(fieldItemSubject) do if not public(o[f],"nil") then return false end end
        for _,f in ipairs(fieldNonSubjects) do if not public(o[f],"nil") then return false end end
    end
    for _,f in ipairs(fieldCriteriaSubject) do if not public(o[f],"nil") then return false end end
    for _,f in ipairs(fieldAreaSubject) do if not public(o[f],"nil") then return false end end
    local raw=o.text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    local line=cleanObjective(raw)
    if not line or line:gsub("[%.!]+$","")~=r[3] then return false end
    local n,got=o.numRequired,o.numFulfilled
    local count,total=raw:match("(%d+)%s*/%s*(%d+)")
    if not public(n,"number") or not public(got,"number") or n~=r[5] or got%1~=0 or got<0 or (complete and got~=n or not complete and got>=n)
        or count and (tonumber(count)~=got or tonumber(total)~=n) then return false end
    for rawID in raw:gmatch("|Hitem:(%d+)") do if idType~=1 or tonumber(rawID)~=r[2] then return false end end
    return true
end
local function rankQuestToolProfile(qid,list,profiles)
    local p=pos(qid) and (profiles or exactQuestToolPrep)[qid]
    if not p or not english() or not public(list,"table") or #list<1 or #list>25 then return end
    local build,v=cohortClientBuild()
    if not pos(build) or not public(v,"string") or v~="1.60.1" or not p[7][build] then return end
    local Q=C_QuestLog
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local title=value(Q and Q.GetTitleForQuestID,qid)
    local ready=value(Q and Q.ReadyForTurnIn,qid)
    if not def or def[9]~=p[1] or def[3]~=p[2] or def[5]~=p[3] or title~=nil and title~=p[1]
        or value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.IsQuestDisabledForSession,qid)==true
        or value(Q and Q.IsFailed,qid)==true or value(Q and Q.IsQuestFlaggedCompleted,qid)==true or ready==true or ready==1 then return end
    local side=value(UnitFactionGroup,"player")
    if side~="Alliance" and side~="Horde" or p[4]~="" and p[4]~=side then return end
    if p[3]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
            or value(AT.QuestCatalogRaceAllows,p[3],race,side=="Horde" and 2 or 1)~=true then return end
    end
    return p,build
end
local function missingToolRowIdentity(o,qid,r)
    if not nativeActionIdentity(o,{"questID","questId"},qid) then return end
    for _,key in ipairs({"typeId","typeID"}) do
        local typ=o[key]
        if not public(typ,"nil") and (not public(typ,"number") or typ~=r[4]) then return end
    end
    for _,key in ipairs({"storageIndex","objectiveStorageIndex"}) do
        local slot=o[key]
        if not public(slot,"nil") and (not public(slot,"number") or slot~=r[7]) then return end
    end
    for _,key in ipairs({"isHidden","hidden","isLocked","isAvailable"}) do
        local flag=o[key]
        if not public(flag,"nil") and (not public(flag,"boolean") or flag==(key~="isAvailable")) then return end
    end
    return true
end
local function exactMissingToolPending(qid,list)
    local p,build=rankQuestToolProfile(qid,list,exactMissingToolPrepNow)
    if not p then return end
    local Q=C_QuestLog
    if value(Q.ReadyForTurnIn,qid)~=false or value(Q.IsQuestFlaggedCompleted,qid)~=false
        or value(Q.IsComplete,qid)~=false or value(Q.IsFailed,qid)~=false
        or value(Q.IsQuestDisabledForSession,qid)~=false or value(Q.GetTitleForQuestID,qid)~=p[1] then return end
    local index=value(Q.GetLogIndexForQuestID,qid)
    local info=pos(index) and value(Q.GetInfo,index)
    if not public(info,"table") or not public(info.questID,"number") or info.questID~=qid
        or not public(info.title,"string") or info.title~=p[1]
        or not public(info.isHidden,"boolean") or info.isHidden then return end
    for _,key in ipairs({"isHeader","isComplete","isFailed","isDisabled"}) do
        local v=info[key]
        if not public(v,"nil") and not (public(v,"boolean") and not v) then return end
    end
    for _,r in ipairs(p[8]) do
        local found,possible
        for _,o in ipairs(list) do
            if not public(o,"table") then return end
            local caption=cleanObjective(o.text)
            local same=caption and caption:gsub("[%.!]+$","")==r[3]
            for _,key in ipairs(nativeActionRecords) do
                if public(o[key],"number") and o[key]==r[1] then same=true end
            end
            if same then
                if possible then return end
                possible=true
                if questToolPending(o,r,build) and missingToolRowIdentity(o,qid,r) then found=true end
            end
        end
        if found then return p end
    end
end
function AT.GetRankQuestMissingToolHint(qid,list)
    local p,build=rankQuestToolProfile(qid,list)
    local missing
    if p then
        for _,r in ipairs(p[8]) do
            local n=0
            for _,o in ipairs(list) do
                if questToolPending(o,r,build) then n=n+1 end
            end
            if n>1 then return end -- repeated objective list cannot prove a phase
            if n==1 then missing=true end
        end
    end
    if not missing then p=exactMissingToolPending(qid,list) end
    if not p then return end
    local getCount=C_Item and C_Item.GetItemCount or GetItemCount
    local count=value(getCount,p[5],false,false,false,false)
    if not public(count,"number") or count~=0 then return end
    local name=value(C_Item and C_Item.GetItemNameByID,p[5])
    if not public(name,"string") or name=="" or #name>120 or name:find("[|\n\r]") then name=p[6] end
    return "Quest tool not in bags: "..name.."."
end

-- Exact manually used, stage-bound tools from the same reviewed native ledger.
-- Captions describe the use context but do not guess cast range or permissions.
local exactQuestToolTiles={
    [553]={1538,false,"Charge the rod at a pyre not yet charged for your quest: Azel and Veraz are in the Foothill Caverns; Uzel is in the cave farther north."},
    [592]={3607,true,"Use the Soul Gem on Yenniku at the Ruins of Aboraz along the Crystal Shore to capture his soul."},
    [924]={5099,true,"Bring the Flawed Power Stone to the Altar of Fire on Dreadmist Peak before it expires."},
    [974]={16378,true,"Take temperature readings at the hot spots on Fire Plume Ridge until you find the hottest one."},
    [1861]={8919,true,"Fill the flask at the foot of Mirror Lake's waterfall, southwest of Stormwind."},
    [3123]={11886,true,"Defeat a Wildkin in the Hinterlands, then use the vessel on its remains to capture its muisek."},
    [3124]={11887,true,"Use the vessel on fallen Frayfeather Hippogryphs in the High Wilderness."},
    [3126]={11885,true,"Defeat Wandering Forest Walkers, then use the vessel on their remains."},
    [3127]={11889,true,"Use the vessel on fallen Land Walkers or Cliff Giants."},
    [3883]={13630,true,"Scrape the hive wall beside the hanging larvae in a Gorishi hatchery in southern Un'Goro."},
    [4024]={13982,true,"After defeating Bael'Gar in Blackrock Depths, use the molt on his remains to collect his inner flame."},
    [4201]={14929,true,"Fill the empty vial at Golakka Springs in Un'Goro. The other potion ingredients are separate steps."},
    [4505]={15649,true,"Fill the container at the Jadefire moonwell in the Ruins of Constellas, south of Bloodvenom Post."},
    [4726]={16007,true,"Use the device on a living broodling in the Burning Steppes before defeating it for the essence."},
    [4729]={15998,true,"Use the cage on a Bloodaxe Worg Pup in Blackrock Spire."},
    [4735]={15958,true,"Freeze a dragon egg in the Rookery before using the Collectronic Module to collect it."},
    [5098]={17016,false,"Stand in the doorway of a still-unmarked Andorhal watchtower before using the Beacon Torch."},
    [5157]={17161,true,"Fill the Empty Canteen at the moonwell in the middle of Jaedenar, not the Ruins of Constellas."},
    [6122]={19564,true,"Take a water sample at the cave entrance beside Cliffspring Falls in Darkshore."},
    [6395]={20364,true,"Bury Samuel's remains at Marla's grave in the first row of the Deathknell graveyard."},
    [7003]={23359,true,"Shrink a living Feralas giant before defeating it for Miniaturization Residue."},
    [7029]={21884,true,"Fill this coated vial at the orange crystal pool in Maraudon; the filled vial is the separate tool for the vines."},
    [76160]={412428,true,"Carry eight Windfury Cones to make Pine Salve with the Mortar and Pestle."},
    [91770]={1246026,true,"Apply the poultice to Fraxinus where his bark is split and leaking sap."},
    [92753]={1258822,true,"Plant the explosives beside the hidden forge in the Deadmines, then meet Alba Fairmoon at the exit."},
    [93747]={1287099,true,"Plant the seeds beside a ruined war machine whose reclamation counter is still unfinished."},
    [95165]={1282576,true,"Plant each remaining charge in a ship's hull near its cannons. Leave the ships after all three are placed."},
    [96241]={1291549,true,"Use the extractor on Gnawed Corpses in Gloomrise, not on living creatures nearby."},
    [96435]={1292052,true,"Follow the road west from Felflick and throw the bones onto the bone pile by the slime pools."},
    [99134]={1319421,true,"Use the disciplinary rod on Deathguards to advance the motivation counter."},
}
local function exactToolTilePhase(qid)
    local rule=pos(qid) and exactQuestToolTiles[qid]
    if not rule then return end
    local list=value(C_QuestLog and C_QuestLog.GetQuestObjectives,qid)
    local p,build=rankQuestToolProfile(qid,list)
    if not p then return end
    local pending=false
    for _,r in ipairs(p[8]) do
        local seen
        for _,o in ipairs(list) do
            local open=questToolPending(o,r,build,false)
            local done=not open and questToolPending(o,r,build,true)
            if not public(o,"table") then return end
            local identified=pos(o.objectiveID) and o.objectiveID==r[1]
                or pos(o.objectiveId) and o.objectiveId==r[1]
            local named=public(o.text,"string") and cleanObjective(o.text)==r[3]
            if (identified or named) and not open and not done then return end
            if open or done then
                if seen then return end
                seen=true
                if open then pending=true end
            end
        end
        if not seen then return end
    end
    return rule,p[5],pending
end
function AT.GetRankQuestRetiredToolTile(qid)
    local rule,item,pending=exactToolTilePhase(qid)
    if rule and rule[2] and not pending then return item end
end

local exactCurrentTileQuest

-- Valthalak chain gear hand-ins and exact creature stages. The game can
-- grant a future chain piece or a usable spell long before this step needs it.
-- Original Forever quest templates: Efficient Games (CC BY 4.0).
do
local rankQuestChainToolStages=(function()
local stages={}
    stages[8952]={"Anthion's Parting Words","55155555b1354c4d","Alliance",3,1537,{[71139]=true,[71309]=true,[71346]=true},{[22047]=true},{[22047]=true},{
        {384494,16675,"item",1,"beaststalker's boots"},
        {384495,16678,"item",1,"beaststalker's pants"},
        {384496,16679,"item",1,"beaststalker's mantle"},
    }}
    stages[8953]={"Anthion's Parting Words","55155555b1354c4d","Alliance",8,1537,{[71139]=true,[71309]=true,[71346]=true},{[22047]=true},{[22047]=true},{
        {384064,16682,"item",1,"magister's boots"},
        {384065,16687,"item",1,"magister's leggings"},
        {384066,16689,"item",1,"magister's mantle"},
    }}
    stages[8954]={"Anthion's Parting Words","55155555b1354c4d","Alliance",2,1537,{[71139]=true,[71309]=true,[71346]=true},{[22047]=true},{[22047]=true},{
        {384504,16725,"item",1,"lightforge boots"},
        {384505,16728,"item",1,"lightforge legplates"},
        {384506,16729,"item",1,"lightforge spaulders"},
    }}
    stages[8959]={"Anthion's Parting Words","55155555b1354c4d","Alliance",1,1537,{[71139]=true,[71309]=true,[71346]=true},{[22047]=true},{[22047]=true},{
        {384828,16734,"item",1,"boots of valor"},
        {384829,16732,"item",1,"legplates of valor"},
        {384830,16733,"item",1,"spaulders of valor"},
    }}
    stages[8967]={"The Left Piece of Lord Valthalak's Amulet","ffffffffffffffff","Neutral",0,2557,{[71139]=true,[71309]=true,[71346]=true},{},{[22050]=true},{
        {384698,16097,"monster",1,"isalien"},
        {384699,21984,"item",1,"left piece of lord valthalak's amulet"},
        {384700,22050,"item",1,"brazier of beckoning"},
    }}
    stages[8968]={"The Left Piece of Lord Valthalak's Amulet","ffffffffffffffff","Neutral",0,2017,{[71139]=true,[71309]=true,[71346]=true},{},{[22051]=true},{
        {384404,16101,"monster",1,"jarien"},
        {384405,16102,"monster",1,"sothos"},
        {384406,21984,"item",1,"left piece of lord valthalak's amulet"},
        {384407,22051,"item",1,"brazier of beckoning"},
    }}
    stages[8969]={"The Left Piece of Lord Valthalak's Amulet","ffffffffffffffff","Neutral",0,2057,{[71139]=true,[71309]=true,[71346]=true},{},{[22052]=true},{
        {385059,16118,"monster",1,"kormok"},
        {385060,21984,"item",1,"left piece of lord valthalak's amulet"},
        {385061,22052,"item",1,"brazier of beckoning"},
    }}
    stages[8989]={"The Right Piece of Lord Valthalak's Amulet","ffffffffffffffff","Neutral",0,1583,{[71139]=true,[71309]=true,[71346]=true},{},{[22049]=true},{
        {384565,16080,"monster",1,"mor grayhoof"},
        {384566,22048,"item",1,"lord valthalak's amulet"},
        {384567,22049,"item",1,"brazier of beckoning"},
    }}
    stages[8990]={"The Right Piece of Lord Valthalak's Amulet","ffffffffffffffff","Neutral",0,2557,{[71139]=true,[71309]=true,[71346]=true},{},{[22050]=true},{
        {384736,16097,"monster",1,"isalien"},
        {384737,22048,"item",1,"lord valthalak's amulet"},
        {384738,22050,"item",1,"brazier of beckoning"},
    }}
    stages[8991]={"The Right Piece of Lord Valthalak's Amulet","ffffffffffffffff","Neutral",0,2017,{[71139]=true,[71309]=true,[71346]=true},{},{[22051]=true},{
        {384602,16101,"monster",1,"jarien"},
        {384603,16102,"monster",1,"sothos"},
        {384604,22048,"item",1,"lord valthalak's amulet"},
        {384605,22051,"item",1,"brazier of beckoning"},
    }}
    stages[8994]={"Final Preparations","ffffffffffffffff","Neutral",0,25,{[71139]=true,[71309]=true,[71346]=true},{[22048]=true},{[22048]=true},{
        {385078,22138,"item",40,"blackrock bracer"},
        {385079,13512,"item",1,"flask of supreme power"},
    }}
    stages[8995]={"Mea Culpa, Lord Valthalak","ffffffffffffffff","Neutral",0,1583,{[71139]=true,[71309]=true,[71346]=true},{[22048]=true},{[22056]=true},{
        {384797,16042,"monster",1,"lord valthalak"},
        {384798,22048,"item",1,"lord valthalak's amulet"},
    }}
    stages[9017]={"Anthion's Parting Words","aa2aaaaa4e0ab3b2","Horde",3,1637,{[71139]=true,[71309]=true,[71346]=true},{[22047]=true},{[22047]=true},{
        {385019,16675,"item",1,"beaststalker's boots"},
        {385020,16678,"item",1,"beaststalker's pants"},
        {385021,16679,"item",1,"beaststalker's mantle"},
    }}
    stages[9018]={"Anthion's Parting Words","aa2aaaaa4e0ab3b2","Horde",8,1637,{[71309]=true,[71346]=true},{[21986]=true},{[21986]=true},{
        {385113,16682,"item",1,"magister's boots"},
        {385114,16687,"item",1,"magister's leggings"},
        {385115,16689,"item",1,"magister's mantle"},
    }}
    stages[9021]={"Anthion's Parting Words","aa2aaaaa4e0ab3b2","Horde",9,1637,{[71139]=true,[71309]=true,[71346]=true},{[22047]=true},{[22047]=true},{
        {384822,16704,"item",1,"dreadmist sandals"},
        {384823,16699,"item",1,"dreadmist leggings"},
        {384824,16701,"item",1,"dreadmist mantle"},
    }}
    stages[84179]={"Anthion's Parting Words","55155555b1354c4d","Alliance",11,1537,{[71139]=true,[71309]=true,[71346]=true},{[22047]=true},{[22047]=true},{
        {451952,16715,"item",1,"wildheart boots"},
        {451953,16719,"item",1,"wildheart kilt"},
        {451954,16718,"item",1,"wildheart spaulders"},
    }}
    stages[84182]={"Anthion's Parting Words","55155555b1354c4d","Alliance",2,1537,{[71139]=true,[71309]=true,[71346]=true},{[22047]=true},{[22047]=true},{
        {451970,16725,"item",1,"lightforge boots"},
        {451971,16728,"item",1,"lightforge legplates"},
        {451972,16729,"item",1,"lightforge spaulders"},
    }}
    stages[84183]={"Anthion's Parting Words","55155555b1354c4d","Alliance",5,1537,{[71139]=true,[71309]=true,[71346]=true},{[22047]=true},{[22047]=true},{
        {451976,16691,"item",1,"devout sandals"},
        {451977,16694,"item",1,"devout skirt"},
        {451978,16695,"item",1,"devout mantle"},
    }}
    stages[84190]={"Anthion's Parting Words","aa2aaaaa4e0ab3b2","Horde",5,1637,{[71139]=true,[71309]=true,[71346]=true},{[22047]=true},{[22047]=true},{
        {452018,16691,"item",1,"devout sandals"},
        {452019,16694,"item",1,"devout skirt"},
        {452020,16695,"item",1,"devout mantle"},
    }}
    stages[84191]={"Anthion's Parting Words","aa2aaaaa4e0ab3b2","Horde",4,1637,{[71139]=true,[71309]=true,[71346]=true},{[22047]=true},{[22047]=true},{
        {452024,16711,"item",1,"shadowcraft boots"},
        {452025,16709,"item",1,"shadowcraft pants"},
        {452026,16708,"item",1,"shadowcraft spaulders"},
    }}
    stages[84192]={"Anthion's Parting Words","aa2aaaaa4e0ab3b2","Horde",7,1637,{[71139]=true,[71309]=true,[71346]=true},{[22047]=true},{[22047]=true},{
        {452030,16670,"item",1,"boots of elements"},
        {452031,16668,"item",1,"kilt of elements"},
        {452032,16669,"item",1,"pauldrons of elements"},
    }}
    stages[84193]={"Anthion's Parting Words","aa2aaaaa4e0ab3b2","Horde",9,1637,{[71139]=true,[71309]=true,[71346]=true},{[22047]=true},{[22047]=true},{
        {452036,16704,"item",1,"dreadmist sandals"},
        {452037,16699,"item",1,"dreadmist leggings"},
        {452038,16701,"item",1,"dreadmist mantle"},
    }}
    stages[84194]={"Anthion's Parting Words","aa2aaaaa4e0ab3b2","Horde",1,1637,{[71139]=true,[71309]=true,[71346]=true},{[22047]=true},{[22047]=true},{
        {452042,16734,"item",1,"boots of valor"},
        {452043,16732,"item",1,"legplates of valor"},
        {452044,16733,"item",1,"spaulders of valor"},
    }}
    stages[97413]={"Anthion's Parting Words","aa2aaaaa4e0ab3b2","Horde",2,1637,{[71139]=true,[71309]=true,[71346]=true},{[22047]=true},{[22047]=true},{
        {475887,16725,"item",1,"lightforge boots"},
        {475888,16728,"item",1,"lightforge legplates"},
        {475889,16729,"item",1,"lightforge spaulders"},
    }}
    stages[97449]={"Anthion's Parting Words","55155555b1354c4d","Alliance",7,1537,{[71139]=true,[71309]=true,[71346]=true},{[22047]=true},{[22047]=true},{
        {475926,16670,"item",1,"boots of elements"},
        {475927,16668,"item",1,"kilt of elements"},
        {475928,16669,"item",1,"pauldrons of elements"},
    }}
return stages
end)()

local function chainTileObjectiveMatches(o,r)
    local k=r[3]
    local kind=o.type
    if not public(kind,"string") or kind~=k and not (k=="monster" and kind=="kill") then return false end
    local nativeType=k=="item" and 1 or 0
    for _,field in ipairs({"objectiveType","typeId","typeID"}) do
        local v=o[field]
        if not public(v,"nil") and (not public(v,"number") or v~=nativeType) then return false end
    end
    local objects=k=="item" and questToolItemFields or questToolNPCFields
    if not nativeActionIdentity(o,nativeActionRecords,r[1]) or not nativeActionIdentity(o,objects,r[2]) then return false end
    local foreign=k=="item" and fieldNPCSubject or fieldItemSubject
    for _,fields in ipairs({foreign,fieldNonSubjects,fieldCriteriaSubject,fieldAreaSubject}) do
        for _,f in ipairs(fields) do if not public(o[f],"nil") then return false end end
    end
    local raw=o.text
    if not public(raw,"string") or #raw>200 then return false end
    for linked in raw:gmatch("|Hitem:(%d+)") do
        if k~="item" or tonumber(linked)~=r[2] then return false end
    end
    local line=cleanObjective(raw:gsub("|Hitem:%d+[^|]*|h%[([^]]+)%]|h","%1"))
    if not line then return false end
    line=line:gsub("[%.!]+$","")
    line=k=="monster" and (killSubject(line) or line) or line
    if line~=r[5] then return false end
    local have,need,done=o.numFulfilled,o.numRequired,o.finished
    if not public(done,"boolean") or not public(need,"number") or need~=r[4]
        or not public(have,"number") or have%1~=0 or have<0 or have>need or done~=(have==need) then return false end
    local head,headTotal=raw:match("^%s*(%d+)%s*/%s*(%d+)[%s:]+")
    local tail,tailTotal=raw:match("(%d+)%s*/%s*(%d+)%)?%s*$")
    if head and (tonumber(head)~=have or tonumber(headTotal)~=need)
        or tail and (tonumber(tail)~=have or tonumber(tailTotal)~=need) then return false end
    return true
end

function AT.GetRankQuestChainTileSuppression(qid)
    local p=pos(qid) and rankQuestChainToolStages[qid]
    if not p or not AT.db or AT.db.enabled==false or AT.db.questHUDEnabled~=true or not english() then return end
    local build,version=cohortClientBuild()
    local Q=C_QuestLog
    if version~="1.60.1" or not build or not p[6][build] or value(Q and Q.IsOnQuest,qid)~=true
        or value(Q and Q.GetTitleForQuestID,qid)~=p[1] or value(Q and Q.IsFailed,qid)==true
        or value(Q and Q.IsQuestDisabledForSession,qid)==true or value(Q and Q.IsQuestFlaggedCompleted,qid)==true then return end
    local native=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not native or native[3]~=p[5] or native[5]~=p[2] or native[9]~=p[1] then return end
    local side=value(UnitFactionGroup,"player")
    if side~="Alliance" and side~="Horde" or p[3]~="Neutral" and side~=p[3] then return end
    if p[2]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or value(AT.QuestCatalogRaceAllows,p[2],race,side=="Alliance" and 1 or 2)~=true then return end
    end
    if p[4]~=0 then
        if type(UnitClass)~="function" then return end
        local ok,_,_,class=pcall(UnitClass,"player")
        if not ok or not pos(class) or class~=p[4] then return end
    end
    local list=value(Q and Q.GetQuestObjectives,qid)
    if not public(list,"table") or #list~=#p[9] then return end
    local seen,bossPending={},false
    for i=1,#p[9] do
        local o=list[i]
        if not public(o,"table") then return end
        local matched
        for _,r in ipairs(p[9]) do
            if chainTileObjectiveMatches(o,r) then
                if matched or seen[r[1]] then return end
                matched=r
            end
        end
        if not matched then return end
        seen[matched[1]]=true
        if matched[3]=="monster" and not o.finished then bossPending=true end
    end
    -- A held item is not permission to use it on this step. Both the visual
    -- list and existing hardware-click recheck consult this same decision.
    return bossPending and p[7] or p[8]
end

-- Read-only right-hand item captions. Every tool has a progressed exact
-- Forever use witness and the admitted builds have the same native objective.
-- Intentionally do not add a tile or hook, start a sampler, or change its click.
local witnessedTileHints={
    [3912]={"Meet at the Grave",490,"ffffffffffffffff","",0,11243,417627,{[71139]=true,[71309]=true,[71346]=true},"Drink the Videre Elixir at the graveyard just outside Gadgetzan, then continue to Gaeriyan.",{{477491,271897,"monster",1,"videre elixir used at gravestone"}}},
    [3962]={"It's Dangerous to Go Alone",490,"ffffffffffffffff","",0,11522,14247,{[71139]=true,[71309]=true,[71346]=true},"Use the Silver Totem on Blazerunner to strip his protective aura before fighting him on Fire Plume Ridge.",{{382976,9376,"monster",1,"blazerunner"}}},
    [5441]={"Lazy Peons",363,"ffffffffffffffff","Horde",0,16114,19938,{[71139]=true,[71309]=true,[71346]=true},"Use the Foreman’s Blackjack on a sleeping Lazy Peon in the Valley of Trials, not one already awake.",{{383344,10556,"monster",5,"peons awoken"}}},
    [8924]={"Hunting for Ectoplasm",440,"ffffffffffffffff","",0,21946,27433,{[71139]=true,[71309]=true,[71346]=true},"Use the Distiller near incorporeal undead in the region for a still-unfinished ectoplasm counter.",{{383822,21937,"item",12,"scorched ectoplasm"},{383823,21936,"item",12,"frozen ectoplasm"},{383824,21935,"item",12,"stable ectoplasm"}},{"Scorched in Silithus","Frozen in Winterspring","Stable in Eastern Plaguelands"}},
    [65604]={"The Binding",0,"ffffffffffffffff","Horde",9,190187,366902,{[71139]=true,[71309]=true,[71346]=true},"At the summoning circle in Neeru’s tent, use the Withered Scarf if the incubus is not already present.",{{423144,185335,"monster",1,"summoned incubus"}}},
    [76240]={"Stalk With The Earthmother",215,"0000000000000020","Horde",0,206344,412718,{[71139]=true,[71309]=true,[71346]=true},"Bring a Raw Brilliant Smallfish to Boarton Shadetotem in Thunder Bluff. Use the Knife Set in front of him.",{{436442,206345,"item",1,"fish chunks"}}},
    [86667]={"Snowbound",38,"55155555b1354c4d","Alliance",0,279380,1306628,{[71139]=true,[71309]=true,[71346]=true},"Fill the ceramic jar with snow at the tunnel entrance of South Gate Pass, then bring it to Norric Lochthane.",{{476820,279379,"item",1,"jar of snow"}}},
    [92683]={"Flutterfly Dust",16593,"ffffffffffffffff","",0,253666,1257010,{[71139]=true,[71309]=true,[71346]=true},"Use the Flutterfly Swatter on Flutterflies in the Gustberry Lowlands to collect their dust.",{{465407,253595,"item",5,"flutterfly dust"}}},
    [93404]={"Rot and Regret",2100,"ffffffffffffffff","",0,258296,1265776,{[71139]=true,[71309]=true,[71346]=true},"Carry the Vial of Earth Song Water out of Maraudon and use it to extinguish Woodwyrd at the Forlorn Gardens.",{{466929,255638,"monster",1,"woodwyrd extinguished"}}},
    [94888]={"No Soldier Left Behind",16591,"55155555b1354c4d","Alliance",0,265821,1277271,{[71139]=true,[71309]=true,[71346]=true},"Use the Twilight Cage Key on a still-closed Twilight Cage to free a Farholde Scout, not on the scout directly.",{{469299,272737,"monster",5,"farholde scouts rescued"}}},
    [95267]={"The Monster Surfaces",16591,"ffffffffffffffff","",0,268647,1283137,{[71139]=true,[71309]=true,[71346]=true},"If the sea monster has not surfaced, use the bait on the fresh wreckage by the murloc islands before collecting its head.",{{470205,268633,"item",1,"sea monster's head"}}},
    [96018]={"Powering the Pylons",16651,"ffffffffffffffff","",0,271882,1289727,{[71139]=true,[71309]=true,[71346]=true},"After collecting the mana, use these parts to restore the western or eastern pylon whose repair remains unfinished.",{{471842,263435,"monster",1,"western pylon repaired"},{471843,263436,"monster",1,"eastern pylon repaired"}},{"western pylon","eastern pylon"}},
    [96082]={"Doctor's Orderly",16591,"55155555b1354c4d","Alliance",0,272126,1290242,{[71139]=true,[71346]=true},"Use the Makeshift Bandages to treat a wounded soldier who still needs medical attention at Farholde Keep.",{{472119,263614,"monster",3,"wounded soldier treated"}}},
    [96084]={"Something's in the Water",16591,"55155555b1354c4d","Alliance",0,281229,1310594,{[71139]=true,[71309]=true,[71346]=true},"Fill the empty phial at a pool in the plains north of Farholde Keep, then return the water sample to Sister Rowland.",{{472121,281228,"item",1,"filled freshwater phial"}}},
}
local inactiveTileQuestStates={"ReadyForTurnIn","IsFailed","IsQuestDisabledForSession","IsComplete"}
do
-- Actual need/greed history from signed Efficient Games Forever b71346 (CC BY 4.0).
-- Only passive acquisition advice: an encounter is not a creature target,
-- a floor number, a guaranteed drop, or an estimate of the chance to loot.
local profiles={
    [5068]={"Breastplate of Bloodthirst",618,"ffffffffffffffff",382784,5,12753,"",0,true},
    [5167]={"Legplates of the Chromatic Defier",28,"ffffffffffffffff",382617,5,12753,"",0},
    [8942]={"Just Compensation",1637,"aa2aaaaa4e0ab3b2",384086,1,16672,"Horde",7},
    [8950]={"The Instigator's Enchantment",2557,"ffffffffffffffff",382012,4,20520,"",0},
    [8953]={"Anthion's Parting Words",1537,"55155555b1354c4d",384066,1,16689,"Alliance",8},
    [8954]={"Anthion's Parting Words",1537,"55155555b1354c4d",384506,1,16729,"Alliance",2},
    [8959]={"Anthion's Parting Words",1537,"55155555b1354c4d",384830,1,16733,"Alliance",1},
    [8999]={"Saving the Best for Last",1537,"55155555b1354c4d",384560,1,16720,"Alliance",11},
    [9004]={"Saving the Best for Last",1537,"55155555b1354c4d",384410,1,16721,"Alliance",4,true},
    [9007]={"Saving the Best for Last",1637,"aa2aaaaa4e0ab3b2",384998,1,16720,"Horde",11},
    [9010]={"Saving the Best for Last",1637,"aa2aaaaa4e0ab3b2",384906,1,16721,"Horde",4,true},
    [9018]={"Anthion's Parting Words",1637,"aa2aaaaa4e0ab3b2",385115,1,16689,"Horde",8},
    [9022]={"Anthion's Parting Words",1637,"aa2aaaaa4e0ab3b2",384993,1,16733,"Horde",1},
    [84181]={"Anthion's Parting Words",1537,"55155555b1354c4d",451966,1,16689,"Alliance",8},
    [84182]={"Anthion's Parting Words",1537,"55155555b1354c4d",451972,1,16729,"Alliance",2},
    [84186]={"Anthion's Parting Words",1537,"55155555b1354c4d",451996,1,16733,"Alliance",1},
    [84192]={"Anthion's Parting Words",1637,"aa2aaaaa4e0ab3b2",452032,1,16669,"Horde",7},
    [84194]={"Anthion's Parting Words",1637,"aa2aaaaa4e0ab3b2",452044,1,16733,"Horde",1},
    [84195]={"Saving the Best for Last",1537,"55155555b1354c4d",452047,1,16720,"Alliance",11},
    [84200]={"Saving the Best for Last",1537,"55155555b1354c4d",452068,1,16721,"Alliance",4},
    [84203]={"Saving the Best for Last",1637,"aa2aaaaa4e0ab3b2",452079,1,16720,"Horde",11},
    [84207]={"Saving the Best for Last",1637,"aa2aaaaa4e0ab3b2",452096,1,16721,"Horde",4},
    [97413]={"Anthion's Parting Words",1637,"aa2aaaaa4e0ab3b2",475889,1,16729,"Horde",2},
    [97448]={"Just Compensation",1537,"55155555b1354c4d",475919,1,16672,"Alliance",7},
    [97449]={"Anthion's Parting Words",1537,"55155555b1354c4d",475928,1,16669,"Alliance",7},
}
local gearNames={
    [16720]="wildheart cowl",[16689]="magister's mantle",[16672]="gauntlets of elements",
    [16669]="pauldrons of elements",[16733]="spaulders of valor",[16729]="lightforge spaulders",
    [16721]="shadowcraft tunic",[12753]="skin of shadow",[20520]="dark rune",
}
local groupSources={
    [16720]={"Scholomance","Darkmaster Gandling"},
    [16689]={"Scholomance","Ras Frostwhisperer"},
    [16672]={"Blackrock Spire","Pyroguard Emberseer"},
    [16669]={"Blackrock Spire","Warchief Rend Blackhand"},
    [16733]={"Blackrock Spire","Warchief Rend Blackhand"},
    [16729]={"Blackrock Spire","The Beast"},
    [16721]={"Upper Blackrock Spire","General Drakkisath"},
    [12753]={"Scholomance","Instructor Malicia"},
    [20520]={"Scholomance","Lady Illucia Barov, Lorekeeper Polkelt or The Ravenian"},
}

-- Current client creature questItems, not corpse windows or drop percentages.
-- Exact signed pairs across the enUS Forever b71346 templates (Efficient Games, CC BY 4.0).
local nativeCreatureListings={
    [429]={{"Wild Hearts",130,"ffffffffffffffff",380369,3,3164,"Horde",0,false,"discolored worg heart","Bloodsnout Worg"}},
    [470]={{"Digging Through the Ooze",11,"ffffffffffffffff",380636,1,3349,"",0,false,"sida's bag","Crimson Ooze, Monstrous Ooze"}},
    [496]={{"Elixir of Suffering",267,"ffffffffffffffff",380600,1,3477,"Horde",0,false,"creeper ichor","Elder Moss Creeper"}},
    [547]={{"Humbert's Sword",267,"ffffffffffffffff",380526,1,3693,"Horde",0,false,"humbert's sword","Tamra Stormpike"}},
    [621]={{"Zanzil's Secret",33,"ffffffffffffffff",381248,12,4016,"",0,false,"zanzil's mixture","Maury \"Club Foot\" Wilkins"}},
    [639]={{"Sigil of Strom",45,"aa2aaaaa4e0ab3b2",380403,1,4440,"Horde",0,false,"sigil of strom","Syndicate Conjuror, Syndicate Magus"}},
    [682]={{"Stromgarde Badges",45,"ffffffffffffffff",380868,15,4506,"Alliance",0,false,"stromgarde badge","Syndicate Magus"}},
    [766]={{"Mazzranache",215,"ffffffffffffffff",381163,1,4804,"Horde",0,false,"prairie wolf heart","Prairie Stalker, Prairie Wolf Alpha"},{"Mazzranache",215,"ffffffffffffffff",381165,1,4806,"Horde",0,false,"plainstrider scale","Elder Plainstrider"},{"Mazzranache",215,"ffffffffffffffff",381166,1,4807,"Horde",0,false,"swoop gizzard","Taloned Swoop"}},
    [845]={{"The Zhevra",17,"ffffffffffffffff",380610,4,5086,"Horde",0,false,"zhevra hooves","Zhevra Courser"}},
    [1023]={{"Raene's Cleansing",331,"ffffffffffffffff",381301,1,5463,"Alliance",0,false,"glowing gem","Saltspittle Warrior, Saltspittle Muckdweller, Saltspittle Oracle"}},
    [1108]={{"Indurium",400,"ffffffffffffffff",380881,10,5797,"",0,false,"indurium flake","Stonevault Seer, Stonevault Basher"}},
    [1804]={{"Tome of the Cabal",0,"ffffffffffffffff",381673,3,6930,"Alliance",9,false,"rod of channeling","Dragonmaw Shadowwarder"}},
    [1805]={{"Tome of the Cabal",0,"ffffffffffffffff",381470,3,6930,"Horde",9,false,"rod of channeling","Dragonmaw Shadowwarder"}},
    [2258]={{"Badlands Reagent Run",3,"aa2aaaaa4e0ab3b2",381831,10,7846,"Horde",0,false,"crag coyote fang","Feral Crag Coyote"}},
    [4300]={{"Bone-Bladed Weapons",1637,"ffffffffffffffff",383392,8,11477,"Horde",0,false,"white ravasaur claw","Ravasaur Matriarch"}},
    [4809]={{"Chillwind Horns",618,"ffffffffffffffff",382761,8,12444,"",0,false,"uncracked chillwind horn","Fledgling Chillwind"}},
    [6161]={{"Claim Rackmore's Treasure!",405,"ffffffffffffffff",383685,1,15881,"",0,false,"rackmore's golden key","Accursed Slitherblade"}},
    [6441]={{"Satyr Horns",331,"ffffffffffffffff",382543,16,5481,"Horde",0,false,"satyr horns","Bleakheart Trickster"}},
    [9052]={{"Bloodpetal Poison",0,"ffffffffffffffff",384448,8,22435,"",0,false,"gorishi sting","Gorishi Stinger"}},
    [79362]={{"Grant's Shield",10,"55155555b1354c4d",446121,1,281146,"Alliance",0,false,"grant's mace","Skeletal Horror, Skeletal Healer"}},
    [79939]={{"The Broken Hammer",0,"55155555b1354c4d",447347,1,216956,"Alliance",2,false,"torn letter","Burning Blade Summoner"}},
    [81917]={{"Chains That Bind",4,"ffffffffffffffff",448993,5,220214,"",0,false,"infernal chain link","Shadowsworn Dreadweaver"}},
    [89001]={{"Home on the Range",16,"55155555b1354c4d",459465,5,238463,"Alliance",0,false,"mosshoof hide","Mosshoof Stag"}},
    [91488]={{"Home on the Range",16,"aa2aaaaa4e0ab3b2",462899,5,238463,"Horde",0,false,"mosshoof hide","Mosshoof Stag"}},
    [91794]={{"Flags of Our Forebears",616,"aa2aaaaa4e0ab3b2",473679,3,274949,"Horde",0,false,"scrap of horde heraldry","Doomguard, Jezerelle the Swaying"}},
    [92421]={{"Light's Justice",16611,"aa2aaaaa4e0ab3b2",473553,25,268580,"Horde",0,false,"intact limbs","Mangled Cadaver"}},
    [92533]={{"Twisted Tools",616,"ffffffffffffffff",473075,1,273828,"",0,false,"recoiling gnarlybark staff","Blackthorne Priest"}},
    [93833]={{"Wicked Wisdom",616,"ffffffffffffffff",467556,5,262816,"",0,false,"intact owl body","Hyjal Owl, Tainted Hyjal Owl"}},
    [94373]={{"Call of Earth",0,"ffffffffffffffff",468459,2,264356,"Alliance",7,false,"iceclaw bear pendant","Frostmane Novice"}},
    [97197]={{"Fragment of the Firelands",1584,"aa2aaaaa4e0ab3b2",475467,1,277129,"Horde",0,false,"fragment of the firelands","Magmus"}},
    [98815]={{"Highland Hides",16732,"ffffffffffffffff",478750,4,284845,"",0,false,"thicket raptor hide","Thicket Hunter"}},
    [99130]={{"An Enticing Offer",12,"55155555b1354c4d",479454,6,286215,"Alliance",0,false,"vial of animal blood","Young Forest Bear"}},
}
-- Recorded recipient of the item with which this exact quest started.
-- Current b71346 NPC quest-pane takes and native item/quest data. No pins or actor targeting.
local directedCourierProfiles={
    [8]={"A Rogue's Deal",154,"ffffffffffffffff",380063,1,7628,"Horde",0,false,"nondescript letter","Innkeeper Renee","Brill",""},
    [68]={"The Legend of Stalvan",10,"ffffffffffffffff",379959,1,889,"Alliance",0,false,"a dusty unsent letter","Clerk Daltry","Duskwood",""},
    [145]={"Messenger to Darkshire",44,"ffffffffffffffff",380076,1,1409,"Alliance",0,false,"solomon's plea to darkshire","Lord Ello Ebonlocke","Darkshire",""},
    [146]={"Messenger to Darkshire",44,"ffffffffffffffff",380118,1,1410,"Alliance",0,false,"ebonlocke's response to solomon","Magistrate Solomon","Lakeshire",""},
    [149]={"Ghost Hair Thread",10,"ffffffffffffffff",380099,1,1453,"Alliance",0,false,"spectral comb","Blind Mary","the farmhouse south of Darkshire","Ask Blind Mary to comb her hair."},
    [157]={"Deliver the Thread",10,"ffffffffffffffff",380113,1,1596,"Alliance",0,false,"ghost hair thread","Abercrombie","the shack north of Raven Hill Cemetery",""},
    [160]={"Note to the Mayor",10,"ffffffffffffffff",379989,1,1637,"Alliance",0,false,"letter to ello","Lord Ello Ebonlocke","Darkshire",""},
    [161]={"A Dark Threat Looms",38,"ffffffffffffffff",380119,1,2563,"Alliance",0,false,"strange smelling powder","Ashlan Stonesmirk","Dun Modr",""},
    [164]={"Deliveries to Sven",10,"ffffffffffffffff",380089,1,1922,"Alliance",0,false,"supplies for sven","Sven Yorgen","the camp on Duskwood’s northwest edge",""},
    [223]={"Worgen in the Woods",10,"ffffffffffffffff",381098,1,2113,"Alliance",0,false,"calor's note","Jonathan Carevin","Duskwood",""},
    [230]={"Sven's Camp",10,"ffffffffffffffff",380004,1,2161,"Alliance",0,false,"book from sven's farm","Sven Yorgen","Duskwood",""},
    [240]={"Return to Jitters",10,"ffffffffffffffff",380304,1,2250,"Alliance",0,false,"dusky crab cakes","Jitters","Duskwood",""},
    [251]={"Translate Abercrombie's Note",10,"ffffffffffffffff",380047,1,1637,"Alliance",0,false,"letter to ello","Sirra Von'Indi","Duskwood",""},
    [252]={"Translation to Ello",10,"ffffffffffffffff",380021,1,1656,"Alliance",0,false,"translated letter","Lord Ello Ebonlocke","Duskwood",""},
    [268]={"Return to Sven",10,"ffffffffffffffff",380384,1,2560,"Alliance",0,false,"jitters' completed journal","Sven Yorgen","Duskwood",""},
    [269]={"Seeking Wisdom",10,"ffffffffffffffff",380319,1,2560,"Alliance",0,false,"jitters' completed journal","Bishop Farthing","the Cathedral of Light, Stormwind",""},
    [286]={"Return the Statuette",11,"ffffffffffffffff",380176,1,2625,"Alliance",0,false,"menethil statuette","Karl Boran","Menethil Harbor",""},
    [325]={"Armed and Ready",10,"ffffffffffffffff",380177,1,7297,"Alliance",0,false,"morbent's bane","Sven Yorgen","Duskwood",""},
    [337]={"An Old History Book",10,"55155555b1354c4d",380299,1,2794,"Alliance",0,false,"an old history book","Milton Sheaf","Stormwind Library",""},
    [383]={"Vital Intelligence",154,"ffffffffffffffff",380246,1,2885,"Horde",0,false,"scarlet crusade documents","Executor Zygand","Brill",""},
    [392]={"The Curious Visitor",1519,"ffffffffffffffff",381082,1,8687,"Alliance",0,false,"sealed description of thredd's visitor","Baros Alexston","Stormwind City",""},
    [407]={"Fields of Grief",85,"ffffffffffffffff",380343,1,3035,"Horde",0,false,"laced pumpkin","Captured Scarlet Zealot","Gallow’s End Tavern cellar",""},
    [674]={"Raising Spirits",45,"aa2aaaaa4e0ab3b2",380484,1,4526,"Horde",0,false,"raptor talon amulet","Gor'mul","Arathi Highlands",""},
    [1242]={"The Missing Diplomat",1519,"ffffffffffffffff",381194,1,5946,"Alliance",0,false,"sealed note to elling","Elling Trias","Trias’ Cheese, Stormwind Trade District",""},
    [1245]={"The Missing Diplomat",1519,"ffffffffffffffff",381771,1,5947,"Alliance",0,false,"defias docket","Elling Trias","Stormwind City",""},
    [95803]={"A Token of Good Faith",0,"0000000000000010",471397,1,270436,"Horde",0,false,"rudolph gelhardt's head","Lady Sylvanas Windrunner","Undercity",""},
    [97234]={"Reading Room",1519,"ffffffffffffffff",475478,1,277158,"Alliance",0,false,"wrapped reading material","Donyal Tovald","Stormwind Library",""},
    [98189]={"Return the Statuette",11,"55155555b1354c4d",476964,1,279589,"Alliance",0,false,"menethil statuette","Captain Stoutfist","Menethil Keep",""},
    [98223]={"Old Habits",11,"55155555b1354c4d",477066,1,280042,"Alliance",0,false,"tattered spellbook","Captain Stoutfist","Menethil Harbor",""},
    [98240]={"Crimson Crate Delivery",11,"55155555b1354c4d",477099,1,280099,"Alliance",0,false,"crimson crate","Howin Kindfeather","east of Menethil Harbor, past Whelgar’s Excavation Site",""},
    [98545]={"Leonid's Letter",85,"aa2aaaaa4e0ab3b2",478102,1,282065,"Horde",0,false,"sealed letter","Glix Xizzix","the Undercity Trade Quarter",""},
    -- Efficient Games b71139/b71309/b71346 takes and quest templates (CC BY 4.0).
    -- Exact b71346 authored hand-offs match the older NPC/faction/chart and
    -- unchanged native item objective. Text only; never replace the first source.
    [32]={"Rise of the Silithid",440,"aa2aaaaa4e0ab3b2",379958,1,8594,"Horde",0,false,"insect analysis report","Zilzibin Drumlore","Orgrimmar",""},
    [54]={"Report to Goldshire",9,"ffffffffffffffff",379970,1,745,"Alliance",0,false,"marshal mcbride's documents","Marshal Dughan","Goldshire",""},
    [81]={"Ripple Delivery",1637,"ffffffffffffffff",380039,1,8685,"Horde",0,false,"dran's ripple delivery","Dran Droffers","Orgrimmar",""},
    [107]={"Note to William",12,"ffffffffffffffff",379947,1,1252,"Alliance",0,false,"gramma stonefield's note","William Pestle","the Lion's Pride Inn in Goldshire",""},
    [159]={"Juice Delivery",10,"ffffffffffffffff",380043,1,1451,"Alliance",0,false,"bottle of zombie juice","Abercrombie","his shack in Duskwood",""},
    [306]={"In Search of the Excavation Team",11,"ffffffffffffffff",380381,1,2639,"Alliance",0,false,"merrin's letter","Tarrel Rockweaver","the Wetlands",""},
    [430]={"Return to Quinn",130,"ffffffffffffffff",381107,1,3165,"Horde",0,false,"minor quinn's potion","Quinn Yorick","the Ivar Patch north of the Sepulcher",""},
    [440]={"The Engraved Ring",130,"ffffffffffffffff",380360,1,3234,"Horde",0,false,"deliah's ring","Magistrate Sevren","Brill",""},
    [444]={"Rot Hide Origins",130,"ffffffffffffffff",381329,1,3237,"Horde",0,false,"sample ichor","Bethor Iceshard","the Undercity",""},
    [445]={"Delivery to Silverpine Forest",85,"ffffffffffffffff",380327,1,3238,"Horde",0,false,"johaan's findings","Apothecary Renferrel","Silverpine Forest",""},
    [449]={"The Deathstalkers' Report",130,"ffffffffffffffff",380501,1,3252,"Horde",0,false,"deathstalker report","High Executor Hadrec","the Sepulcher",""},
    [478]={"Maps and Runes",130,"ffffffffffffffff",380358,1,3353,"Horde",0,false,"rune-inscribed pendant","Shadow Priest Allister","the Sepulcher",""},
    [481]={"Dalar's Analysis",130,"ffffffffffffffff",380178,1,3353,"Horde",0,false,"rune-inscribed pendant","Dalar Dawnweaver","the Sepulcher",""},
    [492]={"A New Plague",85,"ffffffffffffffff",380569,1,3460,"Horde",0,false,"johaan's special drink","Captured Mountaineer","the Gallow's End Tavern cellar",""},
    [763]={"Rites of the Earthmother",220,"ffffffffffffffff",380941,1,4783,"Horde",0,false,"totem of hawkwind","Baine Bloodhoof","Bloodhoof Village",""},
    [829]={"Neeru Fireblade",14,"ffffffffffffffff",380419,1,6658,"Horde",0,false,"example collar","Neeru Fireblade","Orgrimmar",""},
    [830]={"The Admiral's Orders",14,"aa2aaaaa4e0ab3b2",380846,1,4883,"Horde",0,false,"admiral proudmoore's orders","Gar'Thok","Razor Hill",""},
    [831]={"The Admiral's Orders",14,"ffffffffffffffff",380905,1,4883,"Horde",0,false,"admiral proudmoore's orders","Nazgrel","Thrall's chamber in Orgrimmar",""},
    [832]={"Burning Shadows",14,"aa2aaaaa4e0ab3b2",380844,1,4903,"Horde",0,false,"eye of burning shadow","Neeru Fireblade","Orgrimmar",""},
    [864]={"Return to Apothecary Zinge",1497,"ffffffffffffffff",380655,1,8527,"Horde",0,false,"sealed field testing kit","Apothecary Zinge","Undercity",""},
    [885]={"Washte Pawne",17,"aa2aaaaa4e0ab3b2",380752,1,5103,"Horde",0,false,"washte pawne's feather","Jorn Skyseer","Camp Taurajo",""},
    [906]={"Betrayal from Within",17,"ffffffffffffffff",381103,1,5072,"Horde",0,false,"lok's skull","Thork","the Crossroads",""},
    [952]={"Grove of the Ancients",148,"ffffffffffffffff",380722,1,5390,"Alliance",0,false,"fandral's message","Onu","the Grove of the Ancients south of Auberdine",""},
    [1052]={"Down the Scarlet Path",405,"ffffffffffffffff",381071,1,5539,"Alliance",0,false,"letter of commendation","Raleigh the Devout","Southshore",""},
    [1238]={"The Lost Report",15,"aa2aaaaa4e0ab3b2",381294,1,5917,"Horde",0,false,"spy's report","Nazeer Bloodpike","Brackenwall Village",""},
    [1243]={"The Missing Diplomat",1519,"ffffffffffffffff",381174,1,5960,"Alliance",0,false,"sealed note to watcher backus","Watcher Backus","Duskwood",""},
    [1251]={"The Black Shield",15,"aa2aaaaa4e0ab3b2",381172,1,5919,"Horde",0,false,"blackened iron shield","Krog","Brackenwall Village",""},
    [1269]={"Lieutenant Paval Reethe",15,"aa2aaaaa4e0ab3b2",381173,1,5950,"Horde",0,false,"reethe's badge","Krog","Brackenwall Village",""},
    [1321]={"The Black Shield",15,"ffffffffffffffff",381818,1,5919,"Horde",0,false,"blackened iron shield","Do'gol","Brackenwall Village",""},
    [1359]={"Zinge's Delivery",1497,"ffffffffffffffff",381557,1,10283,"Horde",0,false,"wolf heart samples","Apothecary Zinge","Undercity",""},
    [1656]={"A Task Unfinished",220,"ffffffffffffffff",380743,1,7626,"Horde",0,false,"bundle of furs","Innkeeper Kauth","Bloodhoof Village",""},
    [2938]={"Venom to the Undercity",47,"ffffffffffffffff",382288,1,9436,"Horde",0,false,"faranell's parcel","Master Apothecary Faranell","Undercity",""},
    [2967]={"Return to Thunder Bluff",1638,"ffffffffffffffff",382088,1,6064,"Horde",0,false,"miniature platinum discs","Nara Wildmane","Thunder Bluff",""},
    [3782]={"Morrowgrain Research",1638,"ffffffffffffffff",379942,1,11103,"Horde",0,false,"seed voucher","Bashana Runetotem","Thunder Bluff",""},
    [4509]={"Calm Before the Storm",440,"ffffffffffffffff",383174,1,11844,"Horde",0,false,"pestlezugg's un'goro report","Zilzibin Drumlore","Orgrimmar",""},
    [4511]={"Calm Before the Storm",1637,"ffffffffffffffff",383127,1,11843,"Horde",0,false,"bank voucher","Karus","the bank in Orgrimmar",""},
    [4542]={"Message to Freewind Post",400,"ffffffffffffffff",383690,1,11886,"Horde",0,false,"urgent message","Cliffwatcher Longhorn","Freewind Post",""},
    [4983]={"Bijou's Reconnaissance Report",1583,"ffffffffffffffff",382420,1,12652,"Horde",0,false,"bijou's reconnaissance report","Lexlort","Kargath",""},
    [5232]={"Return to the Bulwark",28,"ffffffffffffffff",382535,1,13191,"Horde",0,false,"filled dalson's tears bottle","Shadow Priestess Vandis","the Bulwark",""},
    [5234]={"Return to the Bulwark",28,"ffffffffffffffff",382649,1,13192,"Horde",0,false,"filled writhing haunt bottle","Shadow Priestess Vandis","the Bulwark",""},
    [5724]={"Returning the Lost Satchel",2437,"ffffffffffffffff",383865,1,14381,"Horde",0,false,"grimtotem satchel","Rahauro","Thunder Bluff",""},
    [6321]={"Supplying the Sepulcher",130,"0000000000000010",383525,1,16209,"Horde",0,false,"podrig's order","Karos Razok","Silverpine Forest",""},
    [6322]={"Michael Garrett",130,"ffffffffffffffff",383527,1,16210,"Horde",0,false,"gordon's crate","Michael Garrett","Undercity",""},
    [6365]={"Meats to Orgrimmar",17,"0000000000000082",382487,1,16306,"Horde",0,false,"zargh's meats","Devrak","the Crossroads",""},
    [8978]={"Return to Mokvar",1637,"aa2aaaaa4e0ab3b2",384268,1,22115,"Horde",0,false,"extra-dimensional ghost revealer","Mokvar","Orgrimmar",""},
    [94893]={"Delivering Closure",16591,"55155555b1354c4d",469310,1,266428,"Alliance",0,false,"marshal ryan's crest","Abigail Lawson","Cathedral Square in Stormwind",""},
    [95330]={"Love Thy Neighbor",16591,"55155555b1354c4d",470277,1,268816,"Alliance",0,false,"surplus crops","Halligan Turner","Turner's Logging Camp",""},
    [95809]={"Heartwoven",16732,"55155555b1354c4d",471428,1,270901,"Alliance",0,false,"reed-woven heart","Caitlin Grassman","Menethil Harbor",""},
    [95983]={"A Feast for Buzzards",16591,"55155555b1354c4d",471751,1,271777,"Alliance",0,false,"gnawed skull","Watcher Cornelius","Terral's Watch",""},
    [96876]={"Ukor's Lost Pack",14,"aa2aaaaa4e0ab3b2",474462,1,275722,"Horde",0,false,"ukor's lost pack","Ukor","southern Durotar",""},
    [97249]={"Favorite Food",1637,"aa2aaaaa4e0ab3b2",475556,1,277284,"Horde",0,false,"migi's lunch","Migi","behind Grommash Hold",""},
    [97275]={"Whuut's the Rush",1637,"aa2aaaaa4e0ab3b2",475697,1,277566,"Horde",0,false,"yelmak's potion","Whuut","Orgrimmar",""},
    [97914]={"Expanding Horizons",1519,"55155555b1354c4d",476543,1,279045,"Alliance",0,false,"thundris' letter","Baros Alexston","Stormwind",""},
    [98459]={"A Lack of Virtue",11,"55155555b1354c4d",477788,1,281240,"Alliance",0,false,"tom's gift","Bart Tidewater","Menethil Harbor",""},
}

-- Native object templates declare these exact quest item keys. A listed
-- object is not a measured pickup rate, active spawn, or map waypoint.
-- Efficient Games b71346 quest/object templates, CC BY 4.0. See README.
local nativeObjectListings={
    [53]={{"Sweet Amber",40,"ffffffffffffffff",380080,1,743,"",0,false,"bundle of charred oak","The Charred Oak.",{50982}}},
    [315]={{"The Perfect Stout",1,"ffffffffffffffff",381240,6,2676,"Alliance",0,false,"shimmerweed","Shimmerweed Basket in the Frostmane hills.",{276}}},
    [666]={{"Sunken Treasure",45,"ffffffffffffffff",380638,10,4492,"",0,false,"elven gem","Calcified Elven Gem on the sea floor off Faldir's Cove. The Goggles of Gem Hunting help locate the gems.",{2712}}},
    [696]={{"Attack on the Tower",45,"ffffffffffffffff",380991,1,4530,"",0,false,"trelane's phylactery","Trelane's Footlocker inside the tower.",{2717}},{"Attack on the Tower",45,"ffffffffffffffff",380992,1,4531,"",0,false,"trelane's orb","Trelane's Chest inside the tower.",{2716}},{"Attack on the Tower",45,"ffffffffffffffff",380993,1,4532,"",0,false,"trelane's ember agate","Trelane's Lockbox inside the tower.",{2718}}},
    [718]={{"Mirages",3,"ffffffffffffffff",380494,1,4629,"",0,false,"supply crate","Excavation Supply Crate among the supplies taken by the Camp Kosh ogres.",{2867}}},
    [866]={{"Root Samples",0,"ffffffffffffffff",380637,8,5056,"",0,false,"root sample","Gather herbs in the Barrens. Listed herbs include Peacebloom, Silverleaf, Earthroot, Mageroyal, Briarthorn and Bruiseweed.",{3724,3725,3726,3727,3729,3730,657458,657459}}},
    [1010]={{"Bathran's Hair",331,"ffffffffffffffff",381031,5,5437,"",0,false,"bathran's hair","Plant Bundle in Bathran's Haunt.",{17282}}},
    [1027]={{"Raene's Cleansing",331,"ffffffffffffffff",380904,1,5519,"",0,false,"iron pommel","Rusty Chest. Search around the druid shelter east of the road toward the Barrens.",{19021}}},
    [1473]={{"Creature of the Void",0,"ffffffffffffffff",381612,1,6285,"Horde",9,false,"egalin's grimoire","Perrine's Chest at the Scarlet Crusade tower west of the quest giver.",{37098}}},
    [1708]={{"Iron Coral",0,"ffffffffffffffff",381617,20,6848,"",1,false,"searing coral","Iron Coral along the coast south of Menethil Harbor.",{89634}}},
    [1802]={{"Tome of the Cabal",0,"ffffffffffffffff",381695,1,6997,"",9,false,"tattered manuscript","Damaged Chest for the Tattered Manuscript, separate from the Moldy Tome.",{92423}}},
    [1899]={{"The Deathstalkers",0,"0000000000000010",381919,1,7294,"Horde",4,false,"andron's ledger","Andron's Bookshelf behind Andron Gant.",{103600}}},
    [3372]={{"Release Them",51,"55155555b1354c4d",382354,1,10442,"Alliance",0,false,"mysterious artifact","Twilight Artifact above the cave in northwestern Searing Gorge.",{148506}}},
    [3601]={{"Kim'jael Indeed!",16,"ffffffffffffffff",382704,1,10715,"",0,false,"kim'jael's scope","Kim'jael's Equipment at the Thalassian Base Camp.",{153123}}},
    [4450]={{"Ledger from Tanaris",51,"ffffffffffffffff",382102,1,11724,"",0,false,"overdue package","Damaged Crate for the Overdue Package.",{174728}}},
    [4681]={{"Washed Ashore",148,"ffffffffffffffff",382968,1,12289,"Alliance",0,false,"sea turtle remains","Skeletal Sea Turtle by the wreck west of Auberdine.",{176189}}},
    [4764]={{"Doomrigger's Clasp",1583,"ffffffffffffffff",380376,1,12352,"Alliance",0,false,"doomrigger's clasp","Doomrigger's Coffer in the old Hall of Fortune in Blackrock Spire.",{175382}}},
    [4903]={{"Warlord's Command",1583,"ffffffffffffffff",383259,1,12562,"Horde",0,false,"important blackrock documents","Inconspicuous Documents in Blackrock Spire, separate from the three boss objectives.",{175785}}},
    [4972]={{"Counting Out Time",28,"ffffffffffffffff",382585,5,12638,"",0,false,"andorhal watch","Small Lockbox in the rubble of Andorhal.",{175802}}},
    [5154]={{"The Annals of Darrowshire",28,"ffffffffffffffff",381750,1,12900,"",0,false,"annals of darrowshire","Musty Tome in the Andorhal city hall.",{176150}}},
    [5181]={{"Villains of Darrowshire",139,"ffffffffffffffff",382822,1,12956,"",0,false,"skull of horgus","Horgus' Skull at the lake northwest of Corin's Crossing.",{176208}}},
    [5541]={{"Ammo for Rumbleshot",1,"ffffffffffffffff",382659,1,13850,"Alliance",0,false,"rumbleshot's ammo","Ammo Crate near the Grizzled Den.",{176785}}},
    [6185]={{"The Eastern Plagues",139,"ffffffffffffffff",383588,1,16003,"Alliance",0,false,"si:7 insignia (rutger)","Search Mangled Human Remains in the Eastern Plaguelands for the agents' three insignias.",{177806}},{"The Eastern Plagues",139,"ffffffffffffffff",383589,1,16001,"Alliance",0,false,"si:7 insignia (fredo)","Search Mangled Human Remains in the Eastern Plaguelands for the agents' three insignias.",{177804}},{"The Eastern Plagues",139,"ffffffffffffffff",383590,1,16002,"Alliance",0,false,"si:7 insignia (turyen)","Search Mangled Human Remains in the Eastern Plaguelands for the agents' three insignias.",{177805}}},
    [86926]={{"Felfire Burn, Cauldron Bubble",16,"ffffffffffffffff",457572,5,235470,"",0,false,"satyrweed","Satyrweed Bramble in the Legashi Encampment.",{507746}}},
    [88917]={{"Slithering Looters",16,"55155555b1354c4d",459261,1,238347,"Alliance",0,false,"staff of archmage selwyn","Sesspira's Hoard in the Ruins of Eldarath.",{524759}}},
    [92847]={{"Corrupting Tears",16651,"ffffffffffffffff",478972,3,254841,"",0,false,"petrified bark","Petrified Tree in the Valley of Bones.",{582187}}},
    [95027]={{"Feathers in Flight",616,"55155555b1354c4d",469624,9,253341,"Alliance",0,false,"hyjal owl feather","Hyjal Owl Nest in the valley to the south. Owls are a separate source.",{577746}}},
    [96785]={{"Ain't No Telling",0,"ffffffffffffffff",474196,1,275709,"",4,false,"stolen funds","Anastasia's Stash in Stromgarde Keep.",{656405}}},
    [96786]={{"The Syndicate Sting",0,"ffffffffffffffff",474198,1,275882,"",4,false,"intercepted shipment","Secret Shipment near the southern end of Thoradin's Wall.",{656398}}},
    [97617]={{"Safety Checks",3,"55155555b1354c4d",476220,1,278403,"Alliance",0,false,"explorers' league mining helmet","Explorers' League Supplies at the dig sites for the helmet.",{667674}}},
    [99159]={{"Finding Warmth",1,"55155555b1354c4d",479520,14,286339,"Alliance",0,false,"mostly dry firewood","Fallen Log for the firewood.",{694934}}},
}

local typeAliases={"objectiveType","typeID","typeId"}
local questAliases={"questID","questId"}
local statuses={"ReadyForTurnIn","IsFailed","IsQuestDisabledForSession","IsComplete","IsQuestFlaggedCompleted"}
local function matches(o,qid,p,item,caption)
    if not public(o,"table") or not public(o.type,"string") or o.type~="item"
        or not public(o.text,"string") or #o.text>190 or not public(o.finished,"boolean")
        or not public(o.numFulfilled,"number") or o.numFulfilled%1~=0 or o.numFulfilled<0
        or not pos(o.numRequired) or o.numRequired~=p[5]
        or not nativeActionIdentity(o,fieldRecordFields,p[4])
        or not nativeActionIdentity(o,fieldItemSubject,item)
        or not nativeActionIdentity(o,fieldGenericSubject,item)
        or not nativeActionIdentity(o,questAliases,qid)
        or not nativeActionIdentity(o,typeAliases,1) then return end
    for _,family in ipairs(fieldTypedSubjects) do
        if family~=fieldItemSubject then
            for _,key in ipairs(family) do if not public(o[key],"nil") then return end end
        end
    end
    for link in o.text:gmatch("|Hitem:(%d+)") do if tonumber(link)~=item then return end end
    local raw=o.text:gsub("|Hitem:%d+[^|]*|h%[([^]|]+)%]|h","%1")
    if cleanObjective(raw)~=caption then return end
    local have,need=raw:match("(%d+)%s*/%s*(%d+)")
    if have and (tonumber(have)~=o.numFulfilled or tonumber(need)~=o.numRequired) then return end
    return true
end

local function exactNativeLootItem(qid,item,o,list,p,caption,handOff)
    if not p or not (public(item,"nil") or pos(item) and item==p[6]) or not english()
        or not public(list,"table") or #list<1 or #list>24 then return end
    -- The native item counter can omit its item ID. Keep this lookup local
    -- to a provable caption/amount on a signed quest; never widen targeting.
    item=p[6]
    if not matches(o,qid,p,item,caption) then return end
    if handOff then
        -- A carried delivery can already have a full counter while the
        -- client has yet to mark the whole quest ready. Never override it.
        if o.numFulfilled>p[5] or o.finished~=(o.numFulfilled==p[5]) then return end
    elseif o.finished or o.numFulfilled>=p[5] then return end
    local build,version=cohortClientBuild()
    if not public(version,"string") or version~="1.60.1" or build~=71346 then return end
    local Q=C_QuestLog
    if not Q or value(Q.IsOnQuest,qid)~=true or value(Q.GetTitleForQuestID,qid)~=p[1] then return end
    for i,key in ipairs(statuses) do
        local read=Q[key]
        if type(read)=="function" then
            local ok,state=pcall(read,qid)
            if not ok or not (i>1 and public(state,"nil") or public(state,"boolean") and not state
                or public(state,"number") and state==0) then return end
        elseif i==1 or read~=nil then return end
    end
    local index=value(Q.GetLogIndexForQuestID,qid)
    local info=pos(index) and value(Q.GetInfo,index)
    if not public(info,"table") or not pos(info.questID) or info.questID~=qid
        or not public(info.title,"string") or info.title~=p[1] then return end
    if not (public(info.isComplete,"nil") or public(info.isComplete,"boolean") and not info.isComplete
        or public(info.isComplete,"number") and info.isComplete==0)
        or not (public(info.isHidden,"nil") or public(info.isHidden,"boolean") and not info.isHidden) then return end
    local side=value(UnitFactionGroup,"player")
    if side~="Alliance" and side~="Horde" or p[7]~="" and side~=p[7] then return end
    if p[3]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or value(AT.QuestCatalogRaceAllows,p[3],race,side=="Alliance" and 1 or 2)~=true then return end
    end
    if p[8]>0 then
        if type(UnitClass)~="function" then return end
        local ok,_,_,class=pcall(UnitClass,"player")
        if not ok or not pos(class) or class~=p[8] then return end
    end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if def then
        if def[3]~=p[2] or def[5]~=p[3] or def[9]~=p[1] then return end
        local found
        for _,rec in ipairs(def[10] or {}) do
            if rec[1]==2 and rec[2]==item and rec[3]==p[5] then
                if found then return end
                found=true
            end
        end
        if not found then return end
    elseif not p[9] then return end  -- Only exact b71346 cold-catalogue entries.
    local count,seen=0,false
    for _,entry in ipairs(list) do
        if not public(entry,"table") then return end
        if entry==o then seen=true end
        if not public(entry.type,"string") or not public(entry.text,"string") then return end
        if entry~=o then
            for _,key in ipairs(fieldRecordFields) do
                local record=entry[key]
                if not public(record,"nil") and (not pos(record) or record==p[4]) then return end
            end
        end
        if entry.type=="item" and cleanObjective(entry.text:gsub("|Hitem:%d+[^|]*|h%[([^]|]+)%]|h","%1"))==caption then
            count=count+1
        end
    end
    if seen and count==1 then return true end
end

-- Native Forever build 71346 profession quest roles (Efficient Games,
-- CC BY 4.0; pinned quest blob 6870e125d9e7f0b19f3a300e18d5bc9f1edea639).
-- Exact authored steps, not a proposed skill level, route or training purchase.
do
local readyPaths={
    [3629]={"Goblin Engineering",0,"ffffffffffffffff","",1,"Goblin Engineering","Nixx Sprocketspring","Gadgetzan",0,{{382567,10789,1,"manual of engineering disciplines",0}}},
    [3630]={"Gnome Engineering",0,"ffffffffffffffff","Alliance",1,"Gnomish Engineering","Tinkmaster Overspark","Ironforge",0,{{382824,10789,1,"manual of engineering disciplines",0}}},
    [3634]={"Gnome Engineering",0,"55155555b1354c4d","Alliance",1,"Gnomish Engineering","Tinkmaster Overspark","Ironforge",0,{{382590,10789,1,"manual of engineering disciplines",0}}},
    [3635]={"Gnome Engineering",0,"ffffffffffffffff","",1,"Gnomish Engineering","Oglethorpe Obnoticus","Booty Bay",0,{{382670,10789,1,"manual of engineering disciplines",0}}},
    [3637]={"Gnome Engineering",0,"aa2aaaaa4e0ab3b2","Horde",1,"Gnomish Engineering","Oglethorpe Obnoticus","Booty Bay",0,{{382481,10789,1,"manual of engineering disciplines",0}}},
    [3638]={"The Pledge of Secrecy",0,"ffffffffffffffff","",2,"Goblin Engineering","Nixx Sprocketspring","Gadgetzan",10792,{{382665,11270,1,"nixx's signed pledge",0}}},
    [3639]={"Show Your Work",0,"ffffffffffffffff","",3,"Goblin Engineering","Nixx Sprocketspring","Gadgetzan",0,{{382434,4394,20,"big iron bomb",0},{382435,10507,20,"solid dynamite",1},{382436,4384,5,"explosive sheep",2}}},
    [3640]={"The Pledge of Secrecy",0,"ffffffffffffffff","Alliance",2,"Gnomish Engineering","Tinkmaster Overspark","Ironforge",10793,{{382679,11283,1,"overspark's signed pledge",0}}},
    [3642]={"The Pledge of Secrecy",0,"ffffffffffffffff","",2,"Gnomish Engineering","Oglethorpe Obnoticus","Booty Bay",10794,{{382555,11282,1,"oglethorpe's signed pledge",0}}},
    [3643]={"Show Your Work",0,"ffffffffffffffff","",3,"Gnomish Engineering","Oglethorpe Obnoticus","Booty Bay",0,{{382680,10559,6,"mithril tube",0},{382681,4407,1,"accurate scope",1},{382682,4392,2,"advanced target dummy",2}}},
    [4181]={"Goblin Engineering",0,"ffffffffffffffff","",1,"Goblin Engineering","Nixx Sprocketspring","Gadgetzan",0,{{383240,10789,1,"manual of engineering disciplines",0}}},
    [5141]={"Dragonscale Leatherworking",0,"ffffffffffffffff","Alliance",4,"Dragonscale Leatherworking","Peter Galen","Azshara",0,{{382222,8203,2,"tough scorpid breastplate",0},{382223,8204,2,"tough scorpid gloves",1},{382224,8165,10,"worn dragonscale",2}}},
    [5143]={"Tribal Leatherworking",0,"ffffffffffffffff","Alliance",4,"Tribal Leatherworking","Caryssia Moonhunter","Feralas",0,{{381666,8211,1,"wild leather vest",0},{381667,8214,1,"wild leather helmet",1}}},
    [5144]={"Elemental Leatherworking",0,"ffffffffffffffff","Alliance",4,"Elemental Leatherworking","Sarah Tanner","Searing Gorge",0,{{382112,7077,2,"heart of fire",0},{382113,7079,2,"globe of water",1},{382114,7075,2,"core of earth",2},{382115,7081,2,"breath of wind",3}}},
    [5145]={"Dragonscale Leatherworking",0,"ffffffffffffffff","Horde",4,"Dragonscale Leatherworking","Thorkaf Dragoneye","Badlands",0,{{381605,8203,2,"tough scorpid breastplate",0},{381606,8204,2,"tough scorpid gloves",1},{381607,8165,10,"worn dragonscale",2}}},
    [5146]={"Elemental Leatherworking",0,"ffffffffffffffff","Horde",4,"Elemental Leatherworking","Brumn Winterhoof","Arathi Highlands",0,{{381786,7077,2,"heart of fire",0},{381787,7079,2,"globe of water",1},{381788,7075,2,"core of earth",2},{381789,7081,2,"breath of wind",3}}},
    [5148]={"Tribal Leatherworking",0,"ffffffffffffffff","Horde",4,"Tribal Leatherworking","Se'Jib","Stranglethorn Vale",0,{{381703,8211,1,"wild leather vest",0},{381704,8214,1,"wild leather helmet",1}}},
    [5283]={"The Art of the Armorsmith",0,"ffffffffffffffff","Alliance",5,"Armorsmith","Grumnus","",0,{{381947,7937,4,"ornate mithril helm",0},{381948,7936,2,"ornate mithril boots",1},{381949,7935,1,"ornate mithril breastplate",2}}},
    [5284]={"The Way of the Weaponsmith",0,"ffffffffffffffff","Alliance",5,"Weaponsmith","Ironus","",0,{{382059,3853,4,"moonsteel broadsword",0},{382060,3855,4,"massive iron axe",1},{382061,7941,2,"heavy mithril axe",2},{382062,7945,2,"big black mace",3}}},
    [5302]={"The Way of the Weaponsmith",0,"ffffffffffffffff","Horde",5,"Weaponsmith","Borgosh","",0,{{383047,3853,4,"moonsteel broadsword",0},{383048,3855,4,"massive iron axe",1},{383049,7941,2,"heavy mithril axe",2},{383050,7945,2,"big black mace",3}}},
    [82665]={"The Way of the Weaponsmith",0,"ffffffffffffffff","Horde",5,"Weaponsmith","Borgosh","",0,{{450203,217281,4,"moonsteel broadsword",4},{450204,3855,4,"massive iron axe",5},{450205,7941,2,"heavy mithril axe",6},{450206,7945,2,"big black mace",7}}},
    [85712]={"The Art of the Armorsmith",0,"ffffffffffffffff","Horde",5,"Armorsmith","Okothos","",0,{{455420,7937,4,"ornate mithril helm",3},{455421,7936,2,"ornate mithril boots",4},{455422,7935,1,"ornate mithril breastplate",5}}},
}
local exclusivity={
    ["Dragonscale Leatherworking"]="Elemental and Tribal",
    ["Elemental Leatherworking"]="Dragonscale and Tribal",
    ["Tribal Leatherworking"]="Dragonscale and Elemental",
}
function AT.GetRankQuestProfessionStep(qid,list,ready)
    local p=pos(qid) and readyPaths[qid]
    if not p or not english() then return end
    local build,version=cohortClientBuild()
    if not public(version,"string") or version~="1.60.1" or build~=71346 then return end
    local Q=C_QuestLog
    if value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.GetTitleForQuestID,qid)~=p[1]
        or value(Q and Q.ReadyForTurnIn,qid)~=(ready==true) then return end
    for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted"}) do
        if value(Q[key],qid)~=false then return end
    end
    local faction=value(UnitFactionGroup,"player")
    if not public(faction,"string") or faction~="Alliance" and faction~="Horde"
        or p[4]~="" and p[4]~=faction then return end
    if p[3]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or race>64 and race~=95 and race~=96
            or value(AT.QuestCatalogRaceAllows,p[3],race,faction=="Horde" and 2 or 1)~=true then return end
    end
    local ix=value(Q.GetLogIndexForQuestID,qid)
    local info=pos(ix) and value(Q.GetInfo,ix)
    if not public(info,"table") or not pos(info.questID) or info.questID~=qid
        or not public(info.title,"string") or info.title~=p[1] then return end
    for _,key in ipairs({"isHeader","isHidden","isTask","isBounty","isAutoComplete"}) do
        local v=info[key]
        if not (public(v,"nil") or public(v,"boolean") and not v) then return end
    end
    local function agrees(v)
        return public(v,"nil") or public(v,"boolean") and (ready==true or not v)
            or public(v,"number") and (v==0 or ready==true and v==1)
    end
    local complete=value(Q.IsComplete,qid)
    if not agrees(info.isComplete) or public(complete,"nil") or not agrees(complete) then return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local needs=def and def[10]
    local rows=p[10]
    if not def or def[9]~=p[1] or def[3]~=p[2] or def[5]~=p[3]
        or not public(needs,"table") or #needs~=#rows then return end
    if ready then list=value(Q.GetQuestObjectives,qid) end
    if not public(list,"table") or #list~=#rows then return end
    local done,seen=true,{}
    for _,r in ipairs(rows) do
        local nativeCount=0
        for _,g in ipairs(needs) do
            if g[1]==2 and g[2]==r[2] and g[3]==r[3] then nativeCount=nativeCount+1 end
        end
        if nativeCount~=1 then return end
        local hit
        for _,o in ipairs(list) do
            if not public(o,"table") then return end
            if matches(o,qid,{nil,nil,nil,r[1],r[3]},r[2],r[4]) then
                if hit or seen[o] or o.numFulfilled>r[3] or o.finished and o.numFulfilled~=r[3] then return end
                for _,key in ipairs({"storageIndex","objectiveStorageIndex"}) do
                    local slot=o[key]
                    if not public(slot,"nil") and (not public(slot,"number") or slot~=r[5]) then return end
                end
                for _,key in ipairs({"hidden","isHidden","isLocked","isAvailable"}) do
                    local flag=o[key]
                    if not public(flag,"nil") and (not public(flag,"boolean") or flag==(key~="isAvailable")) then return end
                end
                hit=o
            end
        end
        if not hit then return end
        seen[hit]=true
        done=done and hit.numFulfilled==r[3]
        if ready and not hit.finished then return end
    end
    if ready and not done then return end
    local phase,branch=p[5],p[6]
    local contact=p[7]..(p[8]~="" and " in "..p[8] or "")
    local label="Profession path: "..branch..". "
    if phase==1 then
        if ready then return label.."This hands in the introductory manual, not the final specialization samples." end
        if done then return label.."The manual is counted. Wait for the game to mark the hand-in ready for "..contact.."." end
        return label.."This introductory manual goes to "..contact..". It is not the membership card."
    elseif phase==2 then
        if ready then return label.."The signed pledge is ready for hand-in. It is not the work-sample step." end
        if done then return label.."The signed pledge is counted. Wait for the game to mark the hand-in ready for "..contact.."." end
        local count=value(C_Item and C_Item.GetItemCount,p[9],false,false,false,false)
        if pos(count) then return label.."Right-click the matching unsigned Pledge of Secrecy in your bags to sign it, then speak with "..contact.."." end
        return label.."This step requires signing the original Pledge of Secrecy, then speaking with "..contact.."."
    elseif phase==3 then
        if ready then return label.."Turn in the work samples for the membership card, not another pledge." end
        if done then return label.."The work samples are counted. Wait for the game to mark the hand-in ready for "..contact.."." end
        return label.."Bring the listed work samples to "..contact.." for the membership-card step."
    elseif phase==4 then
        local warning="The quest says choosing this school excludes "..exclusivity[branch].." Leatherworking."
        if ready then return label..warning end
        local next=done and "The requested items are counted; wait for the game to mark the hand-in ready. "
            or "Bring the listed items to "..contact..". "
        return label..(done and contact..": " or "")..next..warning
    elseif phase==5 then
        local variant
        if rows[1][2]==217281 or rows[1][2]==3853 then
            local expected=rows[1][2]
            variant=(" This quest lists Moonsteel Broadsword item #%d, not the same-named #%d."):format(
                expected,expected==217281 and 3853 or 217281)
        end
        if ready then return label.."The listed samples are ready for the specialization hand-in."..(variant or "") end
        if done then return label.."The samples for "..contact.." are counted. Wait for the game to mark the hand-in ready."..(variant or "") end
        return label.."Bring the listed smithing samples to "..contact.."."..(variant or "")
    end
end
end

-- Passive dungeon checklist for the exact live held objective set. Sources:
-- Efficient Games native 1.60.1.71346 quest/object/creature records (CC BY 4.0)
-- and the signed Scarlet wings already used in the Level Guide. No navigation,
-- target, item action or drop odds are produced here.
do
local dungeonChecklist={
    [1048]={"Into The Scarlet Monastery",796,"Horde","SCARLET",{
        {380978,3977,1,"high inquisitor whitemane slain",0,0,"Cathedral: High Inquisitor Whitemane"},
        {380979,3976,1,"scarlet commander mograine slain",0,1,"Cathedral: Scarlet Commander Mograine"},
        {380980,3975,1,"herod slain",0,2,"Armory: Herod"},
        {380981,3974,1,"houndmaster loksey slain",0,3,"Library: Houndmaster Loksey"},
    }},
    [1053]={"In the Name of the Light",796,"Alliance","SCARLET",{
        {380892,3977,1,"high inquisitor whitemane slain",0,0,"Cathedral: High Inquisitor Whitemane"},
        {380893,3976,1,"scarlet commander mograine slain",0,1,"Cathedral: Scarlet Commander Mograine"},
        {380894,3975,1,"herod slain",0,2,"Armory: Herod"},
        {380895,3974,1,"houndmaster loksey slain",0,3,"Library: Houndmaster Loksey"},
    }},
    [3907]={"Disharmony of Fire",1584,"Horde","INCENDIUS",{
        {383196,9017,1,"lord incendius slain",0,0,"Defeat Lord Incendius"},
        {383197,11126,1,"tablet of kurniya",1,1,"Loot the Tablet of Kurniya from Lord Incendius"},
    }},
    [4063]={"The Rise of the Machines",1584,"","MACHINE",{
        {383356,11268,1,"head of argelmach",1,0,"Golem Lord Argelmach for his head"},
        {383357,11269,10,"intact elemental core",1,1,"Ragereaver Golems or Warbringer Constructs for the remaining Intact Elemental Cores"},
    }},
    [4282]={"A Shred of Hope",1584,"Alliance","WINDSOR",{
        {383461,11464,1,"marshal windsor's lost information from general angerforge",1,0,"General Angerforge's document"},
        {383462,11465,1,"marshal windsor's lost information from golem lord argelmach",1,1,"Golem Lord Argelmach's document"},
    }},
    [5341]={"Barov Family Fortune",2057,"Horde","BAROV",{
        {381668,13471,1,"the deed to brill",1,0,"Brill"},
        {381669,13448,1,"the deed to caer darrow",1,1,"Caer Darrow"},
        {381670,13450,1,"the deed to southshore",1,2,"Southshore"},
        {381671,13451,1,"the deed to tarren mill",1,3,"Tarren Mill"},
    }},
    [5343]={"Barov Family Fortune",2057,"Alliance","BAROV",{
        {383340,13471,1,"the deed to brill",1,0,"Brill"},
        {383341,13448,1,"the deed to caer darrow",1,1,"Caer Darrow"},
        {383342,13450,1,"the deed to southshore",1,2,"Southshore"},
        {383343,13451,1,"the deed to tarren mill",1,3,"Tarren Mill"},
    }},
    [5382]={"Doctor Theolen Krastinov, the Butcher",2057,"","KRAS",{
        {383384,11261,1,"doctor theolen krastinov slain",0,0,"Defeat Doctor Theolen Krastinov first"},
        {383385,176544,1,"remains of eva sarkhoff burned",2,1,"Eva Sarkhoff's remains"},
        {383386,176545,1,"remains of lucien sarkhoff burned",2,2,"Lucien Sarkhoff's remains"},
    }},
    [7044]={"Legends of Maraudon",2100,"","MARA",{
        {383743,17703,1,"celebrian diamond",1,0,"Orange crystals: Noxxion for the Celebrian Diamond"},
        {383744,17702,1,"celebrian rod",1,1,"Purple crystals: Lord Vyletongue for the Celebrian Rod"},
    }},

}
local objectSubject={"worldObjectID","worldObjectId","gameObjectID","gameObjectId"}
local noSubject={"areaTriggerID","areaTriggerId","areaTriggerEnterID","areaTriggerEnterId",
    "criteriaTreeID","criteriaTreeId","spellID","spellId"}
local subjectFor={[0]=fieldNPCSubject,[1]=fieldItemSubject,[2]=objectSubject}
local function matches(o,goal,q)
    local t=goal[5]
    if t==0 and o.type~="monster" and o.type~="kill"
        or t==1 and o.type~="item"
        or t==2 and o.type~="object" and o.type~="gameObject" then return end
    local have,need=o.numFulfilled,o.numRequired
    local s=o.text
    if not public(s,"string") or #s>190 or not public(o.finished,"boolean")
        or not pos(need) or need~=goal[3] or not public(have,"number")
        or have<0 or have>need or have%1~=0 or o.finished~=(have==need) then return end
    local linked=0
    for id in s:gmatch("|Hitem:(%d+)") do
        if t~=1 or tonumber(id)~=goal[2] then return end
        linked=linked+1;if linked>1 then return end
    end
    if linked==1 then s=s:gsub("|Hitem:[^|]+|h%[([^%]]+)%]|h","%1") end
    local cap=cleanObjective(s)
    if cap~=goal[4] or s:find("|H",1,true) then return end
    local a,b=s:match("(%d+)%s*/%s*(%d+)")
    if a and (tonumber(a)~=have or tonumber(b)~=need) then return end
    if not nativeActionIdentity(o,fieldRecordFields,goal[1])
        or not nativeActionIdentity(o,fieldGenericSubject,goal[2])
        or not nativeActionIdentity(o,{"questID","questId"},q) then return end
    for k,fields in pairs(subjectFor) do
        if k==t then
            if not nativeActionIdentity(o,fields,goal[2]) then return end
        else
            for _,name in ipairs(fields) do if not public(o[name],"nil") then return end end
        end
    end
    for _,name in ipairs(noSubject) do if not public(o[name],"nil") then return end end
    for _,name in ipairs({"typeID","typeId","objectiveType"}) do
        local typ=o[name]
        if not (public(typ,"nil") or public(typ,"number") and typ==t
            or public(typ,"string") and typ==o.type) then return end
    end
    for _,name in ipairs({"storageIndex","objectiveStorageIndex"}) do
        local slot=o[name]
        if not public(slot,"nil") and (not public(slot,"number") or slot~=goal[6]) then return end
    end
    for _,name in ipairs({"hidden","isHidden","isLocked","isAvailable"}) do
        local flag=o[name]
        if not (public(flag,"nil") or public(flag,"boolean") and flag==(name=="isAvailable")) then return end
    end
    return true
end
function AT.GetRankQuestDungeonChecklist(q,list)
    local p=pos(q) and dungeonChecklist[q]
    if not p or not public(list,"table") or #list~=#p[5] then return end
    local locale=value(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local build,version=cohortClientBuild()
    if build~=71346 or not public(version,"string") or version~="1.60.1" then return end
    local faction=value(UnitFactionGroup,"player")
    if not public(faction,"string") or faction~="Alliance" and faction~="Horde"
        or p[3]~="" and p[3]~=faction then return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q]
    local goals=def and def[10]
    if not def or def[9]~=p[1] or def[3]~=p[2] or def[5]~="ffffffffffffffff"
        or not public(goals,"table") or #goals~=#p[5] then return end
    local Q=C_QuestLog
    if not Q or value(Q.IsOnQuest,q)~=true or value(Q.GetTitleForQuestID,q)~=p[1] then return end
    for _,name in ipairs({"IsQuestFlaggedCompleted","ReadyForTurnIn","IsFailed","IsQuestDisabledForSession"}) do
        if value(Q[name],q)~=false then return end
    end
    local complete=value(Q.IsComplete,q)
    if not (public(complete,"boolean") and not complete or public(complete,"number") and complete==0) then return end
    local index=value(Q.GetLogIndexForQuestID,q)
    local info=pos(index) and value(Q.GetInfo,index)
    if not public(info,"table") or not pos(info.questID) or info.questID~=q
        or not public(info.title,"string") or info.title~=p[1] then return end
    for _,name in ipairs({"isHeader","isHidden","isTask","isBounty","isAutoComplete","isComplete"}) do
        local v=info[name]
        if not (public(v,"nil") or public(v,"boolean") and not v
            or name=="isComplete" and public(v,"number") and v==0) then return end
    end
    local used,pending={},{}
    local goalType={[0]=1,[1]=2,[2]=3}
    for i,row in ipairs(p[5]) do
        local g=goals[i]
        if not public(g,"table") or g[1]~=goalType[row[5]]
            or g[2]~=(row[5]==2 and 0 or row[2]) or g[3]~=row[3] then return end
        local hit
        for _,o in ipairs(list) do
            if not public(o,"table") or not public(o.type,"string") then return end
            if matches(o,row,q) then
                if hit or used[o] then return end
                hit=o
            end
        end
        if not hit then return end
        used[hit]=true
        if not hit.finished then pending[i]=true end
    end
    if not next(pending) then return end
    local kind,parts=p[4],{}
    if kind=="SCARLET" then
        if pending[4] then parts[#parts+1]=p[5][4][7] end
        if pending[3] then parts[#parts+1]=p[5][3][7] end
        if pending[1] or pending[2] then
            local names={}
            if pending[2] then names[#names+1]="Scarlet Commander Mograine" end
            if pending[1] then names[#names+1]="High Inquisitor Whitemane" end
            parts[#parts+1]="Cathedral: "..table.concat(names," and ")
        end
    elseif kind=="KRAS" then
        if pending[1] then
            if not pending[2] or not pending[3] then return end
            parts[1]=p[5][1][7].."; the remains are a separate step"
        else
            if pending[2] then parts[#parts+1]=p[5][2][7] end
            if pending[3] then parts[#parts+1]=p[5][3][7] end
            return "Dungeon checklist: Burn "..table.concat(parts," and ").."."
        end
    else
        for i,row in ipairs(p[5]) do
            if pending[i] then parts[#parts+1]=row[7] end
        end
        if kind=="BAROV" then
            return "Dungeon checklist: Loot the remaining deed objects in Scholomance: "..table.concat(parts,", ").."."
        elseif kind=="WINDSOR" then
            return "Dungeon checklist: Recover "..table.concat(parts," and ")..". These are separate documents."
        end
    end
    return "Dungeon checklist: "..table.concat(parts,"; ").."."
end
end

-- Exact held Forever activity criteria. A native binary slot does not expose
-- progress toward the underlying duel/match/kill requirement. Source:
-- Efficient Games native quest records, b71346 (CC BY 4.0; see README).
do
local binaryQuestCriteria={
    [96912]={"Field of Honor: Week 1",976,"","The whole duel goal is reported here as one criterion, not as individual wins.",{
        {474519,229464,"win 10 duels",0,"Win 10 duels"},
    }},
    [96913]={"Field of Honor: Week 2",3277,"","This is a match-completion goal, not the win counter.",{
        {475002,229051,"complete 3 warsong gulch battlegrounds",0,"Complete 3 Warsong Gulch matches"},
    }},
    [96914]={"Field of Honor: Week 3",3277,"","This goal tracks enemy-player kills in Warsong Gulch, not completed matches.",{
        {475012,229466,"kill 25 players in warsong gulch",0,"Defeat 25 enemy players in Warsong Gulch"},
    }},
    [96915]={"Field of Honor: Week 4",3358,"","This is a match-completion goal, not the win counter.",{
        {475013,229468,"complete 3 arathi basin battlegrounds",0,"Complete 3 Arathi Basin matches"},
    }},
    [96916]={"Field of Honor: Week 5",3358,"","This goal tracks enemy-player kills in Arathi Basin, not completed matches.",{
        {475014,229470,"kill 25 players in arathi basin",0,"Defeat 25 enemy players in Arathi Basin"},
    }},
    [96917]={"Field of Honor: Week 6",16606,"","This is a match-completion goal, not the control-point victory requirement.",{
        {475015,229472,"complete 3 darkspear islands battlegrounds",0,"Complete 3 Darkspear Islands matches"},
    }},
    [98917]={"Darkspear Island Domination",16606,"Alliance","This differs from a plain match completion. Report to Brelinda McFarry at Northwatch Hold once WoW marks it Ready.",{
        {478949,233726,"win darkspear islands while controlling all four bases",1,"Win Darkspear Islands while holding all four bases together"},
    }},
    [98919]={"Conquering the Island",16606,"Horde","This differs from a plain match completion. Report to Nizook Boof at The Merchant Coast once WoW marks it Ready.",{
        {478961,233754,"win darkspear islands while controlling at least three bases",0,"Win Darkspear Islands while holding at least three bases together"},
    }},
    [93314]={"The Gods of the Summit",16597,"","These are separate exploration criteria in Hyjal Summit.",{
        {480410,236507,"verdant labyrinth explored",3,"Explore Verdant Labyrinth"},
        {480411,236505,"undergrove explored",4,"Explore Undergrove"},
        {480412,236503,"southern peaks explored",5,"Explore Southern Peaks"},
    }},

}
local function criterionMatches(o,q,data)
    local typ=o.type
    if not public(typ,"string") or typ~="criteriaTree" and typ~="criteria"
        and not (typ=="event" and public(o.objectiveType,"number") and o.objectiveType==14) then return end
    local complete,have,need=o.finished,o.numFulfilled,o.numRequired
    if not public(complete,"boolean") or not public(have,"number") or not public(need,"number")
        or need~=1 or have~=(complete and 1 or 0) then return end
    local s=o.text
    if not public(s,"string") or #s>180 or s:find("|H",1,true) or cleanObjective(s)~=data[3] then return end
    local a,b=s:match("(%d+)%s*/%s*(%d+)")
    if a and (tonumber(a)~=have or tonumber(b)~=need) then return end
    if not nativeActionIdentity(o,fieldRecordFields,data[1])
        or not nativeActionIdentity(o,fieldGenericSubject,data[2])
        or not nativeActionIdentity(o,fieldCriteriaSubject,data[2])
        or not nativeActionIdentity(o,{"questID","questId"},q) then return end
    for _,fields in ipairs(fieldTypedSubjects) do
        if fields~=fieldCriteriaSubject then
            for _,key in ipairs(fields) do if not public(o[key],"nil") then return end end
        end
    end
    for _,key in ipairs({"typeID","typeId","objectiveType"}) do
        local x=o[key]
        if not (public(x,"nil") or public(x,"number") and x==14) then return end
    end
    for _,key in ipairs({"storageIndex","objectiveStorageIndex"}) do
        local x=o[key]
        if not (public(x,"nil") or public(x,"number") and x==data[4]) then return end
    end
    for _,key in ipairs({"hidden","isHidden","isLocked","isAvailable"}) do
        local x=o[key]
        if not (public(x,"nil") or public(x,"boolean") and x==(key=="isAvailable")) then return end
    end
    return true
end
function AT.GetRankQuestBinaryCriteriaPresentation(q,list)
    local p=pos(q) and binaryQuestCriteria[q]
    if not p or not public(list,"table") or #list~=#p[5] then return end
    local l=value(GetLocale)
    if l~="enUS" and l~="enGB" then return end
    local build,version=cohortClientBuild()
    if build~=71346 or not public(version,"string") or version~="1.60.1" then return end
    local side=value(UnitFactionGroup,"player")
    if not public(side,"string") or side~="Alliance" and side~="Horde"
        or p[3]~="" and side~=p[3] then return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q]
    -- Some authored weekly stages are not in the packaged Level Guide
    -- catalog. Their signed records are only usable for a genuinely held
    -- live native quest; do not infer calendar availability or eligibility.
    if def and (def[3]~=p[2] or def[5]~="ffffffffffffffff" or def[9]~=p[1]
        or not public(def[10],"table") or #def[10]~=#p[5]) then return end
    if def then
        for _,o in ipairs(def[10]) do if o[1]~=3 or o[2]~=0 or o[3]~=1 then return end end
    end
    local Q=C_QuestLog
    if not Q or value(Q.IsOnQuest,q)~=true or value(Q.GetTitleForQuestID,q)~=p[1] then return end
    for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted","ReadyForTurnIn"}) do
        if value(Q[key],q)~=false then return end
    end
    local complete=value(Q.IsComplete,q)
    if not (public(complete,"boolean") and not complete or public(complete,"number") and complete==0) then return end
    local i=value(Q.GetLogIndexForQuestID,q)
    local info=pos(i) and value(Q.GetInfo,i)
    if not public(info,"table") or not pos(info.questID) or info.questID~=q
        or not public(info.title,"string") or info.title~=p[1] then return end
    for _,key in ipairs({"isHidden","isHeader","isTask","isBounty","isAutoComplete","isComplete"}) do
        local x=info[key]
        if not (public(x,"nil") or public(x,"boolean") and not x
            or key=="isComplete" and public(x,"number") and x==0) then return end
    end
    local captions,n={},0
    for index,o in pairs(list) do
        if not pos(index) or index>#p[5] or not public(o,"table") then return end
        n=n+1
    end
    if n~=#p[5] then return end
    for _,row in ipairs(p[5]) do
        local hit
        for _,o in ipairs(list) do
            if criterionMatches(o,q,row) then
                if hit or captions[o] then return end
                hit=o
            end
        end
        if not hit then return end
        captions[hit]=(hit.finished and "Criterion credited: " or "Criterion pending: ")..row[5]
    end
    return captions,p[4]
end
end

-- A short, read-only next-step summary for exact held intra-quest sequences.
-- Authored Forever b71346 quest records via Efficient Games (CC BY 4.0).
-- These instructions are not a client lock, route, timer or secure action.
do
local questSequences={
    [93739]={"Exploring the Horde",1637,"0000000200000000","Horde",0,{"Get directions first: ","Remaining leader visits: "},{
        {467266,3230,1,"obtain instructions from nazgrel",0,0,1,"ask Nazgrel in Grommash Hold"},
        {479025,10540,1,"speak with vol'jin",3,1,2,"Vol'jin in Orgrimmar"},
        {479026,3057,1,"speak with cairne bloodhoof",3,2,2,"Cairne Bloodhoof in Thunder Bluff"},
        {479027,10181,1,"speak with lady sylvanas windrunner",0,3,2,"Lady Sylvanas Windrunner in the Undercity"},
    }},
    [93963]={"Exploring the Alliance",1519,"0000000100000000","Alliance",0,{"Get directions first: ","Remaining leader visits: "},{
        {479017,275491,1,"receive instructions from randal emerson",0,0,1,"ask Randal Emerson in Stormwind Keep"},
        {479018,7937,1,"speak with high tinker mekkatorque",3,1,2,"High Tinker Mekkatorque in Ironforge"},
        {479019,2784,1,"speak with king magni bronzebeard",3,2,2,"King Magni Bronzebeard in Ironforge"},
        {479020,7999,1,"speak with tyrande whisperwind",3,3,2,"Tyrande Whisperwind in Darnassus"},
    }},
    [92640]={"Desperate Times",16593,"ffffffffffffffff","",0,{"Get the assault plan first: ","Still to recruit: "},{
        {465840,252383,1,"speak with valennia stormfist",0,0,1,"speak with Valennia Stormfist in Valanaar"},
        {465809,251968,1,"recruit the windshapers",0,1,2,"ask Ayessa Dawnsinger for Windshaper support"},
        {465810,252475,1,"recruit the high order",0,3,2,"ask Elaadrin Evengale for High Order support"},
    }},
    [79946]={"A Brother In Need",0,"55155555b1354c4d","Alliance",2,{"Get the lead first: ","Next visit: "},{
        {446962,218238,1,"learn more about aeonas from katherine",0,1,1,"ask Katherine about Aeonas"},
        {446870,217996,1,"find aeonas in the scarlet monastery",3,0,2,"find Aeonas in Scarlet Monastery"},
    }},
    [92679]={"Blood Tithe",16593,"ffffffffffffffff","",0,{"Start with the account: ","The remaining contact: "},{
        {465403,252448,1,"listen to alvarion windfield's story",0,0,1,"listen to Alvarion Windfield in Valanaar"},
        {465404,252800,1,"find aamelia windfield",3,2,2,"find Aamelia at Windfield Orchard, west of Valanaar"},
    }},
    [92849]={"The Missing Scholar",16593,"55155555b1354c4d","Alliance",0,{"Find the scholar first: ","Bring the scholar to safety: "},{
        {465686,253002,1,"find fillion flamebreeze",3,1,1,"look for Fillion Flamebreeze in the cave north of the clue"},
        {465687,253281,1,"carry fillion flamebreeze to safety while avoiding enemies",0,2,2,"carry Fillion out while avoiding enemies"},
    }},
    [92947]={"Making Our Move",16593,"ffffffffffffffff","",0,{"Finish the Shrine objectives first: ","Now report: "},{
        {465892,252762,7,"al'aketh guardian slain",0,0,1,"Al'Aketh Guardians"},
        {465893,252763,7,"al'aketh spiritcaller slain",0,1,1,"Al'Aketh Spiritcallers"},
        {465894,252765,7,"al'aketh blademaster slain",0,2,1,"Al'Aketh Blademasters"},
        {465935,253576,1,"report to hyusaa quickbreeze",3,3,2,"speak with Hyusaa Quickbreeze by the Shrine of Akir steps"},
    }},
    [97257]={"Call of Fire",0,"0000000200000000","Horde",7,{"Begin at the offering brazier: ","Get the lit torch: ","Deliver the Eternal Flame: "},{
        {475684,268764,1,"complete the ritual with olariaan",0,0,1,"wait for Olariaan and follow the ritual"},
        {475633,277329,1,"torch of eternal flame",1,4,2,"hold the torch to the flame from the ritual"},
        {475632,268679,1,"light the brazier of eternal flame",0,3,3,"carry the lit torch to the Valanaar brazier before it expires"},
    }},
    [79939]={"The Broken Hammer",0,"55155555b1354c4d","Alliance",2,{"Recover before reporting: ","Now hand in: "},{
        {446831,215441,1,"broken hammer",1,1,1,"the Broken Hammer at Mannoroc Coven"},
        {447347,216956,1,"mannoroc coven clues",1,2,1,"the Mannoroc Coven clues"},
        {446830,5492,1,"return to katherine the pure",3,0,2,"take the hammer and clues to Katherine the Pure in Stormwind"},
    }},

}
local rankSequenceSubjects={[0]=fieldNPCSubject,[1]=fieldItemSubject,[3]=fieldNPCSubject}
local function sequenceObjective(q,o,p)
    if not public(o,"table") or not public(o.type,"string") or not public(o.text,"string") or #o.text>190
        or not public(o.finished,"boolean") then return end
    local t,need,have=p[5],o.numRequired,o.numFulfilled
    if t==0 and o.type~="monster" and o.type~="kill"
        or t==1 and o.type~="item"
        or t==3 and o.type~="talkTo" and o.type~="talk" then return end
    if not pos(need) or need~=p[3] or not public(have,"number") or have<0 or have>need
        or have%1~=0 or o.finished~=(have==need) then return end
    local witness=rankSequenceSubjects[t]
    if not nativeActionIdentity(o,fieldRecordFields,p[1])
        or not nativeActionIdentity(o,fieldGenericSubject,p[2])
        or not nativeActionIdentity(o,witness,p[2])
        or not nativeActionIdentity(o,{"questID","questId"},q) then return end
    for _,family in ipairs(fieldTypedSubjects) do
        if family~=witness then
            for _,key in ipairs(family) do if not public(o[key],"nil") then return end end
        end
    end
    for _,key in ipairs({"objectiveType","typeID","typeId"}) do
        local v=o[key]
        if not (public(v,"nil") or public(v,"number") and v==t) then return end
    end
    for _,key in ipairs({"storageIndex","objectiveStorageIndex"}) do
        local v=o[key]
        if not (public(v,"nil") or public(v,"number") and v==p[6]) then return end
    end
    for _,key in ipairs({"hidden","isHidden","isLocked","isAvailable"}) do
        local v=o[key]
        if not (public(v,"nil") or public(v,"boolean") and v==(key=="isAvailable")) then return end
    end
    local raw=o.text
    for link in raw:gmatch("|Hitem:(%d+)") do if t~=1 or tonumber(link)~=p[2] then return end end
    raw=raw:gsub("|Hitem:%d+[^|]*|h%[([^]|]+)%]|h","%1")
    local spoken=cleanObjective(raw)
    if spoken~=p[4] and (q~=92947 or t~=0 or spoken~=p[4]:gsub(" slain$","")) then return end
    local a,b=raw:match("(%d+)%s*/%s*(%d+)")
    if a and (tonumber(a)~=have or tonumber(b)~=need) then return end
    return true
end
function AT.GetRankQuestAuthoredSequence(q,list)
    local p=pos(q) and questSequences[q]
    if not p or not public(list,"table") or #list~=#p[7] then return end
    local locale=value(GetLocale)
    if locale~="enUS" and locale~="enGB" then return end
    local build,version=cohortClientBuild()
    if build~=71346 or not public(version,"string") or version~="1.60.1" then return end
    local Q=C_QuestLog
    if not Q or value(Q.IsOnQuest,q)~=true or value(Q.GetTitleForQuestID,q)~=p[1] then return end
    for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted","ReadyForTurnIn"}) do
        if value(Q[key],q)~=false then return end
    end
    local complete=value(Q.IsComplete,q)
    if not (public(complete,"boolean") and not complete or public(complete,"number") and complete==0) then return end
    local log=value(Q.GetLogIndexForQuestID,q)
    local info=pos(log) and value(Q.GetInfo,log)
    if not public(info,"table") or not pos(info.questID) or info.questID~=q
        or not public(info.title,"string") or info.title~=p[1] then return end
    for _,key in ipairs({"isHeader","isHidden","isTask","isBounty","isAutoComplete","isComplete"}) do
        local v=info[key]
        if not (public(v,"nil") or public(v,"boolean") and not v
            or key=="isComplete" and public(v,"number") and v==0) then return end
    end
    local side=value(UnitFactionGroup,"player")
    if not public(side,"string") or side~="Alliance" and side~="Horde"
        or p[4]~="" and side~=p[4] then return end
    if p[3]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
            or value(AT.QuestCatalogRaceAllows,p[3],race,side=="Alliance" and 1 or 2)~=true then return end
    end
    if p[5]>0 then
        if type(UnitClass)~="function" then return end
        local ok,_,_,cls=pcall(UnitClass,"player")
        if not ok or not pos(cls) or cls~=p[5] then return end
    end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q]
    if def and (def[9]~=p[1] or def[3]~=p[2] or def[5]~=p[3]) then return end
    local used,needed,stage,members={},{},nil,0
    for i,o in pairs(list) do
        if not pos(i) or i>#p[7] or not public(o,"table") then return end
        members=members+1
    end
    if members~=#p[7] then return end
    for _,r in ipairs(p[7]) do
        local hit
        for _,o in ipairs(list) do
            if sequenceObjective(q,o,r) then
                if hit or used[o] then return end
                hit=o
            end
        end
        if not hit then return end
        used[hit]=true
        -- An already credited brazier can consume the timed item. Never
        -- infer a failed delivery or ask the player to light a second torch.
        if q==97257 and r[7]==3 and hit.finished then return end
        if not hit.finished and (not stage or r[7]<=stage) then
            if not stage or r[7]<stage then stage,needed=r[7],{} end
            local text=r[8]
            if q==92947 and stage==1 then text=(r[3]-hit.numFulfilled).." "..text end
            needed[#needed+1]=text
        end
    end
    if stage then return "Quest sequence: "..p[6][stage]..table.concat(needed,"; ").."." end
end
end

-- Rank-only passive directions. Each authored instruction is paired to an
-- exact item counter and a named b71346 object that lists that same item.
-- Efficient Games Forever quest and object exports (CC BY 4.0). The object
-- ID documents the source, not a pin, required interaction, or target.
do
local authoredPickups={}
for _,r in ipairs({
    {335,"A Noble Brew",1519,"ffffffffffffffff",380170,1,2779,"Alliance",0,706187,"Tear of Tilloa","Pick the white Tear of Tilloa in the Garden of Stalvan outside Darkshire.",0},
    {335,"A Noble Brew",1519,"ffffffffffffffff",380171,1,2784,"Alliance",0,2084,"Musquash Root","Gather the Musquash Root at the foot of the falls below Stonewrought Dam in the Wetlands.",1},
    {529,"Battle of Hillsbrad",267,"ffffffffffffffff",380628,1,3564,"Horde",0,1736,"Shipment of Iron","Take the Shipment of Iron from the blacksmiths' stockpile in Hillsbrad. Defeating the blacksmiths alone does not collect it.",2},
    {532,"Battle of Hillsbrad",267,"ffffffffffffffff",380564,1,3657,"Horde",0,1759,"Hillsbrad Town Registry","Take the Hillsbrad Town Registry in town. This is separate from destroying the Proclamation.",3},
    {689,"A King's Tribute",1537,"ffffffffffffffff",380593,5,4521,"Alliance",0,2714,"Alterac Granite","Gather the Alterac Granite on Darrow Hill in Hillsbrad. Ironforge is the hand-in location.",0},
    {771,"Rite of Vision",215,"ffffffffffffffff",380780,2,4808,"Horde",0,2910,"Well Stone","Take Well Stones from around the wells in Mulgore.",0},
    {771,"Rite of Vision",215,"ffffffffffffffff",380781,2,4809,"Horde",0,2912,"Ambercorn","Look for fallen Ambercorn beneath the trees in Mulgore, not around the wells.",1},
    {943,"The Absent Minded Prospector",11,"ffffffffffffffff",381314,1,5234,"Alliance",0,9630,"Flagongut's Fossil","Collect Flagongut's Fossil at Prospector Whelgar's dig site in the Wetlands. The Stone of Relu is a separate raptor objective.",1},
    {962,"Serpentbloom",718,"ffffffffffffffff",380704,10,5339,"Horde",0,13891,"Serpentbloom","Gather Serpentbloom in the Wailing Caverns cave system. Thunder Bluff is the hand-in.",0},
    {969,"Luck Be With You",618,"ffffffffffffffff",380928,10,12334,"",0,175324,"Frostmaul Shards","Gather Frostmaul Shards from the canyon south of Everlook, or check the frost giants for drops. Neither source has a verified rate here.",0},
    {1160,"Test of Lore",796,"ffffffffffffffff",381518,1,5861,"Horde",0,20726,"Beginnings of the Undead Threat","Pick up Beginnings of the Undead Threat in Scarlet Monastery's library; Undercity is the hand-in.",0},
    {1221,"Blueleaf Tubers",1717,"ffffffffffffffff",381460,1,5897,"",0,21530,"Snufflenose Owner's Manual","Pick up and read the Snufflenose Owner's Manual for the crate-and-command-stick step in Razorfen Kraul.",2},
    {1882,"The Balnir Farmstead",0,"ffffffffffffffff",381946,1,7227,"Horde",8,102985,"Balnir Snapdragons","Pick the Balnir Snapdragons in the farm garden in eastern Tirisfal.",0},
    {1960,"Investigate the Alchemist Shop",0,"ffffffffffffffff",382048,1,7247,"Horde",8,105174,"Chest of Containment Coffers","Take the Chest of Containment Coffers from behind Anastasia Hartwell in Undercity before investigating the alchemist shop.",1},
    {1960,"Investigate the Alchemist Shop",0,"ffffffffffffffff",382049,1,7308,"Horde",8,105175,"Cantation of Manifestation","Take the Cantation of Manifestation from behind Anastasia Hartwell in Undercity. Use it at the alchemist shop to reveal the creatures.",2},
    {3449,"Arcane Runes",1537,"ffffffffffffffff",382494,1,10563,"Alliance",0,149481,"Rune of Beth'Amara","Use the Drawing Kit on the Rune of Beth'Amara in the Ruins of Eldarath, Azshara.",0},
    {3449,"Arcane Runes",1537,"ffffffffffffffff",382495,1,10564,"Alliance",0,149480,"Rune of Jin'yael","Use the Drawing Kit on the Rune of Jin'yael in the Ruins of Eldarath, Azshara.",1},
    {3449,"Arcane Runes",1537,"ffffffffffffffff",382496,1,10565,"Alliance",0,149482,"Rune of Markri","Use the Drawing Kit on the Rune of Markri in the Ruins of Eldarath, Azshara.",2},
    {4768,"The Darkstone Tablet",1583,"ffffffffffffffff",383437,1,12358,"Horde",0,175385,"Darkstone Tablet","Recover the Darkstone Tablet in Blackrock Spire, in the chamber the quest calls the Hall of Fortune.",0},
    {5168,"Heroes of Darrowshire",139,"ffffffffffffffff",382658,1,12955,"",0,176207,"Redpath's Shield","Pick up Redpath's Shield by the barn at Gahrron's Withering; the libram is elsewhere.",1},
    {5246,"Fragments of the Past",139,"ffffffffffffffff",383038,1,13313,"",0,176356,"Sacred Highborne Writings","Search the Temple of Zin-Malor in Azshara for the Sacred Highborne Writings. Northpass Tower is the hand-in.",0},
    {8921,"The Ectoplasmic Distiller",440,"ffffffffffffffff",383379,25,22338,"",0,181098,"Volcanic Ash","Gather Volcanic Ash by the lava pools in the Burning Steppes. Gadgetzan is the hand-in.",3},
    {93759,"The Bounty of Nature",616,"ffffffffffffffff",467338,6,267289,"",0,626685,"Scarlet Dart Tuber","Gather Scarlet Dart Tubers from the green patches near the hermit in Hyjal; the stags are for the venison only.",3},
    {93825,"Barkbound Blessings",616,"ffffffffffffffff",467534,12,262802,"",0,617262,"Moonveil Moss","Gather Moonveil Moss from the bark of old trees in the misty part of Hyjal.",2},
    {96782,"Covert Extraction",0,"ffffffffffffffff",474190,1,275636,"",0,656101,"Royal Aegis of Perenolde","Search the towers among the Alterac ruins for the Royal Aegis of Perenolde. It is not a drop you need from the ogres.",0},
    {96800,"Past Due",796,"55155555b1354c4d",474252,1,273169,"Alliance",0,650929,"The Lost Magic of the Runemasters","Look for The Lost Magic of the Runemasters in Scarlet Monastery, where the quest sends you to Arcanist Doan.",0},
    {97617,"Safety Checks",3,"55155555b1354c4d",476221,1,278404,"Alliance",0,667676,"Pristine Mattock","Pick up the Pristine Mattock at the southern Badlands dig sites. The artifacts and mining helmet are separate pickups.",2},
    {5341,"Barov Family Fortune",2057,"ffffffffffffffff",381669,1,13448,"Horde",0,176485,"The Deed to Caer Darrow","Pick up the Deed to Caer Darrow inside Scholomance, not in Caer Darrow.",1},
    {5341,"Barov Family Fortune",2057,"ffffffffffffffff",381670,1,13450,"Horde",0,176486,"The Deed to Southshore","Pick up the Deed to Southshore inside Scholomance, not in Southshore.",2},
    {5341,"Barov Family Fortune",2057,"ffffffffffffffff",381671,1,13451,"Horde",0,176487,"The Deed to Tarren Mill","Pick up the Deed to Tarren Mill inside Scholomance, not in Tarren Mill.",3},
    {5341,"Barov Family Fortune",2057,"ffffffffffffffff",381668,1,13471,"Horde",0,176484,"The Deed to Brill","Pick up the Deed to Brill inside Scholomance, not in Brill.",0},
    {5343,"Barov Family Fortune",2057,"ffffffffffffffff",383341,1,13448,"Alliance",0,176485,"The Deed to Caer Darrow","Pick up the Deed to Caer Darrow inside Scholomance, not in Caer Darrow.",1},
    {5343,"Barov Family Fortune",2057,"ffffffffffffffff",383342,1,13450,"Alliance",0,176486,"The Deed to Southshore","Pick up the Deed to Southshore inside Scholomance, not in Southshore.",2},
    {5343,"Barov Family Fortune",2057,"ffffffffffffffff",383343,1,13451,"Alliance",0,176487,"The Deed to Tarren Mill","Pick up the Deed to Tarren Mill inside Scholomance, not in Tarren Mill.",3},
    {5343,"Barov Family Fortune",2057,"ffffffffffffffff",383340,1,13471,"Alliance",0,176484,"The Deed to Brill","Pick up the Deed to Brill inside Scholomance, not in Brill.",0},
}) do
    local qid,title,area,mask,record,count,item,side,class,object,objectTitle,hint,slot=unpack(r)
    local group=authoredPickups[qid] or {}
    authoredPickups[qid]=group
    group[#group+1]={title,area,mask,record,count,item,side,class,false,object,objectTitle,hint,slot}
end
function AT.GetRankQuestNamedPickupDirection(qid,item,o,list)
    local rows=pos(qid) and authoredPickups[qid]
    if not rows or not public(o,"table") or not (public(item,"nil") or pos(item)) then return end
    local result
    for _,r in ipairs(rows) do
        if item==nil or item==r[6] then
            local raw=AT.ForeverQuestItemNames and AT.ForeverQuestItemNames[r[6]]
            local name=public(raw,"string") and normalize(raw)
            local slot=o.storageIndex
            if (public(slot,"nil") or public(slot,"number") and slot==r[13])
                and name and name~="" and exactNativeLootItem(qid,item,o,list,r,name) then
                if result then return end
                result=r[12]
            end
        end
    end
    return result
end
end

-- Current Forever quest/objective and creature template item links, with
-- corroborated dungeon roles, from Efficient Games b71346 (CC BY 4.0).
-- These are named source choices, not rates, spawn points, or route data.
local rankDungeonItemActors={
    [1113]={"Hearts of Zeal",796,"ffffffffffffffff",381015,20,5805,"Horde",0,false,"heart of zeal",{
        {3983,"Interrogator Vishas",2044},
        {4284,"Scarlet Augur",2495},
        {4288,"Scarlet Beastmaster",2497},
        {4291,"Scarlet Diviner",2507},
        {4293,"Scarlet Scryer",2518},
        {4299,"Scarlet Chaplain",2501},
        {4306,"Scarlet Torturer",2607},
        {4540,"Scarlet Monk",2603},
    }},
    [1486]={"Deviate Hides",718,"ffffffffffffffff",381767,20,6443,"",0,false,"deviate hide",{
        {3636,"Deviate Ravager",1747},
        {5056,"Deviate Dreadfang",3006},
        {5755,"Deviate Viper",4312},
        {5761,"Deviate Shambler",1084},
    }},
    [3911]={"The Last Element",1584,"ffffffffffffffff",382934,10,11129,"Horde",0,false,"essence of the elements",{
        {8905,"Warbringer Construct",8289},
        {8908,"Molten War Golem",8179},
        {8909,"Fireguard",2172},
        {8910,"Blazing Fireguard",1070},
        {8911,"Fireguard Destroyer",5488},
        {8923,"Panzor the Invincible",8270},
        {9025,"Lord Roccor",5781},
        {9156,"Ambassador Flamelash",8329},
    }},
    [4286]={"The Good Stuff",1584,"ffffffffffffffff",383610,20,11468,"Alliance",0,false,"dark iron fanny pack",{
        {222525,"Anvilrage Patrol",119500},
    }},
    [5212]={"The Flesh Does Not Lie",2017,"ffffffffffffffff",382779,20,13174,"",0,false,"plagued flesh sample",{
        {10439,"Ramstein the Gorger",12818},
        {10808,"Timmy the Cruel",571},
        {11143,"Postmaster Malown",10669},
    }},
    [96087]={"In Demand - Plague Records",35,"ffffffffffffffff",472149,1,272025,"",0,false,"dathrohan's correspondence",{
        {10813,"Balnazzar",10691},
    }},
    [97197]={"Fragment of the Firelands",1584,"aa2aaaaa4e0ab3b2",475467,1,277129,"Horde",0,false,"fragment of the firelands",{
        {9938,"Magmus",12162},
    }},
}
local function rankItemActorNames(p)
    local names,ids={},{}
    for _,source in ipairs(p[11]) do
        local actual=mob(source[1])
        if not actual or normalize(actual[1])==normalize(source[2]) then
            names[#names+1]=source[2]
            ids[source[2]]=source[1]
        end
    end
    if #names>0 then return names,ids end
end

-- Current English Forever outdoor collection roles, verified against the
-- exact creature item flags and quest objectives in b71346 (Efficient Games,
-- CC BY 4.0). No spawn, route, or drop rate is inferred by this table.
local rankOutdoorItemActors={
    [20]={"Blackrock Menace",44,"ffffffffffffffff",380091,10,3014,"Alliance",0,false,"battleworn axe",{
        {4065,"Blackrock Sentry",6029},
        {4462,"Blackrock Hunter",6031},
        {4464,"Blackrock Gladiator",6042},
    }},
    [91]={"Solomon's Law",44,"ffffffffffffffff",379960,10,1075,"Alliance",0,false,"shadowhide pendant",{
        {431,"Shadowhide Slayer",493},
        {579,"Shadowhide Assassin",550},
    }},
    [277]={"Fire Taboo",11,"ffffffffffffffff",380211,9,2611,"Alliance",0,false,"crude flint",{
        {1010,"Mosshide Fenrunner",714},
        {1013,"Mosshide Mystic",714},
        {1014,"Mosshide Alpha",543},
    }},
    [429]={"Wild Hearts",130,"ffffffffffffffff",380369,3,3164,"Horde",0,false,"discolored worg heart",{
        {1923,"Bloodsnout Worg",741},
    }},
    [464]={"War Banners",11,"ffffffffffffffff",381179,8,3337,"Alliance",0,false,"dragonmaw war banner",{
        {1036,"Dragonmaw Centurion",4919},
        {1038,"Dragonmaw Shadowwarder",4924},
    }},
    [733]={"Scrounging",3,"ffffffffffffffff",381428,7,4630,"Alliance",0,false,"scrap metal",{
        {2715,"Dustbelcher Brute",10714},
        {2716,"Dustbelcher Wyrmhunter",11548},
        {2717,"Dustbelcher Mauler",1120},
        {2718,"Dustbelcher Shaman",11545},
        {2719,"Dustbelcher Lord",1120},
        {2720,"Dustbelcher Ogre Mage",11546},
    }},
    [827]={"Skull Rock",14,"ffffffffffffffff",380845,6,4871,"Horde",0,false,"searing collar",{
        {3199,"Burning Blade Cultist",4194},
    }},
    [81917]={"Chains That Bind",4,"ffffffffffffffff",448993,5,220214,"",0,false,"infernal chain link",{
        {6009,"Shadowsworn Dreadweaver",6784},
    }},
    [86925]={"Toil and Trouble",16,"ffffffffffffffff",457571,1,235645,"",0,false,"legashi firewater recipe",{
        {6202,"Legashi Hellcaller",2018},
        {236867,"Legashi Soulstealer",11336},
        {236874,"Legashi Hellraiser",6743},
        {236876,"Legashi Blackguard",8575},
    }},
    [89001]={"Home on the Range",16,"55155555b1354c4d",459465,5,238463,"Alliance",0,false,"mosshoof hide",{
        {8760,"Mosshoof Stag",2161},
    }},
    [91488]={"Home on the Range",16,"aa2aaaaa4e0ab3b2",462899,5,238463,"Horde",0,false,"mosshoof hide",{
        {8760,"Mosshoof Stag",2161},
    }},
    [92014]={"Fox Hole",616,"55155555b1354c4d",473383,9,274586,"Alliance",0,false,"rustleaf fox tail",{
        {249474,"Rustleaf Fox",131968},
    }},
    [92147]={"Highfeather Helper",616,"ffffffffffffffff",470470,18,268997,"",0,false,"wormwing pinfeather",{
        {249473,"Sarinnia Wormwing",1350},
    }},
    [93833]={"Wicked Wisdom",616,"ffffffffffffffff",467556,5,262816,"",0,false,"intact owl body",{
        {249053,"Hyjal Owl",10828},
        {261914,"Tainted Hyjal Owl",144394},
    }},
    [98072]={"Crocs of the Sky",11,"ffffffffffffffff",476845,8,279385,"Alliance",0,false,"pristine crimson scale",{
        {1044,"Flamesnorting Whelp",8712},
    }},
    [98815]={"Highland Hides",16732,"ffffffffffffffff",478750,4,284845,"Alliance",0,false,"thicket raptor hide",{
        {260801,"Thicket Hunter",11316},
    }},
}
function AT.GetRankQuestOutdoorLootActors(qid,item,o,list)
    local p=pos(qid) and rankOutdoorItemActors[qid]
    if not p or not pos(item) or item~=p[6] or not exactNativeLootItem(qid,item,o,list,p,p[10])
        or #list~=1 or list[1]~=o or next(list)~=1 or next(list,1)~=nil then return end
    for _,k in ipairs({"isHidden","hidden","isLocked","isAvailable"}) do
        local flag=o[k]
        if not public(flag,"nil") and (not public(flag,"boolean") or flag==(k~="isAvailable")) then return end
    end
    return rankItemActorNames(p)
end

-- Make the same already-qualified Rank sources visible in a real world
-- cursor tooltip on the authored outdoor chart. Creature loot metadata
-- is not a witnessed kill, drop chance, dungeon floor, or spawn point.
local listedOutdoorCharts={
    [1411]=true,[1418]=true,[1419]=true,[1421]=true,[1433]=true,[1437]=true,[1447]=true,[2482]=true,
}
local listedOutdoorQuests={
    [20]={1433,0},[91]={1433,0},[277]={1437,0},[429]={1421,0},
    [464]={1437,0},[733]={1418,0},[827]={1411,0},[81917]={1419,0},
    [86925]={1447,0},[89001]={1447,0},[91488]={1447,0},[92014]={2482,0},
    [92147]={2482,3},[93833]={2482,0},[98072]={1437,1},
}
-- Exact multi-objective outdoor source roles on b71346: authored quest
-- briefing + same-item creature record, Efficient Games CC BY 4.0. The
-- chart identifies where the quest asks for this item, not a spawn point.
-- Each role stays tied to its own native counter; other quest objectives
-- (including objects and kills) remain independent.
local listedOutdoorMixed={
    [92]={1433,3,{
        {"Redridge Goulash",44,"ffffffffffffffff",380896,5,2296,"Alliance",0,false,"great goretusk snout",{{547,"Great Goretusk"}},0},
    }},
    [279]={1437,2,{
        {"Claws from the Deep",11,"ffffffffffffffff",380138,1,3618,"Alliance",0,false,"gobbler's head",{{1259,"Gobbler"}},1},
    }},
    [358]={1420,3,{
        {"Graverobbers",85,"ffffffffffffffff",380275,8,2834,"Horde",0,false,"embalming ichor",{{1674,"Rot Hide Gnoll"},{1675,"Rot Hide Mongrel"},{1941,"Rot Hide Graverobber"}},2},
    }},
    [423]={1421,2,{
        {"Arugal's Folly",130,"ffffffffffffffff",380183,6,3156,"Horde",0,false,"glutton shackle",{{1779,"Moonrage Glutton"}},0},
        {"Arugal's Folly",130,"ffffffffffffffff",380184,3,3157,"Horde",0,false,"darksoul shackle",{{1782,"Moonrage Darksoul"}},1},
    }},
    [451]={1421,3,{
        {"A Recipe For Death",130,"ffffffffffffffff",380355,6,3256,"Horde",0,false,"lake skulker moss",{{1953,"Lake Skulker"}},0},
        {"A Recipe For Death",130,"ffffffffffffffff",380356,6,3257,"Horde",0,false,"lake creeper moss",{{1955,"Lake Creeper"}},1},
    }},
    [496]={1424,2,{
        {"Elixir of Suffering",267,"ffffffffffffffff",380599,10,3476,"Horde",0,false,"gray bear tongue",{{2351,"Gray Bear"}},0},
    }},
    [537]={1416,2,{
        {"Dark Council",36,"ffffffffffffffff",380762,1,3672,"Alliance",0,false,"head of nagaz",{{2320,"Nagaz"}},1},
    }},
    [570]={1434,2,{
        {"Mok'thardin's Enchantment",33,"ffffffffffffffff",380591,8,3838,"Horde",0,false,"shadowmaw claw",{{684,"Shadowmaw Panther"}},0},
    }},
    [609]={1434,3,{
        {"Voodoo Dues",33,"ffffffffffffffff",380313,1,3924,"",0,false,"maury's clubbed foot",{{2535,"Maury \"Club Foot\" Wilkins"}},0},
    }},
    [685]={1417,2,{
        {"WANTED: Otto and Falconcrest",45,"ffffffffffffffff",380223,1,4517,"Alliance",0,false,"falconcrest's head",{{2597,"Lord Falconcrest"}},1},
    }},
    [1383]={1435,3,{
        {"Nothing But The Truth",10,"ffffffffffffffff",381462,5,6080,"Horde",0,false,"shadow panther heart",{{768,"Shadow Panther"}},0},
    }},
    [1459]={1443,2,{
        {"Reagents for Reclaimers Inc.",405,"ffffffffffffffff",381611,3,6249,"Alliance",0,false,"aged kodo hide",{{4700,"Aged Kodo"}},1},
    }},
    [1466]={1443,3,{
        {"Reagents for Reclaimers Inc.",405,"ffffffffffffffff",381756,10,6250,"Alliance",0,false,"felhound brain",{{4678,"Mana Eater"},{4681,"Mage Hunter"}},0},
        {"Reagents for Reclaimers Inc.",405,"ffffffffffffffff",381757,10,6251,"Alliance",0,false,"nether wing",{{4679,"Nether Maiden"}},1},
    }},
    [2258]={1418,3,{
        {"Badlands Reagent Run",3,"aa2aaaaa4e0ab3b2",381830,5,7847,"Horde",0,false,"buzzard gizzard",{{2830,"Buzzard"}},0},
        {"Badlands Reagent Run",3,"aa2aaaaa4e0ab3b2",381831,10,7846,"Horde",0,false,"crag coyote fang",{{2727,"Crag Coyote"}},1},
        {"Badlands Reagent Run",3,"aa2aaaaa4e0ab3b2",381832,5,7848,"Horde",0,false,"rock elemental shard",{{92,"Rock Elemental"}},2},
    }},
    [2500]={1418,3,{
        {"Badlands Reagent Run",38,"ffffffffffffffff",381645,5,7847,"Alliance",0,false,"buzzard gizzard",{{2830,"Buzzard"}},0},
        {"Badlands Reagent Run",38,"ffffffffffffffff",381646,10,7846,"Alliance",0,false,"crag coyote fang",{{2727,"Crag Coyote"}},1},
        {"Badlands Reagent Run",38,"ffffffffffffffff",381647,5,7848,"Alliance",0,false,"rock elemental shard",{{92,"Rock Elemental"}},2},
    }},
    [8277]={1451,2,{
        {"Deadly Desert Venom",1377,"ffffffffffffffff",382581,8,20373,"",0,false,"stonelash scorpid stinger",{{11735,"Stonelash Scorpid"}},0},
        {"Deadly Desert Venom",1377,"ffffffffffffffff",382582,8,20376,"",0,false,"sand skitterer fang",{{11738,"Sand Skitterer"}},1},
    }},
    [8278]={1451,3,{
        {"Noggle's Last Hope",1377,"ffffffffffffffff",382562,3,20375,"",0,false,"stonelash flayer stinger",{{11737,"Stonelash Flayer"}},0},
        {"Noggle's Last Hope",1377,"ffffffffffffffff",382563,3,20374,"",0,false,"stonelash pincer stinger",{{11736,"Stonelash Pincer"}},1},
        {"Noggle's Last Hope",1377,"ffffffffffffffff",382564,3,20377,"",0,false,"rock stalker fang",{{11739,"Rock Stalker"}},2},
    }},
    [86757]={1440,2,{
        {"Slowing the Orc Advance",331,"55155555b1354c4d",476916,6,279505,"Alliance",0,false,"jagged orcish sword",{{11682,"Horde Grunt"}},0},
        {"Slowing the Orc Advance",331,"55155555b1354c4d",476917,4,279507,"Alliance",0,false,"curved orcish dagger",{{11680,"Horde Scout"}},1},
    }},
    [88809]={1447,2,{
        {"Preserving Eldarath",16,"55155555b1354c4d",459134,12,280608,"Alliance",0,false,"eldarath relic",{{6194,"Spitelash Serpent Guard"},{6195,"Spitelash Siren"},{6196,"Spitelash Myrmidon"}},1},
        {"Preserving Eldarath",16,"55155555b1354c4d",459135,1,280610,"Alliance",0,false,"lord sarthiss' head",{{239939,"Lord Sarthiss"}},2},
    }},
    [92470]={2521,2,{
        {"Foul Matriarch",16593,"ffffffffffffffff",464781,1,252665,"",0,false,"head of urs'anah",{{251115,"Urs'anah"}},2},
    }},
    [92550]={2521,3,{
        {"Havoc in the Highlands",16593,"ffffffffffffffff",466245,1,252661,"",0,false,"commander cyclas's head",{{251966,"Commander Cyclas"}},0},
    }},
    [93422]={2482,2,{
        {"Blackthorne Blackout",616,"ffffffffffffffff",472777,1,273772,"",0,false,"blackthorne intelligence",{{264508,"Blackthorne Courier"}},1},
    }},
    [93759]={2482,2,{
        {"The Bounty of Nature",616,"ffffffffffffffff",467337,2,251641,"",0,false,"hyjal venison cut",{{248041,"Hyjal Stag"}},2},
    }},
    [94829]={2548,2,{
        {"What We Lost",16591,"55155555b1354c4d",476247,5,266148,"Alliance",0,false,"farmers' mementos",{{256952,"Twilight Raider"}},1},
    }},
    [94842]={2548,3,{
        {"Unsavory Plant Food",16591,"55155555b1354c4d",469226,4,266157,"Alliance",0,false,"jumbo crawfish shell",{{258588,"Jumbo Crawfish"}},2},
    }},
    [95378]={2482,3,{
        {"The Hydra's Head",616,"ffffffffffffffff",470465,1,273291,"",0,false,"bones of tyaeha darkoath",{{260444,"Tyaeha Darkoath"}},0},
        {"The Hydra's Head",616,"ffffffffffffffff",472569,1,273292,"",0,false,"bones of dazka shadowsleep",{{260443,"Dazka Shadowsleep"}},2},
        {"The Hydra's Head",616,"ffffffffffffffff",472570,1,273290,"",0,false,"bones of frezzlie popwhiz",{{260818,"Frezzlie Popwhiz"}},3},
    }},
    [95427]={2548,2,{
        {"Twilight No More!",16591,"aa2aaaaa4e0ab3b2",470886,1,265750,"Horde",0,false,"chogg's head",{{256899,"Chogg'Zac"}},0},
        {"Twilight No More!",16591,"aa2aaaaa4e0ab3b2",470887,1,265751,"Horde",0,false,"zac's head",{{256899,"Chogg'Zac"}},1},
    }},
    [95562]={2548,2,{
        {"Cut Off the Heads",16591,"55155555b1354c4d",470923,1,265750,"Alliance",0,false,"chogg's head",{{256899,"Chogg'Zac"}},0},
        {"Cut Off the Heads",16591,"55155555b1354c4d",477662,1,265751,"Alliance",0,false,"zac's head",{{256899,"Chogg'Zac"}},1},
    }},
}
-- More exact outdoor world associations for b71346. The authored quest
-- explicitly names the source and disambiguates its outdoor chart, and the
-- creature template independently lists this exact item. Efficient Games,
-- CC BY 4.0 (quest 6870e125d9e7f0b19f3a300e18d5bc9f1edea639;
-- creature 55f4e1a4783898322e18dfaab4ef1c847e7b40d4, see README).
-- Only the existing cursor tooltip and orange ! use this data. This is
-- not a spawn point, a new Rank click, an observation, or a drop chance.
local listedOutdoorAdditional={
    [98]={1431,1,{{"The Legend of Stalvan",10,"ffffffffffffffff",380114,1,3629,"Alliance",0,false,"mistmantle family ring",{{315,"Stalvan Mistmantle",1562}},0}}},
    [169]={1433,1,{{"WANTED: Gath'Ilzogg",44,"ffffffffffffffff",380104,1,3633,"Alliance",0,false,"head of gath'ilzogg",{{334,"Gath'Ilzogg",6050}},0}}},
    [176]={1429,1,{{"WANTED: \"Hogger\"",12,"55155555b1354c4d",380006,1,1931,"Alliance",0,false,"huge gnoll claw",{{448,"Hogger",384}},0}}},
    [180]={1433,1,{{"WANTED: Lieutenant Fangore",44,"ffffffffffffffff",379966,1,3632,"Alliance",0,false,"fangore's paw",{{703,"Lieutenant Fangore",492}},0}}},
    [188]={1434,1,{{"Tiger Mastery",33,"ffffffffffffffff",380309,1,3879,"",0,false,"paw of sin'dall",{{729,"Sin'Dall",471}},0}}},
    [197]={1434,1,{{"Raptor Mastery",33,"ffffffffffffffff",379992,1,3877,"",0,false,"talon of tethis",{{730,"Tethis",8472}},0}}},
    [208]={1434,1,{{"Big Game Hunter",33,"ffffffffffffffff",379965,1,3880,"",0,false,"head of bangalash",{{731,"King Bangalash",616}},0}}},
    [228]={1431,1,{{"Mor'Ladim",10,"ffffffffffffffff",380038,1,3514,"Alliance",0,false,"mor'ladim's skull",{{522,"Mor'Ladim",612}},0}}},
    [249]={1433,1,{{"Morganth",44,"ffffffffffffffff",380994,1,3617,"Alliance",0,false,"pendant of shadow",{{397,"Morganth",3383}},0}}},
    [296]={1437,1,{{"Ormer's Revenge",11,"ffffffffffffffff",380034,1,3638,"Alliance",0,false,"sarltooth's talon",{{1353,"Sarltooth",755}},0}}},
    [304]={1437,1,{{"A Grim Task",11,"ffffffffffffffff",380264,1,3639,"Alliance",0,false,"ear of balgaras",{{1364,"Balgaras the Foul",1398}},0}}},
    [314]={1426,1,{{"Protecting the Herd",1,"ffffffffffffffff",380248,1,3627,"Alliance",0,false,"fang of vagash",{{1388,"Vagash",1050}},0}}},
    [398]={1420,1,{{"WANTED: Maggot Eye",85,"ffffffffffffffff",380308,1,3635,"Horde",0,false,"maggot eye's paw",{{1753,"Maggot Eye",848}},0}}},
    [424]={1421,1,{{"Arugal's Folly",130,"ffffffffffffffff",380536,1,3634,"Horde",0,false,"head of grimson",{{1972,"Grimson the Pale",564}},0}}},
    [425]={1421,1,{{"Ivar the Foul",130,"ffffffffffffffff",380270,1,3621,"Horde",0,false,"ivar's head",{{1971,"Ivar the Foul",1065}},0}}},
    [442]={1421,1,{{"Assault on Fenris Isle",130,"ffffffffffffffff",380147,1,3623,"Horde",0,false,"thule's head",{{1947,"Thule Ravenclaw",4430}},0}}},
    [501]={1424,1,{{"Elixir of Pain",267,"ffffffffffffffff",380622,10,3496,"Horde",0,false,"mountain lion blood",{{2406,"Mountain Lion",1058}},0}}},
    [530]={1421,1,{{"A Husband's Revenge",130,"ffffffffffffffff",381401,1,3613,"Horde",0,false,"valdred's hands",{{2332,"Valdred Moray",3555}},0}}},
    [566]={1416,1,{{"WANTED: Baron Vardus",267,"ffffffffffffffff",380819,1,3626,"Horde",0,false,"head of baron vardus",{{2306,"Baron Vardus",1827}},0}}},
    [571]={1434,1,{{"Mok'thardin's Enchantment",33,"ffffffffffffffff",381284,1,3862,"Horde",0,false,"aged gorilla sinew",{{1557,"Elder Mistvale Gorilla",838}},0}}},
    [572]={1434,1,{{"Mok'thardin's Enchantment",33,"ffffffffffffffff",380458,10,3863,"Horde",0,false,"jungle stalker feather",{{687,"Jungle Stalker",11317}},0}}},
    [575]={1434,1,{{"Supply and Demand",33,"ffffffffffffffff",380490,2,4053,"",0,false,"large river crocolisk skin",{{1150,"River Crocolisk",1039}},0}}},
    [643]={1417,1,{{"Sigil of Arathor",45,"aa2aaaaa4e0ab3b2",380418,1,4458,"Horde",0,false,"sigil of arathor",{{2612,"Lieutenant Valorcall",4141}},0}}},
    [644]={1417,1,{{"Sigil of Trollbane",45,"aa2aaaaa4e0ab3b2",380693,1,4466,"Horde",0,false,"sigil of trollbane",{{2607,"Prince Galen Trollbane",1364}},0}}},
    [652]={1417,1,{{"Breaking the Keystone",45,"ffffffffffffffff",380489,1,4469,"",0,false,"rod of order",{{2611,"Fozruk",1918}},0}}},
    [656]={1417,1,{{"Summoning the Princess",45,"ffffffffffffffff",380463,1,4473,"",0,false,"eldritch shackles",{{2755,"Myzrael",1165}},0}}},
    [680]={1417,1,{{"The Real Threat",45,"ffffffffffffffff",380493,1,4551,"Horde",0,false,"or'kalar's head",{{2773,"Or'Kalar",11568}},0}}},
    [684]={1417,1,{{"WANTED: Marez Cowl",45,"ffffffffffffffff",380607,1,4515,"Alliance",0,false,"marez's head",{{2783,"Marez Cowl",4031}},0}}},
    [762]={1418,1,{{"An Ambassador of Evil",3,"ffffffffffffffff",380975,1,4621,"Alliance",0,false,"ambassador infernus' bracer",{{2745,"Ambassador Infernus",5488}},0}}},
    [782]={1418,1,{{"Broken Alliances",3,"ffffffffffffffff",380706,1,4640,"Horde",0,false,"sign of the earth",{{2944,"Boss Tho'grun",10170}},0}}},
    [806]={1411,1,{{"Dark Storms",14,"ffffffffffffffff",380972,1,4869,"Horde",0,false,"fizzle's claw",{{3203,"Fizzle Darkstorm",7128}},0}}},
    [843]={1413,3,{{"Gann's Reclamation",17,"ffffffffffffffff",380800,1,5006,"Horde",0,false,"khazgorm's journal",{{3392,"Prospector Khazgorm",1400}},2}}},
    [850]={1413,1,{{"Kolkar Leaders",17,"ffffffffffffffff",381010,1,5022,"Horde",0,false,"kodobane's head",{{3394,"Barak Kodobane",4874}},0}}},
    [851]={1413,1,{{"Verog the Dervish",17,"ffffffffffffffff",380795,1,5023,"Horde",0,false,"verog's head",{{3395,"Verog the Dervish",9446}},0}}},
    [852]={1413,1,{{"Hezrul Bloodmark",17,"ffffffffffffffff",380808,1,5025,"Horde",0,false,"hezrul's head",{{3396,"Hezrul Bloodmark",9448}},0}}},
    [861]={1412,1,{{"The Hunter's Way",215,"ffffffffffffffff",380970,4,5203,"Horde",0,false,"flatland prowler claw",{{3566,"Flatland Prowler",1056}},0}}},
    [872]={1413,3,{{"The Disruption Ends",17,"ffffffffffffffff",380878,1,5063,"Horde",0,false,"kreenig snarlsnout's tusk",{{3438,"Kreenig Snarlsnout",6115}},2}}},
    [891]={1413,4,{{"The Guns of Northwatch",17,"aa2aaaaa4e0ab3b2",380867,10,5078,"Horde",0,false,"theramore medal",{{3393,"Captain Fairmount",1855},{3454,"Cannoneer Smythe",1863},{3455,"Cannoneer Whessan",1864}},3}}},
    [901]={1413,1,{{"Samophlange",17,"ffffffffffffffff",380854,1,5089,"Horde",0,false,"console key",{{3471,"Tinkerer Sniggles",7048}},0}}},
    [1035]={1440,1,{{"Fallen Sky Lake",331,"ffffffffffffffff",381097,1,5508,"Alliance",0,false,"fallen moonstone",{{3931,"Shadethicket Oracle",1549}},0}}},
    [3783]={1452,1,{{"Are We There, Yeti?",618,"ffffffffffffffff",380368,10,12366,"",0,false,"thick yeti fur",{{7458,"Ice Thistle Yeti",10579}},0}}},
    [3822]={1428,1,{{"Krom'Grul",46,"ffffffffffffffff",381499,1,11058,"Horde",0,false,"sha'ni's nose-ring",{{8977,"Krom'Grul",11543}},0}}},
    [4809]={1452,1,{{"Chillwind Horns",618,"ffffffffffffffff",382761,8,12444,"",0,false,"uncracked chillwind horn",{{7448,"Chillwind Chimaera",10810}},0}}},
    [5086]={1448,1,{{"Toxic Horrors",618,"ffffffffffffffff",382929,3,12822,"",0,false,"toxic horror droplet",{{7132,"Toxic Horror",5498}},0}}},
    [5147]={1441,1,{{"WANTED: Arnak Grimtotem",400,"aa2aaaaa4e0ab3b2",382278,1,12884,"Horde",0,false,"arnak's hoof",{{10896,"Arnak Grimtotem",10243}},0}}},
    [5741]={1443,1,{{"Sceptre of Light",405,"ffffffffffffffff",382814,1,15750,"",0,false,"sceptre of light",{{13019,"Burning Blade Seer",4707}},0}}},
    [6135]={1423,1,{{"Duskwing, Oh How I Hate Thee...",139,"ffffffffffffffff",383449,1,15850,"Horde",0,false,"patch of duskwing's fur",{{11897,"Duskwing",11829}},0}}},
    [6284]={1442,1,{{"Arachnophobia",406,"aa2aaaaa4e0ab3b2",383862,1,16192,"Horde",0,false,"besseleth's fang",{{11921,"Besseleth",11348}},0}}},
    [6582]={1452,1,{{"The Test of Skulls, Scryer",15,"ffffffffffffffff",382560,1,16869,"Horde",0,false,"the skull of scryer",{{10664,"Scryer",6373}},0}}},
    [6583]={1435,1,{{"The Test of Skulls, Somnus",15,"ffffffffffffffff",382353,1,16870,"Horde",0,false,"the skull of somnus",{{12900,"Somnus",7553}},0}}},
    [6584]={1446,1,{{"The Test of Skulls, Chronalis",15,"ffffffffffffffff",382437,1,16871,"Horde",0,false,"the skull of chronalis",{{8197,"Chronalis",6370}},0}}},
    [6585]={1437,1,{{"The Test of Skulls, Axtroz",15,"ffffffffffffffff",383082,1,16872,"Horde",0,false,"the skull of axtroz",{{12899,"Axtroz",12821}},0}}},
    [7816]={1425,1,{{"Gammerita, Mon!",47,"ffffffffffffffff",384271,1,19023,"Horde",0,false,"katoom's best lure",{{7977,"Gammerita",7114}},0}}},
    [8925]={1428,1,{{"A Portable Power Source",440,"ffffffffffffffff",383880,1,21938,"",0,false,"magma core",{{16043,"Magma Lord Bokk",16021}},0}}},
    [86777]={1447,1,{{"Master Feardred",16,"ffffffffffffffff",457386,1,235334,"",0,false,"feardred's amulet",{{236496,"Master Feardred",2011}},0}}},
    [91883]={2482,1,{{"Spear of the Skylord",616,"ffffffffffffffff",470471,1,268998,"",0,false,"omnuron's spear",{{260826,"Zarrat Wormwing",3218}},0}}},
    [91923]={2482,1,{{"Celastrus the Bitter",616,"ffffffffffffffff",463696,1,282028,"",0,false,"broken frond of celastrus",{{249051,"Celastrus the Bitter",131805}},1}}},
    [92850]={2521,1,{{"The Missing Scholar",16593,"55155555b1354c4d",465692,1,257107,"Alliance",0,false,"shriekling matriarch's head",{{253283,"Shriekling Matriarch",139493}},0}}},
    [92859]={1452,2,{{"Shroud of the Winter Wilds",618,"ffffffffffffffff",477790,5,281242,"",0,false,"winterspring owl feather",{{7455,"Winterspring Owl",6212}},1}}},
    [93430]={1435,1,{{"Taking the Bait Back",8,"ffffffffffffffff",466557,1,258530,"",0,false,"lucky lure",{{757,"Lost One Fisherman",152}},0}}},
    [94533]={2548,1,{{"Snargl's Snout",16591,"aa2aaaaa4e0ab3b2",468852,1,265357,"Horde",0,false,"snargl's snout",{{255906,"Snargl",376}},3}}},
    [94679]={2548,1,{{"Snargl's Snout",16591,"55155555b1354c4d",469083,1,265357,"Alliance",0,false,"snargl's snout",{{255906,"Snargl",376}},3}}},
    [94768]={2548,1,{{"Bring Me His Head",16591,"aa2aaaaa4e0ab3b2",469122,1,265837,"Horde",0,false,"kilgar's head",{{256881,"Overlord Kilgar",139857}},2}}},
    [94890]={2548,1,{{"Bring Me His Head",16591,"55155555b1354c4d",469305,1,265837,"Alliance",0,false,"kilgar's head",{{256881,"Overlord Kilgar",139857}},2}}},
    [95433]={2548,1,{{"Death to the Executioner",16591,"aa2aaaaa4e0ab3b2",470582,1,269351,"Horde",0,false,"executioner's mace",{{256891,"Executioner Morg",145171}},1}}},
    [96108]={2548,1,{{"Poison Tips",16591,"aa2aaaaa4e0ab3b2",472324,4,271776,"Horde",0,false,"glade viper venom",{{263307,"Glade Viper",14557}},0}}},
    [97003]={1413,1,{{"Chol'aruk the Ravener",17,"aa2aaaaa4e0ab3b2",474697,1,276070,"Horde",0,false,"chol'aruk's head",{{267307,"Chol'aruk",145023}},0}}},
    [97005]={1413,1,{{"Chol'aruk the Ravener",17,"55155555b1354c4d",474706,1,276070,"Alliance",0,false,"chol'aruk's head",{{267307,"Chol'aruk",145023}},0}}},
    [97490]={1452,1,{{"Halt the Hail",616,"ffffffffffffffff",476017,1,278091,"",0,false,"hailspite frostmoss",{{269213,"Hailspite",10317}},2}}},
    [98042]={1439,1,{{"It's All Fun and Games Until...",148,"ffffffffffffffff",476778,1,279279,"",0,false,"peerless eye",{{2338,"Twilight Disciple",2873}},0}}},
    -- Fresh native b71346 quest-item flags + exact objective and positive Dec 13
    -- quest-conditioned outdoor source link (Efficient Games, CC BY 4.0;
    -- JIVESCORP/eg-link-output-wowf @ 43c4fad7a951768df74451aa78a1afc411db26d8).
    -- These rows add hover/nameplate evidence only, not Rank portraits, pins,
    -- coordinates, drop chances, or a claim that any creature is always present.
    [189]={1434,1,{{"Bloodscalp Ears",33,"ffffffffffffffff",380124,15,1519,"",0,false,"bloodscalp ear",{{587,"Bloodscalp Warrior",4570}},0}}},
    [289]={1437,3,{{"The Cursed Crew",11,"ffffffffffffffff",379937,1,3619,"Alliance",0,false,"snellig's snuffbox",{{1159,"First Mate Snellig",3512}},2}}},
    [290]={1437,1,{{"Lifting the Curse",11,"ffffffffffffffff",380011,1,2629,"Alliance",0,false,"intrepid strongbox key",{{1160,"Captain Halyndor",3494}},0}}},
    [324]={1437,1,{{"The Lost Ingots",10,"ffffffffffffffff",380252,5,2702,"Alliance",0,false,"lightforge ingot",{{1418,"Bluegill Raider",391}},0}}},
    [471]={1437,1,{{"Apprentice's Duties",11,"ffffffffffffffff",380205,6,3348,"Alliance",0,false,"giant crocolisk skin",{{2089,"Giant Wetlands Crocolisk",925}},0}}},
    [547]={1424,1,{{"Humbert's Sword",267,"ffffffffffffffff",380526,1,3693,"Horde",0,false,"humbert's sword",{{2345,"Dun Garok Rifleman",3761}},0}}},
    [559]={1424,1,{{"Farren's Proof",267,"ffffffffffffffff",381400,10,3716,"Alliance",0,false,"murloc head",{{2376,"Torn Fin Oracle",4920},{2377,"Torn Fin Tidehunter",1079}},0}}},
    [565]={1416,4,{{"Bartolo's Yeti Fur Cloak",267,"ffffffffffffffff",380661,10,3720,"Alliance",0,false,"yeti fur",{{2250,"Mountain Yeti",1050},{2251,"Giant Yeti",6767}},3}}},
    [581]={1434,1,{{"Hunt for Yenniku",33,"ffffffffffffffff",380575,9,3901,"Horde",0,false,"bloodscalp tusk",{{702,"Bloodscalp Scavenger",4571}},0}}},
    [596]={1434,1,{{"Bloody Bone Necklaces",33,"ffffffffffffffff",381597,25,3915,"Horde",0,false,"bloody bone necklace",{{694,"Bloodscalp Axe Thrower",4572},{702,"Bloodscalp Scavenger",4571}},0}}},
    [639]={1417,1,{{"Sigil of Strom",45,"aa2aaaaa4e0ab3b2",380403,1,4440,"Horde",0,false,"sigil of strom",{{2590,"Syndicate Conjuror",4014}},0}}},
    [642]={1417,1,{{"The Princess Trapped",45,"ffffffffffffffff",380567,12,4435,"",0,false,"mote of myzrael",{{2572,"Drywhisker Kobold",2153},{2573,"Drywhisker Surveyor",371},{2574,"Drywhisker Digger",511}},0}}},
    [671]={1417,1,{{"Foul Magics",45,"aa2aaaaa4e0ab3b2",380623,10,4495,"Horde",0,false,"bloodstone amulet",{{2586,"Syndicate Highwayman",3984},{2587,"Syndicate Pathstalker",3982},{2589,"Syndicate Mercenary",3987}},0}}},
    [672]={1417,1,{{"Raising Spirits",45,"aa2aaaaa4e0ab3b2",381087,10,4512,"Horde",0,false,"highland raptor eye",{{2559,"Highland Strider",11316},{2560,"Highland Thrasher",138619}},0}}},
    [673]={1417,1,{{"Foul Magics",45,"aa2aaaaa4e0ab3b2",380469,1,4510,"Horde",0,false,"befouled bloodstone orb",{{2783,"Marez Cowl",4031}},0}}},
    [701]={1417,1,{{"Guile of the Raptor",45,"aa2aaaaa4e0ab3b2",380541,12,4513,"Horde",0,false,"raptor heart",{{2561,"Highland Fleshstalker",961}},0}}},
    [1136]={1416,1,{{"Frostmaw",1638,"ffffffffffffffff",380977,1,5811,"Horde",0,false,"frostmaw's mane",{{4504,"Frostmaw",10579}},0}}},
    [1150]={1441,1,{{"Test of Endurance",400,"ffffffffffffffff",381430,1,5843,"Horde",0,false,"grenka's claw",{{4490,"Grenka Bloodscreech",974}},0}}},
    [1164]={1417,3,{{"To Steal From Thieves",1497,"ffffffffffffffff",380952,1,5831,"Horde",0,false,"fardel's head",{{4479,"Fardel Dabyrie",4021}},2},{"To Steal From Thieves",1497,"ffffffffffffffff",380950,1,5830,"Horde",0,false,"kenata's head",{{4480,"Kenata Dabyrie",4025}},0},{"To Steal From Thieves",1497,"ffffffffffffffff",380951,1,5832,"Horde",0,false,"marcel's head",{{4481,"Marcel Dabyrie",4024}},1}}},
    [5344]={1420,1,{{"The Last Barov",28,"ffffffffffffffff",381662,1,13470,"Alliance",0,false,"head of alexi barov",{{11022,"Alexi Barov",10456}},0}}},
    [5537]={1422,1,{{"Skeletal Fragments",28,"ffffffffffffffff",382734,15,14619,"Alliance",0,false,"skeletal fragments",{{1783,"Skeletal Flayer",733},{1784,"Skeletal Sorcerer",11403}},0}}},
    [79677]={1424,2,{{"A Quick Grocery Run",45,"ffffffffffffffff",446648,1,213526,"",0,false,"hybrid haunch",{{2347,"Wild Gryphon",1149}},0}}},
    [97539]={1417,1,{{"Silky Sutures",45,"aa2aaaaa4e0ab3b2",476080,12,278225,"Horde",0,false,"surgical spidersilk",{{2563,"Plains Creeper",1103},{2565,"Giant Plains Creeper",1104}},1}}},
    [97985]={1441,1,{{"Thundering Hearts",1497,"aa2aaaaa4e0ab3b2",476681,1,279186,"Horde",0,false,"stormheart's still-beating heart",{{270094,"Stormheart",6085}},0}}},
    [98245]={1437,1,{{"Razormaw Needling",11,"55155555b1354c4d",477104,10,280103,"Alliance",0,false,"razormaw incisor",{{1019,"Elder Razormaw",788}},0}}},
    [98283]={1437,2,{{"Carnage",11,"ffffffffffffffff",477866,1,280331,"Alliance",0,false,"malignant rotclaw flesh",{{271334,"Maddened Rotclaw",140708}},1}}},
}
local function listedWorldMixed(qid)
    return listedOutdoorMixed[qid] or listedOutdoorAdditional[qid]
end
local listedMixedCharts={}
for _,p in pairs(listedOutdoorMixed) do listedMixedCharts[p[1]]=true end
for _,p in pairs(listedOutdoorAdditional) do listedMixedCharts[p[1]]=true end
function AT.IsRankQuestListedOutdoorChart(map)
    return pos(map) and (listedOutdoorCharts[map] or listedMixedCharts[map])==true
end
function AT.GetRankQuestWorldListedSource(qid)
    return pos(qid) and (listedOutdoorQuests[qid]~=nil or listedWorldMixed(qid)~=nil)
end
function AT.GetRankQuestWorldListedMulti(qid,list,map)
    local p=pos(qid) and listedWorldMixed(qid)
    if not p or not pos(map) or map~=p[1] or value(IsInInstance)~=false
        or not public(list,"table") or #list~=p[2] then return end
    return p[2]
end
local function rankMixedListedActors(qid,o,list,worldRef)
    local ref=worldRef or pos(qid) and listedOutdoorMixed[qid]
    if not ref or not public(list,"table") or #list~=ref[2] or not public(o,"table")
        or not public(o.type,"string") or o.type~="item" or not public(o.text,"string") or #o.text>190 then return end
    for _,key in ipairs({"isHidden","hidden","isLocked","isAvailable"}) do
        local flag=o[key]
        if not public(flag,"nil") and (not public(flag,"boolean") or flag==(key~="isAvailable")) then return end
    end
    local caption=cleanObjective(o.text:gsub("|Hitem:%d+[^|]*|h%[([^]|]+)%]|h","%1"))
    for _,p in ipairs(ref[3]) do
        if caption==p[10] then
            for _,key in ipairs({"storageIndex","objectiveStorageIndex"}) do
                local slot=o[key]
                if not public(slot,"nil") and (not public(slot,"number") or slot~=p[12]) then return end
            end
            if not exactNativeLootItem(qid,p[6],o,list,p,caption) then return end
            local item=AT.ForeverQuestItemNames and AT.ForeverQuestItemNames[p[6]]
            if not public(item,"string") or normalize(item)~=caption then return end
            local names,ids=rankItemActorNames(p)
            if names then return names,ids,item,o.numFulfilled,p[5],p[6] end
            return
        end
    end
end
function AT.GetRankQuestWorldListedMultiActors(qid,o,list,map)
    if not AT.GetRankQuestWorldListedMulti(qid,list,map) then return end
    -- The Rank portrait can browse a region; the cursor always requires it.
    local extra=listedOutdoorAdditional[qid]
    if extra then
        local Q=C_QuestLog
        if value(Q and Q.IsComplete,qid)~=false then return end
    end
    local names,ids,item,have,need=rankMixedListedActors(qid,o,list,extra)
    return names,ids,item,have,need
end
function AT.GetRankQuestWorldListedActors(qid,o,list,map)
    local ref=pos(qid) and listedOutdoorQuests[qid]
    local p=ref and rankOutdoorItemActors[qid]
    if not p or not pos(map) or map~=ref[1] or value(IsInInstance)~=false
        or not public(o,"table") then return end
    local slot=o.storageIndex
    if not (public(slot,"nil") or public(slot,"number") and slot==ref[2]) then return end
    local names,ids=AT.GetRankQuestOutdoorLootActors(qid,p[6],o,list)
    local item=names and AT.ForeverQuestItemNames and AT.ForeverQuestItemNames[p[6]]
    if public(item,"string") then return names,ids,item,o.numFulfilled,p[5] end
end

function AT.GetRankQuestDungeonLootActors(qid,item,o,list)
    local p=pos(qid) and rankDungeonItemActors[qid]
    if not p or not pos(item) or item~=p[6] or not exactNativeLootItem(qid,item,o,list,p,p[10]) then return end
    if qid==96087 then
        -- An objective with the same item or caption isn't this three-part quest;
        -- only the current third loot criterion can use Balnazzar.
        if #list~=3 then return end
        local head={p[1],p[2],p[3],472147,1,272023}
        local shipment={p[1],p[2],p[3],472148,1,272024}
        local foundHead,foundShipment
        for _,entry in ipairs(list) do
            if entry~=o then
                if not foundHead and matches(entry,qid,head,272023,"headmaster's records")
                    and entry.numFulfilled<=1 and entry.finished==(entry.numFulfilled==1) then
                    foundHead=true
                elseif not foundShipment and (matches(entry,qid,shipment,272024,"grain shipment records")
                    or matches(entry,qid,shipment,272024,"grain shipment orders"))
                    and entry.numFulfilled<=1 and entry.finished==(entry.numFulfilled==1) then
                    foundShipment=true
                else return end
            end
        end
        if not (foundHead and foundShipment) then return end
    elseif #list~=1 or list[1]~=o then return end
    return rankItemActorNames(p)
end

-- These labels are read-only context for the Rank portraits already built
-- from the current native source records, not placement or loot samples.
local rankSourceDungeons={
    [1113]="Scarlet Monastery",[1486]="Wailing Caverns",
    [3911]="Blackrock Depths",[4286]="Blackrock Depths",
    [5212]="Stratholme",[96087]="Stratholme",[97197]="Blackrock Depths",
}
local rankSourceOutdoorAreas={
    [1411]="Durotar",[1418]="Badlands",[1419]="Blasted Lands",[1421]="Silverpine Forest",
    [1433]="Redridge Mountains",[1437]="Wetlands",[1447]="Azshara",[2482]="Mount Hyjal",
    [1416]="Alterac Mountains",[1417]="Arathi Highlands",[1420]="Tirisfal Glades",
    [1424]="Hillsbrad Foothills",[1434]="Stranglethorn Vale",[1435]="Swamp of Sorrows",
    [1440]="Ashenvale",[1443]="Desolace",[1451]="Silithus",
    [2521]="Zephras Isle",[2548]="Riverglades",
}
function AT.HasRankQuestSourceProvenance(qid,item)
    if not pos(qid) or not pos(item) then return end
    local p=rankSourceDungeons[qid] and rankDungeonItemActors[qid]
        or listedOutdoorQuests[qid] and rankOutdoorItemActors[qid]
    if p and p[6]==item then return true end
    local mixed=listedOutdoorMixed[qid]
    for _,entry in ipairs(mixed and mixed[3] or {}) do
        if entry[6]==item then return true end
    end
end
function AT.GetRankQuestSourceProvenance(qid,item,o,list,npc,name)
    if not AT.HasRankQuestSourceProvenance(qid,item) or not pos(npc)
        or not public(name,"string") then return end
    local mixed=listedOutdoorMixed[qid]
    if mixed then
        local Q=C_QuestLog
        if value(Q and Q.IsQuestFlaggedCompleted,qid)~=false then return end
        local _,ids,label,_,_,sourceItem=rankMixedListedActors(qid,o,list)
        local area=rankSourceOutdoorAreas[mixed[1]]
        if area and sourceItem==item and public(ids,"table") and ids[name]==npc
            and public(label,"string") and label~="" and #label<=110 and not label:find("[%c|]") then
            return "Forever-listed source: "..label.."\nOutdoor quest source: "..area
                .."\nListed in this build's quest data. Not a measured drop rate."
        end
        return
    end
    local dungeon=rankSourceDungeons[qid]
    local readers=dungeon and AT.GetRankQuestDungeonLootActors or AT.GetRankQuestOutdoorLootActors
    local _,ids=readers(qid,item,o,list)
    if not public(ids,"table") or ids[name]~=npc then return end
    local label=AT.ForeverQuestItemNames and AT.ForeverQuestItemNames[item]
    if not public(label,"string") or label=="" or #label>110 or label:find("[%c|]") then return end
    local area=dungeon or rankSourceOutdoorAreas[listedOutdoorQuests[qid][1]]
    if area then
        return "Forever-listed source: "..label.."\n"..(dungeon and "Dungeon: " or "Outdoor quest source: ")..area
            .."\nListed in this build's quest data. Not a measured drop rate."
    end
end

function AT.GetRankQuestAuthoredItemPortrait(qid,item,npc,key)
    local p=pos(qid) and (rankDungeonItemActors[qid] or rankOutdoorItemActors[qid])
    if not p or not pos(item) or item~=p[6] then return end
    local build,version=cohortClientBuild()
    if build~=71346 or not public(version,"string") or version~="1.60.1" then return end
    for _,actor in ipairs(p[11]) do
        if actor[1]==npc and normalize(actor[2])==key then return actor[3],npc end
    end
end

function AT.GetRankQuestDirectedHandoff(qid,item,o,list)
    local p=pos(qid) and directedCourierProfiles[qid]
    if not p or not public(list,"table") or #list~=1 or next(list)~=1 or next(list,1)~=nil
        or not exactNativeLootItem(qid,item,o,list,p,p[10],true) then return end
    local itemCount=value(C_Item and C_Item.GetItemCount or GetItemCount,p[6],false,false,false,false)
    local detail=""
    if public(itemCount,"number") and itemCount%1==0 then
        if itemCount>=p[5] then
            detail=" In your bags."
            if p[13]~="" then detail=detail.." "..p[13] end
        elseif itemCount==0 and not o.finished then detail=" Not in your bags." end
    end
    return ("Hand-off: %s · %s.%s"):format(p[11],p[12],detail)
end

function AT.GetRankQuestRecordedDungeonMaterial(qid,item,o,list)
    local p=pos(qid) and profiles[qid]
    if not p or not exactNativeLootItem(qid,item,o,list,p,gearNames[p[6]]) then return end
    local r=groupSources[p[6]]
    return ("Recorded group loot (Forever b71346): %s · %s."):format(r[1],r[2])
end

function AT.GetRankQuestNativeListedObjects(qid,item,o,list)
    local entries=pos(qid) and nativeObjectListings[qid]
    if not entries then return end
    local match
    for _,p in ipairs(entries) do
        if exactNativeLootItem(qid,item,o,list,p,p[10]) then
            if match then return end
            match=p
        end
    end
    if match and not value(AT.GetQuestLootObjectName,qid,match[6],o) then return match[11] end
end

-- Exact authored outdoor source roles in the held quest, using the same
-- native source admission as existing Rank loot text. No spawn, rate, target
-- ID or waypoint is added. Efficient Games Forever b71346 (CC BY 4.0).
do
local outdoorSourceCues={
    [92065]={"Blackmaw Reclamation",16554,"ffffffffffffffff","",{
        {464115,249692,1,"head of varrox bleakhoof",1,2,"Find Varrox Bleakhoof inside Blackmaw Hold; Gatekeeper Rageroar at Ursolan is the hand-in, not the source.",""},
    }},
    [92069]={"Claws That Rend, Tusks that Gore",16554,"ffffffffffffffff","",{
        {464120,249697,1,"claws of the great bear",1,1,"Look for Withermaw in the Blackmaw's former home; the claws are separate from Bonesnout's tusks.",""},
        {464239,249696,1,"tusks of the unbroken",1,0,"Look for Bonesnout the Unbroken in the Blackmaw's former home; the tusks are separate from Withermaw's claws.",""},
    }},
    [92466]={"Call of Earth",16593,"ffffffffffffffff","",{
        {464775,251924,1,"signet of akir",1,0,"Recover the signet from Al'Aketh Converts at the standing stones east of Windshaper Boro.",""},
    }},
    [92533]={"Twisted Tools",616,"ffffffffffffffff","",{
        {473074,273832,1,"wicked ritualist's kris",1,2,"Look for the Wicked Ritualist's Kris on Blackthorne Cultists. The staff has separate listed sources.",""},
        {473075,273828,1,"recoiling gnarlybark staff",1,3,"Blackthorne Adepts or Blackthorne Priests are listed staff sources. The ritual kris is a separate Cultist item.",""},
    }},
    [93422]={"Blackthorne Blackout",616,"ffffffffffffffff","",{
        {472776,264508,1,"blackthorne courier slain",0,0,"",""},
        {472777,273772,1,"blackthorne intelligence",1,1,"The Blackthorne Courier moves between camps. Defeating her and looting the intelligence are separate steps.","The courier kill is credited. Loot her Blackthorne Intelligence separately."},
    }},
    [94680]={"Twilight Missives",16591,"aa2aaaaa4e0ab3b2","Horde",{
        {469086,265745,3,"twilight missive",1,2,"Collect the missives from Twilight Shadowmancers in Sunnyglade; return them to Tran'gul in Rog'mar.",""},
    }},
    [94881]={"Curious Trinkets",16591,"55155555b1354c4d","Alliance",{
        {469295,266425,25,"twilight charm",1,0,"Both Twilight Shadowmancers and Twilight Neophytes in Sunnyglade are named charm sources.",""},
    }},
    [95254]={"WANTED: Trapclaw",16591,"ffffffffffffffff","",{
        {470193,268586,1,"trapclaw's pincer",1,1,"Look for Trapclaw under the docks for the pincer.",""},
    }},
    [95494]={"Bruised Pride and Lion Hides",17,"aa2aaaaa4e0ab3b2","Horde",{
        {470742,269715,6,"savannah lion hide",1,1,"Collect hides from Savannah Matriarchs or Savannah Patriarchs in the Barrens.",""},
    }},
    [95991]={"WANTED: Ghostmaw",16591,"55155555b1354c4d","Alliance",{
        {471783,271828,1,"ghostmaw's fang",1,0,"Look for Ghostmaw along the Riverglades rivers. Wheatley at Farholde Keep is the hand-in.",""},
    }},
    [96130]={"Chakuyak",215,"aa2aaaaa4e0ab3b2","Horde",{
        {475474,270302,1,"chakuyak's pelt",1,0,"Look for Chakuyak among the trees west of Stonebull Lake for her pelt.",""},
    }},
    [97223]={"Bloodtalon Matriarch",14,"ffffffffffffffff","",{
        {475459,277128,1,"bloodtalon matriarch eggs",1,1,"Look for the Bloodtalon Matriarch on the isles off the coast; recover her eggs after defeating her.",""},
    }},
    [97985]={"Thundering Hearts",1497,"aa2aaaaa4e0ab3b2","Horde",{
        {476681,279186,1,"stormheart's still-beating heart",1,0,"Look for Stormheart along the canyon edge in Thousand Needles. The quest giver suggests bringing friends.",""},
    }},
    [98326]={"Frosthowl",1,"ffffffffffffffff","",{
        {477401,280426,1,"sack of fish",1,0,"Look for Frosthowl deep inside the Grizzled Den to recover Gretta's Sack of Fish.",""},
    }},
    [99080]={"Drive Them Out",215,"aa2aaaaa4e0ab3b2","Horde",{
        {479334,2967,6,"galak centaur slain",0,0,"",""},
        {479335,2968,4,"galak outrunner slain",0,1,"",""},
        {479372,286075,1,"herak's head",1,2,"Herak the Pillager is the head objective. The centaur and outrunner quotas are separate.",""},
    }},
    [99161]={"Rime's Wrath",1,"55155555b1354c4d","Alliance",{
        {479481,286325,1,"avala's core",1,0,"Recover the core from Avala, the larger elemental that appeared after the rockslide.",""},
    }},
    [99257]={"A Heart of Crystal",16651,"ffffffffffffffff","",{
        {479766,286647,1,"depleted crystal heart",1,0,"Recover the heart from a Decrepit Pylon Protector. Historian Biraxas at the temple of Shen'dralas is the recipient.",""},
    }},

}
local function openSourceRow(q,o,r)
    if not public(o,"table") or not public(o.type,"string") or not public(o.finished,"boolean")
        or not public(o.numRequired,"number") or o.numRequired~=r[3]
        or not public(o.numFulfilled,"number") or o.numFulfilled%1~=0 or o.numFulfilled<0
        or o.numFulfilled>r[3] or o.finished~=(o.numFulfilled==r[3]) then return end
    for _,key in ipairs({"storageIndex","objectiveStorageIndex"}) do
        local slot=o[key]
        if not public(slot,"nil") and (not public(slot,"number") or slot~=r[6]) then return end
    end
    for _,key in ipairs({"isHidden","hidden","isLocked","isAvailable"}) do
        local flag=o[key]
        if not (public(flag,"nil") or public(flag,"boolean") and flag==(key=="isAvailable")) then return end
    end
    if r[5]==1 then return matches(o,q,{nil,nil,nil,r[1],r[3]},r[2],r[4]) end
    if r[5]~=0 or o.type~="monster" and o.type~="kill"
        or not public(o.text,"string") or #o.text>190 or o.text:find("|H",1,true)
        or not nativeActionIdentity(o,fieldRecordFields,r[1])
        or not nativeActionIdentity(o,fieldNPCSubject,r[2])
        or not nativeActionIdentity(o,fieldGenericSubject,r[2])
        or not nativeActionIdentity(o,{"questID","questId"},q) then return end
    for _,family in ipairs(fieldTypedSubjects) do
        if family~=fieldNPCSubject then
            for _,k in ipairs(family) do if not public(o[k],"nil") then return end end
        end
    end
    for _,k in ipairs({"objectiveType","typeID","typeId"}) do
        local v=o[k]
        if not(public(v,"nil") or public(v,"number") and v==0) then return end
    end
    local s=cleanObjective(o.text)
    if s~=r[4] and s~=r[4]:gsub(" slain$","") then return end
    local a,b=o.text:match("(%d+)%s*/%s*(%d+)")
    if a and (tonumber(a)~=o.numFulfilled or tonumber(b)~=o.numRequired) then return end
    return true
end
function AT.GetRankQuestAuthoredOutdoorSourceCue(q,item,objective,list)
    local p=pos(q) and outdoorSourceCues[q]
    if not p or not public(list,"table") or #list~=#p[5] or not public(objective,"table")
        or not public(objective.type,"string") or objective.type~="item" then return end
    local matched,seen,states=nil,{},{}
    for i,r in ipairs(p[5]) do
        local hit
        for _,o in ipairs(list) do
            if openSourceRow(q,o,r) then
                if hit or seen[o] then return end
                hit=o
            end
        end
        if not hit then return end
        seen[hit],states[i]=true,hit.finished
        if hit==objective then matched=r end
    end
    if not matched or matched[5]~=1 or matched[7]=="" then return end
    local qlog=C_QuestLog
    if not qlog or value(qlog.IsFailed,q)~=false or value(qlog.IsQuestDisabledForSession,q)~=false
        or value(qlog.IsQuestFlaggedCompleted,q)~=false or value(qlog.IsComplete,q)~=false then return end
    local native={p[1],p[2],p[3],matched[1],matched[3],matched[2],p[4],0,true}
    if not exactNativeLootItem(q,item,objective,list,native,matched[4]) then return end
    -- This single exact courier has a separately recorded kill goal.
    -- A kill alone does not finish the actual item counter.
    local text=matched[8]~="" and states[1] and matched[8] or matched[7]
    return "Source directions: "..text
end
end

function AT.GetRankQuestNativeListedCreatures(qid,item,o,list)
    local entries=pos(qid) and nativeCreatureListings[qid]
    if not entries then return end
    local match
    for _,p in ipairs(entries) do
        if exactNativeLootItem(qid,item,o,list,p,p[10]) then
            if match then return end
            match=p
        end
    end
    if match then return ("Creature sources listed in Forever b71346: %s."):format(match[11]) end
end
end

exactCurrentTileQuest=function(qid,p)
    local Q=C_QuestLog
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not def or def[3]~=p[2] or def[5]~=p[3] or def[9]~=p[1]
        or value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.GetTitleForQuestID,qid)~=p[1] then return end
    for _,state in ipairs(inactiveTileQuestStates) do
        local read=Q[state]
        if type(read)=="function" then
            local ok,v=pcall(read,qid)
            if not ok or not (public(v,"nil") or public(v,"boolean") and not v
                or public(v,"number") and v==0) then return end
        elseif read~=nil then return end
    end
    local index=value(Q.GetLogIndexForQuestID,qid)
    local info=pos(index) and value(Q.GetInfo,index)
    if not public(info,"table") or not pos(info.questID) or info.questID~=qid then return end
    local complete=info.isComplete
    if not (public(complete,"nil") or public(complete,"boolean") and not complete
        or public(complete,"number") and complete==0) then return end
    local side=value(UnitFactionGroup,"player")
    if (side~="Alliance" and side~="Horde") or p[4]~="" and p[4]~=side then return end
    if p[3]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or value(AT.QuestCatalogRaceAllows,p[3],race,side=="Alliance" and 1 or 2)~=true then return end
    end
    if p[5]~=0 then
        if type(UnitClass)~="function" then return end
        local ok,_,_,class=pcall(UnitClass,"player")
        if not ok or not pos(class) or class~=p[5] then return end
    end
    return Q
end
function AT.GetRankQuestWitnessedTileHint(qid,item)
    local p=pos(qid) and witnessedTileHints[qid]
    if not p or not pos(item) or item~=p[6] or not english() then return end
    local build,version=cohortClientBuild()
    if not build or version~="1.60.1" or p[8][build]~=true then return end
    local Q=exactCurrentTileQuest(qid,p)
    if not Q then return end
    local list=value(Q.GetQuestObjectives,qid)
    if not public(list,"table") or #list<1 or #list>25 then return end
    local seen,pending
    local areas=p[11] and {}
    for i,r in ipairs(p[10]) do
        seen=false
        for _,o in ipairs(list) do
            if not public(o,"table") then return end
            local match=chainTileObjectiveMatches(o,r)
            if match then
                if seen then return end
                seen=true
                if not o.finished then
                    pending=true
                    if areas then areas[#areas+1]=p[11][i] end
                end
            else
                local explicit=public(o.objectiveID,"number") and o.objectiveID==r[1]
                    or public(o.objectiveId,"number") and o.objectiveId==r[1]
                local line=public(o.text,"string") and cleanObjective(o.text)
                line=line and line:gsub("[%.!]+$","")
                if explicit or line and (line==r[5] or r[3]=="monster" and killSubject(line)==r[5]) then return end
            end
        end
        if not seen then return end
    end
    if not pending then return end
    local carried=value(C_Item and C_Item.GetItemCount or GetItemCount,item,false,false,false,false)
    if not pos(carried) then return end
    local spell=C_Item and C_Item.GetItemSpell or GetItemSpell
    if type(spell)~="function" then return end
    local ok,_,cast=pcall(spell,item)
    if not ok or not pos(cast) or cast~=p[7] then return end
    if areas then return p[9].." Remaining: "..table.concat(areas,"; ").."." end
    return p[9]
end
end

-- Staff of the Mountain changes role across three exact Forever b71346
-- native quest templates (Efficient Games, CC BY 4.0). No position,
-- target action, spell range or group-credit inference from aggregate #7386.
do
local staffPhases={
    [90647]={"The Staff of the Mountain",{{480565,267079,1,1,"staff of the mountain"}}},
    [92169]={"Paying Back the Pact",{{480575,7386,10,21,"slay blackthorne pact members"},
        {480576,236501,1,14,"test the staff of the mountain"},{480577,267079,1,1,"staff of the mountain"}}},
    [92833]={"Ve'han's Fall",{{470343,260674,1,0,"ve'han talongrasp"}}},
}
local function exactNativePhaseCounter(qid,o,r)
    if not public(o,"table") or not public(o.type,"string") or o.type=="" or not public(o.finished,"boolean")
        or not public(o.text,"string") or #o.text>180 or not public(o.numRequired,"number") or o.numRequired~=r[3]
        or not public(o.numFulfilled,"number") or o.numFulfilled%1~=0 or o.numFulfilled<0 or o.numFulfilled>r[3]
        or o.finished and o.numFulfilled~=r[3] then return end
    local kind=o.type
    if r[4]==1 and kind~="item" or r[4]==14 and kind~="criteriaTree"
        or r[4]==0 and kind~="monster" and kind~="kill"
        or r[4]==21 and (kind=="item" or kind=="criteriaTree" or kind=="talkTo") then return end
    -- The aggregate caption/count plus the complete exact sibling set
    -- identifies that goal even if the client omits numeric aliases.
    -- Its optional raw subject is opaque and never an NPC or spell ID.
    local subjects=r[4]==1 and fieldItemSubject or r[4]==14 and fieldCriteriaSubject or r[4]==0 and fieldNPCSubject
    if not nativeActionIdentity(o,fieldRecordFields,r[1]) or not nativeActionIdentity(o,fieldGenericSubject,r[2])
        or not nativeActionIdentity(o,{"questID","questId"},qid) then return end
    for _,k in ipairs({"objectiveType","typeID","typeId"}) do
        local kindCode=o[k]
        if not (public(kindCode,"nil") or public(kindCode,"number") and kindCode==r[4]) then return end
    end
    for _,family in ipairs(fieldTypedSubjects) do
        if family==subjects then
            if not nativeActionIdentity(o,family,r[2]) then return end
        else
            for _,k in ipairs(family) do if not public(o[k],"nil") then return end end
        end
    end
    local raw=o.text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    for id in raw:gmatch("|Hitem:(%d+)") do if r[4]~=1 or tonumber(id)~=r[2] then return end end
    local words=cleanObjective(raw:gsub("|Hitem:%d+[^|]*|h%[([^]|]+)%]|h","%1"))
    local caption=words and words:gsub("[%.!]+$","")
    if caption~=r[5] and not (r[4]==0 and caption and killSubject(caption)==r[5]) then return end
    local h1,n1=raw:match("^%s*(%d+)%s*/%s*(%d+)[%s:]+")
    local h2,n2=raw:match("[%s:(](%d+)%s*/%s*(%d+)%)?%s*$")
    if h1 and (tonumber(h1)~=o.numFulfilled or tonumber(n1)~=r[3])
        or h2 and (tonumber(h2)~=o.numFulfilled or tonumber(n2)~=r[3]) then return end
    return o.numFulfilled
end
function AT.GetRankQuestMountainStaffPhase(qid,list)
    local p=pos(qid) and staffPhases[qid]
    if not p or not english() then return end
    local build,version=cohortClientBuild()
    if build~=71346 or not public(version,"string") or version~="1.60.1" then return end
    local side=value(UnitFactionGroup,"player")
    if side~="Alliance" and side~="Horde" then return end
    local q=C_QuestLog
    if not q or value(q.IsOnQuest,qid)~=true or value(q.GetTitleForQuestID,qid)~=p[1] then return end
    local ix=value(q.GetLogIndexForQuestID,qid)
    local info=pos(ix) and value(q.GetInfo,ix)
    if not public(info,"table") or not pos(info.questID) or info.questID~=qid
        or not public(info.title,"string") or info.title~=p[1] then return end
    for _,k in ipairs({"isHeader","isHidden","isFailed","isDisabled"}) do
        local state=info[k]
        if not (public(state,"nil") or public(state,"boolean") and not state) then return end
    end
    for _,name in ipairs({"IsFailed","IsQuestDisabledForSession","ReadyForTurnIn","IsComplete"}) do
        local reader=q[name]
        if not public(reader,"nil") then
            if not public(reader,"function") then return end
            local ok,state=pcall(reader,qid)
            local deliveryFlag=qid==90647 and (name=="ReadyForTurnIn" or name=="IsComplete")
            if not ok or not (public(state,"nil") or public(state,"boolean") and (not state or deliveryFlag)
                or public(state,"number") and (state==0 or deliveryFlag and state==1)) then return end
        end
    end
    local done=info.isComplete
    if not (public(done,"nil") or public(done,"boolean") and (not done or qid==90647)
        or public(done,"number") and (done==0 or qid==90647 and done==1)) then return end
    if type(GetQuestLogSpecialItemInfo)=="function" then
        local ok,link=pcall(GetQuestLogSpecialItemInfo,ix)
        if not ok or not (public(link,"nil") or public(link,"string")
            and tonumber(link:match("^item:(%d+)$") or link:match("|Hitem:(%d+)[:|]"))==267079) then return end
    end
    list=list or value(q.GetQuestObjectives,qid)
    if not public(list,"table") or #list~=#p[2] then return end
    local seen={}
    for index,o in pairs(list) do
        if not pos(index) or index>#p[2] then return end
        local matched
        for i,r in ipairs(p[2]) do
            local count=exactNativePhaseCounter(qid,o,r)
            if count~=nil then
                if seen[i]~=nil or matched then return end
                matched=i
                seen[i]=count
            end
        end
        if not matched then return end
    end
    for i in ipairs(p[2]) do if seen[i]==nil then return end end
    if qid==90647 then
        return "Bring the Staff of the Mountain to Tiala Whitemane at the Summit of Eternity. This is a delivery.",true
    elseif qid==92169 then
        if seen[1]==10 and seen[2]==1 then return nil,true end
        if seen[2]==0 then
            -- Keep the existing initial-test instruction, not a duplicate.
            return nil,false,"Use the Staff of the Mountain on a Blackthorne Pact druid to strip its ward."
        end
        return "Keep using the Staff of the Mountain to strip each remaining Blackthorne Pact druid's ward on Hyjal Summit before defeating them.",
            false,"Strip each remaining Blackthorne Pact druid's ward, then defeat it."
    elseif seen[1]==1 then return nil,true end
    -- Keep the existing exact boss card line; guide the manual Staff
    -- tooltip without duplicating it or creating a targeting button.
    return nil,false,"Dispel Ve'han Talongrasp's protection before fighting him at Nordrassil Lodge."
end
-- Only NQT's optional action is retired. These exact b71346 quest
-- templates and the packaged witnessed uses distinguish each tool's
-- task from the rest of the quest (Efficient Games, CC BY 4.0).
local toolHandoff={
    [88812]={"Reclaiming Ravencrest",16,"55155555b1354c4d","Alliance",0,238449,{
        {459396,207959,1,14,"first power stone"},{459397,207961,1,14,"second power stone"},
        {459398,207963,1,14,"third power stone"},{459140,7885,5,0,"spitelash battlemaster"},
        {459141,7886,5,0,"spitelash enchantress"},
    }},
    [95124]={"Admiral Lamora",16591,"ffffffffffffffff","",0,268520,{
        {470103,268506,1,1,"lamora's loot"},{469875,257861,1,0,"admiral lamora"},
    }},
    [96018]={"Powering the Pylons",16651,"ffffffffffffffff","",0,271882,{
        {471842,263435,1,0,"western pylon repaired"},{471843,263436,1,0,"eastern pylon repaired"},
        {471808,255662,1,1,"mana sieve"},{471848,271882,1,1,"pile of pylon parts"},
    }},
}
function AT.GetRankQuestToolPhaseHandoff(qid,list)
    local p=pos(qid) and toolHandoff[qid]
    if not p or not english() then return end
    local build,version=cohortClientBuild()
    if build~=71346 or version~="1.60.1" then return end
    local Q=exactCurrentTileQuest(qid,p)
    if not Q then return end
    local history=Q.IsQuestFlaggedCompleted
    if not public(history,"nil") then
        if not public(history,"function") then return end
        local ok,paid=pcall(history,qid)
        if not ok or not (public(paid,"nil") or public(paid,"boolean") and not paid) then return end
    end
    local index=value(Q.GetLogIndexForQuestID,qid)
    local info=pos(index) and value(Q.GetInfo,index)
    if not public(info,"table") or not pos(info.questID) or info.questID~=qid
        or not public(info.title,"string") or info.title~=p[1] then return end
    for _,k in ipairs({"isHeader","isHidden","isFailed","isDisabled"}) do
        local flag=info[k]
        if not (public(flag,"nil") or public(flag,"boolean") and not flag) then return end
    end
    -- Revalidate on PreClick too: the visible tile may have been painted
    -- before the objective event. Never require undocumented identity aliases.
    if list==nil then list=value(Q.GetQuestObjectives,qid) end
    local refs=p[7]
    if not public(list,"table") or #list~=#refs then return end
    local matched={}
    for k,o in pairs(list) do
        if not pos(k) or k%1~=0 or k>#refs then return end
        local hit
        for i,r in ipairs(refs) do
            if exactNativePhaseCounter(qid,o,r)~=nil then
                if hit or matched[i]~=nil then return end
                hit=i
                matched[i]=o.finished and 1 or 0
            end
        end
        if not hit then return end
    end
    for i=1,#refs do if matched[i]==nil then return end end
    if qid==88812 and matched[1]==1 and matched[2]==1 and matched[3]==1 then
        if matched[4]==1 and matched[5]==1 then
            return p[6],"The stones and Naga objectives are done. Wait for quest credit before reporting to Commander Truesong."
        elseif matched[4]==1 then
            return p[6],"The stones are done. Defeat the remaining Spitelash Enchantresses near Ravencrest Monument."
        elseif matched[5]==1 then
            return p[6],"The stones are done. Defeat the remaining Spitelash Battlemasters near Ravencrest Monument."
        end
        return p[6],"The stones are done. Defeat the remaining Spitelash Battlemasters and Enchantresses near Ravencrest Monument."
    elseif qid==95124 then
        if matched[1]==1 then return p[6] end
        if matched[2]==1 then
            local n=value(C_Item and C_Item.GetItemCount or GetItemCount,p[6],false,false,false,false)
            if public(n,"number") and n==0 then
                return nil,"No key in your bags. Check Lamora for the key before opening the Admiral's Treasure Chest."
            end
        end
    elseif qid==96018 and matched[1]==1 and matched[2]==1 then
        return p[6]
    end
end

-- Exact dungeon kill records (not escort/rescue or generic monster-shaped
-- interaction counters) in native Forever b71346, Efficient Games CC BY 4.0.
local rankDungeonKillQuotas={
    [5723]={"Testing an Enemy's Strength",2437,"ffffffffffffffff","Horde",0,{{383908,11318,8,0,"ragefire trogg",0},{383909,11319,8,0,"ragefire shaman",1}}},
    [5728]={"Hidden Enemies",2437,"ffffffffffffffff","Horde",0,{{383650,11519,1,0,"bazzalan",0},{383651,11518,1,0,"jergosh the invoker",1}}},
    [1487]={"Deviate Eradication",718,"ffffffffffffffff","",0,{{381389,3636,7,0,"deviate ravager",0},{381390,5755,7,0,"deviate viper",1},{381391,5761,7,0,"deviate shambler",2},{381392,5056,7,0,"deviate dreadfang",3}}},
    [387]={"Quell the Uprising",717,"ffffffffffffffff","Alliance",0,{{380237,1706,10,0,"defias prisoner",0},{380238,1711,8,0,"defias convict",1},{380239,1715,8,0,"defias insurgent",2}}},
    [1048]={"Into The Scarlet Monastery",796,"ffffffffffffffff","Horde",0,{{380978,3977,1,0,"high inquisitor whitemane",0},{380979,3976,1,0,"scarlet commander mograine",1},{380980,3975,1,0,"herod",2},{380981,3974,1,0,"houndmaster loksey",3}}},
    [1053]={"In the Name of the Light",796,"ffffffffffffffff","Alliance",0,{{380892,3977,1,0,"high inquisitor whitemane",0},{380893,3976,1,0,"scarlet commander mograine",1},{380894,3975,1,0,"herod",2},{380895,3974,1,0,"houndmaster loksey",3}}},
    [3636]={"Bring the Light",722,"ffffffffffffffff","Alliance",0,{{382445,7358,1,0,"amnennar the coldbringer",0}}},
    [6626]={"A Host of Evil",722,"ffffffffffffffff","",0,{{382347,7873,8,0,"razorfen battleguard",0},{382349,7872,8,0,"death's head cultist",2}}},
    [3907]={"Disharmony of Fire",1584,"ffffffffffffffff","Horde",0,{{383196,9017,1,0,"lord incendius",0}}},
    [4003]={"The Royal Rescue",1584,"ffffffffffffffff","Horde",0,{{383104,9019,1,0,"emperor dagran thaurissan",0}}},
    [4081]={"KILL ON SIGHT: Dark Iron Dwarves",1584,"ffffffffffffffff","Horde",0,{{381529,8891,15,0,"anvilrage guardsman",0},{381530,8890,10,0,"anvilrage warden",1},{381531,8892,5,0,"anvilrage footman",2}}},
    [4082]={"KILL ON SIGHT: High Ranking Dark Iron Officials",1584,"ffffffffffffffff","Horde",0,{{381020,8894,10,0,"anvilrage medic",0},{381021,8893,10,0,"anvilrage soldier",1},{381022,8895,10,0,"anvilrage officer",2}}},
    [4132]={"Operation: Death to Angerforge",1584,"ffffffffffffffff","Horde",0,{{383598,9033,1,0,"general angerforge",0}}},
    [4263]={"Incendius!",1584,"ffffffffffffffff","Alliance",0,{{383234,9017,1,0,"lord incendius",0}}},
    [4701]={"Put Her Down",1583,"ffffffffffffffff","Alliance",0,{{383204,10220,1,0,"halycon",0}}},
    [4724]={"The Pack Mistress",1583,"ffffffffffffffff","Horde",0,{{383346,10220,1,0,"halycon",0}}},
    [4903]={"Warlord's Command",1583,"ffffffffffffffff","Horde",0,{{383256,9568,1,0,"overlord wyrmthalak",0},{383257,9196,1,0,"highlord omokk",1},{383258,9237,1,0,"war master voone",2}}},
    [5081]={"Maxwell's Mission",1583,"ffffffffffffffff","Alliance",0,{{382810,9237,1,0,"war master voone",0},{382811,9196,1,0,"highlord omokk",1},{382812,9568,1,0,"overlord wyrmthalak",2}}},
    [5102]={"General Drakkisath's Demise",1583,"ffffffffffffffff","Alliance",0,{{382991,10363,1,0,"general drakkisath",0}}},
    [8966]={"The Left Piece of Lord Valthalak's Amulet",1583,"ffffffffffffffff","",0,{{384919,16080,1,0,"mor grayhoof",0}}},
    [8989]={"The Right Piece of Lord Valthalak's Amulet",1583,"ffffffffffffffff","",0,{{384565,16080,1,0,"mor grayhoof",0}}},
    [8995]={"Mea Culpa, Lord Valthalak",1583,"ffffffffffffffff","",0,{{384797,16042,1,0,"lord valthalak",0}}},
    [7461]={"The Madness Within",2557,"ffffffffffffffff","",0,{{381592,11486,1,0,"prince tortheldrin",1}}},
    [8967]={"The Left Piece of Lord Valthalak's Amulet",2557,"ffffffffffffffff","",0,{{384698,16097,1,0,"isalien",0}}},
    [8990]={"The Right Piece of Lord Valthalak's Amulet",2557,"ffffffffffffffff","",0,{{384736,16097,1,0,"isalien",0}}},
    [5251]={"The Archivist",2017,"ffffffffffffffff","",0,{{380141,10811,1,0,"archivist galford",0}}},
    [8968]={"The Left Piece of Lord Valthalak's Amulet",2017,"ffffffffffffffff","",0,{{384405,16102,1,0,"sothos",1}}},
    [8991]={"The Right Piece of Lord Valthalak's Amulet",2017,"ffffffffffffffff","",0,{{384603,16102,1,0,"sothos",1}}},
    [4771]={"Dawn's Gambit",2057,"ffffffffffffffff","",0,{{383626,10432,1,0,"vectus",0}}},
    [5382]={"Doctor Theolen Krastinov, the Butcher",2057,"ffffffffffffffff","",0,{{383384,11261,1,0,"doctor theolen krastinov",0}}},
    [5384]={"Kirtonos the Herald",2057,"ffffffffffffffff","",0,{{383006,10506,1,0,"kirtonos the herald",0}}},
    [5529]={"Plagued Hatchlings",2057,"ffffffffffffffff","",0,{{381751,10678,20,0,"plagued hatchling",0}}},
    [8969]={"The Left Piece of Lord Valthalak's Amulet",2057,"ffffffffffffffff","",0,{{385059,16118,1,0,"kormok",0}}},
    [8992]={"The Right Piece of Lord Valthalak's Amulet",2057,"ffffffffffffffff","",0,{{384630,16118,1,0,"kormok",0}}},
    [92422]={"The Wrath of Rath'mael",16611,"ffffffffffffffff","",0,{{464644,250657,1,0,"rath'mael",1}}},
    [92489]={"Power Overwhelming",16544,"55155555b1354c4d","Alliance",0,{{464816,246016,1,0,"arcanic enigma",0}}},
    [96986]={"The Grave Knight",16544,"aa2aaaaa4e0ab3b2","Horde",0,{{474657,247126,1,0,"atrexis the grave knight",0}}},
    [95791]={"The Saltseer Captain",16550,"ffffffffffffffff","",0,{{471322,260042,1,0,"captain dreadrise",4},{471323,260353,3,0,"saltseer coroner",5}}},
    [96771]={"Vengeance of the Highborne",16842,"55155555b1354c4d","Alliance",0,{{475395,268423,1,0,"zalfan moonshadow",0}}},
}
function AT.IsRankQuestDungeonKillQuotaPending(qid,o,list)
    local p=pos(qid) and rankDungeonKillQuotas[qid]
    if not p or not english() or not public(o,"table") or not public(o.finished,"boolean") or o.finished
        or not pos(o.numRequired) or not public(o.numFulfilled,"number") or o.numFulfilled~=o.numRequired
        or not public(list,"table") or #list<1 or #list>32 then return end
    local build,version=cohortClientBuild()
    if build~=71346 or version~="1.60.1" then return end
    local Q=exactCurrentTileQuest(qid,p)
    if not Q or value(Q.IsQuestFlaggedCompleted,qid)~=false then return end
    local index=value(Q.GetLogIndexForQuestID,qid)
    local info=pos(index) and value(Q.GetInfo,index)
    if not public(info,"table") or not pos(info.questID) or info.questID~=qid
        or not public(info.title,"string") or info.title~=p[1] then return end
    for _,key in ipairs({"isHeader","isHidden","isFailed","isDisabled"}) do
        local flag=info[key]
        if not public(flag,"nil") and (not public(flag,"boolean") or flag) then return end
    end
    local match
    for _,r in ipairs(p[6]) do
        local slot=o.storageIndex
        if (public(slot,"nil") or public(slot,"number") and slot==r[6])
            and exactNativePhaseCounter(qid,o,r)==r[3] then
            if match then return end
            match=r
        end
    end
    if not match then return end
    local found
    for _,l in ipairs(list) do
        if not public(l,"table") then return end
        if l==o then
            if found then return end
            found=true
        elseif exactNativePhaseCounter(qid,l,match)~=nil
            or public(l.objectiveID,"number") and l.objectiveID==match[1]
            or public(l.objectiveId,"number") and l.objectiveId==match[1] then return end
    end
    return found
end

end

function AT.GetRankQuestToolTileHint(qid,item)
    if not AT.db or AT.db.enabled==false or AT.db.questHUDEnabled~=true or AT.db.questHUDCollapsed or not pos(item) then return end
    if item==267079 then
        local _,_,hint=AT.GetRankQuestMountainStaffPhase(qid)
        local n=hint and value(C_Item and C_Item.GetItemCount or GetItemCount,item,false,false,false,false)
        if pos(n) and type(C_Item and C_Item.GetItemSpell or GetItemSpell)=="function" then
            local ok,_,spell=pcall(C_Item and C_Item.GetItemSpell or GetItemSpell,item)
            if ok and pos(spell) and spell==1279523 then return hint end
        end
    end
    local rule,actual,pending=exactToolTilePhase(qid)
    if not rule then return AT.GetRankQuestWitnessedTileHint(qid,item) end
    if actual~=item or not pending then return end
    local count=value(C_Item and C_Item.GetItemCount or GetItemCount,item,false,false,false,false)
    if not pos(count) then return end
    local spell=C_Item and C_Item.GetItemSpell or GetItemSpell
    if type(spell)~="function" then return end
    local ok,_,cast=pcall(spell,item)
    if not ok or not pos(cast) or cast~=rule[1] then return end
    return rule[3]
end

-- Scripted escort/defense quests which have no ordinary native tracker
-- objective. This is the held quest's written goal, not an escort state,
-- encounter start, known route, NPC selector, or completed reward.
do
local exactScriptedEscorts={
    [155]={"The Defias Brotherhood",40,"ffffffffffffffff",1,0,"Stay close to the Defias Traitor and protect him until he shows you the hideout. Then report to Gryan Stoutmantle.",{[71139]=true,[71309]=true,[71346]=true}},
    [219]={"Missing In Action",44,"ffffffffffffffff",1,0,"Protect Corporal Keeshan from the cave back toward Redridge. Stay with him until the escort is credited.",{[71139]=true,[71309]=true,[71346]=true}},
    [435]={"Escorting Erland",130,"ffffffffffffffff",2,0,"Stay with Erland through the wolves until he reaches Deathstalker Rane Yorick.",{[71139]=true,[71309]=true,[71346]=true}},
    [648]={"Rescue OOX-17/TN!",440,"ffffffffffffffff",0,0,"Protect the Tanaris robot OOX-17/TN on its trip to Steamwheedle Port. Report to Oglethorpe Obnoticus in Booty Bay afterward.",{[71139]=true,[71309]=true,[71346]=true}},
    [660]={"Hints of a New Plague?",267,"ffffffffffffffff",1,0,"This is Kinelory’s escort step. Stay with her and protect her until she is back with Quae.",{[71139]=true,[71309]=true,[71346]=true}},
    [665]={"Sunken Treasure",45,"ffffffffffffffff",0,0,"Follow Professor Phizzlethorpe to the cave uphill. Defend him during the ambush while he charges the goggles, then escort him back.",{[71139]=true,[71309]=true,[71346]=true}},
    [836]={"Rescue OOX-09/HL!",47,"ffffffffffffffff",0,0,"Protect the Hinterlands robot OOX-09/HL to the shoreline beyond Overlook Cliff. Report to Oglethorpe in Booty Bay afterward.",{[71139]=true,[71309]=true,[71346]=true}},
    [898]={"Free From the Hold",17,"aa2aaaaa4e0ab3b2",2,0,"Escort Gilthares Firebough out of the hold and back to Captain Brightsun in Ratchet.",{[71139]=true,[71309]=true,[71346]=true}},
    [938]={"Mist",141,"ffffffffffffffff",1,0,"Stay with Mist and protect her on the way to Sentinel Arynia Cloudsbreak at the moonwell near the Oracle Tree.",{[71139]=true,[71309]=true,[71346]=true}},
    [976]={"Supplies to Auberdine",331,"ffffffffffffffff",1,0,"Guard Feero through Ashenvale Forest, then report the safe passage to Delgren the Purifier at Maestra’s Post.",{[71139]=true,[71309]=true,[71346]=true}},
    [994]={"Escape Through Force",148,"ffffffffffffffff",1,0,"Fight beside Volcor until you reach the road and Grimclaw. Once you are out, report to Terenthis in Auberdine.",{[71139]=true,[71309]=true,[71346]=true}},
    [1144]={"Willix the Importer",1717,"ffffffffffffffff",0,0,"Stay with Willix the Importer until he reaches the Razorfen Kraul exit; leave after the escort is credited.",{[71139]=true,[71309]=true,[71346]=true}},
    [1270]={"Stinky's Escape",15,"aa2aaaaa4e0ab3b2",2,0,"Stay with Stinky Ignatz while he searches the swamp for bogbean and gets clear. Then speak to Mebok Mizzyrix in Ratchet.",{[71139]=true,[71309]=true,[71346]=true}},
    [1393]={"Galen's Escape",8,"ffffffffffffffff",0,0,"Escort Galen out of danger first. Then find his camp north of Stonard and open his strongbox.",{[71139]=true,[71309]=true,[71346]=true}},
    [1440]={"Return to Vahlarriel",405,"ffffffffffffffff",0,0,"Escort Dalinda Malem out of Thunder Axe Fortress before returning to Vahlarriel Demonslayer.",{[71139]=true,[71309]=true,[71346]=true}},
    [1651]={"The Tome of Valor",0,"ffffffffffffffff",1,2,"Defend Daphne Stilwell from the Defias attack and keep both of you alive. Speak with Daphne again afterward.",{[71139]=true,[71309]=true,[71346]=true}},
    [2742]={"Rin'ji is Trapped!",47,"ffffffffffffffff",2,0,"Get Rin’ji out of Quel’Danil Lodge first. Then look for his hidden secret at Overlook Cliffs to the east.",{[71139]=true,[71309]=true,[71346]=true}},
    [2767]={"Rescue OOX-22/FE!",357,"ffffffffffffffff",0,0,"Protect the Feralas robot OOX-22/FE to the dock on the Forgotten Coast. Report to Oglethorpe in Booty Bay afterward.",{[71139]=true,[71309]=true,[71346]=true}},
    [2904]={"A Fine Mess",133,"ffffffffffffffff",0,0,"Escort Kernobee to the Clockwerk Run exit in Gnomeregan. Tell Scooty in Booty Bay afterward.",{[71139]=true,[71309]=true,[71346]=true}},
    [3525]={"Extinguishing the Idol",722,"ffffffffffffffff",0,0,"Follow Belnistrasz to the idol in Razorfen Downs. Stay to defend him until his shutdown ritual is done.",{[71139]=true,[71309]=true,[71346]=true}},
    [4245]={"Chasing A-Me 01",490,"ffffffffffffffff",0,0,"Stay with A-Me 01 until the robot reaches Karna Remtravel in Un’Goro Crater.",{[71139]=true,[71309]=true,[71346]=true}},
    [4770]={"Homeward Bound",400,"ffffffffffffffff",2,0,"Escort Pao’ka Swiftmountain out of Highperch, then report to Motega Firemane at Whitereach Post to the east.",{[71139]=true,[71309]=true,[71346]=true}},
    [4904]={"Free at Last",400,"ffffffffffffffff",2,0,"Get Lakota Windsong out of Darkcloud Pinnacle first. Then speak to Thalia Amberhide at Freewind Post.",{[71139]=true,[71309]=true,[71346]=true}},
    [4966]={"Protect Kanati Greycloud",400,"ffffffffffffffff",2,0,"Stay with Kanati Greycloud and fight off the centaur assassins. The goal is keeping Kanati safe through the attack.",{[71139]=true,[71309]=true,[71346]=true}},
    [5203]={"Rescue From Jaedenar",361,"ffffffffffffffff",0,0,"Follow Arko’narin to Lightforge and her equipment before protecting her out of Shadow Hold. Then find Jessir Moonbow in Felwood.",{[71139]=true,[71309]=true,[71346]=true}},
    [5821]={"Bodyguard for Hire",405,"ffffffffffffffff",0,0,"Protect the Gizelton Caravan on the Kolkar village segment, then see Smeed at Scrabblescrew’s Camp.",{[71139]=true,[71309]=true,[71346]=true}},
    [5943]={"Gizelton Caravan",405,"ffffffffffffffff",0,0,"Protect the Gizelton Caravan on the Mannoroc Coven segment, then see Smeed at Scrabblescrew’s Camp.",{[71139]=true,[71309]=true,[71346]=true}},
    [5944]={"In Dreams",28,"ffffffffffffffff",0,0,"Stay with Taelan Fordring as he leaves Hearthglen. Follow the escort instead of going ahead to the hand-in.",{[71139]=true,[71309]=true,[71346]=true}},
    [6132]={"Get Me Out of Here!",405,"ffffffffffffffff",0,0,"Get Melizza Brimbuzzle safely out of the Valley of Spears, then see Hornizz at the camp by the Kodo Graveyard.",{[71139]=true,[71309]=true,[71346]=true}},
    [6482]={"Freedom to Ruul",331,"ffffffffffffffff",2,0,"Escort Ruul to safety first. Then report to Yama Snowhoof at Splintertree Post.",{[71139]=true,[71309]=true,[71346]=true}},
    [6523]={"Protect Kaya",406,"ffffffffffffffff",2,0,"Escort Kaya Flathoof to Camp Aparaje. Report to Makaba Flathoof in southeastern Stonetalon afterward.",{[71139]=true,[71309]=true,[71346]=true}},
    [6544]={"Torek's Assault",331,"ffffffffffffffff",2,0,"Stay with Torek’s raiders during the attack on Silverwing Outpost and Duriel Moonfire. Report to Ertog at Splintertree Post afterward.",{[71139]=true,[71309]=true,[71346]=true}},
    [6641]={"Vorsha the Lasher",331,"ffffffffffffffff",2,0,"Protect Muglash to the brazier, extinguish it, then protect him during the naga attack. Report Vorsha’s defeat to the Warsong Runner.",{[71139]=true,[71309]=true,[71346]=true}},
    [87491]={"Spark of Freedom",11,"55155555b1354c4d",0,0,"Free the captive fire elemental beside the fire pit at Dun Modr, then escort it out to safety.",{[71139]=true,[71309]=true,[71346]=true}},
    [91696]={"Open Season",616,"ffffffffffffffff",0,0,"Let the Barkskin Matriarch lead out of Deadwood Den; stay close and protect her on the way back to Barkskin Burrow.",{[71139]=true,[71309]=true,[71346]=true}},
    [93585]={"This Light of Mine",8,"55155555b1354c4d",1,0,"Stay with Father Tuttle through the dangerous stretch beyond the bridge until he reaches the Harborage.",{[71139]=true,[71309]=true,[71346]=true}},
    [94556]={"Jom-jom's Escape",16591,"aa2aaaaa4e0ab3b2",2,0,"Escort Jom-jom to Clugfist at Bolder’ok. Stay with Jom-jom rather than going to Clugfist first.",{[71139]=true,[71309]=true,[71346]=true}},
    [94969]={"Krol'dok No More!",16842,"55155555b1354c4d",1,0,"Stay with Marcus Tilwell until his Krol’dok escape is credited. Do not leave him behind near the way out.",{[71139]=true,[71309]=true,[71346]=true}},
    [96811]={"Escaping the Shadows",4,"55155555b1354c4d",1,0,"Escort Sergeant Danneth out of the Serpent’s Coil caves and back to Nethergarde Keep.",{[71139]=true,[71309]=true,[71346]=true}},
    [97331]={"Zimmix's Great Escape",33,"ffffffffffffffff",0,0,"Stay with Zimmix Sputterspark until he escapes the Ruins of Zul’Kunda, then inform Wharfmaster Lozgil in Booty Bay.",{[71139]=true,[71309]=true,[71346]=true}},
}
-- Scripted investigations have no native counter; do not infer pins or clicks.
local exactScriptedInvestigations={
    [37]={"Find the Lost Guards",12,"ffffffffffffffff",1,0,"Follow the river north from Guard Thomas. Look for Rolf and Malakai, or evidence of what happened to them.",{[71139]=true,[71309]=true,[71346]=true}},
    [45]={"Discover Rolf's Fate",12,"ffffffffffffffff",1,0,"Follow the webbed footprints east along Stone Cairn Lake to the murloc village. Search the village for signs of Rolf.",{[71139]=true,[71309]=true,[71346]=true}},
    [138]={"Captain Sander's Hidden Treasure",40,"ffffffffffffffff",0,0,"Head east up the Westfall bluffs to the road. Search the old barrel by the ruined chimney for Sander’s next clue.",{[71139]=true,[71309]=true,[71346]=true}},
    [139]={"Captain Sander's Hidden Treasure",40,"ffffffffffffffff",0,0,"From the old barrel, head north to the lone windmill on the sea bluffs. Inspect the empty jug beside the windmill.",{[71139]=true,[71309]=true,[71346]=true}},
    [165]={"The Hermit",10,"ffffffffffffffff",1,0,"Check the old man’s shack overlooking the Raven Hill cemetery rather than searching the graves themselves.",{[71139]=true,[71309]=true,[71346]=true}},
    [472]={"Fall of Dun Modr",11,"ffffffffffffffff",1,0,"Look for Longbraid near Dun Modr, where the regiment retreated after the ambush.",{[71139]=true,[71309]=true,[71346]=true}},
    [729]={"The Absent Minded Prospector",148,"ffffffffffffffff",1,0,"Travel south from Auberdine to check on Prospector Remtravel at the excavation overrun by golems.",{[71139]=true,[71309]=true,[71346]=true}},
    [749]={"The Ravaged Caravan",215,"ffffffffffffffff",2,0,"Inspect the Venture Co. supply crates at the burned caravan on Stonebull Lake’s north shore.",{[71139]=true,[71309]=true,[71346]=true}},
    [752]={"A Humble Task",220,"ffffffffffffffff",2,0,"Check on Chief Hawkwind’s mother at the water well southeast of Camp Narache.",{[71139]=true,[71309]=true,[71346]=true}},
    [1259]={"Lieutenant Paval Reethe",15,"ffffffffffffffff",1,0,"Ask Adjutant Tesoran in Theramore to check the guard records for Lieutenant Paval Reethe.",{[71139]=true,[71309]=true,[71346]=true}},
    [1437]={"Vahlarriel's Search",405,"ffffffffffffffff",0,0,"Look in Desolace for Tyranis and Dalinda Malem’s wagon. Search the wagon itself for evidence of the missing nobles.",{[71139]=true,[71309]=true,[71346]=true}},
    [1643]={"The Tome of Divinity",0,"0000000000000001",1,2,"Find Stephanie Turner in Stormwind’s Trade District. This is the Stormwind chapter of the Tome of Divinity.",{[71139]=true,[71309]=true,[71346]=true}},
    [1647]={"The Tome of Divinity",0,"0000000000000004",1,2,"Find John Turner on Ironforge’s outer ring. This is the Ironforge chapter of the Tome of Divinity.",{[71139]=true,[71309]=true,[71346]=true}},
    [2458]={"Deep Cover",0,"ffffffffffffffff",2,4,"At the Venture Co. tower north of Sludge Fen, fire two flares before approaching Fizzule. Then give the Shattered Hand salute.",{[71139]=true,[71309]=true,[71346]=true}},
    [2721]={"Kirith",4,"ffffffffffffffff",0,0,"Search the cave in the Blasted Lands where Allistarj imprisoned Lieutenant Kirith; look for evidence of what happened to him.",{[71139]=true,[71309]=true,[71346]=true}},
    [2866]={"The Ruins of Solarsal",357,"ffffffffffffffff",1,0,"Scout the Ruins of Solarsal in Feralas and investigate why the Hatecrest naga have moved in.",{[71139]=true,[71309]=true,[71346]=true}},
    [3509]={"The Name of the Beast",16,"ffffffffffffffff",0,0,"Begin along Azshara’s waterline. Find the Temple of Arkkoran and talk to Lord Arkkoroc about the demon’s true name.",{[71139]=true,[71309]=true,[71346]=true}},
    [3844]={"It's a Secret to Everybody",490,"ffffffffffffffff",0,0,"Search the pond water around the wrecked raft in Un’Goro. The clue is to the raft’s owner, not another raft on the shore.",{[71139]=true,[71309]=true,[71346]=true}},
    [4135]={"The Writhing Deep",357,"ffffffffffffffff",1,0,"Follow Raschal’s note to the Writhing Deep, south of the Woodpaw gnoll camps. Search for Raschal or his remains there.",{[71139]=true,[71309]=true,[71346]=true}},
    [4285]={"The Northern Pylon",490,"ffffffffffffffff",0,0,"Search northern Un’Goro Crater for the Northern Crystal Pylon. This is the discovery step, not a crystal-combination task.",{[71139]=true,[71346]=true}},
    [4287]={"The Eastern Pylon",490,"ffffffffffffffff",0,0,"Search eastern Un’Goro Crater for the Eastern Crystal Pylon. This is separate from the north and west discoveries.",{[71139]=true,[71309]=true,[71346]=true}},
    [4288]={"The Western Pylon",490,"ffffffffffffffff",0,0,"Search western Un’Goro Crater for the Western Crystal Pylon. You’re locating it, not combining crystals.",{[71139]=true,[71309]=true,[71346]=true}},
    [5084]={"Falling to Corruption",618,"ffffffffffffffff",0,0,"Search the Deadwood furbolg camp in northern Felwood, just past Timbermaw Hold, for evidence of dealings with Winterfall.",{[71139]=true,[71309]=true,[71346]=true}},
    [5846]={"Of Love and Family",139,"ffffffffffffffff",0,0,"Search Caer Darrow for the artist Renfray or clues about the portrait. This chapter is the search for the painting’s whereabouts.",{[71139]=true,[71309]=true,[71346]=true}},
    [6567]={"The Champion of the Horde",1637,"ffffffffffffffff",2,0,"Look for Rexxar along his roaming route through Desolace between Stonetalon and Feralas; the quest does not name a fixed camp.",{[71139]=true,[71309]=true,[71346]=true}},
    [6609]={"I Got Nothin' Left!",0,"ffffffffffffffff",1,0,"Look for Nat Pagle on an island south of Theramore, rather than in the main town.",{[71139]=true,[71309]=true,[71346]=true}},
    [8307]={"Desert Recipe",0,"ffffffffffffffff",0,0,"Look for instructions on preparing Sandworm Meat at the Twilight’s Hammer camp west of Cenarion Hold.",{[71139]=true,[71309]=true,[71346]=true}},
    [79192]={"Stepping Stones",17,"ffffffffffffffff",0,0,"Follow the note’s lead to the mountains between the Barrens and Desolace. It points to a secluded place to talk.",{[71139]=true,[71309]=true,[71346]=true}},
    [91860]={"A Grim Fate",0,"0000000000000010",2,2,"Investigate the pyre on Fenris Isle’s shore for evidence of the missing Earthen Ring party.",{[71139]=true,[71309]=true,[71346]=true}},
    [91861]={"Into Fenris Keep",0,"0000000000000010",2,2,"Continue north into Fenris Keep and search deeper in the fortress for the missing High Elf. This follows the shoreline investigation.",{[71139]=true,[71309]=true,[71346]=true}},
    [92094]={"Rocket Gnomes",616,"55155555b1354c4d",1,0,"Search Mount Hyjal south of where Wennzut last saw Fenwick drifting under his parachute.",{[71139]=true,[71309]=true,[71346]=true}},
    [95431]={"Rumblings of Discontent",16591,"aa2aaaaa4e0ab3b2",2,0,"Look in the caves west of the current lead for the Bolder’ok warrior who is rallying the ogre dissidents.",{[71139]=true,[71309]=true,[71346]=true}},
    [95772]={"Songblade Search",16732,"ffffffffffffffff",0,0,"Look for Daewyn Songblade at Whelgar’s Excavation Site in the Wetlands, not among the workers back in Loch Modan.",{[71139]=true,[71309]=true,[71346]=true}},
    [96408]={"A Visitor to Dun Morogh",1,"55155555b1354c4d",1,0,"Investigate the campfire on the high eastern hillside overlooking the Gol’Bolar Quarry.",{[71139]=true,[71309]=true,[71346]=true}},
    [96438]={"Battle at the Mannoroc Coven",0,"55155555b1354c4d",1,2,"Investigate the Mannoroc Coven in Desolace for evidence of the battle and who brought holy magic against the warlocks.",{[71139]=true,[71309]=true,[71346]=true}},
    [96830]={"Farsight Guided",616,"ffffffffffffffff",0,0,"Look for the surviving Horde in far northwestern Mount Hyjal, where the farseers’ vision directed the search.",{[71139]=true,[71309]=true,[71346]=true}},
    [97000]={"Grain of Memory",616,"aa2aaaaa4e0ab3b2",2,0,"Search the destroyed Alliance camps in Mount Hyjal for anything left by Lawrence Sawyer, Abigail’s father.",{[71139]=true,[71309]=true,[71346]=true}},
    [97894]={"Business in Auberdine",148,"55155555b1354c4d",1,0,"Check on Gorbold Steelhand at his merchant stall in Auberdine, Darkshore. Look for Gorbold, not his brother Borgus.",{[71139]=true,[71309]=true,[71346]=true}},
    [99046]={"The Lost Runner",141,"55155555b1354c4d",1,0,"Follow the road west toward Oracle Glade and look for Sentinel Eralya Leafshadow along the way.",{[71139]=true,[71309]=true,[71346]=true}},
}
-- Direct English Forever b71346 quest-template instructions (Efficient
-- Games, CC BY 4.0, quest blob 6870e125d9e7f0b19f3a300e18d5bc9f1edea639).
-- An authored scripted goal is not proof an escort/ritual has started,
-- a quest is ready, a door is open, or any route or creature is available.
local authoredB71346={[71346]=true}
local exactNoCounterActions={
    [731]={"The Absent Minded Prospector",148,"ffffffffffffffff",1,0,"Stay with Prospector Remtravel while he searches for the fossil, then report to Archaeologist Hollee in Auberdine.",authoredB71346},
    [863]={"The Escape",17,"ffffffffffffffff",2,0,"Protect Wizzlecrank and the shredder on their way to Sputtervalve in Ratchet.",authoredB71346},
    [1560]={"Tooga's Quest",440,"ffffffffffffffff",0,0,"Lead Tooga to Torta, just south of Steamwheedle Port. Stay with him until the escort is credited.",authoredB71346},
    [4122]={"Grark Lorkrub",1584,"ffffffffffffffff",2,0,"Find Grark Lorkrub in the Burning Steppes and use the Thorium Shackles. Escort him through Blackrock Mountain to Lexlort’s people in the Searing Gorge.",authoredB71346},
    [4491]={"A Little Help From My Friends",490,"ffffffffffffffff",0,0,"Lead Ringo to Spraggle Frock at Marshal’s Refuge. If he faints, use Spraggle’s Canteen to revive him.",authoredB71346},
    [4901]={"Guardians of the Altar",618,"ffffffffffffffff",1,0,"Stay with Ranshalla at the Altar of Elune and light the torches as she recites the incantations. Report to Erelas Ambersky in Rut’theran Village afterward.",authoredB71346},
    [5713]={"One Shot. One Kill.",148,"ffffffffffffffff",1,0,"Defend Sentinel Aynasha while she makes and applies the antidote. Afterward, tell Onaeya at Maestra’s Post what happened.",authoredB71346},
    [6403]={"The Great Masquerade",1519,"ffffffffffffffff",1,0,"Follow and protect Reginald Windsor through Stormwind. If you need to contact Windsor again, speak to Squire Rowe.",authoredB71346},
    [7046]={"The Scepter of Celebras",2100,"ffffffffffffffff",0,0,"Follow Celebras the Redeemed and help while he reunites the rod and diamond. Speak with him once the ritual is finished.",authoredB71346},
    [93572]={"To Serve The Draenei",4,"ffffffffffffffff",0,0,"Protect the draenei refugees while they pass through Kum’isha’s rift. All of the refugees must survive.",authoredB71346},
    [96204]={"The Windshaper's Wrath",0,"0000000000000010",2,2,"Stay with Lumina Windsinger and help her escape Fenris Keep.",authoredB71346},
    [2969]={"Freedom for All Creatures",357,"ffffffffffffffff",1,0,"Use the Bamboo Cage Key at the Grimtotem pen. Protect Kindal Moonweaver and keep at least six Sprite Darters alive.",authoredB71346},
    [3982]={"What Is Going On?",1584,"ffffffffffffffff",2,0,"Stay with Gor’shak in Blackrock Depths and defend him when the guards arrive.",authoredB71346},
    [1098]={"Deathstalkers in Shadowfang",209,"ffffffffffffffff",2,0,"Find Deathstalker Adamant and Deathstalker Vincent inside Shadowfang Keep. Help them if they need it.",authoredB71346},
    [2200]={"Back to Uldaman",1517,"55155555b1354c4d",1,0,"Look for the slain paladin in Uldaman and search for clues about Talvash’s necklace.",authoredB71346},
    [2284]={"Necklace Recovery, Take 2",1517,"ffffffffffffffff",2,0,"Search deep in Uldaman for the paladin’s remains and clues to the ruby, sapphire and topaz.",authoredB71346},
    [3447]={"Secret of the Circle",1417,"ffffffffffffffff",0,0,"Investigate the altar lights and the circle of statues in the Sunken Temple. The lights are the clue to the circle.",authoredB71346},
    [5722]={"Searching for the Lost Satchel",2437,"ffffffffffffffff",2,0,"Find Maur Grimtotem’s remains in Ragefire Chasm and inspect them for his belongings.",authoredB71346},
    [7481]={"Elven Legends",2557,"ffffffffffffffff",2,0,"Search Dire Maul for Telmius Dreamseeker. Report back to Sage Korolusk at Camp Mojache.",authoredB71346},
    [7482]={"Elven Legends",2557,"ffffffffffffffff",1,0,"Search Dire Maul for Telmius Dreamseeker. Report back to Scholar Runethorn at Feathermoon.",authoredB71346},
    [7631]={"Dreadsteed of Xoroth",0,"ffffffffffffffff",0,9,"Read Mor’zul’s instructions first. Complete the summoning ritual, defeat the Xorothian Dreadsteed, then bind its spirit.",authoredB71346},
    [7761]={"Blackhand's Command",1583,"ffffffffffffffff",0,0,"Find the Mark of Drakkisath guarded by General Drakkisath. The mark is required before you can use the Orb of Command.",authoredB71346},
    [7877]={"The Treasure of the Shen'dralar",2557,"ffffffffffffffff",0,0,"Return to the Athenaeum and look for the treasure chest beneath the library stairs.",authoredB71346},
    [2992]={"The Divination",47,"ffffffffffffffff",0,0,"Give Thadius Grimshade room while he performs the divination. Wait for the ritual before moving on.",authoredB71346},
}

local blockedEscortStates={"IsFailed","IsQuestDisabledForSession","IsComplete"}
local function clearEscortStatus(v)
    return public(v,"nil") or public(v,"boolean") and not v or public(v,"number") and v==0
end
local function scriptedFieldHint(qid,list,p,strict)
    if not p or not english() or not public(list,"table") or next(list)~=nil then return end
    local build,version=cohortClientBuild()
    if not public(version,"string") or version~="1.60.1" or not build or not p[7][build] then return end
    local Q=C_QuestLog
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not Q or not def or def[9]~=p[1] or def[3]~=p[2] or def[5]~=p[3]
        or not public(def[10],"table") or next(def[10])~=nil
        or value(Q.IsOnQuest,qid)~=true or value(Q.GetTitleForQuestID,qid)~=p[1] then return end
    local ready=value(Q.ReadyForTurnIn,qid)
    if not (public(ready,"boolean") and not ready or public(ready,"number") and ready==0) then return end
    for _,key in ipairs(blockedEscortStates) do
        local reader=Q[key]
        if type(reader)=="function" then
            local ok,state=pcall(reader,qid)
            if not ok or not clearEscortStatus(state)
                or strict and public(state,"nil") then return end
        elseif strict or reader~=nil then return end
    end
    local index=value(Q.GetLogIndexForQuestID,qid)
    local info=pos(index) and value(Q.GetInfo,index)
    if not public(info,"table") or not pos(info.questID) or info.questID~=qid
        or not public(info.title,"string") or info.title~=p[1] or not clearEscortStatus(info.isComplete) then return end
    if strict then
        local paid=value(Q.IsQuestFlaggedCompleted,qid)
        if not (public(paid,"boolean") and not paid or public(paid,"number") and paid==0) then return end
        for _,key in ipairs({"isHidden","isHeader","isAutoComplete","isBounty","isTask"}) do
            if not clearEscortStatus(info[key]) then return end
        end
    end
    local faction=value(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side or (p[4]~=0 and p[4]~=side) then return end
    if p[3]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or value(AT.QuestCatalogRaceAllows,p[3],race,side)~=true then return end
    end
    if p[5]~=0 then
        if type(UnitClass)~="function" then return end
        local ok,_,_,class=pcall(UnitClass,"player")
        if not ok or not pos(class) or class~=p[5] then return end
    end
    return p[6]
end
function AT.GetRankQuestEscortHint(qid,list)
    return scriptedFieldHint(qid,list,pos(qid) and exactScriptedEscorts[qid])
end
function AT.GetRankQuestScriptedFieldHint(qid,list)
    if not pos(qid) then return end
    local new=exactNoCounterActions[qid]
    if new then return scriptedFieldHint(qid,list,new,true) end
    return scriptedFieldHint(qid,list,exactScriptedEscorts[qid] or exactScriptedInvestigations[qid])
end
end

-- Hunter field lessons are verified against the exact native quest and
-- supplied rod; a possession counter never proves taming.
do
local hunterFieldLessons={
    [6061]={"Taming the Beast","0000000000000020",2,6,15914,0,"Adult Plainstrider","","Yaw Sharpmane in Bloodhoof Village",{[71139]=true,[71309]=true,[71346]=true}},
    [6062]={"Taming the Beast","0000000000000082",2,0,15917,0,"Dire Mottled Boar","near Razor Hill","Thotar in Razor Hill",{[71139]=true,[71309]=true,[71346]=true}},
    [6063]={"Taming the Beast","0000000000000008",1,4,15921,0,"Webwood Lurker","","Dazalar in Dolanaar",{[71139]=true,[71309]=true,[71346]=true}},
    [6064]={"Taming the Beast","0000000000000004",1,3,15911,0,"Large Crag Boar","","Grif Wildheart in Kharanos",{[71139]=true,[71346]=true}},
    [6081]={"Training the Beast","0000000000000082",2,0,0,0,"","","Ormak Grimshot in Orgrimmar",{[71139]=true,[71309]=true}},
    [6082]={"Taming the Beast","0000000000000082",2,0,15920,0,"Armored Scorpid","","Thotar in Razor Hill",{[71139]=true,[71309]=true}},
    [6083]={"Taming the Beast","0000000000000082",2,0,15919,0,"Surf Crawler","off the coast across from Sen’jin Village near the Echo Isles","Thotar in Razor Hill",{[71139]=true,[71309]=true,[71346]=true}},
    [6084]={"Taming the Beast","0000000000000004",1,3,15913,0,"Snow Leopard","southeast of Kharanos","Grif Wildheart in Kharanos",{[71139]=true,[71309]=true,[71346]=true}},
    [6085]={"Taming the Beast","ffffffffffffffff",1,3,15908,0,"Ice Claw Bear","east of Kharanos","Grif Wildheart in Kharanos",{[71139]=true,[71346]=true}},
    [6086]={"Training the Beast","0000000000000004",1,3,0,0,"","","Belia Thundergranite in Ironforge’s Hall of Arms",{[71139]=true,[71309]=true,[71346]=true}},
    [6087]={"Taming the Beast","0000000000000020",2,6,15915,0,"Prairie Stalker","","Yaw Sharpmane in Bloodhoof Village",{[71139]=true,[71309]=true,[71346]=true}},
    [6088]={"Taming the Beast","0000000000000020",2,6,15916,0,"Swoop","","Yaw Sharpmane in Bloodhoof Village",{[71139]=true,[71309]=true,[71346]=true}},
    [6089]={"Training the Beast","0000000000000020",2,6,0,0,"","","Holt Thunderhorn on Hunter Rise in Thunder Bluff",{[71139]=true,[71309]=true,[71346]=true}},
    [6101]={"Taming the Beast","0000000000000008",1,4,15922,0,"Nightsaber Stalker","south of Dolanaar","Dazalar in Dolanaar",{[71139]=true,[71309]=true,[71346]=true}},
    [6102]={"Taming the Beast","0000000000000008",1,4,15923,0,"Strigid Screecher","west of Dolanaar","Dazalar in Dolanaar",{[71139]=true,[71309]=true,[71346]=true}},
    [6103]={"Training the Beast","0000000000000008",1,4,0,0,"","","Jocaste in the Cenarion Enclave in Darnassus",{[71139]=true,[71309]=true,[71346]=true}},
    [94013]={"Taming the Beast","0000000300000000",0,0,264163,0,"Vuldren Alpha","in the Gustberry Lowlands","Quel’ana Quickgale in Valanaar",{[71139]=true,[71346]=true}},
    [94050]={"Training the Beast","0000000300000000",0,0,0,0,"","","Quel’dora Quickgale in Valanaar",{[71139]=true,[71309]=true,[71346]=true}},
    [94792]={"Taming the Beast","55155555b1354c4d",1,0,266158,469141,"Rockhide Boar","","Josephine Carson",{[71139]=true,[71309]=true,[71346]=true}},
    [94793]={"Training the Beast","55155555b1354c4d",1,0,0,0,"","","Isaac Chan in Goldshire",{[71139]=true,[71309]=true,[71346]=true}},
    [94863]={"Taming the Beast","55155555b1354c4d",1,0,266253,469261,"Gray Forest Wolf","","Josephine Carson",{[71139]=true,[71309]=true,[71346]=true}},
    [94864]={"Taming the Beast","55155555b1354c4d",1,0,266254,0,"Young Forest Bear","in Elwynn Forest","Josephine Carson",{[71139]=true,[71309]=true,[71346]=true}},
    [94978]={"Taming the Beast","0000000300000000",0,0,267272,0,"Windsong Crawler","beside a river or lake on Zephras Isle","Quel’ana Quickgale in Valanaar",{[71139]=true,[71309]=true,[71346]=true}},
    [94979]={"Taming the Beast","0000000300000000",0,0,267298,0,"Ornery Galestrider","in the Gustberry Lowlands","Quel’ana Quickgale in Valanaar",{[71139]=true,[71309]=true,[71346]=true}},
}
local function liveTamingRod(row,p)
    if not public(row,"table") or not public(row.type,"string") or row.type~="item"
        or not public(row.text,"string") or #row.text>190
        or not public(row.numRequired,"number") or row.numRequired~=1
        or not public(row.numFulfilled,"number") or (row.numFulfilled~=0 and row.numFulfilled~=1)
        or not public(row.finished,"boolean") or row.finished~=(row.numFulfilled==1) then return end
    if not nativeActionIdentity(row,fieldRecordFields,p[6])
        or not nativeActionIdentity(row,fieldItemSubject,p[5])
        or not nativeActionIdentity(row,fieldGenericSubject,p[5]) then return end
    for _,family in ipairs(fieldTypedSubjects) do
        if family~=fieldItemSubject then
            for _,key in ipairs(family) do if not public(row[key],"nil") then return end end
        end
    end
    for _,key in ipairs({"objectiveType","typeID","typeId"}) do
        if not public(row[key],"nil") and (not public(row[key],"number") or row[key]~=1) then return end
    end
    local text=row.text
    for item in text:gmatch("|Hitem:(%d+)") do if tonumber(item)~=p[5] then return end end
    text=text:gsub("|Hitem:%d+[^|]*|h%[([^]|]+)%]|h","%1")
    if cleanObjective(text)~="taming rod" then return end
    local have,need=text:match("(%d+)%s*/%s*(%d+)")
    if have and (tonumber(have)~=row.numFulfilled or tonumber(need)~=1) then return end
    return row.numFulfilled
end
local function notFinished(state)
    return public(state,"nil") or public(state,"boolean") and not state or public(state,"number") and state==0
end
function AT.GetRankQuestHunterLesson(qid,list)
    local p=pos(qid) and hunterFieldLessons[qid]
    if not p or not english() or not public(list,"table") then return end
    local build,version=cohortClientBuild()
    if not public(version,"string") or version~="1.60.1" or not build or not p[10][build] then return end
    local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not d or d[9]~=p[1] or d[3]~=0 or d[5]~=p[2] or not public(d[10],"table") then return end
    local trackedRod
    if p[6]==0 then
        if next(list)~=nil or next(d[10])~=nil then return end
    else
        if #d[10]~=1 or d[10][1][1]~=2 or d[10][1][2]~=p[5] or d[10][1][3]~=1
            or next(list)~=1 or next(list,1)~=nil then return end
        trackedRod=liveTamingRod(list[1],p)
        if trackedRod==nil or not nativeActionIdentity(list[1],{"questID","questId"},qid) then return end
    end
    local Q=C_QuestLog
    if not Q or value(Q.IsOnQuest,qid)~=true or value(Q.GetTitleForQuestID,qid)~=p[1] then return end
    local ready=value(Q.ReadyForTurnIn,qid)
    if ready~=false and ready~=0 then return end
    for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","IsComplete","IsQuestFlaggedCompleted"}) do
        local reader=Q[key]
        if type(reader)=="function" then
            local ok,state=pcall(reader,qid)
            if not ok or not notFinished(state) then return end
        elseif reader~=nil then return end
    end
    local index=value(Q.GetLogIndexForQuestID,qid)
    local info=pos(index) and value(Q.GetInfo,index)
    if not public(info,"table") or not pos(info.questID) or info.questID~=qid
        or not public(info.title,"string") or info.title~=p[1] or not notFinished(info.isComplete) then return end
    if type(UnitClass)~="function" or type(UnitRace)~="function" then return end
    local ok,_,_,class=pcall(UnitClass,"player")
    if not ok or not pos(class) or class~=3 then return end
    local faction=value(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side or p[3]~=0 and p[3]~=side then return end
    local yes,_,_,race=pcall(UnitRace,"player")
    if not yes or not pos(race) or (race>64 and race~=95 and race~=96)
        or p[4]~=0 and p[4]~=race or value(AT.QuestCatalogRaceAllows,p[2],race,side)~=true then return end
    if p[5]==0 then return "Pet training: speak with "..p[9].." to learn how to train your pet." end
    local find=p[7]..(p[8]~="" and " "..p[8] or "")
    local count=C_Item and C_Item.GetItemCount or GetItemCount
    local carried=value(count,p[5],false,false,false,false)
    local head="This lesson’s Taming Rod is for "..find.."."
    if public(carried,"number") and carried>=0 and carried%1==0 then
        if carried>0 and trackedRod~=0 then head="Use this lesson’s Taming Rod to tame "..find.."."
        elseif carried==0 and trackedRod~=1 then head=head.." The rod isn't in your bags." end
    end
    return head.." After the tame is credited, return the rod to "..p[9].."."
end

end

-- Manual ritual instructions from the exact native Forever quest/criterion.
-- The effect of a placed item, a tame or a summon remains native credit.
do
local classRites={
    [28]={"Trial of the Lake",0,"0000000200000020",11,2,"lake",1,{},{"Search the depths of Lake Elune’ara for a Shrine Bauble. If you’ve already used it at the Shrine of Remulos, speak with Tajarri there.","Use the bauble at the Shrine of Remulos in northwestern Moonglade before it decays, then speak with Tajarri."}},
    [29]={"Trial of the Lake",0,"0000000100000008",11,1,"lake",1,{},{"Search the depths of Lake Elune’ara for a Shrine Bauble. If you’ve already used it at the Shrine of Remulos, speak with Tajarri there.","Use the bauble at the Shrine of Remulos in northwestern Moonglade before it decays, then speak with Tajarri."}},
    [63]={"Call of Water",0,"aa2aaaaa4e0ab3b2",7,2,"brazier",1,{{381514,7812,"item",1,"corrupt manifestation's bracers"},{381515,7811,"item",1,"remaining drops of purest water"}},{"Defeat the Corrupt Manifestation at the shrine on the Silverpine coast, west of the Sepulcher.","Offer the elemental’s bracers with the remaining drops of pure water at the Brazier of Everfount."}},
    [1471]={"The Binding",0,"ffffffffffffffff",9,2,"summon",1,{{381366,5676,"monster",1,"summoned voidwalker"},{381367,6284,"item",1,"runes of summoning"}},{"Use the Runes of Summoning at the circle below Carendin in the Undercity’s Magic Quarter to summon the voidwalker. Subdue it there."}},
    [1474]={"The Binding",0,"ffffffffffffffff",9,2,"summon",1,{{381900,5677,"monster",1,"summoned succubus"},{381901,6286,"item",1,"pure hearts"}},{"Use the Pure Hearts at the circle below Carendin in the Undercity’s Magic Quarter to summon and subdue the succubus."}},
    [1513]={"The Binding",0,"ffffffffffffffff",9,2,"summon",1,{{381465,5677,"monster",1,"summoned succubus"},{381466,6626,"item",1,"dogran's pendant"}},{"Use Dogran’s Pendant at the summoning circle inside Neeru’s tent in Orgrimmar. Subdue the succubus summoned at the circle."}},
    [1517]={"Call of Earth",0,"ffffffffffffffff",7,2,"empty",1,{},{"Follow the Hidden Path southwest to Spirit Rock. Drink the Earth Sapta there, not before you reach the shrine."}},
    [1520]={"Call of Earth",0,"ffffffffffffffff",7,2,"empty",1,{},{"Find Kodo Rock at the shaman shrine east of Camp Narache. Drink the Earth Sapta at the shrine."}},
    [1525]={"Call of Fire",0,"aa2aaaaa4e0ab3b2",7,2,"materials",1,{{381744,5026,"item",1,"fire tar"},{381745,6652,"item",1,"reagent pouch"}},{"Fire Tar: check Razormane spellcasters in the eastern Barrens.","Reagent Pouch: search the Burning Blade cave above the ravines northeast of Razor Hill."}},
    [1526]={"Call of Fire",0,"aa2aaaaa4e0ab3b2",7,2,"brazier",2,{{381493,6653,"item",1,"torch of the dormant flame"},{381494,6655,"item",1,"glowing ember"}},{"Use the Fire Sapta at the shrine in Durotar, then climb to the summit to face the fire manifestation.","Place the Glowing Ember on the brazier atop the Shrine of Eternal Flame in Durotar to light the torch."}},
    [1534]={"Call of Water",0,"aa2aaaaa4e0ab3b2",7,2,"single",1,{{383238,7770,"item",1,"filled blue waterskin"}},{"Fill the blue waterskin at the fountain in the middle of the Ruins of Stardust lake in Ashenvale. Return to Brine."}},
    [1535]={"Call of Water",0,"aa2aaaaa4e0ab3b2",7,2,"single",1,{{381534,7769,"item",1,"filled brown waterskin"}},{"Fill the brown waterskin at the pond below Brine’s hut in the southern Barrens, then return to her."}},
    [1536]={"Call of Water",0,"aa2aaaaa4e0ab3b2",7,2,"single",1,{{381802,7771,"item",1,"filled red waterskin"}},{"Fill the red waterskin at the town-center well in Tarren Mill, not in the nearby river. Return to Brine."}},
    [1739]={"The Binding",0,"ffffffffffffffff",9,1,"summon",1,{{381595,5677,"monster",1,"summoned succubus"},{381596,6913,"item",1,"heartswood core"}},{"Take the Heartswood Core down to the summoning circle in the crypt under the Slaughtered Lamb. Use it there to call and subdue the succubus."}},
    [1795]={"The Binding",0,"ffffffffffffffff",9,0,"summon",1,{{381775,6268,"monster",1,"summoned felhunter"},{381776,6999,"item",1,"tome of the cabal"}},{"Wait for Strahad and his acolytes to finish the greater summoning circle in Ratchet. Read the Tome of the Cabal at that circle to summon the felhunter."}},
    [65597]={"The Binding",0,"ffffffffffffffff",9,2,"summon",1,{{423135,185335,"monster",1,"summoned incubus"},{423136,190181,"item",1,"lovers' hearts"}},{"Place the Lovers’ Hearts at the center of the summoning circle below Carendin in the Undercity, then subdue the incubus."}},
    [65603]={"The Binding",0,"ffffffffffffffff",9,1,"summon",1,{{423142,185335,"monster",1,"summoned incubus"},{423143,190186,"item",1,"wooden figurine"}},{"Place the Wooden Figurine in the middle of the summoning circle in the crypt under the Slaughtered Lamb. Subdue the incubus it summons."}},
    [94374]={"Call of Earth",0,"ffffffffffffffff",7,1,"empty",1,{},{"Take the hidden mountain path north to Spirit Stone, then drink the Earth Sapta at the stone."}},
    [94449]={"Call of Fire",0,"55155555b1354c4d",7,1,"empty",1,{},{"Find Bruegs Kindleborn in the cave above South Gate Outpost, in the far eastern mountains of Dun Morogh."}},
    [94466]={"Call of Fire",0,"ffffffffffffffff",7,1,"materials",1,{{468737,5026,"item",1,"fire tar"},{468738,6652,"item",1,"reagent pouch"}},{"Fire Tar: check Tunnel Rat Geomancers in the northern kobold caves of Loch Modan.","Reagent Pouch: look for Stonesplinter Seers in Loch Modan’s southern hills."}},
    [94467]={"Call of Fire",0,"55155555b1354c4d",7,1,"brazier",2,{{468741,6653,"item",1,"torch of the dormant flame"},{468742,6655,"item",1,"glowing ember"}},{"Use the Fire Sapta at the shrine in Loch Modan, then climb to the peak to face the fire manifestation.","Place the Glowing Ember on the brazier atop the Shrine of Eternal Flame in Loch Modan to light the torch."}},
    [94494]={"Call of Water",0,"55155555b1354c4d",7,1,"empty",1,{},{"Find Norric Lochthane at his burrow hut on the northwest shore of the loch, south of Stonewrought Dam."}},
    [94495]={"Call of Water",0,"55155555b1354c4d",7,1,"empty",1,{},{"Find Hervdana Saegrund in the cave beneath the southern falls in the Wetlands."}},
    [94499]={"Call of Water",0,"55155555b1354c4d",7,1,"single",1,{{468829,265748,"item",1,"full red waterskin"}},{"Fill the red waterskin at the base of Stonewatch Falls in Redridge, near the Nightcrawler Murlocs. Return to Hervdana."}},
    [94500]={"Call of Water",0,"55155555b1354c4d",7,1,"single",1,{{468831,265773,"item",1,"full blue waterskin"}},{"Fill the blue waterskin with lake water around Astranaar. This is not the Ruins of Stardust fountain trial. Return to Hervdana."}},
    [94502]={"Call of Water",0,"55155555b1354c4d",7,1,"brazier",1,{{468836,7812,"item",1,"corrupt manifestation's bracers"},{468837,7811,"item",1,"remaining drops of purest water"}},{"Drink the Water Sapta at Stendel’s Pond outside Moonbrook, then face the corrupted water spirit.","Offer the corruption’s bracers and the remaining drops of pure water at the shrine by Stendel’s Pond."}},
    [94789]={"Call of Air",0,"55155555b1354c4d",7,1,"empty",1,{},{"Look for Veyric Thundervein in the northern hills of Arathi Highlands."}},
    [96243]={"Call of Earth",0,"55155555b1354c4d",7,1,"empty",1,{},{"Find Teo Hammerstorm in Anvilmar, in Coldridge Valley."}},
    [97245]={"Call of Fire",0,"0000000200000000",7,2,"single",1,{{475544,277269,"item",1,"kuramaa's mask"}},{"Knock on the twisted stump on the hill near the Shen’dar Highlands anchor pylon to call Kuramaa. The quest calls for fire to bring down the spirit."}},
    [98517]={"Call of Fire",0,"0000000200000000",7,2,"empty",1,{},{"Return to Zephras Isle and speak with Sessaria Skystride or Aarnor Galestrike to continue the fire rites."}},
}
local function matchRiteCounter(o,r)
    local kind=r[3]
    if not public(o,"table") or not public(o.type,"string")
        or (o.type~=kind and not (kind=="monster" and o.type=="kill"))
        or not public(o.text,"string") or #o.text>190
        or not public(o.finished,"boolean") or not public(o.numRequired,"number") or o.numRequired~=r[4]
        or not public(o.numFulfilled,"number") or o.numFulfilled%1~=0
        or o.numFulfilled<0 or o.numFulfilled>r[4] or o.finished~=(o.numFulfilled==r[4]) then return end
    local family=kind=="item" and fieldItemSubject or fieldNPCSubject
    if not nativeActionIdentity(o,fieldRecordFields,r[1])
        or not nativeActionIdentity(o,fieldGenericSubject,r[2]) or not nativeActionIdentity(o,family,r[2]) then return end
    for _,other in ipairs(fieldTypedSubjects) do
        if other~=family then for _,key in ipairs(other) do if not public(o[key],"nil") then return end end end
    end
    for _,key in ipairs({"objectiveType","typeID","typeId"}) do
        if not public(o[key],"nil") and (not public(o[key],"number") or o[key]~=(kind=="item" and 1 or 0)) then return end
    end
    local raw=o.text
    for item in raw:gmatch("|Hitem:(%d+)") do if kind~="item" or tonumber(item)~=r[2] then return end end
    raw=raw:gsub("|Hitem:%d+[^|]*|h%[([^]|]+)%]|h","%1")
    local label=cleanObjective(raw)
    if kind=="monster" then label=label and (killSubject(label) or label) end
    if label~=r[5] then return end
    local got,need=raw:match("(%d+)%s*/%s*(%d+)")
    if got and (tonumber(got)~=o.numFulfilled or tonumber(need)~=r[4]) then return end
    return o.finished
end
local function admitRiteRows(qid,p,list,catalog)
    local shape=p[8]
    if #shape~=#catalog or #shape~=#list then return end
    local shown={}
    local n=0
    for k,o in pairs(list) do
        if not pos(k) or k>#shape or not public(o,"table") or not nativeActionIdentity(o,{"questID","questId"},qid) then return end
        local at,done
        for i,r in ipairs(shape) do
            local match=matchRiteCounter(o,r)
            if match~=nil then
                if at or shown[i]~=nil then return end
                at,done=i,match
            end
        end
        if not at then return end
        local r=shape[at]
        local exact
        for _,c in ipairs(catalog) do
            local match=c[1]==(r[3]=="item" and 2 or 1) and c[2]==r[2]
            -- The packaged guide marks these particular summons as script
            -- credit (3:0). The pinned native quest still has the exact
            -- creature-shaped criterion checked above, never an inferred actor.
            local scripted=p[6]=="summon" and r[3]=="monster" and c[1]==3 and c[2]==0
            if c[3]==r[4] and (match or scripted) then exact=true;break end
        end
        if not exact then return end
        shown[at]=done
        n=n+1
    end
    if n==#shape then return shown end
end
-- Exact 71619 current Efficient Games quest identities/objective vectors.
-- The earlier 71346 text and manual-rite shapes are reused only when the
-- raw current quest matches every native criterion and catalog field.
-- No entries are inferred for absent current captures. Read-only hints.
local currentClassRites71619={
    [28]={{16,16,0,0,"0000000200000020",4,1.0,0,"Trial of the Lake"},{}},
    [29]={{16,16,0,0,"0000000100000008",4,1.0,0,"Trial of the Lake"},{}},
    [63]={{20,23,0,0,"aa2aaaaa4e0ab3b2",4,1.0,0,"Call of Water"},{{2,7812,1},{2,7811,1}}},
    [1471]={{10,10,0,0,"ffffffffffffffff",4,1.0,0,"The Binding"},{{3,0,1},{2,6284,1}}},
    [1474]={{20,20,0,0,"ffffffffffffffff",5,1.0,0,"The Binding"},{{3,0,1},{2,6286,1}}},
    [1513]={{20,20,0,0,"ffffffffffffffff",4,1.0,0,"The Binding"},{{3,0,1},{2,6626,1}}},
    [1517]={{4,4,0,0,"ffffffffffffffff",4,1.0,0,"Call of Earth"},{}},
    [1520]={{4,4,0,0,"ffffffffffffffff",3,1.0,0,"Call of Earth"},{}},
    [1525]={{10,12,0,0,"aa2aaaaa4e0ab3b2",5,1.0,0,"Call of Fire"},{{2,5026,1},{2,6652,1}}},
    [1526]={{10,13,0,0,"aa2aaaaa4e0ab3b2",6,1.0,0,"Call of Fire"},{{2,6653,1},{2,6655,1}}},
    [1534]={{20,23,0,0,"aa2aaaaa4e0ab3b2",4,1.0,0,"Call of Water"},{{2,7770,1}}},
    [1535]={{20,22,0,0,"aa2aaaaa4e0ab3b2",3,1.0,0,"Call of Water"},{{2,7769,1}}},
    [1536]={{20,22,0,0,"aa2aaaaa4e0ab3b2",4,1.0,0,"Call of Water"},{{2,7771,1}}},
    [1739]={{20,20,0,0,"ffffffffffffffff",4,1.0,0,"The Binding"},{{3,0,1},{2,6913,1}}},
    [1795]={{30,30,0,0,"ffffffffffffffff",5,1.0,0,"The Binding"},{{3,0,1},{2,6999,1}}},
    [65603]={{20,20,0,0,"ffffffffffffffff",4,1.0,0,"The Binding"},{{3,0,1},{2,190186,1}}},
    [94374]={{4,4,0,0,"ffffffffffffffff",4,1.0,0,"Call of Earth"},{}},
    [94466]={{10,14,0,0,"ffffffffffffffff",5,1.0,0,"Call of Fire"},{{2,5026,1},{2,6652,1}}},
    [94467]={{10,14,0,0,"55155555b1354c4d",6,1.0,0,"Call of Fire"},{{2,6653,1},{2,6655,1}}},
    [94494]={{20,20,0,0,"55155555b1354c4d",3,1.0,0,"Call of Water"},{}},
    [94495]={{20,22,0,0,"55155555b1354c4d",2,1.0,0,"Call of Water"},{}},
    [94499]={{20,22,0,0,"55155555b1354c4d",4,1.0,0,"Call of Water"},{{2,265748,1}}},
    [94500]={{20,23,0,0,"55155555b1354c4d",4,1.0,0,"Call of Water"},{{2,265773,1}}},
    [94502]={{20,23,0,0,"55155555b1354c4d",4,1.0,0,"Call of Water"},{{2,7812,1},{2,7811,1}}},
    [96243]={{4,4,0,0,"55155555b1354c4d",3,1.0,0,"Call of Earth"},{}},
    [97245]={{10,10,0,0,"0000000200000000",5,1.0,0,"Call of Fire"},{{2,277269,1}}},
    [98517]={{10,10,0,0,"0000000200000000",3,1.0,0,"Call of Fire"},{}},
}
-- Exact 71139 captures for current QuestV2 IDs absent from the sampled
-- 71619 raw list. Current Forever quest facts independently corroborate
-- identities. These rows still require the exact current live held
-- native objective shape and actor class/faction; no new offer authority.
local retainedClassRites71619={
    [65597]={{20,20,0,0,"ffffffffffffffff",5,1.0,0,"The Binding"},{{3,0,1},{2,190181,1}}},
    [94449]={{10,10,0,0,"55155555b1354c4d",3,1.0,0,"Call of Fire"},{}},
    [94789]={{30,30,0,0,"55155555b1354c4d",5,1.0,0,"Call of Air"},{}},
}
local function currentClassRiteState(qid,allowReady)
    local p=classRites[qid]
    local proof=currentClassRites71619[qid] or retainedClassRites71619[qid]
    if not p or not proof or not english() or value(AT.IsQuestExcluded,qid)==true then return end
    local ok,v,b=pcall(GetBuildInfo)
    if not ok or not public(v,"string") or v~="1.60.1"
        or not (public(b,"number") or public(b,"string")) or tonumber(b)~=71619 then return end
    local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not public(d,"table") then return end
    for i=1,9 do if d[i]~=proof[1][i] then return end end
    if not public(d[10],"table") or #d[10]~=#proof[2] then return end
    for i,r in ipairs(proof[2])do
        local row=d[10][i]
        if not public(row,"table") or #row~=3 then return end
        for j=1,3 do if row[j]~=r[j] then return end end
    end
    local Q=C_QuestLog
    if not Q or value(Q.IsOnQuest,qid)~=true or value(Q.GetTitleForQuestID,qid)~=p[1] then return end
    local ready=value(Q.ReadyForTurnIn,qid)
    local readyNow=ready==true or ready==1
    local open=ready==false or ready==0
    local mapReady=allowReady and (p[6]=="empty" or qid==63 or qid==94502)
    if not open and not (mapReady and readyNow) then return end
    if mapReady then
        local complete=value(Q.IsComplete,qid)
        if readyNow and complete~=true and complete~=1
            or open and complete~=false and complete~=0 then return end
    end
    for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted"})do
        local state=value(Q[key],qid)
        if state~=false and state~=0 then return end
    end
    local indexed=value(Q.GetLogIndexForQuestID,qid)
    local info=pos(indexed) and value(Q.GetInfo,indexed)
    if not public(info,"table") or not public(info.questID,"number") or info.questID~=qid
        or not public(info.title,"string") or info.title~=p[1]
        or not public(info.level,"number") or info.level~=d[2]
        or not public(info.isHeader,"boolean") or info.isHeader~=false
        or not public(info.isHidden,"boolean") or info.isHidden~=false
        or not (public(info.isComplete,"nil") or public(info.isComplete,"boolean") or public(info.isComplete,"number"))
        or not readyNow and (info.isComplete==true or info.isComplete==1) then return end
    if readyNow and info.isComplete~=true and info.isComplete~=1 then return end
    local side=value(UnitFactionGroup,"player")
    side=side=="Alliance" and 1 or side=="Horde" and 2
    if not side or p[5]~=0 and p[5]~=side or type(UnitClass)~="function" or type(UnitRace)~="function" then return end
    local c,_,_,class=pcall(UnitClass,"player")
    local r,_,_,race=pcall(UnitRace,"player")
    if not c or not pos(class) or class~=p[4] or not r or not pos(race)
        or (race>64 and race~=95 and race~=96)
        or value(AT.QuestCatalogRaceAllows,p[3],race,side)~=true then return end
    local list=value(Q.GetQuestObjectives,qid)
    if not public(list,"table") then return end
    local done=admitRiteRows(qid,p,list,d[10])
    if done then
        if readyNow and p[6]=="brazier" then
            for i=1,#p[8] do if done[i]~=true then return end end
        end
        return p,done
    end
end

-- The current map pass can consume this read-only, already native-held
-- state without using an old caption or a catalog offer as authority.
function AT.GetCurrentClassRiteState(qid)
    local p,done=currentClassRiteState(qid)
    if p then return {quest=qid,mode=p[6],phaseIndex=p[7],done=done} end
end

-- Passive current Forever class-ritual sites. Only exact live-held signed
-- identities are admitted; no route geometry or spawn/offer authority.
local riteMapSites71619={
    [1417]={
        {94789,{{0.598,0.276,"turn-in","Veyric Thunderhame · Northern ridge","contact"}}},
    },
    [1411]={
        {1517,{{0.44,0.762,"shrine","Spirit Rock · Earth Sapta ritual area","empty"}}},
        {1525,{{0.526,0.264,"search","Burning Blade cave area · Reagent Pouch","missing2"}}},
        {1526,{{0.387,0.583,"search","Fire shrine summit · Manifestation area","missing2"},{0.39,0.582,"shrine","Brazier of Dormant Flame · Light torch","done2-missing1"}}},
    },
    [1412]={
        {1520,{{0.518,0.802,"shrine","Kodo Rock · Earth Sapta ritual area","empty"}}},
    },
    [1413]={
        {1525,{{0.544,0.246,"search","Razormane spellcaster area · Fire Tar","missing1"}}},
        {1535,{{0.442,0.7689,"shrine","Pond below Brine’s hut · Fill brown waterskin","missing1"}}},
        {1795,{{0.626,0.352,"shrine","Greater Summoning Circle · Wait for Strahad","missing1"}}},
    },
    [1421]={
        {63,{{0.383,0.446,"search","Everfount ritual area · Defeat manifestation","missing1"},{0.383,0.446,"shrine","Brazier of Everfount · Offer bracers and water","done1"}}},
    },
    [1424]={
        {1536,{{0.622,0.208,"shrine","Tarren Mill well · Fill red waterskin","missing1"}}},
    },
    [1426]={
        {94449,{{0.876,0.437,"search","Bruegs Kindleborn cave · Reported contact area","contact"},{0.864,0.473,"search","Mountain path toward Bruegs · Reported approach","contact"}}},
        {94374,{{0.248,0.618,"shrine","Spirit Stone · Earth Sapta ritual area","empty"}}},
        {96243,{{0.287,0.661,"turn-in","Teo Hammerstorm · Anvilmar","contact"}}},
    },
    [1432]={
        {94466,{{0.366,0.251,"search","Northern kobold cave area · Fire Tar","missing1"},{0.279,0.815,"search","Stonesplinter Seer area · Reagent Pouch","missing2"}}},
        {94467,{{0.32,0.644,"search","Fire shrine peak · Manifestation area","missing2"},{0.318,0.645,"shrine","Brazier of Dormant Flame · Light torch","done2-missing1"}}},
        {94494,{{0.418,0.19,"turn-in","Norric Lochthane · Burrow hut","contact"}}},
    },
    [1433]={
        {94499,{{0.749,0.63,"search","Stonewatch Falls · Reported water collection area","missing1"},{0.68,0.61,"search","Stonewatch Falls · Reported water collection area","missing1"}}},
    },
    [1436]={
        {94502,{{0.456,0.599,"search","Stendel’s Pond ritual area · Defeat manifestation","missing1"},{0.456,0.599,"shrine","Forgotten Shrine · Offer bracers and water","done1"}}},
    },
    [1437]={
        {94495,{{0.656,0.764,"turn-in","Hervdana Saegrund · Cave beneath falls","contact"}}},
    },
    [1440]={
        {1534,{{0.336,0.675,"shrine","Ruins of Stardust Fountain · Fill blue waterskin","missing1"}}},
        {94500,{{0.349,0.476,"search","Astranaar · Reported lake water collection area","missing1"}}},
    },
    [1453]={
        {1739,{{0.391,0.844,"shrine","Slaughtered Lamb crypt · Summoning circle","missing1"}}},
        {65603,{{0.391,0.844,"shrine","Slaughtered Lamb crypt · Summoning circle","missing1"}}},
    },
    [1454]={
        {1513,{{0.494,0.5,"shrine","Summoning circle inside Neeru’s tent · Succubus","missing1"}}},
    },
    [1458]={
        {65597,{{0.866,0.271,"shrine","Summoning circle below Carendin · Incubus","missing1"}}},
        {1471,{{0.866,0.271,"shrine","Summoning circle below Carendin · Voidwalker","missing1"}}},
        {1474,{{0.866,0.271,"shrine","Summoning circle below Carendin · Succubus","missing1"}}},
    },
    [2521]={
        {97245,{{0.424,0.688,"shrine","Kuramaa’s Stump · Summoning site","missing1"}}},
        {98517,{{0.5831,0.7851,"turn-in","Sessaria Skystride · Shaman mentor","contact"},{0.435,0.449,"turn-in","Aarnor Galestrike · Shaman mentor","contact"}}},
    },
}
function AT.GetCurrentClassRiteMapMarkers(map)
    local entries=riteMapSites71619[map]
    if not entries then return end
    local inside=value(IsInInstance)
    if inside~=false then return end
    local charts=C_Map and value(C_Map.GetMapInfo,map)
    local types=Enum and Enum.UIMapType
    if not public(charts,"table") or not public(charts.mapID,"number") or charts.mapID~=map
        or not public(charts.mapType,"number") then return end
    -- The three exact stock capital charts may also expose legacy map type
    -- 2. Never give that exception to continents, stitched or other charts.
    local city=map==1453 or map==1454 or map==1458
    if charts.mapType~=(types and types.Zone or 3) and not (city and charts.mapType==2) then return end
    local out={}
    for _,entry in ipairs(entries)do
        local id,points=entry[1],entry[2]
        -- Only the held identity on this chart is evaluated. Capable native
-- contacts and water braziers may be ready without yielding a route.
        local p,done=currentClassRiteState(id,true)
        if p then
            for _,v in ipairs(points)do
                local phase=v[5]
                if phase=="contact" or phase=="empty" or phase=="missing1" and done[1]==false
                    or phase=="missing2" and done[2]==false
                    or phase=="done1" and done[1]==true
                    or phase=="done2-missing1" and done[2]==true and done[1]==false then
                    out[#out+1]={quest=id,map=map,x=v[1],y=v[2],kind=v[3],label=v[4]}
                end
            end
        end
    end
    if #out>0 then return out end
end

local function riteHint(qid,p,done,current)
    local mode,first,second=p[6],p[9][1],p[9][2]
    if mode=="empty" then
        if current and qid==94789 then return "Find Veyric Thunderhame (called Thundervein in the quest log) on the northern ridge of Arathi Highlands." end
        return first
    end
    if mode=="lake" then
        if current and type(AT.GetTrialLakeMapMarkers)=="function" then
            local markers=value(AT.GetTrialLakeMapMarkers,qid,1450)
            local marker=public(markers,"table") and markers[1]
            if not public(marker,"table") then return end
            if marker.kind=="search" then return "Search the depths of Lake Elune’ara for the moving Bauble Container." end
            if marker.kind=="shrine" then return second end
            return
        end
        local count=C_Item and C_Item.GetItemCount or GetItemCount
        local carried=value(count,15877,false,false,false,false)
        return pos(carried) and second or first
    end
    if mode=="brazier" then return done[p[7]] and second or first end
    if mode=="materials" then
        if not done[1] and not done[2] then return first,second end
        if not done[1] then return first end
        if not done[2] then return second end
        return
    end
    if not done[1] then return first end
end

function AT.GetRankQuestNativeClassRite(qid,list)
    local p=pos(qid) and classRites[qid]
    if not p or not english() or not public(list,"table") then return end
    local current,doneCurrent=currentClassRiteState(qid)
    if current then return riteHint(qid,current,doneCurrent,true) end
    local build,version=cohortClientBuild()
    if build~=71346 or not public(version,"string") or version~="1.60.1" then return end
    local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not d or d[9]~=p[1] or d[3]~=p[2] or d[5]~=p[3] or not public(d[10],"table") then return end
    local done=admitRiteRows(qid,p,list,d[10])
    if not done then return end
    local Q=C_QuestLog
    if not Q or value(Q.IsOnQuest,qid)~=true or value(Q.GetTitleForQuestID,qid)~=p[1] then return end
    local ready=value(Q.ReadyForTurnIn,qid)
    if ready~=false and ready~=0 then return end
    local function open(v)
        return public(v,"nil") or public(v,"boolean") and not v or public(v,"number") and v==0
    end
    for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","IsComplete","IsQuestFlaggedCompleted"}) do
        local reader=Q[key]
        if type(reader)=="function" then
            local ok,state=pcall(reader,qid)
            if not ok or not open(state) then return end
        elseif reader~=nil then return end
    end
    local index=value(Q.GetLogIndexForQuestID,qid)
    local info=pos(index) and value(Q.GetInfo,index)
    if not public(info,"table") or not pos(info.questID) or info.questID~=qid
        or not public(info.title,"string") or info.title~=p[1] or not open(info.isComplete) then return end
    local faction=value(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side or p[5]~=0 and p[5]~=side or type(UnitClass)~="function" or type(UnitRace)~="function" then return end
    local ok,_,_,class=pcall(UnitClass,"player")
    if not ok or not pos(class) or class~=p[4] then return end
    local yes,_,_,race=pcall(UnitRace,"player")
    if not yes or not pos(race) or (race>64 and race~=95 and race~=96)
        or value(AT.QuestCatalogRaceAllows,p[3],race,side)~=true then return end
    return riteHint(qid,p,done,false)
end

end

-- Read-only authored scouting/contact instructions from exact native quests.
-- A reported exploration requirement is not a waypoint or known walk.
-- Efficient Games pinned English Forever objectives (CC BY 4.0); see README.
local exactExplorationDirections={
    -- Additional exact current b71346 trigger and criterion actions.
    [62]={"The Fargodeep Mine",12,"ffffffffffffffff","Alliance",{[71346]=true},1,{{385474,44590,nil,19,0,"Scout Fargodeep Mine south of Goldshire, between the Stonefield and Maclure homesteads.",nil}},true,0},
    [578]={"The Stone of the Tides",33,"55155555b1354c4d","Alliance",{[71346]=true},1,{{385482,196,nil,10,1,"Scout the haunted island in Stranglethorn. The report mentions water elementals and a goblin mage; return the findings to Baron Revilgaz in Booty Bay.",nil}},true,0},
    [944]={"The Master's Glaive",148,"ffffffffffffffff","Alliance",{[71346]=true},1,{{385489,223,nil,10,0,"Scout the Master's Glaive in southern Darkshore. Then use the Phial of Scrying to create a bowl and speak to Onu through it.",nil}},true,0},
    [1149]={"Test of Faith",400,"ffffffffffffffff","",{[71346]=true},1,{{385491,246,nil,10,1,"For the quest trial, leap from the planks overlooking Thousand Needles.",nil}},true,0},
    [1448]={"In Search of The Temple",1519,"ffffffffffffffff","Alliance",{[71346]=true},1,{{385492,362,nil,10,1,"Search for the Temple of Atal'Hakkar in the Swamp of Sorrows before reporting to Brohann Caskbelly in Stormwind.",nil}},true,0},
    [1658]={"Crashing the Wickerman Festival",0,"ffffffffffffffff","Alliance",{[71346]=true},1,{{385504,3991,nil,10,1,"Scout the Wickerman Festival in Tirisfal Glades, mind the festival guards, then report to Sergeant Hartman in Southshore.",nil}},true,0},
    [1719]={"The Affray",0,"ffffffffffffffff","",{[71346]=true},2,{{385495,522,nil,10,1,"Step on the grate in the center of the crowd on Fray Island. Twiggy Flathead will send challengers before Big Will.",nil}},true,1},
    [4811]={"The Red Crystal",148,"ffffffffffffffff","Alliance",{[71346]=true},1,{{385519,2486,nil,10,1,"Look east of Auberdine along Darkshore's mountain wall for the large red crystal where the moonkin gather.",nil}},true,0},
    [6025]={"Unfinished Business",28,"ffffffffffffffff","",{[71346]=true},1,{{385496,3366,nil,10,1,"Enter Hearthglen and find a high vantage point that overlooks the town to scout the Scarlet Crusade.",nil}},true,0},
    [9260]={"Investigate the Scourge of Stormwind",0,"55155555b1354c4d","Alliance",{[71346]=true},2,{{385505,4092,nil,10,1,"Investigate the glowing rune circle by the Scourge encampment outside Stormwind. The Dim Necrotic Stones are a separate pickup.",nil}},true,0},
    [9261]={"Investigate the Scourge of Ironforge",0,"55155555b1354c4d","Alliance",{[71346]=true},2,{{385506,4098,nil,10,1,"Investigate the glowing rune circle by the Scourge encampment outside Ironforge. The Dim Necrotic Stones are a separate pickup.",nil}},true,0},
    [9262]={"Investigate the Scourge of Darnassus",0,"55155555b1354c4d","Alliance",{[71346]=true},2,{{385510,4104,nil,10,1,"Investigate the glowing rune circle by the Scourge encampment outside Darnassus. The Dim Necrotic Stones are a separate pickup.",nil}},true,0},
    [92474]={"Falling With Style",16593,"0000000300000000","",{[71346]=true},1,{{471661,224937,nil,14,1,"Jump from the Thendal Grove watchtower and use Walk on Air as you fall.",nil}},true,0},
    [99108]={"Sparring Match",215,"aa2aaaaa4e0ab3b2","Horde",{[71346]=true},1,{{479385,234591,"player duels won or novice warriors defeated",14,1,"Win three player duels or defeat three Novice Warriors in the training arena. Either is a way to finish Tang Stonehoof's task.",3}},true,0},
    [25]={"Stonetalon Standstill",331,"ffffffffffffffff","Horde",{[71139]=true,[71309]=true,[71346]=true},2,{{385521,2926,nil,10,1,"Scout the lakeside gazebo overlooking the Alliance outpost on Mystral Lake, southwest of Splintertree Post."}}},
    [76]={"The Jasperlode Mine",12,"ffffffffffffffff","Alliance",{[71139]=true,[71309]=true,[71346]=true},1,{{385473,87,nil,10,1,"Follow the road east to the Tower of Azora, then head north into the foothills to reach Jasperlode Mine."}}},
    [201]={"Investigate the Camp",33,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},1,{{385476,98,nil,10,1,"Find the hunters’ camp upstream of the Venture Company mining camp on Lake Nazferiti."}}},
    [273]={"Resupplying the Excavation",38,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},1,{{385478,45628,nil,19,0,"Look for Huldar along the road south from town around the loch, or at the excavation if they have arrived."}}},
    [287]={"Frostmane Hold",1,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},2,{{385475,97,nil,10,1,"Head north from Kharanos to the bridge, follow the frozen river west to Iceflow Lake, then look southwest of Brewnall Village."}}},
    [437]={"The Dead Fields",130,"ffffffffffffffff","Horde",{[71139]=true,[71309]=true,[71346]=true},2,{{385479,173,nil,10,1,"Look for the rot hides at the old Dead Fields farm in northern Silverpine. If Nightlash is absent, defeat rot hides until she appears."}}},
    [455]={"The Algaz Gauntlet",11,"ffffffffffffffff","Alliance",{[71139]=true,[71309]=true,[71346]=true},3,{{385480,175,nil,10,1,"Pass through Dun Algaz into the Wetlands. After scouting and fighting the orcs, continue north and take the west fork for Menethil Harbor."}}},
    [503]={"Gol'dir",267,"ffffffffffffffff","Horde",{[71139]=true,[71309]=true,[71346]=true},2,{{385481,178,nil,10,1,"Search the large Syndicate base toward Alterac Mountains for Gol’dir, then help free him."}}},
    [1265]={"The Missing Diplomat",1519,"ffffffffffffffff","Alliance",{[71139]=true,[71309]=true,[71346]=true},1,{{385516,1667,nil,10,1,"Look for Private Hendel at Sentry Point, the first tower outside Theramore. This clue is not in Stormwind."}}},
    [1699]={"The Rethban Gauntlet",0,"ffffffffffffffff","Alliance",{[71309]=true,[71346]=true},1,{{385494,482,nil,10,1,"Find the Rethban Caverns in the foothills north of Lakeshire. After the scripted drink, reach the first fork and return without releasing your spirit."}}},
    [2240]={"The Hidden Chamber",1517,"ffffffffffffffff","Alliance",{[71139]=true,[71309]=true,[71346]=true},1,{{385513,822,nil,10,1,"Read Baelog’s journal on the table for the locked-door instructions, then explore the Chamber of Khaz’mul."}}},
    [2989]={"The Altar of Zul",47,"ffffffffffffffff","Alliance",{[71139]=true,[71346]=true},1,{{385514,1205,nil,10,1,"Scout the top of the Altar of Zul at the western edge of Vilebranch territory."}}},
    [4842]={"Strange Sources",618,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},1,{{385518,2327,nil,10,1,"Travel all the way to southern Winterspring; the darker sky and thick, muggy air signal the area Donova described."}}},
    [5156]={"Verifying the Corruption",361,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},3,{{385517,2206,nil,10,1,"Search the Shatter Scar Vale craters east of the road for fel water. The two infernal counters are separate."}}},
    [92401]={"A Frightened Request",16611,"aa2aaaaa4e0ab3b2","Horde",{[71139]=true,[71309]=true,[71346]=true},1,{{464558,39396,nil,19,0,"Look for Edward at the graveyard in the Ruins of Lordaeron, where he went to search for his son."}}},
    [92914]={"Strange Pylons",16651,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},3,{{465811,39990,"western pylon found",19,0,"Approach the western pylon in Shen’dralas to explore it. This is separate from the eastern and temple pylons."},{465812,39991,"eastern pylon found",19,0,"Approach the eastern pylon in Shen’dralas to explore it. This is separate from the western and temple pylons."},{465813,39992,"temple pylon found",19,0,"Approach the temple pylon in Shen’dralas to explore it. This is separate from the western and eastern pylons."}}},
    [78261]={"The Horn of Xelthos",0,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},2,{{477011,4086,"find veenix",3,1,"Meet Veenix in the Stonetalon Mountains before entering Shadowfang Keep. He can help with the courtyard gate; this job is solo."}}},
    [81764]={"The Mysterious Merchant",0,"55155555b1354c4d","Alliance",{[71139]=true,[71309]=true,[71346]=true},1,{{448779,221575,"travel to theramore and find the mysterious merchant",3,1,"Find the merchant at the Theramore Inn in Dustwallow Marsh, not just anywhere on the island."}}},
    [92514]={"Welcome to Shen'dar Village",16593,"aa2aaaaa4e0ab3b2","Horde",{[71139]=true,[71346]=true},2,{{464991,251902,"speak with illaya amberwind",3,1,"Look near the village center for the Windshaper elder, Illaya Amberwind."},{468024,254089,"speak with the innkeeper",3,1,"Find Coriella Calmbreeze inside the Shen’dar Village inn."}}},
    [92679]={"Blood Tithe",16593,"ffffffffffffffff","",{[71139]=true,[71309]=true,[71346]=true},2,{{465404,252800,"find aamelia windfield",3,1,"Meet Aamelia at the Windfield Orchard in the lowlands west of Valanaar."}}},
}
local function explorationKind(o,typ)
    if not public(o,"table") then return false end
    local k,t=o.type,o.objectiveType
    if not public(k,"string") or not (public(t,"nil") or public(t,"number") and t==typ) then return false end
    if typ==3 then return k=="talk" or k=="talkTo" or k=="monster" and t==3 end
    if typ==14 then return k=="criteriaTree" or k=="criteria" or k=="event" and t==14 end
    if k=="event" or k=="areatrigger" then return true end
    if typ==19 then return k=="areaTriggerEnter" or k=="areaTrigger" end
    return k=="areaTrigger"
end
local function explorationProgressMatches(o,r)
    if not public(o.finished,"boolean") or o.finished then return false end
    local need,have=o.numRequired,o.numFulfilled
    -- The native Sparring Match template is binary, but the stated player
    -- requirement is three. Keep a readable partial counter live if offered.
    if r[7] and public(need,"number") and need==r[7] then
        if not public(have,"number") or have%1~=0 or have<0 or have>=need or not public(o.text,"string")
            or #o.text>190 then return false end
        local observed,total=o.text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):match("(%d+)%s*/%s*(%d+)")
        return not observed or tonumber(observed)==have and tonumber(total)==need
    end
    local needOne=r[5]==1
    if not (public(need,"nil") or public(need,"number") and (need==1 or not needOne and need==0))
        or not (public(have,"nil") or public(have,"number") and have==0) then return false end
    if public(o.text,"string") then
        if #o.text>190 then return false end
        local got,want=o.text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):match("(%d+)%s*/%s*(%d+)")
        if got and (tonumber(got)~=0 or tonumber(want)~=1 and (needOne or tonumber(want)~=0)
            or need~=nil and tonumber(want)~=need) then return false end
    elseif not public(o.text,"nil") then return false end
    return true
end
function AT.GetRankQuestExplorationHint(qid,o,list)
    local p=pos(qid) and exactExplorationDirections[qid]
    if not p or not english() or not public(o,"table") or not public(list,"table") or #list~=p[6] then return end
    local b,v=cohortClientBuild()
    if not public(v,"string") or v~="1.60.1" or not p[5][b] then return end
    local Q=C_QuestLog
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local title=value(Q and Q.GetTitleForQuestID,qid)
    local ready=value(Q and Q.ReadyForTurnIn,qid)
    if not def or def[9]~=p[1] or def[3]~=p[2] or def[5]~=p[3]
        or title~=nil and title~=p[1] or value(Q and Q.IsOnQuest,qid)~=true
        or value(Q and Q.IsFailed,qid)==true or value(Q and Q.IsQuestDisabledForSession,qid)==true
        or value(Q and Q.IsQuestFlaggedCompleted,qid)==true or ready==true or ready==1 then return end
    local side=value(UnitFactionGroup,"player")
    if side~="Alliance" and side~="Horde" or p[4]~="" and p[4]~=side then return end
    if p[3]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
            or value(AT.QuestCatalogRaceAllows,p[3],race,side=="Horde" and 2 or 1)~=true then return end
    end
    if p[8] then
        local logIndex=value(Q and Q.GetLogIndexForQuestID,qid)
        local info=pos(logIndex) and value(Q and Q.GetInfo,logIndex)
        if not public(info,"table") or not pos(info.questID) or info.questID~=qid or not public(info.title,"string") or info.title~=p[1]
            or not (public(info.isHidden,"nil") or public(info.isHidden,"boolean") and not info.isHidden)
            or not nativeActionIdentity(o,{"questID","questId"},qid) then return end
        for _,state in ipairs({"ReadyForTurnIn","IsComplete","IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted"}) do
            local read=Q and Q[state]
            if type(read)=="function" then
                local ok,v=pcall(read,qid)
                if not ok or not (state~="ReadyForTurnIn" and public(v,"nil") or public(v,"boolean") and not v
                    or public(v,"number") and v==0) then return end
            elseif state=="ReadyForTurnIn" or not public(read,"nil") then return end
        end
        if not (public(info.isComplete,"nil") or public(info.isComplete,"boolean") and not info.isComplete
            or public(info.isComplete,"number") and info.isComplete==0) then return end
        if p[9]>0 then
            local ok,_,_,class=pcall(UnitClass,"player")
            if not ok or not pos(class) or class~=p[9] then return end
        end
    end
    local index
    for _,r in ipairs(p[7]) do
        if explorationKind(o,r[4]) and explorationProgressMatches(o,r)
            and (not p[8] or nativeActionIdentity(o,{"typeId","typeID"},r[4])) then
            local requiredCaption=r[3]
            local caption=cleanObjective(o.text)
            if caption then caption=caption:gsub("[%.!]+$","") end
            if not requiredCaption or caption==requiredCaption then
                local subjects=r[4]==3 and fieldNPCSubject or r[4]==14 and fieldCriteriaSubject or fieldAreaSubject
                local recordOK,recordID=nativeActionIdentity(o,fieldRecordFields,r[1])
                local objectOK,objectID=nativeActionIdentity(o,fieldGenericSubject,r[2])
                local typeOK,typedID=nativeActionIdentity(o,subjects,r[2])
                local indistinct=o.type=="event" and public(o.objectiveType,"nil") and (p[8] or not requiredCaption)
                if recordOK and objectOK and typeOK and (not indistinct or recordID or objectID or typedID) then
                    for _,family in ipairs(fieldTypedSubjects) do
                        if family~=subjects then
                            for _,k in ipairs(family) do if not public(o[k],"nil") then return end end
                        end
                    end
                    if index then return end
                    index=r
                end
            end
        end
    end
    if not index then return end
    local count,seen=0,0
    -- Older native templates have no per-objective caption. The exact quest
    -- manifest must have exactly one matching native event with no conflicting
    -- typed IDs; never choose between two mystery events by list position.
    for _,row in ipairs(list) do
        if not public(row,"table") then return end
        local k,t=row.type,row.objectiveType
        if not public(k,"string") or not (public(t,"nil") or public(t,"number")) then return end
        if row==o then seen=seen+1 end
        if explorationKind(row,index[4]) then
            if not index[3] then count=count+1
            else
                local caption=cleanObjective(row.text)
                if caption and caption:gsub("[%.!]+$","")==index[3] then count=count+1 end
            end
        end
    end
    if seen==1 and count==1 then return index[6] end
end

-- The objective subjects are display mounts, not target candidates. Keep this
-- read-only aide separate from mob, loot, route and turn-in proof tables.
-- Pinned 71139/71309/71346 English Forever quest cache; see README (CC BY 4.0).
local mountInspections={
    -- Exact signed, current-context mount previews absent from the original
    -- table. Supported by the specific pinned enUS Forever 71139/71309/71346
    -- quest-cache witnesses (Efficient Games CC BY 4.0); current scope varies.
    [99210]={"An Epic Ride","0000000000000004","Alliance","Dun Morogh",nil,{[71309]=true},1,{{"swift gray ram",479625,276737,0},{"swift brown ram",479626,276779,1},{"swift white ram",479627,276783,2}},true},
    [99211]={"An Epic Ride","0000000000000010","Horde","Tirisfal Glades",nil,{[71139]=true,[71309]=true,[71346]=true},85,{{"ochre skeletal warhorse",479628,276793,1},{"purple skeletal warhorse",479629,276797,2},{"green skeletal warhorse",479630,276796,3}},true},
    [99213]={"An Epic Ride","0000000000000001","Alliance","Elwynn Forest",nil,{[71139]=true,[71346]=true},12,{{"swift brown steed",479638,276785,3},{"swift palomino",479639,276786,4},{"swift white steed",479640,276787,5}},true},
    [99218]={"An Epic Ride","0000000000000080","Horde","Durotar",nil,{[71139]=true,[71309]=true},14,{{"swift blue raptor",479653,276803,0},{"swift olive raptor",479654,276800,1},{"swift orange raptor",479655,276801,2}},true},
    [99366]={"An Epic Ride","0000000000000001","Alliance","Elwynn Forest",nil,{[71139]=true,[71309]=true},12,{{"swift brown steed",480031,276888,3},{"swift palomino",480032,276890,4},{"swift white steed",480033,276889,5}},true},
    [95511]={"Your First Feline Friend","0000000000000008","Alliance","Darnassus","Lelanai",{[71139]=true,[71309]=true,[71346]=true},1657,{{"inspect the striped frostsaber",470820,261529},{"inspect the striped nightsaber",470842,261578},{"inspect the spotted frostsaber",470844,261579},{"inspect the striped dawnsaber",473469,265472}}},
    [96982]={"Your First Riding Kodo","0000000000000020","Horde","Mulgore","Harb Clawhoof",{[71139]=true,[71309]=true,[71346]=true},215,{{"grey riding kodo",474645,267226},{"brown riding kodo",474646,267227},{"white riding kodo",474647,267216}}},
    [96989]={"Your First Riding Raptor","0000000000000080","Horde","Durotar","Zjolnir",{[71139]=true,[71309]=true,[71346]=true},14,{{"emerald riding raptor",474663,267291},{"turquoise riding raptor",474664,267297},{"violet riding raptor",474665,267298}}},
    [96994]={"Your First Riding Wolf","0000000000000002","Horde","Orgrimmar","Ogunaro Wolfrunner",{[71139]=true,[71309]=true,[71346]=true},1637,{{"brown riding wolf",474675,267299},{"dire riding wolf",474676,267300},{"timber riding wolf",474677,267301},{"black riding wolf",474678,267302}}},
    [96996]={"Your First Riding Galestrider","0000000300000000","","Zephras Isle","Genn Fairweather",{[71139]=true,[71309]=true,[71346]=true},16593,{{"empyrean galestrider",474683,267304},{"stormy galestrider",474684,267305},{"umber galestrider",474685,267306}}},
    [96997]={"A Steed in Death as They Were in Life","0000000000000010","Horde","Tirisfal Glades","Zachariah Post",{[71139]=true,[71309]=true,[71346]=true},85,{{"red skeletal horse",474689,267357},{"brown skeletal horse",474690,267364},{"blue skeletal horse",474691,267358},{"black skeletal horse",474740,267354}}},
    [97017]={"Your First Riding Ram","0000000000000004","Alliance","Dun Morogh",nil,{[71139]=true,[71309]=true,[71346]=true},1,{{"white ram",474758,267474},{"brown ram",474759,267473},{"gray ram",474760,267475}}},
    [97045]={"Your First Horse","0000000000000001","Alliance","Elwynn Forest","Katie Hunter",{[71139]=true,[71309]=true,[71346]=true},12,{{"pinto horse",474885,267678},{"brown horse",474886,267674},{"chestnut mare",474887,267677}}},
    [97046]={"Your First Mechanostrider","0000000000000040","Alliance","Dun Morogh",nil,{[71139]=true,[71309]=true,[71346]=true},1,{{"unpainted mechanostrider",474891,267688},{"green mechanostrider",474892,267684},{"blue mechanostrider",474893,267687},{"red mechanostrider",474896,267683}}},
    [97171]={"Your First Horse","0000000000000001","Alliance","Wetlands","Unger Statforth",{[71139]=true,[71309]=true,[71346]=true},11,{{"pinto horse",475271,268318},{"brown horse",475272,268314},{"chestnut mare",475273,268316},{"black stallion",475274,268313}}},
    [97446]={"Your First Riding Kodo","0000000000000020","Horde","Stonetalon Mountains","Tylana Clawhoof",{[71139]=true,[71309]=true,[71346]=true},406,{{"grey riding kodo",475896,269139},{"brown riding kodo",475897,269140},{"white riding kodo",475898,269138},{"lavender riding kodo",475899,269141}}},
    [98166]={"Your First Horse","0000000000000001","Alliance","Wetlands",nil,{[71139]=true,[71309]=true,[71346]=true},11,{{"pinto horse",476909,270544},{"brown horse",476910,270542},{"chestnut mare",476911,270543}}},
    [99212]={"An Epic Ride","0000000000000040","Alliance","Dun Morogh",nil,{[71139]=true,[71309]=true,[71346]=true},1,{{"swift white mechanostrider",479635,276734},{"swift yellow mechanostrider",479636,276735},{"swift green mechanostrider",479637,276736}}},
    [99214]={"An Epic Ride","0000000000000008","Alliance","Darnassus","Lelanai",{[71139]=true,[71309]=true,[71346]=true},1657,{{"swift stormsaber",479641,276730},{"swift mistsaber",479642,276731},{"swift frostsaber",479643,276732}}},
    [99215]={"An Epic Ride","0000000000000002","Horde","Orgrimmar","Ogunaro Wolfrunner",{[71139]=true,[71346]=true},1637,{{"swift brown wolf",479644,276833},{"swift gray wolf",479645,276805},{"swift timber wolf",479646,276832}}},
    [99216]={"An Epic Ride","0000000300000000","","Zephras Isle","Genn Fairweather",{[71139]=true,[71309]=true,[71346]=true},16593,{{"swift empyrean galestrider",479647,265762},{"swift stormy galestrider",479648,265761},{"swift umber galestrider",479649,265760}}},
    [99217]={"An Epic Ride","0000000000000020","Horde","Mulgore","Harb Clawhoof",{[71139]=true,[71309]=true,[71346]=true},215,{{"great gray kodo",479650,276877},{"great brown kodo",479651,276876},{"great white kodo",479652,276879}}},
    [99326]={"Your First Horse","0000000000000001","Alliance","Hillsbrad Foothills",nil,{[71139]=true,[71309]=true,[71346]=true},267,{{"pinto horse",479980,276789},{"brown horse",479981,276788},{"chestnut mare",479982,276790}}},
    [99367]={"An Epic Ride","0000000000000001","Alliance","Elwynn Forest",nil,{[71139]=true,[71346]=true},12,{{"swift brown steed",480034,276891},{"swift palomino",480035,276893},{"swift white steed",480036,276892}}},
}
function AT.GetRankQuestMountInspection(qid,list,ready)
    local p=pos(qid) and mountInspections[qid]
    if not p or not english() then return end
    local build,version=cohortClientBuild()
    if not public(version,"string") or version~="1.60.1" or not p[6][build] then return end
    local Q=C_QuestLog
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local title=value(Q and Q.GetTitleForQuestID,qid)
    if not def or def[9]~=p[1] or def[3]~=p[7] or def[5]~=p[2]
        or title~=nil and title~=p[1] or value(Q and Q.IsOnQuest,qid)~=true
        or value(Q and Q.IsFailed,qid)==true or value(Q and Q.IsQuestDisabledForSession,qid)==true
        or value(Q and Q.IsQuestFlaggedCompleted,qid)==true then return end
    local faction=value(UnitFactionGroup,"player")
    if faction~="Alliance" and faction~="Horde" or p[3]~="" and p[3]~=faction then return end
    if type(UnitRace)~="function" then return end
    local ok,_,_,race=pcall(UnitRace,"player")
    if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
        or value(AT.QuestCatalogRaceAllows,p[2],race,faction=="Horde" and 2 or 1)~=true then return end
    -- For these new look-alike variants, an unreadable state or stale live
    -- log row cannot prove an open/ready inspection session.
    if p[9] then
        if title~=p[1] then return end
        for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted"}) do
            local reader=Q[key]
            if type(reader)=="function" then
                local ok,state=pcall(reader,qid)
                if not ok or not (public(state,"boolean") and not state or public(state,"number") and state==0) then return end
            elseif reader~=nil then return end
        end
        local index=value(Q.GetLogIndexForQuestID,qid)
        local info=pos(index) and value(Q.GetInfo,index)
        if not public(info,"table") or not pos(info.questID) or info.questID~=qid
            or not public(info.title,"string") or info.title~=p[1]
            or not (public(info.isHidden,"nil") or public(info.isHidden,"boolean") and not info.isHidden) then return end
    end
    if ready then list=value(Q and Q.GetQuestObjectives,qid) end
    local previews=p[8]
    if not public(list,"table") or #list~=#previews then return end
    local matched,finished={},0
    for i=1,#previews do
        local o=list[i]
        if not public(o,"table") or not public(o.finished,"boolean") or not public(o.text,"string") or #o.text>190
            or not public(o.type,"string")
            or not (public(o.objectiveType,"nil") or public(o.objectiveType,"number") and o.objectiveType==3)
            or not (public(o.numRequired,"nil") or public(o.numRequired,"number") and o.numRequired==1) then return end
        local kind=o.type
        -- A generic creature label is safe only if the optional typed native
        -- enum explicitly says this counter is TalkTo, not Kill.
        if kind~="talk" and kind~="talkTo" and not (kind=="monster" and o.objectiveType==3) then return end
        local count=o.finished and 1 or 0
        if not (public(o.numFulfilled,"nil") or public(o.numFulfilled,"number") and o.numFulfilled==count) then return end
        local caption=cleanObjective(o.text)
        local progress,total=o.text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):match("(%d+)%s*/%s*(%d+)")
        if progress and (tonumber(progress)~=count or tonumber(total)~=1) then return end
        for _,family in ipairs(fieldTypedSubjects) do
            if family~=fieldNPCSubject then
                for _,k in ipairs(family) do if not public(o[k],"nil") then return end end
            end
        end
        local index
        for m,r in ipairs(previews) do
            if caption==r[1] and nativeActionIdentity(o,fieldRecordFields,r[2])
                and nativeActionIdentity(o,fieldGenericSubject,r[3])
                and nativeActionIdentity(o,fieldNPCSubject,r[3])
                and (not p[9] or nativeActionIdentity(o,{"questID","questId"},qid)
                    and nativeActionIdentity(o,{"storageIndex"},r[4])
                    and nativeActionIdentity(o,{"typeID","typeId"},3)) then
                if index then return end
                index=m
            end
        end
        if not index or matched[index] then return end
        matched[index]=true
        finished=finished+count
    end
    local nativeReady=value(Q and Q.ReadyForTurnIn,qid)
    if p[9] and not (public(nativeReady,"boolean") or public(nativeReady,"number")
        and (nativeReady==0 or nativeReady==1)) then return end
    local nativeComplete=nativeReady==true or nativeReady==1
    if nativeComplete and finished~=#previews or ready and not nativeComplete then return end
    if finished==#previews then
        -- Once native turn-in is ready, leave its current contact/destination
        -- untouched and explain only the distinctive reward-selection step.
        if ready then return "Choose a mount reward at turn-in." end
        return "All mounts inspected. Return to "..(p[5] or "the quest giver").." to choose one."
    end
    local remain=#previews-finished
    local suffix=remain==1 and " more mount" or " more mounts"
    return ("Inspect %d%s in %s (%d/%d checked)."):format(remain,suffix,p[4],finished,#previews)
end

-- Field actions on native monster-shaped credit rows. This table never supplies
-- NPC targets, combat macros, loot odds, coordinates, or substituted progress.
-- Source: Efficient Games Forever enUS quest cache (CC BY 4.0; see README).
local fieldCreditActions={
    [2078]={"Gyromast's Revenge","ffffffffffffffff","A",{"gelkak's first mate",382065,6669,"monster",0,1,71139,"Use Gelkak's key on the Threshwackonator 4100, then lead it back to Gelkak."}},
    [2118]={"Plagued Lands","ffffffffffffffff","A",{"rabid thistle bear captured",381874,11836,"monster",0,1,71139,"Set Tharnariun's trap in the forest. Lure a living Rabid Thistle Bear through it and lead the docile bear back. Do not kill it."}},
    [2681]={"The Stones That Bind Us","ffffffffffffffff","",{"servants of razelikh freed",382016,7668,"monster",0,9,71139,"Shatter the stones binding the servants and stay close to each stone until the servant is freed."},{"servants of grol freed",382017,7669,"monster",0,3,71139,"Shatter the stones binding the servants and stay close to each stone until the servant is freed."},{"servants of allistarj freed",382018,7670,"monster",0,3,71139,"Shatter the stones binding the servants and stay close to each stone until the servant is freed."},{"servants of sevine freed",382019,7671,"monster",0,3,71139,"Shatter the stones binding the servants and stay close to each stone until the servant is freed."}},
    [3520]={"Screecher Spirits","ffffffffffffffff","",{"screecher spirits collected",382468,8612,"monster",0,3,71139,"Defeat a vale screecher on the Isle of Dread coastline. Use Yeh'kinya's bramble on the corpse, then touch the spirit."}},
    [3912]={"Meet at the Grave","ffffffffffffffff","",{"videre elixir used at gravestone",477491,271897,"monster",0,1,71139,"Drink the Videre Elixir at the graveyard outside Gadgetzan. In your other form, go north to Gaeriyan in the rocky crevices."}},
    [5098]={"All Along the Watchtowers","ffffffffffffffff","H",{"tower one marked",382816,10902,"monster",0,1,71139,"Stand in each Andorhal tower doorway to use the Beacon Torch. It only has five charges."},{"tower two marked",382817,10903,"monster",0,1,71139,"Stand in each Andorhal tower doorway to use the Beacon Torch. It only has five charges."},{"tower three marked",382818,10904,"monster",0,1,71139,"Stand in each Andorhal tower doorway to use the Beacon Torch. It only has five charges."},{"tower four marked",382819,10905,"monster",0,1,71139,"Stand in each Andorhal tower doorway to use the Beacon Torch. It only has five charges."}},
    [5211]={"Defenders of Darrowshire","ffffffffffffffff","",{"darrowshire spirits freed",382881,11064,"monster",0,15,71139,"Hunt Cannibal Ghouls, Gibbering Ghouls or Diseased Flayers around Plaguewood and Corin's Crossing to release the spirits."}},
    [5441]={"Lazy Peons","ffffffffffffffff","H",{"peons awoken",383344,10556,"monster",0,5,71139,"Use the Foreman's Blackjack on sleeping Lazy Peons in the Valley of Trials."}},
    [5561]={"Kodo Roundup","ffffffffffffffff","",{"kodos tamed",383304,11627,"monster",0,5,71139,"Use the Kodo Kombobulator on an ancient, aged or dying kodo. Lead each tamed kodo back to Smeed."}},
    [5581]={"Portals of the Legion","ffffffffffffffff","",{"portals banished",383165,11937,"monster",0,6,71139,"Carry the Hand of Iruxos to Mannoroc Coven and banish its portals. Watch for their guardians."}},
    [5721]={"The Battle of Darrowshire","ffffffffffffffff","",{"accept redpath's forgiveness",383871,10936,"monster",0,1,71139,"Place the Relic Bundle in Darrowshire's square. Keep Davil alive until Horgus falls and Redpath alive until he turns. Defeat him, then speak to his spirit."}},
    [6041]={"When Smokey Sings, I Get Violent","ffffffffffffffff","",{"scourge structures destroyed",381965,12247,"monster",0,8,71139,"Look for the Mark of Detonation inside ziggurats and slaughterhouses in Plaguewood. Plant Smokey's compound there and get outside."}},
    [8304]={"Dearest Natalia","ffffffffffffffff","",{"frankal questioned",382569,15221,"monster",0,1,71139,"Question Frankal and Rutgar at Bronzebeard's Encampment, south of Cenarion Hold."},{"rutgar questioned",382570,15222,"monster",0,1,71139,"Question Frankal and Rutgar at Bronzebeard's Encampment, south of Cenarion Hold."}},
    [92015]={"Area Denial Skunks","55155555b1354c4d","A",{"skunks repelled",463938,249845,"monster",0,6,71139,"Drive the skunks away from Johun's equipment crates without attacking. Attacking makes them spray."}},
    [92064]={"Tree Free","55155555b1354c4d","A",{"tree branch destroyed",464114,254501,"monster",0,1,71139,"Stand back and break the tree branch overhead to free Fenwick Togglespring."}},
    [92328]={"Siegecraft","ffffffffffffffff","",{"battery cables connected",464410,251340,"monster",0,1,71139,"Connect the battery terminals on both sides of Kaylaena's Glaive Thrower."},{"left and right gears adjusted",475063,267917,"monster",0,1,71139,"Adjust the two gears, one on each side of Kaylaena's Glaive Thrower."}},
    [92329]={"Drum Up Trouble","ffffffffffffffff","",{"ghansurok drawn towards the glaive thrower",464808,251488,"monster",0,1,71139,"Use the drum by the cliff south of Kaylaena's workshop to draw Ghansurok in. Take cover while Kaylaena fires."}},
    [92646]={"Confront Lorthuna","aa2aaaaa4e0ab3b2","H",{"confront lorthuna",466100,256634,"monster",0,1,71139,"Take the portal up to the Rohashi Spires and find Ayessa Dawnsinger to confront Lorthuna."}},
    [92840]={"Catching Wind","55155555b1354c4d","A",{"gather data on elemental currents",465667,253306,"monster",0,6,71139,"Use the Index Esoteria on windstone formations at the Overlook Standing Stones in the Shen'dar Highlands."}},
    [92849]={"The Missing Scholar","55155555b1354c4d","A",{"carry fillion flamebreeze to safety while avoiding enemies",465687,253281,"monster",0,1,71139,"Carry Fillion Flamebreeze out of the cave to safety. Avoid enemies while carrying him."}},
    [92959]={"The Dying Ancients","ffffffffffffffff","",{"seed planted in sunderbark's remains",475157,268220,"monster",0,1,71139,"Strike the corrupted tree at the pool to summon Sunderbark. After defeating him, plant the seed in his remains."}},
    [93045]={"Test Your Theory","ffffffffffffffff","",{"dispel the accursed skull",465999,253754,"monster",0,1,71139,"Dispel the Accursed Skull with Uthek's Draenethyst Staff at the ritual site by the pond east of Gelkis Village."}},
    [93058]={"Saving Our Own","ffffffffffffffff","",{"gelkis captive rescued",466020,254825,"monster",0,5,71346,"Find and free the Gelkis Captives farther inside the Valley of Bones. Maintain your Gelkis reputation."}},
    [93196]={"Khan Jehn","ffffffffffffffff","",{"khan jehn resurrected",466302,254362,"monster",0,1,71139,"Perform the resurrection ritual in the tent by Magram Village's central lake, keeping your Magram reputation."}},
    [93383]={"Contents Under Pressure","55155555b1354c4d","A",{"personal survival pack safely discharged",466461,254777,"monster",0,1,71139,"Wait for the Personal Survival Pack's security mechanism to discharge safely before trying to open it."}},
    [93444]={"Bait the Beast","ffffffffffffffff","",{"ghansurok baited with nightsaber meat",472989,264867,"monster",0,1,71139,"Collect a Nightsaber Guardian haunch, then place it on the northern ridge of Hyjal Summit to bait out Ghansurok."}},
    [93835]={"Confront Lorthuna","55155555b1354c4d","A",{"confront lorthuna",467563,256634,"monster",0,1,71139,"Take the portal up to the Rohashi Spires and find Elaadrin Evengale to confront Lorthuna."}},
    [93949]={"Bugged","ffffffffffffffff","",{"enchanted skyhopper exterminated",468000,257066,"monster",0,8,71139,"Kill Skyhoppers around Valanaar. The hidden enchantment is not visible before you attack."}},
    [94481]={"A Serving of Strength","aa2aaaaa4e0ab3b2","H",{"rog'mar trainee fed",468777,256749,"monster",0,8,71139,"Use the supplied stew on Rog'mar Trainees at the training grounds west of the quest giver."}},
    [94489]={"The Wounds of Betrayal","ffffffffffffffff","",{"injured druids healed",468886,257964,"monster",0,7,71139,"Use the poultices on Injured Druids in Nightfang Den, across the clearing to the north."},{"find jorel windsinger",468803,258130,"monster",0,1,71139,"Look for Jorel Windsinger in Shadowgale Forest while helping the injured druids."}},
    [94907]={"A Small Favor","55155555b1354c4d","A",{"twilight thrall captured",470203,271293,"monster",0,1,71139,"Summon a Twilight Thrall at a conduit in Twilight's Shroud, then capture it with Amberhall's Soulstone."}},
    [95163]={"Drive Them Back","aa2aaaaa4e0ab3b2","H",{"young paletusk returned",470096,266883,"monster",0,10,71139,"Use the supplied stick on Young Paletusks across the river. Drive them back to Na'zok's farm near Bolder'ok."}},
    [95198]={"The Return of the King?","55155555b1354c4d","A",{"relieve jaina's guard and eavesdrop",470485,260146,"monster",0,1,71139,"Wear the SI:7 disguise in Theramore's Mage Tower. Stay clear of Jaina; she can see through it."}},
    [95273]={"Water of Hyjal","ffffffffffffffff","",{"secrets of the depths discovered",470217,265026,"monster",0,1,71139,"Pour the Barkskin Purification Tonic into the deep pool at the bottom of Deadwood Den."}},
    [95316]={"The Experimental Method","ffffffffffffffff","",{"vessel workstation disrupted",472684,263806,"monster",0,1,71139,"Use the supplied pinecones on the workstations in the nearby Ashen Reign warlock encampment."},{"disease workstation disrupted",472685,263808,"monster",0,1,71139,"Use the supplied pinecones on the workstations in the nearby Ashen Reign warlock encampment."},{"alchemy workstation disrupted",472686,263807,"monster",0,1,71139,"Use the supplied pinecones on the workstations in the nearby Ashen Reign warlock encampment."},{"slime workstation disrupted",472687,264352,"monster",0,1,71139,"Use the supplied pinecones on the workstations in the nearby Ashen Reign warlock encampment."}},
    [95508]={"Unwelcome Guests","aa2aaaaa4e0ab3b2","H",{"assist walton",470749,261367,"monster",0,1,71139,"Keep Walton alive when Terry Longdrink and the Kul Tiras marines come up the ridge."}},
    [95611]={"Rites of Respect","ffffffffffffffff","",{"remains buried",471046,262049,"monster",0,1,71139,"Carry the remains west to Ketharas' shrine, a pair of standing stones, and bury them there."}},
    [95642]={"Abominable Magics","55155555b1354c4d","A",{"crystal catalyst filled",471122,262006,"monster",0,25,71139,"Use the Crystal Catalyst on cultists or ritual circles in the cave under Sunnyglade. Both sources count."}},
    [95955]={"Stick 'Em","aa2aaaaa4e0ab3b2","H",{"freshwater crocolisk impaled",471711,263190,"monster",0,10,71309,"Throw the supplied spears at Freshwater Crocolisks in the Riverglades."}},
    [96003]={"Drawing Down the Malevolent","ffffffffffffffff","",{"bethra'zel slain",471800,263427,"monster",0,1,71139,"Use the Eye of Endless Influence on Bethra'zel before delivering the killing blow."},{"mazzogore slain",471805,263426,"monster",0,1,71139,"Use the Eye of Endless Influence on Mazzogore before delivering the killing blow."}},
    [96302]={"Arch Absolution","ffffffffffffffff","",{"warding ritual performed",472782,264528,"monster",0,1,71139,"Use Marn's incense in front of Archimonde's remains and speak the incantation as the smoke rises."}},
    [96303]={"Memory Mist","ffffffffffffffff","",{"wisp released",472842,264715,"monster",0,5,71139,"Use the Enchanted Branch on wisps beneath Nordrassil's root canopy over the well."}},
    [96550]={"Battle Recall","ffffffffffffffff","",{"war veteran's story told",473552,255038,"monster",0,1,71139,"Use the Embroidered Scabbard at the overlook in Elderwild, then listen to the war veteran's story."}},
    [96622]={"A Rest Without Pain","aa2aaaaa4e0ab3b2","H",{"poultice delivered to enho",473759,265899,"monster",0,1,71139,"Deliver the Hyjal Silphium Poultice to Enho in the camp infirmary."},{"poultice delivered to maruke",473760,265900,"monster",0,1,71139,"Deliver the Hyjal Silphium Poultice to Maruke at the mounts north of camp."}},
    [97010]={"Blind Vengeance","ffffffffffffffff","",{"explosive runeshards detonated",474771,267462,"monster",0,1,71139,"Climb to the top of the Horde Mage Tower. Throw the first Explosive Runeshard from there to signal Maerion."}},
    [97485]={"Traditions of the Bluff","aa2aaaaa4e0ab3b2","H",{"spread incense",476016,269255,"monster",0,1,71139,"After combining the incense, scatter it from the south-facing cliff on Hunter's Rise. Look for the ceremonial mat."}},
    [97536]={"Gnomish Garbage","55155555b1354c4d","A",{"experimental refuse discarded",476060,269319,"monster",0,5,71139,"Empty the Crate of Radioactive Refuse in the Tanaris sand, well away from Gadgetzan and other trash."}},
    [98071]={"Brewer's Trade","55155555b1354c4d","A",{"fallrook varietal delivered to dun garok",476846,270426,"monster",0,1,71346,"Leave the Fallrook Varietal by the fireplace at the bottom of Dun Garok and bring back Homebrew Hops."}},
    [98095]={"Valuable Vantages","aa2aaaaa4e0ab3b2","H",{"western vial placed",476860,270575,"monster",0,1,71139,"Look for crushed vials by Dun Garok, above Durnholde Keep and on the Headland ridge above Hillsbrad. Uncork the new vials there."},{"northern vial placed",476861,270574,"monster",0,1,71139,"Look for crushed vials by Dun Garok, above Durnholde Keep and on the Headland ridge above Hillsbrad. Uncork the new vials there."},{"southern vial placed",476862,270573,"monster",0,1,71139,"Look for crushed vials by Dun Garok, above Durnholde Keep and on the Headland ridge above Hillsbrad. Uncork the new vials there."}},
    [98252]={"A Void Path","aa2aaaaa4e0ab3b2","H",{"eye of kilrogg guided to the road",477150,271182,"monster",0,1,71139,"Guide the Eye of Kilrogg out of the ravine to the Ashenvale road. Va'xug can hold the channel for four minutes."}},
    [98389]={"A Light in the Darkness","aa2aaaaa4e0ab3b2","H",{"webbed forsaken freed",477518,271961,"monster",0,6,71139,"Find and free the Webbed Victims inside Night's Web Hollow, northwest of Deathknell."}},
    [99411]={"Kyle's Gone Missing!","aa2aaaaa4e0ab3b2","H",{"kyle fed",480147,277154,"monster",0,1,71139,"Get Tender Strider Meat east of Bloodhoof Village. Put it down when you see Kyle in the village so he comes to eat."}},
}
-- Native scene counters can be monster-shaped even when the exact action is
-- healing, conversation, waiting, rescue, or delivery. Keep the original
-- friendly targeting options; only the matching held scene is not combat.
-- Efficient Games, CC BY 4.0, exact Forever English templates; see README.
local manualSceneCredits={
    -- Native seasonal and battleground event credits: the objective subject is
    -- not a combat target. Adapted from pinned Efficient Games templates.
[1657]={"Stinking Up Southshore","ffffffffffffffff","H",0,{"toss stink bomb into southshore",380711,15415,"monster",0,3,71139,"Throw the supplied stink bombs in central Southshore, not along the outskirts.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"}},
    [7081]={"Alterac Valley Graveyards","ffffffffffffffff","A",0,{"graveyard assaulted",384197,13756,"monster",0,1,71139,"In Alterac Valley, pull up a Horde-controlled graveyard's banner. The assault counts before the graveyard changes hands.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"}},
    [7082]={"The Graveyards of Alterac","ffffffffffffffff","H",0,{"graveyard assaulted",383833,13756,"monster",0,1,71139,"In Alterac Valley, pull up an Alliance-controlled graveyard's banner. The assault counts before the graveyard changes hands.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"}},
    [7101]={"Towers and Bunkers","ffffffffffffffff","H",0,{"tower captured",383741,13778,"monster",0,1,71139,"In Alterac Valley, pull the banner inside an Alliance bunker. You don't need to wait for it to burn for this quest.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"}},
    [7124]={"Capture a Mine","ffffffffffffffff","H",0,{"mine captured",383816,13796,"monster",0,1,71139,"Enter enemy-controlled Irondeep or Coldtooth Mine in Alterac Valley and defeat its leader to capture it.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"}},
    [7302]={"Fallen Sky Lords","ffffffffffffffff","H",0,{"guse's location discovered",382722,14026,"monster",0,1,71139,"Search Alterac Valley around Icewing Bunker for Wing Commander Guse.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"},{"jeztor's location discovered",382723,14028,"monster",0,1,71139,"Search by the Stormpike lumber mill for Wing Commander Jeztor.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"},{"mulverick's location discovered",382724,14027,"monster",0,1,71139,"Search near Dun Baldar's North Bunker for Wing Commander Mulverick.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"}},
    [8166]={"The Battle for Arathi Basin!","ffffffffffffffff","A",0,{"mine assaulted",384076,15005,"monster",0,1,71139,"In Arathi Basin, assault the Mine by pulling down its enemy banner.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"},{"lumber mill assaulted",384077,15004,"monster",0,1,71139,"In Arathi Basin, assault the Lumber Mill by pulling down its enemy banner.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"},{"blacksmith assaulted",384078,15002,"monster",0,1,71139,"In Arathi Basin, assault the Blacksmith by pulling down its enemy banner.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"},{"farm assaulted",384079,15003,"monster",0,1,71139,"In Arathi Basin, assault the Farm by pulling down its enemy banner.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"}},
    [8167]={"The Battle for Arathi Basin!","ffffffffffffffff","A",0,{"mine assaulted",384577,15005,"monster",0,1,71139,"In Arathi Basin, assault the Mine by pulling down its enemy banner.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"},{"lumber mill assaulted",384578,15004,"monster",0,1,71139,"In Arathi Basin, assault the Lumber Mill by pulling down its enemy banner.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"},{"blacksmith assaulted",384579,15002,"monster",0,1,71139,"In Arathi Basin, assault the Blacksmith by pulling down its enemy banner.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"},{"farm assaulted",384580,15003,"monster",0,1,71139,"In Arathi Basin, assault the Farm by pulling down its enemy banner.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"}},
    [8169]={"The Battle for Arathi Basin!","ffffffffffffffff","H",0,{"mine assaulted",383982,15005,"monster",0,1,71139,"In Arathi Basin, assault the Mine by pulling down its enemy banner.",{[71139]=true,[71346]=true},"event-credit"},{"lumber mill assaulted",383983,15004,"monster",0,1,71139,"In Arathi Basin, assault the Lumber Mill by pulling down its enemy banner.",{[71139]=true,[71346]=true},"event-credit"},{"blacksmith assaulted",383984,15002,"monster",0,1,71139,"In Arathi Basin, assault the Blacksmith by pulling down its enemy banner.",{[71139]=true,[71346]=true},"event-credit"},{"stable assaulted",383985,15001,"monster",0,1,71139,"In Arathi Basin, assault the Stables by pulling down its enemy banner.",{[71139]=true,[71346]=true},"event-credit"}},
    [8170]={"The Battle for Arathi Basin!","ffffffffffffffff","H",0,{"mine assaulted",384383,15005,"monster",0,1,71139,"In Arathi Basin, assault the Mine by pulling down its enemy banner.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"},{"lumber mill assaulted",384384,15004,"monster",0,1,71139,"In Arathi Basin, assault the Lumber Mill by pulling down its enemy banner.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"},{"blacksmith assaulted",384385,15002,"monster",0,1,71139,"In Arathi Basin, assault the Blacksmith by pulling down its enemy banner.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"},{"stable assaulted",384386,15001,"monster",0,1,71139,"In Arathi Basin, assault the Stables by pulling down its enemy banner.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"}},
    [8171]={"The Battle for Arathi Basin!","ffffffffffffffff","H",0,{"mine assaulted",384806,15005,"monster",0,1,71139,"In Arathi Basin, assault the Mine by pulling down its enemy banner.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"},{"lumber mill assaulted",384807,15004,"monster",0,1,71139,"In Arathi Basin, assault the Lumber Mill by pulling down its enemy banner.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"},{"blacksmith assaulted",384808,15002,"monster",0,1,71139,"In Arathi Basin, assault the Blacksmith by pulling down its enemy banner.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"},{"stable assaulted",384809,15001,"monster",0,1,71139,"In Arathi Basin, assault the Stables by pulling down its enemy banner.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"}},
    [8762]={"Metzen the Reindeer","ffffffffffffffff","A",0,{"find metzen the reindeer and rescue him",381589,15664,"monster",0,1,71139,"Read the ransom notes for Metzen's location. Once you find him, use the Pouch of Reindeer Dust to free him.",{[71139]=true,[71346]=true},"event-credit"}},
    [8867]={"Lunar Fireworks","ffffffffffffffff","",0,{"lunar fireworks fired",383465,15893,"monster",0,8,71139,"Use individual Lunar Fireworks at the festival launchers. Cluster Fireworks count separately.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"},{"lunar fireworks cluster fired",383466,15894,"monster",0,2,71139,"Fire the Cluster Fireworks at the festival launchers. Individual Lunar Fireworks count separately.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"}},
    [79492]={"Metzen the Reindeer","ffffffffffffffff","A",0,{"find metzen the reindeer and rescue him",446335,15664,"monster",0,1,71139,"Read the ransom notes for Metzen's location. Once you find him, use the Pouch of Reindeer Dust to free him.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"}},
    [79495]={"Metzen the Reindeer","ffffffffffffffff","H",0,{"find metzen the reindeer and rescue him",446337,15664,"monster",0,1,71139,"Read the ransom notes for Metzen's location. Once you find him, use the Pouch of Reindeer Dust to free him.",{[71139]=true,[71309]=true,[71346]=true},"event-credit"}},
    [4921]={"Lost in Battle","ffffffffffffffff","H",0,{"find mankrik's wife",382932,10668,"monster",0,1,71139,"Look for Mankrik’s wife at the small tauren camp near the Gold Road, then report back to the Crossroads.",{[71139]=true,[71309]=true,[71346]=true}}},
    [5625]={"Garments of the Light","0000000000000044","A",5,{"heal and fortify mountaineer dolf",382849,12427,"monster",0,1,71139,"Find wounded Mountaineer Dolf south of Kharanos. Cast Lesser Heal (Rank 2), then Power Word: Fortitude on him.",{[71139]=true,[71309]=true,[71346]=true}}},
    [5648]={"Garments of Spirituality","0000000000000080","H",5,{"heal and fortify grunt kor'ja",382607,12430,"monster",0,1,71139,"Find wounded Grunt Kor’ja just south of Razor Hill. Cast Lesser Heal (Rank 2), then Power Word: Fortitude.",{[71139]=true,[71309]=true,[71346]=true}}},
    [5650]={"Garments of Darkness","0000000000000010","H",5,{"heal and fortify deathguard kel",383114,12428,"monster",0,1,71139,"Find Deathguard Kel north of the Brill cemetery. Cast Lesser Heal (Rank 2), then Power Word: Fortitude.",{[71139]=true,[71309]=true,[71346]=true}}},
    [5727]={"Hidden Enemies","ffffffffffffffff","H",0,{"gauge neeru fireblade's reaction",480284,3216,"monster",0,1,71139,"Take the Lieutenant’s Insignia to Neeru Fireblade in the Cleft of Shadow and speak with him. This is a conversation.",{[71139]=true,[71309]=true,[71346]=true}}},
    [6129]={"Curing the Sick","aa2aaaaa4e0ab3b2","H",11,{"sickly gazelle cured",383980,12297,"monster",0,10,71139,"Use Curative Animal Salve on living Sickly Gazelles in the northern Barrens. Do not kill them.",{[71139]=true,[71346]=true}}},
    [6402]={"Stormwind Rendezvous","ffffffffffffffff","A",0,{"speak with squire rowe",476346,17804,"monster",0,1,71139,"Meet Squire Rowe at the Stormwind gates to call Marshal Windsor. Gather your group first.",{[71139]=true,[71309]=true,[71346]=true}}},
    [6661]={"Deeprun Rat Roundup","ffffffffffffffff","",0,{"rats captured",383359,13017,"monster",0,5,71139,"Play Monty’s Rat Catcher’s Flute near living Deeprun Rats. Bring five live rats back to Monty.",{[71139]=true,[71309]=true,[71346]=true}}},
    [8945]={"Dead Man's Plea","ffffffffffffffff","",0,{"ysida freed",381321,16031,"monster",0,1,71139,"Find and free Ysida after reaching Baron Rivendare in Stratholme; Ysida is the hostage, not the boss.",{[71139]=true,[71309]=true,[71346]=true}}},
    [79946]={"A Brother In Need","55155555b1354c4d","A",2,{"find aeonas in the scarlet monastery",446870,217996,"talkTo",3,1,71139,"Find Aeonas inside the Scarlet Monastery after speaking with Katherine.",{[71139]=true,[71309]=true,[71346]=true}},{"learn more about aeonas from katherine",446962,218238,"monster",0,1,71139,"Ask Katherine about Aeonas first; looking for him in the monastery is a separate step.",{[71139]=true,[71309]=true,[71346]=true}}},
    [81765]={"Elrick, Paladin of the Silver Hand","55155555b1354c4d","A",2,{"speak with elrick and learn more",448780,221575,"monster",0,1,71139,"Speak with Elrick in Theramore to find out what he knows about the missing merchant.",{[71139]=true,[71309]=true,[71346]=true}}},
    [84213]={"Rift Away","ffffffffffffffff","",0,{"demo the technology",452362,212252,"monster",0,1,71139,"Use the Distant Communication Device to signal Jurgens when you reach the experiment site in Tirisfal or Westfall, then watch his demonstration.",{[71139]=true,[71309]=true,[71346]=true}}},
    [86813]={"Potential Panacea","ffffffffffffffff","",0,{"panacea administered",457454,236987,"monster",0,1,71139,"Give Bramblesnap’s Panacea to living Furze, then return to report what happened.",{[71139]=true,[71309]=true,[71346]=true}}},
    [90902]={"Rediscovering the Light","0000000000000010","H",2,{"injured deathguard healed",461780,259377,"monster",0,5,71139,"Cast Holy Light on Injured Deathguards. Each healed Deathguard counts toward this step.",{[71139]=true,[71309]=true,[71346]=true}}},
    [91208]={"Coming to Terms","0000000000000010","H",2,{"offer aid to the frightened paladin",462326,246143,"monster",0,1,71139,"Search the hills directly west of the chapel in Deathknell. Offer help to the frightened paladin instead of attacking.",{[71139]=true,[71309]=true,[71346]=true}}},
    [92596]={"The High Order","55155555b1354c4d","A",0,{"listen to rathiril sunlance",465191,251903,"monster",0,1,71139,"Sit down with Rathiril Sunlance and hear his account of the High Order.",{[71139]=true,[71309]=true,[71346]=true}}},
    [93030]={"The Knight of Mourning","aa2aaaaa4e0ab3b2","H",0,{"listen to the knight's tale",479552,276110,"monster",0,1,71139,"Speak to the Knight of Mourning and stay to hear the story of his unfinished oath.",{[71139]=true,[71346]=true}}},
    [93044]={"A Cleansing Cry","ffffffffffffffff","",0,{"speak with mulara",466600,254930,"monster",0,1,71139,"Find Mulara in the cave in the middle of Gelkis Village. Ask for Tears of Theradras, then bring them to Uthek.",{[71139]=true,[71309]=true,[71346]=true}}},
    [94568]={"The Cult's True Plans","ffffffffffffffff","",0,{"learn what you can from the crystal",474392,264712,"monster",0,1,71139,"Speak to Talaanis Shadowsong first and stay nearby to observe the conversation with the crystal.",{[71139]=true,[71309]=true,[71346]=true}}},
    [95006]={"Stolen Power","ffffffffffffffff","",0,{"events observed",480572,278309,"monster",0,1,71139,"Tell Orokai you are ready and watch him show what he learned from the Faintly Glowing Branch.",{[71139]=true,[71309]=true,[71346]=true}}},
    [95034]={"The Debt","0000000000000010","H",2,{"speak with lumina windsinger",469647,259620,"monster",0,1,71139,"Talk to Lumina Windsinger in the Sepulcher and let her finish recounting the attack.",{[71139]=true,[71309]=true,[71346]=true}}},
    [95125]={"Ott's Masterwork","0000000000000010","H",2,{"watch ott craft the blade",469964,259966,"monster",0,1,71139,"Stand back and wait for Ott to finish forging the blade. The forging scene gives this credit.",{[71139]=true,[71309]=true,[71346]=true}}},
    [95285]={"Right Place, Wrong Time","aa2aaaaa4e0ab3b2","H",0,{"speak with sergeant ulka",472859,260383,"monster",0,1,71139,"Speak with the injured Sergeant Ulka in Dustwallow to hear what happened on Alcaz Isle.",{[71139]=true,[71309]=true,[71346]=true}}},
    [95432]={"Rise Up!","aa2aaaaa4e0ab3b2","H",0,{"ogre miners recruited",470581,260417,"monster",0,5,71139,"Recruit the Ogre Miners rather than attacking the miners. Speak to five of them for the recruitment objective.",{[71139]=true,[71309]=true,[71346]=true}}},
    [96322]={"A Revenge Now Bitter","ffffffffffffffff","",0,{"decide what to do with felflick",472838,264707,"monster",0,1,71139,"Speak to Felflick and choose how to answer his request for freedom. The choice is yours.",{[71139]=true,[71309]=true,[71346]=true}}},
    [96392]={"Farsen's Watch","ffffffffffffffff","A",0,{"use farsen's far sight",473136,264936,"monster",0,1,71139,"Ask Earthseer Farsen for Far Sight to observe the Dark Iron threat instead of looking for a fight target.",{[71139]=true,[71309]=true,[71346]=true}}},
    [96449]={"Aeonas's Secret Refuge","55155555b1354c4d","A",2,{"ride the old dinghy",473225,273097,"monster",0,1,71139,"Use the Old Dinghy moored just past Menethil Harbor’s northernmost dock to reach Newman’s Landing.",{[71139]=true,[71346]=true}}},
    [96558]={"Soldier's Solace","ffffffffffffffff","",0,{"spirits put to rest",473570,255691,"monster",0,1,71139,"Recover the Battle Cache underneath the broken watchtower stones to put the spirits to rest.",{[71139]=true,[71309]=true,[71346]=true}}},
    [96674]={"Ewe Wandered Off","55155555b1354c4d","A",0,{"escaped sheep",473857,265988,"monster",0,6,71139,"Capture the escaped sheep and bring them back to Mirt. Defeating them won’t complete the rescue.",{[71139]=true,[71309]=true,[71346]=true}}},
    [97257]={"Call of Fire","0000000200000000","H",7,{"light the brazier of eternal flame",475632,268679,"monster",0,1,71139,"Carry the lit torch to Valanaar and light the Brazier of Eternal Flame before it expires.",{[71139]=true,[71309]=true,[71346]=true}},{"complete the ritual with olariaan",475684,268764,"monster",0,1,71139,"Wait at the Brazier of Offering for Olariaan to perform the ritual and light the flame.",{[71139]=true,[71309]=true,[71346]=true}}},
    [98447]={"The Valor Family","ffffffffffffffff","A",0,{"raven hill investigated",477671,272450,"monster",0,1,71139,"Investigate the place where you found the book at Raven Hill. Bring the family’s weapons, as Sirra suggested.",{[71139]=true,[71309]=true,[71346]=true}}},
    [100360]={"You're Hired!","55155555b1354c4d","A",0,{"waylaid crates delivered",481841,280673,"monster",0,3,71346,"Deliver stocked Waylaid Crates to Marcy Baker at Three Corners in Redridge. Unfilled crates don’t complete the shipment.",{[71346]=true}}},
    [100361]={"You're Hired!","aa2aaaaa4e0ab3b2","H",0,{"waylaid crates delivered",481842,280673,"monster",0,3,71346,"Deliver stocked Waylaid Crates to Dokimi at the trade hub near the Crossroads. Unfilled crates don’t complete the shipment.",{[71346]=true}}},
    [100362]={"Special Deliveries","55155555b1354c4d","A",0,{"craftsman's writs fulfilled",481846,280676,"monster",0,3,71346,"Fulfill Craftsman’s Writs for the customers named in the orders, then return to Marcy Baker. Crafting the requested item alone isn’t delivery.",{[71346]=true}}},
    [100363]={"Special Deliveries","aa2aaaaa4e0ab3b2","H",0,{"craftsman's writs fulfilled",481847,280676,"monster",0,3,71346,"Fulfill Craftsman’s Writs for the customers named in the orders, then return to Dokimi. Crafting the requested item alone isn’t delivery.",{[71346]=true}}},
}
-- Exact instructions on existing held field counters. Keep this table
-- separate from scene/creature/target classification; these are notes only.
-- Pinned enUS Forever quest templates and observed gossip (CC BY 4.0, README).
local rankPassiveFieldDirections={
    [5097]={"All Along the Watchtowers","ffffffffffffffff","A",0,{"tower one marked",382627,10902,"monster",0,1,71139,"Stand in Andorhal watchtower 1's doorway and use the Beacon Torch.",{[71139]=true,[71309]=true,[71346]=true}},{"tower two marked",382628,10903,"monster",0,1,71139,"Stand in Andorhal watchtower 2's doorway and use the Beacon Torch.",{[71139]=true,[71309]=true,[71346]=true}},{"tower three marked",382629,10904,"monster",0,1,71139,"Stand in Andorhal watchtower 3's doorway and use the Beacon Torch.",{[71139]=true,[71309]=true,[71346]=true}},{"tower four marked",382630,10905,"monster",0,1,71139,"Stand in Andorhal watchtower 4's doorway and use the Beacon Torch.",{[71139]=true,[71309]=true,[71346]=true}}},
    [8105]={"The Battle for Arathi Basin!","ffffffffffffffff","A",0,{"mine assaulted",383427,15005,"monster",0,1,71139,"In Arathi Basin, assault the Mine by interacting with its enemy banner.",{[71139]=true,[71346]=true}},{"lumber mill assaulted",383428,15004,"monster",0,1,71139,"In Arathi Basin, assault the Lumber Mill by interacting with its enemy banner.",{[71139]=true,[71346]=true}},{"blacksmith assaulted",383429,15002,"monster",0,1,71139,"In Arathi Basin, assault the Blacksmith by interacting with its enemy banner.",{[71139]=true,[71346]=true}},{"farm assaulted",383430,15003,"monster",0,1,71139,"In Arathi Basin, assault the Farm by interacting with its enemy banner.",{[71139]=true,[71346]=true}}},
    [8120]={"The Battle for Arathi Basin!","ffffffffffffffff","H",0,{"mine assaulted",383501,15005,"monster",0,1,71139,"In Arathi Basin, assault the Mine by interacting with its enemy banner.",{[71139]=true,[71309]=true,[71346]=true}},{"lumber mill assaulted",383502,15004,"monster",0,1,71139,"In Arathi Basin, assault the Lumber Mill by interacting with its enemy banner.",{[71139]=true,[71309]=true,[71346]=true}},{"blacksmith assaulted",383503,15002,"monster",0,1,71139,"In Arathi Basin, assault the Blacksmith by interacting with its enemy banner.",{[71139]=true,[71309]=true,[71346]=true}},{"stable assaulted",383504,15001,"monster",0,1,71139,"In Arathi Basin, assault the Stable by interacting with its enemy banner.",{[71139]=true,[71309]=true,[71346]=true}}},
    [9419]={"Scouring the Desert","ffffffffffffffff","A",0,{"return silithyst",381845,17090,"monster",0,1,71139,"Carry gathered Silithyst to the Silithyst Extractor, then report to Marshal Bluewall near Hive'Zora.",{[71139]=true,[71309]=true,[71346]=true}}},
    [9422]={"Scouring the Desert","ffffffffffffffff","H",0,{"deliver silithyst",381953,18199,"monster",0,1,71139,"Carry gathered Silithyst to the Silithyst Extractor, then report to General Kirika near Hive'Regal.",{[71139]=true,[71309]=true,[71346]=true}}},
    [92640]={"Desperate Times","ffffffffffffffff","",0,{"speak with valennia stormfist",465840,252383,"monster",0,1,71139,"Ask Valennia in Valanaar how to prepare the assault.",{[71139]=true,[71309]=true,[71346]=true}},{"recruit the windshapers",465809,251968,"monster",0,1,71139,"Explain Valennia's plan to Ayessa Dawnsinger to recruit the Windshapers.",{[71346]=true}},{"recruit the high order",465810,252475,"monster",0,1,71139,"Explain Valennia's plan to Elaadrin Evengale to recruit the High Order.",{[71346]=true}}},
    [92894]={"Bone Raising","ffffffffffffffff","",0,{"summon or slay haggard bones",465787,253446,"monster",0,10,71139,"Use the Enhanced Necromancy Staff on the half-raised undead in the Valley of Bones. Fight the ones that resist.",{[71139]=true,[71309]=true,[71346]=true}}},
    [93739]={"Exploring the Horde","0000000200000000","H",0,{"obtain instructions from nazgrel",467266,3230,"monster",0,1,71139,"Ask Nazgrel in Grommash Hold for the directions to the Horde leaders.",{[71139]=true,[71309]=true,[71346]=true}}},
    [93746]={"A Firm Response","aa2aaaaa4e0ab3b2","H",0,{"confront belathaan brightwish",467315,256247,"monster",0,1,71139,"Look for Belathaan on the road north from town toward the Shrine of Akir.",{[71139]=true,[71309]=true,[71346]=true}}},
    [93963]={"Exploring the Alliance","0000000100000000","A",0,{"receive instructions from randal emerson",479017,275491,"monster",0,1,71139,"Ask Randal Emerson for directions in the southern antechamber of Stormwind Keep.",{[71139]=true,[71309]=true,[71346]=true}}},
    [94727]={"Digging for Answers","aa2aaaaa4e0ab3b2","H",0,{"twilight miner convinced",469088,260931,"monster",0,1,71139,"Return to Sunnyglade and question a Twilight's Hammer miner about the dig.",{[71139]=true,[71309]=true,[71346]=true}}},
    [94888]={"No Soldier Left Behind","55155555b1354c4d","A",0,{"farholde scouts rescued",469299,272737,"monster",0,5,71139,"Get cage keys from Twilight Champions, then use them to free Farholde Scouts in the Twilight's Shroud.",{[71139]=true,[71309]=true,[71346]=true}}},
    [95925]={"Mapping the Way Forward","55155555b1354c4d","A",0,{"pillar of assimilation",471744,263458,"monster",0,1,71139,"Use the explorer's map at the Pillar of Assimilation in Shaper's Terrace.",{[71139]=true,[71309]=true,[71346]=true}},{"the achromatic crystal",471746,263277,"monster",0,1,71139,"Use the explorer's map at the Achromatic Crystal in Shaper's Terrace.",{[71139]=true,[71309]=true,[71346]=true}},{"the western gates",471870,263461,"monster",0,1,71139,"Use the explorer's map at the Western Gates in Shaper's Terrace.",{[71139]=true,[71309]=true,[71346]=true}},{"the regrowth vestibule",471871,263460,"monster",0,1,71139,"Use the explorer's map at the Regrowth Vestibule in Shaper's Terrace.",{[71139]=true,[71309]=true,[71346]=true}},{"the unearthed stone watcher",471872,263462,"monster",0,1,71139,"Look near the Western Gates for the Unearthed Stone Watcher. Use the explorer's map there.",{[71139]=true,[71309]=true,[71346]=true}}},
    [98067]={"Eyes of the Sentinels","55155555b1354c4d","A",0,{"cenarion hold depths entrance",476834,270418,"monster",0,1,71139,"Place a Sentinel Owl at the tunnel entrance on the north side of Darnassus.",{[71139]=true,[71346]=true}},{"darnassus bank",476835,270419,"monster",0,1,71139,"Place a Sentinel Owl at the bank near the center of Darnassus.",{[71139]=true,[71346]=true}},{"craftsman's terrace inn",476836,270420,"monster",0,1,71139,"Place a Sentinel Owl at the Craftsman's Terrace inn, in northeastern Darnassus.",{[71139]=true,[71346]=true}},{"city gate",476837,270421,"monster",0,1,71139,"Place a Sentinel Owl at the Darnassus city gate.",{[71139]=true,[71346]=true}}},
}
local function rankExactManualSceneHint(qid,o,p)
    if not p or not public(o,"table") or not public(o.finished,"boolean") or o.finished
        or not public(o.text,"string") or #o.text>190 or not english() then return end
    local caption=cleanObjective(o.text)
    if not caption then return end
    caption=caption:gsub("[%.!]+$","")
    local rule
    for i=5,#p do
        if nativeFieldMatch(o,p[i],caption) then
            if rule then return end
            rule=p[i]
        end
    end
    if not rule then return end
    if rule[10]=="event-credit" then
        for _,k in ipairs({"typeId","typeID"}) do
            local v=o[k]
            if not public(v,"nil") and (not public(v,"number") or v~=0) then return end
        end
    end
    local build,version=cohortClientBuild()
    if version~="1.60.1" or not build or rule[9][build]~=true then return end
    local Q=C_QuestLog
    if value(Q and Q.IsOnQuest,qid)~=true then return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local title=value(Q and Q.GetTitleForQuestID,qid)
    if not public(title,"string") or title~=p[1] or def and def[9]~=p[1] then return end
    for _,check in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted","IsComplete","ReadyForTurnIn"}) do
        local reader=Q and Q[check]
        if type(reader)=="function" then
            local ok,state=pcall(reader,qid)
            if not ok or not public(state,"nil") and not (public(state,"boolean") and state==false
                or public(state,"number") and state==0) then return end
        end
    end
    local faction=value(UnitFactionGroup,"player")
    local side=faction=="Alliance" and "A" or faction=="Horde" and "H"
    if not side or p[3]~="" and p[3]~=side then return end
    if type(UnitRace)~="function" then return end
    local ok,_,_,race=pcall(UnitRace,"player")
    if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
        or value(AT.QuestCatalogRaceAllows,p[2],race,side=="H" and 2 or 1)~=true then return end
    if p[4]>0 then
        if type(UnitClass)~="function" then return end
        local ok,_,_,id=pcall(UnitClass,"player")
        if not ok or not pos(id) or id~=p[4] then return end
    end
    return rule[8]
end

function AT.GetRankQuestManualSceneHint(qid,o)
    return rankExactManualSceneHint(qid,o,pos(qid) and manualSceneCredits[qid])
end

function AT.GetRankQuestVerifiedObjectiveDirection(qid,o,list)
    local p=pos(qid) and rankPassiveFieldDirections[qid]
    if not p or not public(list,"table") or #list>32 then return end
    if not public(o,"table") then return end
    for _,key in ipairs({"typeId","typeID"}) do
        local typ=o[key]
        if not public(typ,"nil") and (not public(typ,"number") or typ~=0) then return end
    end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not def or def[5]~=p[2] then return end
    local note=rankExactManualSceneHint(qid,o,p)
    if not note then return end
    local wanted=cleanObjective(o.text)
    if not wanted then return end
    wanted=wanted:gsub("[%.!]+$","")
    local identical,seen=0,0
    for _,candidate in ipairs(list) do
        if not public(candidate,"table") or not public(candidate.type,"string")
            or not (public(candidate.text,"nil") or public(candidate.text,"string")) then return end
        if candidate==o then seen=seen+1 end
        if candidate.type==o.type then
            local caption=cleanObjective(candidate.text)
            if caption and caption:gsub("[%.!]+$","")==wanted then identical=identical+1 end
        end
    end
    if identical==1 and seen==1 then return note end
end

-- Item use, event setup and conversation context from exact b71346 English
-- native quest briefing/objectives (Efficient Games, CC BY 4.0). These are
-- instructions for held counters, never evidence of the item being carried,
-- a ready-to-interact NPC, a target, a route or a completed prerequisite.
do
    local notes={
        -- Exact Forever b71346 held, hands-on counters missing their manual next action.
        -- Native quest text (Efficient Games, CC BY 4.0); no capture status, waypoint or target.
        [974]={974,"Finding the Source",490,"ffffffffffffffff","",0,{{380862,10541,0,1,"find the hottest area of fire plume ridge",0,"In Un'Goro Crater, use Krakle's Thermometer at hot spots on Fire Plume Ridge until you find the hottest one."}},true},
        [7102]={7102,"Towers and Bunkers",2597,"ffffffffffffffff","A",0,{{383788,13778,0,1,"banner destroyed",0,"In Alterac Valley, enter a Horde-controlled tower or bunker and pull out the banner inside. You do not need to wait for the structure to be destroyed."}},true},
        [8306]={8306,"Into The Maw of Madness",1377,"ffffffffffffffff","",0,{{382291,15215,0,1,"the fate of mistress natalia mar'alith",0,"Before searching Hive'Regal in southern Silithus for Mistress Natalia, speak to the dwarves at Bronzebeard's camp for advice."}},true},
        [91770]={91770,"Bark Bite",616,"ffffffffffffffff","",0,{{463415,248366,0,1,"fraxinus soothed",0,"Apply the supplied poultice to Fraxinus where his bark is split and leaking sap."}},true},
        [92528]={92528,"Among the Faithful",16593,"ffffffffffffffff","",0,{{464975,252078,0,1,"learn about the cultists' plans",0,"Look around Falaath Village in the Shen'dar Highlands for clues about the cult's plans."}},true},
        [92595]={92595,"The Windshapers",16593,"aa2aaaaa4e0ab3b2","H",0,{{465192,251902,0,1,"listen to illaya",0,"Speak with Illaya Amberwind and listen to her account of the Windshapers."}},true},
        [92708]={92708,"A Grand Adventure",16593,"aa2aaaaa4e0ab3b2","H",0,{{478339,273972,0,1,"listen to ayessa",0,"Speak with Ayessa Dawnsinger and listen to her plans for the missing wind spirits."}},true},
        [92709]={92709,"A Grand Adventure",16593,"55155555b1354c4d","A",0,{{478338,273972,0,1,"listen to elaadrin",0,"Speak with Elaadrin Evengale in Valanaar and listen to his account of the mission."}},true},
        [92872]={92872,"Dutiful Steps",45,"55155555b1354c4d","A",0,{{476295,269668,0,1,"pouch of tomb dust thrown into the sea behind stromgarde",0,"Go to the cliffs behind Stromgarde Keep and cast the Pouch of Tomb Dust into the Great Sea. Then return to the crypt."}},true},
        [95108]={95108,"Mystic Mix",616,"ffffffffffffffff","",0,{{470230,260373,0,1,"first cauldron destroyed",2,"Smash the first Deadwood Cauldron inside Deadwood Den. The Death Mystic kills have their own counter."},{470229,260374,0,1,"second cauldron destroyed",0,"Smash the second Deadwood Cauldron inside Deadwood Den. The Death Mystic kills have their own counter."}},true},
        [95262]={95262,"The Secret Prison",16620,"55155555b1354c4d","A",0,{{470213,264861,0,1,"learn what became of varian wrynn",1,"Read the Perfumed Note in Alcaz Prison to learn what happened to Varian. The Blazeroar objective is tracked separately."}},true},
        [95309]={95309,"No Orc Left Behind",16620,"aa2aaaaa4e0ab3b2","H",0,{{472860,257016,0,1,"find commander folkar",0,"Defeat Katerina the Cleaner in Alcaz Prison, then look for Commander Folkar. The native counter concerns finding Folkar."}},true},
        [95321]={95321,"Tazzik's Dues",16591,"ffffffffffffffff","",0,{{470255,260857,0,1,"tazzik confronted",0,"Return to Steamwheedle Port in Tanaris and confront Tazzik there, rather than looking for him at the arena."}},true},
        [95454]={95454,"The Honor of the Kor'kron",16620,"aa2aaaaa4e0ab3b2","H",0,{{472990,264861,0,1,"read the note on the ground",1,"Read the Perfumed Note on the ground in Alcaz Prison. The Blazeroar objective is tracked separately."}},true},
        [95534]={95534,"Strahnbrad Mystery",36,"ffffffffffffffff","",0,{{470850,217305,0,1,"discover the fiery mystery of strahnbrad",0,"Look into the old bellows at Strahnbrad, then report what you learn in town in Hillsbrad."}},true},
        [96435]={96435,"A Fitting End",616,"ffffffffffffffff","",0,{{474262,266513,0,1,"warlock bones thrown on slime altar",0,"Follow the road west from Felflick to the bone pile near the slime pools and throw the Warlock Bones there."}},true},
        [96979]={96979,"Sacred Refreshment",616,"ffffffffffffffff","",0,{{474629,267213,0,1,"galvinquam's drinking gourd refilled",2,"Fill Galvinquam Leafsyre's drinking gourd at the waterfall ahead in Mount Hyjal."}},true},
        [97222]={97222,"Gatehouse Goods",1519,"ffffffffffffffff","A",0,{{475500,268571,0,1,"gatehouse shipment delivered",2,"Carry the Gatehouse Shipment up the stairs inside Trias' Cheese and leave it outside the Gatehouse stockroom door."}},true},
        [97292]={97292,"Unending Torment",16611,"aa2aaaaa4e0ab3b2","H",0,{{475750,272513,0,1,"hissing serum administered",1,"Use the Hissing Serum on the apparatus dripping above Othmar's body, not on Othmar himself."}},true},
        [98059]={98059,"Hillsbrad's Hoard",267,"55155555b1354c4d","A",0,{{476843,270424,0,1,"sealed company request delivered to hillsbrad council",4,"Set the Sealed Company Request on the bookkeeping table inside Hillsbrad's town hall."}},true},
        [98386]={98386,"Alther's Mill",44,"ffffffffffffffff","A",0,{{477504,271912,0,6,"tarantula egg destroyed",0,"At Alther's Mill in Redridge, destroy the Tarantula Eggs separately. Greater Tarantula kills count toward the other objective."}},true},
        [434]={434,"The Attack!",1519,"ffffffffffffffff","A",0,{{380179,1754,0,1,"lord gregor lescovar slain",0,"If the encounter hasn’t started, wait in the garden for Lescovar and Marzon to finish talking before attacking."},{380180,1755,0,1,"marzon the silent blade slain",1,"If the encounter hasn’t started, wait in the garden for Lescovar and Marzon to finish talking before attacking."}}},
        [1955]={1955,"The Exorcism",0,"ffffffffffffffff","",8,{{381968,6549,0,1,"demon of the orb slain",0,"Let Tabetha release the demon from the orb, then defeat it before it retreats."}}},
        [4734]={4734,"Egg Freezing",1583,"ffffffffffffffff","",0,{{383216,12286,1,1,"eggscilloscope prototype",0,"Use the Eggscilloscope Prototype on a dragon egg in the Blackrock Spire Rookery."}}},
        [4771]={4771,"Dawn's Gambit",2057,"ffffffffffffffff","",0,{{383626,10432,0,1,"vectus slain",0,"Place Dawn's Gambit in Scholomance's Viewing Room before fighting Vectus."}}},
        [4961]={4961,"Cleansing of the Orb of Orahil",0,"ffffffffffffffff","",9,{{382125,6549,0,1,"demon of the orb slain",0,"Let Tabetha release the demon from the orb, then defeat it before it retreats."}}},
        [5321]={5321,"The Sleeper Has Awakened",148,"ffffffffffffffff","A",0,{{476783,11218,0,1,"kerlonian evershade",1,"Take the horn from the chest before escorting Kerlonian. Use it to wake him if he falls asleep."}}},
        [5384]={5384,"Kirtonos the Herald",2057,"ffffffffffffffff","",0,{{383006,10506,0,1,"kirtonos the herald slain",0,"Place the Blood of Innocents in the brazier on Scholomance's porch to summon Kirtonos."}}},
        [5621]={5621,"Garments of the Moon",0,"0000000000000008","A",5,{{382626,12429,0,1,"heal and fortify sentinel shaya",0,"Find the injured Sentinel Shaya south of Dolanaar. Cast Lesser Heal (Rank 2), then Power Word: Fortitude."}}},
        [6389]={6389,"A Plague Upon Thee",28,"ffffffffffffffff","A",0,{{383866,15044,1,1,"barrel of plagueland termites",0,"Release the termites inside Northridge Lumber Mill, then take the barrel to Nathaniel Dumah at Chillwind Camp."}}},
        [6390]={6390,"A Plague Upon Thee",28,"ffffffffffffffff","H",0,{{383889,15044,1,1,"barrel of plagueland termites",0,"Release the termites inside Northridge Lumber Mill, then take the barrel to Mickey Levine at the Bulwark."}}},
        [99435]={99435,"The Great Masquerade",1519,"ffffffffffffffff","A",0,{{480182,12580,0,1,"reginald's march",0,"Follow Reginald Windsor through Stormwind and protect him. Speak to Squire Rowe again if you lose contact."}}},
    }
    local subject={
        [0]=fieldNPCSubject,[1]=fieldItemSubject,[3]=fieldNPCSubject,
    }
    local function matches(o,p,r)
        if not public(o,"table") or not public(o.type,"string") or not public(o.finished,"boolean") or o.finished
            or not public(o.text,"string") or #o.text>170 then return end
        local k,t=o.type,r[3]
        if p[8] and k~="monster" then return end
        if t==0 and k~="monster" and k~="kill" or t==1 and k~="item"
            or t==3 and k~="talk" and k~="talkTo" then return end
        local clean=cleanObjective(o.text)
        if not clean or clean:gsub("[%.!]+$","")~=r[5] then return end
        for _,v in ipairs({"objectiveType","typeID","typeId"}) do
            local typed=o[v]
            if not public(typed,"nil") and (not public(typed,"number") or typed~=t) then return end
        end
        for _,slot in ipairs({"storageIndex","objectiveStorageIndex"}) do
            local i=o[slot]
            if not public(i,"nil") and (not public(i,"number") or i~=r[6]) then return end
        end
        if not nativeActionIdentity(o,fieldRecordFields,r[1]) or not nativeActionIdentity(o,fieldGenericSubject,r[2])
            or not nativeActionIdentity(o,subject[t],r[2]) or not nativeActionIdentity(o,{"questID","questId"},p[1]) then return end
        for _,f in ipairs(fieldTypedSubjects) do
            if f~=subject[t] then
                for _,key in ipairs(f) do if not public(o[key],"nil") then return end end
            end
        end
        for item in o.text:gmatch("|Hitem:(%d+)") do if t~=1 or tonumber(item)~=r[2] then return end end
        local req,got=o.numRequired,o.numFulfilled
        if not public(req,"nil") and (not public(req,"number") or req~=r[4])
            or not public(got,"nil") and (not public(got,"number") or got<0 or got%1~=0 or got>=r[4]) then return end
        if t~=3 and (not public(req,"number") or not public(got,"number")) then return end
        local a,b=o.text:match("(%d+)%s*/%s*(%d+)")
        if a and (tonumber(b)~=r[4] or tonumber(a)~=(got or 0)) then return end
        return true
    end
    function AT.GetRankQuestNativeActionNote(qid,o,list)
        local p=pos(qid) and notes[qid]
        if not p or not public(list,"table") or #list<1 or #list>25 or not english() then return end
        local build,version=cohortClientBuild()
        if build~=71346 or version~="1.60.1" then return end
        local Q=C_QuestLog
        if value(Q and Q.IsOnQuest,qid)~=true then return end
        if p[8] and (value(Q.ReadyForTurnIn,qid)~=false or value(Q.IsQuestFlaggedCompleted,qid)~=false) then return end
        local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
        if not def or def[9]~=p[2] or def[3]~=p[3] or def[5]~=p[4] or value(Q.GetTitleForQuestID,qid)~=p[2] then return end
        local index=value(Q.GetLogIndexForQuestID,qid)
        local info=pos(index) and value(Q.GetInfo,index)
        if not public(info,"table") or not pos(info.questID) or info.questID~=qid
            or not public(info.title,"string") or info.title~=p[2] then return end
        for _,field in ipairs({"isHidden","isHeader","isComplete"}) do
            local bit=info[field]
            if not public(bit,"nil") and (not public(bit,"boolean") or bit) then return end
        end
        for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted","IsComplete","ReadyForTurnIn"}) do
            local reader=Q[key]
            if type(reader)=="function" then
                local ok,v=pcall(reader,qid)
                if not ok or not public(v,"nil") and not (public(v,"boolean") and not v or public(v,"number") and v==0) then return end
            end
        end
        local faction=value(UnitFactionGroup,"player")
        local side=faction=="Alliance" and "A" or faction=="Horde" and "H"
        if not side or p[5]~="" and side~=p[5] then return end
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or value(AT.QuestCatalogRaceAllows,p[4],race,side=="H" and 2 or 1)~=true then return end
        if p[6]>0 then
            if type(UnitClass)~="function" then return end
            local safe,_,_,klass=pcall(UnitClass,"player")
            if not safe or not pos(klass) or klass~=p[6] then return end
        end
        for _,r in ipairs(p[7]) do
            if matches(o,p,r) then
                local found=0
                for _,candidate in ipairs(list) do
                    if not public(candidate,"table") or not public(candidate.type,"string")
                        or not (public(candidate.text,"string") or public(candidate.text,"nil")) then return end
                    if candidate==o then found=found+1
                    else
                        if p[8] then
                            for _,key in ipairs(fieldRecordFields) do
                                local alias=candidate[key]
                                if not public(alias,"nil") and (not pos(alias) or alias==r[1]) then return end
                            end
                        end
                        local caption=cleanObjective(candidate.text)
                        if caption and caption:gsub("[%.!]+$","")==r[5] then return end
                    end
                end
                if found==1 then return r[7] end
            end
        end
    end
end

-- Exact item collection places named in the native b71346 quest briefing
-- (Efficient Games, CC BY 4.0). No creature ID, map point, chance, or action.
do
    local catalog={
        [559]={559,"Farren's Proof",267,"ffffffffffffffff","A",{{381400,3716,10,0,"murloc head","Collect these from the murlocs on the Western Strand. Southshore is the hand-in."}}},
        [645]={645,"Trol'kalar",45,"aa2aaaaa4e0ab3b2","H",{{380934,4467,1,0,"sigil of ignaeus","The Sigil breaks the wards on Trollbane’s tomb in the Sanctum behind Stromgarde’s chapel."}}},
        [662]={662,"Deep Sea Salvage",45,"ffffffffffffffff","",{{380613,4487,1,0,"maiden's folly charts","Search the sunken Maiden’s Folly in the reef for its charts, not the Spirit of Silverpine."},{380614,4489,1,1,"maiden's folly log","Search the sunken Maiden’s Folly in the reef for its log, not the Spirit of Silverpine."},{380615,4488,1,2,"spirit of silverpine charts","Search the sunken Spirit of Silverpine in the reef for its charts, not the Maiden’s Folly."},{380616,4490,1,3,"spirit of silverpine log","Search the sunken Spirit of Silverpine in the reef for its log, not the Maiden’s Folly."}}},
        [959]={959,"Trouble at the Docks",718,"ffffffffffffffff","",{{380999,5334,1,0,"99-year-old port","Look for Mad Magglish in the Wailing Caverns; Bigglefuzz is back at Ratchet."}}},
        [978]={978,"Moontouched Wildkin",702,"ffffffffffffffff","A",{{380964,12383,10,0,"moontouched feather","Pick up fallen feathers on the ground in Winterspring. Erelas Ambersky is the Rut’theran Village hand-in."}}},
        [1003]={1003,"Buzzbox 525",148,"ffffffffffffffff","A",{{380986,5414,4,0,"grizzled scalp","Look for Grizzled Thistle Bears south of Auberdine, then put their scalps into Buzzbox 525."}}},
        [1049]={1049,"Compendium of the Fallen",796,"00000002000000a2","H",{{381129,5535,1,0,"compendium of the fallen","Search inside Scarlet Monastery in Tirisfal Glades for the book; Sage Truthseeker is in Thunder Bluff."}}},
        [1050]={1050,"Mythology of the Titans",796,"ffffffffffffffff","A",{{381122,5536,1,0,"mythology of the titans","Look in the Scarlet Monastery library for the book. Ironforge is the hand-in."}}},
        [1080]={1080,"Covert Ops - Beta",406,"ffffffffffffffff","A",{{380924,5717,1,0,"venture co. letters","Find the letters in Windshear Mine at the east end of Windshear Crag; use the supplied instructions to set the distraction."}}},
        [1360]={1360,"Reclaimed Treasures",1517,"ffffffffffffffff","A",{{381404,8027,1,0,"krom stoutarm's treasure","Open Krom Stoutarm’s labeled chest at the end of the North Common Hall in Uldaman."}}},
        [2040]={2040,"Underground Assault",1581,"ffffffffffffffff","A",{{381849,7365,1,0,"gnoam sprecklesprocket","Recover the power supply from the working goblin shredder in the Deadmines; it is needed later in Gnomeregan."}}},
        [2204]={2204,"Restoring the Necklace",1517,"55155555b1354c4d","A",{{381621,7672,1,0,"shattered necklace power source","Recover the power source from the strongest construct in Uldaman, then take it to Talvash del Kissel in Ironforge."}}},
        [3822]={3822,"Krom'Grul",46,"ffffffffffffffff","H",{{381499,11058,1,0,"sha'ni's nose-ring","Search the caves and mines of Dreadmaul Rock for Krom’Grul, who has the nose ring."}}},
        [4063]={4063,"The Rise of the Machines",1584,"ffffffffffffffff","",{{383356,11268,1,0,"head of argelmach","Recover the head from Golem Lord Argelmach in Blackrock Depths."},{383357,11269,10,1,"intact elemental core","Collect the cores from the Ragereaver Golems and Warbringer Constructs guarding Argelmach in Blackrock Depths."}}},
        [4293]={4293,"A Sample of Slime...",1497,"ffffffffffffffff","H",{{383584,12234,5,0,"corrupted felwood sample","Collect slime samples in Felwood, then test them beside Chemist Fuely in the Undercity for the required corrupted samples."}}},
        [4294]={4294,"... and a Batch of Ooze",1497,"ffffffffffffffff","H",{{383227,12236,5,0,"pure un'goro sample","Collect slime samples in Un’Goro Crater, then test them beside Chemist Fuely in the Undercity for the required pure samples."}}},
        [5212]={5212,"The Flesh Does Not Lie",2017,"ffffffffffffffff","",{{382779,13174,20,0,"plagued flesh sample","Collect the flesh samples inside Stratholme. Betina Bigglezink is not where the samples come from."}}},
        [5381]={5381,"Hand of Iruxos",405,"ffffffffffffffff","H",{{383299,13542,1,0,"demon box","Use the Demon Pick on the red crystal in Thunder Axe Fortress to reach the Demon Box."},{383300,14523,1,1,"demon pick","Keep the Demon Pick for the red crystal and return it with the Demon Box to Taiga Wisemane."}}},
        [6135]={6135,"Duskwing, Oh How I Hate Thee...",139,"ffffffffffffffff","H",{{383449,15850,1,0,"patch of duskwing's fur","Look for Duskwing roaming north of Marris Stead. Recover the fur after defeating him."}}},
        [6502]={6502,"Drakefire Amulet",1583,"ffffffffffffffff","H",{{383849,16663,1,0,"blood of the black dragon champion","Find General Drakkisath in his throne room beyond the Halls of Ascension in Blackrock Spire."}}},
        [7068]={7068,"Shadowshard Fragments",2100,"ffffffffffffffff","H",{{384055,17756,10,0,"shadowshard fragment","Look for the purple rock creatures inside Maraudon. Uthel’nay is the Orgrimmar hand-in."}}},
        [7070]={7070,"Shadowshard Fragments",2100,"ffffffffffffffff","A",{{384275,17756,10,0,"shadowshard fragment","Look for the purple rock creatures inside Maraudon. Archmage Tervosh is the Theramore hand-in."}}},
        [7721]={7721,"Fuel for the Zapping",357,"ffffffffffffffff","",{{384151,18958,10,0,"water elemental core","Collect the cores from Sea Elementals and Sea Sprays along the Forgotten Coast of Feralas."}}},
        [8949]={8949,"Falrin's Vendetta",2557,"ffffffffffffffff","",{{381816,21982,25,0,"ogre warbeads","Either Dire Maul or Blackrock Spire ogres can supply these beads. Take them to Falrin in the Dire Maul Athenaeum."}}},
        [8970]={8970,"I See Alcaz Island In Your Future...",2079,"ffffffffffffffff","",{{384689,22094,20,0,"bloodkelp","Collect Bloodkelp from the Strashaz naga on Alcaz Island off Dustwallow Marsh. Blackrock Mountain is the hand-in."}}},
        [89037]={89037,"Murloc Thieves",16,"55155555b1354c4d","A",{{459545,238385,1,0,"memory crystal","Razorgill has the Memory Crystal. Look near the Tower of Eldara on the coast of Azshara’s northern peninsula."}}},
        [91725]={91725,"Stolen Enchanting Supplies",12,"ffffffffffffffff","A",{{463308,247805,5,2,"stolen enchanting supplies","Search the gnoll camps around Stone Cairn Lake. Blixie near the Tower of Azora is the hand-in."}}},
        [91732]={91732,"Good Steel",12,"ffffffffffffffff","A",{{463347,247816,4,0,"mining tools","Look deeper inside Jasperlode Mine for the picks. Return them to Eastvale Logging Camp."}}},
        [92834]={92834,"Avenged Tenfold",16593,"55155555b1354c4d","A",{{465649,255658,10,1,"al'aketh windstone charm","Look for Al’Aketh cultists north of Valanaar, at Gustberry Fields or the Shrine of Akir."}}},
        [93831]={93831,"Sweetpaw Jam",616,"ffffffffffffffff","",{{470335,262818,30,0,"bear berries","Look for reddish Bear Berries near the shade of trees in Mount Hyjal."}}},
        [94975]={94975,"A Token of Vengeance",16842,"aa2aaaaa4e0ab3b2","H",{{469490,267091,15,0,"cultist ear","Collect the ears from Twilight’s Hammer cultists inside Krol’dok Stronghold."}}},
        [94983]={94983,"Twilight Mementos",16842,"55155555b1354c4d","A",{{469528,267234,8,0,"twilight bangle","Collect the bangles from Twilight’s Hammer cultists inside Krol’dok Stronghold."}}},
        [95041]={95041,"Data Hoarders",1,"ffffffffffffffff","",{{469660,267413,7,0,"gnomeregan archival data","Search the snow outside Gnomeregan for the missing punch cards; this collection does not send you into the dungeon."}}},
        [95216]={95216,"The New Plague",16611,"aa2aaaaa4e0ab3b2","H",{{474185,275443,1,0,"highly toxic strain","Witherfang is in the Ruins of Lordaeron above Undercity. Theodore Griffs in Undercity is the hand-in."}}},
        [95425]={95425,"Unworthy Champion",16591,"aa2aaaaa4e0ab3b2","H",{{470558,269257,1,0,"skullbasher","Find Klunk in the cave east toward the water, according to Clugfist. Recover his weapon from Klunk."}}},
        [95773]={95773,"Enemies in the Water",33,"aa2aaaaa4e0ab3b2","H",{{471244,270305,10,4,"brinescale trident","Search the offshore troll ruins near the ocean floor for Brinescale Skirmishers."}}},
        [95788]={95788,"Magics of the Drowned City",16550,"55155555b1354c4d","A",{{471385,270343,5,4,"i'lalai fetish","Look for troll fetishes inside the Drowned City of I’lalai."}}},
        [95789]={95789,"Shady Saltseers",16550,"ffffffffffffffff","",{{471326,270333,10,4,"voodoo-infused artifact","Recover the artifacts from Saltseer pirates inside the Drowned City."}}},
        [96403]={96403,"Important Heirlooms",16919,"ffffffffffffffff","",{{473157,274289,8,0,"dwarven heirloom","Search the vaults of the Hall of Thanes for the lost dwarven heirlooms."}}},
        [96772]={96772,"The Dragon's Journal",16620,"55155555b1354c4d","A",{{475392,276890,1,0,"recover the journal","Look deep inside the prison beneath Alcaz Island for the journal in draconic script."}}},
        [96773]={96773,"The Coldbringer's Eye",722,"55155555b1354c4d","A",{{475419,276916,1,0,"the coldbringer's eye","Recover the scrying orb from deep inside the quilboar lair in Razorfen Downs."}}},
        [96774]={96774,"Ancient Gurubashi Idol",16550,"aa2aaaaa4e0ab3b2","H",{{475468,276894,1,0,"ancient gurubashi idol","Mazu’kon points to the priests inside the Drowned City."}}},
        [96776]={96776,"An'she's Radiance",2100,"aa2aaaaa4e0ab3b2","H",{{475473,277140,1,0,"an'she's radiance","In Maraudon, go past Earth Song Falls and look high in the giant-guarded chamber filled with white crystals."}}},
        [97130]={97130,"Ancient Gurubashi Secrets",16550,"55155555b1354c4d","A",{{475166,276894,1,0,"ancient gurubashi idol","Search the Drowned City for the ritual idol used by the Gurubashi witch doctors."}}},
        [97173]={97173,"Blackmaw Magic",16554,"55155555b1354c4d","A",{{475393,276893,1,0,"blackmaw ritual totem","Look for powerful Blackmaw shamans in Blackmaw Hold in the mountains overlooking Azshara."}}},
        [97196]={97196,"The Coldbringer's Eye",722,"aa2aaaaa4e0ab3b2","H",{{475472,276916,1,0,"the coldbringer's eye","Recover the orb from the lair of Amnennar the Coldbringer in Razorfen Downs."}}},
        [97198]={97198,"Blackmaw Magic",16554,"aa2aaaaa4e0ab3b2","H",{{475461,276893,1,0,"blackmaw ritual totem","Look for powerful Blackmaw shamans in Blackmaw Hold in the mountains overlooking Azshara."}}},
        -- Native container witnesses, Efficient Games CC BY 4.0.
        -- The optional final field is a verified carried container item.
        [540]={540,"Preserving Knowledge",267,"ffffffffffffffff","",{{381244,3659,1,1,"worn leather book","Look for a Weathered Bookcase for the Worn Leather Book."}}},
        [1089]={1089,"The Den",406,"ffffffffffffffff","H",{{380726,5689,1,0,"sleepers' key","Use the Gatekeeper's Key at the Sleepers' Cache inside Talon Den to find the Sleepers' Key."}}},
        [4005]={4005,"Aquementas",490,"ffffffffffffffff","",{{382692,11522,1,0,"silver totem of aquementas","Open Eridan's Supplies in your bags for the Book of Aquor, Silvery Claws and Irontree Heart. Use the book in Tanaris."}},11617},
        [5127]={5127,"The Demon Forge",1583,"ffffffffffffffff","",{{382241,12806,1,1,"unforged rune covered breastplate","Look for the separate Unforged Runic Breastplate object in Blackrock Spire. The pike has a different source."}}},
        [92609]={92609,"Feathers in Flight",616,"aa2aaaaa4e0ab3b2","H",{{465205,253341,9,0,"hyjal owl feather","Hyjal Owl Nest is also listed as a pickup source for these feathers."}}},
        -- Exact held interaction-item roles from the Forever b71346 briefings
        -- (Efficient Games, CC BY 4.0). A named pickup or destination is not
        -- evidence of a drop chance, dungeon floor, live spawn or route.
        [4121]={4121,"Precarious Predicament",1584,"ffffffffffffffff","H",{{383438,11286,1,0,"thorium shackles","Escort Grark Lorkrub through Blackrock Mountain toward Searing Gorge. Keep your Thorium Shackles for Lexlort; the quest is not asking you to loot Grark."}},nil,0},
        [78676]={78676,"The Eye of Bhossca",0,"ffffffffffffffff","",{{444792,210953,1,0,"eye of bhossca","Recover the Eye from Scarlet Monastery solo. The quest suggests a disguise from the grounds. Return it to C's dead drop near Pyrewood Village."}},nil,4},
        [80411]={80411,"The Talisman of Kazdor",0,"ffffffffffffffff","",{{447907,217609,1,1,"talisman of kazdor","Recover the Talisman from Zul'Farrak solo, then take it to Fahrad at Ravenholdt Manor before approaching Caius."}},nil,4},
        [92066]={92066,"The Twin Bears",16554,"ffffffffffffffff","",{{464116,249694,1,0,"totem of ursoc","Search inside Blackmaw Hold for the Totem of Ursoc, then bring it to Lorekeeper Nok at Ursolan."},{464117,249693,1,1,"totem of ursol","Search inside Blackmaw Hold for the separate Totem of Ursol, then bring it to Lorekeeper Nok at Ursolan."}},nil,0},
        [93604]={93604,"Agamaggan's Blood",722,"ffffffffffffffff","",{{466969,260237,1,0,"virulent blood of agamaggan","Find the Virulent Blood of Agamaggan in the elite area outside Razorfen Downs. Regular Blood of Agamaggan from Razorfen Kraul will not count."}},nil,0},
        [76156]={76156,"Stalk With The Earthmother",215,"0000000000000020","H",{{436338,206157,5,0,"seaforium mining charge","Use the supplied disguise to get past the guards. Look in carts of blasting supplies inside the Venture Company mine southeast of Thunder Bluff."}},nil,4},
        [65602]={65602,"What Is Love?",0,"ffffffffffffffff","A",{{423141,190309,1,0,"wooden figurine","Look in the house among the trees past Maestra's Post in western Ashenvale. Gakin in Stormwind is the hand-in, not the source."}},nil,9},
        [93546]={93546,"Spectral Iron Ore",16651,"ffffffffffffffff","",{{466722,259226,10,0,"spectral iron ore","Vindael supplies a ghostly pickaxe. Look for Spectral Iron Deposits around Shen'dralas, not ordinary ore veins."}},nil,0},
        [96010]={96010,"Fragments of the Pylons",16651,"ffffffffffffffff","",{{471806,255656,1,1,"pylon fragment","For the Pylon Fragment, look for the east-side Pylon Shard object in the centaur villages. The west-side object has the same name but is separate."},{471807,255657,1,2,"pylon shard","For the Pylon Shard item, look for the west-side Pylon Shard object in the centaur villages, not the same-named one on the east side."}},nil,0},
        [96782]={96782,"Covert Extraction",0,"ffffffffffffffff","",{{474299,275635,1,1,"blade of house perenolde","Search the towers among the ruins of Alterac for the blade. The quest suggests sneaking past the ogres."},{474190,275636,1,0,"royal aegis of perenolde","Search the towers among the ruins of Alterac for the separate Royal Aegis. The quest suggests sneaking past the ogres."}},nil,4},
        [98293]={98293,"Forced Disarmament",11,"55155555b1354c4d","A",{{477300,280369,30,0,"dragonmaw armaments","Pick up weapons from the Dragonmaw armament stockpiles at Dragonmaw Retreat. Captain Stoutfist in Menethil Keep is the hand-in."}},nil,0},
    }
    function AT.GetRankQuestAuthoredCollectionPlace(qid,item,o,list)
        local p=pos(qid) and catalog[qid]
        if not p or not pos(item) or not english() or not public(o,"table") or not public(list,"table")
            or #list<1 or #list>25 or not public(o.finished,"boolean") or o.finished
            or not public(o.text,"string") or #o.text>190 then return end
        local caption=cleanObjective(o.text)
        if not caption then return end
        caption=caption:gsub("[%.!]+$","")
        local r
        for _,rule in ipairs(p[6]) do
            if item==rule[2] and caption==rule[5] then if r then return end;r=rule end
        end
        if not r or not public(o.type,"string") or o.type~="item"
            or not nativeActionIdentity(o,fieldRecordFields,r[1]) or not nativeActionIdentity(o,fieldGenericSubject,item)
            or not nativeActionIdentity(o,fieldItemSubject,item) or not nativeActionIdentity(o,{"questID","questId"},qid) then return end
        for _,key in ipairs({"objectiveType","typeId","typeID"}) do
            local v=o[key]
            if not public(v,"nil") and (not public(v,"number") or v~=1) then return end
        end
        for _,key in ipairs({"storageIndex","objectiveStorageIndex"}) do
            local v=o[key]
            if not public(v,"nil") and (not public(v,"number") or v~=r[4]) then return end
        end
        for _,fields in ipairs(fieldTypedSubjects) do
            if fields~=fieldItemSubject then
                for _,key in ipairs(fields) do if not public(o[key],"nil") then return end end
            end
        end
        for linked in o.text:gmatch("|Hitem:(%d+)") do if tonumber(linked)~=item then return end end
        local need,done=o.numRequired,o.numFulfilled
        if not public(need,"number") or need~=r[3] or not public(done,"number") or done%1~=0 or done<0 or done>=need then return end
        local a,b=o.text:match("(%d+)%s*/%s*(%d+)")
        if a and (tonumber(a)~=done or tonumber(b)~=need) then return end
        local found=0
        for _,sibling in ipairs(list) do
            if not public(sibling,"table") or not (public(sibling.text,"nil") or public(sibling.text,"string")) then return end
            if sibling==o then found=found+1 else
                local other=cleanObjective(sibling.text)
                if other and other:gsub("[%.!]+$","")==caption then return end
            end
        end
        if p[8] then
            local entries=0
            for key,sibling in pairs(list) do
                if not pos(key) or key>#list or not public(sibling,"table") then return end
                entries=entries+1
                if sibling~=o then
                    for _,alias in ipairs(fieldRecordFields) do
                        local rec=sibling[alias]
                        if not public(rec,"nil") and (not pos(rec) or rec==r[1]) then return end
                    end
                end
            end
            if entries~=#list then return end
        end
        if found~=1 then return end
        local build,version=cohortClientBuild()
        if build~=71346 or version~="1.60.1" then return end
        local Q=C_QuestLog
        if value(Q and Q.IsOnQuest,qid)~=true or value(Q.ReadyForTurnIn,qid)~=false then return end
        local title=value(Q.GetTitleForQuestID,qid)
        local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
        if not public(title,"string") or title~=p[2] or not def or def[9]~=p[2] or def[3]~=p[3] or def[5]~=p[4] then return end
        local index=value(Q.GetLogIndexForQuestID,qid)
        local info=pos(index) and value(Q.GetInfo,index)
        if not public(info,"table") or not pos(info.questID) or info.questID~=qid
            or not public(info.title,"string") or info.title~=title then return end
        for _,key in ipairs({"isHidden","isHeader","isComplete"}) do
            local v=info[key]
            if not public(v,"nil") and (not public(v,"boolean") or v) then return end
        end
        for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted","IsComplete"}) do
            local reader=Q[key]
            if type(reader)=="function" then
                local ok,v=pcall(reader,qid)
                if not ok or not public(v,"nil") and not (public(v,"boolean") and not v or public(v,"number") and v==0) then return end
            end
        end
        local side=value(UnitFactionGroup,"player")
        local key=side=="Alliance" and "A" or side=="Horde" and "H"
        if not key or p[5]~="" and key~=p[5] or type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or value(AT.QuestCatalogRaceAllows,p[4],race,key=="H" and 2 or 1)~=true then return end
        if p[8] and p[8]>0 then
            local reader=UnitClass
            if type(reader)~="function" then return end
            local known,_,_,class=pcall(reader,"player")
            if not known or not pos(class) or class~=p[8] then return end
        end
        if p[7] then
            local read=C_Item and C_Item.GetItemCount or GetItemCount
            local carried=value(read,p[7],false,false,false,false)
            if not pos(carried) then return end
            if qid==4005 then
                local missing=false
                for _,ingredient in ipairs({11169,11172,11173}) do
                    local count=value(read,ingredient,false,false,false,false)
                    if not public(count,"number") or count<0 or count>=math.huge or count%1~=0 then return end
                    if count==0 then missing=true end
                end
                if not missing then return end
            end
        end
        return r[6]
    end
end


-- Exact Forever quest-briefing landmarks for held Incursion battle and rescue
-- objectives (Efficient Games CC BY 4.0, b71346 English). This is a read-only
-- checklist note, not a layer, portal, route or new combat/NPC target.
do
    local missions={
        [81730]={"Duskwood Mission I: Defeat Worgen",10,"Hunt the worgen at the Rotting Orchard inside the Duskwood Nightmare Incursion.",{{448713,221171,10,0,"nightmare runner slain"},{448714,221172,10,5,"nightmare weaver slain"}}},
        [81731]={"Duskwood Mission II: Defeat Ogres",10,"Hunt the ogres inside the Nightmare Incursion at the Vul’gol Ogre Mound.",{{448715,221174,3,1,"deranged ogre slain"},{448716,221175,3,2,"demented fire weaver slain"}}},
        [81732]={"Duskwood Mission III: Defeat Dragonkin",10,"Look at the Yorgen Farmstead inside the Duskwood Nightmare Incursion.",{{448717,221200,3,0,"wyrmkin terrorwalker slain"},{448718,221176,10,3,"nightterror whelp slain"}}},
        [81742]={"Duskwood Mission XIII: Defeat Ylanthrius",10,"Find Ylanthrius in the Yorgen Farmstead field inside the Nightmare Incursion.",{{448730,221204,1,1,"ylanthrius slain"}}},
        [81744]={"Duskwood Mission XV: Defeat Amokarok",10,"Look for Amokarok at the campsite near the Rotting Orchard barn inside the Incursion.",{{448736,221207,1,1,"amokarok slain"}}},
        [81745]={"Duskwood Mission XVI: Rescue Kroll Mountainshade",10,"Find sleeping Kroll in the Rotting Orchard guest house inside the Incursion. Escort him to safety.",{{448737,221210,1,0,"rescue kroll mountainshade"}}},
        [81746]={"Duskwood Mission XVII: Rescue Alara Grovemender",10,"Find sleeping Alara in the Yorgen Farmstead stable inside the Incursion. Escort her to safety.",{{448738,221215,1,1,"rescue alara grovemender"}}},
        [81747]={"Duskwood Mission XVIII: Rescue Elenora Marshwalker",10,"Find Elenora at the ruined farmhouse near Vul’gol Ogre Mound inside the Incursion. Escort her to safety.",{{448739,221216,1,0,"rescue elenora marshwalker"}}},
        [81770]={"Ashenvale Mission III: Defeat Dragonkin",331,"Look for the dragonkin at Forest Song inside the Ashenvale Nightmare Incursion.",{{448804,221259,3,1,"wyrmkin nightstalker slain"},{448805,221260,10,2,"terror whelp slain"}}},
        [81786]={"Hinterlands Mission I: Defeat Moonkin",47,"Find the Fallen Moonkin at Skulk Rock inside the Hinterlands Nightmare Incursion.",{{448821,221330,20,1,"fallen moonkin slain"}}},
        [81787]={"Hinterlands Mission II: Defeat Giant Turtles",47,"Look for the turtles at Shaol’watha inside the Hinterlands Nightmare Incursion.",{{448822,221328,20,0,"dreamwater visejaw slain"}}},
        [81788]={"Hinterlands Mission III: Defeat Dragonkin",47,"Look for the dragonkin at Agol’watha inside the Hinterlands Nightmare Incursion.",{{448823,221326,10,1,"wrath whelp slain"},{448824,221325,3,2,"wyrmkin starhunter slain"}}},
        [81838]={"Hinterlands Mission XIV: Defeat Doomkin",47,"Find Doomkin on the deep ledge inside Skulk Rock in the Nightmare Incursion.",{{448878,221333,1,0,"doomkin slain"}}},
        [81839]={"Hinterlands Mission XV: Defeat Ghamoo-Raja",47,"Look for Ghamoo-Raja in the Shaol’watha courtyard inside the Nightmare Incursion.",{{448882,221334,1,1,"ghamoo-raja slain"}}},
        [81850]={"Hinterlands Mission XVI: Rescue Elianar Shadowdrinker",47,"Find Elianar at the troll fortification by Agol’watha inside the Incursion. Escort the druid to safety.",{{448889,221335,1,0,"rescue elianar shadowdrinker"}}},
        [81851]={"Hinterlands Mission XVII: Rescue Serlina Starbright",47,"Find Serlina at the troll fortification nearest Shaol’watha inside the Incursion. Escort her to safety.",{{448890,221336,1,1,"rescue serlina starbright"}}},
        [81855]={"Feralas Mission I: Defeat Children of Cenarius",357,"Look for the targets at the Twin Colossals inside the Feralas Nightmare Incursion.",{{448899,221375,10,0,"lost daughter slain"},{448900,221377,10,2,"vengeful son slain"}}},
        [81857]={"Feralas Mission III: Defeat Dragonkin",357,"Look for the dragonkin at Oneiros inside the Feralas Nightmare Incursion.",{{448903,221369,10,0,"frenzied whelp slain"},{448904,221367,3,2,"wyrmkin berserker slain"}}},
        [81868]={"Feralas Mission XIII: Defeat Tyrannikus",357,"Find Tyrannikus at the ruined temple at Oneiros inside the Nightmare Incursion.",{{448927,221393,1,0,"tyrannikus slain"}}},
        [81871]={"Feralas Mission XV: Defeat Slirena",357,"Look for Slirena near the ziggurat at the Ruins of Ravenwind inside the Nightmare Incursion.",{{448931,221391,1,0,"slirena slain"}}},
        [81872]={"Feralas Mission XVI: Rescue Mellias Earthtender",357,"Find Mellias by the stairs at Jademir Lake in Oneiros inside the Incursion. Escort the druid to safety.",{{448933,221395,1,1,"rescue mellias earthtender"}}},
        [81873]={"Feralas Mission XVII: Rescue Nerene Brooksinger",357,"Find Nerene at the Twin Colossals campfire inside the Incursion. Escort the druid to safety.",{{448934,221398,1,0,"rescue nerene brooksinger"}}},
        [81874]={"Feralas Mission XVIII: Rescue Jamniss Treemender",357,"Find Jamniss at the north edge of the Ruins of Ravenwind inside the Incursion. Escort her to safety.",{{448935,221399,1,1,"rescue jamniss treemender"}}},
    }
    local function clearStatus(Q,key,id)
        local read=Q[key]
        if not read then return true end
        if type(read)~="function" then return end
        local ok,s=pcall(read,id)
        return ok and (public(s,"nil") or public(s,"boolean") and not s or public(s,"number") and s==0)
    end
    function AT.GetRankQuestIncursionMissionStep(qid,list)
        local p=pos(qid) and missions[qid]
        if not p or not public(list,"table") or #list~=#p[4] or not english() then return end
        local build,version=cohortClientBuild()
        if build~=71346 or version~="1.60.1" then return end
        local Q=C_QuestLog
        local faction=value(UnitFactionGroup,"player")
        if faction~="Alliance" and faction~="Horde" then return end
        if value(Q and Q.IsOnQuest,qid)~=true or value(Q.GetTitleForQuestID,qid)~=p[1] then return end
        local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
        if not def or def[3]~=p[2] or def[9]~=p[1] or def[5]~="ffffffffffffffff" then return end
        local i=value(Q.GetLogIndexForQuestID,qid)
        local info=pos(i) and value(Q.GetInfo,i)
        if not public(info,"table") or not pos(info.questID) or info.questID~=qid or not public(info.title,"string") or info.title~=p[1] then return end
        for _,key in ipairs({"isHeader","isHidden","isComplete"}) do
            local s=info[key]
            if not public(s,"nil") and (not public(s,"boolean") or s) then return end
        end
        for _,key in ipairs({"IsFailed","IsQuestDisabledForSession","ReadyForTurnIn","IsComplete"}) do
            if not clearStatus(Q,key,qid) then return end
        end
        if type(Q.IsQuestFlaggedCompleted)=="function" then
            local ok,paid=pcall(Q.IsQuestFlaggedCompleted,qid)
            if not ok then return end
            if public(paid,"boolean") and paid or public(paid,"number") and paid==1 then
                if value(Q.IsRepeatableQuest,qid)~=true then return end
            elseif not (public(paid,"nil") or public(paid,"boolean") and not paid or public(paid,"number") and paid==0) then return end
        end
        local touched,open={},false
        for _,o in ipairs(list) do
            if not public(o,"table") or not public(o.type,"string") or o.type~="monster" and o.type~="kill"
                or not public(o.finished,"boolean") or not public(o.text,"string") or #o.text>190 then return end
            local caption=cleanObjective(o.text)
            local r
            for _,w in ipairs(p[4]) do
                if caption==w[5] then if r then return end;r=w end
            end
            if not r or touched[r[1]] then return end
            if not nativeActionIdentity(o,fieldRecordFields,r[1]) or not nativeActionIdentity(o,fieldGenericSubject,r[2])
                or not nativeActionIdentity(o,fieldNPCSubject,r[2]) or not nativeActionIdentity(o,{"questID","questId"},qid) then return end
            for _,fields in ipairs(fieldTypedSubjects) do
                if fields~=fieldNPCSubject then
                    for _,k in ipairs(fields) do if not public(o[k],"nil") then return end end
                end
            end
            for _,k in ipairs({"objectiveType","typeId","typeID"}) do
                local typ=o[k]
                if not public(typ,"nil") and (not public(typ,"number") or typ~=0) then return end
            end
            local storage=o.storageIndex
            if not public(storage,"nil") and (not public(storage,"number") or storage~=r[4]) then return end
            local have,need=o.numFulfilled,o.numRequired
            if not public(need,"number") or need~=r[3] or not public(have,"number") or have%1~=0 or have<0
                or o.finished and have~=need or not o.finished and have>=need then return end
            local a,b=o.text:match("(%d+)%s*/%s*(%d+)")
            if a and (tonumber(a)~=have or tonumber(b)~=need) then return end
            touched[r[1]]=true
            if not o.finished then open=true end
        end
        if open then return p[3] end
    end
end


-- Native b71346 objective instructions cross-checked against actual
-- progress observations. This is a passive note, never an actor or GPS pin.
do
    local authoredFieldAreas={
        -- Exact earlier outdoor object/item and chart observations plus current
        -- native pickup instructions. Efficient Games c1bf99bc / d74e9243,
        -- CC BY 4.0. No inferred live spawn, drop rate, pin or waypoint.
        [77]={"A Sticky Situation","ffffffffffffffff","H",47,{"hinterlands honey ripple",380096,8684,"item",1,10,71346,"Open the Horde supply crates around the abandoned base at Skulk Rock in the Hinterlands.",false,0,false}},
        [204]={"Bad Medicine","ffffffffffffffff","A",33,{"venom fern extract",381029,2634,"item",1,1,71346,"Search supply boxes in the Kurzen Compound for extract. The Medicine Men supply the separate remedies.",false,1,false}},
        [705]={"Pearl Diving","ffffffffffffffff","",3,{"blue pearl",380219,4611,"item",1,9,71346,"Open Giant Clams at the Vile Reef in Stranglethorn. The Badlands is the hand-in.",false,0,false}},
        [1187]={"Razzeric's Tweaking","ffffffffffffffff","",400,{"seaforium booster",381500,5862,"item",1,1,71346,"Look for the Gizmorium crate at the crashed zeppelin in Dustwallow Marsh, before returning to the Flats.",false,0,false}},
        [1501]={"Creature of the Void","ffffffffffffffff","H",0,{"tablet of verga",381642,6535,"item",1,1,71346,"Search the Burning Blade stash in Skull Rock, east of Orgrimmar.",false,0,false},class=9},
        [2746]={"Items of Some Consequence","ffffffffffffffff","A",1519,{"clara's fresh apple",381800,8683,"item",1,2,71346,"Look for Clara's Fresh Apples at her farm outside Stormwind. Silk Cloth is a separate requirement.",false,1,false}},
        [2987]={"Gordunni Cobalt","ffffffffffffffff","H",357,{"gordunni cobalt",382175,9463,"item",1,12,71346,"Look for blue-glowing mounds at the Gordunni Outpost north of Camp Mojache. Use Orwin's shovel to uncover the cobalt.",false,0,false}},
        [3161]={"Gahz'ridian","ffffffffffffffff","",440,{"gahz'ridian ornament",382197,8443,"item",1,30,71346,"Equip Marvon's detector to help locate the buried Gahz'ridian ornaments in Tanaris.",false,0,false}},
        [3444]={"The Stone Circle","ffffffffffffffff","",440,{"stone circle",382202,10556,"item",1,1,71346,"Open Marvon's Chest in his Ratchet workshop. Do not look for this pickup in the Sunken Temple.",false,0,false}},
        [4021]={"Counterattack!","ffffffffffffffff","H",17,{"piece of krom'zar's banner",383087,11227,"item",1,1,71346,"After defeating Warlord Krom'zar west of the Crossroads, look for his banner to take the required piece.",false,0,false}},
        [4767]={"Wind Rider","ffffffffffffffff","H",400,{"highperch wyvern egg",383544,12356,"item",1,10,71346,"Follow the canyon wall northwest from Freewind Post to the ramp into Highperch. Collect eggs there.",false,0,false}},
        [6621]={"King of the Foulweald","ffffffffffffffff","H",331,{"murgut's totem",382592,16976,"item",1,1,71346,"After the defense at the Foulweald village southeast of Astranaar, check Murgut's Totem Basket for the totem.",false,0,false}},
        [7839]={"Vilebranch Hooligans","ffffffffffffffff","H",47,{"slagtree's lost tools",384324,19033,"item",1,1,71346,"Search near Agol'watha and Shaol'watha in the northeastern Hinterlands; Skulk Rock is also listed.",false,0,false}},
        [7849]={"Separation Anxiety","ffffffffffffffff","H",47,{"huntsman malkhor's skull",383844,19069,"item",1,1,71346,"Find the Pile of Skulls near the refuse pit and wolf den at the top of Jintha'alor. The bones count separately.",false,0,false},{"huntsman malkhor's bones",383845,19070,"item",1,1,71346,"Find the Pile of Bones near the refuse pit and wolf den at the top of Jintha'alor. The skull counts separately.",false,1,false}},
        [87492]={"Uncanny Crystal","ffffffffffffffff","",490,{"damaged blue crystal",477374,280417,"item",1,1,71346,"Look for the damaged blue crystal among the unusual crystal growths in Un'Goro.",false,0,false}},
        [91733]={"Downstream","ffffffffffffffff","A",12,{"waterlogged axe",463348,247817,"item",1,1,71346,"Search downstream from Eastvale Logging Camp for the waterlogged tools washed into the river.",false,1,false},{"waterlogged saw",463349,247813,"item",1,1,71346,"Search downstream from Eastvale Logging Camp for the waterlogged tools washed into the river.",false,2,false}},
        [92519]={"Ward Restocking","aa2aaaaa4e0ab3b2","H",45,{"packaged tonics",464921,278462,"item",1,1,71346,"Pick up the packed tonics inside Jorell's lab at Go'shek Farm. Hammerfall is the hand-in.",false,0,false}},
        [93407]={"A Thorn in the Paw","ffffffffffffffff","",616,{"thorn seed",470404,263227,"item",1,18,71346,"Look for thorn bushes in the forests on Hyjal Summit to collect their seeds.",false,0,false}},
        [96825]={"This Fruit Could Bite Back","aa2aaaaa4e0ab3b2","H",14,{"prickly pear fruit",474461,275718,"item",1,8,71346,"Collect fruit from the cacti in the Razormane Grounds west of Razor Hill.",false,0,false}},
        [97047]={"The Cook in the Cage","ffffffffffffffff","A",33,{"kurzen fighter's uniform",474895,216617,"item",1,1,71346,"Search Kurzen Supply Crates in the compound for Wendel's disguise. The cage key is separate.",false,1,false}},
        [97225]={"Forgotten Loa Idols","ffffffffffffffff","H",14,{"forgotten loa idol",475463,277135,"item",1,8,71346,"Look for the scattered Loa Idols on the largest of the Echo Isles.",false,0,false}},
        [97253]={"Parts and Pieces","ffffffffffffffff","H",17,{"handful of complicated parts",475641,277331,"item",1,5,71346,"Recover the scattered machine parts in the upper pirate camp south of Ratchet. Wrenix is the return contact.",false,0,false}},
        [98404]={"The Great Windborne Cat Spirit","0000000300000000","",0,{"relic of the fang",477555,280502,"item",1,1,71346,"Find the relics inside Stormrage Barrow Den. The statue at the entrance offers temporary stealth.",false,0,false},{"relic of the claw",477556,280679,"item",1,1,71346,"Find the relics inside Stormrage Barrow Den. The statue at the entrance offers temporary stealth.",false,1,false},{"relic of the silent shadow",477557,280680,"item",1,1,71346,"Find the relics inside Stormrage Barrow Den. The statue at the entrance offers temporary stealth.",false,2,false},class=11},
        [99049]={"Threat from Below","aa2aaaaa4e0ab3b2","H",14,{"orcish dagger",479284,286012,"item",1,1,71346,"Search the wreckage around Heglan's skirmish for the Abandoned Dagger.",false,0,false},{"banner scrap",479285,286011,"item",1,1,71346,"Search the wreckage around Heglan's skirmish for the Strange Debris with the banner scrap.",false,1,false},{"broken bone trident",479286,286010,"item",1,1,71346,"Search the wreckage around Heglan's skirmish for the weapon piece, not the dagger or banner.",false,2,false}},
        -- Authored acquisition actions, corroborated by exact held item progress on
        -- the matching Forever chart. Historical witnesses are same typed quest/
        -- item/count/slot only; no drop rates, coordinates, or spawn guarantees.
        -- Efficient Games native exports (CC BY 4.0): current quest blob 6870e125...
        -- and observed chart extracts from revisions d74e9243 and c1bf99bc.
        [11]={"Riverpaw Gnoll Bounty","ffffffffffffffff","A",12,{"painted gnoll armband",380027,782,"item",1,8,71346,"Look for the Riverpaw camps south of the guard tower and around Stone Cairn Lake in Elwynn.",false,0,false}},
        [87]={"Goldtooth","ffffffffffffffff","A",12,{"bernice's necklace",380146,981,"item",1,1,71346,"Find the kobold Goldtooth near Fargodeep Mine; the necklace belongs to that creature.",false,0,false}},
        [88]={"Princess Must Die!","ffffffffffffffff","A",12,{"brass collar",380912,1006,"item",1,1,71346,"Find Princess at the Brackwell Pumpkin Patch beyond the Maclure Farm.",false,0,false}},
        [112]={"Collecting Kelp","ffffffffffffffff","A",12,{"crystal kelp frond",380094,1256,"item",1,4,71346,"Check the murlocs by Crystal Lake, east of Goldshire, for the kelp.",false,0,false}},
        [122]={"Underbelly Scales","ffffffffffffffff","A",44,{"underbelly whelp scale",379997,1221,"item",1,6,71346,"Search for black dragon whelps south of Lakeshire; their flight range varies.",false,0,false}},
        [398]={"WANTED: Maggot Eye","ffffffffffffffff","H",85,{"maggot eye's paw",380308,3635,"item",1,1,71346,"Find Maggot Eye near Garren's Haunt, north of Brill.",false,0,false}},
        [408]={"The Family Crypt","ffffffffffffffff","H",85,{"dargol's skull",380400,3082,"item",1,1,71346,"Look for Captain Dargol inside the Agamand Family Crypt, not among the ordinary ancestors outside.",false,2,false}},
        [424]={"Arugal's Folly","ffffffffffffffff","H",130,{"head of grimson",380536,3634,"item",1,1,71346,"Look for Grimson the Pale, the former foreman, inside Deep Elem Mine.",false,0,false}},
        [425]={"Ivar the Foul","ffffffffffffffff","H",130,{"ivar's head",380270,3621,"item",1,1,71346,"Search the barn at the Ivar Patch for Ivar the Foul.",false,0,false}},
        [437]={"The Dead Fields","ffffffffffffffff","H",130,{"essence of nightlash",381342,3622,"item",1,1,71346,"At the Dead Fields, defeat Rot Hide gnolls until Nightlash appears, then take her essence.",false,0,false}},
        [443]={"Rot Hide Ichor","ffffffffffffffff","H",130,{"rot hide ichor",380437,3236,"item",1,8,71346,"Find the Rot Hide gnolls on Fenris Isle, east of the Decrepit Ferry.",false,0,false}},
        [451]={"A Recipe For Death","ffffffffffffffff","H",130,{"lake skulker moss",380355,3256,"item",1,6,71346,"Search the islands of Lake Lordamere for Lake Skulkers. The Undercity contact is the hand-in.",false,0,false}},
        [479]={"Ambermill Investigations","ffffffffffffffff","H",130,{"dalaran pendant",380306,3354,"item",1,8,71346,"Take the eastern fork off the south road to reach Ambermill for the investigation.",false,0,false}},
        [533]={"Infiltration","ffffffffffffffff","H",267,{"syndicate missive",380662,3601,"item",1,1,71346,"Look at the large Syndicate camp north of Tarren Mill for the evidence.",false,0,false}},
        [591]={"The Mind's Eye","ffffffffffffffff","H",33,{"mind's eye",380502,3616,"item",1,1,71346,"Look inside the Mosh'Ogg mound for the ogre mage who has the Mind's Eye.",false,0,false}},
        [600]={"Venture Company Mining","ffffffffffffffff","",33,{"singing blue crystal",381268,3917,"item",1,10,71346,"Look around Crystalvein Mine for the Venture Company miners carrying these crystals.",false,0,false}},
        [808]={"Minshina's Skull","ffffffffffffffff","H",14,{"minshina's skull",380961,4864,"item",1,1,71346,"Retrieve the skull from the ritual circle on the largest Echo Isle, then return to Sen'jin Village.",false,0,false}},
        [843]={"Gann's Reclamation","ffffffffffffffff","H",17,{"khazgorm's journal",380800,5006,"item",1,1,71346,"Find Prospector Khazgorm at the Bael Modan dig and recover his journal.",false,2,false}},
        [844]={"Plainstrider Menace","ffffffffffffffff","H",17,{"plainstrider beak",380805,5087,"item",1,7,71346,"Hunt Plainstriders east of the Crossroads for the beaks.",false,0,false}},
        [848]={"Fungal Spores","ffffffffffffffff","H",17,{"fungal spores",380742,5012,"item",1,4,71346,"Look for the mushrooms around the Barrens oases and gather their spores.",false,0,false}},
        [851]={"Verog the Dervish","ffffffffffffffff","H",17,{"verog's head",380795,5023,"item",1,1,71346,"To draw out Verog, fight the centaur near their command tent at the Stagnant Oasis.",false,0,false}},
        [865]={"Raptor Horns","ffffffffffffffff","",17,{"intact raptor horn",380724,5055,"item",1,5,71346,"Find Sunscale Scytheclaws in the southern Barrens or near its northern border with Ashenvale.",false,0,false}},
        [880]={"Altered Beings","ffffffffffffffff","H",17,{"altered snapjaw shell",380787,5098,"item",1,8,71346,"Hunt the Oasis Snapjaws around Lushwater and the Stagnant Oasis for these shells.",false,0,false}},
        [888]={"Stolen Booty","ffffffffffffffff","H",17,{"shipment of boots",380480,5076,"item",1,1,71346,"Search the pirate camp south of Ratchet for the stolen shipment of boots.",false,0,false},{"telescopic lens",380481,5077,"item",1,1,71346,"Search the pirate camp south of Ratchet for the telescopic lens.",false,1,false}},
        [916]={"Webwood Venom","ffffffffffffffff","A",188,{"webwood venom sac",380861,5166,"item",1,10,71346,"Hunt the Webwood spiders in and around Shadowthread Cave north of Shadowglen.",false,0,false}},
        [1054]={"Culling the Threat","ffffffffffffffff","A",331,{"dal bloodclaw's skull",381009,5544,"item",1,1,71346,"Find Dal Bloodclaw with the Thistlefur furbolgs north of Astranaar.",false,0,false}},
        [1069]={"Deepmoss Spider Eggs","ffffffffffffffff","",17,{"deepmoss egg",381044,5570,"item",1,15,71346,"Look for eggs beneath the remaining trees in Windshear Crag.",false,0,false}},
        [1206]={"Jarl Needs Eyes","ffffffffffffffff","",15,{"unpopped darkmist eye",381381,5884,"item",1,40,71346,"Look for Darkmist spiders in Darkmist Cavern in Dustwallow Marsh.",false,0,false}},
        [1370]={"Stealing Supplies","ffffffffffffffff","H",405,{"crudely dried meat",381628,6069,"item",1,6,71346,"Take the dried meat from the Magram village east of Gelkis Village.",false,0,false}},
        [2038]={"Bingles' Missing Supplies","ffffffffffffffff","A",38,{"bingles' wrench",381902,7343,"item",1,1,71346,"Look for the stolen supplies on the nearby trogg island in Loch Modan.",false,0,false},{"bingles' screwdriver",381903,7345,"item",1,1,71346,"Look for the stolen supplies on the nearby trogg island in Loch Modan.",false,1,false},{"bingles' hammer",381904,7346,"item",1,1,71346,"Look for the stolen supplies on the nearby trogg island in Loch Modan.",false,2,false},{"bingles' blastencapper",381905,7376,"item",1,1,71346,"Look for the stolen supplies on the nearby trogg island in Loch Modan.",false,3,false}},
        [2873]={"Stoley's Shipment","ffffffffffffffff","",440,{"stoley's shipment",382285,9244,"item",1,1,71346,"Search the walled pirate settlement south of Steamwheedle Port for Stoley's shipment.",false,0,false}},
        [3524]={"Washed Ashore","ffffffffffffffff","A",148,{"sea creature bones",382392,12242,"item",1,1,71346,"Look for the beached creature just south of Auberdine; the surrounding murlocs are not the bones.",false,0,false}},
        [3922]={"Nugget Slugs","ffffffffffffffff","H",17,{"nugget slug",383051,11143,"item",1,15,71346,"Check the tool buckets at the Sludge Fen for Nugget Slugs.",false,0,false}},
        [4290]={"The Fare of Lar'korwi","ffffffffffffffff","",490,{"piece of threshadon carcass",383350,11504,"item",1,1,71346,"Find a fresh kill left by Lar'korwi and recover its meat.",false,0,false}},
        [4291]={"The Scent of Lar'korwi","ffffffffffffffff","",490,{"ravasaur pheromone gland",383293,11509,"item",1,2,71346,"Approach ravasaur eggs west of the contact to draw out the females and collect their glands.",false,0,false}},
        [4496]={"Bungle in the Jungle","ffffffffffffffff","",440,{"gorishi scent gland",382786,11837,"item",1,1,71346,"Find the silithid hive west in Un'Goro and obtain a scent gland for the lure.",false,0,false}},
        [4504]={"Super Sticky","ffffffffffffffff","",440,{"super sticky tar",383126,11834,"item",1,12,71346,"Collect tar from the creatures at the tar pits in northern Un'Goro.",false,0,false}},
        [4821]={"Alien Egg","ffffffffffffffff","H",400,{"alien egg",383567,12467,"item",1,1,71346,"Check the serpent dens south and northeast of Freewind Post for the Alien Egg.",false,0,false}},
        [5062]={"Sacred Fire","ffffffffffffffff","H",400,{"incendia agave",382339,12732,"item",1,10,71346,"Gather the Incendia Agave at the Boiling Pool before taking it to Magatha on Elder Rise.",false,0,false}},
        [5501]={"Bone Collector","ffffffffffffffff","",405,{"kodo bone",381376,13703,"item",1,10,71346,"Search the Kodo Graveyard for the loose bones.",false,0,false}},
        [5545]={"A Bundle of Trouble","ffffffffffffffff","A",12,{"bundle of wood",383405,13872,"item",1,8,71346,"Recover the already-cut bundles of wood north of the Eastvale Logging Camp.",false,0,false}},
        [5741]={"Sceptre of Light","ffffffffffffffff","",405,{"sceptre of light",382814,15750,"item",1,1,71346,"Find the Burning Blade seer atop a watchtower at Thunder Axe Fortress for the sceptre.",false,0,false}},
        [6283]={"Bloodfury Bloodline","ffffffffffffffff","H",406,{"bloodfury ripper's remains",384034,16190,"item",1,1,71346,"Look for Bloodfury Ripper on the western hills of the Charred Vale.",false,0,false}},
        [6301]={"Cycle of Rebirth","ffffffffffffffff","H",406,{"gaea seed",383687,16205,"item",1,10,71346,"Pick the seeds near the water at Mirkfallon Lake north of Sun Rock Retreat.",false,0,false}},
        [7734]={"Improved Quality","ffffffffffffffff","H",357,{"rage scar yeti hide",384157,18947,"item",1,10,71346,"Hunt the yetis deep inside Rage Scar Hold in northern Feralas.",false,0,false}},
        [7850]={"Dark Vessels","ffffffffffffffff","H",47,{"vessel of tainted blood",383874,19071,"item",1,10,71346,"Look throughout Jintha'alor for the vessels of tainted blood.",false,0,false}},
        [8251]={"Magic Dust","ffffffffffffffff","",0,{"glittering dust",384526,20028,"item",1,10,71346,"Find the blood elves on the cliffs of Azshara to recover their magic dust.",false,0,false}},
        [8551]={"The Captain's Chest","ffffffffffffffff","",33,{"smotts' chest",384811,3932,"item",1,1,71346,"Look for Gorlash along the coast east of Booty Bay for the chest.",false,0,false}},
        [90865]={"Eyes of the Watchers","ffffffffffffffff","",616,{"watcher's eye",472683,273322,"item",1,8,71346,"Search the old ruins north of the contact for the Scourge watchers.",false,0,false}},
        [92317]={"Stolen Life","ffffffffffffffff","",616,{"drop of stolen life",472526,272973,"item",1,1,71346,"Search the remains of the Scourge in the Hyjal ruins for the Drop of Stolen Life.",false,0,false}},
        [92960]={"Siphoned Ephemeral Essence","ffffffffffffffff","",616,{"ephemeral essence",471580,271220,"item",1,6,71346,"Recover the essences from the demons at the camp east of the contact.",false,0,false}},
        [93444]={"Bait the Beast","ffffffffffffffff","",616,{"venom-dripping heart",473078,274162,"item",1,1,71346,"Use a Nightsaber Guardian haunch as bait on the northern Summit ridge to draw out Ghansurok.",false,1,false}},
        [93788]={"Borrowed Blades","aa2aaaaa4e0ab3b2","H",16591,{"woodworker's axe",467479,263972,"item",1,10,71346,"Follow the river south to Turner’s Logging Camp and recover axes from the lumberjacks.",false,0,false}},
        [95183]={"Step One: Rock","aa2aaaaa4e0ab3b2","H",16591,{"good rock",470141,271892,"item",1,10,71346,"Collect the suitable rocks on the riverbank outside Bolder'ok, not back at the quest giver.",false,0,false}},
        [95951]={"Fetch 'n' Fletch","aa2aaaaa4e0ab3b2","H",16591,{"makeshift stickin' spear",471700,271630,"item",1,20,71346,"Get wood bundles from the Peasant Woodpiles in Turner’s Logging Camp, then use the knife to make spears.",false,0,false}},
        [95992]={"WANTED: Ghostmaw","aa2aaaaa4e0ab3b2","H",16591,{"ghostmaw's fang",471785,271828,"item",1,1,71346,"Watch the rivers for the white Ghostmaw and collect the fang.",false,0,false}},
        [96108]={"Poison Tips","aa2aaaaa4e0ab3b2","H",16591,{"glade viper venom",472324,271776,"item",1,4,71346,"Look for vipers by the pools to the south for this venom.",false,0,false}},
        [96262]={"Prickly Pinecones","ffffffffffffffff","",616,{"prickly pinecone",472654,273304,"item",1,10,71346,"Look under healthy, living trees for the pinecones.",false,0,false}},
        [96616]={"Herbs for the Bruised and Weary","aa2aaaaa4e0ab3b2","H",616,{"hyjal silphium",473749,274979,"item",1,12,71346,"Look for blue-flowered Hyjal Silphium in the valley north of the contact.",false,0,false}},
        [98283]={"Carnage","ffffffffffffffff","A",11,{"carnage's head",477263,280330,"item",1,1,71346,"Use the diseased bears' entrails as bait in Carnage's cave near Raptor Ridge.",false,0,false}},
        [58]={"The Night Watch","ffffffffffffffff","A",10,{"plague spreader",379961,604,"monster",0,20,71346,"Search the eastern Raven Hill mausoleum in Duskwood for Plague Spreaders.",false,0,false}},
        [245]={"Eight-Legged Menaces","ffffffffffffffff","A",10,{"pygmy venom web spider",380231,539,"monster",0,15,71346,"Look along Duskwood's western border for Pygmy Venom Web Spiders.",false,0,false}},
        [376]={"The Damned","ffffffffffffffff","H",154,{"scavenger paw",380344,3265,"item",1,6,71346,"Look south of Deathknell for the scavengers and duskbats.",false,0,false},{"duskbat wing",380345,3264,"item",1,6,71346,"Look south of Deathknell for the scavengers and duskbats.",false,1,false}},
        [382]={"The Red Messenger","ffffffffffffffff","H",154,{"scarlet crusade documents",380335,2885,"item",1,1,71346,"Look for Meven Korgal at the Scarlet Crusade camp for the documents.",false,0,false}},
        [6582]={"The Test of Skulls, Scryer","ffffffffffffffff","",15,{"the skull of scryer",382560,16869,"item",1,1,71346,"Find Scryer in Winterspring. Emberstrife is the hand-in, not the skull source.",false,0,false}},
        [6583]={"The Test of Skulls, Somnus","ffffffffffffffff","",15,{"the skull of somnus",382353,16870,"item",1,1,71346,"Find Somnus in the Swamp of Sorrows. Emberstrife is the hand-in, not the skull source.",false,0,false}},
        [6584]={"The Test of Skulls, Chronalis","ffffffffffffffff","",15,{"the skull of chronalis",382437,16871,"item",1,1,71346,"Find Chronalis at the Caverns of Time in Tanaris. Emberstrife is the hand-in, not the skull source.",false,0,false}},
        [6585]={"The Test of Skulls, Axtroz","ffffffffffffffff","",15,{"the skull of axtroz",383082,16872,"item",1,1,71346,"Find Axtroz at Grim Batol in the Wetlands. Emberstrife is the hand-in, not the skull source.",false,0,false}},
        [91754]={"Rub Some Dirt In It","ffffffffffffffff","",616,{"untainted soil",463376,247889,"item",1,6,71346,"Look for Untainted Soil in uncorrupted ground southeast of the quest giver in the Hyjal foothills.",false,0,false}},
        [92465]={"Agitators","ffffffffffffffff","",16593,{"al'aketh convert",464772,251160,"monster",0,7,71346,"Find Al'Aketh Converts and Roiling Winds in Thendal Grove.",false,0,false},{"roiling winds destroyed",464773,251143,"monster",0,6,71346,"Find Al'Aketh Converts and Roiling Winds in Thendal Grove.",false,1,true}},
        [92515]={"The Problem With Prideclaws","ffffffffffffffff","",16593,{"prideclaw pelt",465002,252670,"item",1,10,71346,"Look for Prideclaws on the hills around the village in Shen'dar Highlands.",false,0,false}},
        [92594]={"Kindling, Kinda","ffffffffffffffff","",616,{"tainted shrubbery",465184,248395,"monster",0,15,71346,"Search the slopes below the Tainted Foothills workshop for the Tainted Shrubbery.",false,0,false}},
        [92642]={"Disrupting Logistics","ffffffffffffffff","",16593,{"al'aketh healer",466429,254596,"monster",0,4,71346,"Head downhill into the Gustberry Lowlands. Healers and Brawlers are separate objectives.",false,0,false},{"al'aketh brawler",466430,270201,"monster",0,8,71346,"Head downhill into the Gustberry Lowlands. Healers and Brawlers are separate objectives.",false,1,false}},
        [92645]={"Breaking the Breaker","ffffffffffffffff","",16593,{"commander belguilos",466445,252666,"monster",0,1,71346,"Find Commander Belguilos at the villa at the foot of the hill in the Gustberry Lowlands.",false,0,false}},
        [93160]={"The Forest's Bounty","ffffffffffffffff","",16593,{"zephyrseed",466253,257128,"item",1,8,71346,"Gather the quest acorns from the forest floor in Shadowgale Forest.",false,1,false}},
        [93165]={"Mercy Falls on Deaf Ears","ffffffffffffffff","",16593,{"al'aketh cultist's ear",466623,258771,"item",1,5,71346,"Look for Al'Aketh cultists in Shadowgale Forest, at the Shrine of Akir, or in the Gustberry Lowlands.",false,0,false}},
        [93172]={"Free the Hollows","ffffffffffffffff","",16593,{"wind hollow freed",466278,251676,"monster",0,10,71346,"Search the old ruins to the northeast in Shadowgale Forest for the Wind Hollows.",false,1,true}},
        [94411]={"Meddlesome Mages","aa2aaaaa4e0ab3b2","H",16593,{"high order apprentice defeated",468519,257521,"monster",0,6,71346,"Head to the standing stones north of the village for the High Order Apprentices.",false,1,true}},
        [94487]={"Unwanted and Unworthy","ffffffffffffffff","",16593,{"bloody heirloom",468818,265141,"item",1,10,71346,"Look for Al'Aketh Footsoldiers and Stormchasers in Shadowgale Forest for the heirlooms.",false,1,false}},
        [95774]={"Her Name Is Olgra","aa2aaaaa4e0ab3b2","H",17,{"olgra's adornments",475545,277277,"item",1,4,71346,"Look for Razormane Raiders near the place Olgra fell for her adornments.",false,0,false}},
        [98291]={"Death to the Dragonmaw","55155555b1354c4d","A",11,{"dragonmaw reclaimer",477279,271351,"monster",0,8,71346,"Follow the road east toward Dragonmaw Retreat. Reclaimers, Soulbinders and Infiltrators count separately.",false,0,false},{"dragonmaw soulbinder",477280,271348,"monster",0,5,71346,"Follow the road east toward Dragonmaw Retreat. Reclaimers, Soulbinders and Infiltrators count separately.",false,1,false},{"dragonmaw infiltrator",477281,271346,"monster",0,3,71346,"Follow the road east toward Dragonmaw Retreat. Reclaimers, Soulbinders and Infiltrators count separately.",false,2,false}},
        [99156]={"Rear Guard Patrol","aa2aaaaa4e0ab3b2","H",85,{"riptear's heart",479477,286326,"item",1,1,71346,"Look for Riptear in eastern Tirisfal Glades near Venomweb Vale. The quest recommends allies.",false,0,false}},
    }
    -- Current native held field-direction witnesses, Efficient Games CC BY 4.0.
    -- Exact authored objective record/typed subject/count/slot, description,
    -- complete packaged objective vector and native build. Read-only text.
    local currentAuthoredFieldWitness={
        [11]={6,10,0,{{2,782,8}},{[71542]=true,[71619]=true},{{380027,782,1,8,0}}},
        [58]={18,30,0,{{1,604,20}},{[71542]=true,[71619]=true},{{379961,604,0,20,0}}},
        [77]={42,48,0,{{2,8684,10}},{[71542]=true,[71619]=true},{{380096,8684,1,10,0}}},
        [87]={5,8,0,{{2,981,1}},{[71542]=true,[71619]=true},{{380146,981,1,1,0}}},
        [88]={6,9,0,{{2,1006,1}},{[71542]=true,[71619]=true},{{380912,1006,1,1,0}}},
        [204]={30,34,0,{{2,2633,7},{2,2634,1}},{[71542]=true,[71619]=true},{{381028,2633,1,7,0},{381029,2634,1,1,1}}},
        [245]={17,21,0,{{1,539,15}},{[71542]=true,[71619]=true},{{380231,539,0,15,0}}},
        [705]={30,37,0,{{2,4611,9}},{[71542]=true,[71619]=true},{{380219,4611,1,9,0}}},
        [2746]={16,31,0,{{2,4306,3},{2,8683,2}},{[71542]=true,[71619]=true},{{381799,4306,1,3,0},{381800,8683,1,2,1}}},
        [2987]={38,43,0,{{2,9463,12},{2,9466,1}},{[71542]=true,[71619]=true},{{382175,9463,1,12,0},{382176,9466,1,1,1}}},
        [3161]={43,48,0,{{2,8443,30},{2,9978,1}},{[71542]=true,[71619]=true},{{382197,8443,1,30,0},{382198,9978,1,1,1}}},
        [7734]={40,48,0,{{2,18947,10}},{[71542]=true,[71619]=true},{{384157,18947,1,10,0}}},
        [8551]={35,47,0,{{2,3932,1}},{[71542]=true,[71619]=true},{{384811,3932,1,1,0}}},
        [91733]={7,10,0,{{2,247817,1},{2,247813,1},{2,247818,1}},{[71542]=true,[71619]=true},{{463348,247817,1,1,1},{463349,247813,1,1,2},{463350,247818,1,1,3}}},
        [92465]={2,3,0,{{1,251160,7},{1,251143,6}},{[71542]=true,[71619]=true},{{464772,251160,0,7,0},{464773,251143,0,6,1}}},
        [92960]={54,59,0,{{2,271220,6}},{[71542]=true,[71619]=true},{{471580,271220,1,6,0}}},
        [93165]={8,13,0,{{2,258771,5}},{[71542]=true,[71619]=true},{{466623,258771,1,5,0}}},
        [93172]={8,13,0,{{1,251676,10}},{[71542]=true,[71619]=true},{{466278,251676,0,10,1}}},
        [93407]={57,60,0,{{2,263227,18}},{[71542]=true,[71619]=true},{{470404,263227,1,18,0}}},
        [93444]={56,60,0,{{1,264867,1},{2,274162,1}},{[71542]=true,[71619]=true},{{472989,264867,0,1,0},{473078,274162,1,1,1}}},
        [94411]={4,6,0,{{1,257521,6}},{[71542]=true,[71619]=true},{{468519,257521,0,6,1}}},
        [95992]={38,42,0,{{2,271828,1}},{[71542]=true,[71619]=true},{{471785,271828,1,1,0}}},
        [96262]={54,57,0,{{2,273304,10}},{[71542]=true,[71619]=true},{{472654,273304,1,10,0}}},
        [97253]={9,15,0,{{2,277331,5}},{[71542]=true,[71619]=true},{{475641,277331,1,5,0}}},
        [98283]={22,30,0,{{2,280331,1},{2,280330,1}},{[71542]=true,[71619]=true},{{477866,280331,1,1,1},{477263,280330,1,1,0}}},
        [98291]={22,30,0,{{1,271351,8},{1,271348,5},{1,271346,3}},{[71542]=true,[71619]=true},{{477279,271351,0,8,0},{477280,271348,0,5,1},{477281,271346,0,3,2}}},
    }
    local function visibleObjective(o,qid,r)
        if not public(o,"table") or not public(o.text,"string") or #o.text>190 then return end
        for _,key in ipairs({"isHidden","hidden","isLocked","isAvailable"}) do
            local v=o[key]
            if not public(v,"nil") and (not public(v,"boolean") or v==(key~="isAvailable")) then return end
        end
        for i,keys in ipairs({{"questID","questId"},{"typeID","typeId"},{"storageIndex"}}) do
            local expected=i==1 and qid or i==2 and r[5] or r[10]
            for _,key in ipairs(keys) do
                local v=o[key]
                if not public(v,"nil") and (not public(v,"number") or v~=expected) then return end
            end
        end
        local text,n=o.text,0
        if r[4]=="item" then
            text,n=text:gsub("|Hitem:(%d+)[^|%s]*|h%[([^%]]+)%]|h",function(item,label)
                return tonumber(item)==r[3] and label or "|mismatch"
            end)
        end
        if n>1 or text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):find("|",1,true) then return end
        local caption=cleanObjective(text)
        if not caption then return end
        caption=caption:gsub("[%.!]+$","")
        if r[4]=="monster" and not r[11] then caption=caption:gsub(" slain$","") end
        return caption
    end
    function AT.GetRankQuestWitnessedFieldDirections(qid,o,list)
        local p=pos(qid) and authoredFieldAreas[qid]
        if not p or not public(list,"table") or #list>32 or not public(o,"table")
            or not public(o.finished,"boolean") or o.finished then return end
        local r
        for i=5,#p do
            local row=p[i]
            local caption=visibleObjective(o,qid,row)
            if caption and nativeFieldMatch(o,row,caption) then
                if r then return end
                r=row
            end
        end
        if not r then return end
        local same,ours=0,0
        for _,entry in ipairs(list) do
            if not public(entry,"table") or not public(entry.type,"string")
                or not (public(entry.text,"string") or public(entry.text,"nil")) then return end
            if entry==o then ours=ours+1 end
            if entry.type==r[4] and public(entry.text,"string") then
                local caption=visibleObjective(entry,qid,r)
                if caption==r[1] then same=same+1 end
                local recordOK,recordFound=nativeActionIdentity(entry,fieldRecordFields,r[2])
                if entry~=o and recordOK and recordFound and caption~=r[1] then return end
            end
        end
        if ours~=1 or same~=1 then return end
        local build,version=cohortClientBuild()
        if not build and type(GetBuildInfo)=="function" then
            local ok,v,raw=pcall(GetBuildInfo)
            local n=ok and (public(raw,"string") or public(raw,"number")) and tonumber(raw)
            if n==71542 or n==71619 then build,version=n,v end
        end
        local locale=value(GetLocale)
        local witness=currentAuthoredFieldWitness[qid]
        local current=public(build,"number") and witness and witness[5][build]==true
        if not public(version,"string") or version~="1.60.1" or (build~=71346 and not current)
            or not public(locale,"string") or locale~="enUS" and locale~="enGB" then return end
        local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
        if not def or def[3]~=p[4] or def[5]~=p[2] or def[9]~=p[1] then return end
        if current then
            local vector=def[10]
            if def[1]~=witness[1] or def[2]~=witness[2] or def[8]~=witness[3]
                or not public(vector,"table") or #vector~=#witness[4] or #list~=#vector then return end
            local seen=0
            for k in pairs(list) do
                if not pos(k) or k>#list then return end
                seen=seen+1
            end
            if seen~=#list then return end
            for i,row in ipairs(witness[4]) do
                local d=vector[i]
                if not public(d,"table") or d[1]~=row[1] or d[2]~=row[2] or d[3]~=row[3] then return end
            end
            -- Every visible counter must have a unique compatible native
            -- source identity. Do not use a contradictory completed row to
            -- advance the Guide. Missing optional IDs can match by exact
            -- authored caption or a single unambiguous typed counter.
            local seenRows={}
            for _,entry in ipairs(list) do
                local have,need,done=entry.numFulfilled,entry.numRequired,entry.finished
                for _,key in ipairs({"questID","questId"}) do
                    local value=entry[key]
                    if not public(value,"nil") and (not public(value,"number") or value~=qid) then return end
                end
                for _,key in ipairs({"isHidden","hidden","isLocked","isAvailable"}) do
                    local value=entry[key]
                    if not public(value,"nil") and (not public(value,"boolean") or value==(key~="isAvailable")) then return end
                end
                if not public(have,"number") or have%1~=0 or have<0
                    or not pos(need) or have>need or not public(done,"boolean") or done~=(have==need) then return end
                local only
                for j,signed in ipairs(witness[6]) do
                    local fields=signed[3]==1 and fieldItemSubject or fieldNPCSubject
                    local kind=signed[3]==1 and "item" or "monster"
                    if public(entry.type,"string") and entry.type==kind and need==signed[4]
                        and nativeActionIdentity(entry,fieldRecordFields,signed[1])
                        and nativeActionIdentity(entry,fields,signed[2])
                        and nativeActionIdentity(entry,fieldGenericSubject,signed[2])
                        and (public(entry.storageIndex,"nil") or public(entry.storageIndex,"number") and entry.storageIndex==signed[5]) then
                        local matches=true
                        for _,key in ipairs({"objectiveType","typeID","typeId"}) do
                            local value=entry[key]
                            if not public(value,"nil") and (not public(value,"number") or value~=signed[3]) then matches=false;break end
                        end
                        for _,other in ipairs(fieldTypedSubjects) do
                            if other~=fields then for _,k in ipairs(other) do
                                if not public(entry[k],"nil") then matches=false;break end
                            end end
                        end
                        -- The exact selected authored record is already
                        -- established by nativeFieldMatch; use it to reject
                        -- any other equal-sized candidate for that entry.
                        if entry==o and signed[1]~=r[2] then matches=false end
                        if matches then
                            if only then return end
                            only=j
                        end
                    end
                end
                if not only or seenRows[only] then return end
                seenRows[only]=true
            end
        end
        local f=value(UnitFactionGroup,"player")
        local side=f=="Alliance" and "A" or f=="Horde" and "H"
        if not side or p[3]~="" and p[3]~=side or type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or race>64 and race~=95 and race~=96
            or value(AT.QuestCatalogRaceAllows,p[2],race,side=="H" and 2 or 1)~=true then return end
        if p.class then
            if type(UnitClass)~="function" then return end
            local known,_,_,class=pcall(UnitClass,"player")
            if not known or not pos(class) or class~=p.class then return end
        end
        local Q=C_QuestLog
        if value(Q and Q.IsOnQuest,qid)~=true or value(Q.GetTitleForQuestID,qid)~=p[1] then return end
        local index=value(Q.GetLogIndexForQuestID,qid)
        local info=pos(index) and value(Q.GetInfo,index)
        if not public(info,"table") or not public(info.questID,"number") or info.questID~=qid
            or not public(info.title,"string") or info.title~=p[1] then return end
        for _,k in ipairs({"isHidden","isHeader","isComplete"}) do
            local state=info[k]
            if not public(state,"nil") and not (public(state,"boolean") and not state
                or k=="isComplete" and public(state,"number") and state==0) then return end
        end
        local function clear(s) return public(s,"nil") or public(s,"boolean") and not s or public(s,"number") and s==0 end
        for _,k in ipairs({"ReadyForTurnIn","IsComplete","IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted"}) do
            local query=Q[k]
            if type(query)=="function" then
                local good,result=pcall(query,qid)
                if not good or not clear(result) or k=="ReadyForTurnIn" and public(result,"nil") then return end
            elseif k=="ReadyForTurnIn" or not public(query,"nil") then return end
        end
        return r[8]
    end
end

-- Native Forever quests (71346 enUS, CC BY 4.0): do not confuse the
-- encounter trigger with its resulting boss/item, a ready quest, or a route.
do
    local encounterSetups={
        [348]={"Stranglethorn Fever","ffffffffffffffff","",0,
            {"heart of mokk",380249,2797,"item",1,1,71346,"Ask Witch Doctor Unbagwa to summon Mokk the Savage in the hidden cave on the southern cape.",{[71346]=true}},
        },
        [409]={"Proving Allegiance","ffffffffffffffff","",0,
            {"lillith nefara",381099,1946,"monster",0,1,71346,"Take a Candle of Beckoning from Gunther's crate. Light it at the bloody altar just off the island's south coast to call Lillith Nefara.",{[71346]=true}},
            {"lillith nefara slain",381099,1946,"monster",0,1,71346,"Take a Candle of Beckoning from Gunther's crate. Light it at the bloody altar just off the island's south coast to call Lillith Nefara.",{[71346]=true}},
            {"slay lillith nefara",381099,1946,"monster",0,1,71346,"Take a Candle of Beckoning from Gunther's crate. Light it at the bloody altar just off the island's south coast to call Lillith Nefara.",{[71346]=true}},
            {"slain lillith nefara",381099,1946,"monster",0,1,71346,"Take a Candle of Beckoning from Gunther's crate. Light it at the bloody altar just off the island's south coast to call Lillith Nefara.",{[71346]=true}},
            {"lillith nefara defeated",381099,1946,"monster",0,1,71346,"Take a Candle of Beckoning from Gunther's crate. Light it at the bloody altar just off the island's south coast to call Lillith Nefara.",{[71346]=true}},
            {"defeat lillith nefara",381099,1946,"monster",0,1,71346,"Take a Candle of Beckoning from Gunther's crate. Light it at the bloody altar just off the island's south coast to call Lillith Nefara.",{[71346]=true}},
        },
        [618]={"Facing Negolash","ffffffffffffffff","",0,
            {"smotts' cutlass",380471,3935,"item",1,1,71346,"Put 10 Barbecued Buzzard Wings and 5 bottles of Junglevine Wine in Smotts' lifeboat, southeast of the captain along the coast, to lure Negolash.",{[71346]=true}},
        },
        [656]={"Summoning the Princess","ffffffffffffffff","",0,
            {"eldritch shackles",380463,4473,"item",1,1,71346,"Summon Myzrael at the Shards of Myzrael and defeat her. The shackles go back to the same shards.",{[71346]=true}},
        },
        [778]={"This Is Going to Be Hard","ffffffffffffffff","",0,
            {"lotwil's shackles of elemental binding",380804,4847,"item",1,1,71346,"Lotwil summons the Fam'retor Guardian for this encounter. Defeat that guardian to recover the shackles.",{[71346]=true}},
        },
        [4005]={"Aquementas","ffffffffffffffff","",0,
            {"silver totem of aquementas",382692,11522,"item",1,1,71346,"Read the Book of Aquor in the stone circle on Lost Rigger Cove's easternmost peninsula in Tanaris. Bring the Silvery Claws and Irontree Heart, and stay inside the circle for the transformation.",{[71346]=true}},
        },
        [4292]={"The Bait for Lar'korwi","ffffffffffffffff","",0,
            {"lar'korwi's head",383244,11510,"item",1,1,71346,"On the bony trail north of Torwa, lay the meat from the pouch, then apply his mixture to it to lure Lar'korwi.",{[71346]=true}},
        },
        [4507]={"Pawn Captures Queen","ffffffffffffffff","",0,
            {"gorishi queen brain",383159,11835,"item",1,1,71346,"Apply the lure to the crystal in the silithid hatcheries to summon the Gorishi Hive Queen, then defeat her.",{[71346]=true}},
            {"gorishi queen's brain",383159,11835,"item",1,1,71346,"Apply the lure to the crystal in the silithid hatcheries to summon the Gorishi Hive Queen, then defeat her.",{[71346]=true}},
        },
        [4743]={"Seal of Ascension","ffffffffffffffff","",0,
            {"forged seal of ascension",383672,12324,"item",1,1,71346,"In the Wyrmbog, weaken Emberstrife. Place the Unforged Seal, then use the Orb of Draconic Energy on Emberstrife and breathe fire onto the seal.",{[71346]=true}},
        },
        [5056]={"Shy-Rotam","ffffffffffffffff","",0,
            {"shy-rotam",383393,10737,"monster",0,1,71346,"Gather sacred meat from the frostsabers at Frostsaber Rock in northern Winterspring. Place it at Shy-Rotam's stone to call her.",{[71346]=true}},
            {"shy-rotam slain",383393,10737,"monster",0,1,71346,"Gather sacred meat from the frostsabers at Frostsaber Rock in northern Winterspring. Place it at Shy-Rotam's stone to call her.",{[71346]=true}},
            {"slay shy-rotam",383393,10737,"monster",0,1,71346,"Gather sacred meat from the frostsabers at Frostsaber Rock in northern Winterspring. Place it at Shy-Rotam's stone to call her.",{[71346]=true}},
            {"slain shy-rotam",383393,10737,"monster",0,1,71346,"Gather sacred meat from the frostsabers at Frostsaber Rock in northern Winterspring. Place it at Shy-Rotam's stone to call her.",{[71346]=true}},
            {"shy-rotam defeated",383393,10737,"monster",0,1,71346,"Gather sacred meat from the frostsabers at Frostsaber Rock in northern Winterspring. Place it at Shy-Rotam's stone to call her.",{[71346]=true}},
            {"defeat shy-rotam",383393,10737,"monster",0,1,71346,"Gather sacred meat from the frostsabers at Frostsaber Rock in northern Winterspring. Place it at Shy-Rotam's stone to call her.",{[71346]=true}},
        },
        [5088]={"Arikara","ffffffffffffffff","",0,
            {"arikara serpent skin",382793,12925,"item",1,1,71346,"Put the refined Incendia Powder on the sacred fire of life at Darkcloud Pinnacle's burial needle in Thousand Needles to summon Arikara.",{[71346]=true}},
        },
        [7583]={"Suppression","ffffffffffffffff","",9,
            {"imprisoned doomguard",384114,18605,"item",1,1,71346,"Use the Glowing Crystal Prison on a Doomguard Commander in the Tainted Scar and withstand its attempts to escape.",{[71346]=true}},
        },
        [7647]={"Judgment and Redemption","ffffffffffffffff","",2,
            {"charger's redeemed soul",383857,18799,"item",1,1,71346,"Use the Divination Scryer in the Great Ossuary basement in Scholomance. Defeat the spirits to summon Death Knight Darkreaver.",{[71346]=true}},
        },
        [7668]={"The Darkreaver Menace","ffffffffffffffff","",7,
            {"darkreaver's head",383936,18880,"item",1,1,71346,"Use the Divination Scryer in the Great Ossuary basement in Scholomance. Defeat the spirits to summon Death Knight Darkreaver.",{[71346]=true}},
        },
        [8258]={"The Darkreaver Menace","ffffffffffffffff","",7,
            {"darkreaver's head",384008,18880,"item",1,1,71346,"Use the Divination Scryer in the Great Ossuary basement in Scholomance. Defeat the spirits to summon Death Knight Darkreaver.",{[71346]=true}},
        },
        [8481]={"The Root of All Evil","ffffffffffffffff","",0,
            {"essence of xandivious",381713,21145,"item",1,1,71346,"Plant the Demon Summoning Torch at the mouth of High Chief Winterfall's cave in the Winterfall village, then defeat Xandivious.",{[71346]=true}},
        },
        [8554]={"Facing Negolash","ffffffffffffffff","",0,
            {"smotts' cutlass",384310,3935,"item",1,1,71346,"Put 10 Barbecued Buzzard Wings and 5 bottles of Junglevine Wine in Smotts' lifeboat, southeast of the captain along the coast, to lure Negolash.",{[71346]=true}},
        },
        [78830]={"Terror of the Desert Skies","ffffffffffffffff","",0,
            {"crimson trophy quill",445004,211293,"item",1,1,71346,"Use the supplied cage to catch small wildlife outside the Badlands for live bait. Look for Gharrik's nest northeast of Camp Cagg.",{[71346]=true}},
        },
        [79366]={"Heed My Call","aa2aaaaa4e0ab3b2","H",7,
            {"eye of the tempest",446124,212792,"item",1,1,71346,"Use the Corrupted Totems at the steam pools to draw out the corrupted elementals. Defeat them to stop the quilboar ritual.",{[71346]=true}},
        },
        [92446]={"Head Scratcher","aa2aaaaa4e0ab3b2","H",0,
            {"head scratcher's scratchers",464725,251781,"item",1,1,71346,"Take the rabbit carcass into the woods south of Zet'gan to lure out Head Scratcher. Defeat him for the Scratchers.",{[71346]=true}},
        },
        [96135]={"Heed My Call","55155555b1354c4d","A",7,
            {"eye of the tempest",475235,212792,"item",1,1,71346,"Use the Corrupted Totems at the steam pools in Thousand Needles to draw out the corrupted elementals and defeat them.",{[71346]=true}},
        },
        [96222]={"Khan Hratha","ffffffffffffffff","",0,
            {"maraudine key fragment",472537,6077,"item",1,1,71346,"Find a war horn mouthpiece from the Maraudine in the Valley of Spears. Use it at the highest peak to challenge Khan Hratha.",{[71346]=true}},
        },
        [97169]={"The Darkreaver Menace","ffffffffffffffff","",7,
            {"darkreaver's head",475264,18880,"item",1,1,71346,"Use the Divination Scryer in the Great Ossuary basement in Scholomance. Defeat the spirits to summon Death Knight Darkreaver.",{[71346]=true}},
        },
        [97185]={"Justice and Retribution","ffffffffffffffff","",2,
            {"spirit of retribution",475324,276783,"item",1,1,71346,"Use the Divination Scryer in the Great Ossuary basement in Scholomance. Defeat the spirits to summon Death Knight Darkreaver.",{[71346]=true}},
        },
    }
    function AT.GetRankQuestRecordedEncounterSetup(qid,objective,list,item)
        local p=pos(qid) and encounterSetups[qid]
        if not p or not public(objective,"table") or not public(list,"table") or #list>32
            or not public(objective.type,"string") or not public(objective.text,"string")
            or #objective.text>190 then return end
        if not public(item,"nil") and (not pos(item) or objective.type~="item" or p[5][3]~=item) then return end
        local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
        if not def or def[9]~=p[1] or def[5]~=p[2] then return end
        local kind=objective.type
        for _,key in ipairs({"typeId","typeID"}) do
            local v=objective[key]
            if not public(v,"nil") and (not public(v,"number") or v~=p[5][5]) then return end
        end
        for _,key in ipairs({"questID","questId"}) do
            local v=objective[key]
            if not public(v,"nil") and (not pos(v) or v~=qid) then return end
        end
        for _,key in ipairs({"hidden","isHidden","isLocked","isAvailable"}) do
            local v=objective[key]
            if not public(v,"nil") and (not public(v,"boolean") or v==(key~="isAvailable")) then return end
        end
        local note=rankExactManualSceneHint(qid,objective,p)
        if not note then return end
        local matches,contains=0,false
        for _,o in ipairs(list) do
            if not public(o,"table") or not public(o.type,"string") or not public(o.text,"string")
                or #o.text>190 then return end
            if o.type==kind then
                local caption=cleanObjective(o.text)
                if not caption then return end
                caption=caption:gsub("[%.!]+$","")
                for i=5,#p do
                    if p[i][1]==caption then matches=matches+1;break end
                end
            end
            if o==objective then contains=true end
        end
        if contains and matches==1 then return note end
    end
end

-- Current native key/lock and landmark relationships. Readable only for
-- an admitted live objective; no location coordinates or secure actions.
do
    local accessHints={
        [289]={"The Cursed Crew","ffffffffffffffff","",0,
            {"snellig's snuffbox",379937,3619,"item",1,1,71346,"Look for Snellig and the cursed crew among the wrecked Third Fleet ships off the coast north of Menethil.",{[71346]=true}},
            {"cursed sailor slain",379935,1157,"monster",0,13,71346,"Look for Snellig and the cursed crew among the wrecked Third Fleet ships off the coast north of Menethil.",{[71346]=true}},
            {"cursed sailor",379935,1157,"monster",0,13,71346,"Look for Snellig and the cursed crew among the wrecked Third Fleet ships off the coast north of Menethil.",{[71346]=true}},
            {"slay cursed sailor",379935,1157,"monster",0,13,71346,"Look for Snellig and the cursed crew among the wrecked Third Fleet ships off the coast north of Menethil.",{[71346]=true}},
            {"cursed marine slain",379936,1158,"monster",0,5,71346,"Look for Snellig and the cursed crew among the wrecked Third Fleet ships off the coast north of Menethil.",{[71346]=true}},
            {"cursed marine",379936,1158,"monster",0,5,71346,"Look for Snellig and the cursed crew among the wrecked Third Fleet ships off the coast north of Menethil.",{[71346]=true}},
            {"slay cursed marine",379936,1158,"monster",0,5,71346,"Look for Snellig and the cursed crew among the wrecked Third Fleet ships off the coast north of Menethil.",{[71346]=true}},
        },
        [290]={"Lifting the Curse","ffffffffffffffff","",0,
            {"intrepid strongbox key",380011,2629,"item",1,1,71346,"Find Captain Halyndor on the wrecked Intrepid. Use his key on the Intrepid's locked strongbox.",{[71346]=true}},
        },
        [324]={"The Lost Ingots","ffffffffffffffff","",0,
            {"lightforge ingot",380252,2702,"item",1,5,71346,"Look for the murloc raiders around the Flying Osprey wreck for the remaining Lightforge Ingots.",{[71346]=true}},
            {"lightforge ingots",380252,2702,"item",1,5,71346,"Look for the murloc raiders around the Flying Osprey wreck for the remaining Lightforge Ingots.",{[71346]=true}},
        },
        [526]={"Lightforge Ingots","ffffffffffffffff","",0,
            {"lightforge ingot",380631,2702,"item",1,5,71346,"Return to the wreck where the first ingot was found and look for the murlocs around it.",{[71346]=true}},
            {"lightforge ingots",380631,2702,"item",1,5,71346,"Return to the wreck where the first ingot was found and look for the murlocs around it.",{[71346]=true}},
        },
        [630]={"Message in a Bottle","ffffffffffffffff","",0,
            {"shackle key",380491,4103,"item",1,1,71346,"Look for King Mukla on the island's southeast side, then bring his shackle key back to Princess Poobah.",{[71346]=true}},
        },
        [644]={"Sigil of Trollbane","aa2aaaaa4e0ab3b2","H",0,
            {"sigil of trollbane",380693,4466,"item",1,1,71346,"Look for Prince Galen Trollbane in the chapel deep in the militia-held part of Stromgarde.",{[71346]=true}},
        },
        [652]={"Breaking the Keystone","ffffffffffffffff","",0,
            {"rod of order",380489,4469,"item",1,1,71346,"Get the Rod of Order from Fozruk, then use it at the Keystone in Myzrael's circle of stones in Arathi Highlands.",{[71346]=true}},
        },
        [857]={"The Tear of the Moons","ffffffffffffffff","",0,
            {"tear of the moons",380768,5038,"item",1,1,71346,"Look for General Twinbraid's strongbox inside the keep at Bael Modan.",{[71346]=true}},
        },
        [858]={"Ignition","ffffffffffffffff","",0,
            {"ignition key",380702,5050,"item",1,1,71346,"Go to the control room at the top of the derrick for the supervisor's key. It unlocks Wizzlecrank's shredder.",{[71346]=true}},
        },
        [1007]={"The Ancient Statuette","ffffffffffffffff","",0,
            {"ancient statuette",381030,5424,"item",1,1,71346,"Search the Zoram coast north of Talen's camp near the site of his naga ambush for the statuette.",{[71346]=true}},
        },
        [1143]={"The Tower of Althalaxx","ffffffffffffffff","",0,
            {"athrikus narassin's head",381007,5383,"item",1,1,71346,"The quest points to the top of the Tower of Althalaxx for Athrikus Narassin.",{[71346]=true}},
        },
        [1182]={"Goblin Sponsorship","ffffffffffffffff","",0,
            {"fuel regulator blueprints",381520,5852,"item",1,1,71346,"Search Cozzle's house at the Venture Company operation on Lake Nazferiti for his footlocker.",{[71346]=true}},
        },
        [2342]={"Reclaimed Treasures","ffffffffffffffff","",0,
            {"garrett family treasure",381865,8026,"item",1,1,71346,"Look for the Garrett Family Chest in Uldaman's South Common Hall.",{[71346]=true}},
        },
        [2841]={"Rig Wars","ffffffffffffffff","",0,
            {"rig blueprints",381898,9153,"item",1,1,71346,"Get the combination from Mekgineer Thermaplugg, then open the safe near him in Gnomeregan for the plans.",{[71346]=true}},
            {"thermaplugg's safe combination",381899,9299,"item",1,1,71346,"Get the combination from Mekgineer Thermaplugg, then open the safe near him in Gnomeregan for the plans.",{[71346]=true}},
        },
        [3802]={"Dark Iron Legacy","ffffffffffffffff","",0,
            {"ironfel",382146,10999,"item",1,1,71346,"Find Fineous Darkvire in the Hall of Crafting beyond the Ring of Law. Bring Ironfel to Franclorn's statue at the Shrine of Thaurissan to open the key compartment.",{[71346]=true}},
        },
        [4123]={"The Heart of the Mountain","ffffffffffffffff","",0,
            {"the heart of the mountain",383232,11309,"item",1,1,71346,"Open all relic coffers in the Lower Vault of Blackrock Depths to bring out Watchman Doomgrip. Defeat him, then open the secret safe.",{[71346]=true}},
        },
        [5222]={"Target: Writhing Haunt","ffffffffffffffff","",0,
            {"writhing haunt cauldron key",382767,13197,"item",1,1,71346,"Find the Writhing Haunt cauldron east of Andorhal near the ruined city walls. Defeat its Cauldron Lord for the key, and bring the matching empty bottle for the sample.",{[71346]=true}},
            {"empty writhing haunt bottle",382768,13188,"item",1,1,71346,"Find the Writhing Haunt cauldron east of Andorhal near the ruined city walls. Defeat its Cauldron Lord for the key, and bring the matching empty bottle for the sample.",{[71346]=true}},
        },
        [5225]={"Target: Gahrron's Withering","ffffffffffffffff","",0,
            {"gahrron's withering cauldron key",382633,13196,"item",1,1,71346,"Find the cauldron at Gahrron's Withering near the Eastern Plaguelands border. Defeat its Cauldron Lord for the key, and bring the farm's empty sample bottle.",{[71346]=true}},
            {"empty gahrron's withering bottle",382634,13189,"item",1,1,71346,"Find the cauldron at Gahrron's Withering near the Eastern Plaguelands border. Defeat its Cauldron Lord for the key, and bring the farm's empty sample bottle.",{[71346]=true}},
        },
        [6142]={"Clam Bait","ffffffffffffffff","",0,
            {"soft-shelled clam meat",381907,15924,"item",1,10,71346,"Look for soft-shelled clams around the shipwreck off the coast north of Shadowprey Village.",{[71346]=true}},
        },
        [6161]={"Claim Rackmore's Treasure!","ffffffffffffffff","",0,
            {"rackmore's silver key",383684,15878,"item",1,1,71346,"Bring both the silver and golden keys to Rackmore's Chest on Ranazjar Isle.",{[71346]=true}},
            {"rackmore's golden key",383685,15881,"item",1,1,71346,"Bring both the silver and golden keys to Rackmore's Chest on Ranazjar Isle.",{[71346]=true}},
        },
        [91752]={"The Big Picture","ffffffffffffffff","",0,
            {"sack of \"picture\" books",463373,247886,"item",1,1,71346,"The quest points toward the back of the kobold mine for Shinyfinder Narf, who has the books.",{[71346]=true}},
        },
        [91862]={"Lumina Windsinger","0000000000000010","H",2,
            {"fenris isle key",469661,267412,"item",1,1,71346,"Get the Fenris Isle Key from the nearby Rot Hide gnolls, then take it to Lumina's cage.",{[71346]=true}},
        },
        [96335]={"The Man in the Iron Chains","ffffffffffffffff","",0,
            {"ornate shackle key",472871,274029,"item",1,1,71346,"Bring The Questioner's key back to the prisoner in chains inside Alcaz Prison.",{[71346]=true}},
        },
        [97329]={"Where's the Key?","ffffffffffffffff","",0,
            {"primitive key",475819,277957,"item",1,1,71346,"Search the Bloodscalp at the Ruins of Zul'kunda, then bring the key to Zimmix at his cage so he can free himself.",{[71346]=true}},
        },
    }

    function AT.GetRankQuestRecordedAccessHint(qid,objective,list,item)
        local p=pos(qid) and accessHints[qid]
        if not p or not public(objective,"table") or not public(list,"table") or #list>32
            or not public(objective.type,"string") or not public(objective.text,"string")
            or #objective.text>190 then return end
        local caption=cleanObjective(objective.text)
        if not caption or caption=="" then return end
        caption=caption:gsub("[%.!]+$","")
        local selected
        for i=5,#p do
            local row=p[i]
            if nativeFieldMatch(objective,row,caption) then
                if selected then return end
                selected=row
            end
        end
        if not selected or not public(item,"nil")
            and (not pos(item) or selected[4]~="item" or item~=selected[3]) then return end
        local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
        if not def or def[9]~=p[1] or def[5]~=p[2] then return end
        for _,key in ipairs({"typeId","typeID"}) do
            local v=objective[key]
            if not public(v,"nil") and (not public(v,"number") or v~=selected[5]) then return end
        end
        for _,key in ipairs({"questID","questId"}) do
            local v=objective[key]
            if not public(v,"nil") and (not pos(v) or v~=qid) then return end
        end
        for _,key in ipairs({"hidden","isHidden","isLocked","isAvailable"}) do
            local v=objective[key]
            if not public(v,"nil") and (not public(v,"boolean") or v==(key~="isAvailable")) then return end
        end
        local note=rankExactManualSceneHint(qid,objective,p)
        if not note then return end
        local matches,contains=0,false
        for _,o in ipairs(list) do
            if not public(o,"table") or not public(o.type,"string") or not public(o.text,"string")
                or #o.text>190 then return end
            if o.type==selected[4] then
                local label=cleanObjective(o.text)
                if not label then return end
                label=label:gsub("[%.!]+$","")
                for i=5,#p do
                    local r=p[i]
                    if r[1]==label and r[2]==selected[2] and r[3]==selected[3] then
                        matches=matches+1
                        break
                    end
                end
            end
            if o==objective then contains=true end
        end
        if contains and matches==1 then return note end
    end
end

function AT.GetRankQuestCreditActionHint(qid,o)
    local p=pos(qid) and fieldCreditActions[qid]
    if not p then return AT.GetRankQuestManualSceneHint(qid,o) end
    if not p or not public(o,"table") or not public(o.finished,"boolean") or o.finished
        or not public(o.text,"string") or #o.text>190 or not english() then return end
    local caption=cleanObjective(o.text)
    if not caption then return end
    caption=caption:gsub("[%.!]+$","")
    local rule
    for i=4,#p do
        if nativeFieldMatch(o,p[i],caption) then
            if rule then return end
            rule=p[i]
        end
    end
    if not rule then return end
    local build,version=cohortClientBuild()
    if version~="1.60.1" or (build~=71139 and build~=71309 and build~=71346) or build<rule[7] then return end
    local Q=C_QuestLog
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local title=value(Q and Q.GetTitleForQuestID,qid)
    if not def or def[9]~=p[1] or title~=nil and title~=p[1]
        or value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.IsFailed,qid)==true
        or value(Q and Q.IsQuestDisabledForSession,qid)==true or value(Q and Q.IsQuestFlaggedCompleted,qid)==true then return end
    local ready=value(Q and Q.ReadyForTurnIn,qid)
    if ready==true or ready==1 then return end
    local faction=value(UnitFactionGroup,"player")
    local side=faction=="Alliance" and "A" or faction=="Horde" and "H"
    if not side or p[3]~="" and p[3]~=side then return end
    if p[2]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
            or value(AT.QuestCatalogRaceAllows,p[2],race,side=="H" and 2 or 1)~=true then return end
    end
    return rule[8]
end

-- Search/access directions for exact Forever item objectives, independently
-- of the source attribution the addon already resolves from observations.
-- Efficient Games enUS native quest exports (CC BY 4.0); see README.
local questItemFieldHints={
    -- Exact native English source landmarks for held item counters on 71346.
    -- Quest text + named/item-conditioned acquisition witnesses, not waypoints.
    -- Efficient Games CC BY 4.0 (pinned current build export, see README).
    [20]={"Blackrock Menace","ffffffffffffffff","A",0,{"battleworn axe",380091,3014,"item",1,10,71346,"Look for the Blackrock camps north of Lakeshire or in southeastern Redridge.",nil,true,"authored-corpse"},{"battleworn axes",380091,3014,"item",1,10,71346,"Look for the Blackrock camps north of Lakeshire or in southeastern Redridge.",nil,true,"authored-corpse"}},
    [34]={"An Unwelcome Guest","ffffffffffffffff","A",0,{"bellygrub's tusk",379967,3631,"item",1,1,71346,"Look for Bellygrub in the field southwest of Lakeshire; the quest says he may wander into the garden.",nil,true,"authored-corpse"}},
    [126]={"Howling in the Hills","ffffffffffffffff","A",0,{"yowler's paw",379990,3614,"item",1,1,71346,"Look for Yowler in the hills above Lakeshire, with his gnoll pack.",nil,true,"authored-corpse"}},
    [169]={"WANTED: Gath'Ilzogg","ffffffffffffffff","A",0,{"head of gath'ilzogg",380104,3633,"item",1,1,71346,"Look for Gath'Ilzogg at the occupied keep, not in Lakeshire.",nil,true,"authored-corpse"}},
    [177]={"Look to the Stars","ffffffffffffffff","A",0,{"mary's looking glass",380105,1946,"item",1,1,71346,"Look for the Insane Ghoul at the Tranquil Gardens Cemetery.",nil,true,"authored-corpse"}},
    [181]={"Look to the Stars","ffffffffffffffff","A",0,{"ogre's monocle",381141,1968,"item",1,1,71346,"Look for Zzarc'Vul at the ogre mound in southern Duskwood.",nil,true,"authored-corpse"}},
    [249]={"Morganth","ffffffffffffffff","A",0,{"pendant of shadow",380994,3617,"item",1,1,71346,"Find Morganth in the Tower of Ilgalar. The Tower of Azora is where you return the pendant.",nil,true,"authored-corpse"}},
    [256]={"WANTED: Chok'sul","ffffffffffffffff","A",0,{"chok'sul's head",380056,2561,"item",1,1,71346,"Look for Chok'sul at the ogre camp in northeastern Loch Modan.",nil,true,"authored-corpse"}},
    [271]={"Vyrin's Revenge","ffffffffffffffff","A",0,{"ol' sooty's head",380326,2713,"item",1,1,71346,"Look for Ol' Sooty near his lair in the hills above Thelsamar.",nil,true,"authored-corpse"}},
    [279]={"Claws from the Deep","ffffffffffffffff","A",0,{"gobbler's head",380138,3618,"item",1,1,71346,"Look for Gobbler by the river inlet and murloc hovels north of Menethil.",nil,true,"authored-corpse"}},
    [347]={"Rethban Ore","ffffffffffffffff","A",0,{"rethban ore",380279,2798,"item",1,5,71346,"Look for Rethban Ore in the Rethban Caverns. The Redridge Drudgers there gather it too.",nil,true,"authored-corpse"}},
    [381]={"The Scarlet Crusade","ffffffffffffffff","H",0,{"scarlet armband",380334,3266,"item",1,12,71346,"Look for Scarlet Converts and Initiates at the camp southeast of Executor Arren.",nil,true,"authored-corpse"},{"scarlet armbands",380334,3266,"item",1,12,71346,"Look for Scarlet Converts and Initiates at the camp southeast of Executor Arren.",nil,true,"authored-corpse"}},
    [451]={"A Recipe For Death","ffffffffffffffff","H",0,{"lake creeper moss",380356,3257,"item",1,6,71346,"Look for Lake Creepers on the islands in Lake Lordamere. Skulker moss counts separately.",nil,true,"authored-corpse"},{"hardened tumor",380357,3258,"item",1,1,71346,"Look for the Hardened Tumor on the Vile Fin murlocs; the two kinds of moss are separate.",nil,true,"authored-corpse"}},
    [464]={"War Banners","ffffffffffffffff","A",0,{"dragonmaw war banner",381179,3337,"item",1,8,71346,"Look for the Dragonmaw encampment northeast of Menethil for these banners.",nil,true,"authored-corpse"},{"dragonmaw war banners",381179,3337,"item",1,8,71346,"Look for the Dragonmaw encampment northeast of Menethil for these banners.",nil,true,"authored-corpse"}},
    [470]={"Digging Through the Ooze","ffffffffffffffff","A",0,{"sida's bag",380636,3349,"item",1,1,71346,"Look for the oozes at Ironbeard's Tomb near Dun Modr for Sida's bag.",nil,true,"authored-corpse"}},
    [484]={"Young Crocolisk Skins","ffffffffffffffff","A",0,{"young crocolisk skin",380162,3397,"item",1,6,71346,"Look for young crocolisks in the waters just outside Menethil.",nil,true,"authored-corpse"},{"young crocolisk skins",380162,3397,"item",1,6,71346,"Look for young crocolisks in the waters just outside Menethil.",nil,true,"authored-corpse"}},
    [544]={"Prison Break In","ffffffffffffffff","H",0,{"bloodstone oval",380532,3688,"item",1,1,71346,"Look for Kegan Darkmar in the Lordamere Internment Camp.",nil,true,"authored-corpse"},{"bloodstone marble",380530,3689,"item",1,1,71346,"Look for Ricter in the Lordamere Internment Camp.",nil,true,"authored-corpse"},{"bloodstone shard",380531,3690,"item",1,1,71346,"Look for Alina in the Lordamere Internment Camp.",nil,true,"authored-corpse"},{"bloodstone wedge",380529,3691,"item",1,1,71346,"Look for Dermot in the Lordamere Internment Camp.",nil,true,"authored-corpse"}},
    [556]={"Stone Tokens","ffffffffffffffff","H",0,{"worn stone token",380597,3714,"item",1,10,71346,"The quest suggests collecting these tokens at the Dalaran internment camp west of Hillsbrad.",nil,true,"authored-corpse"},{"worn stone tokens",380597,3714,"item",1,10,71346,"The quest suggests collecting these tokens at the Dalaran internment camp west of Hillsbrad.",nil,true,"authored-corpse"}},
    [671]={"Foul Magics","aa2aaaaa4e0ab3b2","H",0,{"bloodstone amulet",380623,4495,"item",1,10,71346,"Check the Syndicate at Northfold Manor for the Bloodstone Amulets.",nil,true,"authored-corpse"},{"bloodstone amulets",380623,4495,"item",1,10,71346,"Check the Syndicate at Northfold Manor for the Bloodstone Amulets.",nil,true,"authored-corpse"}},
    [789]={"Sting of the Scorpid","ffffffffffffffff","H",0,{"scorpid worker tail",380649,4862,"item",1,10,71346,"Look for Scorpid Workers northwest of the Den in the Valley of Trials.",nil,true,"authored-corpse"},{"scorpid worker tails",380649,4862,"item",1,10,71346,"Look for Scorpid Workers northwest of the Den in the Valley of Trials.",nil,true,"authored-corpse"}},
    [790]={"Sarkoth","ffffffffffffffff","H",0,{"sarkoth's mangled claw",380806,4905,"item",1,1,71346,"Look for Sarkoth on the plateau south of Hana'zua.",nil,true,"authored-corpse"}},
    [794]={"Burning Blade Medallion","ffffffffffffffff","H",0,{"burning blade medallion",381383,4859,"item",1,1,71346,"Find Yarrog Baneshadow in the Burning Blade cave north and west of the Den.",nil,true,"authored-corpse"}},
    [817]={"Practical Prey","ffffffffffffffff","H",0,{"durotar tiger fur",381213,4892,"item",1,4,71346,"Look for Durotar Tigers on the islands south of Sen'jin Village.",nil,true,"authored-corpse"},{"durotar tiger furs",381213,4892,"item",1,4,71346,"Look for Durotar Tigers on the islands south of Sen'jin Village.",nil,true,"authored-corpse"}},
    [827]={"Skull Rock","ffffffffffffffff","H",0,{"searing collar",380845,4871,"item",1,6,71346,"Look for the Burning Blade cultists inside Skull Rock for their collars.",nil,true,"authored-corpse"},{"searing collars",380845,4871,"item",1,6,71346,"Look for the Burning Blade cultists inside Skull Rock for their collars.",nil,true,"authored-corpse"}},
    [873]={"Isha Awak","ffffffffffffffff","H",0,{"heart of isha awak",381312,5104,"item",1,1,71346,"Swim out from the Barrens coast to look for Isha Awak.",nil,true,"authored-corpse"}},
    [907]={"Enraged Thunder Lizards","ffffffffffffffff","H",0,{"thunder lizard blood",381220,5143,"item",1,3,71346,"Look for Thunderheads and other thunder lizards in the southern Barrens.",nil,true,"authored-corpse"}},
    [5726]={"Hidden Enemies","ffffffffffffffff","H",0,{"lieutenant's insignia",383869,14544,"item",1,1,71346,"Look for the Burning Blade inside Skull Rock east of Orgrimmar for the insignia.",nil,true,"authored-corpse"}},
    [6583]={"The Test of Skulls, Somnus","ffffffffffffffff","H",0,{"the skull of somnus",382353,16870,"item",1,1,71346,"Look for the Green Flight champion Somnus in the Swamp of Sorrows.",nil,true,"authored-corpse"}},
    [6584]={"The Test of Skulls, Chronalis","ffffffffffffffff","H",0,{"the skull of chronalis",382437,16871,"item",1,1,71346,"Look for Chronalis guarding the Caverns of Time in Tanaris.",nil,true,"authored-corpse"}},
    [6585]={"The Test of Skulls, Axtroz","ffffffffffffffff","H",0,{"the skull of axtroz",383082,16872,"item",1,1,71346,"Look for Axtroz around Grim Batol in the Wetlands.",nil,true,"authored-corpse"}},
    [91755]={"Leaves to Ligatures","ffffffffffffffff","",0,{"verdant leaves",463378,247892,"item",1,12,71346,"Look for Tainted Shrubbery in the foothills of Mount Hyjal for Verdant Leaves.",nil,true,"authored-corpse"}},
    [91923]={"Celastrus the Bitter","ffffffffffffffff","",0,{"broken frond of celastrus",463696,282028,"item",1,1,71346,"Look for Celastrus on the slopes east of Thylaen in Mount Hyjal.",nil,true,"authored-corpse"}},
    [92470]={"Foul Matriarch","ffffffffffffffff","",0,{"head of urs'anah",464781,252665,"item",1,1,71346,"Look for Urs'anah in the caves west of Thendal Grove.",nil,true,"authored-corpse"}},
    [92473]={"Aggressive Encroachment","ffffffffffffffff","",0,{"scrawny ursera claw",464786,251918,"item",1,6,71346,"Look for Scrawny Ursera south of Thendal Grove.",nil,true,"authored-corpse"},{"scrawny ursera claws",464786,251918,"item",1,6,71346,"Look for Scrawny Ursera south of Thendal Grove.",nil,true,"authored-corpse"}},
    [92550]={"Havoc in the Highlands","ffffffffffffffff","",0,{"commander cyclas's head",466245,252661,"item",1,1,71346,"Look for Commander Cyclas in the ruins of Falaath Village.",nil,true,"authored-corpse"}},
    [92684]={"Ornery Ornery Galestriders","ffffffffffffffff","",0,{"lowlands galestrider tenderloin",465409,253597,"item",1,7,71346,"Look for Ornery Galestriders in the Gustberry Lowlands, not the highlands variety.",nil,true,"authored-corpse"},{"lowlands galestrider tenderloins",465409,253597,"item",1,7,71346,"Look for Ornery Galestriders in the Gustberry Lowlands, not the highlands variety.",nil,true,"authored-corpse"}},
    [92685]={"The Hills Have Eyes","ffffffffffffffff","",0,{"blood-stained bandit mask",465408,253596,"item",1,7,71346,"Check the bandit camp in the hills north of Windfield Orchard.",nil,true,"authored-corpse"},{"blood-stained bandit masks",465408,253596,"item",1,7,71346,"Check the bandit camp in the hills north of Windfield Orchard.",nil,true,"authored-corpse"}},
    [92706]={"WANTED: Bruuz","ffffffffffffffff","",0,{"bruuz's dorsal fin",465433,253710,"item",1,1,71346,"Look in the water near Ratchet's shipping dock for Bruuz.",nil,true,"authored-corpse"}},
    [93317]={"Crab Season","ffffffffffffffff","",0,{"windsong crawler meat",466417,257941,"item",1,6,71346,"Look for Windsong Crawlers along the lake shore and in the rivers.",nil,true,"authored-corpse"}},
    [93318]={"WANTED: Vulgara the Insatiable","ffffffffffffffff","",0,{"vulgara's head",466418,257942,"item",1,1,71346,"Check the hilltop southwest of Shen'dar Village for Vulgara.",nil,true,"authored-corpse"}},
    [93319]={"Pilfered Windstones","ffffffffffffffff","",0,{"pilfered windstone",466421,257945,"item",1,10,71346,"Check the bandit cave north of Teeri Wellwind for the pilfered Windstones.",nil,true,"authored-corpse"},{"pilfered windstones",466421,257945,"item",1,10,71346,"Check the bandit cave north of Teeri Wellwind for the pilfered Windstones.",nil,true,"authored-corpse"}},
    [93736]={"Unwelcome Spirits","aa2aaaaa4e0ab3b2","H",0,{"wind hollow essence",467317,262357,"item",1,10,71346,"Disperse Wind Hollows in Shadowgale Forest and recover the essences.",nil,true,"authored-corpse"},{"wind hollow essences",467317,262357,"item",1,10,71346,"Disperse Wind Hollows in Shadowgale Forest and recover the essences.",nil,true,"authored-corpse"}},
    [93740]={"Blood for Blood","aa2aaaaa4e0ab3b2","H",0,{"al'aketh windstone charm",467270,255658,"item",1,10,71346,"Look for Al'Aketh cultists in the Gustberry Lowlands for the windstone charms.",nil,true,"authored-corpse"},{"al'aketh windstone charms",467270,255658,"item",1,10,71346,"Look for Al'Aketh cultists in the Gustberry Lowlands for the windstone charms.",nil,true,"authored-corpse"}},
    [94486]={"Feathers for Binding","ffffffffffffffff","",0,{"pristine shriekling feathers",468817,265140,"item",1,20,71346,"Look for Shadowgale Shrieklings in Shadowgale Forest for the binding feathers.",nil,true,"authored-corpse"},{"pristine shriekling feather",468817,265140,"item",1,20,71346,"Look for Shadowgale Shrieklings in Shadowgale Forest for the binding feathers.",nil,true,"authored-corpse"}},
    [95317]={"Notation, Notation, Notation","ffffffffffffffff","",0,{"fel ash experimentation notes",473176,274396,"item",1,12,71346,"Look for Ashen Acolytes at the camp up the mountain from Curious Crow.",nil,true,"authored-corpse"}},
    [95378]={"The Hydra's Head","ffffffffffffffff","",0,{"bones of dazka shadowsleep",472569,273292,"item",1,1,71346,"Find Dazka Shadowsleep in the Alchemist ward with the potions.",nil,true,"authored-corpse"},{"bones of tyaeha darkoath",470465,273291,"item",1,1,71346,"Find Tyaeha Darkoath at the House of Diseases by the creepy tree.",nil,true,"authored-corpse"},{"bones of frezzlie popwhiz",472570,273290,"item",1,1,71346,"Find Frezzlie Popwhiz by the slime pits along the camp's northern ridge.",nil,true,"authored-corpse"}},
    [95380]={"A Prolific Source","ffffffffffffffff","",0,{"fel-slime ooze",470469,273008,"item",1,8,71346,"Look for Noxious Slimes in the fel blood pools behind the quest giver.",nil,true,"authored-corpse"}},
    [95999]={"WANTED: Incinerator Gar'im","55155555b1354c4d","A",0,{"broken staff of incinerator gar'im",471791,271872,"item",1,1,71346,"Look for Incinerator Gar'im in Render's Valley, not in Lakeshire.",nil,true,"authored-corpse"}},
    [97282]={"Stormy Potential","ffffffffffffffff","",0,{"charged thunder lizard organ",475722,277665,"item",1,5,71346,"Look for the thunder lizards in the gorge west of Rezlak's camp.",nil,true,"authored-corpse"},{"charged thunder lizard organs",475722,277665,"item",1,5,71346,"Look for the thunder lizards in the gorge west of Rezlak's camp.",nil,true,"authored-corpse"}},
    [98072]={"Crocs of the Sky","ffffffffffffffff","",0,{"pristine crimson scale",476845,279385,"item",1,8,71346,"Look for the whelps east of Menethil along the Green Belt.",nil,true,"authored-corpse"},{"pristine crimson scales",476845,279385,"item",1,8,71346,"Look for the whelps east of Menethil along the Green Belt.",nil,true,"authored-corpse"}},
    [98245]={"Razormaw Needling","55155555b1354c4d","A",0,{"razormaw incisor",477104,280103,"item",1,10,71346,"Look for Razormaw raptors at Raptor Ridge and Saltspray Glen.",nil,true,"authored-corpse"},{"razormaw incisors",477104,280103,"item",1,10,71346,"Look for Razormaw raptors at Raptor Ridge and Saltspray Glen.",nil,true,"authored-corpse"}},
    [98282]={"Alchemical Hazards","55155555b1354c4d","A",0,{"unruptured stalker gland",477235,280319,"item",1,1,71346,"Look for the spiders at Thelgen Rock in the southeastern Wetlands.",nil,true,"authored-corpse"}},
    [99152]={"As Above, So Below","aa2aaaaa4e0ab3b2","H",0,{"faintly glowing bone",479469,286259,"item",1,6,71346,"Look for the glowing bones beneath Shadowvale, not above ground in the village.",nil,true,"authored-corpse"},{"faintly glowing bones",479469,286259,"item",1,6,71346,"Look for the glowing bones beneath Shadowvale, not above ground in the village.",nil,true,"authored-corpse"}},
    -- Exact native non-combat acquisition directions. These are prose-only,
    -- not route destinations, current supply, or creature loot observations.
    -- Native English quest templates from Efficient Games, CC BY 4.0 (README).
[1579]={"Gaffer Jacks","ffffffffffffffff","A",0,{"gaffer jacks",381823,6717,"item",1,8,71139,"Fish off the Darkshore coast near Auberdine for the lost Gaffer Jacks.",{[71139]=true,[71309]=true,[71346]=true},true,"collection"},{"gaffer jack",381823,6717,"item",1,8,71139,"Fish off the Darkshore coast near Auberdine for the lost Gaffer Jacks.",{[71139]=true,[71309]=true,[71346]=true},true,"collection"}},
    [1796]={"Components for the Enchanted Gold Bloodrobe","ffffffffffffffff","",9,{"robes of arcana",381862,5770,"item",1,1,71139,"Have a tailor make Robes of Arcana, or acquire a finished robe from another player.",{[71139]=true,[71309]=true,[71346]=true},true,"collection"}},
    [89228]={"Winter Frontier Fishery","55155555b1354c4d","A",0,{"winter squid",459754,13755,"item",1,10,71139,"Fish along the Azshara coast when Winter Squid are in season, or turn in squid you already have.",{[71139]=true,[71309]=true,[71346]=true},true,"collection"},{"raw winter squid",459754,13755,"item",1,10,71139,"Fish along the Azshara coast when Winter Squid are in season, or turn in squid you already have.",{[71139]=true,[71309]=true,[71346]=true},true,"collection"}},
    [91610]={"Winter Frontier Fishery","aa2aaaaa4e0ab3b2","H",0,{"winter squid",463113,13755,"item",1,10,71139,"Fish along the Azshara coast when Winter Squid are in season, or turn in squid you already have.",{[71139]=true,[71309]=true,[71346]=true},true,"collection"},{"raw winter squid",463113,13755,"item",1,10,71139,"Fish along the Azshara coast when Winter Squid are in season, or turn in squid you already have.",{[71139]=true,[71309]=true,[71346]=true},true,"collection"}},
    [91753]={"An Enchanting Lesson","ffffffffffffffff","A",0,{"luminous residue",463375,247884,"item",1,3,71139,"Disenchant Crude Wax Effigies from Kobold Geomancers for Luminous Residue.",{[71139]=true,[71309]=true,[71346]=true},true,"collection"}},
    [96873]={"A Pain in the Neck","aa2aaaaa4e0ab3b2","H",0,{"luminous residue",474447,247884,"item",1,3,71139,"Disenchant Hexed Pendants from trolls in the Echo Isles for Luminous Residue.",{[71139]=true,[71309]=true,[71346]=true},true,"collection"}},
    [97291]={"Unending Torment","aa2aaaaa4e0ab3b2","H",0,{"toxic skullcap",477805,281246,"item",1,1,71139,"Ask Tawny Grisette in Undercity's Trade Quarter for the Toxic Skullcap.",{[71139]=true,[71309]=true,[71346]=true},true,"collection"},{"blisterweed",475748,281300,"item",1,1,71139,"Look for Blisterweed by the herbalism trainers in Undercity.",{[71139]=true,[71309]=true,[71346]=true},true,"collection"},{"essence of agony",477806,8923,"item",1,1,71139,"Check a poison vendor in Undercity's Rogues' Quarter for Essence of Agony.",{[71139]=true,[71309]=true,[71346]=true},true,"collection"}},
    -- Native quest wording explicitly identifies these exact item sources.
    -- This is a read-only instruction, not a loot-rate or target assignment.
    -- Efficient Games, CC BY 4.0; scoped to the witnessed Forever builds.
    [3661]={"Favored of Elune?","ffffffffffffffff","A",0,{"wildkin feather",382331,10819,"item",1,15,71139,"Look for Vicious, Primitive, or Savage Owlbeasts in the Hinterlands.",{[71139]=true,[71309]=true,[71346]=true},true}},
    [78091]={"Earning Your Salt","55155555b1354c4d","A",0,{"summoner's salt",443904,209778,"item",1,14,71309,"Collect the salt from Blackrock Summoners in Redridge Mountains.",{[71309]=true,[71346]=true},true}},
    [86777]={"Master Feardred","ffffffffffffffff","",0,{"feardred's amulet",457386,235334,"item",1,1,71139,"Defeat Master Feardred to recover his amulet.",{[71139]=true,[71309]=true,[71346]=true},true}},
    [87346]={"Chieftain Bloodmaw","ffffffffffffffff","",0,{"bloodmaw's basher",457906,236631,"item",1,1,71139,"Defeat Chieftain Bloodmaw in Felpaw Village to recover his mace.",{[71139]=true,[71309]=true,[71346]=true},true}},
    [88809]={"Preserving Eldarath","55155555b1354c4d","A",0,{"eldarath relic",459134,280608,"item",1,12,71139,"For the relics, look for Spitelash Serpent Guards, Sirens, or Myrmidons in Eldarath.",{[71139]=true,[71309]=true,[71346]=true},true},{"lord sarthiss' head",459135,280610,"item",1,1,71139,"Lord Sarthiss is the source of the head; the relics are a separate objective.",{[71139]=true,[71309]=true,[71346]=true},true}},
    [91698]={"Barkskin Breakout","ffffffffffffffff","",0,{"deadwood key",472498,272936,"item",1,1,71139,"Recover the Deadwood Key from a Deadwood Warden before opening the cage.",{[71139]=true,[71309]=true,[71346]=true},true}},
    [95107]={"Deeproar Down","ffffffffffffffff","",0,{"broken staff",469830,268507,"item",1,1,71139,"Recover the Broken Staff from Chieftain Deeproar after defeating him.",{[71139]=true,[71309]=true,[71346]=true},true}},
    [96126]={"An Ogre's Captive","55155555b1354c4d","A",0,{"gronok's key",472370,272190,"item",1,1,71139,"Recover Gronok's Key from Gronok the Butcher to free Dunston.",{[71139]=true,[71309]=true,[71346]=true},true}},
    [98042]={"It's All Fun and Games Until...","ffffffffffffffff","A",0,{"peerless eye",476778,279279,"item",1,1,71139,"Twilight Disciples and Twilight Thugs at the Master's Glaive can supply this eye.",{[71139]=true,[71309]=true,[71346]=true},true}},
    [98403]={"Twisted Hatred","ffffffffffffffff","A",0,{"mature fel moss",477605,281023,"item",1,1,71139,"Recover the Mature Fel Moss from Xethorr the Wicked. Befouled Webwoods are the other objective.",{[71139]=true,[71346]=true},true}},
    -- Current English native quest/item prose paired with named creature templates
    -- or (Ashenvale only) exact same-quest opened loot observations.
    -- Efficient Games, CC BY 4.0, d74e924305bd6b602a99ee6973e0d3b0c6b6ea89.
    -- An authored hunt has no drop rate, spawn, or automatic action implied.
    [133]={"Ghoulish Effigy","ffffffffffffffff","A",0,{"ghoul rib",380112,884,"item",1,7,71346,"For Ghoul Ribs, Brain Eaters and Rotted Ones count alongside the other ghouls.",nil,true,"authored-corpse"},{"ghoul ribs",380112,884,"item",1,7,71346,"For Ghoul Ribs, Brain Eaters and Rotted Ones count alongside the other ghouls.",nil,true,"authored-corpse"}},
    [500]={"Crushridge Bounty","ffffffffffffffff","A",0,{"dirty knucklebones",380187,2843,"item",1,9,71346,"Look for Crushridge ogres around the ruined city of Alterac, north of Southshore.",nil,true,"authored-corpse"}},
    [766]={"Mazzranache","ffffffffffffffff","H",0,{"swoop gizzard",381166,4807,"item",1,1,71346,"Get the gizzard from a Swoop in Mulgore. It is separate from the Plainstrider Scale.",nil,true,"authored-corpse"}},
    [1138]={"Fruit of the Sea","ffffffffffffffff","A",0,{"fine crab chunks",381320,12237,"item",1,6,71346,"Encrusted Tide Crawlers and Reef Crawlers both supply the Fine Crab Chunks.",nil,true,"authored-corpse"},{"fine crab chunk",381320,12237,"item",1,6,71346,"Encrusted Tide Crawlers and Reef Crawlers both supply the Fine Crab Chunks.",nil,true,"authored-corpse"}},
    [1476]={"Hearts of the Pure","ffffffffffffffff","H",9,{"dalin's heart",381371,6312,"item",1,1,71346,"Look for Dalin Forgewright by the Greymane Wall. His heart is separate from Corma's.",nil,true,"authored-corpse"},{"corma's heart",381372,6313,"item",1,1,71346,"Find Corma Villard in the Wetlands for Corma's Heart.",nil,true,"authored-corpse"}},
    [3443]={"Forging the Shaft","ffffffffffffffff","",0,{"thorium plated dagger",382664,10551,"item",1,8,71346,"Look for Dark Iron Taskmasters or Slavers inside the Cauldron for the daggers.",nil,true,"authored-corpse"},{"thorium plated daggers",382664,10551,"item",1,8,71346,"Look for Dark Iron Taskmasters or Slavers inside the Cauldron for the daggers.",nil,true,"authored-corpse"}},
    [65593]={"Hearts of the Lovers","ffffffffffffffff","H",9,{"avelina's heart",423131,190179,"item",1,1,71346,"Find Avelina Lilly at Ambermill in Silverpine Forest. Isaac is a separate stop.",nil,true,"authored-corpse"},{"isaac's heart",423132,190180,"item",1,1,71346,"Find Isaac Pearson at Ratchet in the Barrens. Avelina is a separate stop.",nil,true,"authored-corpse"}},
    [86757]={"Slowing the Orc Advance","55155555b1354c4d","A",0,{"jagged orcish sword",476916,279505,"item",1,6,71346,"Horde Grunts near the eastern Ashenvale camp were recorded with these swords.",nil,true,"authored-corpse"},{"jagged orc swords",476916,279505,"item",1,6,71346,"Horde Grunts near the eastern Ashenvale camp were recorded with these swords.",nil,true,"authored-corpse"},{"jagged orc sword",476916,279505,"item",1,6,71346,"Horde Grunts near the eastern Ashenvale camp were recorded with these swords.",nil,true,"authored-corpse"},{"jagged orcish swords",476916,279505,"item",1,6,71346,"Horde Grunts near the eastern Ashenvale camp were recorded with these swords.",nil,true,"authored-corpse"},{"curved orcish dagger",476917,279507,"item",1,4,71346,"Horde Scouts near the eastern Ashenvale camp were recorded with these daggers.",nil,true,"authored-corpse",0},{"curved orc daggers",476917,279507,"item",1,4,71346,"Horde Scouts near the eastern Ashenvale camp were recorded with these daggers.",nil,true,"authored-corpse",0},{"curved orc dagger",476917,279507,"item",1,4,71346,"Horde Scouts near the eastern Ashenvale camp were recorded with these daggers.",nil,true,"authored-corpse",0},{"curved orcish daggers",476917,279507,"item",1,4,71346,"Horde Scouts near the eastern Ashenvale camp were recorded with these daggers.",nil,true,"authored-corpse",0}},
    [92014]={"Fox Hole","55155555b1354c4d","A",0,{"rustleaf fox tail",473383,274586,"item",1,9,71346,"Look for Rustleaf Foxes near the burrow under the boulders by Punchy's supplies.",nil,true,"authored-corpse"},{"rustleaf fox tails",473383,274586,"item",1,9,71346,"Look for Rustleaf Foxes near the burrow under the boulders by Punchy's supplies.",nil,true,"authored-corpse"}},
    [97490]={"Halt the Hail","ffffffffffffffff","",0,{"hailspite frostmoss",476017,278091,"item",1,1,71346,"Look for Hailspite in the southern hills of Winterspring for the frostmoss.",nil,true,"authored-corpse"}},
    -- Eastern Kingdoms: typed native item counters plus exact successful object opens.
    [64]={"The Forgotten Heirloom","ffffffffffffffff","A",0,{"furlbrow's pocket watch",379995,841,"item",1,1,71139,"Open the wardrobe inside Furlbrow's farmhouse by the pumpkin field west of the wagon.",{[71139]=true,[71309]=true,[71346]=true}}},
    [125]={"The Lost Tools","ffffffffffffffff","A",0,{"oslow's toolbox",380007,1309,"item",1,1,71309,"Dive to the bottom of Lake Everstill and open the Sunken Chest for Oslow's toolbox.",{[71309]=true,[71346]=true}}},
    [151]={"Poor Old Blanchy","ffffffffffffffff","A",0,{"handful of oats",381110,1528,"item",1,8,71139,"Look for sacks of oats at the Westfall farms southwest of the stranded wagon.",{[71139]=true,[71309]=true,[71346]=true}},{"handfuls of oats",381110,1528,"item",1,8,71139,"Look for sacks of oats at the Westfall farms southwest of the stranded wagon.",{[71139]=true,[71309]=true,[71346]=true}}},
    [299]={"Uncovering the Past","ffffffffffffffff","A",0,{"ados fragment",380084,2658,"item",1,1,71309,"Search the Ancient Relics at Whelgar's excavation for Ados; Neru comes from a separate patch of loose soil.",{[71309]=true,[71346]=true}},{"modr fragment",380085,2659,"item",1,1,71309,"Search the Ancient Relics at Whelgar's excavation for Modr; each tablet fragment is a separate pickup.",{[71309]=true,[71346]=true}},{"golm fragment",380086,2660,"item",1,1,71309,"Search the Ancient Relics at Whelgar's excavation for Golm, not the loose soil for Neru.",{[71309]=true,[71346]=true}},{"neru fragment",380087,2661,"item",1,1,71309,"Search the Loose Soil at Whelgar's excavation specifically for Neru. Look in Ancient Relics for the others.",{[71309]=true,[71346]=true}}},
    [585]={"Speaking with Nezzliok","ffffffffffffffff","H",0,{"balia'mah trophy",380675,3906,"item",1,1,71309,"Take a skull from the Balia'mah trophy pile. The other two villages don't count for this trophy.",{[71309]=true,[71346]=true}},{"ziata'jai trophy",380676,3907,"item",1,1,71309,"Take a skull from the Ziata'jai trophy pile. Keep it separate from the Balia'mah and Zul'Mamwe trophies.",{[71309]=true,[71346]=true}},{"zul'mamwe trophy",380677,3908,"item",1,1,71309,"Take a skull from the Zul'Mamwe trophy pile before returning all three to the Grom'gol cauldron.",{[71309]=true,[71346]=true}}},
    [604]={"The Bloodsail Buccaneers","ffffffffffffffff","",0,{"bloodsail charts",381236,3920,"item",1,1,71139,"Take the charts from the Bloodsail southern command post on the Wild Shore; the written orders are a separate pickup.",{[71139]=true,[71309]=true,[71346]=true}},{"bloodsail orders",381237,3921,"item",1,1,71139,"Take the written orders from the Bloodsail southern command post on the Wild Shore; the charts are a separate pickup.",{[71139]=true,[71309]=true,[71346]=true}}},
    [92747]={"Moonbrook Espionage","55155555b1354c4d","A",0,{"suspicious industrial supplies",465713,254676,"item",1,8,71139,"Search the suspicious crates in Moonbrook for evidence of industrial activity; this step is in town.",{[71139]=true,[71309]=true,[71346]=true}}},
    [94615]={"Foal Play","55155555b1354c4d","A",0,{"pawprint tracing",469543,267223,"item",1,1,71139,"Inspect the tracks by the stables at Wheeler's Grange for a clue to the missing horses.",{[71139]=true,[71309]=true,[71346]=true}}},
    [94842]={"Unsavory Plant Food","55155555b1354c4d","A",0,{"fresh manure",469225,266156,"item",1,4,71139,"Pick up the manure at the ranch to the south. The shells and murloc heads are separate river objectives.",{[71139]=true,[71309]=true,[71346]=true}}},
    [94879]={"Scraps of Knowledge","55155555b1354c4d","A",0,{"twilight page",469294,266424,"item",1,5,71139,"Pick up the Twilight pages left in the ruined city of Sunnyglade, north of Farholde.",{[71139]=true,[71309]=true,[71346]=true}},{"twilight pages",469294,266424,"item",1,5,71139,"Pick up the Twilight pages left in the ruined city of Sunnyglade, north of Farholde.",{[71139]=true,[71309]=true,[71346]=true}}},
    [94923]={"Hats Off","55155555b1354c4d","A",0,{"robbie's hat",469335,266884,"item",1,1,71139,"Check the Hollow Clam Shell along the river by the murlocs. You can search the shell instead of fighting them.",{[71139]=true,[71309]=true,[71346]=true}}},
    [95123]={"A Blast Ye Scurvy Dogs!","ffffffffffffffff","",0,{"eastsea powder keg",469869,268346,"item",1,5,71139,"Search the powder kegs around the ruined Winstead, north of the wharfmaster.",{[71139]=true,[71309]=true,[71346]=true}},{"eastsea powder kegs",469869,268346,"item",1,5,71139,"Search the powder kegs around the ruined Winstead, north of the wharfmaster.",{[71139]=true,[71309]=true,[71346]=true}}},
    [95124]={"Admiral Lamora","ffffffffffffffff","",0,{"lamora's loot",470103,268506,"item",1,1,71309,"Search the Admiral's Treasure Chest on the Eastsea ship to the northeast. If it is locked, check Lamora for the key.",{[71309]=true,[71346]=true}}},
    [95156]={"Stuff 'Em and Stick 'Em","55155555b1354c4d","A",0,{"bundle of hay",470087,268536,"item",1,3,71139,"Collect the hay bales at Wheeler's farmstead just outside Farholde Keep.",{[71139]=true,[71309]=true,[71346]=true}},{"bundles of hay",470087,268536,"item",1,3,71139,"Collect the hay bales at Wheeler's farmstead just outside Farholde Keep.",{[71139]=true,[71309]=true,[71346]=true}}},
    [95261]={"It Takes Guts","ffffffffffffffff","",0,{"rotflesh mushroom",470208,268664,"item",1,8,71139,"Pick the Rotflesh Mushrooms in the cave by Windstead; the beast entrails are a separate objective.",{[71139]=true,[71309]=true,[71346]=true}},{"rotflesh mushrooms",470208,268664,"item",1,8,71139,"Pick the Rotflesh Mushrooms in the cave by Windstead; the beast entrails are a separate objective.",{[71139]=true,[71309]=true,[71346]=true}}},
    [95426]={"Rog'mar Supplies","55155555b1354c4d","A",0,{"rog'mar supply crate",473743,274975,"item",1,8,71139,"Look for Rog'mar supply crates in the training grounds north of Rog'mar.",{[71139]=true,[71346]=true}},{"horde supply shipment",473743,274975,"item",1,8,71139,"Look for Rog'mar supply crates in the training grounds north of Rog'mar.",{[71139]=true,[71346]=true}},{"rog'mar supply crates",473743,274975,"item",1,8,71139,"Look for Rog'mar supply crates in the training grounds north of Rog'mar.",{[71139]=true,[71346]=true}}},
    [95934]={"Proof of Profit","ffffffffffffffff","",0,{"cubic draconia",471677,271611,"item",1,1,71139,"Look for a crystal sticking out of the ground in the dragon caves. You need a sample, not a dragon kill.",{[71139]=true,[71309]=true,[71346]=true}}},
    [96009]={"High Stakes","55155555b1354c4d","A",0,{"wood bundle",471804,271877,"item",1,10,71139,"Pick up bundles from Turner's Logging Camp, at the mill northwest of Farholde Keep.",{[71139]=true,[71309]=true,[71346]=true}},{"wood bundles",471804,271877,"item",1,10,71139,"Pick up bundles from Turner's Logging Camp, at the mill northwest of Farholde Keep.",{[71139]=true,[71309]=true,[71346]=true}}},
    [96063]={"Gaseous Gold","ffffffffffffffff","",0,{"marsh gas vial",471899,272004,"item",1,8,71139,"Collect gas at the vents along the marshy ponds southwest of Sleebo.",{[71139]=true,[71309]=true,[71346]=true}},{"marsh gas vials",471899,272004,"item",1,8,71139,"Collect gas at the vents along the marshy ponds southwest of Sleebo.",{[71139]=true,[71309]=true,[71346]=true}}},
    [96139]={"The Valor Family","55155555b1354c4d","A",0,{"raven hill tome",472414,281046,"item",1,1,71309,"Examine the Memory of Valor at Raven Hill for the tome, then bring it to Sirra in Darkshire.",{[71309]=true,[71346]=true}}},
    [98197]={"Spoils of War","55155555b1354c4d","A",0,{"khaz modan timber",476984,279821,"item",1,6,71139,"Recover the timber stacks around Menethil Harbor; the Khaz Modan Iron is a separate pickup.",{[71139]=true,[71309]=true,[71346]=true}},{"khaz modan iron",476985,279822,"item",1,30,71139,"Recover the iron around Menethil Harbor; continue collecting it even after the timber objective is complete.",{[71139]=true,[71309]=true,[71346]=true}}},
    [98246]={"Trying Times","55155555b1354c4d","A",0,{"perfect razormaw egg",477114,280132,"item",1,12,71346,"Search the nests for intact eggs at Raptor Ridge and Saltspray Glen; cracked eggs are not the goal.",{[71346]=true}},{"perfect razormaw eggs",477114,280132,"item",1,12,71346,"Search the nests for intact eggs at Raptor Ridge and Saltspray Glen; cracked eggs are not the goal.",{[71346]=true}}},
    [98387]={"Blackrock Blockade","ffffffffffffffff","A",0,{"blackrock supplies",477503,280839,"item",1,10,71139,"Search the Blackrock encampments southeast below Stonewatch Keep for supply containers; the weapons count separately.",{[71139]=true,[71309]=true,[71346]=true}},{"stolen weapon",477559,280841,"item",1,8,71139,"Collect the stolen weapons from the encampments southeast below Stonewatch Keep; weapons and supplies count separately.",{[71139]=true,[71309]=true,[71346]=true}},{"stolen weapons",477559,280841,"item",1,8,71139,"Collect the stolen weapons from the encampments southeast below Stonewatch Keep; weapons and supplies count separately.",{[71139]=true,[71309]=true,[71346]=true}}},
    [99127]={"A Net Disaster","55155555b1354c4d","A",0,{"half-eaten fish",479441,286205,"item",1,7,71139,"Check the fishing traps in Crystal Lake for half-eaten fish; this step does not require fishing.",{[71139]=true,[71309]=true,[71346]=true}},{"half-eaten fishes",479441,286205,"item",1,7,71139,"Check the fishing traps in Crystal Lake for half-eaten fish; this step does not require fishing.",{[71139]=true,[71309]=true,[71346]=true}}},
    [99130]={"An Enticing Offer","55155555b1354c4d","A",0,{"duskweed petal",479453,286214,"item",1,18,71139,"Collect petals from Overgrown Duskweed at the local farms. The animal blood is a separate objective.",{[71139]=true,[71309]=true,[71346]=true}},{"duskweed petals",479453,286214,"item",1,18,71139,"Collect petals from Overgrown Duskweed at the local farms. The animal blood is a separate objective.",{[71139]=true,[71309]=true,[71346]=true}}},
    [99143]={"Bottles and Baubles","55155555b1354c4d","A",0,{"shiny junk",479442,286209,"item",1,6,71139,"Rummage through the Junk Piles in the nearby murloc camp for shiny bait material.",{[71139]=true,[71309]=true,[71346]=true}}},
    -- Exact native b71346 field directions and individually verified older
    -- matches. No new target, loot table, or coordinate is inferred from prose.
[399]={"Humble Beginnings","ffffffffffffffff","A",0,{"a simple compass",381061,2998,"item",1,1,71139,"Search Baros Alexston's burned farmhouse west of Sentinel Hill in Westfall for the compass.",{[71139]=true,[71346]=true},true,"field-area"}},
    [753]={"A Humble Task","ffffffffffffffff","H",0,{"water pitcher",381223,4755,"item",1,1,71139,"Take the Water Pitcher from the well southeast of Camp Narache.",{[71139]=true,[71346]=true},true,"field-area"}},
    [1033]={"Elune's Tear","ffffffffffffffff","A",0,{"elune's tear",381309,5493,"item",1,1,71139,"Look for Elune's Tear on the island in Iris Lake, east of Astranaar.",{[71139]=true,[71346]=true},true,"field-area"}},
    [1599]={"Beginnings","ffffffffffffffff","A",9,{"feather charm",380366,6753,"item",1,3,71139,"Recover Feather Charms from Frostmane Novices in the cave southwest of Anvilmar.",{[71139]=true,[71346]=true},true,"field-area"}},
    [4512]={"A Little Slime Goes a Long Way","ffffffffffffffff","A",0,{"filled cursed ooze jar",382736,11947,"item",1,6,71139,"Use the provided containers on defeated cursed oozes in Felwood to fill this jar.",{[71139]=true,[71346]=true},true,"field-area"},{"filled tainted ooze jar",382737,11949,"item",1,6,71139,"Use the provided containers on defeated tainted oozes in Felwood to fill this jar.",{[71139]=true,[71346]=true},true,"field-area"}},
    [4812]={"As Water Cascades","ffffffffffffffff","A",0,{"moonwell water tube",382041,14339,"item",1,1,71139,"Fill the Empty Water Tube at Auberdine's moonwell before taking it to the red crystal along Darkshore's eastern mountain wall.",{[71139]=true,[71346]=true},true,"field-area"}},
    [84319]={"Oh No Ye Don't!","ffffffffffffffff","",0,{"partially-digested plate armor",452329,227689,"item",1,1,71139,"Search an Abomination corpse in Plaguewood for Orthas's partially digested armor.",{[71139]=true,[71346]=true},true,"field-area"}},
    [93552]={"Harvesting Windstones","ffffffffffffffff","",0,{"windstone cluster",466739,258772,"item",1,15,71139,"Harvest Windstone Clusters from the Raw Windstones in Thendal Grove.",{[71139]=true,[71346]=true},true,"field-area"}},
    [95562]={"Cut Off the Heads","55155555b1354c4d","A",0,{"chogg's head",470923,265750,"item",1,1,71139,"Recover Chogg's head after defeating Chogg'Zac in the caves beneath Sunnyglade.",{[71139]=true,[71346]=true},true,"field-area"},{"zac's head",477662,265751,"item",1,1,71139,"Recover Zac's head from Chogg'Zac at the bottom of the Sunnyglade caves; take both heads.",{[71139]=true,[71346]=true},true,"field-area"}},
    [97244]={"Call of Fire","0000000200000000","H",7,{"faladiel's heart",475536,277267,"item",1,1,71139,"Defeat Skypriest Faladiel at the farm northeast of Valanaar, south of the Shrine of Akir.",{[71139]=true,[71346]=true},true,"field-area"}},
    [98231]={"Active Ingredient","ffffffffffffffff","",0,{"wyrmtail",477082,280092,"item",1,10,71139,"Look for the Wyrmtail herb around Gizzix's camp in Dustwallow Marsh.",{[71139]=true,[71346]=true},true,"field-area"}},
    -- Exact object-loot observations and native item counters along the Forsaken leveling route.
    [357]={"The Lich's Identity","ffffffffffffffff","H",0,{"the lich's spellbook",380173,2833,"item",1,1,71139,"Open Gunther's Books on the island in Brightwater Lake."}},
    [365]={"Fields of Grief","ffffffffffffffff","H",0,{"tirisfal pumpkin",380354,2846,"item",1,10,71139,"Gather pumpkins from the farm north of Deathknell, then take them to Brill."},{"tirisfal pumpkins",380354,2846,"item",1,10,71139,"Gather pumpkins from the farm north of Deathknell, then take them to Brill."}},
    [422]={"Arugal's Folly","ffffffffffffffff","H",0,{"remedy of arugal",380186,3155,"item",1,1,71139,"Search the Dusty Spellbooks at the wheat farm just north of the bridge in Silverpine."}},
    [450]={"A Recipe For Death","ffffffffffffffff","H",0,{"berard's journal",380241,3255,"item",1,1,71309,"Open Berard's Bookshelf in his study at the Pyrewood Village Inn."}},
    [509]={"Elixir of Agony","ffffffffffffffff","H",0,{"mudsnout blossoms",380571,3502,"item",1,6,71346,"Pick the blossoms in the field at Nethander Stead, east of the river and south of Tarren Mill."}},
    [5481]={"Gordo's Task","ffffffffffffffff","H",0,{"gloom weed",381582,12737,"item",1,3,71139,"Pick Gloom Weed around Gordo and the nearby road; deliver it in Brill's graveyard."}},
    [5482]={"Doom Weed","ffffffffffffffff","H",0,{"doom weed",381387,13702,"item",1,10,71139,"Gather Doom Weed at the mass graves north of Brill's graveyard, not along Gordo's road."}},
    [86784]={"Sticks and Bones","aa2aaaaa4e0ab3b2","H",0,{"dry branch",477031,279991,"item",1,6,71139,"Pick up the Dry Branches from the ground in Tirisfal; take the wood to Eleanor's camp west of the quest giver."},{"dry branches",477031,279991,"item",1,6,71139,"Pick up the Dry Branches from the ground in Tirisfal; take the wood to Eleanor's camp west of the quest giver."}},
    [91316]={"Making Repairs","0000000000000010","H",0,{"sturdy lumber",462542,246213,"item",1,12,71346,"Look for the Lumber Pile in a building's old root cellar at Shadowvale in the Whispering Forest."}},
    [96898]={"Remnants of War","aa2aaaaa4e0ab3b2","H",0,{"necrotic crystal fragment",474508,275851,"item",1,12,71139,"Look for scattered crystal fragments on the ground near the cultists, as a separate way to collect them."},{"necrotic crystal fragments",474508,275851,"item",1,12,71139,"Look for scattered crystal fragments on the ground near the cultists, as a separate way to collect them."}},
    [99142]={"Tomb Weed","aa2aaaaa4e0ab3b2","H",0,{"tomb weed",479437,286204,"item",1,5,71139,"Pick the Tomb Weed at Balnir Farmstead east of Brill; watch for nearby Scourge."}},
    -- Verified practical source steps from the native quest text on all three supported builds.
    [105]={"Alas, Andorhal","ffffffffffffffff","H",0,{"araj's phylactery shard",380083,17114,"item",1,1,71139,"Defeat Araj in central Andorhal, then recover the shard from his phylactery. Bring allies for Araj and his guards."}},
    [207]={"Kurzen's Mystery","ffffffffffffffff","A",0,{"the first troll legend",379938,2005,"item",1,1,71139,"Transcribe the first tablet in the Bal'lal Ruins."},{"the second troll legend",379939,2006,"item",1,1,71139,"Transcribe the second tablet at the Vile Reef."},{"the third troll legend",379940,2007,"item",1,1,71139,"Look for the third tablet in the Ruins of Zul'Kunda, not the Vile Reef."},{"the fourth troll legend",379941,2008,"item",1,1,71139,"Look for the fourth tablet separately in the Ruins of Zul'Kunda."}},
    [307]={"Filthy Paws","ffffffffffffffff","",0,{"miners' gear",379974,2640,"item",1,4,71139,"Open the Miners' League Crates throughout the Silver Stream Mine for the gear."}},
    [312]={"Tundra MacGrann's Stolen Stash","ffffffffffffffff","",0,{"macgrann's dried meats",380188,2667,"item",1,1,71139,"Look inside Old Icebeard's cave in Dun Morogh for the stolen meat locker."}},
    [540]={"Preserving Knowledge","ffffffffffffffff","A",0,{"worn leather book",381244,3659,"item",1,1,71139,"Find the Worn Leather Book containing The Arm of Gri'lek in the Ruins of Alterac. Southshore is the destination after collecting it."}},
    [629]={"The Vile Reef","ffffffffffffffff","",0,{"tablet shard",380189,4094,"item",1,1,71139,"Dive to the old troll ruins at the Vile Reef below the Savage Coast and take a shard from Gri'lek's tablet."}},
    [651]={"Stones of Binding","ffffffffffffffff","",0,{"burning key",380408,4483,"item",1,1,71139,"Recover the three keys at the West, East and Outer Stones of Binding in Arathi before trying the Inner Stone."},{"cresting key",380409,4484,"item",1,1,71139,"Recover the three keys at the West, East and Outer Stones of Binding in Arathi before trying the Inner Stone."},{"thundering key",380410,4485,"item",1,1,71139,"Recover the three keys at the West, East and Outer Stones of Binding in Arathi before trying the Inner Stone."}},
    [868]={"Egg Hunt","ffffffffffffffff","H",0,{"silithid egg",380744,5058,"item",1,12,71139,"Bring the Digging Claw and collect eggs from the insect mounds in the Field of Giants, south of the Crossroads. Be ready for an ambush."}},
    [917]={"Webwood Egg","ffffffffffffffff","",0,{"webwood egg",381429,5167,"item",1,1,71139,"Search the spider nest deep inside Shadowthread Cave for the Webwood Egg."}},
    [951]={"Mathystra Relics","ffffffffffffffff","",0,{"mathystra relic",380492,5273,"item",1,6,71139,"Look in the grass and between broken stones at Mathystra's ruins in northeastern Darkshore."}},
    [1034]={"The Ruins of Stardust","ffffffffffffffff","",0,{"handful of stardust",380889,5494,"item",1,5,71139,"Look for the frosted dust among the Ruins of Stardust, south of Astranaar in Ashenvale."}},
    [1154]={"Test of Lore","ffffffffffffffff","",0,{"legacy of the aspects",380939,5860,"item",1,1,71139,"Recover the book at the bottom of Dor'danil in southern Ashenvale, not at the quest giver near Talondeep Path."}},
    [3281]={"Stolen Silver","ffffffffffffffff","",0,{"stolen silver",382340,5061,"item",1,1,71139,"Search the Raptor Grounds south of Ratchet, where the raptors made their nests, for the stolen silver."}},
    [3517]={"Stealing Knowledge","ffffffffffffffff","H",0,{"tablet of beth'amara",382150,10538,"item",1,1,71139,"Search the Ruins of Eldarath in Azshara for four separate tablets named for Highborne wizards."},{"tablet of jin'yael",382151,10539,"item",1,1,71139,"Search the Ruins of Eldarath in Azshara for four separate tablets named for Highborne wizards."},{"tablet of markri",382152,10540,"item",1,1,71139,"Search the Ruins of Eldarath in Azshara for four separate tablets named for Highborne wizards."},{"tablet of sael'hai",382153,10541,"item",1,1,71139,"Search the Ruins of Eldarath in Azshara for four separate tablets named for Highborne wizards."}},
    [3902]={"Scavenging Deathknell","ffffffffffffffff","H",0,{"scavenged goods",383276,11127,"item",1,6,71139,"Search stacks of boxes around Deathknell for useful equipment."}},
    [4296]={"Tablet of the Seven","ffffffffffffffff","",0,{"tablet transcript",383237,11470,"item",1,1,71139,"Find the Tablet of the Seven in the Ruins of Thaurissan and copy its text."}},
    [5041]={"Supplies for the Crossroads","ffffffffffffffff","H",0,{"crossroads' supply crates",382828,12708,"item",1,1,71139,"Look for the missing caravan supply crates in the Razormane camps in the Barrens."}},
    [5065]={"The Lost Tablets of Mosh'aru","ffffffffffffffff","",0,{"third mosh'aru tablet",382707,12411,"item",1,1,71139,"Find the third tablet in the Mossflayer trolls' area in the Eastern Plaguelands."},{"fourth mosh'aru tablet",382708,12412,"item",1,1,71139,"Find the fourth tablet separately in the Mossflayer trolls' area in the Eastern Plaguelands."}},
    [5461]={"The Human, Ras Frostwhisper","ffffffffffffffff","",0,{"keepsake of remembrance",381650,13585,"item",1,1,71139,"Search the ruined city of Stromgarde in Arathi Highlands for a keepsake from Frostwhisper's life."}},
    [5527]={"A Reliquary of Purity","ffffffffffffffff","",0,{"reliquary of purity",382973,22201,"item",1,1,71139,"Search the ruins of Southwind Village in Silithus for the reliquary. Moonglade is where the quest leads back."}},
    [5781]={"Of Forgotten Memories","ffffffffffffffff","",0,{"taelan's hammer",383705,14613,"item",1,1,71139,"Look for Taelan's Hammer at Tirion's false grave in the Undercroft, at the south end of the Eastern Plaguelands."}},
    [5803]={"Araj's Scarab","ffffffffffffffff","A",0,{"araj's scarab",383701,14610,"item",1,1,71139,"Defeat Araj in central Andorhal, then recover his scarab from the fallen phylactery."}},
    [5804]={"Araj's Scarab","ffffffffffffffff","H",0,{"araj's scarab",383483,14610,"item",1,1,71139,"Defeat Araj in central Andorhal, then recover his scarab from the fallen phylactery."}},
    [5845]={"Of Lost Honor","ffffffffffffffff","",0,{"symbol of lost honor",383615,14625,"item",1,1,71139,"Search Northdale, in the northeastern Eastern Plaguelands, for the standard Taelan discarded."}},
    [5901]={"A Plague Upon Thee","ffffffffffffffff","H",0,{"plagueland termites",382895,15043,"item",1,100,71139,"Take the Empty Termite Jar to Plaguewood in the Eastern Plaguelands and fill it at the termite mounds."}},
    [5903]={"A Plague Upon Thee","ffffffffffffffff","A",0,{"plagueland termites",383057,15043,"item",1,100,71139,"Take the Empty Termite Jar to Plaguewood in the Eastern Plaguelands and fill it at the termite mounds."}},
    [8282]={"Noggle's Lost Satchel","ffffffffffffffff","",0,{"noggle's satchel",382709,20379,"item",1,1,71139,"Search the southern mountains of Silithus behind Bronzebeard's camp, where Noggle fled past Deathclasp and the stonelash flayers."}},
    [88756]={"Bring Back a Bang","55155555b1354c4d","A",0,{"stolen explosives",477543,280806,"item",1,3,71139,"Look for red-marked powder barrels by the Dark Iron tents on Direforge Hill in Wetlands."}},
    [88884]={"Highborne Tablets","55155555b1354c4d","",0,{"tablet of creation",459187,238244,"item",1,1,71139,"Look inside the naga-guarded pagodas along Southridge Beach for the three separate Highborne Tablets."},{"tablet of manipulation",459188,238245,"item",1,1,71139,"Look inside the naga-guarded pagodas along Southridge Beach for the three separate Highborne Tablets."},{"tablet of power",459189,238246,"item",1,1,71139,"Look inside the naga-guarded pagodas along Southridge Beach for the three separate Highborne Tablets."}},
    [92335]={"Ashes of the Legion Ascent","ffffffffffffffff","",0,{"azgalor's ashes",472547,253239,"item",1,1,71139,"Find Azgalor's physical remains in the middle of the Dae'gun ruins on Mount Hyjal and collect a pinch of ash."}},
    [92500]={"A Bit of the Sky","ffffffffffffffff","",0,{"the jewel of the horizon",472539,272974,"item",1,1,71139,"Look in and around the Wormwing nests by Aviana's ruined shrine for the sparkling blue jewel."}},
    [94858]={"All That's Left","55155555b1354c4d","",0,{"discarded doll",469253,266251,"item",1,1,71139,"Search the barn where Elbrim hid his family and retrieve their belongings from inside."},{"damaged locket",469540,266252,"item",1,1,71139,"Search the barn where Elbrim hid his family and retrieve their belongings from inside."}},
    [95314]={"That Shadowvale Green Elixir","ffffffffffffffff","H",0,{"bottle of whispering elixir",470252,268801,"item",1,8,71139,"Search the ruins of Shadowvale, deep in the Whispering Forest, for the elixir bottles."}},
    [96252]={"Tarnished Treasures","ffffffffffffffff","",0,{"tarnished highfeather bangle",472623,273164,"item",1,8,71139,"Recover the bangles from Wormwing harpy nests. Leave the eggs unharmed if you can."}},
    [96822]={"For Honor","aa2aaaaa4e0ab3b2","H",0,{"raider's bow",474471,275713,"item",1,1,71139,"Search the ruins around Tiragarde Keep for fallen Horde weapons. The bow, axe and shield are separate pickups."},{"raider's battleaxe",474472,275716,"item",1,1,71139,"Search the ruins around Tiragarde Keep for fallen Horde weapons. The bow, axe and shield are separate pickups."},{"raider's shield",474473,275717,"item",1,1,71139,"Search the ruins around Tiragarde Keep for fallen Horde weapons. The bow, axe and shield are separate pickups."}},
    [97328]={"Anything of Value","ffffffffffffffff","",0,{"stolen shipment",475815,277953,"item",1,8,71139,"Follow the trail northwest from the wrecked zeppelin to the Ruins of Zul'Kunda for the stolen crates."}},
    [97884]={"Armory of Sunnyglade","aa2aaaaa4e0ab3b2","H",0,{"tremayne family blacksmithing techniques",476439,278868,"item",1,1,71139,"Search the basement of the old Tremayne family armory in Sunnyglade for the blacksmithing tome."}},
    [99153]={"The One That Got Away","aa2aaaaa4e0ab3b2","H",0,{"glowing crystal fragment",479471,286269,"item",1,1,71139,"Look beneath Shadowvale for the escaped cultist's piece of the focusing crystal."}},
    [70]={"The Legend of Stalvan","ffffffffffffffff","A",0,{"an undelivered letter",379983,910,"item",1,1,71139,"Look in the upstairs chest at the Lion's Pride Inn in Goldshire for Stalvan's letter to Stormwind's Canal District."}},
    [77]={"A Sticky Situation","ffffffffffffffff","A",0,{"hinterlands honey ripple",380096,8684,"item",1,10,71139,"Search the crates around the abandoned Horde base at Skulk Rock in the Hinterlands. Watch for oozes."}},
    [134]={"Ogre Thieves","ffffffffffffffff","A",0,{"abercrombie's crate",380144,1349,"item",1,1,71139,"Look around the ogre mound in southern Duskwood for Abercrombie's abandoned crate."}},
    [483]={"The Relics of Wakening","ffffffffffffffff","A",0,{"raven claw talisman",380557,3405,"item",1,1,71139,"Search the sacred chests inside Ban'ethil Barrow Den, west of Dolanaar. The four relics are separate pickups."},{"black feather quill",380558,3406,"item",1,1,71139,"Search the sacred chests inside Ban'ethil Barrow Den, west of Dolanaar. The four relics are separate pickups."},{"sapphire of sky",380559,3407,"item",1,1,71139,"Search the sacred chests inside Ban'ethil Barrow Den, west of Dolanaar. The four relics are separate pickups."},{"rune of nesting",380560,3408,"item",1,1,71139,"Search the sacred chests inside Ban'ethil Barrow Den, west of Dolanaar. The four relics are separate pickups."}},
    [517]={"Elixir of Agony","ffffffffffffffff","H",0,{"keg of shindigger stout",380438,3517,"item",1,1,71139,"Recover the keg of Shindigger Stout from the dwarven barracks at Dun Garok."}},
    [580]={"Whiskey Slim's Lost Grog","ffffffffffffffff","",0,{"pupellyverbos port",380447,3900,"item",1,12,71139,"Search the water off the Overlook Cliffs in the Hinterlands. The port bottles washed overboard there."}},
    [825]={"From The Wreckage....","ffffffffffffffff","H",0,{"gnomish tools",380544,4863,"item",1,3,71139,"Swim through the wreckage of Proudmoore's fleet east of Tiragarde Keep in Durotar for the Gnomish Tools."}},
    [982]={"Deep Ocean, Vast Sea","ffffffffffffffff","A",0,{"silver dawning's lockbox",381026,12191,"item",1,1,71139,"Find the Silver Dawning's lockbox aboard the sunken Silver Dawning, off Darkshore north of Auberdine."},{"mist veil's lockbox",381027,12192,"item",1,1,71139,"Find the Mist Veil's lockbox aboard the sunken Mist Veil, off Darkshore north of Auberdine."}},
    [1026]={"Raene's Cleansing","ffffffffffffffff","A",0,{"iron shaft",381094,5464,"item",1,1,71139,"Get the wooden key from a corrupted treant near Felwood. Look for the chest in a glade west of the road near the border."}},
    [1038]={"Velinde's Effects","ffffffffffffffff","A",0,{"velinde's journal",381003,5520,"item",1,1,71139,"Open Velinde's chest with the key in the Sentinels' bunkhouse for her journal. Keep the key for the return."}},
    [1079]={"Covert Ops - Alpha","ffffffffffffffff","A",0,{"venture co. engineering plans",381211,5718,"item",1,1,71139,"Search inside the Venture Co. lumber mill in Windshear Crag, south of Cragpool Lake, for the engineering plans."}},
    [1089]={"The Den","ffffffffffffffff","H",0,{"sleepers' key",380726,5689,"item",1,1,71139,"Get the Gatekeeper's Key from the small lantern at the Talon Den entrance. Open the caches to assemble the keys for the hoard."},{"claw key",380727,5690,"item",1,1,71139,"Get the Gatekeeper's Key from the small lantern at the Talon Den entrance. Open the caches to assemble the keys for the hoard."},{"barrow key",380728,5691,"item",1,1,71139,"Get the Gatekeeper's Key from the small lantern at the Talon Den entrance. Open the caches to assemble the keys for the hoard."}},
    [1421]={"The Lost Caravan","ffffffffffffffff","",0,{"wizards' reagents",381722,6170,"item",1,1,71139,"Look for the wagon and its Caravan Chest in Fallow Sanctuary, in the Swamp of Sorrows. The reagents are inside."}},
    [1503]={"Forged Steel","ffffffffffffffff","H",1,{"forged steel bars",381346,6534,"item",1,1,71139,"Look for the stolen iron box in the Razormane camps northwest of Thun'grim in the Barrens."}},
    [1920]={"Investigate the Blue Recluse","ffffffffffffffff","A",8,{"filled containment coffer",381960,7292,"item",1,3,71139,"In the Blue Recluse in Stormwind's Mage Quarter, use the Cantation to reveal the creatures. Subdue then capture them in the coffers."},{"chest of containment coffers",381961,7247,"item",1,1,71139,"Pick up the Cantation of Manifestation and the Chest of Containment Coffers from behind Jennea Cannon."},{"cantation of manifestation",381962,7308,"item",1,1,71139,"Pick up the Cantation of Manifestation and the Chest of Containment Coffers from behind Jennea Cannon."}},
    [2282]={"Alther's Mill","ffffffffffffffff","A",4,{"token of thievery",381847,7871,"item",1,1,71346,"Pick Lucius's Lockbox at Alther's Mill in Redridge for the Token of Thievery."}},
    [2359]={"Klaven's Tower","ffffffffffffffff","A",4,{"klaven mortwake's journal",381889,7908,"item",1,1,71139,"Use the Defias Tower Key to get inside, then look for the journal in the Duskwood Chest."},{"defias tower key",381890,7923,"item",1,1,71139,"Steal the key from the spiked zombie outside. Read Kearnen's Journal before entering the tower."}},
    [2478]={"Mission: Possible But Not Probable","ffffffffffffffff","H",4,{"silixiz's tower key",381943,8072,"item",1,1,71139,"Steal the tower key from Foreman Silixiz before you clear the tower; keep the key."},{"cache of zanzil's altered mixture",381944,8073,"item",1,1,71139,"After defeating Gallywix, pick his lockbox to retrieve the altered mixture."}},
    [2641]={"Sprinkle's Secret Ingredient","ffffffffffffffff","",0,{"violet tragan",381954,8526,"item",1,1,71139,"Dive beneath the surface of the small lake in the Hinterlands to find the Violet Tragan."}},
    [2845]={"Wandering Shay","ffffffffffffffff","",0,{"shay's bell",381979,9189,"item",1,1,71139,"Take Shay's Bell from her chest before escorting her. Ring it if she wanders away from the path."}},
    [3741]={"Hilary's Necklace","ffffffffffffffff","A",0,{"hilary's necklace",380364,10958,"item",1,1,71139,"Search underwater by the fishing spot in the lake at Lakeshire for Hilary's necklace."}},
    [3845]={"It's a Secret to Everybody","ffffffffffffffff","",0,{"large compass",380579,11104,"item",1,1,71139,"Open the pack pulled from the water for the three loose items. Look for their owner at Marshal's Refuge."},{"curled map parchment",380580,11105,"item",1,1,71139,"Open the pack pulled from the water for the three loose items. Look for their owner at Marshal's Refuge."},{"lion-headed key",380581,11106,"item",1,1,71139,"Open the pack pulled from the water for the three loose items. Look for their owner at Marshal's Refuge."}},
    [3881]={"Expedition Salvation","ffffffffffffffff","",0,{"research equipment",382970,11112,"item",1,1,71139,"Check both abandoned expedition camps, in the southwest and northeast of Un'Goro Crater, for the missing supplies."},{"crate of foodstuffs",382969,11113,"item",1,1,71139,"Check both abandoned expedition camps, in the southwest and northeast of Un'Goro Crater, for the missing supplies."}},
    [4787]={"The Ancient Egg","ffffffffffffffff","",0,{"ancient egg",383439,12402,"item",1,1,71139,"Go to the cave behind the amphitheater at the top of Jintha'Alor in the Hinterlands. The Ancient Egg is inside."}},
    [5064]={"Grimtotem Spying","ffffffffffffffff","H",0,{"secret note #1",382410,12765,"item",1,1,71139,"Search the three separate chests guarded by the Grimtotem in Darkcloud Pinnacle."},{"secret note #2",382411,12766,"item",1,1,71139,"Search the three separate chests guarded by the Grimtotem in Darkcloud Pinnacle."},{"secret note #3",382412,12768,"item",1,1,71139,"Search the three separate chests guarded by the Grimtotem in Darkcloud Pinnacle."}},
    [5231]={"Target: Dalson's Tears","ffffffffffffffff","H",0,{"dalson's tears cauldron key",382686,13195,"item",1,1,71139,"Defeat the Cauldron Lord in the field at Dalson's Tears, north of Andorhal. Its key opens the cauldron; carry the matching empty bottle."}},
    [5235]={"Target: Gahrron's Withering","ffffffffffffffff","H",0,{"gahrron's withering cauldron key",382490,13196,"item",1,1,71139,"Defeat the Cauldron Lord at Gahrron's Withering, east of the Bulwark by the Eastern Plaguelands border. Carry that farm's empty sample bottle."}},
    [6024]={"Hameya's Plea","ffffffffffffffff","",0,{"hameya's key",381674,15767,"item",1,1,71139,"Recover Hameya's Key, then use it at the Mound of Dirt by the wagon behind the Undercroft."}},
    [6462]={"Troll Charm","ffffffffffffffff","H",0,{"troll charm",383609,16602,"item",1,8,71139,"Look in chests inside Thistlefur Hold, the cave at the end of Thistlefur Village north of Astranaar."}},
    [6571]={"Warsong Supplies","ffffffffffffffff","H",0,{"warsong saw blades",382573,16742,"item",1,1,71139,"Ask Pixel at Splintertree Post for the Warsong Saw Blades."},{"logging rope",382576,16743,"item",1,1,71139,"Recover the Logging Rope from the Thistlefur and Foulweald furbolgs."},{"warsong oil",382575,16744,"item",1,1,71139,"Look for the Warsong Oil at the satyr rituals in Night Run, Satyrnaar or Xavian."},{"warsong axe shipment",382574,16745,"item",1,1,71139,"Pick up the axe shipment from Wharfmaster Lozgil in Booty Bay."}},
    [7722]={"What the Flux?","ffffffffffffffff","",0,{"secret plans: fiery flux",383951,18922,"item",1,1,71139,"Search deep in the Slag Pit of the Cauldron, near Overseer Maltorius, for the stolen plans."}},
    [91777]={"Rare Books","ffffffffffffffff","A",0,{"geomancy for curious young wizards",463429,248003,"item",1,1,71139,"Search the Jasperlode Mine for the two missing books. Paxton's quest warns to bring help for the kobolds."},{"arcane explainer: magical stuff in simple words",463430,248004,"item",1,1,71139,"Search the Jasperlode Mine for the two missing books. Paxton's quest warns to bring help for the kobolds."}},
    [92551]={"Stolen Supplies","ffffffffffffffff","",0,{"stolen shen'dar supplies",465048,252760,"item",1,10,71139,"Look for the stolen supply caches in Falaath Village in the Shen'dar Highlands."}},
    [94896]={"Aid For The Refugees","ffffffffffffffff","",0,{"abandoned belongings",469316,266433,"item",1,8,71139,"Search the abandoned ruins of Ban'aethal deep in Shadowgale Forest for the refugees' belongings."}},
    [95569]={"Hope for Hatchlings","ffffffffffffffff","",0,{"hyjal owl egg",470950,269920,"item",1,12,71139,"Check the abandoned nests at the base of trees north and east of Ketharas for Hyjal Owl Eggs."}},
    [95943]={"Foreman's Plight","55155555b1354c4d","A",0,{"foreman's crate",471697,271620,"item",1,1,71139,"Look for the Foreman's Crate at the grove northwest of Bertrand in Farholde Keep."}},
    [96971]={"To Outfox a Demon","ffffffffffffffff","",0,{"abandoned supplies",474622,275958,"item",1,8,71139,"Use the supplied tuft of fur to distract the demons guarding the abandoned supplies."}},
    [97237]={"Shelf Picked","ffffffffffffffff","",0,{"trollbane conquests",475497,277194,"item",1,1,71139,"Collect the four requested books from the library shelves, then take them to Roy Lewells in Stormwind's Park."},{"the forsaken ally",475498,277195,"item",1,1,71139,"Collect the four requested books from the library shelves, then take them to Roy Lewells in Stormwind's Park."},{"field accounts of horde razings",475499,277196,"item",1,1,71139,"Collect the four requested books from the library shelves, then take them to Roy Lewells in Stormwind's Park."},{"cycles of morality",475496,277197,"item",1,1,71139,"Collect the four requested books from the library shelves, then take them to Roy Lewells in Stormwind's Park."}},
    [97279]={"Wayward Weapons","ffffffffffffffff","H",0,{"abandoned training weapon",475713,277653,"item",1,6,71139,"Pick up the discarded training weapons from the ground around the boar area. They are not a boar kill objective."}},
    [98069]={"Stolen Freewind Supplies","aa2aaaaa4e0ab3b2","H",0,{"stolen freewind supplies",476828,279383,"item",1,8,71139,"Look for the stolen supplies around the harpies west of Freewind Post, at the foot of the cliff and in the cave above."}},
    [98208]={"Bloom of the Heavens","ffffffffffffffff","",0,{"nord'el",477003,279915,"item",1,1,71139,"Search the Flying Osprey wreckage south of Menethil Harbor. The Nord'el was part of its cargo."}},
    [98321]={"Flintfire's Shipment","ffffffffffffffff","A",0,{"flintfire's shipment",477369,280413,"item",1,8,71139,"Recover the abandoned shipments in the Grizzled Den, west of the quest giver. The miners dropped them when they fled."}},
    [1141]={"The Family and the Fishing Pole","ffffffffffffffff","A",0,{"darkshore grouper",380903,12238,"item",1,6,71139,"Fish for Darkshore Grouper off the coast of Darkshore; bring your catch to Gubber Blump in Auberdine."}},
    [6607]={"Nat Pagle, Angler Extreme","ffffffffffffffff","",0,{"feralas ahi",382544,16967,"item",1,1,71139,"Fish for Feralas Ahi in the Verdantis River in Feralas."},{"sar'theris striker",382546,16968,"item",1,1,71139,"Fish for Sar'theris Striker along Sar'theris Strand in Desolace."},{"savage coast blue sailfin",382547,16969,"item",1,1,71139,"Fish for Savage Coast Blue Sailfin along the Savage Coast of Stranglethorn Vale."},{"misty reed mahi mahi",382545,16970,"item",1,1,71139,"Fish for Misty Reed Mahi Mahi at Misty Reed Strand in the Swamp of Sorrows."}},
    [96781]={"What's the Big Idea?","ffffffffffffffff","",4,{"barton's scouting report",474187,275482,"item",1,1,71139,"Find Barton among the Syndicate at Strahnbrad and pickpocket his report. Do not kill him."}},
    -- Exact current-build collection directions. Native quest prose paired with
    -- positive world-object opens for this exact item in the observed region.
    -- Efficient Games (CC BY 4.0), d74e924305bd6b602a99ee6973e0d3b0c6b6ea89.
    [75]={"The Legend of Stalvan","ffffffffffffffff","A",0,{"a faded journal page",380108,921,"item",1,1,71346,"Open Marshal Haggard's upstairs chest for the faded page. This is the pickup step, before taking the page to Darkshire.",nil,true,"observed-object"},{"faded journal page",380108,921,"item",1,1,71346,"Open Marshal Haggard's upstairs chest for the faded page. This is the pickup step, before taking the page to Darkshire.",nil,true,"observed-object"}},
    [815]={"Break a Few Eggs","ffffffffffffffff","H",0,{"taillasher egg",381247,4890,"item",1,3,71346,"Collect Taillasher Eggs around the Echo Isles southeast of Sen'jin Village. The Bloodtalon taillashers guard the eggs.",nil,true,"observed-object"},{"taillasher eggs",381247,4890,"item",1,3,71346,"Collect Taillasher Eggs around the Echo Isles southeast of Sen'jin Village. The Bloodtalon taillashers guard the eggs.",nil,true,"observed-object"}},
    [834]={"Winds in the Desert","ffffffffffffffff","",0,{"sack of supplies",380769,4918,"item",1,5,71346,"Recover Stolen Supply Sacks from the Dustwind harpies' ravine in Razorwind Canyon.",nil,true,"observed-object"}},
    [1244]={"The Missing Diplomat","ffffffffffffffff","A",0,{"defias docket",381188,5947,"item",1,1,71346,"Open the Defias Strongbox at Addle's Stead, south of the road into Duskwood from Westfall.",nil,true,"observed-object"}},
    [1951]={"Rituals of Power","ffffffffffffffff","",8,{"rituals of power",381811,7274,"item",1,1,71346,"Find Tabetha's copy of Rituals of Power in Scarlet Monastery Library. Dustwallow Marsh is the hand-in, not the pickup.",nil,true,"observed-object"}},
    [2609]={"The Touch of Zanzil","ffffffffffffffff","A",4,{"spool of light chartreuse silk thread",380268,8431,"item",1,1,71346,"Pick up the spool Ol' Emma left at The Finest Thread along the Stormwind canals.",nil,true,"observed-object"}},
    [4402]={"Galgar's Cactus Apple Surprise","ffffffffffffffff","H",0,{"cactus apple",383296,11583,"item",1,10,71346,"Pick the Cactus Apples beside cactus plants around the Valley of Trials.",nil,true,"observed-object"},{"cactus apples",383296,11583,"item",1,10,71346,"Pick the Cactus Apples beside cactus plants around the Valley of Trials.",nil,true,"observed-object"}},
    [5213]={"The Active Agent","ffffffffffffffff","",0,{"scourge data",382804,13176,"item",1,1,71346,"Search the ziggurats beyond the first gates in Stratholme for the Scourge Data.",nil,true,"observed-object"}},
    [6394]={"Thazz'ril's Pick","ffffffffffffffff","H",0,{"thazz'ril's pick",383764,16332,"item",1,1,71346,"Look for the glowing pick in the waterfall chamber inside Burning Blade Coven, the cave to the north.",nil,true,"observed-object"}},
    [92682]={"Make Yourself Useful","ffffffffffffffff","",0,{"ripe stormapple",465405,253591,"item",1,10,71346,"Pick Ripe Stormapples in Windfield Orchard. Hungry Bandits count separately.",nil,true,"observed-object"},{"ripe stormapples",465405,253591,"item",1,10,71346,"Pick Ripe Stormapples in Windfield Orchard. Hungry Bandits count separately.",nil,true,"observed-object"}},
    [93951]={"A Little Beauty","ffffffffffffffff","",0,{"hippogryph down",467984,263493,"item",1,8,71346,"Pick up fallen Hippogryph Down near the nesting grounds southwest of the village.",nil,true,"observed-object"}},
    [94485]={"Tears of the Lady","ffffffffffffffff","",0,{"lady's tear moss",468786,265105,"item",1,8,71346,"Gather Lady's Tear Moss from the base of trees in Shadowgale.",nil,true,"observed-object"}},
    [95319]={"Crystalline Collection","ffffffffffffffff","",0,{"fel-slime crystal",472384,274412,"item",1,8,71346,"Collect Crystallized Fel-Slime by the fel blood pools. The pristine kind counts separately.",nil,true,"observed-object"},{"fel-slime crystals",472384,274412,"item",1,8,71346,"Collect Crystallized Fel-Slime by the fel blood pools. The pristine kind counts separately.",nil,true,"observed-object"},{"pristine fel-slime crystal",473186,268990,"item",1,1,71346,"Find the separate Pristine Crystallized Fel-Slime by the fel blood pools.",nil,true,"observed-object"}},
    [95568]={"Seeds for a New Season","ffffffffffffffff","",0,{"untainted seed",470949,260176,"item",1,10,71346,"Look for small red or yellow Untainted Flowers in the wilds east of Ketharas and collect the seeds.",nil,true,"observed-object"},{"untainted seeds",470949,260176,"item",1,10,71346,"Look for small red or yellow Untainted Flowers in the wilds east of Ketharas and collect the seeds.",nil,true,"observed-object"}},
    [97242]={"Yelmak's Medley","aa2aaaaa4e0ab3b2","H",0,{"speargrass cuttings",475546,277279,"item",1,4,71346,"Take Speargrass cuttings near the water in Orgrimmar's Valley of Honor. Cattails count separately.",nil,true,"observed-object"},{"handful of cattails",475531,277278,"item",1,2,71346,"Collect Cattails near the water in Orgrimmar's Valley of Honor. Speargrass counts separately.",nil,true,"observed-object"}},
    -- Current native b71346 item/class role + creature questItems (Efficient
    -- Games, CC BY 4.0). Listed sources only: no measured drops transferred.
    [84147]={"An Earnest Proposition","ffffffffffffffff","A",11,{"winterspring blood sample",451790,21928,"item",1,15,71346,"Winterspring Blood Samples: Forever lists Shardtooth Bear and Shardtooth Mauler as sources.",{[71346]=true},true,"native-bracer-sample",0,16714,1537}},
    [84148]={"An Earnest Proposition","ffffffffffffffff","A",3,{"winterspring blood sample",451796,21928,"item",1,15,71346,"Winterspring Blood Samples: Forever lists Shardtooth Bear and Shardtooth Mauler as sources.",{[71346]=true},true,"native-bracer-sample",0,16681,1537}},
    [84149]={"An Earnest Proposition","ffffffffffffffff","A",8,{"winterspring blood sample",451802,21928,"item",1,15,71346,"Winterspring Blood Samples: Forever lists Shardtooth Bear and Shardtooth Mauler as sources.",{[71346]=true},true,"native-bracer-sample",0,16683,1537}},
    [84150]={"An Earnest Proposition","ffffffffffffffff","A",2,{"winterspring blood sample",451808,21928,"item",1,15,71346,"Winterspring Blood Samples: Forever lists Shardtooth Bear and Shardtooth Mauler as sources.",{[71346]=true},true,"native-bracer-sample",0,16722,1537}},
    [84151]={"An Earnest Proposition","ffffffffffffffff","A",5,{"winterspring blood sample",451814,21928,"item",1,15,71346,"Winterspring Blood Samples: Forever lists Shardtooth Bear and Shardtooth Mauler as sources.",{[71346]=true},true,"native-bracer-sample",0,16697,1537}},
    [84152]={"An Earnest Proposition","ffffffffffffffff","A",4,{"winterspring blood sample",451820,21928,"item",1,15,71346,"Winterspring Blood Samples: Forever lists Shardtooth Bear and Shardtooth Mauler as sources.",{[71346]=true},true,"native-bracer-sample",0,16710,1537}},
    [84154]={"An Earnest Proposition","ffffffffffffffff","A",1,{"winterspring blood sample",451832,21928,"item",1,15,71346,"Winterspring Blood Samples: Forever lists Shardtooth Bear and Shardtooth Mauler as sources.",{[71346]=true},true,"native-bracer-sample",0,16735,1537}},
    [84155]={"An Earnest Proposition","aa2aaaaa4e0ab3b2","H",11,{"silithus venom sample",451838,22381,"item",1,15,71346,"Silithus Venom Samples: Forever lists Stonelash Pincer and Stonelash Flayer as sources.",{[71346]=true},true,"native-bracer-sample",0,16714,1637}},
    [84156]={"An Earnest Proposition","aa2aaaaa4e0ab3b2","H",3,{"silithus venom sample",451844,22381,"item",1,15,71346,"Silithus Venom Samples: Forever lists Stonelash Pincer and Stonelash Flayer as sources.",{[71346]=true},true,"native-bracer-sample",0,16681,1637}},
    [84157]={"An Earnest Proposition","aa2aaaaa4e0ab3b2","H",8,{"silithus venom sample",451850,22381,"item",1,15,71346,"Silithus Venom Samples: Forever lists Stonelash Pincer and Stonelash Flayer as sources.",{[71346]=true},true,"native-bracer-sample",0,16683,1637}},
    [84158]={"An Earnest Proposition","aa2aaaaa4e0ab3b2","H",5,{"silithus venom sample",451856,22381,"item",1,15,71346,"Silithus Venom Samples: Forever lists Stonelash Pincer and Stonelash Flayer as sources.",{[71346]=true},true,"native-bracer-sample",0,16697,1637}},
    [84159]={"An Earnest Proposition","aa2aaaaa4e0ab3b2","H",4,{"silithus venom sample",451862,22381,"item",1,15,71346,"Silithus Venom Samples: Forever lists Stonelash Pincer and Stonelash Flayer as sources.",{[71346]=true},true,"native-bracer-sample",0,16710,1637}},
    [84160]={"An Earnest Proposition","aa2aaaaa4e0ab3b2","H",7,{"silithus venom sample",451868,22381,"item",1,15,71346,"Silithus Venom Samples: Forever lists Stonelash Pincer and Stonelash Flayer as sources.",{[71346]=true},true,"native-bracer-sample",0,16671,1637}},
    [84161]={"An Earnest Proposition","aa2aaaaa4e0ab3b2","H",9,{"silithus venom sample",451874,22381,"item",1,15,71346,"Silithus Venom Samples: Forever lists Stonelash Pincer and Stonelash Flayer as sources.",{[71346]=true},true,"native-bracer-sample",0,16703,1637}},
    [84162]={"An Earnest Proposition","aa2aaaaa4e0ab3b2","H",1,{"silithus venom sample",451880,22381,"item",1,15,71346,"Silithus Venom Samples: Forever lists Stonelash Pincer and Stonelash Flayer as sources.",{[71346]=true},true,"native-bracer-sample",0,16735,1637}},
    [97411]={"An Earnest Proposition","aa2aaaaa4e0ab3b2","H",2,{"silithus venom sample",475882,22381,"item",1,15,71346,"Silithus Venom Samples: Forever lists Stonelash Pincer and Stonelash Flayer as sources.",{[71346]=true},true,"native-bracer-sample",2,16722,1637}},
    [97447]={"An Earnest Proposition","55155555b1354c4d","A",7,{"winterspring blood sample",475911,21928,"item",1,15,71346,"Winterspring Blood Samples: Forever lists Shardtooth Bear and Shardtooth Mauler as sources.",{[71346]=true},true,"native-bracer-sample",2,16671,1537}},
}
function AT.GetRankQuestItemFieldHint(qid,item,o)
    local p=pos(qid) and questItemFieldHints[qid]
    if not p or not (public(item,"nil") or pos(item)) or not public(o,"table")
        or not public(o.finished,"boolean") or o.finished or not public(o.text,"string")
        or #o.text>190 or not english() then return end
    local caption=cleanObjective(o.text)
    if not caption then return end
    caption=caption:gsub("[%.!]+$","")
    local rule
    for i=5,#p do
        local row=p[i]
        if (item==nil or item==row[3]) and nativeFieldMatch(o,row,caption) then
            if rule then return end
            rule=row
        end
    end
    if not rule then return end
    local build,version=cohortClientBuild()
    if version~="1.60.1" or (build~=71139 and build~=71309 and build~=71346) or build<rule[7]
        or rule[9] and rule[9][build]~=true then return end
    local Q=C_QuestLog
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    local title=value(Q and Q.GetTitleForQuestID,qid)
    if not def or def[9]~=p[1] or title~=nil and title~=p[1]
        or value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.IsFailed,qid)==true
        or value(Q and Q.IsQuestDisabledForSession,qid)==true or value(Q and Q.IsQuestFlaggedCompleted,qid)==true then return end
    local ready=value(Q and Q.ReadyForTurnIn,qid)
    if ready==true or ready==1 then return end
    if rule[10] then
        -- A native named pickup or corpse source may be added to a held counter
        -- only; unknown quest/item state must not transform another objective.
        local complete=value(Q and Q.IsComplete,qid)
        if title~=p[1] or ready~=false or complete==true or complete==1 then return end
        if rule[11]=="observed-object" or rule[11]=="authored-corpse" then
            if not nativeActionIdentity(o,{"questID","questId"},qid) then return end
        end
        if rule[11]=="native-bracer-sample" then
            -- Reuse the same live proof at paint and at explicit macro click.
            -- This is the sample counter, not the same card's gear or fee.
            local slot=o.storageIndex
            if not public(slot,"nil") and (not public(slot,"number") or slot~=rule[12]) then return end
            if not nativeActionIdentity(o,{"questID","questId"},qid) or def[3]~=rule[14] or def[5]~=p[2] then return end
            local index=value(Q.GetLogIndexForQuestID,qid)
            local info=pos(index) and value(Q.GetInfo,index)
            if not public(info,"table") or not pos(info.questID) or info.questID~=qid
                or not public(info.title,"string") or info.title~=p[1] then return end
            for _,field in ipairs({"isHidden","isHeader","isComplete"}) do
                local bit=info[field]
                if not public(bit,"nil") and (not public(bit,"boolean") or bit) then return end
            end
            if not public(def[10],"table") or #def[10]~=2 then return end
            local sample,bracers=def[10][1],def[10][2]
            if sample[1]~=2 or sample[2]~=rule[3] or sample[3]~=15
                or bracers[1]~=2 or bracers[2]~=rule[13] or bracers[3]~=1 then return end
        end
        if rule[11]=="authored-corpse" and rule[12]~=nil then
            local grouped=value(IsInGroup)
            if not public(grouped,"boolean") or (grouped and 1 or 0)~=rule[12] then return end
        end
        if rule[11]=="collection" or rule[11]=="observed-object" or rule[11]=="authored-corpse"
            or rule[11]=="native-bracer-sample" then
            for _,check in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted","IsComplete"}) do
                local reader=Q[check]
                if type(reader)=="function" then
                    local ok,state=pcall(reader,qid)
                    if not ok or not (public(state,"nil") or public(state,"boolean") and state==false
                        or public(state,"number") and state==0) then return end
                end
            end
        end
        for _,key in ipairs({"typeId","typeID"}) do
            local v=o[key]
            if not public(v,"nil") and (not public(v,"number") or v~=1) then return end
        end
    end
    local faction=value(UnitFactionGroup,"player")
    local side=faction=="Alliance" and "A" or faction=="Horde" and "H"
    if not side or p[3]~="" and p[3]~=side then return end
    if p[4]>0 then
        if type(UnitClass)~="function" then return end
        local ok,_,_,class=pcall(UnitClass,"player")
        if not ok or not pos(class) or class~=p[4] then return end
    end
    if p[2]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
            or value(AT.QuestCatalogRaceAllows,p[2],race,side=="H" and 2 or 1)~=true then return end
    end
    if rule[11]=="field-area" then
        for _,check in ipairs({"IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted","IsComplete"}) do
            local reader=Q[check]
            if type(reader)=="function" then
                local ok,state=pcall(reader,qid)
                if not ok or not (public(state,"nil") or public(state,"boolean") and state==false
                    or public(state,"number") and state==0) then return end
            end
        end
    end
    if qid==3845 and build==71346 and title==p[1] and ready==false then
        local slot=o.storageIndex
        if not public(slot,"nil") and (not public(slot,"number") or slot~=rule[3]-11104) then return rule[8] end
        for _,key in ipairs({"typeId","typeID"}) do
            local typ=o[key]
            if not public(typ,"nil") and (not public(typ,"number") or typ~=1) then return rule[8] end
        end
        local read=C_Item and C_Item.GetItemCount or GetItemCount
        local carried=value(read,11107,false,false,false,false)
        if pos(carried) then
            return "Open the Small Pack you are carrying for the remaining items. Their owner is at Marshal's Refuge."
        elseif public(carried,"number") and carried==0 then
            return "The remaining items come from the Small Pack from the pond. The pack is not in your bags. Their owner is at Marshal's Refuge."
        end
    end
    return rule[8]
end

-- Exact quest-authored item sources. No sampled rate, position, or auto action.
-- Efficient Games Forever quest data (CC BY 4.0); the paired native proof
-- below reuses the same exact live identity as the existing item directions.
local authoredRankQuestItemActors={
    [133]={[884]={{570,"Brain Eater"}}},
    [766]={[4807]={{2970,"Swoop"}}},
    [1138]={[12237]={{2233,"Encrusted Tide Crawler"}}},
    [1476]={[6313]={{5683,"Corma Villard"}}},
    [86757]={[279505]={{11682,"Horde Grunt"}},[279507]={{11680,"Horde Scout"}}},
    [97490]={[278091]={{269213,"Hailspite"}}},
    [3661]={[10819]={{2927,"Vicious Owlbeast"},{2928,"Primitive Owlbeast"},{2929,"Savage Owlbeast"}}},
    [78091]={[209778]={{4463,"Blackrock Summoner"}}},
    [86777]={[235334]={{6652,"Master Feardred"}}},
    [87346]={[236631]={{9462,"Chieftain Bloodmaw"}}},
    [88809]={[280608]={{6194,"Spitelash Serpent Guard"},{6195,"Spitelash Siren"},{6196,"Spitelash Myrmidon"}},[280610]={{239939,"Lord Sarthiss"}}},
    [91698]={[272936]={{259874,"Deadwood Warden"}}},
    [95107]={[268507]={{259875,"Chieftain Deeproar"}}},
    [96126]={[272190]={{263749,"Gronok the Butcher"}}},
    [98042]={[279279]={{2338,"Twilight Disciple"},{2339,"Twilight Thug"}}},
    -- Two missing exact native choices for each verified modern bracer step.
    [84147]={[21928]={{7443,"Shardtooth Mauler"},{7444,"Shardtooth Bear"}}},
    [84148]={[21928]={{7443,"Shardtooth Mauler"},{7444,"Shardtooth Bear"}}},
    [84149]={[21928]={{7443,"Shardtooth Mauler"},{7444,"Shardtooth Bear"}}},
    [84150]={[21928]={{7443,"Shardtooth Mauler"},{7444,"Shardtooth Bear"}}},
    [84151]={[21928]={{7443,"Shardtooth Mauler"},{7444,"Shardtooth Bear"}}},
    [84152]={[21928]={{7443,"Shardtooth Mauler"},{7444,"Shardtooth Bear"}}},
    [84154]={[21928]={{7443,"Shardtooth Mauler"},{7444,"Shardtooth Bear"}}},
    [84155]={[22381]={{11736,"Stonelash Pincer"},{11737,"Stonelash Flayer"}}},
    [84156]={[22381]={{11736,"Stonelash Pincer"},{11737,"Stonelash Flayer"}}},
    [84157]={[22381]={{11736,"Stonelash Pincer"},{11737,"Stonelash Flayer"}}},
    [84158]={[22381]={{11736,"Stonelash Pincer"},{11737,"Stonelash Flayer"}}},
    [84159]={[22381]={{11736,"Stonelash Pincer"},{11737,"Stonelash Flayer"}}},
    [84160]={[22381]={{11736,"Stonelash Pincer"},{11737,"Stonelash Flayer"}}},
    [84161]={[22381]={{11736,"Stonelash Pincer"},{11737,"Stonelash Flayer"}}},
    [84162]={[22381]={{11736,"Stonelash Pincer"},{11737,"Stonelash Flayer"}}},
    [97411]={[22381]={{11736,"Stonelash Pincer"},{11737,"Stonelash Flayer"}}},
    [97447]={[21928]={{7443,"Shardtooth Mauler"},{7444,"Shardtooth Bear"}}},
}
function AT.GetRankQuestAuthoredItemSources(qid,item,o,list)
    local names,ids=AT.GetRankQuestDungeonLootActors(qid,item,o,list)
    if names then return names,ids,true end
    names,ids=AT.GetRankQuestOutdoorLootActors(qid,item,o,list)
    if names then return names,ids end
    local group=pos(qid) and authoredRankQuestItemActors[qid]
    local actors=group and pos(item) and group[item]
    if not actors or not AT.GetRankQuestItemFieldHint(qid,item,o) then return end
    local names,ids={},{}
    for _,r in ipairs(actors) do
        local actor=mob(r[1])
        if actor and actor[1]==r[2] then
            names[#names+1]=r[2]
            ids[r[2]]=r[1]
        end
    end
    if #names>0 then return names,ids end
end

function AT.GetNativeQuestObjectAction(qid,item,o)
    local set=pos(qid) and AT.ExactNativeQuestObjectActions and AT.ExactNativeQuestObjectActions[qid]
    if not set or not english() or not public(item,"nil") or not public(o,"table")
        or not public(o.type,"string") or (o.type~="gameObject" and o.type~="object")
        or not public(o.finished,"boolean") or o.finished or not public(o.text,"string")
        or #o.text>180 then return end
    local build,version=cohortClientBuild()
    if not build or not public(version,"string") or version~="1.60.1" then return end
    for _,key in ipairs(nativeActionNotObjects) do
        if not public(o[key],"nil") then return end
    end
    local before,cnt=o.text:match("^%s*(%d+)%s*/%s*(%d+)[%s:]+")
    if not before then before,cnt=o.text:match("(%d+)%s*/%s*(%d+)%)?%s*$") end
    before,cnt=tonumber(before),tonumber(cnt)
    local got,need=o.numFulfilled,o.numRequired
    if not public(got,"nil") and (not public(got,"number") or got<0 or got%1~=0 or before and before~=got) then return end
    if not public(need,"nil") and (not pos(need) or cnt and cnt~=need) then return end
    local label=cleanObjective(o.text)
    label=label and label:gsub("[%.!]+$","")
    if not label or label=="" then return end
    local side=value(UnitFactionGroup,"player")
    local result
    for _,r in ipairs(set) do
        if build>=r[4] and (r[5]=="" or side==r[5]) then
            local exactCaption=false
            for _,expected in ipairs(r[6]) do
                if label==normalize(expected) then exactCaption=true;break end
            end
            if exactCaption then
                local recordOK,record=nativeActionIdentity(o,nativeActionRecords,r[1])
                local objectOK,object=nativeActionIdentity(o,nativeActionSubjects,r[2])
                local amount=need or cnt
                if recordOK and objectOK and (amount==r[3] or not amount and record and object)
                    and (got or before or 0)<r[3] then
                    if result then return end
                    result=r[7]
                end
            end
        end
    end
    if result and currentRankObjectState(qid,o) then return result end
end

local function cohortObjectiveMatches(need,item,objective)
    if not need then return false end
    local build=cohortClientBuild()
    if not build or build<need[3] then return false end
    if not public(objective,"nil") then
        if not public(objective,"table") or not public(objective.type,"string") or objective.type~="item"
            or public(objective.finished,"boolean") and objective.finished then return false end
        for _,k in ipairs({"objectiveID","objectiveId","numRequired","itemID","itemId","objectID","objectId"}) do
            local v=objective[k]
            local expected=(k=="objectiveID" or k=="objectiveId") and need[1] or k=="numRequired" and need[2] or item
            if not public(v,"nil") and (not pos(v) or v~=expected) then return false end
        end
    end
    return true
end
function AT.GetQuestLootObjectName(qid,item,objective)
    if not english() or not pos(qid) or not pos(item) then return end
    local exact=AT.NQTDB and AT.NQTDB.ExactBatchObjectObjectives
    local need=exact and exact[qid] and exact[qid][item]
    if need then
        if not cohortObjectiveMatches(need,item,objective) then return end
    end
    local catalog=AT.NQTDB and AT.NQTDB.NamedObjectPickups
    local objectives=catalog and catalog[qid]
    local rows=objectives and objectives[item]
    local first=rows and rows[1]
    if not first then
        local witnesses=AT.NQTDB and AT.NQTDB.WitnessedObjectPickups
        local q=witnesses and witnesses[qid]
        local exact=q and q[item]
        if exact then return exact[2],pos(exact[1]) and exact[1] or nil end
        return
    end
    local verified=verifiedObjectAlternatives[qid] and verifiedObjectAlternatives[qid][item]
    if verified and #rows==#verified then
        local names={}
        local match=true
        for i,id in ipairs(verified) do
            local r=rows[i]
            if r[1]~=id or not public(r[2],"string") or r[2]=="" then match=false;break end
            names[i]=r[2]
        end
        if match then
            if verified.label and #names==2
                and (names[1]==verified.label and names[2]==verified.label.."s"
                    or names[2]==verified.label and names[1]==verified.label.."s") then
                -- Equivalent display labels, but no unique object ID.
                return verified.label
            end
            return table.concat(names," or ")
        end
    end
    -- Multiple spawn templates can share one label. Report the label without
    -- implying a unique object ID, or suppress if the names differ.
    for i=2,#rows do if rows[i][2]~=first[2] then return end end
    return first[2],#rows==1 and first[1] or nil
end
local itemNames,itemSources,itemSharedDisplays,itemNamesPack,itemNamesData
-- These item counters advance by using the quest vessel on a slain
-- creature. Expose the living fight targets without claiming a loot rate.
local corpseCaptureCombat={
    [3123]={9594,{2927,2928,2929}},
    [3124]={9595,{5300,5304,5305}},
    [3125]={9596,{5276,5278}},
    [3126]={9593,{7584}},
    [3127]={9597,{5357,5358}},
}
function AT.GetQuestCaptureCombatSources(qid,item)
    local row=pos(qid) and corpseCaptureCombat[qid]
    if not english() or not row or not pos(item) or row[1]~=item then return end
    local names,ids={},{}
    for _,id in ipairs(row[2]) do
        local actor=mob(id)
        if actor and actor[1] and not ids[actor[1]] then
            names[#names+1]=actor[1];ids[actor[1]]=id
        end
    end
    if #names>0 then return names,ids end
end
-- Native 71139 quest text names these actors, and each NPC lists the
-- exact quest item. This resolves portraits/macros, not observed routes.
local exactQuestCaptionSources={
    [65593]={[190180]={185334}}, -- Isaac Pearson, exact native 71139 quest-scoped loot
    [4783]={[6989]={4670,4671,4672,4673,4674,4675,14225}},
    [500]={[2843]={2252,2253,2254,2255,2256,2287}},
    [540]={[3658]={2252,2253,2254,2255,2256,2287}},
    [94466]={[5026]={1174},[6652]={1166}},[6134]={[15849]={11560}},
    [8924]={[21935]={8540,8542},[21936]={7523},[21937]={12178,12179}},
    [65610]={[190232]={3782,3784,3931}},
    [1458]={[6246]={4670,4671,4672,4673,4674,4675,14225},[6247]={4670,4671,4672,4673,4674,4675,14225}},
}
-- A read-only lookup, not a client loot calculation. Keep the exact native
-- requirement/count for HUD consumers and don't turn object pickups into drops.
function AT.GetForeverPublishedLootEvidence(qid,item,includeHistory)
    if not pos(qid) or not pos(item) then return end
    local current
    local ok,version,raw=pcall(GetBuildInfo)
    if ok and public(version,"string") and version=="1.60.1" and (public(raw,"number") or public(raw,"string")) and tonumber(raw)==71542 then
        local r=AT.ForeverCurrentOpenedLootEvidence and AT.ForeverCurrentOpenedLootEvidence[qid]
        current=r and r[item]
        if current then
            local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
            local k=current.identity
            if not (d and d[9]==k[1] and d[1]==k[2] and d[2]==k[3] and d[3]==k[4] and d[5]==k[5]) then return end
            local match=0
            for _,o in ipairs(d[10] or {}) do
                if o[1]==2 and o[2]==item and o[3]==current.count then match=match+1 end
            end
            if match~=1 then return end
        end
    end
    local q=AT.ForeverPublishedLootEvidence and AT.ForeverPublishedLootEvidence[qid]
    local loot=q and q[item]
    local archived=includeHistory and cohortClientBuild() and AT.ForeverHistoryLootEvidence and AT.ForeverHistoryLootEvidence[qid]
    local history=archived and archived[item]
    if loot and history and (loot.record~=history.record or loot.count~=history.count) then history=nil end
    if not loot and not history and not current then return end
    local db=AT.NQTDB
    local containers=db and db.ContainerOnlyQuestItems and db.ContainerOnlyQuestItems[qid]
    local origin=AT.ForeverQuestItemOrigins and AT.ForeverQuestItemOrigins[item]
    local capture=corpseCaptureCombat[qid]
    if containers and containers[item] or origin and origin[qid]==2 or capture and capture[1]==item then return end
    if current then return current end
    return loot or history,loot and history or nil
end
function AT.GetForeverDropSampleSourceName(npc)
    if not english() or not pos(npc) then return end
    local row=mob(npc)
    if row then return row[1] end
end
-- This lane only admits exact native objective identities. Explicit fields
-- never fall back to a near match, even when the visible text looks right.
local worldObjectiveFields={"objectiveID","objectiveId","objectID","objectId",
    "itemID","itemId","npcID","creatureID","monsterID"}
local function worldObjectiveLine(label)
    if not public(label,"string") or #label>180 then return end
    -- Strip only UI formatting; don't scan general objective prose for an NPC.
    label=label:gsub("|Hitem:%d+[^|]*|h%[([^]]+)%]|h","%1")
    if label:find("[|%c]") then
        label=label:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
        if label:find("[|%c]") then return end
    end
    local have,need=label:match("^%s*(%d+)%s*/%s*(%d+)[%s:]+")
    if not have then have,need=label:match("(%d+)%s*/%s*(%d+)%)?%s*$") end
    return cleanObjective(label),tonumber(have),tonumber(need),label
end
local outdoorMapIndex
function AT.IsExactOutdoorQuestMobMap(map)
    if not pos(map) then return false end
    if not outdoorMapIndex and (AT.ExactOutdoorQuestMobs or AT.VerifiedNativeWorldKills or AT.VerifiedNativeWorldLoot) then
        outdoorMapIndex={}
        for _,q in pairs(AT.ExactOutdoorQuestMobs or {}) do
            for _,r in ipairs(q) do outdoorMapIndex[r[5]]=true end
        end
        for _,q in pairs(AT.VerifiedNativeWorldKills or {}) do outdoorMapIndex[q[2]]=true end
        for _,q in pairs(AT.VerifiedNativeWorldLoot or {}) do outdoorMapIndex[q[2]]=true end
    end
    return outdoorMapIndex and outdoorMapIndex[map]==true
end
-- A separate coverage lane: only observed outdoor combat tooltips/markers
-- use this table. Rank's existing click/macro/actor-resolution stays intact.
local nativeWorldNPCFields={"npcID","npcId","creatureID","creatureId","monsterID","monsterId","objectID","objectId"}
local nativeWorldRecordFields={"objectiveID","objectiveId"}
local nativeWorldOtherFields={"itemID","itemId","gameObjectID","gameObjectId","worldObjectID","worldObjectId",
    "areaTriggerID","areaTriggerId","areaTriggerEnterID","areaTriggerEnterId","criteriaTreeID","criteriaTreeId","spellID","spellId"}
-- Passive Unit-tooltip guidance for the current native TalkTo record and an
-- independently witnessed outdoor chart. No spawn position, action or target.
-- Efficient Games (CC BY 4.0); current native objectives and prior/current
-- creature sightings are joined by exact ID, not by localized name.
AT.VerifiedWorldQuestContacts={
  [91209]={"Continue Your Training","0000000000000010","Horde",
    {1420,462329,246152,0,"report to shari stilwell in brill","Report to Shari Stilwell","Shari Stilwell"},
  },
  [91294]={"Touring the Grounds","0000000000000010","Horde",
    {1420,462436,246389,0,"speak with hilda the breaker","Speak with Hilda the Breaker","Hilda the Breaker"},
    {1420,462437,246393,1,"speak with jorin croge","Speak with Jorin Croge","Jorin Croge"},
    {1420,462438,246394,2,"speak with ander solliden","Speak with Ander Solliden","Ander Solliden"},
    {1420,462439,246378,3,"speak with danitha morr","Speak with Danitha Morr","Danitha Morr"},
  },
  [91697]={"Meet the Elders","ffffffffffffffff","",
    {2482,463240,256650,1,"elder pinespeaker met","Speak with Elder Pinespeaker","Elder Pinespeaker"},
    {2482,470295,256627,0,"elder mistpaw met","Speak with Elder Mistpaw","Elder Mistpaw"},
  },
  [92514]={"Welcome to Shen'dar Village","aa2aaaaa4e0ab3b2","Horde",
    {2521,464991,251902,4,"speak with illaya amberwind","Speak with Illaya Amberwind","Illaya Amberwind"},
    {2521,468024,254089,0,"speak with the innkeeper","Speak with Coriella Calmbreeze","Coriella Calmbreeze"},
  },
  [92679]={"Blood Tithe","ffffffffffffffff","",
    {2521,465404,252800,2,"find aamelia windfield","Find Aamelia Windfield","Aamelia Windfield"},
  },
  [92947]={"Making Our Move","ffffffffffffffff","",
    {2521,465935,253576,3,"report to hyusaa quickbreeze","Report to Hyusaa Quickbreeze","Hyusaa Quickbreeze"},
  },
  [93065]={"Prepare for Battle","ffffffffffffffff","",
    {2521,466031,253844,2,"find valennia on the road","Find Valennia Stormfist","Valennia Stormfist"},
  },
  [93739]={"Exploring the Horde","0000000200000000","Horde",
    {1454,479025,10540,1,"speak with vol'jin","Speak with Vol'jin","Vol'jin"},
    {1456,479026,3057,2,"speak with cairne bloodhoof","Speak with Cairne Bloodhoof","Cairne Bloodhoof"},
  },
  [93836]={"The Fate of Zephras","aa2aaaaa4e0ab3b2","Horde",
    {2521,467567,252476,3,"speak with talaanis shadowsong","Speak with Talaanis Shadowsong","Talaanis Shadowsong"},
  },
  [93926]={"The Western Watch","ffffffffffffffff","",
    {2521,467938,252155,0,"check in on the western watchtower in the shen'dar highlands","Check in with Peacekeeper Vaaniel","Peacekeeper Vaaniel"},
  },
  [93963]={"Exploring the Alliance","0000000100000000","Alliance",
    {1455,479019,2784,2,"speak with king magni bronzebeard","Speak with King Magni Bronzebeard","King Magni Bronzebeard"},
    {1457,479020,7999,3,"speak with tyrande whisperwind","Speak with Tyrande Whisperwind","Tyrande Whisperwind"},
  },
  [96989]={"Your First Riding Raptor","0000000000000080","Horde",
    {1411,474663,267291,4,"emerald riding raptor","Inspect Emerald Riding Raptor","Emerald Riding Raptor"},
    {1411,474664,267297,5,"turquoise riding raptor","Inspect Turquoise Riding Raptor","Turquoise Riding Raptor"},
    {1411,474665,267298,6,"violet riding raptor","Inspect Violet Riding Raptor","Violet Riding Raptor"},
  },
  [96996]={"Your First Riding Galestrider","0000000300000000","",
    {2521,474683,267304,4,"empyrean galestrider","Inspect Empyrean Galestrider","Empyrean Galestrider"},
    {2521,474684,267305,5,"stormy galestrider","Inspect Stormy Galestrider","Stormy Galestrider"},
    {2521,474685,267306,6,"umber galestrider","Inspect Umber Galestrider","Umber Galestrider"},
  },
  [96997]={"A Steed in Death as They Were in Life","0000000000000010","Horde",
    {1420,474689,267357,4,"red skeletal horse","Inspect Red Skeletal Horse","Red Skeletal Horse"},
    {1420,474690,267364,5,"brown skeletal horse","Inspect Brown Skeletal Horse","Brown Skeletal Horse"},
    {1420,474691,267358,6,"blue skeletal horse","Inspect Blue Skeletal Horse","Blue Skeletal Horse"},
    {1420,474740,267354,0,"black skeletal horse","Inspect Black Skeletal Horse","Black Skeletal Horse"},
  },
  [99216]={"An Epic Ride","0000000300000000","",
    {2521,479647,265762,0,"swift empyrean galestrider","Inspect Swift Empyrean Galestrider","Swift Empyrean Galestrider"},
    {2521,479648,265761,1,"swift stormy galestrider","Inspect Swift Stormy Galestrider","Swift Stormy Galestrider"},
    {2521,479649,265760,2,"swift umber galestrider","Inspect Swift Umber Galestrider","Swift Umber Galestrider"},
  },
}
local worldContactMaps={}
for _,q in pairs(AT.VerifiedWorldQuestContacts) do
    for i=4,#q do worldContactMaps[q[i][1]]=true end
end
function AT.IsWorldQuestContactMap(map)
    return pos(map) and worldContactMaps[map]==true
end
local worldContactQuestFields={"questID","questId"}
local worldContactTypeFields={"objectiveType","typeId","typeID"}
local function worldContactCounter(o,qid,r)
    if not public(o,"table") or not public(o.text,"string") or #o.text>190
        or not public(o.type,"string") or not public(o.finished,"boolean")
        or not nativeActionIdentity(o,worldContactQuestFields,qid)
        or not nativeActionIdentity(o,worldContactTypeFields,3)
        or not nativeActionIdentity(o,nativeWorldRecordFields,r[2])
        or not nativeActionIdentity(o,nativeWorldNPCFields,r[3]) then return end
    local kind=o.type
    if kind~="talk" and kind~="talkTo" and not (kind=="monster" and public(o.objectiveType,"number") and o.objectiveType==3) then return end
    local slot=o.storageIndex
    if not public(slot,"nil") and (not public(slot,"number") or slot~=r[4]) then return end
    local got,need=o.numFulfilled,o.numRequired
    if not public(got,"number") or not public(need,"number") or need~=1 or got~=(o.finished and 1 or 0) then return end
    for _,key in ipairs(nativeWorldOtherFields) do
        if not public(o[key],"nil") then return end
    end
    for _,key in ipairs({"isHidden","hidden","isLocked","isAvailable"}) do
        local x=o[key]
        if not public(x,"nil") and (not public(x,"boolean") or x==(key~="isAvailable")) then return end
    end
    local caption=o.text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    if caption:find("[|%c]") then return end
    local n,d=caption:match("(%d+)%s*/%s*(%d+)")
    if n and (tonumber(n)~=got or tonumber(d)~=need) then return end
    caption=cleanObjective(caption)
    return caption and caption:gsub("[%.!]+$","")==r[5]
end
function AT.GetVerifiedWorldQuestContacts(qid,map,title,list)
    local q=AT.VerifiedWorldQuestContacts[qid]
    if not q or title~=q[1] or not public(list,"table") or #list>32 or not english() then return end
    local b,v=cohortClientBuild()
    if b~=71346 or not public(v,"string") or v~="1.60.1" then return end
    local side=value(UnitFactionGroup,"player")
    if side~="Alliance" and side~="Horde" or q[3]~="" and side~=q[3] then return end
    if q[2]~="ffffffffffffffff" then
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
            or value(AT.QuestCatalogRaceAllows,q[2],race,side=="Horde" and 2 or 1)~=true then return end
    end
    local rows
    for i=4,#q do
        local r=q[i]
        if map==r[1] then
            local found
            for j=1,#list do
                local o=list[j]
                if worldContactCounter(o,qid,r) then
                    if found then found=nil;break end
                    found=o
                end
            end
            if found and not found.finished then
                rows=rows or {}
                rows[#rows+1]=r
            end
        end
    end
    return rows
end

function AT.GetVerifiedNativeWorldKillRows(qid,o,label,map,title)
    local p=pos(qid) and AT.VerifiedNativeWorldKills and AT.VerifiedNativeWorldKills[qid]
    if not p or not pos(map) or map~=p[2] or not public(title,"string") or title~=p[1] or not english()
        or not public(o,"table") or not public(o.type,"string") or (o.type~="monster" and o.type~="kill")
        or not public(o.finished,"boolean") or o.finished then return end
    if not public(o.objectiveType,"nil") and (not public(o.objectiveType,"number") or o.objectiveType~=0) then return end
    local b,v=cohortClientBuild()
    if v~="1.60.1" or (b~=71139 and b~=71309 and b~=71346) then return end
    local Q=C_QuestLog
    if value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.IsFailed,qid)==true
        or value(Q and Q.IsQuestDisabledForSession,qid)==true then return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not def or def[9]~=p[1] then return end
    local side=value(UnitFactionGroup,"player")
    if side~="Alliance" and side~="Horde" then return end
    if p[5]~=nil then
        -- Signed current outdoor additions carry their own faction and
        -- exact data category; a readable current outdoor scene is necessary.
        if p[5]~="" and p[5]~=side or def[3]~=p[6] or def[5]~=p[3]
            or value(IsInInstance)~=false then return end
        for _,k in ipairs({"typeID","typeId"}) do
            if not public(o[k],"nil") and (not public(o[k],"number") or o[k]~=0) then return end
        end
    end
    if p[3]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
            or value(AT.QuestCatalogRaceAllows,p[3],race,side=="Alliance" and 1 or 2)~=true then return end
    end
    local line,shown,required=worldObjectiveLine(label)
    if not line then return end
    local have,need=o.numFulfilled,o.numRequired
    if not pos(need) or not public(have,"number") or have%1~=0 or have<0 or have>=need
        or shown and shown~=have or required and required~=need then return end
    line=line:gsub("[%.!]+$","")
    local subject=killSubject(line) or line
    local matched
    for _,r in ipairs(p[4]) do
        if r[8]==line or r[8]==subject then
            if matched then return end
            matched=r
        end
    end
    if not matched or need~=matched[4] or b<matched[7][matched[3]]
        or not nativeActionIdentity(o,nativeWorldRecordFields,matched[1])
        or not nativeActionIdentity(o,nativeWorldNPCFields,matched[3])
        or AT.IsScriptedQuestObjective(qid,o,label) then return end
    for _,k in ipairs(nativeWorldOtherFields) do if not public(o[k],"nil") then return end end
    return {matched},true,b,have
end

-- This is not the broader item-source resolver. It is a read-only proof for
-- an already visible actor. Generic Classic and item-only rates never feed it.
local nativeLootItemFields={"itemID","itemId","objectID","objectId"}
function AT.GetVerifiedNativeWorldLootRows(qid,o,label,map,title,mode,exactItem)
    local p=pos(qid) and AT.VerifiedNativeWorldLoot and AT.VerifiedNativeWorldLoot[qid]
    if not p or map~=p[2] or not public(title,"string") or title~=p[1] or not english()
        or not public(o,"table") or not public(o.type,"string") or o.type~="item"
        or not public(o.finished,"boolean") or o.finished or (mode~=0 and mode~=1) then return end
    if not public(o.objectiveType,"nil") and (not public(o.objectiveType,"number") or o.objectiveType~=1) then return end
    local build,v=cohortClientBuild()
    if v~="1.60.1" or (build~=71139 and build~=71309 and build~=71346) then return end
    local Q=C_QuestLog
    if value(Q and Q.IsOnQuest,qid)~=true or value(Q and Q.IsFailed,qid)==true
        or value(Q and Q.IsQuestDisabledForSession,qid)==true then return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not def or def[9]~=p[1] then return end
    local faction=value(UnitFactionGroup,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    if not side then return end
    if p[3]~="ffffffffffffffff" then
        if type(UnitRace)~="function" then return end
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or (race>64 and race~=95 and race~=96)
            or value(AT.QuestCatalogRaceAllows,p[3],race,side)~=true then return end
    end
    local line,shown,required,display=worldObjectiveLine(label)
    if not line then return end
    local have,need=o.numFulfilled,o.numRequired
    if not pos(need) or not public(have,"number") or have%1~=0 or have<0 or have>=need
        or shown and shown~=have or required and required~=need then return end
    local function foreign(k) return not public(o[k],"nil") end
    for _,k in ipairs(nativeWorldNPCFields) do
        if k~="objectID" and k~="objectId" and foreign(k) then return end
    end
    for _,k in ipairs(nativeWorldOtherFields) do
        if k~="itemID" and k~="itemId" and foreign(k) then return end
    end
    line=line:gsub("[%.!]+$","")
    local match
    for _,r in ipairs(p[4]) do
        if line==r[4] or line==r[5] then
            if match then return end
            match=r
        end
    end
    if not match or need~=match[3] or exactItem~=nil and match[2]~=exactItem
        or not nativeActionIdentity(o,nativeWorldRecordFields,match[1])
        or not nativeActionIdentity(o,nativeLootItemFields,match[2]) then return end
    -- A native link can never contradict the item whose caption is shown.
    for raw in label:gmatch("|Hitem:(%d+)") do if tonumber(raw)~=match[2] then return end end
    local byBuild=match[6][build]
    local sources=byBuild and byBuild[mode]
    if not sources then return end
    -- Supplemental receipt is independent of actor admission or positive
    -- source flags; absence leaves the existing qualitative loot hint.
    local receipts=AT.VerifiedNativeWorldLootReceipts and AT.VerifiedNativeWorldLootReceipts[qid]
    local receipt=receipts and receipts[match[1]]
    local waves=receipt and receipt[1]==match[2] and receipt[3][build]
    local counts=waves and waves[mode]
    return sources,side,build,have,need,display,counts and receipt[2],counts
end

-- The Rank sample and documented outdoor source must refer to the same
-- actor, build, mode and counts. Never reuse a map from another receipt.
function AT.GetRankQuestMatchedLootArea(qid,item,o,npc,sample,mode)
    if not pos(qid) or not pos(item) or not pos(npc) or not public(sample,"table")
        or not pos(sample[1]) or sample[1]~=npc or not pos(sample[5]) or sample[5]~=71346
        or not public(o,"table") or not nativeActionIdentity(o,{"questID","questId"},qid)
        or not nativeActionIdentity(o,{"objectiveType","typeID","typeId"},1) then return end
    local profile=AT.VerifiedNativeWorldLoot and AT.VerifiedNativeWorldLoot[qid]
    if not profile then return end
    local Q=C_QuestLog
    local title=value(Q and Q.GetTitleForQuestID,qid)
    if value(Q and Q.ReadyForTurnIn,qid)~=false or value(Q and Q.IsQuestFlaggedCompleted,qid)~=false
        or value(Q and Q.IsFailed,qid)~=false or value(Q and Q.IsQuestDisabledForSession,qid)~=false then return end
    local sources,side,observed,_,_,_,_,counts=AT.GetVerifiedNativeWorldLootRows(qid,o,o.text,profile[2],title,mode,item)
    local sideMask=sources and sources[npc]
    local same=counts and counts[npc]
    if observed==sample[5] and (sideMask==side or sideMask==3) and same
        and pos(sample[2]) and pos(sample[3]) and same[1]==sample[2] and same[2]==sample[3] then
        return profile[2]
    end
end

-- Unsupported clients do not gain world marks or rewrite the existing Rank
-- Quest targeting path. Map is required for world markers, optional for macro
-- previews. Never derive an NPC from a reward, an object or an item name alone.
function AT.GetExactOutdoorQuestMobRows(qid,o,label,map)
    local q=pos(qid) and AT.ExactOutdoorQuestMobs and AT.ExactOutdoorQuestMobs[qid]
    local b=q and cohortClientBuild()
    if not b or b<71139 or not public(o,"table") or not public(o.type,"string") then return end
    local k=o.type
    if k=="kill" then k="monster" end
    if k~="monster" and k~="item" then return end
    local line,txtHave,txtNeed=worldObjectiveLine(label)
    if not line or line=="" then return end
    local have,need=o.numFulfilled,o.numRequired
    local okCounts=public(have,"nil") or public(have,"number") and have>=0 and have%1==0
    okCounts=okCounts and (public(need,"nil") or pos(need))
        and (txtHave==nil or have==nil or txtHave==have)
        and (txtNeed==nil or need==nil or txtNeed==need)
    local side=value(UnitFactionGroup,"player")
    local en=english()
    local fields={}
    for i,key in ipairs(worldObjectiveFields) do fields[i]=o[key] end
    local itemFromText
    -- First look for a native item link. When unlinked, use witnessed item data.
    if k=="item" then
        for raw in label:gmatch("|Hitem:(%d+)") do
            local num=tonumber(raw)
            if itemFromText and itemFromText~=num then itemFromText=false;break end
            itemFromText=num
        end
        if itemFromText==nil then itemFromText=value(AT.ResolveRankQuestObjectiveItem,qid,o,label) end
    end
    local out,owned
    line=line:gsub("[%.!]+$","")
    local subject=k=="monster" and (killSubject(line) or line) or line
    for _,r in ipairs(q) do
        -- A contradictory native counter must not fall through to approximate
        -- macro name matching. Other counters of mixed quests stay native.
        local sameKind=r[2]==k
        local exactItem=r[2]=="item"
        local name
        if sameKind then
            if exactItem then
                local names=AT.ForeverQuestItemNames
                name=names and names[r[3]]
            else
                local actor=mob(r[3]);name=actor and actor[1]
            end
        end
        local captionMatch=sameKind and ((name and matches(name,subject))
            or r[8] and (matches(r[8],line) or matches(r[8],subject))) and true or false
        local identity=false
        for i=1,#worldObjectiveFields do
            local v=fields[i]
            if pos(v) then
                if (i<=2 and v==r[1]) or (sameKind and i>=3
                    and (i<=4 or exactItem and i<=6 or not exactItem and i>=7)
                    and v==r[3]) then identity=true end
            end
        end
        if exactItem and sameKind and itemFromText==r[3] then captionMatch=true end
        local witnessedBuild=false
        if captionMatch or identity then
            for _,first in pairs(r[7]) do
                if b>=first then witnessedBuild=true;break end
            end
        end
        -- An older client without any qualified outdoor witness should still
        -- get its existing legacy sources. Only a verified lane owns rejection.
        if witnessedBuild then
            owned=true
            local ok=sameKind and (captionMatch or not en and identity) and okCounts and (public(o.finished,"nil") or public(o.finished,"boolean") and not o.finished)
                and (need or txtNeed)==r[4] and (have or txtHave)~=nil and (have or txtHave)<r[4]
                and (r[6]=="" or side==r[6]) and (map==nil or map==r[5])
            if ok then
                for i=1,#worldObjectiveFields do
                    local v=fields[i]
                    if not public(v,"nil") then
                        local target=i<=2 and r[1]
                            or (i<=4 or exactItem and i<=6 or not exactItem and i>=7) and r[3]
                        local matchesSource=exactItem and i>=7 and pos(v) and r[7][v]~=nil
                        if not (pos(v) and v==target or matchesSource) then ok=false;break end
                    end
                end
                if exactItem and itemFromText~=nil and itemFromText~=r[3] then ok=false end
                -- Explicit native identity cannot contradict a different known
                -- objective label (even if both are in the same quest).
                if ok then
                    for _,other in ipairs(q) do
                        if other[1]~=r[1] and other[2]==k then
                            local actor=not exactItem and mob(other[3])
                            local ref=exactItem and AT.ForeverQuestItemNames and AT.ForeverQuestItemNames[other[3]]
                                or (actor and actor[1])
                            if ref and matches(ref,subject) or other[8] and (matches(other[8],line) or matches(other[8],subject)) then
                                ok=false;break
                            end
                        end
                    end
                end
            end
            if ok and not exactItem and AT.IsScriptedQuestObjective(qid,o,label) then ok=false end
            if ok then out=out or {};out[#out+1]=r end
        end
    end
    return out,owned,b,have or txtHave
end
function AT.GetExactOutdoorQuestMobLabels(rows,b)
    if not rows or not pos(b) then return end
    local names,ids,seen={}, {}, {}
    for _,r in ipairs(rows) do
        for id,first in pairs(r[7]) do
            local e=b>=first and mob(id)
            local name=e and e[1]
            if name then
                if not seen[name] then names[#names+1]=name;ids[name]=id;seen[name]=true
                elseif ids[name]~=id then ids[name]=false end
            end
        end
    end
    table.sort(names)
    if #names>0 then return names,ids end
end

-- A positive item/source witness is not a chance estimate. The proof must
-- belong to the exact live objective and the current solo/party scope.
local witnessIdentity={"objectiveID","objectiveId","itemID","itemId","objectID","objectId"}
local function currentRankSourceWitness(qid,item,o)
    local q=pos(qid) and AT.ForeverRankQuestSourceWitnesses and AT.ForeverRankQuestSourceWitnesses[qid]
    local e=q and pos(item) and q[item]
    if not e or not public(o,"table") or not public(o.type,"string") or o.type~="item"
        or not public(o.finished,"boolean") or o.finished or not public(o.text,"string") then return end
    if type(GetBuildInfo)~="function" then return end
    local ok,v,raw=pcall(GetBuildInfo)
    local build=ok and (public(raw,"number") or public(raw,"string")) and tonumber(raw)
    if not public(v,"string") or v~="1.60.1" or not pos(build)
        or build<71139 or build>71346 then return end
    local party=value(IsInGroup)
    if not public(party,"boolean") then return end
    if e[3]~="" and value(UnitFactionGroup,"player")~=e[3] then return end
    local evidence=false
    for i,k in ipairs(witnessIdentity) do
        local v=o[k]
        if not public(v,"nil") then
            if not pos(v) or v~=(i<=2 and e[1] or item) then return end
            evidence=true
        end
    end
    for _,k in ipairs({"npcID","npcId","creatureID","creatureId","monsterID","monsterId",
        "gameObjectID","gameObjectId","areaTriggerID","areaTriggerId"}) do
        if not public(o[k],"nil") then return end
    end
    local text=o.text
    if #text>180 then return end
    local tDone,tNeed=text:match("^%s*(%d+)%s*/%s*(%d+)[%s:]+")
    if not tDone then tDone,tNeed=text:match("(%d+)%s*/%s*(%d+)%)?%s*$") end
    tDone,tNeed=tonumber(tDone),tonumber(tNeed)
    local have,need=o.numFulfilled,o.numRequired
    if not public(have,"nil") and (not public(have,"number") or have<0 or have%1~=0
        or tDone and tDone~=have) then return end
    if not public(need,"nil") and (not pos(need) or tNeed and tNeed~=need) then return end
    if (need or tNeed)~=e[2] or (have or tDone or 0)>=e[2] then return end
    if not evidence and value(AT.ResolveRankQuestObjectiveItem,qid,o,text)~=item then return end
    local origin=AT.ForeverQuestItemOrigins and AT.ForeverQuestItemOrigins[item]
    local db=AT.NQTDB
    local objects=db and db.ContainerOnlyQuestItems and db.ContainerOnlyQuestItems[qid]
    local start=db and db.ItemStarterWitnesses and db.ItemStarterWitnesses[qid]
    local starter=AT.LevelGuideItemStarts and AT.LevelGuideItemStarts[qid]
    if origin and origin[qid]==2 or objects and objects[item]
        or start and start[1]==item or starter and starter[1]==item then return end
    return e[4],party and 1 or 0,build
end
function AT.GetRankQuestSourceWitness(qid,item,objective,npc)
    if not english() or not pos(npc) then return end
    local rows,mode,b=currentRankSourceWitness(qid,item,objective)
    for _,r in ipairs(rows or {}) do
        if r[1]==npc and r[2]<=b and r[3]==mode then return r[2],r[3],r[4] end
    end
end

function AT.GetQuestDropMobNames(item,qid,objective)
    if not english() or not pos(item) then return end
    local exactOutdoor,blocked,build
    if public(objective,"table") and public(objective.text,"string") and AT.GetExactOutdoorQuestMobRows then
        exactOutdoor,blocked,build=AT.GetExactOutdoorQuestMobRows(qid,objective,objective.text)
        if blocked then
            local matching
            for _,r in ipairs(exactOutdoor or {}) do
                if r[2]=="item" and r[3]==item then
                    matching=matching or {};matching[#matching+1]=r
                end
            end
            if not matching then return end
            exactOutdoor=matching
        end
    end
    local pack=AT.ObservedQuestDrops
    local data=AT.QuestMobData
    if itemNamesPack~=pack or itemNamesData~=data or not itemNames then
        itemNamesPack,itemNamesData,itemNames,itemSources,itemSharedDisplays=pack,data,{},{},{}
    end
    local byQuest=pos(qid) and AT.ObservedQuestCorpseSources and AT.ObservedQuestCorpseSources[qid]
    local caption=pos(qid) and exactQuestCaptionSources[qid]
    local direct=(byQuest and byQuest[item]) or (caption and caption[item])
    local inferred=pos(qid) and AT.ClassicQuestCollectNPCs and AT.ClassicQuestCollectNPCs[qid]
    local classic=inferred and inferred[item]
    local bySupplement=pos(qid) and AT.ObservedQuestCorpseSupplements and AT.ObservedQuestCorpseSupplements[qid]
    local supplement=bySupplement and bySupplement[item]
    local published=AT.GetForeverPublishedLootEvidence(qid,item)
    local extra=AT.NQTDB and AT.NQTDB.ObservedAdditionalQuestDropSources
    local verified=pos(qid) and extra and extra[qid]
    local ids=AT.NQTDB and AT.NQTDB.ExactBatchCorpseObjectives
    local exact=verified and ids and ids[qid] and ids[qid][item]
    local additional=exact and cohortObjectiveMatches(exact,item,objective) and verified[item]
    -- An outdoor list is evidence-build-specific; it can never be reused
    -- by the ordinary/legacy path or by an older qualified client.
    local witnesses,wmode,wbuild=currentRankSourceWitness(qid,item,objective)
    local missing
    for _,r in ipairs(witnesses or {}) do
        if r[5] and r[2]<=wbuild and r[3]==wmode then
            missing=missing or {};missing[#missing+1]=r[1]
        end
    end
    local key=exactOutdoor and qid..":"..item..":outdoor:"..build
        or additional and qid..":"..item..":observed"
        or (direct or classic or supplement or published) and qid..":"..item or item
    -- Never pollute existing names or another build/mode with a new source.
    if missing then key=qid..":"..item..":witness:"..wbuild..":"..wmode..":"..key end
    if itemNames[key]~=nil then return itemNames[key] or nil,key,(exactOutdoor or missing) and itemSources[key] end
    local rows=pack and pack.items and pack.items[item]
    local names,seen,shared={}, {}, {}
    itemSources[key],itemSharedDisplays[key]=seen,shared
    local function add(id)
        local npc=mob(id)
        local name=npc and npc[1]
        if not name then return end
        local display=pos(npc[5]) and npc[5] or false
        if seen[name]==nil then
            seen[name]=id;shared[name]=display;names[#names+1]=name
        elseif seen[name]~=id then
            seen[name]=false
            if shared[name]~=display then shared[name]=false end
        end
    end
    for _,npc in ipairs(direct or {}) do add(npc) end
    if #names==0 then
        for _,e in ipairs(rows or {}) do
            if e[6]==0 and pos(e[2]) then add(e[1]) end
        end
        for _,npc in ipairs(data and data.dropMobs and data.dropMobs[item] or {}) do add(npc) end
        if exactDropSources[item] then add(exactDropSources[item]) end
    end
    if published then
        for mode=0,1 do for _,r in ipairs(published[mode] or {}) do add(r[1]) end end
    end
    if #names==0 then for _,npc in ipairs(classic or {}) do add(npc) end end
    for _,npc in ipairs(supplement or {}) do add(npc) end
    for _,npc in ipairs(additional or {}) do add(npc) end
    for _,r in ipairs(exactOutdoor or {}) do
        for npc,first in pairs(r[7]) do if build>=first then add(npc) end end
    end
    for _,npc in ipairs(missing or {}) do add(npc) end
    table.sort(names)
    -- Keep the verified portrait on the primary row; other known sources remain individually clickable.
    if item==20404 and direct and (qid==8318 or qid==8323 or qid==8324) then
        for i,name in ipairs(names) do
            if seen[name]==11881 then
                if i>1 then table.remove(names,i);table.insert(names,1,name) end
                break
            end
        end
    end
    itemNames[key]=#names>0 and names or false
    return itemNames[key] or nil,key,(exactOutdoor or missing) and itemSources[key]
end

-- Verify an actor the renderer already resolved. Never supply a target ID.
function AT.IsRankQuestObservedLootActor(qid,item,npc,name)
    if not pos(qid) or not pos(item) or not pos(npc) or not public(name,"string")
        or itemNamesPack~=AT.ObservedQuestDrops or itemNamesData~=AT.QuestMobData then return end
    local indexed=itemSources and itemSources[qid..":"..item]
    if not indexed or indexed[name]~=npc then return end
    local function has(pool)
        local q=pool and pool[qid]
        local rows=q and q[item]
        if not rows or #rows>48 then return end
        for _,id in ipairs(rows) do if id==npc then return true end end
    end
    return has(AT.ObservedQuestCorpseSources) or has(AT.ObservedQuestCorpseSupplements)
end
function AT.GetQuestMobDisplayID(name,exactName,qid,sourceItem,explicitNPC)
    if not english() or (not exactName and AT.IsPartialTarget and AT.IsPartialTarget()) then return end
    local key=normalize(name)
    if not key then return end
    if pos(explicitNPC) then
        local e=mob(explicitNPC)
        if e and normalize(e[1])==key and pos(e[5]) then return e[5],explicitNPC end
        if not e or normalize(e[1])==key then
            local portrait,npc=AT.GetRankQuestAuthoredItemPortrait(qid,sourceItem,explicitNPC,key)
            if portrait then return portrait,npc end
        end
        if e and normalize(e[1])==key then return e[5],explicitNPC end
        if public(sourceItem,"nil") and pos(qid) then
            for _,r in ipairs(incursionTargets[qid] or {}) do
                if r[2]==explicitNPC and normalize(r[1])==key then return nil,explicitNPC end
            end
        end
        return
    end
    if pos(sourceItem) then
        local _,sourceKey=AT.GetQuestDropMobNames(sourceItem,qid)
        local indexed=sourceKey and itemSources and itemSources[sourceKey]
        local source=indexed and indexed[name]
        if source==false then
            -- Shared art alone does not resolve the NPC. Require every exact source ID to agree.
            local shared=itemSharedDisplays and ((pos(qid) and itemSharedDisplays[qid..":"..sourceItem]) or itemSharedDisplays[sourceItem])
            local art=shared and shared[name]
            if pos(art) then return art,nil,true end
            return
        end
        if source then
            local row=mob(source)
            return row and row[5],source
        end
    end
    local catalog=AT.ForeverLevelGuideQuests
    local q=pos(qid) and catalog and catalog[qid]
    local display,npc
    for _,objective in ipairs(q and q[10] or {}) do
        if objective[1]==1 then
            local row=mob(objective[2])
            if row and normalize(row[1])==key and pos(row[5]) then
                if display and display~=row[5] then return end
                display,npc=row[5],objective[2]
            end
        end
    end
    if display then return display,npc end
    indexed(key)
    return displaysByKey[key] or nil
end
local dropCache,dropPack,dropKey
function AT.GetQuestMobProfile(name)
    if not english() then return end
    local key=normalize(name)
    local id=key and indexed(key)
    local e=id and mob(id)
    if not e then return end
    local pack=AT.ObservedQuestDrops
    if dropPack~=pack or dropKey~=id then
        dropPack,dropKey,dropCache=pack,id,{}
        for item,rows in pairs(pack and pack.items or {}) do
            for _,r in ipairs(rows) do
                if r[1]==id and r[6]==0 and pos(r[2]) then dropCache[#dropCache+1]=item;break end
            end
        end
        local seen={}
        for _,item in ipairs(dropCache) do seen[item]=true end
        local data=AT.QuestMobData
        for item,npcs in pairs(data and data.dropMobs or {}) do
            if not seen[item] then
                for _,npc in ipairs(npcs) do if npc==id then dropCache[#dropCache+1]=item;break end end
            end
        end
        table.sort(dropCache)
    end
    local drops={}
    for _,item in ipairs(dropCache) do
        local itemName=C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(item)
        if public(itemName,"string") and itemName~="" then drops[#drops+1]=itemName end
        if #drops==5 then break end
    end
    return {name=e[1],minLevel=pos(e[2]) and e[2] or nil,maxLevel=pos(e[3]) and e[3] or nil,
        classification=e[4]~="" and e[4] or nil,drops=#drops>0 and drops or nil}
end


-- Ordinary transferable materials seen during the exact profession action.
-- Efficient Games Forever b71346 (CC BY 4.0, README). No quest-conditioned,
-- corpse, pet, bonus, or cross-mode windows are combined in these examples.
do
local source={
    [2318]={method="Skinning",
        [0]={{1017,4,9,"Highland Scytheclaw",8618},{923,1,1,"Young Black Ravager",8618},{3823,1,1,"Ghostpaw Runner",10768},{251245,1,1,"Prideclaw",8613}},
        [1]={{251245,3,10,"Prideclaw",8613},{251284,3,5,"Hippogryph Protector",8613},{250868,1,5,"Vuldren",8613},{3823,1,1,"Ghostpaw Runner",10768},{259394,1,1,"Snapbeak the Quick",8613}},},
    [4234]={method="Skinning",
        [0]={{1018,2,3,"Highland Razormaw",8618},{1019,1,1,"Elder Razormaw",8618}},
        [1]={{6170,1,4,"Gutspill",8618},{206,1,1,"Nightbane Vile Fang",8618}},},
    [8165]={method="Skinning",
        [0]={},
        [1]={{10447,1,3,"Chromatic Dragonspawn",10768}},},
    [8170]={method="Skinning",
        [0]={},
        [1]={{10442,3,4,"Chromatic Whelp",10768},{10447,1,3,"Chromatic Dragonspawn",10768},{9096,2,2,"Rage Talon Dragonspawn",10768},{7435,1,1,"Cobalt Wyrmkin",10768},{10366,1,1,"Rage Talon Dragon Guard",10768},{10678,1,1,"Plagued Hatchling",10768}},},
    [11370]={method="Mining",
        [0]={},
        [1]={{165658,1,1,"Dark Iron Deposit",10248}},},
}
local requirements={
    [768]={2318,380719,12,"Light Leather","Gathering Leather","ffffffffffffffff",2,0},
    [5141]={8165,382224,10,"Worn Dragonscale","Dragonscale Leatherworking","ffffffffffffffff",1,0},
    [5145]={8165,381607,10,"Worn Dragonscale","Dragonscale Leatherworking","ffffffffffffffff",2,0},
    [5518]={8170,381691,8,"Rugged Leather","The Gordok Ogre Suit","ffffffffffffffff",0,0},
    [7627]={11370,383721,25,"Dark Iron Ore","Wheel of the Black March","ffffffffffffffff",0,9},
    [95818]={4234,471443,15,"Heavy Leather","A Quick Craft","ffffffffffffffff",1,0},
    [95821]={4234,471456,30,"Heavy Leather","A Quick Craft","ffffffffffffffff",2,0},
}
AT.RankQuestProfessionOpenedEvidence={}
for qid,r in pairs(requirements) do
    local mode=source[r[1]]
    AT.RankQuestProfessionOpenedEvidence[qid]={[r[1]]={record=r[2],count=r[3],caption=r[4],title=r[5],mask=r[6],
        side=r[7],class=r[8],method=mode.method,[0]=mode[0],[1]=mode[1]}}
end
end

-- Passive methods for an exact active Forever quest and its supplied tool.
-- Efficient Games b71346 English native quest templates, CC BY 4.0. See README.
do
local methods={
    -- Named collection, transformation and field-tool instructions for the exact
    -- held result, not bag possession or ready-to-turn-in proof.
    [921]={"Crown of the Earth",188,"ffffffffffffffff","Alliance",0,5185,{{380759,5184,1,1,"Filled Crystal Phial","Fill the Crystal Phial at the moonwell north of Aldrassil."}}},
    [929]={"Crown of the Earth",141,"ffffffffffffffff","Alliance",0,5619,{{380692,5639,1,1,"Filled Jade Phial","Fill the Jade Phial at the moonwell east of Dolanaar, just outside Starbreeze Village."}}},
    [933]={"Crown of the Earth",141,"ffffffffffffffff","Alliance",0,5621,{{380789,5645,1,1,"Filled Tourmaline Phial","Fill the Tourmaline Phial at the moonwell by the Pools of Arlithrien, southeast of the Darnassus entrance."}}},
    [934]={"Crown of the Earth",141,"ffffffffffffffff","Alliance",0,5623,{{381475,5646,1,1,"Vial of Blessed Water","Fill the Amethyst Phial at the moonwell under the Oracle Tree in the Oracle Glade."}}},
    [1944]={"Waters of Xavian",0,"ffffffffffffffff","Horde",8,7269,{{381827,7268,1,1,"Xavian Water Sample","Fill the supplied flask below Xavian’s highest waterfall in eastern Ashenvale."}}},
    [2944]={"The Super Snapper FX",357,"ffffffffffffffff","Alliance",0,9328,{{382300,9330,1,1,"Snapshot of Gammerita","Find Gammerita in the Hinterlands and use the Super Snapper FX to take the required snapshot."},{382301,9328,1,1,"Super Snapper FX",""}}},
    [2962]={"The Only Cure is More Green Glow",133,"ffffffffffffffff","Alliance",0,9364,{{382098,9365,1,1,"High Potency Radioactive Fallout","Use the Heavy Leaden Collection Phial on Gnomeregan’s irradiated slimes, lurkers, or horrors. The recovered sample is unstable."},{382099,9364,1,1,"Heavy Leaden Collection Phial",""}}},
    [2987]={"Gordunni Cobalt",357,"ffffffffffffffff","Horde",0,9466,{{382175,9463,1,12,"Gordunni Cobalt","Use Orwin’s shovel where the ground glows blue at the Gordunni Outpost north of Camp Mojache."},{382176,9466,1,1,"Orwin's Shovel",""}}},
    [3161]={"Gahz'ridian",440,"ffffffffffffffff","",0,9978,{{382197,8443,1,30,"Gahz'ridian Ornament","Equip the supplied Gahz’ridian Detector to make searching Tanaris for the buried ornaments easier."},{382198,9978,1,1,"Gahz'ridian Detector",""}}},
    [3568]={"Seeping Corruption",1497,"ffffffffffffffff","Horde",0,10695,{{382403,10691,1,1,"Filled Vial Labeled #1","Open the supplied box and fill its four labeled vials at separate tide pools along the Ruins of Eldarath coast in Azshara."},{382404,10692,1,1,"Filled Vial Labeled #2","Open the supplied box and fill its four labeled vials at separate tide pools along the Ruins of Eldarath coast in Azshara."},{382405,10693,1,1,"Filled Vial Labeled #3","Open the supplied box and fill its four labeled vials at separate tide pools along the Ruins of Eldarath coast in Azshara."},{382406,10694,1,1,"Filled Vial Labeled #4","Open the supplied box and fill its four labeled vials at separate tide pools along the Ruins of Eldarath coast in Azshara."}}},
    [4762]={"The Cliffspring River",148,"ffffffffffffffff","Alliance",0,12350,{{380220,12349,1,1,"Cliffspring River Sample","Fill the sampling tube at the first Cliffspring River waterfall north of Auberdine, in the pool beneath the bridge."}}},
    [5127]={"The Demon Forge",1583,"ffffffffffffffff","",0,12848,{{382240,12847,1,1,"Soul Stained Pike","After defeating Goraluk Anvilcrack in Blackrock Spire, use the Blood Stained Pike on his corpse for the soul-stained pike."},{382241,12806,1,1,"Unforged Rune Covered Breastplate",""}}},
    [5466]={"The Lich, Ras Frostwhisper",2057,"ffffffffffffffff","",0,13752,{{381440,13626,1,1,"Human Head of Ras Frostwhisper","Use the Soulbound Keepsake on Ras Frostwhisper in Scholomance. Wait for the ritual to make him mortal before defeating him for the human head."}}},
    [5526]={"Shards of the Felvine",493,"ffffffffffffffff","",0,18539,{{381824,18540,1,1,"Sealed Reliquary of Purity","After Alzzin the Wildshaper falls in Dire Maul East, collect a Felvine Shard near him, then seal it in the Reliquary of Purity."}}},
    [7041]={"Vyletongue Corruption",2100,"ffffffffffffffff","Alliance",0,17693,{{383899,13696,0,8,"Vylestem Vines healed",""},{383900,17696,1,1,"Filled Cerulean Vial","Fill the Coated Cerulean Vial at Maraudon’s orange crystal pool before using the filled vial on the Vylestem Vines."}}},
    [7509]={"The Forging of Quel'Serrar",2159,"ffffffffffffffff","",0,18489,{{383911,18492,1,1,"Treated Ancient Blade","Plant the unfired blade where Onyxia’s breath can heat it. Pick it up once heated, then use it on her corpse after she falls."}}},
    [55]={"Morbent Fel",10,"ffffffffffffffff","",0,7297,{{381322,1200,0,1,"Morbent Fel slain","Use Morbent's Bane on Morbent Fel to strip his protection before fighting him."},{381323,7297,1,1,"Morbent's Bane",""}}},
    [717]={"Tremors of the Earth",3,"ffffffffffffffff","",0,4640,{{380449,4615,1,1,"Blacklash's Bindings","Use the Sign of the Earth on the Amethyst, Opal, and Diamond pillars in Lethlor Ravine. Place their runestones in the Seal of the Earth to free Blacklash and Hematus."},{380450,4645,1,1,"Chains of Hematus","Use the Sign of the Earth on the Amethyst, Opal, and Diamond pillars in Lethlor Ravine. Place their runestones in the Seal of the Earth to free Blacklash and Hematus."},{380451,4640,1,1,"Sign of the Earth",""}}},
    [793]={"Broken Alliances",3,"ffffffffffffffff","",0,4640,{{380736,4615,1,1,"Blacklash's Bindings","Use the Sign of the Earth on the Amethyst, Opal, and Diamond pillars in Lethlor Ravine. Place their runestones in the Seal of the Earth to free Blacklash and Hematus."},{380737,4645,1,1,"Chains of Hematus","Use the Sign of the Earth on the Amethyst, Opal, and Diamond pillars in Lethlor Ravine. Place their runestones in the Seal of the Earth to free Blacklash and Hematus."},{380738,4640,1,1,"Sign of the Earth",""}}},
    [992]={"Gadgetzan Water Survey",440,"ffffffffffffffff","",0,8584,{{381299,8585,1,1,"Tapped Dowsing Widget","Use the Untapped Dowsing Widget beside the pool at Sandsorrow Watch."}}},
    [1016]={"Elemental Bracers",331,"ffffffffffffffff","",0,5456,{{381063,5455,1,1,"Divined Scroll","Collect 5 Intact Elemental Bracers, then use the Divining Scroll to make the Divined Scroll."}}},
    [1858]={"The Shattered Hand",0,"0000000000000082","Horde",4,7209,{{381209,7295,1,1,"Tazan's Logbook","Get Tazan's Key from Gamon at the tavern, then use it on Tazan's Satchel to retrieve the logbook."}}},
    [2926]={"Gnogaine",133,"ffffffffffffffff","",0,9283,{{382266,9284,1,1,"Full Leaden Collection Phial","Use the Empty Leaden Collection Phial on an Irradiated Invader or Irradiated Pillager in Gnomeregan."}}},
    [3785]={"Morrowgrain Research",1657,"ffffffffffffffff","",0,11020,{{381627,11040,1,10,"Morrowgrain","Use the Evergreen Pouch with a packet of Tharlendis Seeds and 2 Un'Goro Soil to try to grow Morrowgrain."}}},
    [3786]={"Morrowgrain Research",1638,"ffffffffffffffff","",0,11020,{{381819,11040,1,10,"Morrowgrain","Use the Evergreen Pouch with a packet of Tharlendis Seeds and 2 Un'Goro Soil to try to grow Morrowgrain."}}},
    [4441]={"Felbound Ancients",361,"55155555b1354c4d","Alliance",0,11682,{{381937,5646,1,1,"Vial of Blessed Water","Use Eridan's Vial at the Temple of the Moon in Darnassus to collect blessed water."}}},
    [4962]={"Shard of a Felhound",0,"ffffffffffffffff","",9,12647,{{381911,12647,1,1,"Felhas Ruby",""},{381912,12648,1,1,"Imprisoned Felhound Spirit","In Desolace, weaken a felhound until it is nearly dead, then use the Felhas Ruby to capture its spirit."}}},
    [4963]={"Shard of an Infernal",0,"ffffffffffffffff","",9,12646,{{382302,12646,1,1,"Infus Emerald",""},{382303,12649,1,1,"Imprisoned Infernal Spirit","In Desolace, weaken an infernal until it is nearly dead, then use the Infus Emerald to capture its spirit."}}},
    [5801]={"Fire Plume Forged",440,"ffffffffffffffff","",0,14644,{{383766,14645,1,1,"Unfinished Skeleton Key","Bring 2 Thorium Bars to the lava lake atop Fire Plume Ridge. Use the Skeleton Key Mold there."}}},
    [5802]={"Fire Plume Forged",440,"ffffffffffffffff","",0,14644,{{383718,14645,1,1,"Unfinished Skeleton Key","Bring 2 Thorium Bars to the lava lake atop Fire Plume Ridge. Use the Skeleton Key Mold there."}}},
    [6022]={"To Kill With Purpose",139,"ffffffffffffffff","",0,15454,{{383927,15448,1,1,"Coagulated Rot","Collect 7 fresh Living Rot from the Scourge in Corin's Crossing within 10 minutes, then grind it with the Mortar and Pestle."}}},
    [6127]={"The Principal Source",0,"aa2aaaaa4e0ab3b2","Horde",11,15842,{{380443,15843,1,1,"Filled Dreadmist Peak Sampler","Use the Empty Dreadmist Peak Sampler at the pool on top of Dreadmist Peak, northwest of the Crossroads."}}},
    [6621]={"King of the Foulweald",331,"ffffffffffffffff","",0,16972,{{382592,16976,1,1,"Murgut's Totem","Plant Karang's Banner on the Foulweald Totem Mound and defend the banner. Defeat Chief Murgut when he appears."}}},
    [7603]={"Kroshius' Infernal Core",0,"ffffffffffffffff","",9,18626,{{383611,18625,1,1,"Kroshius' Infernal Core","Use Fel Fire on Kroshius' remains in Shatter Scar Vale, then defeat the reanimated infernal."}}},
    [7640]={"Exorcising Terrordale",0,"ffffffffffffffff","",2,18752,{{383786,14564,0,25,"Terrordale Spirit slain","Use the Exorcism Censer over green disturbances in Terrordale to bring out the spirits."},{383787,18752,1,1,"Exorcism Censer",""}}},
    [91548]={"Vek'zol",4,"aa2aaaaa4e0ab3b2","Horde",0,246778,{{462963,246780,1,1,"Heart of Vek'zol","Use the Sin'dorei Tome of Summoning at the Altar of Storms in the Blasted Lands to summon Vek'zol."}}},
    [91685]={"Ley of the Land",16,"aa2aaaaa4e0ab3b2","Horde",0,247238,{{463174,246938,1,1,"Tear of Mennar","Use the Mana-Siphoning Wand on the rift above Lake Mennar."}}},
    [92591]={"Final Death",616,"55155555b1354c4d","Alliance",0,274411,{{465179,268573,1,1,"Reanimator's Amulet","Use the Survivor's Torch on the Bone Pile in the ruins to draw out the Scourge Reanimator."}}},
    [92592]={"Final Death",616,"aa2aaaaa4e0ab3b2","Horde",0,274411,{{465180,268573,1,1,"Reanimator's Amulet","Use the Survivor's Torch on the Bone Pile in the ruins to draw out the Scourge Reanimator."}}},
    [92742]={"Testing the Wells",40,"55155555b1354c4d","Alliance",0,254545,{{465707,254546,1,1,"Jansen Stead Water Sample","Use the Well Water Sample Kit at the well on the Jansen Stead."},{465708,254547,1,1,"Molsen Farm Water Sample","Use the Well Water Sample Kit at the well on the Molsen Farm."},{465709,254545,1,1,"Well Water Sample Kit",""}}},
    [96105]={"King of the Wild Plains",16591,"aa2aaaaa4e0ab3b2","Horde",0,271779,{{477630,281052,1,1,"Ombassa's Hide","Use the Tallstrider Call on the hill south, where the lions dwell. Defeat Ombassa to collect the hide."},{472314,271779,1,1,"Tallstrider Call",""}}},
    [98216]={"Understanding Our Present",11,"55155555b1354c4d","Alliance",0,279996,{{477035,279993,1,1,"Titanic Keystone","Use the Goaz Stone near the Warder in the excavation to activate it before fighting for the Titanic Keystone."}}},
    [98310]={"Gleaning Our Future",11,"55155555b1354c4d","Alliance",0,280394,{{477338,280395,1,1,"Heart of Ados","Use the Goaz Stone near Ados at the Dragonmaw Gates by Grim Batol."},{477339,280396,1,1,"Heart of Modr","Use the Goaz Stone near Modr just outside Dun Modr."},{477340,280397,1,1,"Heart of Golm","Use the Goaz Stone near Golm beneath Grim Batol, east of Dun Algaz."},{477341,280398,1,1,"Heart of Neru","Use the Goaz Stone near Neru behind Direforge Hill, to the northeast."}}},
    [99258]={"Mana Mania",16651,"ffffffffffffffff","",0,286648,{{479767,276401,0,1,"Nascent Pylon Protector slain","Throw the Depleted Crystal Heart into an Unstable Mana Rift in Shen'dralas. Fight the resulting protector if one appears."}}},
}
local statuses={"ReadyForTurnIn","IsComplete","IsFailed","IsQuestDisabledForSession","IsQuestFlaggedCompleted"}
local function clear(v)
    return public(v,"nil") or public(v,"boolean") and not v or public(v,"number") and v==0
end
local function caption(text,r)
    if not public(text,"string") or #text>200 then return end
    local bad
    local s=text:gsub("|Hitem:(%d+)[^|]*|h%[([^]]+)%]|h",function(link,name)
        if r[3]~=1 or tonumber(link)~=r[2] then bad=true end
        return name
    end)
        :gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    if bad or s:find("[|%c]") then return end
    return cleanObjective(s),s
end
local function fits(o,r)
    if not public(o,"table") or not public(o.type,"string")
        or o.type~=(r[3]==1 and "item" or "monster") or not public(o.finished,"boolean") then return end
    for _,k in ipairs({"objectiveType","typeID","typeId"}) do
        if not public(o[k],"nil") and (not public(o[k],"number") or o[k]~=r[3]) then return end
    end
    if not nativeActionIdentity(o,fieldRecordFields,r[1]) or not nativeActionIdentity(o,fieldGenericSubject,r[2]) then return end
    local fam=r[3]==1 and fieldItemSubject or fieldNPCSubject
    if not nativeActionIdentity(o,fam,r[2]) then return end
    for _,family in ipairs(fieldTypedSubjects) do
        if family~=fam then for _,k in ipairs(family) do if not public(o[k],"nil") then return end end end
    end
    local cap,visible=caption(o.text,r)
    if not cap then return end
    local wanted=r[5]:lower()
    if cap~=wanted then
        local npc=r[3]==0 and killSubject(wanted)
        local seen=npc and (killSubject(cap) or cap)
        if not npc or seen~=npc and seen~=npc.."s" then return end
    end
    local have,need=o.numFulfilled,o.numRequired
    if not public(have,"number") or not public(need,"number")
        or need~=r[4] or have%1~=0 or have<0 or have>need or o.finished~=(have==need) then return end
    local a,b=visible:match("^%s*(%d+)%s*/%s*(%d+)[%s:]+")
    if not a then a,b=visible:match("(%d+)%s*/%s*(%d+)%)?%s*$") end
    if a and (tonumber(a)~=have or tonumber(b)~=need) then return end
    return true
end
-- Next recipe step only after a complete, exact bags-only snapshot for one
-- still-pending native result. Never grant readiness, start a route, or
-- change the existing quick-use action. Efficient Games b71346 (CC BY 4.0).
local ingredientNext={
    [1016]={"Alliance",{{5456,1},{12220,5}},"You have 5 Intact Elemental Bracers. Use the Divining Scroll to prepare the Divined Scroll."},
    [1858]={"Horde",{{7209,1},{7208,1}},"Tazan's Key and Satchel are in your bags. Open the Satchel with the key for the logbook."},
    [3785]={"Alliance",{{11020,1},{11022,1},{11018,2}},"The seeds and soil are in your bags. Try the Evergreen Pouch; it may grow something other than Morrowgrain."},
    [3786]={"Horde",{{11020,1},{11022,1},{11018,2}},"The seeds and soil are in your bags. Try the Evergreen Pouch; it may grow something other than Morrowgrain."},
    [5526]={"",{{18539,1},{18501,1}},"You have a Felvine Shard and the Reliquary of Purity. Seal the shard in the reliquary."},
    [5801]={"Alliance",{{14644,1},{12359,2}},"You have the mold and 2 Thorium Bars. Use the Skeleton Key Mold by the lava lake atop Fire Plume Ridge."},
    [5802]={"Horde",{{14644,1},{12359,2}},"You have the mold and 2 Thorium Bars. Use the Skeleton Key Mold by the lava lake atop Fire Plume Ridge."},
    [6022]={"Horde",{{15454,1},{15447,7}},"You have 7 Living Rot. Use the Mortar and Pestle before the rot expires."},
    [7509]={"",{{18488,1}},"The Heated Ancient Blade is in your bags. Use it on Onyxia's corpse after she falls, before it cools.",18488},
}
local function carriedRecipeCount(item)
    local amount=value(C_Item and C_Item.GetItemCount,item,false,false,false,false)
    if public(amount,"number") and amount>=0 and amount<2^53 and amount%1==0 then return amount end
end
local function nextIngredientStep(rule,qid,p,info,side,liveTool)
    if not rule or rule[1]~="" and rule[1]~=side or value(C_QuestLog.GetTitleForQuestID,qid)~=p[1] then return end
    local ready=value(C_QuestLog.ReadyForTurnIn,qid)
    if ready~=false and ready~=0 then return end
    for _,key in ipairs({"isHidden","isHeader"}) do
        local bit=info[key]
        if not public(bit,"nil") and (not public(bit,"boolean") or bit) then return end
    end
    local alternative=rule[4]
    if alternative then
        -- A transformed quest item may occupy the existing native slot. If
        -- there is no slot, don't choose between two possible carried phases.
        if liveTool and liveTool~=alternative or not liveTool and carriedRecipeCount(p[6])~=0 then return end
    end
    for _,required in ipairs(rule[2]) do
        local amount=carriedRecipeCount(required[1])
        if amount==nil or amount<required[2] then return end
    end
    -- The game can publish the bag update before the objective update. Do
    -- not ask the player to make an already-carried result a second time.
    local result=p[7][1]
    local amount=carriedRecipeCount(result[2])
    if amount==nil or amount>=result[4] then return end
    return rule[3]
end
function AT.GetRankQuestSuppliedToolMethods(qid,list)
    local p=pos(qid) and methods[qid]
    if not p or not english() or not public(list,"table") or #list~=#p[7] then return end
    local build,v=cohortClientBuild()
    if build~=71346 or v~="1.60.1" then return end
    local q=C_QuestLog
    if not q or value(q.IsOnQuest,qid)~=true then return end
    local def=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not def or def[9]~=p[1] or def[3]~=p[2] or def[5]~=p[3] then return end
    local ix=value(q.GetLogIndexForQuestID,qid)
    local info=pos(ix) and value(q.GetInfo,ix)
    if not public(info,"table") or not pos(info.questID) or info.questID~=qid
        or not public(info.title,"string") or info.title~=p[1] or not clear(info.isComplete) or not clear(info.isFailed) or not clear(info.isDisabled) then return end
    local side=value(UnitFactionGroup,"player")
    if side~="Alliance" and side~="Horde" or p[4]~="" and p[4]~=side then return end
    if p[3]~="ffffffffffffffff" then
        local ok,_,_,race=pcall(UnitRace,"player")
        if not ok or not pos(race) or value(AT.QuestCatalogRaceAllows,p[3],race,side=="Horde" and 2 or 1)~=true then return end
    end
    if p[5]>0 then
        local ok,_,_,class=pcall(UnitClass,"player")
        if not ok or not pos(class) or class~=p[5] then return end
    end
    for _,k in ipairs(statuses) do
        if not public(q[k],"nil") then
            if not public(q[k],"function") then return end
            local ok,flag=pcall(q[k],qid)
            if not ok or not clear(flag) then return end
        end
    end
    -- A changed native slot is accepted only for its one recorded,
    -- independently verified transformation, never as a new button.
    local ingredientRule=ingredientNext[qid]
    local liveTool
    if type(GetQuestLogSpecialItemInfo)=="function" then
        local ok,link=pcall(GetQuestLogSpecialItemInfo,ix)
        if not ok then return end
        if not public(link,"nil") then
            if not public(link,"string") then return end
            liveTool=tonumber(link:match("^item:(%d+)$") or link:match("|Hitem:(%d+)[:|]"))
            if not liveTool or liveTool~=p[6] and (not ingredientRule or liveTool~=ingredientRule[4]) then return end
        end
    end
    local hits,seen,lines={},{},{}
    for _,o in ipairs(list) do
        if not public(o,"table") or not nativeActionIdentity(o,{"questID","questId"},qid) then return end
        local found
        for i,r in ipairs(p[7]) do
            if fits(o,r) then
                if found or hits[i] then return end
                found=i
            end
        end
        if not found then return end
        hits[found]=true
        local method=p[7][found][6]
        if not o.finished and method~="" and not seen[method] then
            seen[method]=true;lines[#lines+1]=method
        end
    end
    for i=1,#p[7] do if not hits[i] then return end end
    if #lines>0 then
        local nextStep=nextIngredientStep(ingredientRule,qid,p,info,side,liveTool)
        if nextStep then return {nextStep} end
        -- Unproved or newly replaced slots keep the prior fail-closed result.
        if not liveTool or liveTool==p[6] then return lines end
    end
end
end
