local A={}
Questie=nil
function GetLocale() return "enUS" end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local mode=...
local rows={
 {5305,13351,"Crimson Hammersmith",11120},
 {8869,13351,"Crimson Hammersmith",11120},
 {8964,22228,"Scarlet Praetorian",9448},
 {8987,22228,"Scarlet Praetorian",9448},
 {8965,22229,"Cursed Justicar",7072},{8965,22229,"Cursed Paladin",7071},{8965,22229,"Writhing Mage",7075},
 {8988,22229,"Cursed Justicar",7072},{8988,22229,"Cursed Paladin",7071},{8988,22229,"Writhing Mage",7075},
}
for _,r in ipairs(rows) do
 local q,item,name,id=unpack(r)
 local names=A.GetQuestDropMobNames(item,q)
 local seen=false
 for _,n in ipairs(names or {}) do if n==name then seen=true end end
 local art,npc=A.GetQuestMobDisplayID(name,true,q,item,id)
 print(q,item,name,seen,tostring(art),tostring(npc))
 if q==5305 or q==8869 then
  assert(seen and npc==id,"Preserve existing exact target")
  if mode=="before" then assert(not art,"Baseline expected absent") else assert(art==10637)end
  assert(not A.GetQuestMobDisplayID(name,true,q,item,9448),"Reject different exact actor")
 end
end

