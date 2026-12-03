local AT={}
local root=(arg and arg[1]) or "NQT"
local patched=arg and arg[2]
local locale,live="enUS",nil
function GetLocale()return locale end
C_QuestLog={GetQuestObjectives=function()return live end}
assert(loadfile(patched or root.."/LevelGuide.lua"))("NQT",AT)
local q={id=94466,held=true,status="In log"}
local function action()return AT.GetLevelGuideActionText(q) end
local goal="Collect Fire Tar from Tunnel Rat Geomancers and a Reagent Pouch from a Stonesplinter Seer in Loch Modan."
assert(action()=="Quest objective: "..goal,"cold guide hid exact collection steps")
locale="enGB";live={};assert(action()=="Quest objective: "..goal)
locale="frFR";assert(not action():find(goal,1,true))
locale="enUS";live={{finished=false,type="item",text="Reagent Pouch: 0/1"}}
assert(action()=="Next objective: Reagent Pouch: 0/1")
live[1].finished=true;assert(not action():find(goal,1,true))
q.status="Turn in";q.journeyTurnInActor="Braldir Ashmantle"
assert(action()=="Turn in to Braldir Ashmantle.")
q.status="In log"; q.id=1525; live=nil
assert(not action():find("Loch Modan",1,true))
print("PASS exact Call of Fire cold goal and native progress/turn-in precedence")
