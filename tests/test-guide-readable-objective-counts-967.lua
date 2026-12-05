local AT={}
local locale,live="enUS",{}
function GetLocale() return locale end
C_QuestLog={GetQuestObjectives=function(q) return live[q] end}
C_Map={GetBestMapForUnit=function()return 2548 end,GetMapInfo=function()return {mapType=3,name="Riverglades"}end}
for _,f in ipairs({"DungeonCatalog","LevelGuideData","ForeverQuestFacts","ForeverVerifiedEndpoints","LevelGuideGivers","QuestMobData","NQTDB","EverlootDrops","QuestMobs","LevelGuideObjectiveText","LevelGuide"}) do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
local expected={
 [94678]="Kill 8 Redridge Mystics, 8 Redridge Trappers, and 6 Redridge Brutes for Cedric Dalton at Southern Watch.",
 [94877]="Defeat 8 Twilight Raiders, 8 Twilight Shadowmancers, and 8 Twilight Neophytes within Sunnyglade for Demar Brant.",
 [94843]="Plant 5 saplings around the lumber camp with Halligan Turner's tree sprouting kit.",
 [94489]="Enter the Nightfang Den and heal 7 druids and find Jorel Windsinger in Shadowgale Forest.",
 [94901]="Collect Gustjumper frogs.",[94902]="Collect grapes.",
 [79363]="Defeat Defias Night Blades and Defias Enchanters in Addle's Stead then return to Sirra Von'Indi in Darkshire for more information.",
 [96992]='Look through the burned buildings in the Cradle of Tranquility for 6 Metal Brackets and 30 Nails and return to Johun "Punchy" Dillas in Hyjal.',
}
local function readCold(q)
 local r,used=AT.GetLevelGuideObjectiveRows(q)
 assert(not used)
 for i=#r,1,-1 do if r[i].kind=="description" then return r[i].text end end
end
for _,l in ipairs({"enUS","enGB"}) do
 locale=l
 for q,want in pairs(expected) do assert(readCold(q)==want,"unreadable or unsupported objective count for "..q) end
end
local summ=AT.LevelGuideObjectiveSummaries
for q,r in pairs(summ) do assert(not r:find("%$%d+oa"),"unexpanded objective count on "..q) end
live[94678]={{type="monster",text="Mystics slain: 5/8",npcID=255770,objectiveID=469074,numFulfilled=5,numRequired=8,finished=false}}
local rows,used=AT.GetLevelGuideObjectiveRows(94678)
assert(used and #rows==1 and rows[1].text=="Mystics slain: 5/8")
locale="deDE";live={}
assert(readCold(94678)==nil,"English fallback should not override a localized client")
print("PASS readable native objective amounts, ambiguous amounts omitted, no raw tokens and no change to live progress")
