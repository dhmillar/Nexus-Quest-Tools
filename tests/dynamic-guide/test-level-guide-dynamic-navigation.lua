local AT={char={}}
local held, completed, turned, offered=false,false,false,false
UnitLevel=function()return 40 end
UnitRace=function()return "Human","Human",1 end
UnitClass=function()return "Hunter","HUNTER",3 end
UnitFactionGroup=function()return "Alliance"end
C_Map={GetBestMapForUnit=function()return 1436 end,GetMapInfo=function(i)if i==1436 then return {name="Westfall",mapType=3} end end}
C_QuestLog={
 IsQuestFlaggedCompleted=function()return turned end,
 IsQuestTrivial=function()return true end,
 IsOnQuest=function()return held end,
 GetNumQuestLogEntries=function()return held and 1 or 0 end,
 GetInfo=function()return {questID=501,title="Report home",isComplete=completed and 1 or nil} end,
 GetQuestObjectives=function()return {{type="monster",finished=false,text="Boars slain: 1/4"}}end,
 GetQuestsOnMap=function()return offered and {{questID=501,isQuestStart=true}} or {} end,
}
AT.ForeverLevelGuideQuests={[501]={1,15,40,0,"ffffffffffffffff",5,1,0,"Report home",{{1,502,4}}}}
assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)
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
 function obj:CreateTexture() local o=object();o.parent=self;return o end
 function obj:CreateFontString() local o=object();o.parent=self;return o end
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




AT.db={enabled=true,questHUDEnabled=true}
local native=0
C_SuperTrack={GetSuperTrackedQuestID=function()return native end,SetSuperTrackedQuestID=function(id)native=id end}
local function load(f) assert(loadfile("NQT/"..f..".lua"))("NQT",AT) end
for _,f in ipairs({"DungeonCatalog","LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers","NQTDB","GuidedBatch","JourneyRecommendations","GuidedSequence","LevelGuideBatchView","Quests","Walking","LevelGuide"}) do load(f) end
local realBuild=AT.BuildLevelGuide


local q,auto,offer=86616,2877,95770
local region,level,faction,race,guid=40199,48,"Alliance",1,"Player-123-1010"
local log,done,watches={}, {}, {}
local mapOpened
local storePin,waypointWrites,acceptCalls=nil,0,0
local cap,activeOffer,dialog,allowed=25,false,nil,true
local currentMap=1425
local reroutePosition={}
UnitLevel=function()return level end
UnitClass=function()return "Hunter","HUNTER",3 end
UnitFactionGroup=function()return faction end
UnitRace=function()return "Human","Human",race end
UnitGUID=function()return guid end
IsInInstance=function()return false end
IsIndoors=function()return false end
C_Map.GetBestMapForUnit=function()return region end
C_Map.GetMapInfo=function(m)
 if m==40199 then return {mapType=5,name="Aerie Peak",parentMapID=1425} end
 if m==1425 then return {mapType=3,name="The Hinterlands"} end
 if m==1434 then return {mapType=3,name="Stranglethorn Vale"} end
 if m==1415 then return {mapType=2,name="Eastern Kingdoms"} end
end
C_Map.GetMapArtLayers=function(map)
 if map==1425 or map==1434 then return {{layerWidth=568,layerHeight=380,tileWidth=284,tileHeight=190}} end
end
C_Map.GetMapArtLayerTextures=function(map) if map==1425 or map==1434 then return {101,102,103,104} end end
C_Map.GetMapWorldSize=function()return 3000,2000 end
C_Map.GetPlayerMapPosition=function(map)if map==currentMap then return {GetXY=function()return .51,.53 end} end end
C_Map.HasUserWaypoint=function()return storePin~=nil end
C_Map.GetUserWaypoint=function()return storePin end
C_Map.SetUserWaypoint=function()waypointWrites=waypointWrites+1 end
C_Map.ClearUserWaypoint=function()waypointWrites=waypointWrites+1 end
C_Map.CanSetUserWaypointOnMap=function()return true end
C_QuestLog.IsOnQuest=function(id)for _,entry in ipairs(log) do if entry.questID==id then return true end end;return false end
C_QuestLog.IsQuestFlaggedCompleted=function(id)return done[id]==true end
C_QuestLog.IsQuestTrivial=function()return false end
C_QuestLog.IsQuestDisabledForSession=function(id)return id==offer and not allowed end
C_QuestLog.GetNumQuestLogEntries=function()return #log end -- first return only; heading included
C_QuestLog.GetMaxNumQuests=function()return cap end -- no GetMaxNumQuestsCanAccept in this fixture
C_QuestLog.GetInfo=function(i)return log[i] end
C_QuestLog.GetLogIndexForQuestID=function(id)for i,entry in ipairs(log) do if entry.questID==id then return i end end end
C_QuestLog.GetQuestsOnMap=function()return {} end -- no quest POI/available map offers
C_QuestLog.GetQuestUiMapID=function(id)if C_QuestLog.IsOnQuest(id) then return currentMap end end
C_QuestLog.GetDistanceSqToQuest=function(id)if id==auto then return 25*25,true elseif id==q then return 200*200,true end end
C_QuestLog.GetNextWaypointForMap=function(id,map)if C_QuestLog.IsOnQuest(id) and map==currentMap then return .58,.55 end end
C_QuestLog.GetNumQuestWatches=function()return 0 end
C_QuestLog.AddQuestWatch=function(id)watches[id]=1;return true end
C_QuestLog.GetQuestWatchType=function(id)return watches[id] end
C_QuestLog.RemoveQuestWatch=function(id)watches[id]=nil end
C_QuestLog.GetQuestRewardXP=function(id)return (id==q or id==offer) and 4550 or nil end
C_QuestLog.GetQuestObjectives=function(id)if C_QuestLog.IsOnQuest(id) then
 return {{type="item",numFulfilled=8,numRequired=12,finished=false,text="Objective progress: 8/12"}}
 end end
QuestFrameGreetingPanel={IsVisible=function() return dialog=="greeting" and activeOffer end}
GossipFrame={IsShown=function()return dialog=="gossip" and activeOffer end}
UnitName=function(u)if u=="questnpc" or u=="npc" then return "Kin'weelay" end end
GetNumAvailableQuests=function()return 1 end
GetAvailableQuestInfo=function()return false,0,false,false,offer end
GetAvailableTitle=function()return "Locating the Lost City" end
C_GossipInfo={GetAvailableQuests=function()return {{questID=offer,title="Locating the Lost City",questLevel=40}} end}
function WorldMapFrame:SetMapID(id) mapOpened=id end
AcceptQuest=function()acceptCalls=acceptCalls+1 end
C_QuestLog.SetSelectedQuest=function()acceptCalls=acceptCalls+1 end
local heldRow=function(id,title,lv,complete)
 return {questID=id,title=title,level=lv,isComplete=complete,isHeader=false}
end
local function button(obj)
 assert(obj and obj:IsShown() and obj.scripts.OnClick,"expected an actionable button")
 obj.scripts.OnClick(obj,"LeftButton")
end
local w,f
local function row(id)
 for _,r in ipairs(f.rows) do if r:IsShown() and r.info and r.info.id==id then return r end end
end
local function event(e,id) w.scripts.OnEvent(w,e,id) end
AT.db.autoFocus=true
log={heldRow(auto,"Skulk Rock Clean-up",48,false),heldRow(q,"Repurposed Totems",48,false)}
AT.RefreshQuests()
local owned,reason=AT.GetWalkingNavigationID()
assert(owned==auto and reason=="nearby" and native==auto,"fixture must start with real Rank Quest auto navigation: "..tostring(owned).."/"..tostring(reason).."/"..tostring(native))
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=assert(w.batchView)
assert(w.result.currentMap==1425 and row(q) and row(auto),"default Journey hid held objectives on Aerie Peak")
assert(w.inQuestLog:GetChecked() and not w.inQuestLog:IsShown(),"Browse setting stays saved and no longer blanks Journey")
assert(native==auto and waypointWrites==0 and acceptCalls==0,"opening never takes over active navigation")
-- Inspect a held quest in the separate Journey map. This selects the
-- embedded map/details only, not the route or native quest selection.
assert(f.chart and f.chart~=w.art and f.chart.baseArt and #f.chart.tiles==4,
 "Journey needs its own native chart tiles above the tab, not a hidden Browse reference")
assert(f.chart:GetWidth()>=180 and f.chart:GetHeight()>=180,
 "map and quest details need a useful visual footprint")
button(row(q).inspect)
assert(f.chart.questID==q and f.chart.journeyMarker and f.chart.pin:IsShown())
assert(f.detailTitle:GetText()=="Repurposed Totems" and f.detailBody:GetText():find("8/12",1,true))
assert(native==auto and waypointWrites==0 and acceptCalls==0 and not mapOpened)
button(row(q).inspect)

assert(not f.start and not f.resume and not f.finish,"live guide must not create obsolete planning controls")
assert(not w.tabs.zones and w.tabs.dungeons,"only Level Guide and Dungeons are top-level")
local trackID=f.nextQuest
local inspected=trackID==q and auto or q
button(row(inspected).inspect)
event("QUEST_LOG_UPDATE")
assert(f.chart.questID==inspected,"a live refresh must not discard the still-valid inspection")
assert(not AT.char.levelGuideBatchPilotRecords and waypointWrites==0 and acceptCalls==0)
button(row(inspected).inspect)
for _,size in ipairs({{750,526,160},{870,642,100},{1340,880,70}}) do
 w:SetSize(size[1],size[2]);w.scalePercent=size[3];w.layout();f:Update()
 local fullW,fullH=w.canvas:GetWidth()-30,w.canvas:GetHeight()-105
 local map=f.chart
 local rowX=f.rows[1].point[2]
 local mapX,mapY=map.point[4],map.point[5]
 local detailY=f.detailBody.point[3]
 assert(type(rowX)=="number" and rowX+f.rows[1]:GetWidth()+8<mapX,
    "quest row controls must stay inside the left rail")
 assert(mapX+map:GetWidth()+13<fullW and -mapY+map:GetHeight() < -detailY,
    "map must not draw over its detail section or outside Journey")
 assert(-detailY+f.detailBody:GetHeight()<=fullH,
    "map details must remain in bounds")
 assert(f.rows[1].text:GetWidth()>=95 and f.rows[1].inspect:GetWidth()<f.rows[1]:GetWidth(),
    "quest text and local preview hitbox must fit without covering Map/Track")
end
button(row(q).track)
assert(AT.GetQuestHUDManualFocus()==q and AT.GetWalkingNavigationID()==q,"explicit Journey Track did not take over same owned auto watch")
assert(not row(auto).track:IsShown(),"independent manual focus wins")
button(row(auto).map);assert(mapOpened==1425 and AT.GetQuestHUDManualFocus()==q and waypointWrites==0,"map inspection must not change navigation")
AT.ResumeNearestQuestTracking();assert(native==auto)
storePin={uiMapID=1425,position={GetXY=function()return .51,.7 end}}
event("USER_WAYPOINT_UPDATED")
assert(not row(q).track:IsShown() and AT.GetWalkingNavigationID()==-1 and waypointWrites==0)
assert(not AT.char.levelGuideBatchPilotRecords and acceptCalls==0)
print("PASS dynamic character Guide: passive inspection, resizing, explicit tracking, manual pin priority, no plan writes")

w:SetSize(1340,880);w.layout()
button(w.scaleButton)
assert(w.scaleMenu:IsShown() and w.scaleSlider:IsShown() and w.scaleMenu.parent==w)
assert(w.scaleSlider.minimum==70 and w.scaleSlider.maximum==160 and w.scaleSlider.thumb)
w.scaleSlider:SetValue(70)
local small=w.contentZoom
assert(w.scaleLabel:GetText()=="70%" and AT.db.levelGuideScale==70)
button(w.scaleUp)
assert(w.scaleLabel:GetText()=="75%" and w.contentZoom>small and AT.db.levelGuideScale==75)
button(w.scaleReset)
assert(w.scaleLabel:GetText()=="100%" and w.contentZoom>small and AT.db.levelGuideScale==100)
w:SetSize(750,526);w.layout();w.scaleSlider:SetValue(160)
assert(w.scaleLabel:GetText()=="160%" and w.scaleHint:GetText()=="Adjusted to fit this window")
assert(w.scaleMenu:IsShown() and AT.db.levelGuideScale==160)
assert(AT.GetWalkingNavigationID()==-1 and waypointWrites==0 and acceptCalls==0)
print("PASS real Guide scale controls change zoom, retain requested scale when viewport clamps, preserve pin")
