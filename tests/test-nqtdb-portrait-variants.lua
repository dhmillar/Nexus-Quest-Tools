local AT={}
function GetLocale()return "enUS" end
for _,f in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","NQTDB","QuestMobs"}) do
    assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
for _,x in ipairs({
    {8320,11881,"Twilight Geolord",11819},
    {86585,269185,"Headsplitter",160},
    {92894,253446,"Haggard Bones",11398},
    {93062,253446,"Haggard Bones",11398},
    {92893,253431,"Gelkis Captive",9420},
    {5155,7113,"Jaedenar Guardian",6399},
    {8424,6006,"Shadowsworn Adept",6770},
    {95108,259876,"Deadwood Death Mystic",1010},
    {96897,275437,"Dark Enforcer",10391},
    {96261,264082,"Broodmother Valraxx",118566},
}) do
    local q,n,name,display=unpack(x)
    local resolved,npc=AT.GetQuestKillMobName(q,{type="monster",npcID=n},name.." slain: 0/1")
    assert(resolved==name and npc==n)
    assert(AT.GetQuestMobDisplayID(resolved,true,q,nil,npc)==display,name)
    assert(not AT.GetQuestMobDisplayID("Different Creature",true,q,nil,npc))
    local bare,bareID=AT.GetQuestKillMobName(q,{type="monster"},name..": 0/1")
    assert(bare==name and bareID==n,"cold bare live objective for "..name)
    assert(not AT.GetQuestKillMobName(0,{type="monster"},name..": 0/1"))
end
do
    local q,a,b=987654,990001,990002
    AT.ForeverLevelGuideQuests[q]={[10]={{1,a,1},{1,b,1}}}
    AT.QuestMobData.creatures[a]={"Twin Watcher",20,20,"normal",901}
    AT.QuestMobData.creatures[b]={"Twin Watcher",20,20,"normal",902}
    local name,id=AT.GetQuestKillMobName(q,{type="monster"},"Twin Watcher: 0/1")
    assert(name=="Twin Watcher" and id==nil,"same-name targets keep their label but not an arbitrary identity")
    assert(not AT.GetQuestMobDisplayID(name,true,q),"do not choose an arbitrary same-name model")
    assert(not AT.GetQuestKillMobName(q,{type="monster"},"Speak to Twin Watcher: 0/1"))
end
assert(not AT.NQTDB.CreaturePortraitVariants[263806],"never fill a hidden kill-credit unit")
local count,missingFromBase,knownObjectives=0,0,{}
for _,quest in pairs(AT.ForeverLevelGuideQuests) do
    for _,o in ipairs(quest[10]) do if o[1]==1 then knownObjectives[o[2]]=true end end
end
for _,objectives in pairs(AT.NQTDB.ExactInteractionObjectives) do
    for _,o in ipairs(objectives) do knownObjectives[o[2]]=true end
end
assert(AT.GetQuestMobProfile("Headsplitter").name=="Headsplitter","variants-only names resolve without a target")
assert(AT.GetQuestMobDisplayID("Headsplitter",true)==160)
for id,r in pairs(AT.NQTDB.CreaturePortraitVariants) do
    local base=AT.QuestMobData.creatures[id]
    if base then
        assert(base[1]==r[1] and (not base[5] or base[5]==0),"no existing model override")
    else
        assert(knownObjectives[id],"new names need an exact objective NPC ID")
        missingFromBase=missingFromBase+1
    end
    assert(r[2]>0 and r[2]~=11686 and r[2]~=1126 and r[2]~=52318)
    count=count+1
end
assert(count==816 and missingFromBase==15)
print("PASS native Forever portrait representatives and singleton zero-weight profiles use the exact creature; placeholders filtered")
