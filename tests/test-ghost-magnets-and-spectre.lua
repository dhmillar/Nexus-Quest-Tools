local root=(arg and arg[1]) or "NQT"
local test=(arg and arg[2])
local AT={}
local locale,count,spell="enUS",1,19588
local live
function GetLocale()return locale end
C_Item={GetItemCount=function(i)return i==15848 and count or 0 end,
 GetItemSpell=function(i)if i==15848 then return "Place Ghost Magnet",spell end end}
C_QuestLog={GetQuestObjectives=function(id)if id==6134 then return live end end}
for _,mod in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"})do
 local p=((mod=="QuestMobs" or mod=="LevelGuide") and test or root).."/"..mod..".lua"
 assert(loadfile(p))("NQT",AT)
end
local q,item,name=6134,15849,"Centaur Spectre"
local mobs=AT.GetQuestDropMobNames(item,q)
assert(mobs and #mobs==1 and mobs[1]==name,"Ghost-o-plasm should have the exact Spectre portrait")
local display,npc=AT.GetQuestMobDisplayID(name,true,q,item)
assert(display==11370 and npc==11560)
local quest={id=q,held=true,status="In log"}
assert(AT.GetLevelGuideActionText(quest):find("between the Dead Goliaths",1,true))
local o={type="item",objectiveID=382287,itemID=item,numRequired=8,numFulfilled=0,finished=false,text="Ghost-o-plasm: 0/8"}
local function hint()return AT.GetQuestLootPreparationHint(q,item,o) end
assert(hint()=="Place a Ghost Magnet between the Dead Goliaths in the Valley of Bones")
live={o};assert(AT.GetLevelGuideActionText(quest)=="Next objective: Ghost-o-plasm: 0/8")
local guide=AT.GetLevelGuideObjectiveRows(q)
assert(guide[1].display==11370 and guide[1].npc==11560)
spell=555;assert(not hint());spell=19588;count=0;assert(not hint());count=1
o.objectiveID=382286;assert(not hint());o.objectiveID=382287
o.finished=true;assert(not hint());assert(not AT.GetLevelGuideActionText(quest):find("Dead Goliaths",1,true))
assert(not AT.GetQuestDropMobNames(15848,q),"quest tool is not a monster drop")
assert(not AT.GetQuestLootPreparationHint(6135,item,o))
locale="frFR";assert(not AT.GetQuestDropMobNames(item,q))
print("PASS exact Centaur Spectre target, Ghost Magnet with verified tool/spell and cold Level Guide")
