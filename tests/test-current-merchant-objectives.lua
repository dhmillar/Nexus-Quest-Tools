local AT={}
function GetLocale()return "enUS" end
local side,map,x,y="Alliance",1453,.6018,.7541
function UnitFactionGroup()return side end
C_Map={GetBestMapForUnit=function()return map end,GetPlayerMapPosition=function()return{x=x,y=y}end}
for _,f in ipairs({"QuestMobData","NQTDB","QuestMobs"})do assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
local function seller(q,item,id)assert(select(2,AT.GetQuestObjectiveVendor(q,item))==id,q.."/"..item)end
seller(16,159,6740);seller(3375,3857,1286);seller(3375,1708,6740)
seller(7025,1179,6740);seller(95065,6530,1286);seller(99050,159,6740)
assert(not AT.GetQuestObjectiveVendor(3375,3827))
assert(not AT.GetQuestObjectiveVendor(7025,17197))
side,map="Horde",1454;seller(6962,1179,6929)
side,map="Alliance",1454;assert(not AT.GetQuestObjectiveVendor(7025,1179))
map,x,y=2548,.6204,.8108;seller(91736,4536,268663)
assert(not AT.GetQuestObjectiveVendor(91737,4536))
map=1000;assert(not AT.GetQuestObjectiveVendor(91736,4536))
local o={type="item",itemID=4536,finished=false}
C_QuestLog={GetNumQuestLogEntries=function()return 1 end,GetInfo=function()return {questID=91736,isHeader=false}end,GetQuestObjectives=function()return {o}end}
assert(AT.GetNeededQuestVendorItems({[4536]=true},268663,"Penny Pinderton")[4536])
o.finished=true;assert(not next((AT.GetNeededQuestVendorItems({[4536]=true},268663,"Penny Pinderton"))))
print("PASS eight exact merchant objectives, nearby stock/faction, and unfinished highlight")
