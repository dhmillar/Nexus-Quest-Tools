local AT={}
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","NQTDB","QuestMobs"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",AT) end
local fallback=io.open("NQT/ClassicQuestMobReferences.lua","r")
if fallback then fallback:close(); assert(loadfile("NQT/ClassicQuestMobReferences.lua"))("NQT",AT) end
function GetLocale() return "enUS" end
local rows=assert(io.open(arg and arg[1] or "mob-coverage.tsv","w"))
local qc,kill,collect,kn,kp,cn,cp=0,0,0,0,0,0,0
local mobData=AT.QuestMobData
local visited={}
local function item(q,i)
    local key=q..":"..i
    if visited[key] then return end
    visited[key]=true
    collect=collect+1
    local captures,captureIDs=AT.GetQuestCaptureCombatSources(q,i)
    local names=captures or AT.GetQuestDropMobNames(i,q)
    local hasPortrait=false
    for _,name in ipairs(names or {}) do
        local model=AT.GetQuestMobDisplayID(name,true,q,captures and nil or i,captureIDs and captureIDs[name])
        if model then hasPortrait=true;break end
    end
    local named=names and #names>0
    if named then cn=cn+1 end
    if hasPortrait then cp=cp+1 end
    rows:write(string.format("item\t%d\t%d\t%d\t%d\n",q,i,named and 1 or 0,hasPortrait and 1 or 0))
end
for q,quest in pairs(AT.ForeverLevelGuideQuests) do
    qc=qc+1
    local killed={}
    for _,ob in ipairs(quest[10] or {}) do
        local kind,id=unpack(ob)
        if kind==1 and type(id)=="number" and id>0 and not killed[id] then
            killed[id]=true
            kill=kill+1
            local mob=mobData.creatures[id] or (AT.NQTDB.CreaturePortraitVariants and AT.NQTDB.CreaturePortraitVariants[id]) or (AT.ClassicQuestCreatureProfiles and AT.ClassicQuestCreatureProfiles[id])
            local name,resolved
            if mob and mob[1] then name,resolved=AT.GetQuestKillMobName(q,{type="monster",npcID=id},mob[1].." slain: 0/1")
            else name,resolved=AT.GetQuestKillMobName(q,{type="monster",npcID=id},"Kill target: 0/1") end
            local model=name and AT.GetQuestMobDisplayID(name,true,q,nil,resolved)
            if name then kn=kn+1 end
            if model then kp=kp+1 end
            rows:write(string.format("kill\t%d\t%d\t%d\t%d\n",q,id,name and 1 or 0,model and 1 or 0))
        elseif kind==2 and type(id)=="number" and id>0 then item(q,id) end
    end
end
for q,r in pairs(AT.ForeverQuestFacts) do for n=3,#r do item(q,r[n][1]) end end
rows:close()
print(string.format("quests=%d kill_pairs=%d with_name=%d with_portrait=%d collect_pairs=%d with_name=%d with_portrait=%d",qc,kill,kn,kp,collect,cn,cp))

-- Optional second argument: pinned client-cache objective labels exported with
-- tools/export-current-combat-objectives.cjs. Keep these separate from the
-- synthetic canonical-name audit above: that audit cannot detect proxy credit.
if arg and arg[2] then
    local source=assert(io.open(arg[2],"r"))
    local cases,called,portraits,proxy,nonCombat,missing=0,0,0,0,0,0
    for line in source:lines() do
        local q,oid,credit,label=line:match("^(%d+)\t(%d+)\t(%d+)\t([^\r\n]+)")
        assert(label,"invalid current objective record")
        q,oid,credit=tonumber(q),tonumber(oid),tonumber(credit)
        if AT.ForeverLevelGuideQuests[q] then
            local objective={type="monster",objectiveID=oid,npcID=credit}
            local names,ids=AT.GetQuestCombatSources(q,objective,label)
            local direct,directID
            if not names then direct,directID=AT.GetQuestKillMobName(q,objective,label) end
            cases=cases+1
            local hasPortrait=false
            if names then
                proxy=proxy+1
                for _,name in ipairs(names) do
                    if AT.GetQuestMobDisplayID(name,true,q,nil,ids[name]) then hasPortrait=true end
                end
            elseif direct then hasPortrait=AT.GetQuestMobDisplayID(direct,true,q,nil,directID)~=nil end
            if names or direct then
                called=called+1
                if hasPortrait then portraits=portraits+1 end
            elseif AT.GetQuestObjectiveNPC(q,objective,label) then nonCombat=nonCombat+1
            else missing=missing+1 end
        end
    end
    source:close()
    print(string.format("current_labeled_counters=%d macro_targets=%d portraits=%d verified_proxy_rows=%d known_interactions=%d unclassified=%d",
        cases,called,portraits,proxy,nonCombat,missing))
end

