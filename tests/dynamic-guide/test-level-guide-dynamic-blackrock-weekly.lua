-- Dynamic Guide: dungeon-only UI regression for Blackrock Legal Records.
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

-- Exercise the three actual Guide views on one Warlock quest whose two
-- separate fragments really belong to Blackfathom Deeps and Shadowfang Keep.
-- Map tokens model C_Map's returned identities; no guessed live ID or XY.
local ORB,PRIMARY,OTHER=1740,51001,51002
local otherPublished=true
local inInstance,ready,completed=false,false,false
level,map,guid=25,1413,"Player-123-5760"
maps[PRIMARY]={name="Blackfathom Deeps",mapType=4,parentMapID=1440}
maps[OTHER]={name="Shadowfang Keep",mapType=4,parentMapID=1421}
maps[1413]={name="The Barrens",mapType=3}
maps[1439]={name="Darkshore",mapType=3}
maps[1440]={name="Ashenvale",mapType=3}
maps[1421]={name="Silverpine Forest",mapType=3}
function UnitRace()return "Orc","Orc",2 end
function UnitClass()return "Warlock","WARLOCK",9 end
function UnitFactionGroup()return "Horde" end
function IsInInstance()return inInstance,inInstance and "party" or "none" end
function IsIndoors()return inInstance end
function GetLocale()return "enUS" end
C_Map.GetMapChildrenInfo=function(i,kind)
 if kind~=4 then return {} end
 if i==1414 then return {{name=maps[PRIMARY].name,mapID=PRIMARY}} end
 if i==1415 and otherPublished then return {{name=maps[OTHER].name,mapID=OTHER}} end
 return {}
end
C_QuestLog.GetQuestUiMapID=function(q)if q==ORB then return PRIMARY end end
C_QuestLog.GetNextWaypointForMap=nil
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q==ORB and completed end
C_QuestLog.ReadyForTurnIn=function(q)return q==ORB and ready end
C_QuestLog.IsComplete=C_QuestLog.ReadyForTurnIn
C_QuestLog.IsQuestTrivial=function(q)if q==ORB then return false end end
C_QuestLog.GetLogIndexForQuestID=function(q)
 for i,row in ipairs(held) do if row.questID==q then return i end end
end
for _,module in ipairs({"ForeverTownPins","ForeverVerifiedEndpoints","Quests"}) do
 assert(loadfile("NQT/"..module..".lua"))("NQT",AT)
end
local data=assert(AT.ForeverLevelGuideQuests[ORB])
assert(data[10][1][2]==6914 and data[10][1][3]==3 and data[10][2][2]==6915 and data[10][2][3]==1)
assert(AT.ForeverDungeonForQuest(ORB)==maps[PRIMARY].name)
assert(table.concat(AT.ForeverDungeonsForQuest(ORB),",")==maps[PRIMARY].name..","..maps[OTHER].name)
held={{questID=ORB,title=data[9],level=data[2],isComplete=false}}
objectives[ORB]={{type="item",itemID=6914,numRequired=3,numFulfilled=0,finished=false},
 {type="item",itemID=6915,numRequired=1,numFulfilled=0,finished=false}}
local recipient=assert(AT.ForeverSupplementalTurnInReferences[ORB][1])
assert(recipient[1]==1413 and recipient[4]==1 and recipient[5]==6247 and recipient[7]=="Doan Karhan")
rewards[ORB]=2500 -- simulated return value, not a shipped XP assumption
local own={uiMapID=1413,position={GetXY=function()return .42,.52 end}}
pin,native=own,224
AT.GetQuestHUDManualFocus=function()return 224 end
AT.GetWalkingNavigationID=function()return -1,"waypoint" end
AT.FocusQuestFromWorldMap=function()writes=writes+1;return true end
WorldMapFrame.GetMapID=function()return openToMap end
AT.ToggleLevelGuide();flush()
local w=assert(env.NQTLevelGuide)
local f=assert(w.batchView)
local function event(e,q)
 local scans=mapQueries
 assert(w.events[e]);w.scripts.OnEvent(w,e,q);flush()
 assert(mapQueries>scans and mapQueries-scans<60,"unexpected extra evidence census")
end
local function click(b)
 assert(b and b:IsShown() and b.scripts.OnClick,"missing visible control")
 b.scripts.OnClick(b,"LeftButton")
end
local function clickMap(b,expected)
 openToMap=nil
 click(b)
 assert(openToMap==expected,("expected exact chart %d, opened %s"):format(expected,tostring(openToMap)))
 assert(writes==0 and native==224 and pin==own and not AT.GetLevelGuideRoutePoint())
end
do
 -- Real weekly three-objective split; chart tokens are from the mock
 -- native map API, not a substituted floor or exact boss coordinate.
 AT.ToggleLevelGuide();AT.char={}
 local QID,SPIRE,DEPTHS=96075,51004,51005
 level,map,guid,inInstance=60,SPIRE,"Player-123-5761",true
 ready,completed=false,false
 local n1,n2,n3="Nefarion's Remit","Overseer's License","Bronzebeard Wedding Contract"
 local catalog=assert(AT.ForeverLevelGuideQuests[QID])
 assert(catalog[10][1][2]==272017 and catalog[10][2][2]==272018 and catalog[10][3][2]==272019)
 maps[SPIRE]={name="Blackrock Spire",mapType=4,parentMapID=1428}
 maps[DEPTHS]={name="Blackrock Depths",mapType=4,parentMapID=1428}
 maps[1428]={name="Burning Steppes",mapType=3}
 C_Map.GetMapChildrenInfo=function(i,k)
  if i==1415 and k==4 then return {{name=maps[SPIRE].name,mapID=SPIRE},{name=maps[DEPTHS].name,mapID=DEPTHS}} end
 end
 C_QuestLog.GetQuestUiMapID=function(q)if q==QID then return SPIRE end end
 C_QuestLog.IsQuestFlaggedCompleted=function()return false end
 held={{questID=QID,title=catalog[9],level=60,isComplete=false}}
 offers={}
 local function objective(item,name,done)
  return {type="item",itemID=item,finished=done,numFulfilled=done and 1 or 0,numRequired=1,text=name..(done and ": 1/1" or ": 0/1")}
 end
 local function progress(a,b,c,reversed)
  local l={objective(272017,n1,a),objective(272018,n2,b),objective(272019,n3,c)}
  objectives[QID]=reversed and {l[3],l[2],l[1]} or l
  event("QUEST_LOG_UPDATE",QID)
 end
 objectives[QID]={objective(272017,n1,false),objective(272018,n2,false),objective(272019,n3,false)}
 AT.ToggleLevelGuide();flush();w=assert(env.NQTLevelGuide);f=w.batchView
 click(w.tabs.dungeons)
 if w.inQuestLog:GetChecked() then w.inQuestLog:SetChecked(false);click(w.inQuestLog) end
 local function browse(name)
  w.search:SetText(name)
  for _,a in ipairs(w.areas) do if a:IsShown() and a.place and a.place.name==name then click(a);break end end
  for _,r in ipairs(w.quests) do
   if r:IsShown() and r.record and r.record.id==QID then click(r);return end
  end
  error("missing actual Blackrock Legal Records in "..name)
 end
 browse("Blackrock Spire")
 progress(false,true,false,true)
 assert(not w.nextDungeonMap:IsShown() and w.mapButton.map==SPIRE)
 progress(true,true,false,false)
 assert(w.selectedQuest==QID and w.nextDungeonMap:IsShown()
     and w.heroAction:GetText():find("Blackrock Depths",1,true),
  "the last needed Blackrock Depths record cannot be opened after both Spire records are collected")
 clickMap(w.nextDungeonMap,DEPTHS)
 browse("Blackrock Depths")
 progress(false,false,true,true)
 assert(w.nextDungeonMap:IsShown());clickMap(w.nextDungeonMap,SPIRE)
 objectives[QID][1].finished=nil;event("QUEST_LOG_UPDATE",QID)
 assert(w.selectedQuest==QID and not w.nextDungeonMap:IsShown()
    and pin==own and native==224 and writes==0 and AT.char.levelGuideBatchPilotRecords==nil)
 print("PASS grouped weekly Blackrock records retain no floor guess, no plan, and only the live verified next dungeon")
 -- Current native weekly state is separate from the same character's
 -- persistent evidence from a previous turn-in.
 local currentComplete=false
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q==QID and currentComplete end
 C_QuestLog.IsRepeatableQuest=function(q)return q==QID end
 progress(true,true,true)
 held[1].isComplete=1;currentComplete=true
 event("QUEST_TURNED_IN",QID)
 local function current()
  for _,r in ipairs(w.quests) do if r:IsShown() and r.record and r.record.id==QID then return r end end
 end
 assert(not current() and AT.char.levelGuideTurnIns[QID]==true)
 held={};currentComplete=false;event("QUEST_LOG_UPDATE")
 assert(not current(),"previous-week history cannot infer a cold repeat offer")
 held={{questID=QID,title=catalog[9],level=60,isComplete=false}}
 progress(false,false,true)
 event("QUEST_ACCEPTED",QID)
 assert(current() and current().record.status=="In log" and AT.char.levelGuideTurnIns[QID]==true,
  "exact newly accepted weekly still disappeared behind previous turn-in history")
 for _,name in ipairs({"Blackrock Spire","Blackrock Depths"}) do
  browse(name)
  assert(w.heroFact:GetText():find("1 in log",1,true),"active weekly absent from "..name.." in-log count: "..w.heroFact:GetText())
 end
 assert(w.nextDungeonMap:IsShown());clickMap(w.nextDungeonMap,SPIRE)
 event("QUEST_REMOVED",QID)
 assert(w.heroFact:GetText():find("0 in log",1,true),"stale removed weekly cannot remain in the dungeon count")
 assert(not current() and AT.char.levelGuideTurnIns[QID]==true,
  "weekly reset must beat the still-held stale native row")
 assert(pin==own and native==224 and writes==0)
 print("PASS exact weekly reacceptance works with preserved history and stale reset refusal")
end
