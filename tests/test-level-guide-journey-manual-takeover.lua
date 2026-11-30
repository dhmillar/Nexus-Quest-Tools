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
 function obj:CreateFontString() return object() end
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
local PICK,OTHER=91758,91752
map,level=1429,4
maps[1429]={name="Elwynn Forest",mapType=3}
C_Map.GetPlayerMapPosition=function(m)if m==1429 then return {GetXY=function()return .49,.41 end}end end
C_QuestLog.GetQuestUiMapID=function()return 1429 end
C_QuestLog.GetNextWaypointForMap=function(q,m)if C_QuestLog.IsOnQuest(q) and m==1429 then return .513,.418 end end
C_QuestLog.GetLogIndexForQuestID=function(q)for i,r in ipairs(held) do if r.questID==q then return i end end end
local watch={}
C_QuestLog.GetQuestWatchType=function(q)return watch[q] and 1 end
C_QuestLog.GetNumQuestWatches=function()return 0 end
C_QuestLog.AddQuestWatch=function(q)watch[q]=true;return true end
C_QuestLog.RemoveQuestWatch=function(q)watch[q]=nil;return true end
C_SuperTrack.SetSuperTrackedQuestID=function(q)native=q end
C_SuperTrack.SetSuperTrackedUserWaypoint=function()end
AT.db.autoFocus=false
local function entry(id)
 local d=assert(AT.ForeverLevelGuideQuests[id])
 return {questID=id,title=d[9],level=d[2]}
end
local g=assert(AT.LevelGuideQuestGivers[PICK][1])
assert(g[1]==1429 and g[5]==197 and g[6]=="Marshal McBride")
local offer={questID=PICK,isQuestStart=true,startMapID=g[1],x=g[2],y=g[3],questGiverName=g[6]}
held={entry(OTHER)};offers[1429]={offer}
objectives[OTHER]={{type="item",numFulfilled=0,numRequired=1,text="Elwynn Ledger: 0/1",finished=false}}
local stockClicks=0
QuestPOIButton_OnClick=function(p,key)
 if key=="LeftButton" and p.questID then native=p.questID;stockClicks=stockClicks+1 end
end
hooksecurefunc=function(o,k,after)
 if type(o)=="string" then o,k,after=_G,o,k end
 local original=o[k]
 o[k]=function(...)local v=original(...);after(...);return v end
end
function WorldMapFrame:GetMapID()return map end
for _,s in ipairs({"Quests","Walking","QuestMenu"})do assert(loadfile("NQT/"..s..".lua"))("NQT",AT)end
AT.InitQuestMenus();flush()
local miniTarget,worldTarget
AT.RefreshQuestRoute=function()miniTarget=AT.GetWalkingNavigationID()end
AT.RefreshWorldRoute=function()worldTarget=AT.GetWalkingNavigationID()end
local function click(button)
 assert(button and button:IsShown() and button.scripts.OnClick,"missing visible button")
 button.scripts.OnClick(button,"LeftButton")
end
local function check(id,why)
 local actual,reason=AT.GetWalkingNavigationID()
 assert(actual==id and reason==why,"walking target "..tostring(actual).."/"..tostring(reason).." expected "..id.."/"..why)
end
local w,f
local function open()
 AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView
end
local function row(q)
 for _,r in ipairs(f.rows)do if r:IsShown() and r.info.id==q then return r end end
end
local function clickNativeQuest(q)
 WorldMapFrame.shown=true  -- user opened the stock map, not an addon request
 QuestPOIButton_OnClick({questID=q,owningMap=WorldMapFrame},"LeftButton")
 WorldMapFrame.shown=false
 assert(AT.GetQuestHUDManualFocus()==q,"real stock map POI hook did not capture manual quest")
end
local function update(e,a,b)
 assert(w.events[e])
 w.scripts.OnEvent(w,e,a,b);flush()
end
open()
assert(native==0 and not AT.GetQuestHUDManualFocus() and not AT.GetLevelGuideRoutePoint() and writes==0 and stockClicks==0)
assert(row(PICK).info.status=="pick_up" and row(OTHER).info.status=="objectives")
click(f.start)
click(row(PICK).track)
assert(AT.GetLevelGuideRoutePoint()==PICK and row(PICK).track.caption:GetText()=="Focused")
check(PICK,"guide")
clickNativeQuest(OTHER)
check(OTHER,"hud") -- stock continues to route to the old pickup after the user's genuine map click
assert(not AT.GetLevelGuideRoutePoint() and native==OTHER and writes==0 and stockClicks==1)
assert(miniTarget==OTHER and worldTarget==OTHER,"both route consumers are notified of manual takeover")
local before=mapQueries;flush();assert(mapQueries==before,"manual ownership change must not scan the guide catalog")
assert(row(PICK).map:IsShown() and not row(PICK).track:IsShown() and row(OTHER).track.caption:GetText()=="Focused")
-- Choose the same quest now that it has been accepted; the log changed before
-- the coalesced acceptance redraw. Never keep walking back to its old giver.
assert(AT.ToggleQuestHUDManualFocus(OTHER));native=0
update("SUPER_TRACKING_CHANGED")
click(row(PICK).track);check(PICK,"guide")
held={entry(PICK),entry(OTHER)};offers[1429]={}
objectives[PICK]={{type="object",numFulfilled=0,numRequired=1,text="Find the kobold",finished=false}}
clickNativeQuest(PICK)
check(PICK,"hud");assert(not AT.GetLevelGuideRoutePoint())
update("QUEST_ACCEPTED",1,PICK)
assert(row(PICK).info.status=="objectives" and row(PICK).track.caption:GetText()=="Focused")
-- The Quest HUD selects a distinct held quest using its actual public click entry.
assert(AT.ToggleQuestHUDManualFocus(OTHER));check(OTHER,"hud")
assert(AT.ToggleQuestHUDManualFocus(OTHER));native=0
held={entry(OTHER)};offers[1429]={offer};update("QUEST_LOG_UPDATE")
click(row(PICK).track);check(PICK,"guide")
assert(AT.ToggleQuestHUDManualFocus(OTHER));check(OTHER,"hud")
assert(not AT.GetLevelGuideRoutePoint() and miniTarget==OTHER and worldTarget==OTHER)
assert(AT.ToggleQuestHUDManualFocus(OTHER));native=0;update("SUPER_TRACKING_CHANGED")
click(row(PICK).track);check(PICK,"guide")
local userPin={uiMapID=1429,position={GetXY=function()return .26,.42 end}}
pin=userPin;update("USER_WAYPOINT_UPDATED");check(-1,"waypoint")
clickNativeQuest(OTHER)
assert(pin==userPin and writes==0 and not AT.GetLevelGuideRoutePoint())
check(-1,"waypoint")
pin=nil;update("USER_WAYPOINT_UPDATED");check(OTHER,"hud")
-- Independent explicit Browse-created native waypoint is not Journey-owned.
assert(AT.ToggleQuestHUDManualFocus(OTHER));native=0
UiMapPoint={CreateFromCoordinates=function(m,x,y)return {uiMapID=m,position={GetXY=function()return x,y end}} end}
C_Map.SetUserWaypoint=function(p)writes=writes+1;pin=p end
C_Map.ClearUserWaypoint=function()writes=writes+1;pin=nil end
local browse=row(PICK).record
assert(AT.TrackLevelGuideGiver(browse));local browsePin=assert(pin)
assert(writes==1 and AT.IsLevelGuideNativeWaypoint(pin));check(PICK,"guide")
clickNativeQuest(OTHER)
assert(pin==browsePin and writes==1 and AT.IsLevelGuideNativeWaypoint(pin),"manual selection cannot clear an explicit distinct Browse waypoint")
assert(AT.char.levelGuideBatchPilotRecords[guid].ids[1]==OTHER and AT.db.autoFocus==false)
print("PASS real Journey guide pickup -> manual stock POI distinct/same quest takeover; explicit view, held action, and independent user/Browse pins protected")
