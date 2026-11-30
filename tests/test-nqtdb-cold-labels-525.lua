local AT={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
local locale,known="enUS",nil
function GetLocale()return locale end
function IsInGroup()return false end
C_Item={GetItemNameByID=function(id)return known and known[id]end}
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD","LevelGuide"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",AT)
end
local before=(...)=="before"
for _,r in ipairs({{993,380746,5387,"Enchanted Moonstalker Cloak"},{79624,476995,213422,"Illegible Recipe"},{98417,477594,281014,"Vine-Wrapped Scroll"}})do
 local q,record,i,name=unpack(r)
 local function row()
  for _,v in ipairs(AT.GetLevelGuideObjectiveRows(q))do if v.item==i then return v end end
 end
 local v=assert(row())
 assert(not not v.text:find(name,1,true)==not before,"exact fallback label "..q)
 assert(AT.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=record,numRequired=1},name..": 0/1")==i,"preserve exact item resolution")
 assert(not AT.ResolveRankQuestObjectiveItem(1,{type="item",numRequired=1},name..": 0/1"),"no unrelated quest item match")
 assert(not AT.GetQuestLootObjectName(q,i),"name not acquisition proof")
 for _,v in ipairs(AT.NQTDB.QuestUses[q] or {})do assert(v[1]~=i,"no invented use")end
 known={[i]="Actual client name"}
 assert(assert(row()).text:find("Actual client name",1,true),"warm client always wins")
 known=nil;locale="frFR"
 assert(not assert(row()).text:find(name,1,true),"no English label in unrelated locale")
 locale="enUS"
end
print("PASS 3 exact item names in the actual Level Guide cold loader with warm/locale and non-acquisition controls; before="..tostring(before))
