local A={}
Questie=nil
function GetLocale() return "enUS" end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local before=(...)=="before"
local q,item=2882,9275
local names={}
for _,n in ipairs(A.GetQuestDropMobNames(item,q))do names[n]=true end
for _,r in ipairs({{"Treasure Hunting Swashbuckler",7901,6963},{"Treasure Hunting Buccaneer",7902,6957}})do
 local n,i,art=unpack(r)
 assert(names[n],"existing quest item target still listed")
 local d,id=A.GetQuestMobDisplayID(n,true,q,item)
 assert(id==i and d==(not before and art or nil))
 assert(not A.GetQuestMobDisplayID("Treasure Hunting Pirate",true,q,item,i),"reject pirate name with other actor")
 assert(not A.GetQuestMobDisplayID(n,true,q,item,7899))
end
assert(A.GetQuestMobDisplayID("Treasure Hunting Pirate",true,q,item,7899)==6959)
print("PASS 2 exact Forever representative portraits with wrong actor rejection; before="..tostring(before))
