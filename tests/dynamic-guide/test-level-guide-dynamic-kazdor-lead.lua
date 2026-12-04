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


local QUEST,PRIOR=80411,80526
local class,done,locale=4,{}, "enUS"
function UnitClass()return "Rogue","ROGUE",class end
function GetLocale()return locale end
C_QuestLog.IsQuestFlaggedCompleted=function(id)return done[id]==true end
C_QuestLog.IsQuestDisabledForSession=function()return false end
offers[SIM_ZF_MAP]={{questID=QUEST,isQuestStart=true}}
rewards[QUEST]=4300
local kept={uiMapID=1446,position={GetXY=function()return .53,.55 end}}
pin,native=kept,266
AT.ToggleLevelGuide();flush()
local w=assert(env.NQTLevelGuide)
local function click(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
local function refresh() w.scripts.OnEvent(w,"QUEST_LOG_UPDATE");flush() end
click(w.tabs.dungeons)
w.search:SetText("Zul'Farrak")
for _,a in ipairs(w.areas) do if a:IsShown() and a.place and a.place.name=="Zul'Farrak" then click(a);break end end
local function row()
 for _,r in ipairs(w.quests)do if r:IsShown() and r.record and r.record.id==QUEST then return r end end
end
assert(not row() or row().record.locked,"unmet quest cannot be offered")
done[PRIOR]=true;refresh()
local lead=assert(row(),"missing proven Fahrad lead in current dungeon browser")
assert(not lead.record.confirmed and lead.record.status=="Recorded start" and not lead.waypoint:IsShown())
assert(lead.detail:GetText():find("Fahrad at Ravenholdt Manor",1,true))
click(lead)
assert(w.heroAction:GetText():find("Confirm in game",1,true) and not openToMap and not requests)
assert((w.rewardSummary and w.rewardSummary.availableXP or 0)==0 and not AT.TrackLevelGuideGiver(lead.record,true))
locale="deDE";refresh();assert(not row())
locale="enUS";class=8;refresh();assert(not row())
class=4;done[QUEST]=true;refresh();assert(not row())
assert(pin==kept and native==266 and writes==0 and not openToMap)
print("PASS eligible Rogue sees only an advisory pickup lead outside Zul'Farrak without changing rankings or navigation")

-- The quest uses the same item as #80453, but #80453 is a distinct
-- step for Zan Shivsprocket; the Talisman goal must stay exact-ID scoped.
local quest=AT.ForeverLevelGuideQuests[QUEST]
assert(quest[10][1][2]==217609 and AT.ForeverLevelGuideQuests[80453][10][1][2]==217609)
AT.ToggleLevelGuide();AT.char={};guid="Player-123-5307"
class=4;done[QUEST]=nil;held={{questID=QUEST,title=quest[9],level=50,isComplete=false}}
C_QuestLog.GetNextWaypointForMap=nil
AT.ToggleLevelGuide();flush();click(w.tabs.dungeons)
w.search:SetText("Zul'Farrak")
for _,a in ipairs(w.areas) do if a:IsShown() and a.place and a.place.name=="Zul'Farrak" then click(a);break end end
refresh()
if w.inQuestLog:GetChecked() then w.inQuestLog:SetChecked(false);click(w.inQuestLog) end
local active=assert(row(),"held Kazdor should stay listed")
click(active)
local function hasVisibleText(s)
 for _,font in ipairs(fonts) do
  if font:IsShown() and font:GetText():find(s,1,true) then return true end
 end
end
assert(hasVisibleText("Enter Zul'Farrak alone and recover the Talisman"),
 "held Rogue with cold objectives cannot see the actual Talisman task")
objectives[QUEST]={{type="item",itemID=217609,numFulfilled=0,numRequired=1,finished=false,text="Talisman of Kazdor: 0/1"}}
refresh()
assert(AT.GetLevelGuideActionText(assert(row()).record)=="Next objective: Talisman of Kazdor: 0/1")
objectives[QUEST]=nil
held[1].isComplete=1;refresh()
assert(row() and row().record.status=="Turn in" and row().heldTrack=="waypoint")
if row().waypoint:IsShown() then click(row().waypoint) end
assert(AT.GetLevelGuideActionText(row().record)=="Turn in to Fahrad at Ravenholdt Manor.")
assert(hasVisibleText("Turn in to Fahrad at Ravenholdt Manor."))
assert(not AT.GetLevelGuideActionText({id=80453,status="Turn in",held=true}):find("Fahrad",1,true))
assert(pin==kept and writes==0 and not openToMap)
print("PASS #80411 held instructions and exact hand-in; native text precedence and no confusion with #80453")
