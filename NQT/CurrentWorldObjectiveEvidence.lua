-- Current Forever 1.60.1.71619 exact public quest objective/creature identity lane.
-- Data from Efficient Games (https://efficient.games), CC BY 4.0.
-- Pin ced12408f51b219f3a26536b97b88e49bf97fe59; see CurrentWorldObjectiveEvidence-SOURCES.md.
-- Separate from archived cohort; no spawn, drop chance, observed kill or routing assertion.
local _,AT=...
local records={
 [1690]={title="Wastewander Justice",map=1446,area=440,min=40,level=43,mask="ffffffffffffffff",side="",objectives={
  {id=381803,kind="monster",typeId=0,subject=5618,need=10,storage=0,label="Wastewander Bandit",aliases={"Wastewander Bandits"},actors={{5618,"Wastewander Bandit"}}},
  {id=381804,kind="monster",typeId=0,subject=5616,need=10,storage=1},
 }},
 [2877]={title="Skulk Rock Clean-up",map=1425,area=47,min=40,level=48,mask="ffffffffffffffff",side="Alliance",objectives={
  {id=382043,kind="monster",typeId=0,subject=2655,need=10,storage=0,label="Green Sludge",aliases={"Green Sludges"},actors={{2655,"Green Sludge"}}},
  {id=382044,kind="monster",typeId=0,subject=2656,need=10,storage=1,label="Jade Ooze",aliases={"Jade Oozes"},actors={{2656,"Jade Ooze"}}},
 }},
 [4421]={title="The Corruption of the Jadefire",map=1448,area=361,min=49,level=54,mask="55155555b1354c4d",side="Alliance",objectives={
  {id=382080,kind="monster",typeId=0,subject=7109,need=11,storage=0,label="Jadefire Felsworn",aliases={"Jadefire Felsworns"},actors={{7109,"Jadefire Felsworn"}}},
  {id=382081,kind="monster",typeId=0,subject=7110,need=9,storage=1,label="Jadefire Shadowstalker",aliases={"Jadefire Shadowstalkers"},actors={{7110,"Jadefire Shadowstalker"}}},
  {id=382082,kind="monster",typeId=0,subject=7106,need=9,storage=2,label="Jadefire Rogue",aliases={"Jadefire Rogues"},actors={{7106,"Jadefire Rogue"}}},
  {id=382083,kind="monster",typeId=0,subject=9454,need=1,storage=3,label="Xavathras",actors={{9454,"Xavathras"}}},
 }},
 [5155]={title="Forces of Jaedenar",map=1448,area=361,min=48,level=51,mask="ffffffffffffffff",side="",objectives={
  {id=382595,kind="monster",typeId=0,subject=7125,need=4,storage=0,label="Jaedenar Hound",aliases={"Jaedenar Hounds"},actors={{7125,"Jaedenar Hound"}}},
  {id=382596,kind="monster",typeId=0,subject=7113,need=4,storage=1,label="Jaedenar Guardian",actors={{7113,"Jaedenar Guardian"}}},
  {id=382597,kind="monster",typeId=0,subject=7115,need=6,storage=2,label="Jaedenar Adept",aliases={"Jaedenar Adepts"},actors={{7115,"Jaedenar Adept"}}},
  {id=382598,kind="monster",typeId=0,subject=7112,need=6,storage=3,label="Jaedenar Cultist",aliases={"Jaedenar Cultists"},actors={{7112,"Jaedenar Cultist"}}},
 }},
 [5156]={title="Verifying the Corruption",map=1448,area=361,min=48,level=54,mask="ffffffffffffffff",side="",objectives={
  {id=382612,kind="monster",typeId=0,subject=9878,need=2,storage=0,label="Entropic Beast",aliases={"Entropic Beasts"},actors={{9878,"Entropic Beast"}}},
  {id=382613,kind="monster",typeId=0,subject=9879,need=2,storage=1,label="Entropic Horror",aliases={"Entropic Horrors"},actors={{9879,"Entropic Horror"}}},
  {id=385517,kind="areaTrigger",typeId=10,subject=2206,need=1,storage=2},
 }},
 [5863]={title="The Dunemaul Compound",map=1446,area=440,min=44,level=49,mask="ffffffffffffffff",side="",objectives={
  {id=383579,kind="monster",typeId=0,subject=5474,need=10,storage=0},
  {id=383580,kind="monster",typeId=0,subject=5472,need=10,storage=1,label="Dunemaul Enforcer",aliases={"Dunemaul Enforcers"},actors={{5472,"Dunemaul Enforcer"}}},
  {id=383581,kind="monster",typeId=0,subject=12046,need=1,storage=2},
 }},
 [7828]={title="Stalking the Stalkers",map=1425,area=47,min=44,level=48,mask="ffffffffffffffff",side="Horde",objectives={
  {id=384060,kind="monster",typeId=0,subject=2926,need=15,storage=0,label="Silvermane Stalker",aliases={"Silvermane Stalkers"},actors={{2926,"Silvermane Stalker"}}},
  {id=384061,kind="monster",typeId=0,subject=2925,need=15,storage=1},
 }},
 [7829]={title="Hunt the Savages",map=1425,area=47,min=44,level=48,mask="ffffffffffffffff",side="Horde",objectives={
  {id=384309,kind="monster",typeId=0,subject=2929,need=20,storage=0,label="Savage Owlbeast",aliases={"Savage Owlbeasts"},actors={{2929,"Savage Owlbeast"}}},
 }},
 [7844]={title="Cannibalistic Cousins",map=1425,area=47,min=44,level=48,mask="ffffffffffffffff",side="Horde",objectives={
  {id=383891,kind="monster",typeId=0,subject=4466,need=30,storage=0,label="Vilebranch Scalper",aliases={"Vilebranch Scalpers"},actors={{4466,"Vilebranch Scalper"}}},
  {id=383892,kind="monster",typeId=0,subject=4467,need=15,storage=1},
 }},
 [8460]={title="Timbermaw Ally",map=1448,area=361,min=45,level=48,mask="ffffffffffffffff",side="",objectives={
  {id=384028,kind="monster",typeId=0,subject=7153,need=6,storage=0,label="Deadwood Warrior",aliases={"Deadwood Warriors"},actors={{7153,"Deadwood Warrior"}}},
  {id=384029,kind="monster",typeId=0,subject=7155,need=6,storage=1,label="Deadwood Pathfinder",aliases={"Deadwood Pathfinders"},actors={{7155,"Deadwood Pathfinder"}}},
  {id=384030,kind="monster",typeId=0,subject=7154,need=6,storage=2,label="Deadwood Gardener",aliases={"Deadwood Gardeners"},actors={{7154,"Deadwood Gardener"}}},
 }},
 [92449]={title="Blight No More",map=2482,area=616,min=54,level=58,mask="55155555b1354c4d",side="Alliance",objectives={
  {id=472778,kind="monster",typeId=0,subject=249247,need=3,storage=0,label="Forgotten Soldier",aliases={"Forgotten Soldiers"},actors={{249247,"Forgotten Soldier"}}},
  {id=472459,kind="monster",typeId=0,subject=249228,need=12,storage=4,label="Fleshflay Ravener",aliases={"Fleshflay Raveners"},actors={{249228,"Fleshflay Ravener"}}},
 }},
 [92833]={title="Ve'han's Fall",map=2482,area=616,min=54,level=60,mask="ffffffffffffffff",side="",objectives={
  {id=470343,kind="monster",typeId=0,subject=260674,need=1,storage=5,label="Ve'han Talongrasp",actors={{260674,"Ve'han Talongrasp"}}},
 }},
 [93422]={title="Blackthorne Blackout",map=2482,area=616,min=54,level=60,mask="ffffffffffffffff",side="",objectives={
  {id=472776,kind="monster",typeId=0,subject=264508,need=1,storage=0,label="Blackthorne Courier",actors={{264508,"Blackthorne Courier"}}},
  {id=472777,kind="item",typeId=1,subject=273772,need=1,storage=1,label="Blackthorne Intelligence",actors={{264508,"Blackthorne Courier"}}},
 }},
 [93584]={title="Cult Closure",map=2482,area=616,min=56,level=60,mask="ffffffffffffffff",side="",objectives={
  {id=470403,kind="monster",typeId=0,subject=249551,need=10,storage=0,label="Blackthorne Cultist",actors={{249551,"Blackthorne Cultist"}}},
  {id=472977,kind="monster",typeId=0,subject=264570,need=10,storage=1,label="Blackthorne Adept",aliases={"Blackthorne Adepts"},actors={{264570,"Blackthorne Adept"}}},
 }},
 [93759]={title="The Bounty of Nature",map=2482,area=616,min=54,level=56,mask="ffffffffffffffff",side="",objectives={
  {id=467337,kind="item",typeId=1,subject=251641,need=2,storage=2,label="Hyjal Venison Cut",aliases={"Hyjal Venison Cuts"},actors={{248041,"Hyjal Stag"}}},
  {id=467338,kind="item",typeId=1,subject=267289,need=6,storage=3},
 }},
 [93826]={title="Deal Dread to Deadwood",map=2482,area=616,min=54,level=57,mask="ffffffffffffffff",side="",objectives={
  {id=467536,kind="monster",typeId=0,subject=252116,need=8,storage=2,label="Deadwood Totemic",aliases={"Deadwood Totemics"},actors={{252116,"Deadwood Totemic"}}},
  {id=469614,kind="monster",typeId=0,subject=252096,need=8,storage=0,label="Deadwood Fel-Tender",aliases={"Deadwood Fel-Tenders"},actors={{252096,"Deadwood Fel-Tender"}}},
 }},
 [93832]={title="Shatter the Stonewatchers",map=2482,area=616,min=54,level=58,mask="ffffffffffffffff",side="",objectives={
  {id=467554,kind="monster",typeId=0,subject=249237,need=6,storage=0,label="Eternal Sentry",actors={{249237,"Eternal Sentry"}}},
 }},
 [95026]={title="Blight No More",map=2482,area=616,min=54,level=58,mask="aa2aaaaa4e0ab3b2",side="Horde",objectives={
  {id=472793,kind="monster",typeId=0,subject=249247,need=3,storage=0,label="Forgotten Soldier",aliases={"Forgotten Soldiers"},actors={{249247,"Forgotten Soldier"}}},
  {id=472465,kind="monster",typeId=0,subject=249228,need=12,storage=2,label="Fleshflay Ravener",aliases={"Fleshflay Raveners"},actors={{249228,"Fleshflay Ravener"}}},
 }},
 [95318]={title="Taste of Ash",map=2482,area=616,min=54,level=57,mask="ffffffffffffffff",side="",objectives={
  {id=470268,kind="monster",typeId=0,subject=260422,need=12,storage=0,label="Ashen Acolyte",aliases={"Ashen Acolytes"},actors={{260422,"Ashen Acolyte"}}},
 }},
 [95379]={title="A Revenge So Sweet",map=2482,area=616,min=54,level=58,mask="ffffffffffffffff",side="",objectives={
  {id=470467,kind="monster",typeId=0,subject=260440,need=1,storage=0,label="Brashann Grimdark",actors={{260440,"Brashann Grimdark"}}},
 }},
 [95793]={title="Stemming the Demon Tide",map=2482,area=616,min=54,level=59,mask="ffffffffffffffff",side="",objectives={
  {id=471579,kind="monster",typeId=0,subject=249229,need=12,storage=2,label="Felguard Sentinel",aliases={"Felguard Sentinels"},actors={{249229,"Felguard Sentinel"}}},
 }},
}

local maps={}
for _,r in pairs(records)do maps[r.map]=true end
local function ordinary(v)return type(issecretvalue)~="function" or not issecretvalue(v) end
local function typed(v,k)return ordinary(v) and type(v)==k end
local function read(fn,...)
    if not typed(fn,"function") then return end
    local ok,v=pcall(fn,...)
    if ok and ordinary(v) then return v end
end
local function field(t,k)
    if not typed(t,"table") then return false end
    local ok,v=pcall(function()return t[k]end)
    if not ok or not ordinary(v) then return false end
    return true,v
end
local function integer(v)
    return typed(v,"number") and v>=0 and v<1000000000 and v%1==0
end
local function exactBuild()
    if not typed(GetBuildInfo,"function") then return false end
    local ok,v,b=pcall(GetBuildInfo)
    return ok and typed(v,"string") and v=="1.60.1" and ordinary(b)
        and (type(b)=="number" or type(b)=="string") and tonumber(b)==71619
end
local function english()
    local l=read(GetLocale)
    return l=="enUS" or l=="enGB"
end
function AT.IsCurrentWorldObjectiveMap(map)
    return integer(map) and maps[map]==true and exactBuild() and english()
        and read(IsInInstance)==false
end
function AT.IsCurrentWorldObjectiveQuest(qid,map)
    local r=integer(qid) and records[qid]
    return r and integer(map) and r.map==map and exactBuild() or false
end
local function guideRow(qid,r)
    local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[qid]
    if not typed(d,"table") then return false end
    for key,expected in pairs({[1]=r.min,[2]=r.level,[3]=r.area,[5]=r.mask,[9]=r.title})do
        local ok,v=field(d,key);if not ok or v~=expected then return false end
    end
    local ok,sourceRows=field(d,10)
    if not ok or not typed(sourceRows,"table") then return false end
    for _,o in ipairs(r.objectives)do
        if o.actors then
            local count=0;local kind=o.kind=="monster" and 1 or 2
            for _,row in ipairs(sourceRows)do
                local a,k=field(row,1);local b,id=field(row,2);local c,n=field(row,3)
                if not a or not b or not c then return false end
                if k==kind and id==o.subject and n==o.need then count=count+1 end
            end
            if count~=1 then return false end
        end
    end
    return true
end
local function allowed(r)
    local side=read(UnitFactionGroup,"player")
    if side~="Alliance" and side~="Horde" or r.side~="" and side~=r.side then return false end
    if r.mask=="ffffffffffffffff" then return true end
    if not typed(UnitRace,"function") then return false end
    local ok,_,_,race=pcall(UnitRace,"player")
    return ok and integer(race) and (race>=1 and race<=64 or race==95 or race==96) and read(AT.QuestCatalogRaceAllows,r.mask,race,side=="Alliance" and 1 or 2)==true
end
local objectiveFields={"objectiveID","objectiveId"}
local storageFields={"storageIndex","objectiveStorageIndex"}
local subjectFields={"objectID","objectId","itemID","itemId","npcID","npcId","creatureID","creatureId","monsterID","monsterId","gameObjectID","gameObjectId","worldObjectID","worldObjectId","areaTriggerID","areaTriggerId"}
local function typedReceipt(o,r)
    local expected,explicit
    for _,key in ipairs(objectiveFields)do
        local ok,v=field(o,key)
        if not ok then return false end
        if v~=nil then
            if not integer(v) then return false end
            local found
            for _,candidate in ipairs(r.objectives)do if candidate.id==v then found=candidate;break end end
            if not found or expected and expected~=found then return false end
            expected=found;explicit=true
        end
    end
    for _,key in ipairs(storageFields)do
        local ok,v=field(o,key)
        if not ok then return false end
        if v~=nil then
            if not integer(v) then return false end
            local found
            for _,candidate in ipairs(r.objectives)do if candidate.storage==v then found=candidate;break end end
            if not found or expected and expected~=found then return false end
            expected=found
        end
    end
    return true,expected,explicit
end
local function subjectReceipt(o,r,explicit)
    for i,key in ipairs(subjectFields)do
        local ok,v=field(o,key)
        if not ok then return false end
        if v~=nil then
            local kindOK=i<=2 or i<=4 and r.kind=="item" or i>=5 and i<=10 and r.kind=="monster"
                or i>=11 and i<=14 and r.kind=="gameObject" or i>=15 and r.kind=="areaTrigger"
            if not kindOK or not integer(v) or v~=r.subject then return false end
            explicit=true
        end
    end
    for _,key in ipairs({"objectiveType","typeID","typeId"})do
        local ok,v=field(o,key)
        if not ok or v~=nil and (not integer(v) or v~=r.typeId) then return false end
    end
    return true,explicit
end
local function caption(text,r,have)
    if not typed(text,"string") or #text<1 or #text>240 or text:find("[%c]") then return false end
    local bad=false
    text=text:gsub("|Hitem:(%d+)[^|]*|h%[([^]|]+)%]|h",function(id,label)
        if r.kind~="item" or tonumber(id)~=r.subject then bad=true end
        return label
    end):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    if bad or text:find("|",1,true) then return false end
    local a,b,body=text:match("^%s*(%d+)%s*/%s*(%d+)%s*[:%-]?%s*(.-)%s*$")
    if not a then body,a,b=text:match("^%s*(.-)%s*[:%-]?%s*%((%d+)%s*/%s*(%d+)%)%s*$") end
    if not a then body,a,b=text:match("^%s*(.-)%s*[:%-]?%s*(%d+)%s*/%s*(%d+)%s*$") end
    if a and (tonumber(a)~=have or tonumber(b)~=r.need) then return false end
    body=(body or text):match("^%s*(.-)%s*$"):lower()
    if r.kind=="monster" then
        body=body:gsub("^kill%s+",""):gsub("%s+slain$",""):gsub("%s+killed$",""):gsub("%s+defeated$","")
    end
    local match=r.label and body==r.label:lower()
    if not match then
        for _,alias in ipairs(r.aliases or {})do if body==alias:lower() then match=true;break end end
    end
    return true,match==true
end

-- Returns bounded display-only rows from an exact ordinary native held
-- quest snapshot. Current native QuestObjectiveInfo documents typed text,
-- count and finished fields, not mandatory subject IDs; therefore a native
-- ID if present must agree, otherwise exact sequence+caption+count is owed.
function AT.GetCurrentWorldObjectiveTooltipRows(qid,q,list,map)
    local r=integer(qid) and records[qid]
    if not r or not integer(map) or r.map~=map or not AT.IsCurrentWorldObjectiveMap(map)
        or read(C_Map and C_Map.GetBestMapForUnit,"player")~=map or not allowed(r)
        or not guideRow(qid,r) or not typed(q,"table") or not typed(list,"table")
        or #list~=#r.objectives then return end
    local Q=C_QuestLog
    if not Q or read(Q.IsOnQuest,qid)~=true or read(Q.IsFailed,qid)~=false
        or read(Q.IsQuestDisabledForSession,qid)~=false or read(Q.ReadyForTurnIn,qid)~=false
        or read(Q.IsComplete,qid)~=false then return end
    for key,expected in pairs({questID=qid,title=r.title,isHeader=false,isHidden=false})do
        local ok,v=field(q,key);if not ok or v~=expected then return end
    end
    local ok,complete=field(q,"isComplete")
    if not ok or complete~=nil and complete~=false and complete~=0 then return end
    local seen,result={},{}
    for i=1,#r.objectives do
        local o=list[i]
        if not typed(o,"table") then return end
        local kindOK,kind=field(o,"type")
        local haveOK,have=field(o,"numFulfilled")
        local needOK,need=field(o,"numRequired")
        local finishOK,finished=field(o,"finished")
        local textOK,text=field(o,"text")
        if not kindOK or not typed(kind,"string") or not haveOK or not needOK or not finishOK
            or not integer(have) or not integer(need) or have>need or not typed(finished,"boolean")
            or not textOK or not typed(text,"string") then return end
        if kind=="kill" then kind="monster"
        elseif kind=="event" then
            local eventOK,eventType=field(o,"objectiveType")
            if eventOK and eventType==10 then kind="areaTrigger" end
        end
        local ok,expected,explicit=typedReceipt(o,r)
        if not ok then return end
        if not expected then
            -- Stock documents ID-less objective rows. Exact unique current
            -- caption+typed count can resolve a reordered native list; an
            -- unrelated/unselected row must still match its source sequence.
            for _,candidate in ipairs(r.objectives)do
                if candidate.actors and candidate.kind==kind and candidate.need==need then
                    local valid,match=caption(text,candidate,have)
                    if valid and match then
                        if expected then return end
                        expected=candidate
                    end
                end
            end
            expected=expected or r.objectives[i]
        end
        if seen[expected] or kind~=expected.kind or need~=expected.need then return end
        seen[expected]=true
        ok,explicit=subjectReceipt(o,expected,explicit)
        if not ok then return end
        if expected.actors then
            local valid,match=caption(text,expected,have)
            if not valid or not match then return end
            if not finished and have<need then
                local prefix=expected.kind=="monster" and "Quest objective: " or "Quest item association: "
                local line=("%s%s · %s: %d/%d"):format(prefix,r.title,expected.label,have,need)
                for _,actor in ipairs(expected.actors)do
                    result[#result+1]={actor=actor[1],name=actor[2],line=line}
                end
            end
        end
    end
    return result
end
