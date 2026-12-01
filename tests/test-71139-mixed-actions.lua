local AT={char={}}
local live,locale=nil,"enUS"
local secret={}
function issecretvalue(v)return v==secret end
function GetLocale()return locale end
C_QuestLog={GetQuestObjectives=function()return live end,GetTitleForQuestID=function()return "Localized quest" end}
C_CreatureInfo={GetCreatureName=function()return "Credit creature" end}
for _,f in ipairs({"LevelGuideData","QuestMobData","QuestMobs","LevelGuide"})do assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
-- Quest, legitimate kill units, live action facts, catalog item count, expected visible cold rows.
local cases={
 {81885,0,{{448972,221838,"Complete the Ritual",1}},0,1},
 {84414,0,{{452570,229037,"Send Orthas' Spirit On His Way",1}},1,2},
 {89053,0,{{459589,239831,"See what Saria has to show you",1}},0,1},
 {92015,0,{{463938,249845,"Skunks repelled",6}},0,1},
 {92328,0,{{464410,251340,"Battery cables connected",1},{475063,267917,"Left and right gears adjusted",1}},0,2},
 {92528,0,{{464975,252078,"Learn about the cultists' plans",1}},0,1},
 {92643,0,{{466639,255013,"Find the secluded house in Shen'dar Highlands",1}},0,1},
 {92840,0,{{465667,253306,"Gather Data on Elemental Currents",6}},1,2},
 {93404,0,{{466929,255638,"Woodwyrd extinguished",1}},1,2},
 {95262,1,{{470213,264861,"Learn what became of Varian Wrynn",1}},0,2},
 {95454,1,{{472990,264861,"Read the note on the ground",1}},0,2},
 {96018,0,{{471842,263435,"Western pylon repaired",1},{471843,263436,"Eastern pylon repaired",1}},2,4},
 {97222,0,{{475500,268571,"Gatehouse Shipment delivered",1}},0,1},
 {97292,0,{{475750,272513,"Hissing Serum administered",1}},1,2},
 {98059,0,{{476843,270424,"Sealed Company Request delivered to Hillsbrad council",1}},0,1},
 {98071,0,{{476846,270426,"Fallrook Varietal delivered to Dun Garok",1}},1,2},
}
-- Before this repair, the exact quest objective offered an actual Rank Quest
-- macro for its already-known but noncombat Stalker credit (NPC 251340).
do
 local o={type="monster",objectiveID=464410,npcID=251340,text="Battery cables connected: 0/1"}
 assert(not AT.GetQuestKillMobName(92328,o,o.text),"Siegecraft would offer a false Stalker macro")
end
local combat={
 [95262]={470212,255702,"Explore Alcaz Prison"},[95454]={472986,255702,"Find Varian Wrynn"},
}
for _,case in ipairs(cases) do
 local q,kills,credits,items,total=unpack(case)
 local record=assert(AT.ForeverLevelGuideQuests[q])
 live=nil
 local rows,active=AT.GetLevelGuideObjectiveRows(q)
 assert(not active and #rows==total,"cold row count: "..q..":"..#rows)
 local itemCount=0
 for _,row in ipairs(rows) do if row.kind=="collect" then itemCount=itemCount+1 end end
 assert(itemCount==items,"item siblings unchanged: "..q)
 for _,c in ipairs(credits)do
  local id,credit,label,amount=unpack(c)
  local matches=0
  for _,r in ipairs(rows)do
   if r.text==label..": 0/"..amount then
    assert(r.kind=="other" and not r.npc and not r.mob and not r.display,q..":"..id)
    matches=matches+1
   end
  end
  assert(matches==1,"cold action line missing: "..q..":"..id)
  assert(AT.IsScriptedQuestObjective(q,{type="monster"},label..": 0/"..amount))
  for _,o in ipairs({
   {type="monster",objectiveID=id+1,npcID=credit},
   {type="monster",objectiveID=id,objectId=credit+1},
   {type="monster",objectiveID=secret,npcID=credit},
   {type="item",objectiveID=id,npcID=credit},
  })do assert(not AT.IsScriptedQuestObjective(q,o,label)) end
  assert(not AT.IsScriptedQuestObjective(98386,{type="monster",objectiveID=id,npcID=credit},label))
  locale="frFR"
  assert(AT.IsScriptedQuestObjective(q,{type="event",objectID=credit},"Action locale"))
  assert(not AT.IsScriptedQuestObjective(q,{type="monster"},label))
  locale="enUS"
 end
 local scoring=AT.ScoreLevelGuideQuest(q,record,record[2],1,{})
 assert(scoring.kills==kills,"cold kill count: "..q..":"..tostring(scoring.kills))
 for mode=0,2 do
  live={}
  if combat[q] then
   local id,credit,label=unpack(combat[q])
   local o={type="monster",objectiveID=id,npcID=credit,text=label..": 0/1",finished=false,numRequired=1,numFulfilled=0}
   local n,nids=AT.GetQuestCombatSources(q,o,o.text)
   assert(n[1]=="Blazeroar" and nids.Blazeroar==255702)
   live[#live+1]=o
  end
  for _,c in ipairs(credits)do
   local id,credit,label,amount=unpack(c)
   local n=mode==2 and amount or mode==1 and math.floor(amount/2) or 0
   local o={type="monster",objectiveID=id,npcID=credit,text=label..": "..n.."/"..amount,finished=n==amount,numRequired=amount,numFulfilled=n}
   assert(not AT.GetQuestKillMobName(q,o,o.text) and not AT.GetQuestCombatSources(q,o,o.text) and not AT.GetQuestObjectiveNPC(q,o,o.text))
   live[#live+1]=o
  end
  if items>0 then
   for _,o in ipairs(record[10])do
    if o[1]==2 then live[#live+1]={type="item",itemID=o[2],text="Quest item: 0/"..o[3],finished=false,numRequired=o[3],numFulfilled=0} end
   end
  end
  local drawn,present=AT.GetLevelGuideObjectiveRows(q)
  assert(present and #drawn==#live)
  for j,r in ipairs(drawn)do
   local o=live[j]
   local role=combat[q] and j==1 and "kill" or o.type=="item" and "collect" or "other"
   assert(r.kind==role and r.text==o.text and r.done==o.finished, "live row changed "..q..":"..j)
   if role=="other" then assert(not r.mob and not r.npc) end
  end
  local scored=AT.ScoreLevelGuideQuest(q,record,record[2],1,{held=true,status="In log"})
  assert(scored.kills==kills,"live kills changed "..q..":"..tostring(scored.kills))
 end
end
for _,q in ipairs({95108,98386})do
 local row=AT.ForeverLevelGuideQuests[q]
 assert(not AT.IsScriptedQuestObjective(q,{type="monster",npcID=row[10][2][2]}))
end
print("PASS 18 exact quest action credits in 16 quests, real Rank Quest Stalker false macro blocked, two Blazeroar controls, cold/live guide and locale controls")
