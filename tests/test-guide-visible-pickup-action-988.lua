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
 function obj:CreateFontString() local f=object();f.parent=self;fonts[#fonts+1]=f;return f end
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
local A,B,SKIP,REMOTE=91758,91772,91752,8366
map,level=1429,4
maps[1429]={name="Elwynn Forest",mapType=3}
maps[1436]={name="Westfall",mapType=3}
C_Map.GetQuestUiMapID=function()return 1429 end
C_QuestLog.GetQuestUiMapID=function(q)return q==REMOTE and 1446 or 1429 end
local clock=25000
function GetServerTime()clock=clock+1;return clock end
local manual=224
AT.GetQuestHUDManualFocus=function()return manual end
AT.GetWalkingNavigationID=function()return manual,"hud" end
C_QuestLog.IsQuestFlaggedCompleted=function(id)return id~=A and id~=B and id~=SKIP and id~=REMOTE end
local function real(id,completed)
 local d=assert(AT.ForeverLevelGuideQuests[id])
 return {questID=id,title=d[9],level=d[2],isComplete=completed}
end
local function offer(id)
 local g=assert(AT.LevelGuideQuestGivers[id][1]);assert(g[1]==1429)
 return {questID=id,isQuestStart=true,startMapID=g[1],x=g[2],y=g[3],questGiverName=g[6]}
end
local w,j
local function getLine()
 for _,font in ipairs(fonts)do
  if font.parent==j and font.point and font.point[1]=="TOPLEFT" and font.point[3]==-61 then return font:GetText() end
 end
 error("no actual Next Action label in Journey frame")
end
local function button(b)
 assert(b and b:IsShown() and b.scripts.OnClick)
 b.scripts.OnClick(b,"LeftButton")
end
local function row(id)
 for _,r in ipairs(j.rows)do if r:IsShown() and r.info.id==id then return r end end
end
local function event(e,id)
 assert(w.events[e],"window has no live event listener for "..e)
 w.scripts.OnEvent(w,e,id);flush()
end
local function saved()return assert(AT.char.levelGuideBatchPilotRecords[guid]) end
local function open()
 AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);j=w.batchView
end
local function noWrites()
 assert(writes==0 and pin and native==224 and manual==224 and not requests)
end

guid,map,level="Player-123-5691",1436,14
local STEW,OATS=36,151
local talking=false
GossipFrame={IsShown=function()return talking end}
C_GossipInfo={}
local reportedReady=false
local softDisabled=false
local readsWithoutPin=0
C_QuestLog.GetQuestUiMapID=function()return 1436 end
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=STEW and q~=OATS end
C_QuestLog.ReadyForTurnIn=function(q)return q==OATS and reportedReady end
C_QuestLog.IsQuestDisabledForSession=function(q)return q==OATS and softDisabled end
C_QuestLog.GetQuestWatchType=function()return nil end
C_QuestLog.GetNumQuestWatches=function()return 0 end
C_QuestLog.AddQuestWatch=function()return true end
AT.db.autoFocus=false
AT.HasPriorityWaypoint=function()return pin~=nil end
C_SuperTrack.SetSuperTrackedQuestID=function(q)native=q;readsWithoutPin=readsWithoutPin+1;return true end
assert(loadfile("NQT/Quests.lua"))("NQT",AT)
assert(loadfile("NQT/Walking.lua"))("NQT",AT)
local m=1436
local function vec(x,y)return {GetXY=function()return x,y end}end
CreateVector2D=vec
C_Map.GetPlayerMapPosition=function(i)if i==m then return vec(.550,.220) end end
C_Map.GetMapInfo=function(i)return maps[i]end
openToMap=nil;requests=false
offers={}
talking=false
native=0
pin=nil
held={real(STEW,1)}
open()
assert(not j.start and not AT.char.levelGuideBatchPilotRecords and j.nextQuest==STEW)
held={};event("QUEST_TURNED_IN",STEW)
talking=true
UnitName=function(unit)if talking and unit=="npc" then return "Verna Furlbrow" end end
C_GossipInfo.GetAvailableQuests=function()
 return talking and {{questID=OATS,title="Poor Old Blanchy",questLevel=14,isIgnored=false,isTrivial=false}} or {}
end
event("GOSSIP_SHOW")
assert(j.nextQuest==OATS and j.nextStatus=="pick_up")
assert(j:IsShown() and not j.start)
local pickupHint,actor=false,false
for _,font in ipairs(fonts) do
 if font.parent==j and font:IsShown() then
  local value=font:GetText() or ""
  assert(not value:lower():find("rebuild journey",1,true),value)
  if value:find("Accept from Verna Furlbrow",1,true) then actor=true end
  if value=="Accept the quest in game to continue." or value=="Map previews the pickup without changing your tracking." then pickupHint=true end
 end
end
assert(actor,"the live action should name Verna Furlbrow")
assert(pickupHint,"the live guide must explain the pickup instead of warning about missing routing")

held={real(OATS,false)}
local oat={type="item",itemID=1528,numRequired=8,numFulfilled=1,finished=false,text="Handful of Oats: 1/8"}
objectives={[OATS]={oat}}
talking=false;event("QUEST_ACCEPTED",OATS)
assert(j.nextQuest==OATS and j.nextStatus=="objectives" and j.trackNext:IsShown() and not j.mapNext:IsShown())
assert(readsWithoutPin==0 and native==0 and not AT.GetQuestHUDManualFocus() and not AT.char.levelGuideBatchPilotRecords,
 "in-session continuation must not activate navigation until the user clicks")
local existing={uiMapID=1436,position=vec(.55,.1)}
pin=existing;event("USER_WAYPOINT_UPDATED")
assert(j.nextQuest==OATS and j.mapNext:IsShown() and not j.trackNext:IsShown())
j.trackNext.scripts.OnClick(j.trackNext,"LeftButton")
assert(pin==existing and readsWithoutPin==0 and not AT.GetQuestHUDManualFocus())
button(j.mapNext)
assert(openToMap==1436 and pin==existing and readsWithoutPin==0)
openToMap=nil;requests=false
pin=nil;event("USER_WAYPOINT_UPDATED")
assert(j.trackNext:IsShown())
softDisabled=true -- changed before the coalesced event or click
button(j.trackNext)
assert(not AT.GetQuestHUDManualFocus() and readsWithoutPin==0 and not AT.char.levelGuideBatchPilotRecords)
softDisabled=false;event("QUEST_LOG_UPDATE",OATS)
button(j.trackNext)
local tracking,source=AT.GetWalkingNavigationID()
assert(tracking==OATS and source=="hud" and readsWithoutPin==1 and not AT.char.levelGuideBatchPilotRecords)
local target,goals=AT.GetFocusedQuestRouteTargets(1436)
assert(target==OATS and #goals>0 and goals[1].map==1436,"explicit Track uses genuine standalone objective observations")
assert(not AT.GetLevelGuideRoutePoint() and pin==nil and writes==0)
-- Actual goal finishes with native ready evidence. The pending location
-- must leave the objective phase; existing hand-in UI may take over.
oat.numFulfilled,oat.finished,oat.text,reportedReady=8,true,"Handful of Oats: 8/8",true
event("QUEST_LOG_UPDATE",OATS)
assert(j.nextQuest~=OATS or j.nextStatus~="objectives")
assert(not AT.char.levelGuideBatchPilotRecords and writes==0)
held={};event("QUEST_TURNED_IN",OATS)
assert(not j.nextQuest and not j.trackNext:IsShown() and not AT.char.levelGuideBatchPilotRecords and writes==0)
print("PASS #151 direct accepted continuation: exact existing Oats targets only on Track, user map pin/stale rejection, and credited objective completion")
