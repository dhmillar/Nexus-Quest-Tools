local root=(arg and arg[1]) or "NQT"
local AT={}
local locale,live="enUS",nil
local writes=0
GetLocale=function()return locale end
C_QuestLog={GetQuestObjectives=function()return live end,AddQuestWatch=function()writes=writes+1 end}
C_Map={SetUserWaypoint=function()writes=writes+1 end,ClearUserWaypoint=function()writes=writes+1 end}
C_SuperTrack={SetSuperTrackedQuestID=function()writes=writes+1 end}
assert(loadfile(root.."/LevelGuide.lua"))("NQT",AT)
local cases={
 {8232,"Obtain the Tooth of Morphaz from Morphaz in Sunken Temple."},
 {8236,"Obtain the Azure Key from Morphaz in Sunken Temple."},
 {8253,"Recover the Arcane Shard from Morphaz in Sunken Temple."},
 {8257,"Obtain the Blood of Morphaz from Morphaz in Sunken Temple."},
 {8413,"Collect 2 Amber, 2 Blue, and 2 Green Voodoo Feathers in Sunken Temple."},
 {8418,"Collect 2 Amber, 2 Blue, and 2 Green Voodoo Feathers in Sunken Temple."},
 {8422,"Collect 2 Amber, 2 Blue, and 2 Green Voodoo Feathers in Sunken Temple."},
 {8425,"Collect 2 Amber, 2 Blue, and 2 Green Voodoo Feathers in Sunken Temple."},
 {9053,"Unlock the secrets of the altar at the bottom of Sunken Temple, then recover a Putrid Vine from the guardian."},
}
local p={kind="dungeon",name="Sunken Temple"}
for _,c in ipairs(cases) do
 local q={id=c[1],held=true,status="In log"}
 local function top()return AT.GetDungeonGuideWalkthrough(q,p)[1].text end
 for _,english in ipairs({"enUS","enGB"}) do
  locale=english;live=nil
  assert(top()=="1. Quest objective: "..c[2],q.id..": "..top())
  live={};assert(top()=="1. Quest objective: "..c[2])
 end
 locale="deDE";assert(not top():find(c[2],1,true))
 locale="enUS";live={{finished=false,text="Native objective 1/2"}}
 assert(top()=="1. Next objective: Native objective 1/2",top())
 live={{finished=true,text="Native objective 2/2"}}
 assert(not top():find(c[2],1,true))
 q.status="Turn in";q.journeyDialogActor="Verified receiver"
 assert(top()=="1. Turn in to Verified receiver.")
 q.journeyFailed=true
 assert(top():find("Quest failed",1,true))
end
for _,id in ipairs({8250,8254}) do
 live=nil
 local line=AT.GetLevelGuideActionText({id=id,held=true,status="In log"})
 assert(not line:find("Morphaz",1,true),"pickup lead is not a dungeon kill")
end
assert(writes==0)
print("PASS nine Sunken Temple class goals, native precedence, localization and no navigation writes")
