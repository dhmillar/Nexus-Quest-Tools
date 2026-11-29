local AT={db={rankQuestLegacyDropRates=false}}
local locale="frFR"
function GetLocale()return locale end
function IsInGroup()return false end
local HIDDEN={}
function issecretvalue(v)return v==HIDDEN end
Questie=nil
for _,s in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","NQTDB","QuestMobs","QuestHUD"})do
 assert(loadfile("NQT/"..s..".lua"))("NQT",AT)
end
local q,expected=92,{{380896,2296," (20%)"},{380897,1080," (44%)"},{380898,1081," (39%)"}}
local resolve=AT.ResolveRankQuestObjectiveItem
local suffix=AT.GetRankQuestDropRateSuffix
local function rate(id,item,count,label)
 local result=resolve(id,{type="item",objectiveID=item,numRequired=count},label)
 return result and suffix(id,result) or ""
end
if (...)=="before" then
 assert(rate(q,380897,5,"Ingrédient inconnu : 0/5")=="","baseline did not reproduce")
 return
end
for _,r in ipairs(expected)do
 assert(rate(q,r[1],5,"Ingrédient inconnu : 0/5")==r[3],"cold exact locale lookup")
end
assert(rate(340,380339,1,"Page inconnue : 0/1")==" (3%)")
assert(rate(q,380899,5,"Ingrédient inconnu : 0/5")=="")
assert(rate(q,380897,6,"Ingrédient inconnu : 0/6")=="")
assert(rate(q,381056,5,"Ingrédient inconnu : 0/5")=="")
assert(not resolve(q,{type="item",objectiveID=380897,objectiveId=380898,numRequired=5},"Ingrédient inconnu : 0/5"))
assert(not resolve(q,{type="item",objectiveID=HIDDEN,objectiveId=380897,numRequired=5},"Ingrédient inconnu : 0/5"))
assert(resolve(q,{type="item",objectiveId=380897,numRequired=5},"Ingrédient inconnu : 0/5")==1080)
assert(resolve(q,{type="item",objectiveID=380897,itemID=1081,numRequired=5},"Ingrédient inconnu : 0/5")==1081,"native item priority")
assert(resolve(q,{type="item",objectiveID=380897,numRequired=5},"|Hitem:1081:0|h[Other reagent]|h : 0/5")==1081,"native link priority")
local n=0
for id,os in pairs(AT.NQTDB.ExactDuplicateApproaches)do
 for _,r in pairs(os)do
  if r[1]=="item" and r[6] and suffix(id,r[2])~="" then
   assert(resolve(id,{type="item",objectiveID=r[6],numRequired=r[3]},"Objet inconnu : 0/"..r[3])==r[2]);n=n+1
  end
 end
end
assert(n>=31)
print("PASS Questie-off cold-cache exact item lookup: "..n.." existing rated objective records")
