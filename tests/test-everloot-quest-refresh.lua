local AT={db={rankQuestLegacyDropRates=false}}
function IsInGroup()return false end
function GetLocale()return "enUS" end
for _,name in ipairs({"ForeverQuestFacts","LevelGuideData","QuestMobData","EverlootDrops",
    "ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
    assert(loadfile("NQT/"..name..".lua"))("NQT",AT)
end
local expected={ {577,4104,"25%","Snapjaw Crocolisk"}, {1110,5798,"100%"}, {94975,267091,"32%"}, {666,4492,"100%"}, {94881,266425,"43%"}, {94925,266888,"23%"}, {95984,271778,"12%","Roving Tallstrider"}, {96063,272004,"100%"} }
for _,f in ipairs(expected) do
    local q,item,pct,npc=unpack(f)
    assert(AT.GetRankQuestDropRateSuffix(q,item):find(pct,1,true),"expected newly covered quest item "..q..":"..item)
    if npc then
        local names=AT.GetQuestDropMobNames(item,q)
        assert(table.concat(names,";"):find(npc,1,true),"named corpse link follows actual source ID")
    end
end
local pack=AT.ObservedQuestDrops
assert(pack.dates[#pack.dates]=="2026-11-28 21:21 UTC")
local measured,items,tuples=0,0,0
for _,sources in pairs(pack.items) do
    items=items+1
    for _,r in ipairs(sources) do
        tuples=tuples+1
        if r[5]==#pack.dates then
            measured=measured+1
            assert(r[2]>=2 and r[3]>=12 and r[2]<=r[3] and r[4]>=3 and r[4]<=r[3])
        end
    end
end
assert(items==1188 and tuples==2131 and measured==68)
local before=AT.GetRankQuestDropRateSuffix(577,4104)
AT.ObservedQuestDrops={items={}}
assert(AT.GetRankQuestDropRateSuffix(577,4104)~=before,"fresh observed fallback, not a hardcoded Classic number")
assert(AT.GetRankQuestDropRateSuffix(577,9999999)=="","unknown remains unknown")
print("PASS new exact Forever loot observations, Rank Quest rate and corpse resolution, object witnesses, no guessed percentage")
