local AT={db={enabled=true},char={}}
local map,live
local held,complete,inside=true,false,false
C_Map={GetBestMapForUnit=function()return map end,GetMapInfo=function(id)return {mapType=3,mapID=id,parentMapID=1414}end}
C_QuestLog={
 IsOnQuest=function()return held end,
 IsQuestFlaggedCompleted=function()return complete end,
 GetQuestObjectives=function()return live end,
}
function IsInInstance()return inside,inside and "party" or "none" end
function GetLocale()return "enUS"end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
C_Timer={After=function()end}
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","NQTDB","Quests"})do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
for _,f in ipairs({
 {261,1,"monster",11561,30,1443},{484,1,"item",3397,6,1437},{2641,1,"item",8526,1,1425},
 {7830,1,"item",19025,1,1425},{93224,1,"item",254432,5,1443},
 {98197,1,"item",279821,6,1437},{98197,2,"item",279822,30,1437},
}) do
 local q,i,typ,id,req,m=unpack(f)
 map=m
 local w=AT.NQTDB.ObjectiveSpots[q][i]
 assert(w[1]==typ and w[2]==id and w[3]==req and #w[4]<=10)
 local key=typ=="item" and "itemID" or "npcID"
 live={{type=typ,numRequired=req,finished=false,[key]=id}}
 local pts=AT.GetObservedQuestObjectiveSpots(q,m)
 assert(pts and #pts>0 and pts[1][1]==m,q)
 assert(pts[1][2]==w[4][1][2] and pts[1][3]==w[4][1][3],q)
 live[1][key]=id+9999
 assert(#(AT.GetObservedQuestObjectiveSpots(q,m) or {})==0,q)
 live[1][key]=id;live[1].finished=true
 assert(#(AT.GetObservedQuestObjectiveSpots(q,m) or {})==0,q)
 live[1].finished=false;inside=true
 assert(#(AT.GetObservedQuestObjectiveSpots(q,m) or {})==0,q)
 inside=false;held=false
 assert(#(AT.GetObservedQuestObjectiveSpots(q,m) or {})==0,q);held=true
end
print("PASS seven native quest objective approaches remain exact, held/unfinished only, zone bound and outside instances")
