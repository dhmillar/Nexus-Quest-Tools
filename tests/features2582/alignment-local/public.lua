local root,candidate,scenario=...
local AT={char={}}
C_Map={}
local env={}
local opaqueFontValue={}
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
 function obj:GetStringHeight()
  if scenario=="font-unavailable" then return nil end
  if scenario=="opaque-font" then return opaqueFontValue end
  return math.ceil((self.fontSize or 14)*(scenario=="font-tall" and 1.25 or scenario=="font-136" and 1.36 or 1.12))
 end
 function obj:SetJustifyV(value)self.justifyV=value end
 function obj:SetJustifyH(value)self.justifyH=value end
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
if scenario=="subtitle" then cap=30 elseif scenario=="capacity-unknown" then cap=nil end
if scenario=="opaque-font" then issecretvalue=function(v)return rawequal(v,opaqueFontValue) end end
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView;picker=f.areaPicker
w:SetSize(1340,880);w.scalePercent=70;w.layout()
click(f.bestAreas)
local function visible()
 local a={}
 for _,r in ipairs(picker.rows)do if r:IsShown() then a[#a+1]=r end end
 return a
end


GameTooltip={shown=false,lines={}}
function GameTooltip:SetOwner(w)self.owner=w;self.lines={} end
function GameTooltip:AddLine(v)self.lines[#self.lines+1]=v end
function GameTooltip:Show()self.shown=true end
function GameTooltip:Hide()self.shown=false end
function GameTooltip:IsOwned(o)return self.owner==o end
local old=w.result
local origScale=picker.zoneComparison.cardScale
local function validate(allowPaged)
 local rows=visible()
 local panel=picker.zoneComparison
 assert(#rows==10 or allowPaged and #rows>0,"all ten rows at tested size")
 assert(panel.cardScale==origScale,"size changed XP scale")
 local scale=panel.cardScale
 local first=rows[1]
 local geometry=AT.Top10ZoneGraphLayout(first:GetWidth(),first:GetHeight(),first.zoneCard.view.combat,scale)
 local offset=first.point[2]
 assert(panel.chartAxis.ticks[1].point[4]==offset+geometry.graphX,"axis baseline alignment")
 for i,r in ipairs(rows) do
  local c=r.zoneCard
  assert(r:GetWidth()==first:GetWidth() and r.point[2]==offset)
  assert(c.xpBack.point[4]==geometry.graphX and c.xpBack:GetWidth()==geometry.graphW)
  assert(c.total.point[4]==geometry.dataX)
  assert(c.chartGrid[1].point[4]==geometry.graphX)
  if i>1 then assert(r.point[3]==rows[i-1].point[3]-rows[i-1]:GetHeight())end
  local y=-c.xpBack.point[5];local bh=c.xpBack:GetHeight()
  local a,b=999,-999
  for _,v in ipairs({c.total,c.timeRate,c.splitOutdoor,c.splitDungeon,c.caution})do if v:IsShown() then
   local top=-v.point[5];local h=v:GetHeight()
   a=math.min(a,top);b=math.max(b,top+h)
   if scenario=="geometry" or scenario=="compact" or scenario=="font-tall" or scenario=="font-unavailable" or scenario=="font-136" or scenario=="opaque-font" then assert(top>=0 and top+h<=r:GetHeight()+.01,"right stats leave row") end
  end end
  if scenario=="geometry" or scenario=="compact" or scenario=="font-tall" or scenario=="font-unavailable" or scenario=="font-136" or scenario=="opaque-font" then
   assert(math.abs((a+b)/2-(y+bh/2))<=1.1,("row %d bar center %.2f right text center %.2f (height %d)"):format(i,y+bh/2,(a+b)/2,r:GetHeight()))
   assert(c.total.justifyV=="MIDDLE" and c.timeRate.justifyV=="MIDDLE" and c.splitOutdoor.justifyV=="MIDDLE" and c.splitDungeon.justifyV=="MIDDLE")
  end
 end
 print("actual chart",w:GetWidth(),first:GetWidth(),first:GetHeight(),geometry.graphW,scale,#rows)
end
if scenario=="subtitle" then
 print("actual areaHint",picker.hint:GetText())
 assert(not picker.hint:GetText():find("hover for details",1,true))
elseif scenario=="hover" then
 local hit=visible()[1].zoneCard.hit
 if hit.scripts.OnEnter then hit.scripts.OnEnter(hit) end
 assert(not GameTooltip.shown,"large tooltip on hover "..#GameTooltip.lines.." lines")
elseif scenario=="compact" or scenario=="font-tall" or scenario=="font-unavailable" or scenario=="font-136" or scenario=="opaque-font" then
 validate()
 w:SetSize(750,526);w.scalePercent=160;w.scripts.OnSizeChanged(w);validate(true)
 assert(w.result==old and writes==0)
elseif scenario=="click-scroll" then
 local hit=visible()[1].zoneCard.hit
 if hit.scripts.OnEnter then hit.scripts.OnEnter(hit) end
 assert(not GameTooltip.shown,"hover must remain quiet")
 hit.scripts.OnMouseDown(hit,"LeftButton");click(hit)
 local d=assert(picker.zoneComparison.details)
 assert(d:IsShown() and d.scrim:IsShown())
 for i=1,70 do d.scroll.scripts.OnMouseWheel(d.scroll,-1)end
 assert(d.offset==d.scrollMax)
 for i=1,70 do d.scroll.scripts.OnMouseWheel(d.scroll,1)end
 assert(d.offset==0)
 click(d.scrim);assert(not d:IsShown() and not d.receipt and not d.scrim:IsShown())
 assert(w.result==old and writes==0)
elseif scenario=="other-tooltip" then
 local hit=visible()[1].zoneCard.hit
 if hit.scripts.OnEnter then hit.scripts.OnEnter(hit) end
 assert(not GameTooltip.shown)
 hit.scripts.OnMouseDown(hit,"LeftButton");click(hit)
 local d=assert(picker.zoneComparison.details);click(d.preview)
 local b=assert(picker.previewBoard.filters.buttons[1])
 assert(b.scripts.OnEnter,"non-chart filter tooltip handler removed")
 b.scripts.OnEnter(b);assert(GameTooltip.shown and #GameTooltip.lines>0)
 b.scripts.OnLeave(b);assert(not GameTooltip.shown)
elseif scenario=="capacity-unknown" then
 assert(not picker.hint:GetText():find("hover for details",1,true))
 print("actual unreadable capacity:",picker.hint:GetText(),w.result.pickupCapacity)
 assert(w.result.pickupCapacity=="unknown" and picker.hint:GetText():find("Check quest-log space",1,true))
elseif scenario=="paginate-last" then
 w:SetSize(750,526);w.scalePercent=160;w.scripts.OnSizeChanged(w)
 local first=visible();assert(#first==9);local firstId=first[1].item.id
 local nextButton=assert(findButton(picker,"Next"));click(nextButton)
 local second=visible();assert(#second==1 and second[1].item.id~=firstId)
 local target=second[1].item.id
 local hit=second[1].zoneCard.hit
 if hit.scripts.OnEnter then hit.scripts.OnEnter(hit)end
 assert(not GameTooltip.shown)
 hit.scripts.OnMouseDown(hit,"LeftButton");click(hit)
 local d=assert(picker.zoneComparison.details);assert(d.receipt.key==target)
 click(d.scrim);click(assert(findButton(picker,"Prev")));assert(#visible()==9)
 assert(w.result==old and writes==0)
elseif scenario=="unrelated-tooltip" then
 local other=object();GameTooltip:SetOwner(other);GameTooltip:AddLine("Existing unrelated tooltip");GameTooltip:Show()
 local hit=visible()[1].zoneCard.hit
 if hit.scripts.OnEnter then hit.scripts.OnEnter(hit)end
 if hit.scripts.OnLeave then hit.scripts.OnLeave(hit)end
 assert(GameTooltip.shown and GameTooltip.owner==other and #GameTooltip.lines==1)
elseif scenario=="visual" then
 local out=assert(io.open(candidate.."/audits/measured-aligned-chart.tsv","w"))
 local panel=picker.zoneComparison
 local function emit(scope,key,o,dx,dy)
  if not o:IsShown() then return end
  local x,y=(o.point[4] or 0)+dx,-(o.point[5] or 0)+dy
  local c=o.color or {}
  local fields={scope,key,x,y,o:GetWidth(),o:GetHeight(),o:GetText(),c[1] or "",c[2] or "",c[3] or "",o.fontSize or 14}
  for i=1,#fields do fields[i]=tostring(fields[i]) end
  out:write(table.concat(fields,"\t"),"\n")
 end
 for i,o in ipairs(panel.chartAxis.ticks)do emit("axis","tick"..i,o,0,0)end
 for i,o in ipairs(panel.chartAxis.legend)do emit("axis","legend"..i,o,0,0)end
 for i,o in ipairs(panel.chartAxis.swatches)do emit("axis","swatch"..i,o,0,0)end
 emit("axis","data",panel.chartAxis.data,0,0)
 for i,r in ipairs(visible())do
  local x,y=r.point[2],-r.point[3]
  local c=r.zoneCard
  for _,k in ipairs({"back","xpBack","fit","rankValue","total","splitOutdoor","splitDungeon","timeRate","caution"})do emit(i,k,c[k],x,y)end
  for j,o in ipairs(c.chartGrid)do emit(i,"grid"..j,o,x,y)end
  for j,o in ipairs(c.xp)do emit(i,"xp"..j,o,x,y)end
  emit(i,"name",r.name,x,y)
 end
 out:close()
elseif scenario=="capacity-context" then
 assert(picker.hint:GetText():find("Quest log full",1,true))
 assert(picker.zoneComparison.headings[1]:GetText():find("Click a zone",1,true))
else
 validate()
 w:SetSize(750,526);w.scalePercent=100;w.layout();click(f.bestAreas);validate()
 w:SetSize(1800,880);w.scalePercent=90;w.layout();click(f.bestAreas);validate()
 assert(w.result==old,"resize changed census")
 assert(writes==0)
end
print("PASS",scenario)
