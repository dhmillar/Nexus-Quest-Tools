local base=(arg and arg[1]) or "NQT"
local patch=arg and arg[2] or base
local AT={}
local locale,live="enUS",{}
function GetLocale()return locale end
C_QuestLog={GetQuestObjectives=function(q)return live[q] end}
C_Map={GetBestMapForUnit=function()return 1445 end,GetMapInfo=function(id)return {mapType=3,name="Theramore"}end}
for _,f in ipairs({"DungeonCatalog","LevelGuideData","ForeverQuestFacts","ForeverVerifiedEndpoints","LevelGuideGivers","QuestMobData","NQTDB","EverlootDrops","QuestMobs","LevelGuideObjectiveText","LevelGuide"})do
 local p=(f=="QuestMobs") and patch or base
 assert(loadfile(p.."/"..f..".lua"))("NQT",AT)
end
local function goal(id)return AT.GetLevelGuideActionText({id=id,held=true,status="In log"})end
for _,q in ipairs({
 {92679,465403,252448,"Listen to Alvarion Windfield's Story","Find Aamelia Windfield",0},
 {93737,467280,256083,"Listen to what Riaani Nightwind has to say",nil,3},
}) do
 local id,objective,npc,label=q[1],q[2],q[3],q[4]
 local rows,isLive=AT.GetLevelGuideObjectiveRows(id)
 assert(not isLive)
 local dialogue,adjacent,items=false,false,0
 for _,row in ipairs(rows) do
  assert(row.kind~="kill","cold Guide treated dialogue as a kill for "..id)
  if row.text:find(label,1,true) then
   assert(row.kind=="other" and not row.npc)
   dialogue=true
  end
  if q[5] and row.text:find(q[5],1,true) then adjacent=true end
  if row.kind=="collect" then items=items+1 end
 end
 assert(dialogue and (not q[5] or adjacent) and items==q[6])
 local o={type="monster",objectiveID=objective,creatureID=npc,text=label.." 0/1",finished=false}
 assert(AT.IsScriptedQuestObjective(id,o))
 assert(not AT.IsScriptedQuestObjective(id,{type="monster",objectiveID=objective+1,creatureID=npc}))
 assert(not AT.IsScriptedQuestObjective(id,{type="monster",objectiveID=objective,creatureID=npc+1}))
 assert(not AT.GetQuestKillMobName(id,o,o.text),"action counter must not resolve a kill macro target")
 local name,actor,portrait,action=AT.GetQuestObjectiveNPC(id,o,o.text)
 assert(name and actor==npc and portrait and action=="exact")
 live[id]={o}
 rows,isLive=AT.GetLevelGuideObjectiveRows(id)
 assert(isLive and #rows==1 and rows[1].kind=="other" and rows[1].text==o.text and rows[1].npc==npc and rows[1].display==portrait)
end
print("PASS exact 71139 Blood Tithe and The Broken Construct dialogue counters")
