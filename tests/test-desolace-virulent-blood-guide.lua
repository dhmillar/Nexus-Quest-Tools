local AT={}
local root=(arg and arg[1]) or "NQT"
local locale,rows,writes="enUS",nil,0
function GetLocale()return locale end
C_QuestLog={GetQuestObjectives=function()return rows end,AddQuestWatch=function()writes=writes+1 end}
C_Map={SetUserWaypoint=function()writes=writes+1 end,ClearUserWaypoint=function()writes=writes+1 end}
assert(loadfile(root.."/LevelGuide.lua"))("NQT",AT)
for _,q in ipairs({{93604,"Collect 1 Virulent Blood of Agamaggan in the elite area outside Razorfen Downs. Return it to Kog'thug the Brave at Bristleback Retreat in Shen'dralas."},
 {93606,"Gather flowers at the Forlorn Gardens near Shen'dralas to make a Benevolent Bouquet. Bring it and the Virulent Blood of Agamaggan to Quolga."}})do
 local quest={id=q[1],held=true,status="In log"}
 local function step()return AT.GetLevelGuideActionText(quest) end
 locale="enUS";rows=nil
 assert(step()=="Quest objective: "..q[2],"cold guide missing task "..q[1])
 locale="enGB";rows={};assert(step()=="Quest objective: "..q[2])
 locale="frFR";assert(not step():find(q[2],1,true))
 locale="enUS";rows={{finished=false,type="item",text="Native item 0/1"}}
 assert(step()=="Next objective: Native item 0/1")
 rows[1].finished=true;assert(not step():find(q[2],1,true))
 quest.status="Turn in";quest.journeyTurnInActor=q[1]==93604 and "Kog'thug the Brave" or "Quolga"
 assert(step()=="Turn in to "..quest.journeyTurnInActor..".")
end
assert(writes==0)
print("PASS exact Desolace chain steps without changing location, routing, or native progress")
