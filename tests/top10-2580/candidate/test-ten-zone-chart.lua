local root,candidate=...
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
 local names={[1440]="Ashenvale",[1442]="Stonetalon Mountains",[1446]="Tanaris",[1434]="Stranglethorn Vale",[1429]="Elwynn Forest",[1412]="Mulgore"}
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
 local p=loadfile(candidate.."/NQT/"..file) or loadfile(root.."/NQT/"..file) or loadfile(root.."/NQT_Database/"..file)
 assert(p,f)("NQT",AT)
end
for _,f in ipairs({"DungeonCatalog","QuestMobData","ClassicQuestDropReferences","ClassicQuestMobReferences","LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers","ForeverQuestFacts","EverlootDrops","NQTDB",
 "GuidedBatch","JourneyRecommendations","GuidedSequence","DungeonReadiness","LevelingActivityPlanner","LevelGuidePlanBoard","LevelGuideSuggestedAtlas","LevelGuideRewardUpgrades","LevelGuideOptimalQuest","LevelGuideXPProjection","LevelGuideSuggestedDashboard","LevelGuideArrival","LevelGuideKillXP","LevelGuideTop10Chart","LevelGuideBatchView","LevelGuide"}) do load(f) end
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

local questMap={[1147]=1441,[98070]=1441,[5361]=1441,[1201]=1445,[1276]=1445,[569]=1434,[97453]=1434,[568]=1434,[1159]=1442,[1154]=1442,[93663]=1435,[545]=1424,[676]=1424,[503]=1424,[92434]=1424,[1184]=1413,[1145]=1413,[1362]=1413,[677]=1417,[678]=1417,[247]=1440,[6504]=1440,[97265]=1443,[1434]=1443,[6143]=1443}
local ids={1147,98070,5361,1201,1276,569,97453,568,1159,1154,93663,545,676,503,92434,1184,1145,1362,677,678,247,6504,97265,1434,6143}
local names={[1440]="Ashenvale",[1442]="Stonetalon Mountains",[1441]="Thousand Needles",[1445]="Dustwallow Marsh",[1434]="Stranglethorn Vale",[1435]="Swamp of Sorrows",[1424]="Hillsbrad Foothills",[1413]="The Barrens",[1417]="Arathi Highlands",[1444]="Feralas",[1418]="Badlands",[1443]="Desolace"}
local original=C_Map.GetMapInfo
C_Map.GetMapInfo=function(id)if names[id] then return {name=names[id],mapType=3} end return original(id) end
side,level,race,area,guid="Horde",36,2,1443,"Player-123-8921"
C_QuestLog.GetQuestUiMapID=function(id)return questMap[id] end
C_QuestLog.GetNextWaypointForMap=function(id,m)if m==questMap[id] and C_QuestLog.IsOnQuest(id) then return .45,.57 end end
C_QuestLog.GetAllCompletedQuestIDs=function()
 return {}
end
C_QuestLog.IsQuestFlaggedCompleted=function(q)return false end
C_QuestLog.IsQuestDisabledForSession=function()return false end
C_QuestLog.ReadyForTurnIn=function()return false end
C_QuestLog.GetLogIndexForQuestID=function(q)for i,r in ipairs(held)do if r.questID==q then return i end end end
for i,q in ipairs(ids)do
 held[i]=row(q);held[i].isComplete=false;held[i].isHidden=false;held[i].isTask=false
 rewards[q]=1350+i*180
 progress[q]={}
 for _,obj in ipairs(data[q][10] or {})do
  if obj[1]==1 or obj[1]==2 then progress[q][#progress[q]+1]={type=obj[1]==1 and "monster" or "item",npcID=obj[1]==1 and obj[2] or nil,itemID=obj[1]==2 and obj[2] or nil,numRequired=obj[3],numFulfilled=0,finished=false,text="Recorded objective"} end
 end
end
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

local actual=visible()
assert(#actual==10,"public comparison should display ten rows together")
local panel=picker.zoneComparison; assert(panel.chartAxis and panel:IsShown())
local scale=panel.cardScale
local stats=AT.GetLevelingZoneOpportunityStats(w.result)
local out=assert(io.open(candidate.."/../audits/measured-ten-zone-chart.tsv","w"))
local function dump(scope,key,widget,parent,ox,oy)
 if widget:IsShown() and widget.point then
  local a,p,b,x,y=unpack(widget.point)
  if a=="TOPLEFT" and p==parent and b=="TOPLEFT" then
   local color=widget.color or {}
   out:write(table.concat({scope,key,ox+x,oy-y,widget:GetWidth(),widget:GetHeight(),widget.text or "",
       color[1] or "",color[2] or "",color[3] or "",widget.fontSize or 12},"\t").."\n")
  end
 end
end
local axis=panel.chartAxis
for i,t in ipairs(axis.ticks)do dump("axis","tick"..i,t,panel,0,0)end
for i,t in ipairs(axis.legend)do dump("axis","legend"..i,t,panel,0,0);dump("axis","swatch"..i,axis.swatches[i],panel,0,0)end
dump("axis","data",axis.data,panel,0,0)
local previousBottom
local positive=0
for i,r in ipairs(actual) do
 local c=r.zoneCard
 local o=c.view and c.view.combat
 assert(o and o.count>0 and o.xp>0,"fixture row has no current positive XP")
 positive=positive+1
 local x,y=r.point[2],-r.point[3]
 assert(not previousBottom or y==previousBottom,"chart rows not flush")
 previousBottom=y+r:GetHeight()
 assert(c.chartGrid and #c.chartGrid==5 and c.xpBack:IsShown())
 assert(c.xpBack:GetWidth()/r:GetWidth()>.6 and c.xpBack:GetWidth()/r:GetWidth()<.67)
 assert(c.total:IsShown() and c.splitOutdoor:IsShown() and c.splitDungeon:IsShown() and c.timeRate:IsShown())
 assert(not c.header:IsShown() and not c.accent:IsShown() and not r.preview:IsShown())
 local geometry=AT.Top10ZoneGraphLayout(r:GetWidth(),r:GetHeight(),o,scale)
 assert((c.xp[1]:IsShown() and c.xp[1]:GetWidth() or 0)==geometry.questW)
 assert((c.xp[2]:IsShown() and c.xp[2]:GetWidth() or 0)==geometry.killW)
 for j,line in ipairs(c.chartGrid)do
  assert(line:IsShown())
  local want=geometry.graphX+math.min(geometry.graphW-1,math.floor(geometry.graphW*(j-1)/4+.5))
  assert(line.point[4]==want,"shared grid tick drift")
  dump(i,"grid"..j,line,r,x,y)
 end
 for _,key in ipairs({"back","rankValue","xpBack","fit","total","splitOutdoor","splitDungeon","timeRate","caution"})do dump(i,key,c[key],r,x,y)end
 for j,b in ipairs(c.xp)do dump(i,"xp"..j,b,r,x,y)end
 dump(i,"name",r.name,r,x,y)
 print(i,r.item.name,o.questXP,o.killXP,o.xp,c.timeRate:GetText())
end
out:close()
assert(positive==10)
assert(scale>=103996 and scale%4==0)
w:SetSize(750,526);w.scalePercent=100;w.layout()
local compact=visible()
assert(#compact==10,"all ten rows must fit minimum supported mock viewport")
for i,r in ipairs(compact) do
 assert(r:GetHeight()>=40 and r:GetHeight()<=58)
 assert(r.zoneCard.xpBack:GetWidth()>=r:GetWidth()*.6)
 assert(r.zoneCard.chartGrid[5].point[4] <=r:GetWidth())
 if i>1 then assert(-r.point[3]==-compact[i-1].point[3]+compact[i-1]:GetHeight()) end
end
w:SetSize(1340,880);w.scalePercent=70;w.layout()
actual=visible();assert(#actual==10)
local old=w.result
local calls=estimateCalls
area=1434
for _,event in ipairs({"ZONE_CHANGED","ZONE_CHANGED_INDOORS","ZONE_CHANGED_NEW_AREA","QUEST_POI_UPDATE"}) do observe(event)end
assert(w.result==old and estimateCalls==calls)
-- Whole chart row click retains normal rank -> preview ownership guard.
local first=actual[1];local hit=first.zoneCard.hit
hit.scripts.OnMouseDown(hit,"LeftButton");click(hit)
assert(not picker.zoneComparison:IsShown(),"whole-row click did not enter preview")
assert(writes==0,"unexpected native user action")
print("PASS ten current positive actual public zone rows, quantitative shared axis, compact geometry, row navigation and no zone recensus")
