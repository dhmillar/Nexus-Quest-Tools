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
local function rankedArea(m)
 for _,r in ipairs(f.areaPicker.rows) do
  if r:IsShown() and r.item and r.item.name==maps[m].name then return r end
 end
end
local function rankedQuest()
 for _,r in ipairs(f.areaPicker.rows) do
  if r:IsShown() and r.item and r.item.id==ORB then return r end
 end
end
local function areaButton(name)
 for _,b in ipairs(frames) do
  if b.parent==f.areaPicker and b.caption and b.caption:GetText()==name and b:IsShown() then return b end
 end
end
local function openRanked(m)
 local all=areaButton("All areas")
 if all then click(all) end
 click(assert(rankedArea(m),"ranked area missing: "..maps[m].name).preview)
 return assert(rankedQuest(),"missing held objective in "..maps[m].name)
end
local function openBrowse(m)
 click(w.tabs.dungeons)
 if w.inQuestLog:GetChecked() then w.inQuestLog:SetChecked(false);click(w.inQuestLog) end
 w.search:SetText(maps[m].name)
 for _,a in ipairs(w.areas) do
  if a:IsShown() and a.place and a.place.name==maps[m].name then click(a);break end
 end
 for _,b in ipairs(w.quests) do
  if b:IsShown() and b.record and b.record.id==ORB then click(b);return end
 end
 error("held dungeon quest not in Browse")
end
local mode=os.getenv("NQT_ALT_DUNGEON_MAP")
local function checkSharedAreaXP()
 local function assertRanks(primaryXP,otherXP,reason)
  local all=areaButton("All areas");if all then click(all) end
  local function verify(m,expected)
   local card=rankedArea(m)
   if expected==nil then assert(not card,"completed dungeon still recommended for #1740: "..maps[m].name);return end
   local a=assert(card,"lost genuinely unfinished dungeon "..maps[m].name).item
   assert(a.verified==expected and a.estimated==0,
      ("%s independently promises %d verified XP; expected %d"):format(maps[m].name,a.verified or 0,expected))
   assert(a.counts.objective==1 and a.counts.turn_in==0 and #a.rows==1)
   local q=a.rows[1]
   assert(q.id==ORB and q.action=="objective" and q.xp==expected and q.dungeonXP==reason)
   assert(q.xpConfidence==(expected==0 and "none" or "verified"))
   assert(a.unknownXP==0 and a.deferredDungeonXP==(reason and 1 or 0))
   return a
  end
  verify(PRIMARY,primaryXP);verify(OTHER,otherXP)
 end
 local function row(item,n,need,done,text,alias)
  return {type="item",itemID=item,itemId=alias,numFulfilled=n,numRequired=need,finished=done,text=text}
 end
 local function progress(a,b)
  objectives[ORB]={a,b}
  event("QUEST_LOG_UPDATE",ORB)
 end
 click(f.bestAreas)
 assertRanks(0,0,"split")
 -- Unambiguous native text also works when the generated objective API
 -- returns counters and localized text but no itemID. Do not use ordinal.
 C_Item={GetItemNameByID=function(item)
  return item==6914 and "Bruchstück von Soran'ruk" or item==6915 and "Großes Bruchstück von Soran'ruk"
 end}
 local formerLocale=GetLocale
 GetLocale=function()return "deDE" end
 progress(row(nil,0,1,false,"Großes Bruchstück von Soran'ruk: 0/1"),
          row(nil,2,3,false,"Bruchstück von Soran'ruk: 2/3"))
 assertRanks(0,0,"split")
 progress(row(nil,0,1,false,"Großes Bruchstück von Soran'ruk: 0/1"),
          row(nil,3,3,true,"Bruchstück von Soran'ruk: 3/3"))
 assertRanks(nil,2500,nil)
 local target=openRanked(OTHER)
 assert(target.chart==OTHER and target.map:IsShown())
 clickMap(target.map,OTHER)
 -- Stale Map closure must not open a now-finished objective chart.
 local oldHandler=target.map.scripts.OnClick
 objectives[ORB][1]=row(nil,1,1,true,"Großes Bruchstück von Soran'ruk: 1/1")
 openToMap=nil;oldHandler(target.map,"LeftButton")
 assert(not openToMap)
 assertRanks(nil,nil,nil) -- both finished counters are not native readiness
 GetLocale=formerLocale
 C_Item=nil
 -- A different completion order assigns the payout to the other region.
 progress(row(6914,0,3,false),row(6915,1,1,true))
 assertRanks(2500,nil,nil)
 -- Progress loss is reversible and both real targets reappear.
 progress(row(6914,0,3,false),row(6915,0,1,false))
 assertRanks(0,0,"split")
 -- Missing enumeration, wrong ID, wrong aliases and overlaid labels,
 -- inconsistent counters, unknown locale, and protected state cannot
 -- silently complete either region or multiply a reward.
 local hidden={}
 function issecretvalue(v)return v==hidden end
 for _,v in ipairs({
   {row(6914,3,3,true),row(6915,0,1,false,nil,6914)},
   {row(6914,2,3,true),row(6915,0,1,false)},
   {row(6914,3,3,hidden),row(6915,0,1,false)},
   {row(99999,3,3,true),row(6915,0,1,false)},
   {row(6914,3,3,true,"Large Soran'ruk Fragment: 1/1"),row(6915,0,1,false)},
   {row(nil,3,3,true,"Unrecognized Fragment: 3/3"),row(6915,0,1,false)},
   {row(6914,3,3,true),row(6914,3,3,true)},
 }) do progress(v[1],v[2]);assertRanks(0,0,"unknown") end
 objectives[ORB]=nil;event("QUEST_LOG_UPDATE",ORB);assertRanks(0,0,"unknown")
 issecretvalue=nil
 -- Exact native English text fallback when item metadata is cold.
 progress(row(nil,3,3,true,"Soran'ruk Fragment: 3/3"),row(nil,0,1,false,"Large Soran'ruk Fragment: 0/1"))
 assertRanks(nil,2500,nil)
 -- Manual Browse never loses a true quest membership merely because it
 -- isn't a useful remaining regional recommendation.
 openBrowse(PRIMARY);clickMap(w.mapButton,PRIMARY)
 openBrowse(OTHER);clickMap(w.mapButton,OTHER)
 w.search:SetText("");click(w.batchTab);if f.areaPicker:IsShown() then click(areaButton("Level Guide")) end
 if f.areaPicker:IsShown() then click(areaButton("Level Guide")) end
 progress(row(6914,0,3,false),row(6915,0,1,false))
 assert(pin==own and native==224 and writes==0 and not AT.char.levelGuideBatchPilotRecords)
 print("PASS native objective split XP: both, neither, one remaining, rollback, no chart or award guessed")
end
assert(not f.nextQuest and f.dungeon.caption:GetText()=="Dungeons: off")
click(f.dungeon)
if mode=="xp" then checkSharedAreaXP() end
if mode=="xp" then return end
assert(not f.nextQuest,"the outdoor recipient does not make an unfinished dungeon objective local")
map,inInstance=PRIMARY,true;event("PLAYER_ENTERING_WORLD")
assert(w.result.currentMap==PRIMARY and f.nextQuest==ORB and f.nextStatus=="objectives"
 and not f.trackNext:IsShown())
clickMap(f.mapNext,PRIMARY)
assert((not f.start or not f.start:IsShown()) and AT.char.levelGuideBatchPilotRecords==nil)
if mode=="instructions" then
 local function row(id,n,need,label)
  return {type="item",itemID=id,numFulfilled=n,numRequired=need,finished=n>=need,text=("%s: %d/%d"):format(label,n,need)}
 end
 local function action(chart,line)
  assert(f.nextQuest==ORB and f.nextStatus=="objectives")
  if chart then clickMap(f.mapNext,chart) end
  for _,font in ipairs(fonts) do
   if font.parent==f and font.point and font.point[1]=="TOPLEFT" and font.point[3]==-79 then
    assert(font:GetText()==line,font:GetText())
    return
   end
  end
  error("missing Journey action text")
 end
 local small,large="Soran'ruk Fragment","Large Soran'ruk Fragment"
 local generic="Open the quest log to check remaining objectives."
 objectives[ORB]={row(6914,2,3,small),row(6915,0,1,large)}
 event("QUEST_LOG_UPDATE")
 action(PRIMARY,"Next objective: "..small..": 2/3")
 map=OTHER;event("PLAYER_ENTERING_WORLD")
 action(OTHER,"Next objective: "..large..": 0/1")
 for _,chart in ipairs({OTHER,PRIMARY}) do
  openBrowse(chart)
  local expected=chart==OTHER and (large..": 0/1") or (small..": 2/3")
  assert(w.heroAction:GetText()=="Next objective: "..expected)
  clickMap(w.mapButton,chart)
 end
 w.search:SetText("");click(w.batchTab);if f.areaPicker:IsShown() then click(areaButton("Level Guide")) end
 local locale,itemAPI=GetLocale,C_Item
 GetLocale=function()return "deDE" end
 C_Item={GetItemNameByID=function(id)
  if id==6914 then return "Fragment von Soran'ruk" end
  if id==6915 then return "Grosses Fragment von Soran'ruk" end
 end}
 map=PRIMARY
 objectives[ORB]={row(nil,0,1,"Grosses Fragment von Soran'ruk"),row(nil,1,3,"Fragment von Soran'ruk")}
 event("PLAYER_ENTERING_WORLD")
 action(PRIMARY,"Next objective: Fragment von Soran'ruk: 1/3")
 objectives[ORB][2].itemID=6915
 event("QUEST_LOG_UPDATE")
 action(nil,generic)
 GetLocale,C_Item=locale,itemAPI
 objectives[ORB]={row(6914,3,3,small),row(6915,0,1,large)}
 event("QUEST_LOG_UPDATE")
 action(OTHER,"Next objective: "..large..": 0/1")
 objectives[ORB][2].text=nil
 event("QUEST_LOG_UPDATE")
 action(OTHER,generic)
 local queries=mapQueries
 f:Update()
 assert(queries==mapQueries and AT.char.levelGuideBatchPilotRecords==nil and native==224 and pin==own and writes==0)
 print("PASS split dungeon instructions agree with exact Journey and Browse charts")
 return
end

if mode=="phase" then
 objectives[ORB][1].finished,objectives[ORB][1].numFulfilled=true,3
 event("QUEST_LOG_UPDATE",ORB)
 assert(f.nextQuest==ORB and f.nextStatus=="objectives" and f.mapNext:IsShown())
 clickMap(f.mapNext,OTHER)
 assert((not f.start or not f.start:IsShown()),"a completed regional objective is not new local work")
 objectives[ORB][1].finished,objectives[ORB][1].numFulfilled=false,2
 event("QUEST_LOG_UPDATE",ORB)
 clickMap(f.mapNext,PRIMARY)
 local stale=f.mapNext.scripts.OnClick
 objectives[ORB][1].finished,objectives[ORB][1].numFulfilled=true,3
 local requestsBefore=requests
 openToMap=nil
 stale(f.mapNext,"LeftButton");flush()
 assert(not openToMap and requests==requestsBefore,"stale dungeon Map opens an already completed chart")
 assert(AT.char.levelGuideBatchPilotRecords==nil and pin==own and writes==0)
 assert(f.mapNext:IsShown());clickMap(f.mapNext,OTHER)
 map=OTHER
 objectives[ORB][1].finished,objectives[ORB][1].numFulfilled=false,2
 event("PLAYER_ENTERING_WORLD")
 clickMap(f.mapNext,OTHER)
 objectives[ORB][2].numFulfilled,objectives[ORB][2].finished=1,true
 event("QUEST_LOG_UPDATE",ORB)
 clickMap(f.mapNext,PRIMARY)
 assert((not f.start or not f.start:IsShown()) and AT.char.levelGuideBatchPilotRecords==nil)
 objectives[ORB][1].numFulfilled,objectives[ORB][1].finished=3,true
 event("QUEST_LOG_UPDATE",ORB)
 assert(f.nextStatus~="turn_in" and not f.mapNext:IsShown(),"fully credited work is not native-ready by itself")
 local track=AT.TrackLevelGuideJourneyStep
 local calls=0
 AT.TrackLevelGuideJourneyStep=function(...)calls=calls+1;return track(...)end
 f.trackNext.scripts.OnClick(f.trackNext,"LeftButton")
 assert(calls==0 and writes==0,"the stale Track action must not point to a completed leg")
 AT.TrackLevelGuideJourneyStep=track
 ready,held[1].isComplete=true,1
 map,inInstance=1413,false
 offers[1413]={{questID=ORB,isQuestStart=false,inProgress=false,mapID=1413,x=recipient[2],y=recipient[3]}}
 event("PLAYER_ENTERING_WORLD")
 assert(f.nextStatus=="turn_in");clickMap(f.mapNext,1413)
 print("PASS dynamic dungeon map switches in both orders only to the independently pending leg")
 return
end

-- Three collected small fragments do not make the quest ready;
-- the native log can still have the primary dungeon as its editorial map.
objectives[ORB][1].finished,objectives[ORB][1].numFulfilled=true,3
map,inInstance=1421,false;event("PLAYER_ENTERING_WORLD")
map,inInstance=OTHER,true;event("PLAYER_ENTERING_WORLD")
assert(w.result.currentMap==OTHER and f.nextQuest==ORB and f.nextStatus=="objectives"
 and not f.trackNext:IsShown() and AT.char.levelGuideBatchPilotRecords==nil)
-- If the player browses a finished regional leg, show the confirmed
-- remaining instance instead of sending them back to the general log.
openBrowse(PRIMARY)
local line=assert(w.objectives.rows[1]).text:GetText()
assert(line:find("complete here",1,true) and line:find("Shadowfang Keep",1,true),
 "completed Dungeon leg fails to name the independently verified next leg")
assert(w.mapButton.map==PRIMARY and not w.art.destination and writes==0,
 "guidance is a description, not consent to change the viewed chart or track")

assert(w.nextDungeonMap and w.nextDungeonMap:IsShown(),
 "completed leg names the remaining dungeon but gives no direct way to open its chart")
clickMap(w.nextDungeonMap,OTHER)
assert(w.mapButton.map==PRIMARY)

-- While Browse still advertises this leg as pending, native quest counts
-- may finish it. The stale Map control must refresh rather than opening
-- the (now completed) primary chart as the next objective.
objectives[ORB][1].finished,objectives[ORB][1].numFulfilled=false,2
event("QUEST_LOG_UPDATE",ORB)
assert(w.mapButton:IsShown() and w.mapButton.map==PRIMARY and not w.nextDungeonMap:IsShown())
local oldPrimary=w.mapButton.scripts.OnClick
objectives[ORB][1].finished,objectives[ORB][1].numFulfilled=true,3
openToMap=nil
oldPrimary(w.mapButton,"LeftButton");flush()
assert(not openToMap and w.selectedQuest==ORB and w.nextDungeonMap:IsShown(),
 "stale pending Orb map opened the already-finished dungeon leg")
clickMap(w.nextDungeonMap,OTHER)
clickMap(w.mapButton,PRIMARY) -- intentional refreshed historical atlas view
assert(w.mapButton.map==PRIMARY and pin==own and writes==0)

otherPublished=false;event("QUEST_LOG_UPDATE")
assert(not w.nextDungeonMap:IsShown(),"unavailable interior chart must not be replaced by its outdoor entrance")
otherPublished=true;event("QUEST_LOG_UPDATE")
assert(w.nextDungeonMap:IsShown())
local staleNextMap=w.nextDungeonMap.scripts.OnClick
objectives[ORB][1].numFulfilled,objectives[ORB][1].finished=2,false
openToMap=nil
staleNextMap(w.nextDungeonMap,"LeftButton")
assert(openToMap==nil and not w.nextDungeonMap:IsShown(),"stale next-leg click opened a destination after progress rolled back")

objectives[ORB][1].finished,objectives[ORB][1].numFulfilled=false,2
objectives[ORB][2].finished,objectives[ORB][2].numFulfilled=true,1
event("QUEST_LOG_UPDATE")
openBrowse(OTHER)
line=assert(w.objectives.rows[1]).text:GetText()
assert(line:find("complete here",1,true) and line:find("Blackfathom Deeps",1,true))
objectives[ORB][2].numFulfilled=0 -- contradictory completion/count, no destination claim
event("QUEST_LOG_UPDATE")
line=assert(w.objectives.rows[1]).text:GetText()
assert(line:find("check remaining objectives",1,true) and not line:find("Blackfathom Deeps",1,true))
objectives[ORB][1].finished,objectives[ORB][1].numFulfilled=true,3
objectives[ORB][2].finished,objectives[ORB][2].numFulfilled=false,0
event("QUEST_LOG_UPDATE")
print("PASS finished dungeon card names the other verified leg in either order, never on conflicting native progress")
w.search:SetText("");click(w.batchTab);if f.areaPicker:IsShown() then click(areaButton("Level Guide")) end
if mode=="ranked" then
 click(f.bestAreas)
 local r=openRanked(OTHER)
 assert(r.item.action=="objective" and r.chart==OTHER,"Ranked alternate opens the primary dungeon")
 clickMap(r.map,OTHER)
 click(areaButton("All areas"))
 assert(not rankedArea(PRIMARY),"the already completed Blackfathom step should not remain ranked")
 click(areaButton("Level Guide"))
elseif mode=="browse" then
 openBrowse(OTHER)
 assert(w.mapButton.map==OTHER and not w.art.destination and not w.art.pin:IsShown(),
  "Browse alternate opens the primary dungeon")
 clickMap(w.mapButton,OTHER)
 openBrowse(PRIMARY)
 clickMap(w.mapButton,PRIMARY)
 w.search:SetText("");click(w.batchTab);if f.areaPicker:IsShown() then click(areaButton("Level Guide")) end
else
 clickMap(f.mapNext,OTHER)
end
assert(AT.char.levelGuideBatchPilotRecords==nil)
-- Never borrow a missing alternate interior chart from the primary. A
-- ranked row still isn't proof of a hand-in, or of coordinates in either.
otherPublished=false
map,inInstance=1421,false;event("PLAYER_ENTERING_WORLD")
click(f.bestAreas)
local r=openRanked(OTHER)
assert(r.item.action=="objective" and not r.chart and not r.map:IsShown())
click(areaButton("Level Guide"))
-- A native quest breadcrumb on the old Darkshore chart must not
-- substitute for the alternate dungeon. No signed interior art is loaded.
C_QuestLog.GetNextWaypointForMap=function(q,m)if q==ORB and m==1439 then return .326,.963 end end
openBrowse(OTHER)
assert(w.mapButton.map==1421 and not w.art.destination and not w.art.pin:IsShown())
clickMap(w.mapButton,1421)
w.search:SetText("");click(w.batchTab);if f.areaPicker:IsShown() then click(areaButton("Level Guide")) end
C_QuestLog.GetNextWaypointForMap=nil
otherPublished=true
map,inInstance=OTHER,true;event("PLAYER_ENTERING_WORLD")
assert(f.nextQuest==ORB and f.nextStatus=="objectives", "next="..tostring(f.nextQuest).."/"..tostring(f.nextStatus).." area="..tostring(f.areaPicker:IsShown()))
clickMap(f.mapNext,OTHER)
-- Cached item info must refresh both phase evidence and the current selection.
local priorItems,priorLocale=C_Item,GetLocale
local localized={
 [6914]="Bruchst" .. string.char(195,188) .. "ck von Soran'ruk",
 [6915]="Gro" .. string.char(195,159) .. "es Bruchst" .. string.char(195,188) .. "ck von Soran'ruk",
}
local cache,requests={},{}
GetLocale=function()return "deDE"end
C_Item={
 GetItemNameByID=function(i)return cache[i] end,
 RequestLoadItemDataByID=function(i)requests[i]=(requests[i] or 0)+1 end,
}
local typed=objectives[ORB]
objectives[ORB]={
 {type="item",text=localized[6914]..": 3/3",finished=true,numFulfilled=3,numRequired=3},
 {type="item",text=localized[6915]..": 0/1",finished=false,numFulfilled=0,numRequired=1},
}
event("QUEST_LOG_UPDATE")
openBrowse(PRIMARY)
assert(w.selectedQuest==ORB and not w.nextDungeonMap:IsShown(),"cold IDs must not imply a remaining dungeon")
assert(requests[6914]==1 and requests[6915]==1,"exact phase did not request both cold localized names once")
local oldQueries=mapQueries
w.scripts.OnEvent(w,"GET_ITEM_INFO_RECEIVED",900000,true);flush()
assert(mapQueries==oldQueries,"unrelated resolved item rebuilt the guide")
w.scripts.OnEvent(w,"GET_ITEM_INFO_RECEIVED",6914,false);flush()
assert(mapQueries==oldQueries and requests[6914]==1,"failed phase request must not busy-loop")
cache[6915]=localized[6915]
w.scripts.OnEvent(w,"GET_ITEM_INFO_RECEIVED",6915,true);flush()
assert(not w.nextDungeonMap:IsShown() and requests[6914]==1,
 "one published fragment cannot establish the exact held objective")
oldQueries=mapQueries
cache[6914]=localized[6914]
w.scripts.OnEvent(w,"GET_ITEM_INFO_RECEIVED",6914,true);flush()
assert(mapQueries>oldQueries and mapQueries-oldQueries<60,
 "late success for the previously failed phase item did not re-read the exact quest evidence")
oldQueries=mapQueries
w.scripts.OnEvent(w,"GET_ITEM_INFO_RECEIVED",6914,true);flush()
assert(mapQueries==oldQueries and requests[6914]==1 and requests[6915]==1,
 "duplicate successful item event caused a second scan or repeated a native request")
assert(w.selectedQuest==ORB and w.nextDungeonMap:IsShown(),"resolved item names did not restore current next phase")
clickMap(w.nextDungeonMap,OTHER)
assert(AT.char.levelGuideBatchPilotRecords==nil and pin==own and writes==0)
objectives[ORB],C_Item,GetLocale=typed,priorItems,priorLocale
w.search:SetText("");click(w.batchTab);if f.areaPicker:IsShown() then click(areaButton("Level Guide")) end
event("QUEST_LOG_UPDATE")
print("PASS cold localized phase item data refreshes existing Browse and live guide without reselecting")
-- Once all native requirements really are ready, leave the instance
-- preview behind and present only the exact outdoor recipient.
ready,held[1].isComplete=true,1
objectives[ORB][2].finished,objectives[ORB][2].numFulfilled=true,1
map,inInstance=1413,false
offers[1413]={{questID=ORB,isQuestStart=false,inProgress=false,mapID=1413,x=recipient[2],y=recipient[3]}}
event("PLAYER_ENTERING_WORLD")
assert(f.nextQuest==ORB and f.nextStatus=="turn_in" and not f.trackNext:IsShown())
clickMap(f.mapNext,1413)
completed,held=true,{}
event("QUEST_TURNED_IN",ORB)
assert(not f.nextQuest and AT.char.levelGuideBatchPilotRecords==nil and writes==0 and pin==own, "after turn-in: "..tostring(f.nextQuest).."/"..tostring(f.nextStatus).." writes="..tostring(writes))
print("PASS exact #1740 primary->outdoors->alternate objectives->Doan Karhan, "..(mode or "Journey")..", unchanged pin and no saved journey")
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
