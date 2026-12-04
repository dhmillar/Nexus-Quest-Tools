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
function UnitGUID(unit)if unit=="player" then return guid end end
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
do

local SHADRA,PRIOR,DUROTAR,HINTERLANDS=2937,790,1411,1425
local actorID=3188
function UnitFactionGroup()return "Horde" end
function UnitRace()return "Troll","Troll",8 end
function UnitClass()return "Hunter","HUNTER",3 end
function UnitGUID(unit)
 if unit=="npc" then return "Creature-0-1-0-0-"..actorID.."-000001" end
 if unit=="player" then return guid end
end
function GetLocale()return "deDE" end
local active,hasPoint=false,false
function UnitName(unit)if unit=="npc" and active then return "Lokalisierter Gadrin" end end
function GetServerTime()return 25000 end
maps[DUROTAR]={name="Durotar",mapType=3};maps[HINTERLANDS]={name="The Hinterlands",mapType=3};maps[1432]={name="Loch Modan",mapType=3}
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=SHADRA end
C_QuestLog.GetAllCompletedQuestIDs=function()return {PRIOR} end
C_QuestLog.GetQuestUiMapID=function(q)if q==SHADRA then return HINTERLANDS end end
C_QuestLog.GetNextWaypointForMap=function(q,m)if q==SHADRA and m==HINTERLANDS and hasPoint then return .37,.72 end end
C_QuestLog.IsQuestDisabledForSession=function()return false end
C_QuestLog.ReadyForTurnIn=function()return false end
GossipFrame={IsShown=function()return active end}
C_GossipInfo={GetAvailableQuests=function()
 if active then
  local d=assert(AT.ForeverLevelGuideQuests[SHADRA])
  return {{questID=SHADRA,title=d[9],questLevel=d[2],isIgnored=false,isTrivial=false}}
 end
 return {}
end}
local ownPin={uiMapID=DUROTAR,position={GetXY=function()return .27,.45 end}}
local w,j
local function event(e,q)
 assert(w.events[e],e);w.scripts.OnEvent(w,e,q);flush()
end
for index,scenario in ipairs({"open","closed","departed","wrong-actor"})do
 local valid=scenario=="open" or scenario=="closed"
 if w then AT.ToggleLevelGuide();flush() end
 AT.char={};guid=valid and "Player-123-7531" or "Player-123-7532"
 actorID=scenario~="wrong-actor" and 3188 or 3142
 map,level,native,pin=DUROTAR,53,224,ownPin
 active,hasPoint,openToMap=false,false,nil
 held,offers,objectives={},{},{}
 AT.ToggleLevelGuide();flush();w=assert(env.NQTLevelGuide);j=w.batchView
 active=true;event("GOSSIP_SHOW")
 assert(j.nextQuest==SHADRA and j.nextStatus=="pick_up","native shown offer missing")
 if scenario=="closed" or scenario=="departed" then
  assert(j.mapNext:IsShown());j.mapNext.scripts.OnClick(j.mapNext,"LeftButton");flush()
  assert(openToMap==map,"pickup Map did not open the verified giver chart")
  openToMap=nil;AT.ToggleLevelGuide();flush();assert(not w:IsShown())
  if scenario=="departed" then local prior=map;map=1432;event("ZONE_CHANGED_NEW_AREA");map=prior;event("ZONE_CHANGED_NEW_AREA") end
 end
 local d=AT.ForeverLevelGuideQuests[SHADRA]
 held={{questID=SHADRA,title=d[9],level=d[2],isComplete=false}}
 local obj={type="item",itemID=9324,numRequired=1,numFulfilled=0,finished=false,text="Shadra's Venom: 0/1"}
 objectives[SHADRA]={obj}
 active=false;event("QUEST_ACCEPTED",SHADRA)
 if not w:IsShown() then assert(not openToMap);AT.ToggleLevelGuide();flush();w=assert(env.NQTLevelGuide);j=w.batchView end
 map=1432;event("ZONE_CHANGED_NEW_AREA")
 assert(not j.localHeldPreview and not openToMap,"intermediate chart cannot adopt Shadra")
 map=HINTERLANDS;event("ZONE_CHANGED_NEW_AREA")
 assert(not j.localHeldPreview,"chart alone does not prove the exact objective")
 hasPoint=true;obj.itemID=6287;event("QUEST_LOG_UPDATE")
 assert(not j.localHeldPreview,"wrong exact item metadata cannot authorize scoped cross-chart continuation")
 obj.itemID=9324;event("QUEST_LOG_UPDATE")
 if valid then
  assert(j.localHeldPreview and j.nextQuest==SHADRA and j.nextStatus=="objectives","verified Shadra handoff did not resume at the exact live goal")
  assert(j.mapNext:IsShown() and not j.trackNext:IsShown() and not openToMap)
  j.mapNext.scripts.OnClick(j.mapNext,"LeftButton");flush()
  assert(openToMap==HINTERLANDS,"passive Map click opens only the exact live objective chart")
  openToMap=nil;hasPoint=false
  j.mapNext.scripts.OnClick(j.mapNext,"LeftButton");flush()
  assert(not openToMap and not j.localHeldPreview,"old click replayed a withdrawn native waypoint")
 else assert(not j.localHeldPreview and not openToMap,"different live actor inherited the scoped transition") end
 held={};event("QUEST_REMOVED",SHADRA)
 assert(not j.localHeldPreview and not AT.char.levelGuideBatchPilotRecords and pin==ownPin and native==224 and writes==0)
end
print("PASS Shadra exact localized Gadrin offer, cross-chart live objective, identity and stale click protection, no saved plan or waypoint changes")

AT.ToggleLevelGuide();flush()
end
do

local HEART,PRIOR,ORGRIMMAR,BLASTED=91548,91547,1454,1419
local actorID=3326
function UnitFactionGroup()return "Horde" end
function UnitRace()return "Undead","Scourge",5 end
function UnitClass()return "Warlock","WARLOCK",9 end
function UnitGUID(unit)
 if unit=="npc" then return "Creature-0-1-0-0-"..actorID.."-000001" end
 if unit=="player" then return guid end
end
function GetLocale()return "deDE" end
local active,hasPoint=false,false
function UnitName(unit)if unit=="npc" and active then return "Lokalisierter Zevrost" end end
function GetServerTime()return 25000 end
maps[ORGRIMMAR]={name="Orgrimmar",mapType=3};maps[BLASTED]={name="Blasted Lands",mapType=3};maps[1432]={name="Loch Modan",mapType=3}
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=HEART end
C_QuestLog.GetAllCompletedQuestIDs=function()return {PRIOR} end
C_QuestLog.GetQuestUiMapID=function(q)if q==HEART then return BLASTED end end
C_QuestLog.GetNextWaypointForMap=function(q,m)if q==HEART and m==BLASTED and hasPoint then return .37,.72 end end
C_QuestLog.IsQuestDisabledForSession=function()return false end
C_QuestLog.ReadyForTurnIn=function()return false end
GossipFrame={IsShown=function()return active end}
C_GossipInfo={GetAvailableQuests=function()
 if active then
  local d=assert(AT.ForeverLevelGuideQuests[HEART])
  return {{questID=HEART,title=d[9],questLevel=d[2],isIgnored=false,isTrivial=false}}
 end
 return {}
end}
local ownPin={uiMapID=ORGRIMMAR,position={GetXY=function()return .27,.45 end}}
local w,j
local function event(e,q)
 assert(w.events[e],e);w.scripts.OnEvent(w,e,q);flush()
end
for index,scenario in ipairs({"open","closed","departed","wrong-actor"})do
 local valid=scenario=="open" or scenario=="closed"
 if w then AT.ToggleLevelGuide();flush() end
 AT.char={};guid=valid and "Player-123-7533" or "Player-123-7534"
 actorID=scenario~="wrong-actor" and 3326 or 3142
 map,level,native,pin=ORGRIMMAR,53,224,ownPin
 active,hasPoint,openToMap=false,false,nil
 held,offers,objectives={},{},{}
 AT.ToggleLevelGuide();flush();w=assert(env.NQTLevelGuide);j=w.batchView
 active=true;event("GOSSIP_SHOW")
 assert(j.nextQuest==HEART and j.nextStatus=="pick_up","native shown offer missing")
 if scenario=="closed" or scenario=="departed" then
  assert(j.mapNext:IsShown());j.mapNext.scripts.OnClick(j.mapNext,"LeftButton");flush()
  assert(openToMap==map,"pickup Map did not open the verified giver chart")
  openToMap=nil;AT.ToggleLevelGuide();flush();assert(not w:IsShown())
  if scenario=="departed" then local prior=map;map=1432;event("ZONE_CHANGED_NEW_AREA");map=prior;event("ZONE_CHANGED_NEW_AREA") end
 end
 local d=AT.ForeverLevelGuideQuests[HEART]
 held={{questID=HEART,title=d[9],level=d[2],isComplete=false}}
 local obj={type="item",itemID=246780,numRequired=1,numFulfilled=0,finished=false,text="Heart of Vek'zol: 0/1"}
 objectives[HEART]={obj}
 active=false;event("QUEST_ACCEPTED",HEART)
 if not w:IsShown() then assert(not openToMap);AT.ToggleLevelGuide();flush();w=assert(env.NQTLevelGuide);j=w.batchView end
 map=1432;event("ZONE_CHANGED_NEW_AREA")
 assert(not j.localHeldPreview and not openToMap,"intermediate chart cannot adopt Vek'zol")
 map=BLASTED;event("ZONE_CHANGED_NEW_AREA")
 assert(not j.localHeldPreview,"chart alone does not prove the exact objective")
 hasPoint=true;obj.itemID=246770;event("QUEST_LOG_UPDATE")
 assert(not j.localHeldPreview,"wrong exact item metadata cannot authorize scoped cross-chart continuation")
 obj.itemID=246780;event("QUEST_LOG_UPDATE")
 if valid then
  assert(j.localHeldPreview and j.nextQuest==HEART and j.nextStatus=="objectives","verified Vek'zol handoff did not resume at the exact live goal")
  assert(j.mapNext:IsShown() and not j.trackNext:IsShown() and not openToMap)
  j.mapNext.scripts.OnClick(j.mapNext,"LeftButton");flush()
  assert(openToMap==BLASTED,"passive Map click opens only the exact live objective chart")
  openToMap=nil;hasPoint=false
  j.mapNext.scripts.OnClick(j.mapNext,"LeftButton");flush()
  assert(not openToMap and not j.localHeldPreview,"old click replayed a withdrawn native waypoint")
 else assert(not j.localHeldPreview and not openToMap,"different live actor inherited the scoped transition") end
 held={};event("QUEST_REMOVED",HEART)
 assert(not j.localHeldPreview and not AT.char.levelGuideBatchPilotRecords and pin==ownPin and native==224 and writes==0)
end
print("PASS Vek'zol exact localized Zevrost offer, cross-chart live objective, identity and stale click protection, no saved plan or waypoint changes")

end
