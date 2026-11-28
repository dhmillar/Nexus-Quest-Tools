local AT={}
function GetLocale()return "enUS"end
Questie=nil
C_QuestLog={GetQuestObjectives=function(q)
  if q==96334 then return {{type="item",itemID=274028,text="Blood Red Bandana: 0/8",finished=false}} end
  if q==99152 then return {{type="item",itemID=286259,text="Malevolent Cloth: 0/6",finished=false}} end
end}
for _,n in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences",
"ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"}) do assert(loadfile("NQT/"..n..".lua"))("NQT",AT) end
for _,r in ipairs({{96334,274028,"Alcaz Jailer",138843,255377,271784},{99152,286259,"Shadowvale Mystic",9787,260430,260432}})do
 local q,item,name,model,a,b=unpack(r)
 local d,npc,shared=AT.GetQuestMobDisplayID(name,true,q,item)
 assert(d==model and npc==nil and shared==true,"shared source art must not identify either variant as the NPC")
 assert(AT.GetQuestMobDisplayID(name,true,q,item,a)==model and AT.GetQuestMobDisplayID(name,true,q,item,b)==model)
 local rows=AT.GetLevelGuideObjectiveRows(q)
 assert(rows[1].display and rows[1].npc,"preserve an available exact identity over shared art")
end
local truePack=AT.ObservedQuestDrops
local exact=AT.ObservedQuestCorpseSources[96334]
AT.ObservedQuestDrops={items={}}
AT.ObservedQuestCorpseSources[96334]={[274028]={255377,271784}}
local only=AT.GetLevelGuideObjectiveRows(96334)
assert(only[1].display==138843 and only[1].npc==nil and only[1].mob=="Alcaz Jailer","guide can draw shared art without choosing a variant")
AT.ObservedQuestDrops=truePack;AT.ObservedQuestCorpseSources[96334]=exact
local item,q=989899,991100
local name="Exact Collision"
AT.QuestMobData.creatures[710100]={name,1,1,"normal",7788}
AT.QuestMobData.creatures[710101]={name,1,1,"normal",7788}
AT.QuestMobData.creatures[710102]={name,1,1,"normal",7789}
AT.QuestMobData.creatures[710103]={name,1,1,"normal"}
AT.ObservedQuestCorpseSources[q]={[item]={710100,710101,710102}}
assert(not AT.GetQuestMobDisplayID(name,true,q,item),"third conflicting model must erase shared consensus")
AT.ObservedQuestDrops={items={}}
AT.ObservedQuestCorpseSources[q]={[item]={710100,710101,710103}}
assert(not AT.GetQuestMobDisplayID(name,true,q,item),"unknown model is not agreement")
AT.ObservedQuestDrops={items={}}
AT.ObservedQuestCorpseSources[q]={[item]={710100,710101}}
local d,npc,shared=AT.GetQuestMobDisplayID(name,true,q,item)
assert(d==7788 and npc==nil and shared)
GetLocale=function()return "frFR"end
assert(not AT.GetQuestMobDisplayID(name,true,q,item))
print("PASS shared art for actual Questie-free sources; no guessed NPC, conflicting/unknown/mismatched locale excluded")





