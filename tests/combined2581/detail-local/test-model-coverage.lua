local root,previous,candidate=...
local AT={}
for _,f in ipairs({"ForeverQuestFacts","QuestMobData","LevelGuideData","NQTDB"}) do
 assert(loadfile(root.."/NQT_Database/"..f..".lua"))("NQT",AT)
end
assert(loadfile(candidate.."/NQT/LevelGuideTop10Details.lua"))("NQT",AT)
local empty=AT.BuildTop10DetailModel({name="Unknown zone"})
assert(#empty.metrics==6 and #empty.entries>=2)
for _,m in ipairs(empty.metrics)do assert(m.value=="Unknown")end
local zero=AT.BuildTop10DetailModel({name="Known zero",stats={zoneTotal={optimal={count=1,xp=0,questXP=0,known=1,unknown=0,
 killXP=0,killCount=0,killKnown=0,killUnknown=0,timed=1,minutes=1},forecastByID={}}}})
assert(zero.metrics[1].value=="0" and zero.metrics[2].value=="0" and zero.metrics[3].value=="0")
local q={}
for _,id in ipairs({47,52,5441,5561,60}) do
 local d=assert(AT.ForeverLevelGuideQuests[id])
 q[id]={id=id,name=d[9],level=d[2],now=true,held=true,xp=1000,minutes=3,quality="reported"}
end
q[60].name="Unmatched objective identity"
local o={count=5,xp=5003,questXP=5000,known=4,unknown=1,killXP=3,killCount=2,killKnown=2,killUnknown=1,timed=4,minutes=12,
 killModels={[6]={kills=1,xp=1.5},[475]={kills=1,xp=1.5}}}
local view={name="Fixture",band="Levels 1–10",stats={zoneTotal={optimal=o,forecastByID=q}}}
local model=AT.BuildTop10DetailModel(view)
assert(model.metrics[1].value=="5,003+" and model.metrics[3].value=="3+" and model.metrics[5].value=="Unknown")
assert(model.metrics[6].value=="12m+")
local target,inter,kill,item,unknown=false,false,false,false,false
local mobsection=false;local sum=0
for _,e in ipairs(model.entries)do
 if e.title:find("Tamed Kodo",1,true) then assert(e.title:find("Target:",1,true) and not e.title:find("Defeat",1,true));target=true end
 if e.title:find("Peons Awoken",1,true) then assert(e.sub:find("not a kill",1,true));inter=true end
 if e.title:find("Defeat Prowler",1,true) then kill=true end
 if e.title:find("Required item: Gold Dust",1,true) then assert(e.value=="×10");item=true end
 if e.title:find("Objective breakdown unavailable",1,true) then unknown=true end
 if e.kind=="section" then mobsection=e.title=="Estimated monster work" end
 if mobsection and e.value and e.value:match("^%d+ XP$") then sum=sum+tonumber(e.value:match("^%d+")) end
end
assert(target and inter and kill and item and unknown)
assert(sum==o.killXP,"two fractional actor rows fail exact reconciliation")
print("PASS unavailable vs known zero, partial metrics, exact kill/interaction/item identity, unknown target wording, deterministic rounding")
