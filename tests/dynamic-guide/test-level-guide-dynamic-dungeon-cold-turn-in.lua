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
local Q,SKIP=2861,7068
map,level=1454,46
maps[1454]={name="Orgrimmar",mapType=3}
maps[1458]={name="Undercity",mapType=3}
maps[1445]={name="Dustwallow Marsh",mapType=3}
function UnitRace()return "Undead","Scourge",5 end
function UnitClass()return "Mage","MAGE",8 end
function UnitFactionGroup()return "Horde" end
function GetLocale()return "enUS" end
function IsInGroup()return true end
function GetNumGroupMembers()return 3 end
C_QuestLog.IsQuestTrivial=function()return false end -- fixture reflects a server-confirmed live offer's XP eligibility
C_QuestLog.GetQuestUiMapID=function()return 1445 end
C_QuestLog.GetAllCompletedQuestIDs=function()return {} end
local locationBlock=false
C_QuestLog.IsQuestDisabledForSession=function(q)return q==Q and locationBlock end
local candidates=assert(AT.LevelGuideQuestGivers[Q])
local org,uc=candidates[1],candidates[2]
assert(org[1]==1454 and org[5]==5885 and org[6]=="Deino")
assert(uc[1]==1458 and uc[5]==4568 and uc[6]=="Anastasia Hartwell")
local function give(id,g)
 g=g or assert(AT.LevelGuideQuestGivers[id][1])
 return {questID=id,isQuestStart=true,startMapID=g[1],x=g[2],y=g[3],questGiverName=g[6]}
end
offers[1454]={give(Q,org),give(SKIP)}
local oldPin={uiMapID=1454,position={GetXY=function()return .62,.53 end}}
pin=oldPin
AT.GetQuestHUDManualFocus=function()return 3514 end
AT.GetWalkingNavigationID=function()return -1,"waypoint" end
local w,f
local function click(b)
 assert(b and b:IsShown() and b.scripts.OnClick,"missing visible button")
 b.scripts.OnClick(b,"LeftButton")
end
local function event(e,q)
 assert(w.events[e])
 w.scripts.OnEvent(w,e,q);flush()
end
local function row(id)
 for _,r in ipairs(f.rows)do if r:IsShown() and r.info.id==id then return r end end
end
local function saved()return assert(AT.char.levelGuideBatchPilotRecords[guid])end
local function noWrites()
 assert(pin==oldPin and writes==0 and native==0 and AT.GetQuestHUDManualFocus()==3514)
end
local talking=false
C_GossipInfo={}
local MEDALLION=2991
local LIVE_ITEM=9471
guid,map,level="Player-123-5641",1419,47
maps[1419]={name="Blasted Lands",mapType=3}
function UnitFactionGroup()return "Alliance" end
function UnitRace()return "Dwarf","Dwarf",3 end
function UnitClass()return "Hunter","HUNTER",3 end
local inside,acceptedMed,finishedMed,genericReady=false,false,false,false
function IsInInstance()return inside,inside and "party" or "none" end
C_QuestLog.GetQuestUiMapID=function(q)
 if q==MEDALLION then return SIM_ZF_MAP end -- stale objective chart
end
C_QuestLog.IsOnQuest=function(q)return q==MEDALLION and acceptedMed end
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=MEDALLION or finishedMed end
C_QuestLog.IsQuestDisabledForSession=function()return false end
C_QuestLog.ReadyForTurnIn=function(q)return q==MEDALLION and genericReady end
C_QuestLog.IsComplete=C_QuestLog.ReadyForTurnIn
C_GossipInfo.GetAvailableQuests=function()
 if talking then return {{questID=MEDALLION,title="Nekrum's Medallion",questLevel=47}} end
 return {}
end
offers,held,objectives={},{},{}
rewards[MEDALLION]=4550 -- illustrative value returned by the native test reader
local nativeProgress,continue,haveActor,fromPlayer=false,false,false,false
local currentID=MEDALLION
QuestFrameProgressPanel={IsVisible=function()return nativeProgress end}
QuestFrameCompleteButton={IsVisible=function()return nativeProgress end}
QuestFrameRewardPanel=nil
UnitExists=function(unit)return unit=="questnpc" and haveActor end
UnitIsPlayer=function(unit)if unit=="questnpc" then return fromPlayer end end
UnitName=function(unit)
 if unit=="npc" and talking or unit=="questnpc" and haveActor then return "Thadius Grimshade" end
end
GetQuestID=function()return currentID end
IsQuestCompletable=function()return continue end
for _,module in ipairs({"ForeverVerifiedEndpoints","Quests"}) do
 assert(loadfile("NQT/"..module..".lua"))("NQT",AT)
end
AT.GetQuestHUDManualFocus=function()return 3514 end
AT.GetWalkingNavigationID=function()return -1,"waypoint" end
AT.FocusQuestFromWorldMap=function()writes=writes+1 end
local medic=assert(AT.ForeverSupplementalTurnInReferences[MEDALLION][1])
assert(medic[1]==1419 and medic[5]==8022 and medic[6]==1 and medic[7]=="Thadius Grimshade")
local ZF="dungeon:zul'farrak"
local function phase()
 local found
 for _,p in ipairs(w.result.places) do
  for _,q in ipairs(p.quests) do
   if q.id==MEDALLION then
    assert(p.id==ZF and not found,"the quest must remain exactly once in its actual dungeon")
    found=q
   end
  end
 end
 return found
end

guid,map="Player-123-5642",1446
nativeProgress,talking,finishedMed=false,false,false
acceptedMed,genericReady=true,true
local medEntry=assert(AT.ForeverLevelGuideQuests[MEDALLION])
held={{questID=MEDALLION,title=medEntry[9],level=medEntry[2],isComplete=1}}
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView;flush()
assert(not f.nextQuest and not AT.char.levelGuideBatchPilotRecords)
if f.dungeon.caption:GetText()=="Dungeons: off" then click(f.dungeon) end
assert(phase().status=="Turn in" and not phase().journeyTurnInMap and (not f.nextQuest or not f.mapNext:IsShown()),
 "the outdoor dungeon entrance zone is not evidence of the hand-in")
map=1419;event("ZONE_CHANGED_NEW_AREA")
assert(f.nextQuest==MEDALLION and f.nextStatus=="turn_in" and f.mapNext:IsShown()
 and not f.trackNext:IsShown() and phase().journeyTurnInMap==1419 and not AT.char.levelGuideBatchPilotRecords,
 "plain native ready and a verified local outdoor chart must give a useful first-open without a saved Journey")
openToMap=nil;click(f.mapNext);assert(openToMap==1419 and not AT.char.levelGuideBatchPilotRecords)
noWrites()
print("PASS held dungeon quest cold open: verified Blasted Lands only, no invented route")
