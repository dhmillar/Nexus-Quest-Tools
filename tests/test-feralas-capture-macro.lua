local AT={}
for _,name in ipairs({"QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do
    assert(loadfile("NQT/"..name..".lua"))("NQT",AT)
end
function GetLocale()return "enUS" end
local data={
    {3123,9594,2927,"Vicious Owlbeast"},{3124,9595,5300,"Frayfeather Hippogryph"},
    {3125,9596,5276,"Sprite Dragon"},{3126,9593,7584,"Wandering Forest Walker"},
    {3127,9597,5357,"Land Walker"},
}
for _,r in ipairs(data) do
    local q,item,actor,name=unpack(r)
    local names,targets=AT.GetQuestCaptureCombatSources(q,item)
    assert(names and targets[name]==actor)
    print(q,item,name,AT.GetQuestMobDisplayID(name,true,q,nil,actor))
    assert(not AT.GetQuestCaptureCombatSources(q,item+100000))
    assert(not AT.GetQuestCaptureCombatSources(q+100000,item))
end
local _,both=AT.GetQuestCaptureCombatSources(3127,9597)
assert(both["Cliff Giant"]==5358)
function GetLocale()return "frFR" end
assert(not AT.GetQuestCaptureCombatSources(3127,9597),"never configure an untranslated target")
print("PASS exact Feralas Muisek living targets; quest/item scoping and language guards")
