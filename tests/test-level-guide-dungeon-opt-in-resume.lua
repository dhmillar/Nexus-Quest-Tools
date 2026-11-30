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
local OUT,SECOND,ZF=8366,8365,2768
local function knownRow(i,v)
 local d=assert(AT.ForeverLevelGuideQuests[i])
 return {questID=i,title=d[9],level=d[2],isComplete=v}
end
local function knownOffer(id)
 local giver=assert(AT.LevelGuideQuestGivers[id][1]);assert(giver[1]==1446)
 return {questID=id,isQuestStart=true,startMapID=giver[1],x=giver[2],y=giver[3],questGiverName=giver[6]}
end
local w,f,area
local function bind()
 w=assert(env.NQTLevelGuide); f=assert(w.batchView);area=assert(f.areaPicker)
end
local function click(b)
 assert(b and b:IsShown() and b.scripts.OnClick,"missing visible button")
 b.scripts.OnClick(b,"LeftButton")
end
local function row(q)
 for _,r in ipairs(f.rows)do if r:IsShown() and r.info.id==q then return r end end
end
local function region(id)
 for _,r in ipairs(area.rows)do if r:IsShown() and r.item and r.item.id==id then return r end end
end
local function areaBack()
 for _,widget in ipairs(frames) do
  if widget.parent==area and widget.caption and widget.caption:GetText()=="Journey" then click(widget);return end
 end
 error("no Journey back button")
end
local function event(e,i)w.scripts.OnEvent(w,e,i);flush()end
local function reload()
 AT.ToggleLevelGuide()
 assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)
 AT.ToggleLevelGuide();bind()
end
local manual=0
AT.GetQuestHUDManualFocus=function()return manual end
AT.GetWalkingNavigationID=function()return manual,"hud" end
AT.FocusQuestFromWorldMap=function(q)manual,native=q,q;return true end
AT.GetNativeQuestRoutePointForMap=function(id,m)if id==OUT and m==1446 then return .74,.45 end end
held={knownRow(OUT,false)}
offers[1446]={knownOffer(SECOND),knownOffer(ZF)}
objectives[OUT]={{type="monster",npcID=7855,numRequired=10,numFulfilled=9,text="Southsea Pirate slain: 9/10",finished=false}}
rewards[OUT]=assert(AT.NQTDB.GuideMeasuredQuestXP[OUT][50])
rewards[ZF]=6400 -- a native XP API simulation, not an observed game payout
available=1
AT.ToggleLevelGuide();bind()
assert(w.result.currentMap==1446 and f:IsShown() and f.dungeon.caption:GetText()=="Dungeons: off")
assert(not AT.char.levelGuideBatchPilotRecords and f.nextQuest==OUT and manual==0 and writes==0)
assert(row(OUT).info.status=="objectives" and row(SECOND).info.status=="waiting_for_space" and not row(ZF))
click(f.bestAreas);assert(not region("dungeon:zul'farrak"));areaBack()
click(f.dungeon)
assert(f.dungeon.caption:GetText()=="Dungeons: on" and row(ZF).info.status=="waiting_for_space")
click(f.bestAreas)
local zr=assert(region("dungeon:zul'farrak"))
assert(zr.item.verified==0 and zr.item.confirmed==1 and #zr.item.blocked==1)
click(zr.preview)
assert(region(ZF).detail:GetText():find("Starts in Tanaris",1,true) and region(ZF).detail:GetText():find("Waiting for quest-log space",1,true))
assert(not AT.char.levelGuideBatchPilotRecords and manual==0 and writes==0 and not requests)
areaBack()
click(f.start)
local function saved() return assert(AT.char.levelGuideBatchPilotRecords[guid]) end
assert(saved().dungeons and #saved().ids==3)
click(row(SECOND).skip)
assert(saved().skipped[SECOND] and row(SECOND).info.status=="skipped")
click(f.trackNext)
assert(manual==OUT and native==OUT and writes==0 and f.trackNext.caption:GetText()=="Focused")
pin={uiMapID=1446,position={GetXY=function()return .61,.61 end}}
event("USER_WAYPOINT_UPDATED")
assert(not f.trackNext:IsShown() and f.mapNext:IsShown())
click(f.mapNext)
assert(openToMap==1446 and manual==OUT and native==OUT and pin and writes==0)
local built=saved().batch
local function assertUnchangedPlan()
 assert(saved().batch==built and saved().map==1446 and #saved().ids==3 and saved().skipped[SECOND])
 assert(manual==OUT and native==OUT and pin and writes==0)
end
reload();assert(f.resume:IsShown() and not f.nextQuest and f.dungeon.caption:GetText()=="Dungeons: on")
local before=mapQueries
click(f.dungeon)
assert(f.dungeon.caption:GetText()=="Dungeons: off" and f.resume:IsShown() and not f.nextQuest and row(ZF).info.status=="dungeon_opt_in")
assertUnchangedPlan()
assert(mapQueries==before,"a choice redrawn from known live evidence should not rescan the world")
assert(saved().dungeons==false,"explicit dungeon opt-out was not saved and silently reverts on login")
reload();assert(f.resume:IsShown() and not f.nextQuest and f.dungeon.caption:GetText()=="Dungeons: off")
click(f.resume)
assert(f.nextQuest==OUT and row(ZF).info.status=="dungeon_opt_in" and not f.trackNext:IsShown())
click(f.dungeon)
assert(saved().dungeons==true and row(ZF).info.status=="waiting_for_space" and f.nextQuest==OUT)
assertUnchangedPlan()
reload();assert(f.resume:IsShown() and f.dungeon.caption:GetText()=="Dungeons: on" and not f.nextQuest)
click(f.resume);assert(f.nextQuest==OUT and row(ZF).info.status=="waiting_for_space")
assertUnchangedPlan()
-- An old saved plan built with dungeons off has no dungeon IDs. Enabling only
-- changes the preference; new tasks must wait for an explicit local rebuild.
local previous=assert(AT.GuidedBatchModel.Create(guid,"outdoor-only",1446,{OUT,SECOND},false,"quick"))
AT.char.levelGuideBatchPilotRecords[guid]=assert(AT.GuidedBatchModel.Save(previous))
reload()
assert(f.resume:IsShown() and f.dungeon.caption:GetText()=="Dungeons: off" and not row(ZF))
click(f.dungeon)
assert(saved().dungeons and #saved().ids==2 and not row(ZF) and saved().strategy=="quick" and f.resume:IsShown())
click(f.resume);assert(not row(ZF))
click(f.start);assert(#saved().ids==3 and row(ZF) and saved().dungeons and saved().strategy=="quick")
assert(writes==0 and manual==OUT and native==OUT and pin)
print("PASS stable-release combined Journey acceptance: cold first-open, true log full, real held resume, dungeon toggle survives reload, existing focus/pin preserved, exact read-only map and area previews, explicit-only Rebuild")
