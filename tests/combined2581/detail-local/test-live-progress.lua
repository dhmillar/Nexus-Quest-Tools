local root,previous,candidate=...
local AT={char={}}
C_Map={}
local env={}
local function object()
 local obj={shown=true,scripts={},events={},texture=nil}
 for _,k in ipairs({"SetSize","SetPoint","SetAllPoints","SetColorTexture","SetTexCoord","SetJustifyH",
 "SetTextColor","SetWordWrap","SetWidth","SetHeight","SetFrameStrata","SetMovable","EnableMouse",
 "SetClampedToScreen","SetScale","SetResizable","SetResizeBounds","SetBackdrop","SetBackdropColor","SetBackdropBorderColor","SetAutoFocus",
 "SetMaxLetters","SetNumeric","ClearFocus","RegisterForDrag","RegisterForClicks","SetFrameLevel",
 "ClearAllPoints","StartMoving","StopMovingOrSizing"}) do obj[k]=function() end end
 function obj:GetFrameLevel() return self.frameLevel or (self.parent and self.parent:GetFrameLevel()+1 or 9) end
 function obj:SetFrameLevel(level) self.frameLevel=level end
 function obj:EnableMouse(value) self.mouseEnabled=value end
 function obj:RegisterForClicks(...) self.clicks={...} end
 function obj:SetPoint(...) self.point={...} end
 function obj:SetVertexColor() end
 function obj:SetColorTexture(...)self.color={...}end
 function obj:SetBlendMode() end
 function obj:SetAlpha(v) self.alpha=v end
 function obj:GetFont() return "Fonts/FRIZQT__.TTF",self.fontSize or 14 end
 function obj:SetFont(_,size) self.fontSize=size;return true end
 function obj:GetUnboundedStringWidth() return #(self.text or "")*(self.fontSize or 14)*.53 end
 function obj:GetScript(k) return self.scripts[k] end
 function obj:SetPropagateMouseWheel(v) self.wheelPropagates=v end
 function obj:SetFrameStrata(v) self.strata=v end
 function obj:HookScript(k,f) self:SetScript(k,f) end
 function obj:SetDrawLayer(layer,sub) self.sublevel=sub end
 function obj:SetTexCoord(...) self.texCoord={...} end
 function obj:SetOrientation(v) self.orientation=v end
 function obj:SetThumbTexture(v) self.thumb=object();self.thumb.texture=v end
 function obj:GetThumbTexture() return self.thumb end
 function obj:SetMinMaxValues(a,b) self.minimum,self.maximum=a,b end
 function obj:SetValueStep(v) self.step=v end
 function obj:SetValue(v) self.value=v;if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,v) end end
 function obj:SetNormalTexture(asset) self.normal=object();self.normal.texture=asset end
 function obj:SetPushedTexture(asset) self.pushed=object();self.pushed.texture=asset end
 function obj:SetHighlightTexture() end
 function obj:SetChecked(v) self.checked=v end
 function obj:GetChecked() return self.checked end
 function obj:EnableMouseWheel(v) self.mouseWheel=v end
 function obj:SetScrollChild(child) self.scrollChild=child end
 function obj:SetVerticalScroll(v) self.verticalScroll=v end
 function obj:GetVerticalScroll() return self.verticalScroll or 0 end
 function obj:GetNormalTexture() return self.normal end
 function obj:GetPushedTexture() return self.pushed end
 function obj:SetSize(w,h) self.width,self.height=w,h end
 function obj:SetWidth(w) self.width=w end
 function obj:SetHeight(h) self.height=h end
 function obj:GetWidth() return self.width or 1920 end
 function obj:GetHeight() return self.height or 1080 end
 function obj:StartSizing(where) self.started=where end
 function obj:StopMovingOrSizing() self.stopped=true end
 function obj:Show() self.shown=true end
 function obj:Hide() self.shown=false;if self.scripts.OnHide then self.scripts.OnHide(self) end end
 function obj:IsShown() return self.shown end
 function obj:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
 function obj:SetShown(v) self.shown=v end
 function obj:SetTexture(t) self.texture=t end
 function obj:CreateTexture() return object() end
 function obj:CreateFontString()
  local font=object()
  self.fonts=self.fonts or {};self.fonts[#self.fonts+1]=font
  return font
 end
 function obj:SetText(t) self.text=t;if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end end
 function obj:GetText() return self.text or "" end
 function obj:SetScript(k,fn) self.scripts[k]=fn end
 function obj:RegisterEvent(e) self.events[e]=true end
 return obj
end
local frames={}
function CreateFrame(kind,name,parent,template)
 local o=object();o.kind,o.parent,o.template=kind,parent,template
 frames[#frames+1]=o
 if name then env[name]=o;_G[name]=o end
 return o
end
UIParent=object();UISpecialFrames={}
WorldMapFrame=object();WorldMapFrame:Hide();WorldMapFrame:SetFrameStrata("HIGH")
function WorldMapFrame:GetFrameStrata() return self.strata end
function WorldMapFrame:SetMapID(id) openToMap=id end
function WorldMapFrame:Show() self.shown=true;requests=true end
function WorldMapFrame:Raise() self.raised=true end





local area,level,side,race,class,guid=1446,50,"Alliance",3,3,"Player-123-1000"
local offers,held,finished,rewards,blocked,gray={}, {}, {}, {}, {}, {}
local cap,menuNPC,writes=25,nil,0
UnitLevel=function()return level end
GetBuildInfo=function()return "1.60.1","71619" end
IsInGroup=function()return false end
IsInRaid=function()return false end
IsInInstance=function()return false,"none" end
C_Item={GetItemCount=function()return 0 end}
UnitXP=function()return 1000 end
UnitXPMax=function()return 150000 end
GetTime=function()return 100 end
UnitFactionGroup=function()return side end
UnitRace=function()return race==3 and "Dwarf" or "Orc",race==3 and "Dwarf" or "Orc",race end
UnitClass=function()return "Hunter","HUNTER",class end
UnitGUID=function()return guid end
UnitName=function(unit)if unit=="npc" or unit=="questnpc" then return menuNPC end end
GetQuestGreenRange=function()return 9 end
C_Map.GetBestMapForUnit=function()return area end
C_Map.GetMapInfo=function(i)
 local names={[1446]="Tanaris",[1434]="Stranglethorn Vale",[1429]="Elwynn Forest",[1412]="Mulgore"}
 if names[i] then return {name=names[i],mapType=3} end
end
C_Map.GetMapWorldSize=function()return 4000,3500 end
C_Map.SetUserWaypoint=function()writes=writes+1 end
C_Map.ClearUserWaypoint=function()writes=writes+1 end
AcceptQuest=function()writes=writes+1 end
C_SuperTrack={SetSuperTrackedQuestID=function()writes=writes+1 end}
C_GossipInfo={GetAvailableQuests=function()
 if menuNPC then return {{questID=95770,title="Locating the Lost City",questLevel=40}} end
 return {}
end}
GossipFrame={IsShown=function()return menuNPC~=nil end}
C_QuestLog={
 IsQuestFlaggedCompleted=function(id)return finished[id]==true end,
 IsQuestTrivial=function(id)if gray[id] then return true end end,
 IsQuestDisabledForSession=function(id)return blocked[id] end,
 IsOnQuest=function(id)for _,r in ipairs(held)do if r.questID==id then return true end end;return false end,
 GetNumQuestLogEntries=function()return #held end,
 GetInfo=function(i)return held[i] end,
 GetQuestsOnMap=function(m)return offers[m] or {} end,
 GetMaxNumQuests=function()return cap end,
 GetQuestRewardXP=function(id)return rewards[id] end,
}
local progress={}
C_QuestLog.GetQuestObjectives=function(q)return progress[q] end
AT.db={enabled=true,questHUDEnabled=true}
local function load(f)
 local file=f..".lua"
 local p=loadfile(candidate.."/NQT/"..file) or loadfile(previous.."/NQT/"..file) or loadfile(root.."/NQT/"..file) or loadfile(root.."/NQT_Database/"..file)
 assert(p,f)("NQT",AT)
end
for _,f in ipairs({"DungeonCatalog","QuestMobData","ClassicQuestDropReferences","ClassicQuestMobReferences","LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers","ForeverQuestFacts","EverlootDrops","NQTDB",
 "GuidedBatch","JourneyRecommendations","GuidedSequence","DungeonReadiness","LevelingActivityPlanner","LevelGuidePlanBoard","LevelGuideSuggestedAtlas","LevelGuideRewardUpgrades","LevelGuideOptimalQuest","LevelGuideXPProjection","LevelGuideSuggestedDashboard","LevelGuideArrival","LevelGuideKillXP","LevelGuideTop10Chart","LevelGuideTop10Details","LevelGuideBatchView","LevelGuide"}) do load(f) end
local data=AT.ForeverLevelGuideQuests
local function live(q,map)
 local title=assert(data[q][9])
 local p
 for _,point in ipairs(AT.LevelGuideQuestGivers[q] or {}) do if point[1]==map then p=point;break end end
 return {questID=q,isQuestStart=true,startMapID=map,x=p and p[2],y=p and p[3],questGiverName=p and p[6],title=title}
end
local function row(q,ready)return {questID=q,title=data[q][9],level=data[q][2],isComplete=ready and 1 or nil,isHeader=false} end
local function click(o)
 assert(o and o:IsShown() and o.scripts.OnClick,"button missing/unavailable")
 o.scripts.OnClick(o,"LeftButton")
end
local function findButton(parent,name)
 for _,e in ipairs(frames) do
  if e.parent==parent and e:IsShown() and e.caption and e.caption:GetText()==name then return e end
 end
end
local w,f,picker
local function observe(e,id)w.scripts.OnEvent(w,e,id)end
local function place(id)
 for _,p in ipairs(w.result.places)do if p.id==id then return p end end
end
local function has(rows,id)
 for _,r in ipairs(rows or {})do if r.id==id then return r end end
end
local function areaRow(id)
 for _,r in ipairs(picker.rows)do if r:IsShown() and r.item and r.item.id==id then return r end end
end
local function navigate(name)click(findButton(picker,name))end

local questMap={[47]=1429,[60]=1429}
side,level,race,area,guid="Alliance",7,3,1429,"Player-123-8921"
C_QuestLog.GetQuestUiMapID=function(id)return questMap[id] end
C_QuestLog.GetNextWaypointForMap=function(id,m)if m==1429 and C_QuestLog.IsOnQuest(id) then return .45,.57 end end
C_QuestLog.GetAllCompletedQuestIDs=function()
 local done={};for q in pairs(data)do if q~=47 and q~=60 then done[#done+1]=q end end
 return done
end
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=47 and q~=60 end
C_QuestLog.IsQuestDisabledForSession=function()return false end
C_QuestLog.ReadyForTurnIn=function()return false end
C_QuestLog.GetLogIndexForQuestID=function(q)for i,r in ipairs(held)do if r.questID==q then return i end end end
for i,q in ipairs({47,60})do
 held[i]=row(q);held[i].isComplete=false;held[i].isHidden=false;held[i].isTask=false
 rewards[q]=1000
end
progress[47]={{type="item",itemID=773,numRequired=10,numFulfilled=0,finished=false,text="Gold Dust: 0/10"}}
progress[60]={{type="item",itemID=772,numRequired=8,numFulfilled=0,finished=false,text="Large Candle: 0/8"}}
local estimate=AT.EstimateTop10ZoneCombatXP
local estimateCalls=0
AT.EstimateTop10ZoneCombatXP=function(...)estimateCalls=estimateCalls+1;return estimate(...)end
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView;picker=f.areaPicker
w:SetSize(1340,880);w.scalePercent=70;w.layout()
click(f.bestAreas)
local function visible()
 local a={}
 for _,r in ipairs(picker.rows)do if r:IsShown() then a[#a+1]=r end end
 return a
end

local stats=AT.GetLevelingZoneOpportunityStats(w.result)
assert(w.result.historyLoaded,"actual complete history unavailable")
local z=stats["zone:1429"]
assert(z and z.optimal,"actual ranked Elwynn zone missing")
local o=z.optimal
print("ACTUAL RANK MODEL",o.count,o.questXP,o.killXP,o.killCount,o.killUnknown,o.xp,o.xpHour)
assert(o.count==2 and o.questXP==2000 and o.killXP==1377 and o.killCount==27 and o.xp==3377,"actual rank combined XP incorrect")
assert(o.xpHour and o.xpHour==math.floor(o.xp*60/o.minutes+.5),"XP/hr did not include combat XP")
local row=areaRow("zone:1429")
assert(row and row.zoneCard.view.combat==o,"actual public card doesn't use ranked model")
assert(row.zoneCard.total:GetText()=="3,377" and row.zoneCard.splitDungeon:GetText():find("1,377",1,true),"actual public card lacks exact breakdown")
local function open(row)
 local hit=row.zoneCard.hit
 hit.scripts.OnMouseDown(hit,"LeftButton");click(hit)
 return assert(picker.zoneComparison.details)
end
local d=open(row)
assert(d:IsShown() and d.model.metrics[1].value=="3,377")
assert(d.model.metrics[3].value=="1,377" and d.model.metrics[4].value=="27")
local m=d.model
local seenQuest,seenItem,seenMob=false,false,false
for _,e in ipairs(m.entries)do
 if e.title=="Gold Dust Exchange" then seenQuest=true;assert(e.value=="1,000 XP") end
 if e.title:find("Gold Dust",1,true) and e.title:find("Required item",1,true) then seenItem=true;assert(e.value=="×10") end
 if e.title=="Kobold Tunneler" then seenMob=true;assert(e.value=="1,377 XP" and e.sub:find("27 estimated kills",1,true))end
end
assert(seenQuest and seenItem and seenMob)
click(d.jumps[2]);local priorOffset=d.offset
progress[47][1].numFulfilled=5;progress[47][1].text="Gold Dust: 5/10"
observe("QUEST_ITEM_UPDATE")
assert(d:IsShown() and d.model~=m and d.model.metrics[1].value=="2,816")
assert(d.model.metrics[3].value=="816" and d.model.metrics[4].value=="16")
assert(d.offset==math.min(priorOffset,d.scrollMax),"live objective update lost scroll position")
progress[47][1].numFulfilled=10;progress[47][1].finished=true
progress[60][1].numFulfilled=8;progress[60][1].finished=true
observe("QUEST_ITEM_UPDATE")
assert(d:IsShown() and d.model.metrics[1].value=="2,000" and d.model.metrics[3].value=="0" and d.model.metrics[4].value=="0")
local snapshot=w.result
local before=estimateCalls
area=1434
for _,event in ipairs({"ZONE_CHANGED","ZONE_CHANGED_INDOORS","ZONE_CHANGED_NEW_AREA","QUEST_POI_UPDATE"})do observe(event)end
assert(d:IsShown() and w.result==snapshot and estimateCalls==before)
click(d.close)
print("PASS actual held collection completion updates open popup 3377→2816→2000, shared monster rows and quest counts exact")
