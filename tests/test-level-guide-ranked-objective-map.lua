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






-- Exact Forever 71139 map projections and signed fixture for The Thandol
-- Span. Native quest UI metadata names Wetlands (origin/hand-in), not the
-- verified still-unfinished Cache of Explosives in Arathi.
local QUEST,WET,ARATHI=633,1437,1417
local here,level=WET,31
local nominal=os.getenv("NQT_RANKED_OBJECTIVE_MAP")~="cold"
local posX,posY=-2652.8615039062,-2452.742698138427
local charts={
 [WET]={"Wetlands",-4904.1665039062,-4525,-2147.9165039062,-389.58331298828},
 [ARATHI]={"Arathi Highlands",-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656},
}
local function vec(x,y)return {GetXY=function()return x,y end}end
CreateVector2D=vec
local sameWorld=true
C_Map.GetBestMapForUnit=function()return here end
C_Map.GetMapInfo=function(m)local c=charts[m];if c then return {name=c[1],mapType=3,parentMapID=1415}end end
C_Map.GetMapWorldSize=function(m)local c=charts[m];if c then return c[5]-c[3],c[4]-c[2]end end
C_Map.GetPlayerMapPosition=function(m)
 local c=charts[m]
 if c then
  local x,y=(c[5]-posY)/(c[5]-c[3]),(c[4]-posX)/(c[4]-c[2])
  if x>=0 and x<=1 and y>=0 and y<=1 then return vec(x,y)end
 end
end
C_Map.GetWorldPosFromMapPos=function(m,p)
 local c=charts[m]
 if c then local x,y=p:GetXY();return (m==ARATHI and not sameWorld) and 1 or 0,vec(c[4]-(c[4]-c[2])*y,c[5]-(c[5]-c[3])*x) end
end
C_Map.GetMapArtLayers=function()return {{layerWidth=512,layerHeight=256,tileWidth=256,tileHeight=256,minScale=1,maxScale=1}}end
C_Map.GetMapArtLayerTextures=function(m)return {m*10,m*10+1}end
local pin={uiMapID=WET,position=vec(.52,.72)}
local selected,manual,writes,rawReads,opened,openCalls=77,77,0,0,nil,0
C_Map.HasUserWaypoint=function()return pin~=nil end
C_Map.GetUserWaypoint=function()return pin end
C_Map.SetUserWaypoint=function()writes=writes+1 end
C_Map.ClearUserWaypoint=function()writes=writes+1 end
C_SuperTrack={GetSuperTrackedQuestID=function()return selected end,
 SetSuperTrackedQuestID=function()writes=writes+1 end}
WorldMapFrame.SetMapID=function(_,m)opened,openCalls=m,openCalls+1 end
WorldMapFrame.GetMapID=function()return opened end
function UnitLevel()return level end
function UnitFactionGroup()return "Alliance" end
function UnitRace()return "Dwarf","Dwarf",3 end
function UnitClass()return "Hunter","HUNTER",3 end
function UnitGUID()return "Player-123-5760633" end
function GetBuildInfo()return "1.60.1","71139" end
function GetLocale()return "enUS"end
function IsInInstance()return false,"none" end
function IsIndoors()return false end
function InCombatLockdown()return false end
local row={questID=QUEST,title="The Thandol Span",level=31,isComplete=false}
local ready,held,done=false,true,false
local objective={type="object",objectiveID=380407,numRequired=1,numFulfilled=0,finished=false,text="Cache of Explosives Destroyed: 0/1"}
local nativeTurnIn
C_QuestLog={
 IsOnQuest=function(q)return q==QUEST and held end,
 ReadyForTurnIn=function(q)return q==QUEST and ready and held end,
 IsComplete=function(q)return q==QUEST and ready and held end,
 IsQuestFlaggedCompleted=function(q)return q==QUEST and done end,
 GetAllCompletedQuestIDs=function()return {} end,
 GetQuestUiMapID=function(q)if nominal and q==QUEST then return WET end end,
 GetNumQuestLogEntries=function()local n=held and 1 or 0;return n,n end,
 GetLogIndexForQuestID=function(q)if q==QUEST and held then return 1 end end,
 GetInfo=function(i)if i==1 and held then return row end end,
 GetMaxNumQuestsCanAccept=function()return 25 end,
 GetQuestRewardXP=function(q)if q==QUEST then return 2500 end end,
 IsQuestTrivial=function(q)if q==QUEST then return false end end,
 GetQuestObjectives=function(q)if q==QUEST and held then return {objective}end end,
 GetQuestsOnMap=function(m)rawReads=rawReads+1;if m==WET and nativeTurnIn then return {nativeTurnIn} end;return {} end,
 AddQuestWatch=function()writes=writes+1 end,
}
local pending={}
C_Timer={After=function(_,f)pending[#pending+1]=f end}
local function flush()
 local cycles=0
 while #pending>0 do cycles=cycles+1;assert(cycles<8);local q=pending;pending={};for _,f in ipairs(q)do f()end end
end
AT.db={enabled=true,questHUDEnabled=true}
AT.HasPriorityWaypoint=function()return pin~=nil end
for _,s in ipairs({"ForeverTownPins","ForeverVerifiedEndpoints","NQTDB","LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers",
 "ForeverQuestFacts","DungeonCatalog","Quests","GuidedBatch","GuidedSequence","JourneyRecommendations","LevelGuideBatchView","LevelGuide"})do
 assert(loadfile("NQT/"..s..".lua"))("NQT",AT)
end
AT.GetQuestHUDManualFocus=function()return manual end
AT.GetWalkingNavigationID=function()return manual,"hud" end
AT.FocusQuestFromWorldMap=function()writes=writes+1;return true end
local finish=assert(AT.ObservedQuestTurnIns[QUEST][1])
assert(finish[1]==WET and finish[5]==1075 and finish[7]=="Rhag Garmason")
local ref=assert(AT.NQTDB.ExactDuplicateApproaches[QUEST][1])
assert(ref[2]==2704 and ref[4][1][1]==ARATHI and ref[6]==objective.objectiveID)
local function click(w)
 assert(w and w:IsShown() and w.scripts.OnClick,"visible control missing")
 w.scripts.OnClick(w,"LeftButton")
end
AT.ToggleLevelGuide();flush()
local w=assert(env.NQTLevelGuide);local j=w.batchView
local function event(e,x)
 assert(w.events[e]);w.scripts.OnEvent(w,e,x);flush()
end
local function ranked()
 for _,r in ipairs(j.areaPicker.rows)do if r:IsShown() and r.item and r.item.id==QUEST then return r end end
end
click(j.bestAreas)
local wet
for _,a in ipairs(j.areaPicker.rows)do
 if a:IsShown() and a.item and a.item.id=="zone:1437" then wet=a;break end
end
assert(wet and wet.item.verified==2500 and wet.item.counts.objective==1)
local count=rawReads
click(wet.preview)
assert(rawReads==count,"opening ranked detail cannot start another POI census")
local candidate=assert(ranked())
assert(candidate.item.action=="objective" and candidate.area.map==WET and candidate.item.xp==2500)
assert(candidate.chart==ARATHI and candidate.map:IsShown(),
 "Best Areas previews the Wetlands catalog map or no map instead of the exact remaining Arathi objective")
local own=pin
local scans=rawReads
event("QUEST_LOG_UPDATE",QUEST)
local oneCensus=rawReads-scans
assert(oneCensus>0 and oneCensus<60)
scans=rawReads
event("USER_WAYPOINT_UPDATED");event("SUPER_TRACKING_CHANGED")
assert(rawReads==scans,"navigation-only ranked repaint cannot rescan the world")
candidate=assert(ranked())
click(candidate.map)
assert(opened==ARATHI and rawReads-scans==oneCensus,
 "explicit ranked objective map must recheck once and open Arathi")
assert(pin==own and manual==77 and selected==77 and writes==0 and AT.char.levelGuideBatchPilotRecords==nil)
opened=nil
nominal=false;event("QUEST_LOG_UPDATE",QUEST)
assert(ranked() and ranked().chart==ARATHI,"unavailable stock quest chart must not erase exact signed objective")
candidate=ranked();local old=candidate.map.scripts.OnClick
local o=openCalls
objective.objectiveID=10000001
w.scripts.OnEvent(w,"QUEST_LOG_UPDATE",QUEST)
old(candidate.map,"LeftButton");flush()
assert(openCalls==o and ranked() and not ranked().map:IsShown(),"conflicting live credit cannot replay the old Arathi map")
objective.objectiveID=380407;sameWorld=false;event("QUEST_LOG_UPDATE",QUEST)
assert(ranked() and not ranked().map:IsShown(),"objective in an unrelated projection world cannot supply a map")
sameWorld=true;event("QUEST_LOG_UPDATE",QUEST)
local after=assert(ranked());assert(after.chart==ARATHI)
here,posX,posY=ARATHI,-2246.8,-2616.8
row.isComplete,ready,objective.finished,objective.numFulfilled=1,true,true,1
nativeTurnIn={questID=QUEST,mapID=WET,x=finish[2],y=finish[3],isQuestStart=false,inProgress=false}
w.scripts.OnEvent(w,"QUEST_LOG_UPDATE",QUEST)
after.map.scripts.OnClick(after.map,"LeftButton");flush()
assert(openCalls==o,"stale objective Map cannot silently become a different hand-in action")
local turn=assert(ranked())
assert(turn.item.action=="turn_in" and turn.chart==WET and turn.map:IsShown())
click(turn.map)
assert(opened==WET and openCalls==o+1,"ready phase returns to the same quest's real Rhag Garmason hand-in")
opened=nil;held=false;done=true;event("QUEST_TURNED_IN",QUEST)
assert(not ranked() and pin==own and manual==77 and selected==77 and writes==0)
print("PASS #633 Best Areas: catalog Wetlands, exact live Arathi objective map with/without native metadata, then ready Wetlands only; stale/identity/projection/ownership controls")
