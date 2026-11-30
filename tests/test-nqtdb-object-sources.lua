local AT={db={rankQuestLegacyDropRates=false}}
local locale="enUS"
function GetLocale()return locale end
function IsInGroup()return false end
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","NQTDB","QuestMobs","QuestHUD"}) do
    assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
local n=0
for q,items in pairs(AT.NQTDB.NamedObjectPickups) do
    assert(AT.ForeverLevelGuideQuests[q] and AT.ForeverQuestFacts[q])
    for item,links in pairs(items) do
        local relevant
        local facts=AT.ForeverQuestFacts[q]
        for k=3,#facts do if facts[k][1]==item then relevant=true end end
        assert(relevant and #links>=1)
        local name,id=AT.GetQuestLootObjectName(q,item)
        local same=true
        for _,link in ipairs(links) do same=same and link[2]==links[1][2] end
        if q==97538 and item==278201 then
            -- The exact alternatives are separately required by the focused fixture.
            -- Older verified builds omitted them when their names differed.
            assert(not same and #links==2 and links[1][1]==667362 and links[2][1]==667364)
            assert(name==nil or name=="Mirkweed or Dried Mirkweed Pile")
        else
            assert(name==(same and links[1][2] or nil))
        end
        assert(id==(#links==1 and links[1][1] or nil))
        assert(AT.GetRankQuestDropRateSuffix(q,item)=="","thin source never manufactures a rate")
        n=n+1
    end
end
local ashes,remains=AT.GetQuestLootObjectName(92335,253239)
assert(ashes=="Azgalor's Remains" and remains==650227)
assert(not AT.GetQuestLootObjectName(92334,253239))
assert(not AT.GetQuestLootObjectName(92335,253240))
assert(AT.GetRankQuestDropRateSuffix(92335,253239)=="","single-object witness cannot imply a rate")
local name,id=AT.GetQuestLootObjectName(95775,270308)
assert(name=="The First Tablet of I'lalai" and id==642943)
assert(not AT.GetQuestLootObjectName(95776,270308))
assert(not AT.GetQuestLootObjectName(95775,270312) and not AT.GetQuestLootObjectName(95775,"270308"))
assert(AT.GetQuestLootObjectName(4402,11583)=="Cactus Apple")
assert(AT.GetQuestLootObjectName(2978,9370)=="Gordunni Scroll")
local sharedName,sharedID=AT.GetQuestLootObjectName(17,8047)
assert(sharedName=="Magenta Cap Clusters" and sharedID==nil)
locale="deDE"
assert(not AT.GetQuestLootObjectName(95775,270308))
assert(n>=126 and AT.NQTDB.NamedObjectPickups[98283]==nil)
print(("PASS %d exact game-object loot source hints; no rates, locales and IDs"):format(n))
