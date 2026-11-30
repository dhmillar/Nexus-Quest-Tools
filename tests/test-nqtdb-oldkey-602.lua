local A={char={}}
local side,locale="Alliance","enUS"
function UnitFactionGroup()return side end
function UnitLevel()return 42 end
function GetLocale()return locale end
C_Map={GetBestMapForUnit=function()return 1425 end,GetMapInfo=function(m)
 return {name=({[1425]="The Hinterlands",[1444]="Feralas"})[m] or tostring(m),mapType=3}
end}
C_Item={GetItemNameByID=function(i)if i==287992 then return "Old Key" end end}
C_QuestLog={IsQuestFlaggedCompleted=function()return false end,GetAllCompletedQuestIDs=function()return {}end,GetQuestsOnMap=function()return {}end}
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","DungeonCatalog","ForeverVerifiedEndpoints","LevelGuideGivers","NQTDB","LevelGuide"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,f in ipairs({"Alliance","Horde"}) do
 side=f
 assert(A.GetShareQuestStart(95599,1425)=="Pickup: Old Key from Old Crate  |  Feralas","missing actual quest starter acquisition")
end
assert(#A.LevelGuideItemStarts[95599][2]==0)
local w=A.NQTDB.ItemStarterWitnesses[95599]
assert(w[1]==287992 and w[2]==2 and w[3]==442688)
for _,p in ipairs(A.BuildLevelGuide(42,1).places) do
 for _,q in ipairs(p.quests) do assert(q.id~=95599,"A known source is not a current server offer") end
end
locale="deDE";assert(not A.GetShareQuestStart(95599,1425):find("Old Crate",1,true))
print("PASS The Old Key identifies Old Crate in Share Verify without guessing offer or start pin")
