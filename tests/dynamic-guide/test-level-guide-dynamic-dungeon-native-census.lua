local AT={char={}}
C_Map={}
local env,fonts={},{}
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
 function obj:Hide() self.shown=false;if self.scripts.OnHide then self.scripts.OnHide() end end
 function obj:IsShown() return self.shown end
 function obj:SetShown(v) self.shown=v end
 function obj:SetTexture(t) self.texture=t end
 function obj:CreateTexture() return object() end
 function obj:CreateFontString()
  local font=object()
  font.parent=self
  fonts[#fonts+1]=font
  return font
 end
 function obj:SetText(t) self.text=t;if self.scripts.OnTextChanged then self.scripts.OnTextChanged() end end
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




local map,level,guid=1446,50,"Player-123-5190"
local held,offers,rewards,objectives={}, {}, {}, {}
local available, writes, native, pin, mapQueries, artRenders=25,0,0,nil,0,0
local pending={}
C_Timer={After=function(delay,fn)pending[#pending+1]={delay,fn}end}
local function flush()
 local cycles=0
 while #pending>0 do
  local now=pending;pending={}
  for _,v in ipairs(now)do v[2]() end
  cycles=cycles+1;assert(cycles<10,"unexpected timer recursion")
 end
end
function UnitLevel()return level end
function UnitRace()return "Dwarf","Dwarf",3 end
function UnitClass()return "Hunter","HUNTER",3 end
function UnitFactionGroup()return "Alliance" end
function UnitGUID()return guid end
function IsInInstance()return false end
function IsIndoors()return false end
function UnitXP()return 126000 end
function UnitXPMax()return 147500 end
function GetBuildInfo()return "1.60.1","71139" end
local SIM_ZF_MAP=50001 -- stand-in discovered by the simulated native map API; not a claimed real chart ID
local maps={[1446]={name="Tanaris",mapType=3},[1449]={name="Un'Goro Crater",mapType=3},
 [SIM_ZF_MAP]={name="Zul'Farrak",mapType=4,parentMapID=1446}}
C_Map.GetBestMapForUnit=function()return map end
C_Map.GetMapInfo=function(i)return maps[i] end
C_Map.GetMapChildrenInfo=function(i,kind)
 if i==1414 and kind==4 then return {{name="Zul'Farrak",mapID=SIM_ZF_MAP}} end
 return {}
end
C_Map.GetMapArtLayers=function(m)return {{layerWidth=512,layerHeight=256,tileWidth=256,tileHeight=256,minScale=1,maxScale=1}} end
C_Map.GetMapArtLayerTextures=function(m)return {m*10,m*10+1} end
C_Map.GetMapWorldSize=function()return 3500,3000 end
C_Map.HasUserWaypoint=function()return pin~=nil end
C_Map.GetUserWaypoint=function()return pin end
C_Map.SetUserWaypoint=function()writes=writes+1 end
C_Map.ClearUserWaypoint=function()writes=writes+1 end
C_SuperTrack={GetSuperTrackedQuestID=function()return native end,SetSuperTrackedQuestID=function()writes=writes+1 end}
AcceptQuest=function()writes=writes+1 end
C_QuestLog={
 IsQuestFlaggedCompleted=function()return false end, -- deliberately stale after native turn-in event
 IsOnQuest=function(id)for _,r in ipairs(held)do if r.questID==id then return true end end;return false end,
 GetNumQuestLogEntries=function()return #held,#held end,
 GetMaxNumQuestsCanAccept=function()return available end,
 GetInfo=function(i)return held[i] end,
 GetQuestRewardXP=function(q)return rewards[q] end,
 GetQuestUiMapID=function()return 1446 end,
 GetQuestsOnMap=function(m)mapQueries=mapQueries+1;return offers[m] or {} end,
 GetNextWaypointForMap=function(id,m)if C_QuestLog.IsOnQuest(id) and m==1446 then return .74,.45 end end,
 GetQuestObjectives=function(id)return objectives[id] end,
 AddQuestWatch=function()writes=writes+1 end,
}
AT.db={enabled=true,questHUDEnabled=true}
AT.HasPriorityWaypoint=function()return pin~=nil end
AT.GetQuestHUDManualFocus=function()return 0 end
AT.GetWalkingNavigationID=function()return native,"hud" end
AT.FocusQuestFromWorldMap=function()writes=writes+1 end
for _,s in ipairs({"DungeonCatalog","LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers","ForeverQuestFacts","EverlootDrops","NQTDB",
 "GuidedBatch","JourneyRecommendations","GuidedSequence","LevelGuideBatchView","LevelGuide"})do
 assert(loadfile("NQT/"..s..".lua"))("NQT",AT)
end


local H,P,A,T=96775,82084,96770,3042
local side,class="Horde",8
guid,map,level="Player-123-6870",1412,46
maps[1412]={name="Mulgore",mapType=3}
maps[1458]={name="Undercity",mapType=3}
function UnitFactionGroup()return side end
function UnitRace()return side=="Horde" and "Tauren" or "Human",side=="Horde" and "Tauren" or "Human",side=="Horde" and 6 or 1 end
function UnitClass()return class==8 and "Mage" or "Hunter",class==8 and "MAGE" or "HUNTER",class end
C_QuestLog.GetQuestUiMapID=function(id)if id==T then return SIM_ZF_MAP end end
C_QuestLog.IsQuestTrivial=function()return false end
local function row(id,done)
 local data=assert(AT.ForeverLevelGuideQuests[id])
 return {questID=id,level=data[2],title=data[9],isComplete=done and 1 or nil}
end
local function witness(id)
 local x=assert(AT.LevelGuideQuestGivers[id][1])
 return {questID=id,isQuestStart=true,startMapID=x[1],x=x[2],y=x[3],questGiverName=x[6]}
end
local oldPin={uiMapID=1412,position={GetXY=function()return .51,.49 end}}
pin=oldPin;native=266
held={row(T,true)};C_QuestLog.GetNextWaypointForMap=function()end
local hg,pg=witness(H),witness(P)
offers={[1412]={hg},[1458]={pg},[SIM_ZF_MAP]={{questID=A,isQuestStart=true}}}
local nativeReads={}
C_QuestLog.GetQuestRewardXP=function(q)nativeReads[q]=(nativeReads[q] or 0)+1;return rewards[q] end
rewards={[H]=4150,[P]=2750,[T]=1500,[A]=4600}
AT.ToggleLevelGuide();flush()
local w=assert(env.NQTLevelGuide)
local function event(e)w.scripts.OnEvent(w,e);flush()end
local function click(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
local function catalog()
 for _,x in ipairs(w.result.places)do if x.id=="dungeon:zul'farrak" then return x end end
end
local function assertCensus(offers,exact,ids)
 local d=assert(catalog())
 local expected={}
 for _,id in ipairs(ids)do expected[id]=true end
 assert(d.catalogCount==15 and d.heldCount==1 and d.available==offers and d.total==offers+1,"cataloged vs live count")
 local actual={}
 for _,r in ipairs(d.quests)do if r.confirmed then
  assert(expected[r.id] and r.exactXP==rewards[r.id],"wrong faction/class/status XP")
  actual[r.id]=true
 end end
 for id in pairs(expected)do assert(actual[id],"missing correct exact quest")end
 assert(w.rewardSummary and w.rewardSummary.availableXP==exact and w.rewardSummary.verifiedXP==exact,"visible dungeon XP must agree with eligible rows")
 assert(pin==oldPin and native==266 and writes==0 and not AT.char.levelGuideBatchPilotRecords)
 local zone=0
 for _,area in ipairs(w.result.places)do
  if area.kind=="zone" then
   for _,q in ipairs(area.quests)do if (q.id==H or q.id==P or q.id==A or q.id==T) and q.confirmed then zone=zone+1 end end
  end
 end
 assert(zone==0,"dungeon XP double counted in zones")
end
click(w.tabs.dungeons);w.search:SetText("Zul'Farrak")
for _,a in ipairs(w.areas)do if a:IsShown() and a.place and a.place.id=="dungeon:zul'farrak" then click(a);break end end
if w.inQuestLog:GetChecked() then w.inQuestLog:SetChecked(false);click(w.inQuestLog) end
assertCensus(2,8400,{H,P,T})
rewards[H],rewards[P]=2700,6150;event("QUEST_LOG_UPDATE")
assertCensus(2,10350,{H,P,T})
class=3;event("QUEST_LOG_UPDATE");assertCensus(1,4200,{H,T})
side,class,guid="Alliance",8,"Player-123-6901";event("PLAYER_ENTERING_WORLD");assertCensus(1,6100,{A,T})
print("PASS Zul'Farrak catalog/live counts, known native rewards, class/faction controls, no duplicate zone XP or navigation changes")
