local AT={}
function GetLocale() return "enUS" end
local root=arg[1] or "NQT"
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","NQTDB","QuestMobs","ClassicQuestMobReferences"}) do
    assert(loadfile(root.."/"..f..".lua"))("NQT",AT)
end
local objective={type="monster",objectiveID=382019,npcID=7671}
local targets,ids=AT.GetQuestCombatSources(2681,objective,"Servants of Sevine Freed: 0/3")
assert(targets and #targets==1 and targets[1]=="Servant of Sevine" and ids[targets[1]]==7671,"exact native action changed")
local art,id=AT.GetQuestMobDisplayID(targets[1],true,2681,nil,ids[targets[1]])
assert(art==6869 and id==7671,"missing observed native Servant of Sevine portrait")
assert(not AT.GetQuestMobDisplayID("Servant of Grol",true,2681,nil,7671),"wrong name inherited a portrait")
local none=AT.GetQuestCombatSources(2681,{type="monster",objectiveID=382019,npcID=7669},"Servants of Sevine Freed: 0/3")
assert(not none,"different NPC attached to this quest objective")
print("PASS The Stones That Bind Us: exact Servant of Sevine portrait and existing macro identity")
