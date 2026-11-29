-- Known questgiver labels in the locale fallback. IDs, coordinates and
-- faction eligibility stay tied to each documented position.
local A={db={enabled=true,showQuestRoute=true},char={}}
local faction="Alliance"
function UnitFactionGroup() return faction end
function GetLocale() return "enUS" end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
C_Timer={After=function()end}
C_Map={GetMapInfo=function(m)return {mapType=3,name=m==1457 and "Darnassus" or "Darkshore"}end}
C_QuestLog={IsQuestFlaggedCompleted=function(q)return q==955 end}
local cases={
 {956,1439,"Asterion",3650,1}, {984,1439,"Terenthis",3693,1}, {2520,1457,"Priestess A'moora",7313,1},
 {3524,1439,"Gwennyth Bly'Leggonde",10219,1}, {4740,1439,"WANTED: Murkdeep!",175320,0},
 {4812,1439,"Sentinel Glynda Nal'Shea",2930,1},
}
for _,f in ipairs({"LevelGuideGivers","LevelGuideData","NQTDB","LevelGuide"})do assert(loadfile("NQT/"..f..".lua"))("NQT",A) end
for _,c in ipairs(cases) do
 local r=assert(A.LevelGuideMoreOffers[c[1]])[1]
 assert(r[1]==c[2] and r[6]==c[3] and r[5]==c[4] and r[4]==c[5])
 faction="Alliance";assert(A.GetShareQuestStart(c[1],c[2]):find(c[3],1,true))
 if c[5]==0 then faction="Horde";assert(A.GetShareQuestStart(c[1],c[2]):find(c[3],1,true)) end
end
print("PASS Level Guide start and typed labels resolve for six verified sources")
