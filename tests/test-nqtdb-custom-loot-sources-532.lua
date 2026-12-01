local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
local locale="enUS"
function GetLocale()return locale end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local before=(...)=="before"
local cases={{94983,469528,267234,8,"Twilight Bangle","Twilight Warlock",258100,139817},
{95212,470156,267414,6,"Pristine Leopard Pelt","Elder Snow Leopard",260157,749},
{95214,470162,267415,16,"Stolen Blasting Powder","Rockjaw Ambusher",1116,726},
{95790,471874,271972,15,"Partially Digested Journal Page","Ironhide Ravasaur",261786,1337}}
for _,r in ipairs(cases)do
 local q,record,item,need,label,name,id,art=unpack(r)
 local o={type="item",objectiveID=record,itemID=item,numRequired=need}
 assert(A.ResolveRankQuestObjectiveItem(q,o,label..": 0/"..need)==item)
 local names=A.GetQuestDropMobNames(item,q)
 if before then assert(not names,"baseline has no candidate "..q) else
  local toc=assert(io.open("NQT/NQT.toc","r"))
  local build=tonumber(toc:read("*a"):match("## Version: 1%.5%.(%d+)"))
  toc:close()
  assert(build,"missing NQT archive version")
  if q==94983 and build>=757 then
   assert(#names==2 and names[1]==name and names[2]=="Zalfan Moonshadow")
   local model,npc=A.GetQuestMobDisplayID("Zalfan Moonshadow",true,q,item)
   assert(npc==268423 and model==145448)
  elseif q==95214 and build>=767 then
   assert(#names==2 and names[1]==name and names[2]=="Rockjaw Backbreaker")
   local model,npc=A.GetQuestMobDisplayID("Rockjaw Backbreaker",true,q,item)
   assert(npc==1118 and model==723)
  else
   assert(#names==1 and names[1]==name)
  end
  local d,a=A.GetQuestMobDisplayID(name,true,q,item)
  assert(a==id and d==art)
  assert(not A.GetQuestMobDisplayID("Different creature",true,q,item,id))
  assert(not A.GetQuestDropMobNames(item,1),"unchanged unrelated quest")
  assert(not A.GetQuestObjectiveVendor(q,item) and not A.GetQuestLootObjectName(q,item))
 end
 assert(A.GetRankQuestDropRateSuffix(q,item)=="","actor evidence adds no made-up rate")
end
locale="deDE";assert(not A.GetQuestDropMobNames(267415,95214))
print("PASS exact localized quest source and portrait controls for four custom item goals; before="..tostring(before))
