local AT={}
local side="Alliance"
function UnitFactionGroup() return side end
function GetLocale()return "enUS"end
C_Map={GetMapInfo=function(m)
    return {name=({[2521]="Zephras", [2548]="Riverglades", [1437]="Wetlands"})[m] or "Verified Map"}
end}
for _,f in ipairs({"LevelGuideData","LevelGuideGivers","NQTDB","LevelGuide"}) do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
for _,r in ipairs({
 {261,1443,"Brother Anton"},{279,1437,"Karl Boran"},{1053,1424,"Raleigh the Devout"},
 {1382,1443,"Captain Pentigast"},{1385,1443,"Captain Pentigast"},{1598,1429,"Drusilla La Salle"},
 {2924,1455,"Klockmort Spannerspan"},{92834,2521,"Elaadrin Evengale"},{92860,2521,"Elaadrin Evengale"},
 {93224,1443,"Captain Pentigast"},{94369,2521,"Elaadrin Evengale"},{96085,2548,"Sister Rowland"},
 {98197,1437,"Valstag Ironjaw"},{98815,1437,"James Halloran"},
}) do
 local q,map,name=unpack(r)
 side="Alliance"
 local loc=assert(AT.GetShareQuestStart(q,map))
 assert(loc:find(name,1,true),q)
 side="Horde"
 local other=AT.GetShareQuestStart(q,map)
 assert(not other or not other:find(name,1,true),q)
end
assert(not AT.LevelGuideMoreOffers[93089] and not AT.LevelGuideMoreOffers[93835],"unwitnessed faction not assumed neutral")
print("PASS 14 exact latest quest-giver starts reach the real guide, without cross-faction leakage or unsupported neutral records")
