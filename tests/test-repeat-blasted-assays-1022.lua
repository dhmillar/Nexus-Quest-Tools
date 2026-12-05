
local A={db={enabled=true,questHUDEnabled=true}}
local events,hooks,plate,lines={},{},{},{}
local map,entry=1419,2581
local current={
 {type="item",text="Snickerfang Jowl: 0/3",itemID=8391,numFulfilled=0,numRequired=3},
 {type="item",text="Blasted Boar Lung: 1/2",itemID=8392,numFulfilled=1,numRequired=2},
 {type="item",text="Scorpok Pincer: 1/1",itemID=8393,numFulfilled=1,numRequired=1},
}
function GetLocale()return "enUS" end
function CreateFrame()
 return {RegisterEvent=function(_,e) events[e]=true end,UnregisterEvent=function(_,e) events[e]=nil end,
  UnregisterAllEvents=function() for e in pairs(events) do if e~="run" then events[e]=nil end end end,
  SetScript=function(_,_,f) events.run=f end}
end
GameTooltip={SetAction=function() end,HookScript=function(_,s,f) hooks[s]=f end,
 GetUnit=function()return "Any name","mouseover" end,
 AddLine=function(_,s)lines[#lines+1]=s end}
function hooksecurefunc() end
local npcs={nameplate1=5992,mouseover=5992}
function UnitGUID(u) return npcs[u] and ("Creature-0-1-2-3-%s-000000001"):format(npcs[u]) end
function UnitIsPlayer()return false end
function UnitCanAttack()return true end
C_Map={GetBestMapForUnit=function()return map end}
local done=false
C_QuestLog={GetNumQuestLogEntries=function()return 1 end,GetInfo=function()return {questID=entry,title="Snickerfang Jowls",isComplete=done} end,
 GetQuestObjectives=function()return current end}
local live=true
C_NamePlate={GetNamePlates=function()return live and {plate} or {} end,GetNamePlateForUnit=function()return live and plate or nil end}
plate.namePlateUnitToken="nameplate1"
function plate:CreateFontString()
 self.marker={SetPoint=function()end,SetTextColor=function(self,r,g,b)self.orange=r==1 and g==.49 and b==.10 end,
  SetText=function(self,t)self.text=t end,Show=function(self)self.visible=true end,Hide=function(self)self.visible=false end}
 return self.marker
end
for _,m in ipairs({"ForeverQuestFacts","QuestMobData","QuestMobs","QuestHUD","MacroMobTooltip"}) do
 local f=m=="MacroMobTooltip" and os.getenv("NQT_VISUAL_OVERRIDE") or (os.getenv("NQT_ADDON_ROOT") or "NQT").."/"..m..".lua"
 assert(loadfile(f))("NQT",A)
end
assert(A.RefreshWorldQuestMobs,"world mob display missing")
local function hover()
 lines={};hooks.OnTooltipSetUnit(GameTooltip);return table.concat(lines,"\n")
end
local function fire(e,u)assert(events[e]);events.run(nil,e,u)end
A.RefreshWorldQuestMobs()
assert(plate.marker.visible and plate.marker.orange and plate.marker.text=="!")
assert(hover():find("Blasted Boar Lung: 1/2",1,true))
npcs.mouseover=5985;assert(hover():find("Snickerfang Jowl: 0/3",1,true))
npcs.mouseover=5988;assert(hover()=="","completed objective")
npcs.mouseover=5991;assert(hover()=="","source belongs to another quest")
npcs.mouseover=5993;assert(hover()=="","unverified similar creature")
npcs.mouseover=5992
current[2].numFulfilled=2
fire("QUEST_LOG_UPDATE");assert(not plate.marker.visible and hover()=="","progress updates both")
current[2].numFulfilled=1
fire("QUEST_LOG_UPDATE");assert(plate.marker.visible)
live=false
fire("NAME_PLATE_UNIT_REMOVED","nameplate1");assert(not plate.marker.visible)
live=true;fire("NAME_PLATE_UNIT_ADDED","nameplate1");assert(plate.marker.visible)
done=true;fire("QUEST_LOG_UPDATE");assert(not plate.marker.visible and hover()=="","ready quest")
done=false;map=1440;fire("ZONE_CHANGED_NEW_AREA");assert(not plate.marker.visible and hover()=="","outside Blasted Lands")
map=1419;fire("ZONE_CHANGED_NEW_AREA");assert(plate.marker.visible)
A.db.questHUDEnabled=false;A.RefreshWorldQuestMobs();assert(not plate.marker.visible and hover()=="" and not events.QUEST_LOG_UPDATE)
print("PASS Blasted Lands orange marker and hover share exact verified active item sources")


local cohort={
 [2581]={{8391,5984,"Snickerfang Jowl"},{8392,5992,"Blasted Boar Lung"},{8393,5988,"Scorpok Pincer"}},
 [2583]={{8392,5992,"Blasted Boar Lung"},{8393,5988,"Scorpok Pincer"},{8394,5990,"Basilisk Brain"}},
 [2585]={{8392,5992,"Blasted Boar Lung"},{8393,5988,"Scorpok Pincer"},{8396,5982,"Vulture Gizzard"}},
 [2601]={{8394,5991,"Basilisk Brain"},{8396,5982,"Vulture Gizzard"}},
 [2603]={{8391,5985,"Snickerfang Jowl"},{8396,5982,"Vulture Gizzard"}},
}
A.db.questHUDEnabled=true
A.RefreshWorldQuestMobs()
for q,objs in pairs(cohort) do
 entry=q
 for _,x in ipairs(objs) do
  local item,mob,label=unpack(x)
  current={{type="item",text=label..": 0/2",itemID=item,numFulfilled=0,numRequired=2}}
  npcs.nameplate1=mob;npcs.mouseover=mob
  fire("QUEST_LOG_UPDATE")
  assert(plate.marker.visible,q.."/"..item.." missing orange marker")
  assert(hover():find(label..": 0/2",1,true),q.."/"..item.." missing item hover")
 end
end

local initialRepeat={ [2581]=2582, [2583]=2584, [2585]=2586, [2601]=2602, [2603]=2604 }
for initial,repeatID in pairs(initialRepeat) do
 entry=repeatID
 for _,x in ipairs(cohort[initial]) do
  local item,mob,label=unpack(x)
  current={{type="item",text=label..": 1/2",itemID=item,numFulfilled=1,numRequired=2}}
  npcs.nameplate1=mob;npcs.mouseover=mob
  fire("QUEST_LOG_UPDATE")
  assert(plate.marker.visible and hover():find(label..": 1/2",1,true),"missing repeat quest source")
 end
end
entry=2604
current={
 {type="item",text="Vulture Gizzard: 9/10",itemID=8396,numFulfilled=9,numRequired=10},
 {type="item",text="Snickerfang Jowl: 2/2",itemID=8391,numFulfilled=2,numRequired=2},
}
npcs.nameplate1=5982;npcs.mouseover=5982
fire("QUEST_LOG_UPDATE")
assert(plate.marker.visible and hover():find("Vulture Gizzard: 9/10",1,true))
npcs.mouseover=5985;assert(hover()=="","jowls complete")
npcs.mouseover=5982;current[1].numFulfilled=10
fire("QUEST_LOG_UPDATE");assert(not plate.marker.visible and hover()=="","gizzards complete")
current[1].numFulfilled=0;current[1].text="Vulture Gizzard: 0/10"
fire("QUEST_LOG_UPDATE");assert(plate.marker.visible and hover():find("Vulture Gizzard: 0/10",1,true),"new repeat cycle")
print("PASS all exact Blasted Lands repeat quest variants, progress and reset")
