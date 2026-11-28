-- Exercise the exact live Rank Quest resolver, not just presence of the added database rows.
local AT={db={enabled=true},char={}};local quest,map,live,done=0,0,{},false
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
function IsInInstance()return false,"none"end
C_Timer={After=function()end};C_Map={GetBestMapForUnit=function()return map end,GetMapInfo=function()return {mapType=3}end}
C_QuestLog={IsOnQuest=function(id)return id==quest end,GetQuestObjectives=function()return live end,ReadyForTurnIn=function()return done end}
C_SuperTrack={GetSuperTrackedQuestID=function()return quest end}
for _,f in ipairs({"Quests","NQTDB"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
local cases={{808,4864,1,1411,.675,.8779},{834,4918,5,1411,.5078,.2601},{852,5025,1,1413,.4539,.4097},{2979,9371,1,1444,.5966,.6791},{92747,254676,8,1436,.416,.6703},{95882,268581,1,2548,.7548,.3426},{97253,277331,5,1413,.6228,.4389}}
for _,c in ipairs(cases) do
 quest,map=c[1],c[4];local o={type="item",itemID=c[2],finished=false,numRequired=c[3]};live={o}
 local sites=AT.GetObservedQuestObjectiveSpots(quest,map);local found=false
 for _,z in ipairs(sites) do if z[1]==map and z[2]==c[5] and z[3]==c[6] then found=true end end
 assert(found,"corroborated dry acquisition point missing for "..quest)
 o.itemID=c[2]+1;assert(#AT.GetObservedQuestObjectiveSpots(quest,map)==0)
 o.itemID=c[2];o.finished=true;assert(#AT.GetObservedQuestObjectiveSpots(quest,map)==0)
end
print("PASS seven exact existing collection routes retain their rows and expose dry loot sites only for live matching items")
