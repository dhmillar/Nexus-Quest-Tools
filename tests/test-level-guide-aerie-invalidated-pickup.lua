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
local T,F,ALTAR=86615,86620,2989
map,level=1425,41
maps[1425]={name="The Hinterlands",mapType=3}
offers[1425]={}
local db,w,j,h
local function current(id)
 local r=AT.BuildLevelGuide()
 for _,p in ipairs(r.places) do if p.id=="zone:1425" or p.map==1425 and p.kind=="zone" then
  if not id then return p end
  for _,q in ipairs(p.quests)do if q.id==id then return q,p end end
 end end
end
local function click(b)
 assert(b and b:IsShown() and b.scripts.OnClick)
 b.scripts.OnClick(b,"LeftButton")
end
local function event(e,q)w.scripts.OnEvent(w,e,q);flush()end
local function noTravel() assert(writes==0 and native==0 and not pin and not AT.GetActiveLevelGuideObject()) end
local faction,race="Alliance",3
UnitFactionGroup=function()return faction end
UnitRace=function()return race==3 and "Dwarf" or "Orc",race==3 and "Dwarf" or "Orc",race end
local earlier=false
C_QuestLog.IsQuestFlaggedCompleted=function(id)
 if id==ALTAR then return earlier end
 return id~=T and id~=F  -- deterministic UI page isolation; no other candidate evidence
end
assert(GetBuildInfo()=="1.60.1")
db=AT.NQTDB
assert(db.QuestFacts[T][1]==40 and db.QuestFacts[T][2]==41 and db.QuestFacts[F][1]==40 and db.QuestFacts[F][2]==41)
assert(not db.RecordedStartPrerequisites[T] and not db.RecordedStartPrerequisites[F],"order hypothesis cannot become a hard gate")
assert(AT.LevelGuideQuestGivers[T]==nil and AT.LevelGuideQuestGivers[F]==nil)
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);j=w.batchView
assert(j:IsShown() and not j.nextQuest and not j.start:IsShown() and not AT.char.levelGuideBatchPilotRecords)
noTravel()
local function cold(q,n,x,y)
 local r,p=current(q)
 assert(r and r.status=="Recorded start" and not r.confirmed and r.level==41 and r.min==40,
  "observed exact starter is missing from cold Browse or was promoted to a confirmed pickup: "..q)
 local g=r.giver
 assert(g and g.map==1425 and g.npc==n and g.x==x and g.y==y and g.displayOnly and p.available==0 and p.total==0 and p.xpKnown==0)
 assert(AT.GetLevelGuideJourneyTrackState(r,"pick_up")=="unavailable")
 assert(not AT.TrackLevelGuideGiver(r) and not AT.TrackLevelGuideGiver(r,true))
 return r,p
end
local r,p=cold(T,270054,.119,.468)
cold(F,5636,.098,.445)
w.ShowJourneyAreaInBrowser(p)
local function find(id)
 for _,v in ipairs(w.quests)do if v:IsShown() and v.record.id==id then return v end end
end
local first=assert(find(T));local second=assert(find(F))
assert(first.detail:GetText():find("Tove Redstone",1,true) and first.detail:GetText():find("Unverified lead",1,true))
assert(second.detail:GetText():find("Gryphon Master Talonaxe",1,true) and not first.waypoint:IsShown() and not second.waypoint:IsShown())
click(first)
assert(w.art.destination and w.art.destination.x==.119 and w.art.destination.y==.468)
noTravel()
faction,race="Horde",2
assert(not current(T) and not current(F),"Alliance observation must not create unsupported Horde lead")
faction,race="Alliance",3
local offeredName
UnitName=function(unit)if unit=="npc" then return offeredName end end
GossipFrame={IsShown=function()return offeredName~=nil end}
C_GossipInfo={GetAvailableQuests=function()return {{questID=F,title="Fledgling Rescue",questLevel=41}}end}
offeredName="Gryphon Master Talonaxe"
r=current(F)
assert(r.status=="Pick up" and r.confirmed and r.journeyOffers and r.giver.displayOnly)
assert(AT.GetLevelGuideJourneyTrackState(r,"pick_up")=="unverified" and not AT.TrackLevelGuideGiver(r),"current dialogue is not independently verified GPS coordinates")
offeredName=nil
local function live(q,n,x,y)
 offers[1425]={{questID=q,isQuestStart=true,startMapID=1425,x=x,y=y,questGiverName=n}}
 local row,p=current(q)
 assert(row.status=="Pick up" and row.confirmed and not row.giver.displayOnly and row.giver.nativeStart and row.giver.x==x and row.giver.y==y and p.available==1)
 assert(AT.GetLevelGuideJourneyTrackState(row,"pick_up")=="available")
end
live(F,"Gryphon Master Talonaxe",.101,.447)
live(T,"Tove Redstone",.12,.468)
held={{questID=F,title="Fledgling Rescue",level=51,isComplete=true}};offers[1425]={}
r=current(F)
assert(r.status=="Turn in" and r.held and r.level==51 and not r.giver,"real held native level wins without reclassifying the fallback level")
noTravel()
print("PASS .526 Aerie Peak: two observed cold map leads, no precondition/faction/rank/GPS guessing, actual local POIs supply tracking, live level and held hand-in preserved")
-- The exact live Fledgling Rescue offer was explicitly selected in Browse.
-- A later native session disable must retire the internal pickup route even
-- if no accept/removal event arrived and the guide is no longer visible.
held={};live(F,"Gryphon Master Talonaxe",.101,.447)
local confirmed=current(F)
assert(AT.TrackLevelGuideGiver(confirmed) and AT.GetLevelGuideRoutePoint()==F)
AT.ToggleLevelGuide()
C_QuestLog.IsQuestDisabledForSession=function(id)return id==T end
event("QUEST_POI_UPDATE")
assert(AT.GetLevelGuideRoutePoint()==F,"unrelated disabled quest must not steal tracking")
C_QuestLog.IsQuestDisabledForSession=function(id)return id==F end
event("QUEST_POI_UPDATE")
assert(not AT.GetLevelGuideRoutePoint(),"the guide still routes to a session-disabled Aerie Peak pickup")
noTravel()
