local AT={}
local root=(arg and arg[1]) or "NQT"
local patched=arg and arg[2]
function GetLocale()return "enUS" end
for _,n in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences",
"ClassicQuestMobReferences","NQTDB","QuestMobs"}) do assert(loadfile(n=="QuestMobData" and patched or root.."/"..n..".lua"))("NQT",AT) end
local r={
 {1008,5490,"Wrathtail Myrmidon",3711,6747},
 {1008,5490,"Wrathtail Priestess",3944,6749},
 {1135,5809,"Highperch Patriarch",4110,4585},
 {1135,5809,"Heartrazor",5934,11011},
}
for _,v in ipairs(r) do
 local q,i,name,npc,model=unpack(v)
 local found
 for _,m in ipairs(AT.GetQuestDropMobNames(i,q) or {}) do if m==name then found=true end end
 assert(found,"missing Native source "..name)
 local display,actor=AT.GetQuestMobDisplayID(name,true,q,i,npc)
 assert(display==model and actor==npc)
end
local function keep(q,i,n)
 local calls=table.concat(assert(AT.GetQuestDropMobNames(i,q)),"|")
 for _,m in ipairs(n) do assert(calls:find(m,1,true),"lost existing target "..m) end
 return calls
end
keep(1008,5490,{"Wrathtail Sorceress","Wrathtail Wave Rider"})
keep(1135,5809,{"Highperch Wyvern"})
local no=keep(6442,5490,{"Wrathtail Priestess"})
assert(not no:find("Heartrazor",1,true))
print("PASS supplementary native item sources, exact models, neighboring quest and established choices")
