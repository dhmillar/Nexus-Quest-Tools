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

-- Actual Forever held quests: Rhapsody's Tale (#1469) is cataloged in
-- The Hinterlands but must inspect Brohann in Stormwind. Nekrum's
-- Medallion (#2991) uses the separate Zul'Farrak Browse category.
local HANDIN,DUNGEON,OTHER=1469,2991,86615
map,level=1453,48
maps[1425]={name="The Hinterlands",mapType=3}
maps[1453]={name="Stormwind City",mapType=3}
maps[1419]={name="Blasted Lands",mapType=3}
function GetLocale()return "enUS"end
C_Map.GetAreaInfo=function(q)if q==47 or q==348 then return "The Hinterlands" end end
C_QuestLog.GetQuestUiMapID=function(q)
 if q==DUNGEON then return SIM_ZF_MAP end
 if q==HANDIN or q==OTHER then return 1425 end -- intentionally remains the objective category
end
C_QuestLog.GetNextWaypointForMap=nil
local finished={}
C_QuestLog.IsQuestFlaggedCompleted=function(q)return finished[q]==true end
C_QuestLog.GetLogIndexForQuestID=function(q)
 for i,r in ipairs(held)do if r.questID==q then return i end end
end
C_QuestLog.IsComplete=function(q)
 for _,r in ipairs(held)do if r.questID==q then return r.isComplete==1 end end
 return false
end
C_QuestLog.ReadyForTurnIn=C_QuestLog.IsComplete
C_QuestLog.GetAllCompletedQuestIDs=function()return {} end
for _,s in ipairs({"ForeverTownPins","ForeverVerifiedEndpoints","Quests"})do
 assert(loadfile("NQT/"..s..".lua"))("NQT",AT)
end
local function entry(q,isReady)
 local d=assert(AT.ForeverLevelGuideQuests[q])
 return {questID=q,title=d[9],level=d[2],isComplete=isReady and 1 or false}
end
local function nativeFinish(q,refs)
 local r=assert(refs[q][1])
 local rows=offers[r[1]] or {};offers[r[1]]=rows
 rows[#rows+1]={questID=q,mapID=r[1],x=r[2],y=r[3],isQuestStart=false,inProgress=false}
 return r
end
local finish=nativeFinish(HANDIN,AT.ForeverSupplementalTurnInReferences)
local dungeonFinish=nativeFinish(DUNGEON,AT.ForeverSupplementalTurnInReferences)
assert(finish[1]==1453 and finish[5]==5384 and finish[7]=="Brohann Caskbelly")
assert(dungeonFinish[1]==1419 and dungeonFinish[5]==8022 and dungeonFinish[7]=="Thadius Grimshade")
held={entry(HANDIN,true),entry(DUNGEON,true),entry(OTHER,false)}
objectives[HANDIN]={{type="item",itemID=6287,numRequired=1,numFulfilled=1,finished=true,text="Atal'ai Tablet Fragment: 1/1"}}
objectives[DUNGEON]={{type="item",itemID=9471,numRequired=1,numFulfilled=1,finished=true,text="Nekrum's Medallion: 1/1"}}
rewards[HANDIN],rewards[DUNGEON]=4550,4150
local foreign={uiMapID=1453,position={GetXY=function()return .4,.6 end}}
pin,native=foreign,224
AT.GetQuestHUDManualFocus=function()return 224 end
AT.GetWalkingNavigationID=function()return 224,"hud" end
AT.FocusQuestFromWorldMap=function()writes=writes+1;return true end
WorldMapFrame.GetMapID=function()return openToMap end
AT.ToggleLevelGuide();flush()
local w=assert(env.NQTLevelGuide)
local f=w.batchView
local function click(b)
 assert(b and b:IsShown() and b.scripts.OnClick,"missing visible control")
 b.scripts.OnClick(b,"LeftButton")
end
local function query(q)
 for _,b in ipairs(w.quests) do
  if b:IsShown() and b.record and b.record.id==q then return b end
 end
end
local function chooseArea(needle)
 w.search:SetText(needle)
 for _,a in ipairs(w.areas)do
  if a:IsShown() and a.place and a.place.name==needle then click(a);return end
 end
 error("visible area missing: "..needle)
end
local function expect(q,mode,map)
 assert(w.mode==mode and w.browseQuest and w.browseQuest.id==q and w.selectedQuest==q,
   "returning to "..mode.." dropped your explicit verified Browse selection "..q)
 assert(query(q) and w.mapButton:IsShown() and w.mapButton.map==map)
end
local function journeyInspect()
 click(w.batchTab);click(f.bestAreas)
 assert(f.areaPicker:IsShown())
end
click(w.tabs.zones)
assert(w.inQuestLog:GetChecked())
w.inQuestLog:SetChecked(false);click(w.inQuestLog)
chooseArea("The Hinterlands")
click(query(HANDIN))
w.search:SetText("") -- ensure an unselected Browse view defaults elsewhere
expect(HANDIN,"zones",1453)
assert(w.selection=="zone:1425" and w.art.destination and w.art.destination.phase=="turn_in")
journeyInspect()
click(w.tabs.zones)
expect(HANDIN,"zones",1453)
local before=mapQueries
openToMap=nil
click(w.mapButton)
assert(openToMap==1453 and mapQueries-before<20,"explicit held Map still follows the verified city, not the original catalog")
openToMap=nil;requests=false
local function applyKind(kind)
 for _,tile in ipairs(w.badges) do if tile:IsShown() and tile.key==kind then click(tile);return end end
 error("missing real objective kind badge "..tostring(kind))
end
local zoneKind=query(HANDIN).record.kind
applyKind(zoneKind);assert(w.questKind==zoneKind)
click(w.tabs.dungeons)
assert(w.questKind==nil,"manual tab switch leaked Zones objective filter into Dungeons")
chooseArea("Zul'Farrak")
click(query(DUNGEON))
w.search:SetText("")
expect(DUNGEON,"dungeons",1419)
assert(w.selection~="zone:1425")
for _,term in ipairs({"Zul’Farrak","zulfarrak","  ZULFARRAK  "}) do
 w.search:SetText(term)
 expect(DUNGEON,"dungeons",1419)
 assert(w.selection~="zone:1425" and pin==foreign and native==224 and writes==0)
end
w.search:SetText("Zulfarrak-not-a-dungeon")
assert(not query(DUNGEON),"unrelated search must not show the dungeon's quests")
w.search:SetText("")
expect(DUNGEON,"dungeons",1419)
local dungeonKind=query(DUNGEON).record.kind
applyKind(dungeonKind);assert(w.questKind==dungeonKind)
click(w.tabs.zones);expect(HANDIN,"zones",1453);assert(w.questKind==zoneKind)
click(w.tabs.dungeons);expect(DUNGEON,"dungeons",1419);assert(w.questKind==dungeonKind)
journeyInspect();click(w.tabs.dungeons);expect(DUNGEON,"dungeons",1419)
-- Clear all filters in this tab, not the other tab or hide-held policy.
applyKind(dungeonKind=="kill" and "collect" or "kill")
w.search:SetText("zulfarrak");w.low:SetText("43");w.high:SetText("55")
assert(not query(DUNGEON),"the contrasting objective filter should hide the selected dungeon quest")
local clear
for _,part in ipairs(w.filters) do
 if part.caption and part.caption:GetText()=="Clear filters" then clear=part;break end
end
click(assert(clear))
assert(w.questKind==nil and w.search:GetText()=="" and w.low:GetText()=="" and w.high:GetText()==""
    and not w.inQuestLog:GetChecked(),"Clear filters left the quest-type filter active")
expect(DUNGEON,"dungeons",1419)
click(w.tabs.zones);expect(HANDIN,"zones",1453);assert(w.questKind==zoneKind)
click(w.tabs.dungeons);expect(DUNGEON,"dungeons",1419);assert(w.questKind==nil)
-- The saved explicit selection is not permission to show a hidden held
-- quest. It can reappear if the player explicitly changes that filter.
w.inQuestLog:SetChecked(true);click(w.inQuestLog)
click(w.tabs.zones)
assert(w.inQuestLog:GetChecked() and not query(HANDIN) and w.selectedQuest~=HANDIN)
w.inQuestLog:SetChecked(false);click(w.inQuestLog)
expect(HANDIN,"zones",1453)
-- Later live game completion while away clears only the retired quest.
journeyInspect()
held={entry(DUNGEON,true),entry(OTHER,false)};finished[HANDIN]=true
w.scripts.OnEvent(w,"QUEST_TURNED_IN",HANDIN);flush()
click(w.tabs.zones)
assert(w.selectedQuest~=HANDIN and not query(HANDIN) and not (w.browseQuest and w.browseQuest.id==HANDIN),
 "returning to an older Browse tab must not resurrect a turned-in quest")
click(w.tabs.dungeons);expect(DUNGEON,"dungeons",1419)
assert(pin==foreign and native==224 and writes==0 and AT.char.levelGuideBatchPilotRecords==nil)
print("PASS independent explicit Zones/Dungeons selections through Journey and Best Areas; real remote ready maps, unchanged hide-held and native pin, completion cannot resurrect the old Browse choice")

-- A manually opened dungeon is a real Browse choice even before a quest is clicked.
local localArea=assert(w.renderedPlaceID)
local another
for _,r in ipairs(w.areas) do
 if r:IsShown() and r.place and r.place.id~=localArea then another=r;break end
end
assert(another,"need another real visible dungeon for the resume case")
local chosenID,chosenName=another.place.id,another.place.name
click(another)
assert(w.selection==chosenID and not w.browseQuest and not w.selectedQuest)
journeyInspect()
click(w.tabs.dungeons)
assert(w.selection==chosenID and w.heroName:GetText()==chosenName and not w.browseQuest and not w.selectedQuest,
 "returning to Dungeons forgot the explicitly opened area before a quest was selected")
click(w.tabs.zones)
assert(w.mode=="zones" and w.renderedPlaceID~=chosenID)
click(w.tabs.dungeons)
assert(w.selection==chosenID and w.heroName:GetText()==chosenName and pin==foreign and native==224 and writes==0)
w.search:SetText("not-a-dungeon-query")
assert(w.heroName:GetText()=="No matching areas","a remembered area must not bypass an explicit search")
w.search:SetText("")
assert(w.selection==chosenID and w.heroName:GetText()==chosenName and not w.browseQuest)
print("PASS explicit dungeon area survives Journey and Zones visits without inventing a quest choice or changing navigation")


;(function()
 local function scrollAreas(d)
  w.areaSurface.scripts.OnMouseWheel(w.areaSurface,d)
 end
 local function firstArea()
  return assert(w.areas[1].place.id)
 end
 scrollAreas(-1);scrollAreas(-1);scrollAreas(-1)
 local dungeonAnchor=firstArea()
 assert(w.areaOffset>1 and dungeonAnchor~=chosenID)
 journeyInspect();click(w.tabs.dungeons)
 assert(w.selection==chosenID and firstArea()==dungeonAnchor,
  "returning to the selected Dungeon loses the actual browsed scroll anchor")
 click(w.tabs.zones)
 w.search:SetText("");w.low:SetText("");w.high:SetText("")
 scrollAreas(-1);scrollAreas(-1)
 local zoneAnchor=firstArea()
 assert(zoneAnchor~=dungeonAnchor and w.areaOffset>1)
 journeyInspect();click(w.tabs.zones)
 assert(firstArea()==zoneAnchor,"a Zone wheel anchor must be independent of Dungeons")
 click(w.tabs.dungeons)
 assert(w.selection==chosenID and firstArea()==dungeonAnchor)
 -- A different explicit area choice invalidates the old wheel anchor.
 local newTile=assert(w.areas[2]);local newID=assert(newTile.place.id)
 click(newTile)
 assert(w.selection==newID)
 journeyInspect();click(w.tabs.dungeons)
 assert(w.selection==newID and firstArea()~=dungeonAnchor,
  "opening a new Dungeon must use its normal selection, not the old viewport")
 scrollAreas(-1);local moved=firstArea()
 w.search:SetText("Gnomeregan")
 journeyInspect();click(w.tabs.dungeons)
 assert(w.heroName:GetText()=="Gnomeregan" and firstArea()~=moved,
  "a new filter cannot restore an excluded stale dungeon anchor")
 w.search:SetText("")
 scrollAreas(-1);scrollAreas(-1);local template=firstArea()
 assert(w.areaOffset>1)
 journeyInspect()
 guid="Player-123-8072";AT.char={}
 click(w.tabs.dungeons)
 assert(firstArea()~=template and w.areaOffset==1,"a different character must not inherit the old scroll")
 assert(pin==foreign and native==224 and writes==0 and not AT.char.levelGuideBatchPilotRecords)
 print("PASS deliberate per-character Zones and Dungeons area scroll survives other Guide tabs without inheriting stale anchors")
end)()
