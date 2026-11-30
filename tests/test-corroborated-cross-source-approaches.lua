local AT={db={enabled=true},char={}};local q,map,live=0,0,{}
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
function IsInInstance()return false,"none"end
function UnitFactionGroup()return "Alliance" end -- Quest 303 is Alliance-only.
C_Timer={After=function()end};C_Map={GetBestMapForUnit=function()return map end,GetMapInfo=function()return {mapType=3}end}
C_QuestLog={IsOnQuest=function(id)return id==q end,GetQuestObjectives=function()return live end,ReadyForTurnIn=function()return false end}
C_SuperTrack={GetSuperTrackedQuestID=function()return q end}
for _,f in ipairs({"Quests","NQTDB"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
for _,c in ipairs({{255,3,1179},{303,3,1052},{457,1,2032},{1426,2,750},{488,1,3409},{488,3,3412},{1058,2,5584},{3521,3,10640},{79361,1,274046},{79361,2,274045}}) do
 q=c[1];local r=AT.NQTDB.ExactDuplicateApproaches[q][c[2]];assert(r[2]==c[3] and #r[4]==1 and r[6]>0)
 map=r[4][1][1];local e={type=r[1],numRequired=r[3],objectiveID=r[6],finished=false};local k=r[1]=="monster" and "npcID" or "itemID";e[k]=c[3];live={e}
 local function present()for _,z in ipairs(AT.GetObservedQuestObjectiveSpots(q,map) or {}) do if z==r[4][1] then return true end end return false end
 assert(present(),"missing exact signed approach for "..q);e[k]=c[3]+1;assert(not present());e[k]=c[3];e.finished=true;assert(not present())
end
print("PASS ten independently cross-checked modern acquisition/encounter places respect live identity and completion guards")
