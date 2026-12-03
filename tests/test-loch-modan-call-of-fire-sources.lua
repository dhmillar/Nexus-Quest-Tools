local AT={}
local root=(arg and arg[1]) or "NQT"
local amended=arg and arg[2]
local locale="enUS"
function GetLocale()return locale end
local rows={{type="item",itemID=5026,numRequired=1,numFulfilled=0,finished=false,text="Fire Tar: 0/1"},
 {type="item",itemID=6652,numRequired=1,numFulfilled=0,finished=false,text="Reagent Pouch: 0/1"}}
C_QuestLog={GetQuestObjectives=function(q)if q==94466 then return rows end end}
for _,n in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences",
"ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"}) do
 assert(loadfile((n=="QuestMobs" and amended or root.."/"..n..".lua")))("NQT",AT)
end
for _,r in ipairs({{5026,"Tunnel Rat Geomancer",163,1174},{6652,"Stonesplinter Seer",764,1166}}) do
 local i,name,model,npc=unpack(r)
 local names=AT.GetQuestDropMobNames(i,94466)
 assert(names and #names==1 and names[1]==name,"incorrect quest-target portrait source for item "..i)
 local d,id=AT.GetQuestMobDisplayID(name,true,94466,i,npc)
 assert(d==model and id==npc,"wrong actor or model for "..name)
end
local all=AT.GetLevelGuideObjectiveRows(94466)
assert(all[1].display==163 and all[1].npc==1174 and all[2].display==764 and all[2].npc==1166)
local other=AT.GetQuestDropMobNames(5026,1525)
assert(other and table.concat(other,","):find("Razormane",1,true),"keep the original Horde quest source")
locale="frFR";assert(not AT.GetQuestDropMobNames(5026,94466))
assert(not (AT.ObservedQuestCorpseSources or {})[94466],"text proof does not claim a route observation")
print("PASS both exact Loch Modan objective portraits, independent Horde and non-English sources unchanged")
