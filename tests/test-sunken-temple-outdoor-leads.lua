local AT={}
local locale,live="enUS",nil
local writes=0
GetLocale=function()return locale end
UnitFactionGroup=function()return "Horde" end
C_QuestLog={GetQuestObjectives=function()return live end,AddQuestWatch=function()writes=writes+1 end}
C_Map={SetUserWaypoint=function()writes=writes+1 end,ClearUserWaypoint=function()writes=writes+1 end}
C_SuperTrack={SetSuperTrackedQuestID=function()writes=writes+1 end}
assert(loadfile(((arg and arg[1]) or "NQT").."/LevelGuide.lua"))("NQT",AT)
local cases={
 {8250,"Find Sanath Lim-yo in Azshara and ask him for passage to Archmage Xylem."},
 {8254,"Find Ogtinc in Azshara, atop the cliffs northeast of the Ruins of Eldarath."},
}
local temple={kind="dungeon",name="Sunken Temple"}
for _,c in ipairs(cases)do
 for _,lang in ipairs({"enUS","enGB"})do
  locale=lang;live=nil
  local q={id=c[1],held=true,status="In log"}
  local function walkthrough(i,p)return AT.GetDungeonGuideWalkthrough(q,p or temple)[i].text end
  assert(walkthrough(1):find(c[2],1,true),tostring(c[1])..": "..walkthrough(1))
  live={{finished=false,text="Speak with the live quest NPC"}}
  assert(walkthrough(1)=="1. Next objective: Speak with the live quest NPC")
  live={{finished=true,text="Live objective complete"}}
  assert(not walkthrough(1):find(c[2],1,true))
  q.status="Turn in";q.journeyDialogActor="Verified receiver"
  assert(walkthrough(1)=="1. Turn in to Verified receiver.")
  q.held=false;q.status="Available"
  assert(walkthrough(2)=="2. "..c[2])
  assert(not walkthrough(2,{kind="dungeon",name="Blackfathom Deeps"}):find("Azshara",1,true))
  locale="deDE"
  assert(not walkthrough(2):find(c[2],1,true))
 end
end
assert(writes==0)
print("PASS two exact outdoor chain leads in Sunken Temple walkthrough without route writes")
