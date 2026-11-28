local AT={}
function GetLocale() return "enUS" end
for _,f in ipairs({"LevelGuideData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do
    assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
assert(loadfile("NQT/QuestMobData.lua"))("NQT",AT)
local q,n=81924,221933
local label="Moonkin Avatar slain: 0/1"
local name,id=AT.GetQuestKillMobName(q,{type="monster",npcID=n},label)
assert(name=="Moonkin Avatar" and id==n)
assert(AT.GetQuestKillMobName(q,{type="monster"},"Moonkin Avatar: 0/1")=="Moonkin Avatar")
assert(not AT.GetQuestKillMobName(q,{type="monster",npcID=221935},label))
assert(not AT.GetQuestMobDisplayID(name,true,q,nil,n),"do not borrow a model")
local profile=AT.GetQuestMobProfile(name)
assert(profile and profile.minLevel==50 and profile.maxLevel==50)
assert(not AT.GetQuestKillMobName(92890,{type="monster",npcID=254362},"Kill Credit: 0/1"))
print("PASS Moonkin Avatar is an exact quest target without an invented portrait, sibling and hidden credit rejected")
