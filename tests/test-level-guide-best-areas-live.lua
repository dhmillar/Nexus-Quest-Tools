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
 function obj:CreateFontString()
  local font=object()
  self.fonts=self.fonts or {};self.fonts[#self.fonts+1]=font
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





local area,level,side,race,class,guid=1446,50,"Alliance",3,3,"Player-123-1000"
local offers,held,finished,rewards,blocked,gray={}, {}, {}, {}, {}, {}
local cap,menuNPC,writes=25,nil,0
UnitLevel=function()return level end
UnitFactionGroup=function()return side end
UnitRace=function()return race==3 and "Dwarf" or "Orc",race==3 and "Dwarf" or "Orc",race end
UnitClass=function()return "Hunter","HUNTER",class end
UnitGUID=function()return guid end
UnitName=function(unit)if unit=="npc" or unit=="questnpc" then return menuNPC end end
GetQuestGreenRange=function()return 9 end
C_Map.GetBestMapForUnit=function()return area end
C_Map.GetMapInfo=function(i)
 local names={[1446]="Tanaris",[1434]="Stranglethorn Vale",[1429]="Elwynn Forest",[1412]="Mulgore"}
 if names[i] then return {name=names[i],mapType=3} end
end
C_Map.GetMapWorldSize=function()return 4000,3500 end
C_Map.SetUserWaypoint=function()writes=writes+1 end
C_Map.ClearUserWaypoint=function()writes=writes+1 end
AcceptQuest=function()writes=writes+1 end
C_SuperTrack={SetSuperTrackedQuestID=function()writes=writes+1 end}
C_GossipInfo={GetAvailableQuests=function()
 if menuNPC then return {{questID=95770,title="Locating the Lost City",questLevel=40}} end
 return {}
end}
GossipFrame={IsShown=function()return menuNPC~=nil end}
C_QuestLog={
 IsQuestFlaggedCompleted=function(id)return finished[id]==true end,
 IsQuestTrivial=function(id)if gray[id] then return true end end,
 IsQuestDisabledForSession=function(id)return blocked[id] end,
 IsOnQuest=function(id)for _,r in ipairs(held)do if r.questID==id then return true end end;return false end,
 GetNumQuestLogEntries=function()return #held end,
 GetInfo=function(i)return held[i] end,
 GetQuestsOnMap=function(m)return offers[m] or {} end,
 GetMaxNumQuests=function()return cap end,
 GetQuestRewardXP=function(id)return rewards[id] end,
}
local progress={}
C_QuestLog.GetQuestObjectives=function(q)return progress[q] end
AT.db={enabled=true,questHUDEnabled=true}
local function load(f)assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
for _,f in ipairs({"DungeonCatalog","LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers","ForeverQuestFacts","EverlootDrops","NQTDB",
 "GuidedBatch","JourneyRecommendations","GuidedSequence","LevelGuideBatchView","LevelGuide"}) do load(f) end
local data=AT.ForeverLevelGuideQuests
local function live(q,map)
 local title=assert(data[q][9])
 local p
 for _,point in ipairs(AT.LevelGuideQuestGivers[q] or {}) do if point[1]==map then p=point;break end end
 return {questID=q,isQuestStart=true,startMapID=map,x=p and p[2],y=p and p[3],questGiverName=p and p[6],title=title}
end
local function row(q,ready)return {questID=q,title=data[q][9],level=data[q][2],isComplete=ready and 1 or nil,isHeader=false} end
local function click(o)
 assert(o and o:IsShown() and o.scripts.OnClick,"button missing/unavailable")
 o.scripts.OnClick(o,"LeftButton")
end
local function findButton(parent,name)
 for _,e in ipairs(frames) do
  if e.parent==parent and e:IsShown() and e.caption and e.caption:GetText()==name then return e end
 end
end
local w,f,picker
local function observe(e,id)w.scripts.OnEvent(w,e,id)end
local function place(id)
 for _,p in ipairs(w.result.places)do if p.id==id then return p end end
end
local function has(rows,id)
 for _,r in ipairs(rows or {})do if r.id==id then return r end end
end
local function areaRow(id)
 for _,r in ipairs(picker.rows)do if r:IsShown() and r.item and r.item.id==id then return r end end
end
local function navigate(name)click(findButton(picker,name))end
local TAN,ZF,STV="zone:1446","dungeon:zul'farrak","zone:1434"
-- Example 1: a level-50 Alliance character in Gadgetzan with offers at their
-- real NPC coordinates, including a neutral ZF quest that starts outdoors,
-- a Booty Bay offer, a wrong-faction Mulgore offer, a zero-XP hand-in, and a
-- completed first-time quest that shares the hand-in's name.
offers[1446]={live(2768,1446),live(8365,1446),live(8366,1446),live(1707,1446)}
offers[1412]={live(96775,1412)}
offers[1434]={live(2872,1434)}
held={row(1878,true)}
finished[1707]=true
local samples=AT.NQTDB.GuideMeasuredQuestXP
assert(samples[8365][50]==4017 and samples[8366][50]==4017)
rewards={[2768]=6400,[96775]=7500,[8365]=samples[8365][50],[8366]=samples[8366][50],[2872]=700,[1878]=99999}
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=assert(w.batchView);picker=assert(f.areaPicker)
assert(not w.inQuestLog:IsShown(),"level guide fixture starts in real default Journey")
local heldGray
for _,r in ipairs(f.rows) do
 if r:IsShown() and r.info and r.info.id==1878 and r.info.status=="turn_in" then heldGray=true end
end
assert(heldGray,"known no-XP repeat work must remain visible in Journey")
local tan=assert(place(TAN));local zf=assert(place(ZF))
assert(has(tan.quests,8365) and has(tan.quests,8366) and not has(tan.quests,1707),"same-level neutral and completion guards")
assert(has(zf.quests,2768) and not has(zf.quests,96775),"base classification only offers correct faction")
assert(has(place(STV).quests,2872) and not has(tan.quests,2872) and has(place(STV).quests,2872).journeyOffers[STV]=="map_offer","real Booty Bay pickup belongs once to the observed outdoor starter area")
assert(has(zf.quests,2768).journeyOffers[TAN]=="map_offer","fixture should have an observed dungeon pickup in town")
-- Mode must actually refresh its party-size weighting AND label.
local soloWork=assert(has(tan.quests,8366)).work
click(w.partyChoice);click(w.group[3])
tan=assert(place(TAN))
assert(w.partyChoice.caption:GetText()=="3 players","Journey must show selected party size, not stale Solo")
assert(has(tan.quests,8366).work<soloWork,"kill effort must use the selected party pace")
-- Real Red Linen Goods (#83, item 1019) uses the observed solo sample for
-- its remaining collection effort rather than charging again for bags held.
progress[83]={{type="item",itemID=1019,numFulfilled=0,numRequired=6,finished=false,text="Red Linen Bandanas: 0/6"}}
local collectSolo=AT.ScoreLevelGuideQuest(83,data[83],10,1,{held=true,status="In log"})
progress[83][1].numFulfilled=5
local collectRemaining=AT.ScoreLevelGuideQuest(83,data[83],10,1,{held=true,status="In log"})
assert(math.abs(collectRemaining.lowRate-13/21)<1e-8 and collectRemaining.items==1
 and collectRemaining.work<collectSolo.work,"known rate and live progress must determine remaining effort")
click(f.dungeon);click(f.bestAreas)
local ta=assert(areaRow(TAN),"Tanaris should have available work").item
local z=assert(areaRow(ZF),"eligible outdoor pickup must appear under Zul'Farrak when opt-in enabled").item
assert(not has(ta.rows,1878) and ta.counts.turn_in==0,"non-XP held work cannot affect Best areas")
local fitting=0
for _,q in ipairs(tan.quests)do if q.fits and q.status=="Recorded start" then fitting=fitting+1 end end
assert(ta.leads==fitting,"gray and out-of-band starts cannot inflate area leads")
assert(has(ta.rows,8365) and has(ta.rows,8366))
local sta=assert(areaRow(STV)).item
assert(has(sta.rows,2872) and not has(ta.rows,2872) and sta.verified==700)
assert(not has(ta.rows,2768) and has(z.rows,2768) and z.verified==6400)
assert(ta.verified==8034 and ta.confirmed==2 and ta.mix.collect==1 and ta.mix.kill==1 and ta.mix.other==0,"only ready, eligible quest XP and types count")
assert(has(z.rows,2768).offerPlaceName=="Tanaris" and has(sta.rows,2872).offerPlaceName==nil)
assert(areaRow(TAN).detail:GetText():find("2 steps",1,true),"actionable count should be explicit")
click(areaRow(ZF).preview)
assert(areaRow(2768).detail:GetText():find("Starts in Tanaris",1,true))
assert(areaRow(2768).detail:GetText():find("6400 XP",1,true))
local rankedDungeon=assert(areaRow(2768))
assert(rankedDungeon.map and rankedDungeon.map:IsShown(),
 "a dungeon recommendation must expose a passive chart for its real outdoor offer")
-- The top-level Best areas button is a fresh comparison, not an
-- implicit return to a previous dungeon or Journey continuation detail.
navigate("Journey")
assert(not picker:IsShown())
click(f.bestAreas)
assert(areaRow(TAN) and areaRow(STV) and areaRow(ZF) and not areaRow(2768),
 "reopening Best areas trapped the player in the previous Zul'Farrak detail")
click(areaRow(ZF).preview)
rankedDungeon=assert(areaRow(2768))
local oldSelect=w.selection
openToMap=nil
click(rankedDungeon.map)
assert(openToMap==1446 and picker:IsShown() and w.selection==oldSelect and writes==0,
 "Zul'Farrak pickup is in Gadgetzan, not at the dungeon, and map view must not track")
-- Real capacity changes before the next quest-log event. An old button
-- cannot claim the pickup still actionable or open the wrong fallback map.
cap=1
openToMap=nil
click(rankedDungeon.map)
assert(not openToMap and writes==0 and not areaRow(2768).map:IsShown()
 and areaRow(2768).item.blockedReason=="log_full")
cap=25;observe("QUEST_LOG_UPDATE")
rankedDungeon=assert(areaRow(2768))
assert(rankedDungeon.map:IsShown())
-- A recycled old frame may represent a blocked or vanished row. Its inert
-- callback must not open anything even with model data still on an earlier paint.
local guidBefore=guid
guid="Player-123-5581"
rankedDungeon.map.scripts.OnClick(rankedDungeon.map,"LeftButton")
assert(not openToMap and writes==0,"an old recommendation must not act for another character")
guid=guidBefore
offers[1446]={{questID=8365,isQuestStart=true,startMapID=1446,x=.45,y=.48},
 {questID=8366,isQuestStart=true,startMapID=1446,x=.45,y=.48},live(1707,1446)}
click(rankedDungeon.map)
assert(not openToMap and not areaRow(2768),"an expired offer must not reopen its historical giver chart")
offers[1446]={live(2768,1446),live(8365,1446),live(8366,1446),live(1707,1446)}
observe("QUEST_POI_UPDATE")
assert(areaRow(2768).map:IsShown())
navigate("All areas")
assert(not areaRow(ZF).map:IsShown(),"an area summary cannot reuse a recycled quest Map hitbox")
print("PASS ranked Zul'Farrak outdoor pickup chart and stale offer/slot/owner, no navigation writes")
-- Volume and XP respond to measured reward changes, not name or location order.
local old=ta.score
rewards[8365]=6500;observe("QUEST_LOG_UPDATE")
assert(areaRow(TAN).item.score>old and areaRow(TAN).item.verified==10517)
-- Narrow native capacity: blocked pickups must not contribute ready XP.
cap=1;observe("QUEST_LOG_UPDATE")
ta=assert(areaRow(TAN)).item
assert(ta.confirmed==2 and #ta.rows==0 and #ta.blocked==2 and ta.verified==0 and ta.estimated==0)
assert(ta.blocked[1].blockedReason=="log_full")
cap=nil;observe("QUEST_LOG_UPDATE")
ta=assert(areaRow(TAN)).item
assert(ta.verified==0 and ta.blocked[1].blockedReason=="capacity_unknown")
-- A genuine post-level-up out-of-band held dungeon quest remains browsable
-- but must not affect Recommended. Keep the active (placed) held row intact.
cap=25;level=55;held={row(2768,false)};offers={};observe("PLAYER_LEVEL_UP")
zf=assert(place(ZF));assert(not zf.inBand and has(zf.quests,2768) and not has(zf.quests,2768).fits)
assert(not areaRow(ZF),"outside the suggested dungeon band should not rank")
w.ShowJourneyAreaInBrowser(zf)
w.inQuestLog:SetChecked(false);click(w.inQuestLog)
assert(w.mode=="dungeons" and w.renderedPlaceID==ZF,"manual dungeon browsing remains available outside its suggested band")
local kept
for _,r in ipairs(w.quests)do if r.record and r.record.id==2768 then kept=true end end
assert(kept,"manual dungeon can still show the held quest outside its XP ranking band")
-- Example 2: Horde Hunter, level 40 in Stranglethorn. Never assume completion
-- or eligibility for a strict chain from a neighboring map record.
area,level,side,race,guid=1434,40,"Horde",2,"Player-123-2000"
held,finished,offers={},{},{[1434]={live(95770,1434)}}
rewards={[95770]=4550}
observe("PLAYER_ENTERING_WORLD");click(w.batchTab);click(f.bestAreas)
local stv=assert(place(STV))
assert(has(stv.lockedChains,95770),"unmet exact prerequisite must remain recorded/locked")
local sr=areaRow(STV)
if sr then assert(not has(sr.item.rows,95770),"map marker alone cannot override the strict chain") end
menuNPC="Kin'weelay";observe("GOSSIP_SHOW")
sr=assert(areaRow(STV),"actually speaking to the giver verifies the real offer")
assert(has(sr.item.rows,95770) and sr.item.verified==4550 and sr.item.counts.pick_up==1)
blocked[95770]=true;observe("QUEST_LOG_UPDATE");sr=areaRow(STV)
if sr then assert(not has(sr.item.rows,95770),"session-disabled quest is never a recommended pickup") end
blocked[95770]=nil;menuNPC=nil;finished[95748]=true;observe("QUEST_QUERY_COMPLETE")
sr=assert(areaRow(STV));assert(has(sr.item.rows,95770),"completion history unlocks the same live map offer")
finished[95770]=true;observe("QUEST_QUERY_COMPLETE");sr=areaRow(STV)
if sr then assert(not has(sr.item.rows,95770),"completed quest must never keep its XP rank") end
level=60;offers={};held={row(95770,false)};finished={};observe("PLAYER_LEVEL_UP")
assert(not picker.rows[1]:IsShown() and picker.hint:GetText():find("Level cap",1,true))
navigate("Journey")
local remain
for _,r in ipairs(f.rows)do if r:IsShown() and r.info and r.info.id==95770 then remain=true end end
assert(remain,"at the level cap, Journey still shows unfinished held work")
assert(writes==0,"recommendations, previews and filters must stay read only")
print("PASS Best areas: actual neutral outdoor/dungeon pickups, party UI and remaining work, exact/eligible XP, capacity, Browse vs level band/cap, two factions and strict-chain evidence")
-- These three observed Forever quests have the same name and same provided
-- item, but their pickups are distinct carcasses on the Darkshore coastline.
local heldNorth,offeredMiddle,offeredSouth=4723,4728,4733
local DARK=1439
local normalMapInfo=C_Map.GetMapInfo
C_Map.GetMapInfo=function(id)
 if id==DARK then return {mapType=3,name="Darkshore"} end
 if id==1440 then return {mapType=3,name="Ashenvale"} end
 return normalMapInfo(id)
end
AT.ToggleLevelGuide();AT.char={}
area,level,side,race,guid=1440,18,"Alliance",3,"Player-123-5460"
held,finished,offers,blocked,gray={row(heldNorth,true)},{},{},{},{}
rewards={[heldNorth]=460,[offeredMiddle]=490,[offeredSouth]=725} -- simulated exact runtime readings
assert(data[heldNorth][9]==data[offeredMiddle][9] and data[heldNorth][9]==data[offeredSouth][9]
 and data[heldNorth][10][1][2]==12242 and data[offeredMiddle][10][1][2]==12242 and data[offeredSouth][10][1][2]==12242)
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView;picker=f.areaPicker
assert(not f.nextQuest,"remote turn-in has not been falsely placed in the current zone")
-- Move into Darkshore and level up before the freshly visible starts arrive.
area,level=DARK,19;observe("ZONE_CHANGED_NEW_AREA");observe("PLAYER_LEVEL_UP",19)
assert(f.nextQuest==heldNorth and f.nextStatus=="turn_in")
local middle={questID=offeredMiddle,isQuestStart=true,startMapID=DARK,x=.362,y=.712}
local south={questID=offeredSouth,isQuestStart=true,startMapID=DARK,x=.314,y=.872}
offers[DARK]={middle,south};observe("QUEST_POI_UPDATE")
local fresh=assert(place("zone:1439"))
assert(has(fresh.quests,heldNorth).held and has(fresh.quests,offeredMiddle) and has(fresh.quests,offeredSouth),
 "separately verified same-name carcass tasks must not be collapsed across the level/zone change")
local function journeyRow(id)
 for _,v in ipairs(f.rows)do if v:IsShown() and v.info.id==id then return v end end
end
assert(journeyRow(heldNorth).info.status=="turn_in" and journeyRow(offeredMiddle).info.status=="pick_up"
 and journeyRow(offeredSouth).info.status=="pick_up")
click(f.start)
local active=AT.char.levelGuideBatchPilotRecords[guid]
assert(#active.ids==3 and active.ids[1]==heldNorth,"explicit Journey should save each actual independent quest once")
click(f.bestAreas)
local ds=assert(areaRow("zone:1439")).item
assert(ds.confirmed==3 and ds.counts.turn_in==1 and ds.counts.pick_up==2 and ds.verified==1675 and ds.estimated==0)
-- One offer becomes independently unavailable. Its duplicate-looking
-- neighbor and the true held hand-in stay active; no prior count or XP leaks.
blocked[offeredSouth]=true;observe("QUEST_POI_UPDATE")
ds=assert(areaRow("zone:1439")).item
assert(ds.confirmed==2 and ds.counts.turn_in==1 and ds.counts.pick_up==1 and ds.verified==950)
assert(not has(ds.rows,offeredSouth))
blocked[offeredSouth]=nil;observe("QUEST_POI_UPDATE")
navigate("Journey")
w.ShowJourneyAreaInBrowser(fresh)
if w.inQuestLog:GetChecked() then w.inQuestLog:SetChecked(false);click(w.inQuestLog) end
local visible={}
for _,v in ipairs(w.quests)do if v:IsShown() and v.record and v.record.confirmed then visible[v.record.id]=true end end
assert(visible[heldNorth] and visible[offeredMiddle] and visible[offeredSouth],"Browse must display the same three exact local quests")
click(w.batchTab)
-- Distinguish actual completion, another accepted quest and a live new
-- offer even though all share the exact display name and item type.
held={row(heldNorth,true),row(offeredMiddle,false)};offers[DARK]={south}
observe("QUEST_ACCEPTED",offeredMiddle)
held={row(offeredMiddle,false)};finished[heldNorth]=true
observe("QUEST_TURNED_IN",heldNorth)
assert(journeyRow(heldNorth).info.status=="turned_in" and journeyRow(offeredMiddle).info.status=="objectives"
 and journeyRow(offeredSouth).info.status=="pick_up" and f.nextQuest==offeredMiddle)
click(f.bestAreas)
ds=assert(areaRow("zone:1439")).item
assert(ds.confirmed==2 and ds.counts.turn_in==0 and ds.counts.objective==1 and ds.counts.pick_up==1
 and ds.verified==1215 and not has(ds.rows,heldNorth),
 "a completed distinct quest must retire only its own ready count and XP")
assert(writes==0,"same-name correction does not move, accept or track quests")
print("PASS witnessed Darkshore carcass paths stay distinct across arrival/level, local Journey, exact Best Areas XP, disabled guard and Browse")

-- The two item signatures of the Beached Sea Turtle quests have five distinct
-- world pickups. Same title, item and turn-in must not hide an actual offer.
-- Used as simulated native sightings, not shipped GPS coordinates.
local DARK="zone:1439"
local getMap=C_Map.GetMapInfo
C_Map.GetMapInfo=function(id)
 if id==1439 then return {name="Darkshore",mapType=3} end
 return getMap(id)
end
local turtle={
 [4722]={.372,.622},[4725]={.442,.207},[4727]={.531,.182},
 [4731]={.318,.837},[4732]={.313,.856},[4730]={.329,.811},
}
local function turtleOffer(q)
 local p=assert(turtle[q])
 return {questID=q,title=data[q][9],isQuestStart=true,startMapID=1439,x=p[1],y=p[2]}
end
area,level,side,race,guid=1439,19,"Alliance",4,"Player-123-6073"
held,finished,blocked={row(4722,true),row(4725,false)},{},{}
offers={[1439]={turtleOffer(4727),turtleOffer(4730),turtleOffer(4731),turtleOffer(4732)}}
rewards={[4722]=460,[4725]=545,[4727]=545,[4730]=575,[4731]=725,[4732]=725}
observe("PLAYER_ENTERING_WORLD")
local shoreline=assert(place(DARK),"Darkshore guide place missing")
for _,qid in ipairs({4722,4725,4727,4730,4731,4732}) do
 assert(has(shoreline.quests,qid),"distinct Darkshore carcass quest collapsed: "..qid)
end
click(f.bestAreas)
local coastal=assert(areaRow(DARK)).item
assert(coastal.verified==3575 and coastal.counts.turn_in==1 and coastal.counts.objective==1
 and coastal.counts.pick_up==4,"separate held, ready and pickup XP must count exactly once")
navigate("Journey")
for _,qid in ipairs({4722,4725,4727,4730,4731,4732}) do
 local visible=false
 for _,r in ipairs(f.rows) do
  if r:IsShown() and r.info and r.info.id==qid then visible=true;break end
 end
 assert(visible,"Journey did not show exact independent row "..qid)
end
w.ShowJourneyAreaInBrowser(shoreline)
w.inQuestLog:SetChecked(false);click(w.inQuestLog)
local browserRows={}
for _,r in ipairs(w.quests) do if r.record then browserRows[r.record.id]=true end end
for _,qid in ipairs({4722,4725,4727,4730,4731,4732}) do
 assert(browserRows[qid],"manual Browse dropped exact independent row "..qid)
end
-- A stale map POI at a completed site or a session-disabled offer must never
-- be resurrected by the identity exception. Other sites remain unaffected.
held={row(4725,false),row(4731,true)}
finished={[4722]=true};blocked={[4727]=true}
offers[1439][#offers[1439]+1]=turtleOffer(4722)
observe("QUEST_LOG_UPDATE")
click(w.batchTab);click(f.bestAreas)
coastal=assert(areaRow(DARK)).item
assert(not has(coastal.rows,4722) and not has(coastal.rows,4727))
assert(has(coastal.rows,4725) and has(coastal.rows,4730) and has(coastal.rows,4731) and has(coastal.rows,4732))
assert(coastal.verified==2570 and coastal.counts.pick_up==2 and coastal.counts.turn_in==1
 and coastal.counts.objective==1,"independent completion/disabled updates must preserve only current XP")
-- Offers withdrawn by the server, never inferred from historical coordinates.
offers={}
observe("QUEST_LOG_UPDATE")
coastal=assert(areaRow(DARK)).item
assert(not has(coastal.rows,4730) and not has(coastal.rows,4732) and coastal.verified==1270)
assert(writes==0,"coastal census/refresh must stay read only")
print("PASS distinct Darkshore turtle and creature tasks: supported phases/read-only refresh, no stale or cold offers")
-- Two separate first-time reputation payments in the same city, same title,
-- same item. Native map/held structures are modeled from exact current IDs;
-- fixture's rounded pending-offer positions are not imported as production GPS.
local IRON="zone:1455"
local earlierMap=C_Map.GetMapInfo
C_Map.GetMapInfo=function(id)
 if id==1455 then return {name="Ironforge",mapType=3,parentMapID=1426} end
 return earlierMap(id)
end
local wool,bagReads=0,0
local bagFail
C_Item={GetItemCount=function(item,inBank,includeUses,reagentBank,accountBank)
 if item~=2592 then return 0 end
 bagReads=bagReads+1
 assert(inBank==false and includeUses==false and reagentBank~=true and accountBank~=true,
   "Only spendable inventory wool can prove independent turn-ins")
 if bagFail then error("not readable") end
 return wool
end}
local originalMapOffers=C_QuestLog.GetQuestsOnMap
local mapReads=0
C_QuestLog.GetQuestsOnMap=function(map)
 mapReads=mapReads+1
 return originalMapOffers(map)
end
C_QuestLog.IsRepeatableQuest=function(q)return q==7806 or q==7812 end
local function atIron(q)
 local first=q==7802 or q==7806
 return {questID=q,title=data[q][9],isQuestStart=true,startMapID=1455,
   x=first and .432 or .740,y=first and .319 or .478,
   questGiverName=first and "Mistina Steelshield" or "Bubulo Acerbus"}
end
area,level,side,race,guid=1455,52,"Alliance",3,"Player-123-5480"
held,finished,blocked={},{},{}
rewards={[7802]=670,[7807]=650,[7806]=0,[7812]=0}
offers={[1455]={atIron(7802),atIron(7807)}}
observe("PLAYER_ENTERING_WORLD")
local foundIron=assert(place(IRON),"Ironforge must resolve from its actual catalog AreaTable")
assert(has(foundIron.quests,7802) and has(foundIron.quests,7807),
 "Independent native Ironforge wool offers must not collapse by title and item")
assert(has(foundIron.quests,7802).giver.name=="Mistina Steelshield")
assert(has(foundIron.quests,7807).giver.name=="Bubulo Acerbus")
assert(has(foundIron.quests,7802).items==60 and has(foundIron.quests,7807).items==60)
click(f.bestAreas)
local iron=assert(areaRow(IRON)).item
assert(iron.verified==1320 and iron.counts.pick_up==2 and iron.counts.turn_in==0,
 "Two verified offers have independent future XP and must not count as immediate hand-ins")
assert(bagReads==0,"no bag count needed for ordinary pickups")
-- Cold/complete/unavailable is not live proof and cannot bring back an offer.
blocked[7807]=true;observe("QUEST_LOG_UPDATE")
iron=assert(areaRow(IRON)).item
assert(iron.verified==670 and iron.counts.pick_up==1 and not has(iron.rows,7807))
blocked={}
offers={}
observe("QUEST_LOG_UPDATE")
local early=areaRow(IRON)
assert(not early or not has(early.item.rows,7802) and not has(early.item.rows,7807))
-- Simulate both log rows at several bag quantities. Real in-progress rows
-- must not disappear simply because two payments do not fit in the bag.
local function readIron()
 local row=areaRow(IRON)
 return row and row.item or {verified=0,counts={objective=0,turn_in=0},rows={}}
end
local function journeyRow(qid)
 for _,r in ipairs(f.rows) do
  if r:IsShown() and r.info and r.info.id==qid then return r end
 end
end
local function confirmBrowse(expectedXP)
 local placeIron=assert(place(IRON))
 w.ShowJourneyAreaInBrowser(placeIron)
 w.inQuestLog:SetChecked(false);click(w.inQuestLog)
 local visible,view={},{}
 for _,r in ipairs(w.quests) do
  if r.record then visible[r.record.id]=true; view[#view+1]=r.record end
 end
 assert(visible[7802] and visible[7807],"manual Browse must keep both distinct native rows regardless of stock")
 assert(AT.SummarizeLevelGuideArea(placeIron,view,w.mode).availableXP==expectedXP,
   "manual Browse reward total must not count two immediate payments from one stack")
 click(w.batchTab)
end
local function readJourney()
 if picker:IsShown() then navigate("Journey") end
 return assert(journeyRow(7802)),assert(journeyRow(7807))
end
wool=0
held={row(7802,false),row(7807,false)}
progress[7802]={{type="item",itemID=2592,numRequired=60,numFulfilled=0,finished=false}}
progress[7807]={{type="item",itemID=2592,numRequired=60,numFulfilled=0,finished=false}}
observe("QUEST_LOG_UPDATE")
iron=readIron()
assert(iron.counts.objective==2 and iron.counts.turn_in==0 and iron.verified==1320,
 "two real in-progress tasks stay visible as future work despite zero bags")
local jA,jB=readJourney()
assert(jA.info.status=="objectives" and jB.info.status=="objectives")
confirmBrowse(1320)
click(f.bestAreas)
-- A native ready mark with fewer than 60 temporarily disagrees with the
-- physical stock. Only that contradictory phase waits; the other is work.
wool=59
held={row(7802,true),row(7807,false)}
progress[7802][1].numFulfilled=60;progress[7802][1].finished=true
observe("QUEST_LOG_UPDATE")
iron=readIron()
assert(iron.counts.objective==1 and iron.counts.turn_in==0 and iron.verified==650)
jA,jB=readJourney()
assert(jA.info.status=="waiting_for_materials" and not jA.info.actionable and jB.info.status=="objectives")
confirmBrowse(650)
click(f.bestAreas)
-- Bias checks with both native ready flags: same stock does not pay twice.
held={row(7802,true),row(7807,true)}
progress[7807][1].numFulfilled=60;progress[7807][1].finished=true
observe("QUEST_LOG_UPDATE")
iron=readIron()
assert(iron.counts.turn_in==0 and iron.verified==0,"59 wool cannot pay either native-ready request yet")
wool=0;observe("BAG_UPDATE_DELAYED")
iron=readIron()
assert(iron.counts.turn_in==0 and iron.verified==0,"zero wool cannot pay either native-ready request yet")
wool=60;observe("BAG_UPDATE_DELAYED")
iron=readIron()
assert(iron.counts.turn_in==1 and iron.verified==670,"60 spendable wool may pay only one donation")
local before=mapReads
wool=119;observe("BAG_UPDATE_DELAYED");observe("BAG_UPDATE_DELAYED")
assert(mapReads==before,"same-tier stock churn cannot rebuild the quest census")
assert(readIron().counts.turn_in==1)
jA,jB=readJourney()
assert(jA.info.status=="turn_in" and jB.info.status=="waiting_for_materials")
assert(jB.status:GetText()=="Check Wool Cloth" and not jB.track:IsShown() and not jB.info.actionable)
-- A late handler from an old row must not create a pin for a waiting task.
local nativeTrack=AT.TrackLevelGuideJourneyStep
local attemptedTracks=0
AT.TrackLevelGuideJourneyStep=function(...) attemptedTracks=attemptedTracks+1; return nativeTrack(...) end
jB.track.scripts.OnClick(jB.track,"LeftButton")
assert(attemptedTracks==0 and writes==0,"waiting row did not pass explicit route revalidation")
local originalView=AT.ViewLevelGuideJourneyStep
local viewed
AT.ViewLevelGuideJourneyStep=function(q,status)
 viewed={q and q.id,status}
 return originalView(q,status)
end
click(jB.map)
assert(viewed and viewed[1]==7807 and viewed[2]=="turn_in" and attemptedTracks==0 and writes==0,
 "waiting map button is a passive native hand-in preview, not a guide waypoint")
assert(not jB.track:IsShown())
confirmBrowse(670)
click(f.bestAreas)
before=mapReads
wool=120;observe("BAG_UPDATE_DELAYED")
iron=readIron()
assert(iron.counts.turn_in==2 and iron.verified==1320,"120 distinct units allow both payments")
local measured=mapReads-before
assert(measured>0 and measured<60,"one coalesced census should recheck the changed stock tier")
before=mapReads
wool=121;observe("BAG_UPDATE_DELAYED")
assert(mapReads==before and iron==areaRow(IRON).item,"extra units beyond 120 do not change the plan")
jA,jB=readJourney()
assert(jA.info.status=="turn_in" and jB.info.status=="turn_in")
confirmBrowse(1320)
click(f.bestAreas)
-- With an unavailable bag count, trust no more than one positively ready
-- action, and nothing creates ready work from two unready native rows.
bagFail=true;observe("BAG_UPDATE_DELAYED")
iron=readIron()
assert(iron.counts.turn_in==1 and iron.verified==670,"unknown stock must not promise two simultaneous payments")
confirmBrowse(670)
held={row(7802,false),row(7807,false)}
observe("QUEST_LOG_UPDATE")
click(f.bestAreas)
iron=readIron()
assert(iron.counts.turn_in==0 and iron.counts.objective==2)
jA,jB=readJourney()
assert(jA.info.status=="objectives" and jB.info.status=="objectives")
-- If the saved plan skips the first vendor, the single affordable native
-- payment belongs to the second (without a pin or tracking side effect).
bagFail=nil;wool=60;held={row(7802,true),row(7807,true)}
observe("QUEST_LOG_UPDATE")
click(f.start)
jA,jB=readJourney()
click(jA.skip)
jA,jB=readJourney()
assert(jA.info.status=="skipped" and jB.info.status=="turn_in" and f.nextQuest==7807)
jA.track.scripts.OnClick(jA.track,"LeftButton")
assert(attemptedTracks==0 and writes==0,"waiting/skipped clicks cannot start a route")
click(f.bestAreas)
-- Completing the first payment spends the stack; remaining real work
-- persists, then independently becomes ready when a second stack is owned.
wool=0;held={row(7807,false)};finished={[7802]=true}
progress[7807][1].numFulfilled=0;progress[7807][1].finished=false
offers={[1455]={atIron(7802),atIron(7806),atIron(7812)}}
observe("QUEST_TURNED_IN",7802)
iron=readIron()
assert(has(iron.rows,7807) and not has(iron.rows,7802) and iron.counts.objective==1 and iron.counts.turn_in==0)
assert(iron.verified==650 and iron.estimated==0 and not has(iron.rows,7806) and not has(iron.rows,7812),
 "a repeatable no-XP donation must not inflate the ranking")
-- The visible companion quest can still say Ready briefly after the
-- first native turn-in spent the only 60-cloth stack.
held={row(7807,true)};observe("QUEST_LOG_UPDATE")
iron=readIron()
assert(iron.counts.turn_in==0 and iron.verified==0,
 "single stale-ready Wool Cloth turn-in was still budgeted with no cloth")
navigate("Journey")
local lastWool=assert(journeyRow(7807))
assert(lastWool.info.status=="waiting_for_materials" and not lastWool.track:IsShown() and f.nextQuest~=7807)
local remainingWool
for _,q in ipairs(assert(place(IRON)).quests)do if q.id==7807 then remainingWool=q end end
assert(remainingWool and AT.GetLevelGuideActionText(remainingWool):find("60 Wool Cloth",1,true))
wool=60;observe("BAG_UPDATE_DELAYED")
assert(journeyRow(7807).info.status=="turn_in" and f.nextQuest==7807)
wool=0;observe("BAG_UPDATE_DELAYED")
assert(journeyRow(7807).info.status=="waiting_for_materials" and f.nextQuest~=7807)
assert(writes==0)
held={row(7807,false)};observe("QUEST_LOG_UPDATE")
click(f.bestAreas)
iron=readIron()
assert(iron.counts.objective==1 and iron.verified==650)
before=mapReads;local bagBefore=bagReads
wool=60;observe("BAG_UPDATE_DELAYED")
assert(mapReads==before and bagReads==bagBefore,"a single remaining task needs no paired budget refresh")
held={row(7807,true)}
observe("QUEST_LOG_UPDATE")
iron=readIron()
assert(iron.counts.turn_in==1 and iron.verified==650)
-- A deliberately contradictory faction marker cannot become a valid offer.
side,race,guid,held,finished="Horde",2,"Player-123-5481",{},{}
offers={[1455]={atIron(7802),atIron(7807)}}
observe("PLAYER_ENTERING_WORLD")
early=areaRow(IRON)
assert(not early or not has(early.item.rows,7802) and not has(early.item.rows,7807),
 "opposite faction cannot be recommended these two Alliance payments")
assert(writes==0 and attemptedTracks==0,"plan refresh, waiting/skips and city Browse stay read-only")
print("PASS Ironforge reputation quests: distinct native rows, 0/59/60/119/120/unknown wool, budgeted plans and no-XP repeatables")

-- The two Horde payments are independently observed in Orgrimmar.
-- Neither an identical title nor a shared stack makes them the same quest.
local ORG,ORC,TROLL="zone:1454",7826,7833
AT.ToggleLevelGuide();AT.char={}
area,level,side,race,guid=1454,52,"Horde",2,"Player-123-5831"
local orgMap=C_Map.GetMapInfo
C_Map.GetMapInfo=function(id)
 if id==1454 then return {name="Orgrimmar",mapType=3,parentMapID=1414} end
 return orgMap(id)
end
function GetLocale()return "enUS" end
function IsInInstance()return false,"none" end
for _,module in ipairs({"ForeverVerifiedEndpoints","Quests"}) do load(module) end
C_QuestLog.GetLogIndexForQuestID=function(q)
 for i,v in ipairs(held) do if v.questID==q then return i end end
end
C_QuestLog.ReadyForTurnIn=function(q)
 for _,v in ipairs(held) do if v.questID==q then return v.isComplete==1 end end
 return false
end
C_QuestLog.IsComplete=C_QuestLog.ReadyForTurnIn
local orgWit=assert(AT.ForeverSupplementalTurnInReferences[ORC][1])
local trollWit=assert(AT.ForeverSupplementalTurnInReferences[TROLL][1])
assert(orgWit[1]==1454 and orgWit[4]==1 and orgWit[5]==14726 and orgWit[6]==2 and orgWit[7]=="Rashona Straglash")
assert(trollWit[1]==1454 and trollWit[4]==1 and trollWit[5]==14727 and trollWit[6]==2 and trollWit[7]=="Vehena")
for _,q in ipairs({ORC,TROLL}) do
 assert(data[q][10][1][1]==2 and data[q][10][1][2]==2592 and data[q][10][1][3]==60)
 progress[q]={{type="item",itemID=2592,numRequired=60,numFulfilled=60,finished=true}}
end
local pinOrg={uiMapID=1454,position={GetXY=function()return .61,.51 end}}
C_Map.GetUserWaypoint=function()return pinOrg end
C_Map.HasUserWaypoint=function()return true end
AT.HasPriorityWaypoint=function()return true end
AT.GetQuestHUDManualFocus=function()return ORC end
AT.GetWalkingNavigationID=function()return -1,"waypoint" end
C_QuestLog.GetQuestUiMapID=function(q)if q==ORC or q==TROLL then return 1454 end end
local function nativeHandIn(q,reference)
 return {questID=q,isQuestStart=false,inProgress=false,mapID=1454,x=reference[2],y=reference[3]}
end
offers={[1454]={nativeHandIn(ORC,orgWit),nativeHandIn(TROLL,trollWit)}}
held,finished,blocked={row(ORC,true),row(TROLL,true)},{},{}
rewards={[ORC]=650,[TROLL]=625} -- test client-supplied numbers, not fixed production XP
wool=120
AT.ToggleLevelGuide();w=env.NQTLevelGuide;f=w.batchView;picker=f.areaPicker
local org=assert(place(ORG))
assert(has(org.quests,ORC) and has(org.quests,TROLL),
 "Orgrimmar distinct active same-title payments collapse even with two spendable 60-cloth stacks")
local function rankOrg()
 local c=areaRow(ORG)
 return c and c.item or {counts={turn_in=0,objective=0},verified=0,rows={}}
end
local function tabAreas()
 if not picker:IsShown() then click(f.bestAreas) end
 return rankOrg()
end
local function assertAction(q,status,active)
 local r=assert(journeyRow(q))
 assert(r.info.status==status and r.info.actionable==active,("%d has %s, expected %s"):format(q,r.info.status,status))
 return r
end
local function browseOrg(xp)
 w.ShowJourneyAreaInBrowser(assert(place(ORG)))
 if w.inQuestLog:GetChecked() then w.inQuestLog:SetChecked(false);click(w.inQuestLog) end
 local candidates={}
 for _,entry in ipairs(w.quests) do if entry.record then candidates[#candidates+1]=entry.record end end
 assert(has(candidates,ORC) and has(candidates,TROLL))
 assert(AT.SummarizeLevelGuideArea(place(ORG),candidates,w.mode).availableXP==xp)
 click(w.batchTab)
end
click(f.start)
local orgSave=assert(AT.char.levelGuideBatchPilotRecords[guid])
assert(#orgSave.ids==2 and orgSave.ids[1]==ORC and orgSave.ids[2]==TROLL)
assertAction(ORC,"turn_in",true);assertAction(TROLL,"turn_in",true)
assert(tabAreas().verified==1275 and rankOrg().counts.turn_in==2)
browseOrg(1275)
tabAreas()
wool=119;observe("BAG_UPDATE_DELAYED")
assert(rankOrg().counts.turn_in==1 and rankOrg().verified==650)
local currentReads=mapReads
wool=60;observe("BAG_UPDATE_DELAYED")
assert(mapReads==currentReads and rankOrg().counts.turn_in==1 and rankOrg().verified==650)
navigate("Journey")
assertAction(ORC,"turn_in",true)
local waiting=assertAction(TROLL,"waiting_for_materials",false)
assert(waiting.status:GetText()=="Check Wool Cloth" and not waiting.track:IsShown())
local priorAttempted=attemptedTracks
waiting.track.scripts.OnClick(waiting.track,"LeftButton")
assert(attemptedTracks==priorAttempted and writes==0)
openToMap=nil;click(waiting.map)
assert(openToMap==1454 and writes==0,"a waiting donor has a passive chart, not a track action")
browseOrg(650)
tabAreas()
wool=59;observe("BAG_UPDATE_DELAYED")
assert(rankOrg().counts.turn_in==0 and rankOrg().verified==0)
currentReads=mapReads
wool=0;observe("BAG_UPDATE_DELAYED")
assert(mapReads==currentReads and rankOrg().counts.turn_in==0)
bagFail=true;observe("BAG_UPDATE_DELAYED")
assert(rankOrg().counts.turn_in==1 and rankOrg().verified==650)
bagFail=nil;wool=0
-- One stale native-ready claim is blocked, but the same-item other
-- real incomplete objective stays available with only future XP.
held={row(ORC,true),row(TROLL,false)}
progress[TROLL][1].finished,progress[TROLL][1].numFulfilled=false,0
observe("QUEST_LOG_UPDATE")
assert(rankOrg().counts.turn_in==0 and rankOrg().counts.objective==1 and rankOrg().verified==625)
navigate("Journey")
assertAction(ORC,"waiting_for_materials",false);assertAction(TROLL,"objectives",true)
browseOrg(625)
-- Spend one stack on the first donor. The second real step survives
-- and waits for its own next native-ready log response.
held,finished={row(TROLL,false)},{[ORC]=true}
observe("QUEST_TURNED_IN",ORC);tabAreas()
assert(rankOrg().counts.turn_in==0 and rankOrg().counts.objective==1 and rankOrg().verified==625)
assert(not has(rankOrg().rows,ORC))
local beforeBags=bagReads
wool=60;observe("BAG_UPDATE_DELAYED")
assert(bagReads==beforeBags,"no paired stock query after a real turn-in")
held={row(TROLL,true)}
progress[TROLL][1].finished,progress[TROLL][1].numFulfilled=true,60
observe("QUEST_LOG_UPDATE")
assert(rankOrg().counts.turn_in==1 and rankOrg().verified==625)
assert(AT.char.levelGuideBatchPilotRecords[guid]==orgSave and C_Map.GetUserWaypoint()==pinOrg and writes==0)
-- Marks on another faction are not positive eligibility proof.
area,level,side,race,guid=1454,52,"Alliance",3,"Player-123-5832"
held,finished={},{}
offers={[1454]={{questID=ORC,isQuestStart=true,startMapID=1454},{questID=TROLL,isQuestStart=true,startMapID=1454}}}
observe("PLAYER_ENTERING_WORLD")
assert(not has(rankOrg().rows,ORC) and not has(rankOrg().rows,TROLL))
print("PASS independent Orgrimmar Wool #7826/#7833: two actors, inventory tier/unknown, passive hand-in and exact payout retirement")

-- A completed Water Pouch Bounty repeat must not hide a newly held copy.
do
 local FIRST,REPEAT=1707,1878
 AT.ToggleLevelGuide();AT.char={}
 area,level,side,race,guid=1446,46,"Alliance",3,"Player-123-5871"
 held,finished,offers,blocked,gray={row(REPEAT,true)},{[FIRST]=true},{},{},{}
 rewards={[FIRST]=7500,[REPEAT]=99999}
 local qdata=assert(data[REPEAT][10][1])
 assert(qdata[2]==8483 and qdata[3]==5 and data[FIRST][9]==data[REPEAT][9])
 local actor=assert(AT.ForeverSupplementalTurnInReferences[REPEAT][1])
 assert(actor[1]==1446 and actor[5]==7408 and actor[7]=="Spigot Operator Luglunket")
 local repeatable,logAnswers=true,true
 local priorOn=C_QuestLog.IsOnQuest
 C_QuestLog.IsOnQuest=function(id)
  if id==REPEAT and not logAnswers then return false end
  return priorOn(id)
 end
 C_QuestLog.IsRepeatableQuest=function(id)if id==REPEAT then return repeatable end;return false end
 C_QuestLog.GetAllCompletedQuestIDs=function()return finished[REPEAT] and {FIRST,REPEAT} or {FIRST} end
 C_QuestLog.GetQuestUiMapID=function(id)if id==REPEAT or id==FIRST then return 1446 end end
 local pouch={type="item",itemID=8483,numRequired=5,numFulfilled=5,finished=true,text="Wastewander Water Pouches: 5/5"}
 progress[REPEAT]={pouch}
 local pinRepeat={uiMapID=1446,position={GetXY=function()return .53,.28 end}}
 C_Map.GetUserWaypoint=function()return pinRepeat end
 AT.GetQuestHUDManualFocus=function()return FIRST end
 local function launch()
  AT.ToggleLevelGuide()
  w=assert(env.NQTLevelGuide);f=w.batchView;picker=f.areaPicker
 end
 local function readyPin()
  offers[1446]={{questID=REPEAT,isQuestStart=false,inProgress=false,mapID=1446,x=actor[2],y=actor[3]}}
 end
 local function active()return has(assert(place(TAN)).quests,REPEAT) end
 readyPin();launch()
 assert(f.nextQuest==REPEAT and f.nextStatus=="turn_in")
 finished[REPEAT]=true;observe("QUEST_TURNED_IN",REPEAT)
 assert(not active() and not f.nextQuest and AT.char.levelGuideTurnIns[REPEAT])
 held={};offers={};observe("QUEST_LOG_UPDATE",REPEAT)
 finished[REPEAT]=nil
 offers[1446]={live(REPEAT,1446),live(FIRST,1446)};observe("QUEST_POI_UPDATE")
 assert(not active() and not has(place(TAN).quests,FIRST))
 observe("QUEST_ACCEPTED",REPEAT)
 assert(not active() and not f.nextQuest)
 held={row(REPEAT,false),row(FIRST,false)}
 pouch.numFulfilled,pouch.finished,pouch.text=2,false,"Wastewander Water Pouches: 2/5"
 observe("QUEST_LOG_UPDATE",REPEAT)
 assert(active() and f.nextQuest==REPEAT and f.nextStatus=="objectives","historical completion hides a genuine new repeat")
 assert(not has(place(TAN).quests,FIRST) and AT.char.levelGuideTurnIns[REPEAT])
 assert(active().lowXP and not active().exactXP and not active().estimatedXP)
 w.ShowJourneyAreaInBrowser(place(TAN))
 if w.inQuestLog:GetChecked() then w.inQuestLog:SetChecked(false);click(w.inQuestLog) end
 local visible
 for _,r in ipairs(w.quests) do if r.record and r.record.id==REPEAT and r:IsShown() then visible=true end end
 assert(visible)
 click(w.batchTab);click(f.bestAreas)
 local areas=areaRow(TAN)
 assert(not areas or not has(areas.item.rows,REPEAT))
 navigate("Journey")
 held={row(REPEAT,true)}
 pouch.numFulfilled,pouch.finished,pouch.text=5,true,"Wastewander Water Pouches: 5/5";readyPin()
 observe("QUEST_LOG_UPDATE",REPEAT)
 assert(f.nextQuest==REPEAT and f.nextStatus=="turn_in" and f.mapNext:IsShown())
 openToMap=nil;click(f.mapNext);assert(openToMap==1446 and writes==0)
 AT.ToggleLevelGuide();load("LevelGuide");launch()
 assert(active() and f.nextQuest==REPEAT and f.nextStatus=="turn_in" and AT.char.levelGuideTurnIns[REPEAT])
 repeatable=nil;observe("QUEST_LOG_UPDATE",REPEAT);assert(not active() and not f.nextQuest)
 repeatable=true;logAnswers=false;observe("QUEST_LOG_UPDATE",REPEAT);assert(not active() and not f.nextQuest)
 logAnswers=true;observe("QUEST_LOG_UPDATE",REPEAT);assert(active() and f.nextQuest==REPEAT)
 blocked[REPEAT]=true;observe("QUEST_LOG_UPDATE",REPEAT);assert(not active() and not f.nextQuest)
 blocked[REPEAT]=nil;finished[REPEAT]=true;observe("QUEST_QUERY_COMPLETE",REPEAT)
 assert(active() and f.nextQuest==REPEAT)
 local stale=f.mapNext.scripts.OnClick
 openToMap=nil;observe("QUEST_REMOVED",REPEAT)
 stale(f.mapNext,"LeftButton")
 assert(not active() and not f.nextQuest and not openToMap and C_Map.GetUserWaypoint()==pinRepeat and writes==0)
 print("PASS Water Pouch Bounty repeat: current versus historical, no stale Map or duplicate XP")
end

-- Remaining ranked work is not the quest's original Browse classification.
do
 local QID,ZONE=358,"zone:1420"
 AT.ToggleLevelGuide();AT.char={}
 area,level,side,race,guid,cap=1420,8,"Horde",5,"Player-123-5911",25
 held,finished,offers,blocked,gray={row(QID,false)},{},{},{},{}
 rewards={[QID]=850}
 C_QuestLog.GetQuestUiMapID=function(id)if id==QID then return 1420 end end
 C_QuestLog.GetAllCompletedQuestIDs=function()return finished[QID] and {QID} or {} end
 local expected={[1941]=8,[1675]=5,[2834]=8}
 for _,def in ipairs(data[QID][10]) do assert(expected[def[2]]==def[3]);expected[def[2]]=nil end
 assert(next(expected)==nil)
 local pinMix={uiMapID=1420,position={GetXY=function()return .53,.28 end}}
 C_Map.GetUserWaypoint=function()return pinMix end
 local function kill(id,n,need,label)
  return {type="monster",npcID=id,numRequired=need,numFulfilled=n,finished=n>=need,text=label..": "..n.."/"..need}
 end
 local function collect(n)
  return {type="item",itemID=2834,numRequired=8,numFulfilled=n,finished=n>=8,text="Embalming Ichor: "..n.."/8"}
 end
 local function objective(k1,k2,c)
  progress[QID]={kill(1941,k1,8,"Rot Hide Graverobber"),kill(1675,k2,5,"Rot Hide Mongrel"),collect(c)}
 end
 local function ranked(kind)
  local r=assert(areaRow(ZONE))
  assert(r.item.verified==850 and #r.item.rows==1 and r.item.rows[1].action=="objective")
  assert(r.item.rows[1].kindOfWork==kind and r.item.mix[kind]==1 and r.detail:GetText():find("1 "..kind,1,true),
    "expected "..kind.." workload; got "..tostring(r.item.rows[1].kindOfWork))
 end
 objective(0,0,0)
 AT.ToggleLevelGuide()
 w=assert(env.NQTLevelGuide);f=w.batchView;picker=f.areaPicker
 assert(f.nextQuest==QID and f.nextStatus=="objectives")
 click(f.bestAreas);ranked("mixed")
 objective(8,5,0);observe("QUEST_LOG_UPDATE",QID);ranked("collect")
 assert(has(place(ZONE).quests,QID).kind=="mixed")
 objective(4,5,8);observe("QUEST_LOG_UPDATE",QID);ranked("kill")
 local full=progress[QID];progress[QID]={full[1],full[3]};observe("QUEST_LOG_UPDATE",QID);ranked("mixed")
 progress[QID]=full;full[3].finished=false;observe("QUEST_LOG_UPDATE",QID);ranked("mixed")
 full[3].finished=true;observe("QUEST_LOG_UPDATE",QID);ranked("kill")
 local doneWork=assert(areaRow(ZONE)).item.rows[1].work
 objective(4,5,3);observe("QUEST_LOG_UPDATE",QID);ranked("mixed")
 local partialWork=assert(areaRow(ZONE)).item.rows[1].work
 assert(partialWork>doneWork)
 progress[QID][3].finished=true;observe("QUEST_LOG_UPDATE",QID);ranked("mixed")
 local conservative=assert(areaRow(ZONE)).item.rows[1].work
 assert(conservative>=partialWork,"a contradictory 3/8 completion flag incorrectly discounted outstanding work")
 objective(4,5,8);progress[QID][3].finished=false;observe("QUEST_LOG_UPDATE",QID);ranked("mixed")
 assert(assert(areaRow(ZONE)).item.rows[1].work>=partialWork)
 objective(4,5,8);progress[QID][3].text="Embalming Ichor: 3/8"
 observe("QUEST_LOG_UPDATE",QID);ranked("mixed")
 assert(assert(areaRow(ZONE)).item.rows[1].work>=partialWork)
 objective(4,5,0);observe("QUEST_LOG_UPDATE",QID)
 assert(assert(areaRow(ZONE)).item.rows[1].work==conservative,
  "uncertain collection work should not erase the independently verified kills")
 objective(8,5,8);held={row(QID,true)};observe("QUEST_LOG_UPDATE",QID)
 local ready=assert(areaRow(ZONE)).item
 assert(ready.verified==850 and ready.counts.turn_in==1 and ready.mix.kill==0
   and ready.mix.collect==0 and ready.mix.mixed==0 and ready.mix.other==0)
 held={};finished[QID]=true;observe("QUEST_TURNED_IN",QID)
 local gone=areaRow(ZONE)
 assert((not gone or not has(gone.item.rows,QID)) and C_Map.GetUserWaypoint()==pinMix and writes==0)
 print("PASS actual Graverobbers display uses remaining verified kills or collections, without changing native XP or Browse")
end

-- The supplied Mechanical Yeti is not a drop and the three actors are not kills.
do
 local QID,OTHER,MAP,ZONE=5163,5082,1452,"zone:1452"
 AT.ToggleLevelGuide();AT.char={}
 area,level,side,race,guid,cap=MAP,58,"Alliance",3,"Player-123-5921",25
 held,finished,offers,blocked,gray={},{},{},{},{}
 rewards={[QID]=7200,[OTHER]=7200}
 GetLocale=function()return "enUS" end
 C_QuestLog.GetQuestUiMapID=function(id)if id==QID or id==OTHER then return MAP end end
 C_QuestLog.GetAllCompletedQuestIDs=function()return finished[QID] and {QID} or {} end
 assert(AT.LevelGuideItemStarts[QID][1]==12928)
 local npc=assert(AT.ForeverSupplementalTurnInReferences[QID][1])
 assert(npc[1]==MAP and npc[5]==10305)
 local offer={questID=QID,isQuestStart=true,startMapID=MAP,uiMapID=MAP,x=npc[2],y=npc[3]}
 offers[MAP]={offer}
 local localPin={uiMapID=MAP,position={GetXY=function()return .53,.28 end}}
 C_Map.GetUserWaypoint=function()return localPin end
 AT.ToggleLevelGuide()
 w=assert(env.NQTLevelGuide);f=w.batchView;picker=f.areaPicker
 click(f.bestAreas)
 local function check(work,kind)
  local a=assert(areaRow(ZONE)).item
  local r=assert(has(a.rows,QID))
  assert(r.work==work and r.kindOfWork==kind and r.xp==7200,tostring(r.kindOfWork).." work "..tostring(r.work))
  assert(a.mix.kill==0 and a.mix.collect==0 and a.mix.mixed==0)
 end
 local function party(i)click(w.partyChoice);click(w.group[i]) end
 for i=1,3 do party(i);check(20,"other") end
 offers[MAP]={offer,live(OTHER,MAP)};observe("QUEST_POI_UPDATE")
 assert(areaRow(ZONE).item.rows[1].id==OTHER)
 party(1)
 assert(areaRow(ZONE).item.rows[1].id==QID)
 offers[MAP]={};observe("QUEST_POI_UPDATE")
 local a=areaRow(ZONE);assert(not a or not has(a.item.rows,QID))
 local function typed(ty,n,label)
  return {type=ty,numRequired=1,numFulfilled=n,finished=n==1,text=label..": "..n.."/1"}
 end
 local function set(v,n)
  v.numFulfilled,v.finished=n,n==1
  v.text=v.text:gsub("[01]/1$",n.."/1")
 end
 local one=typed("monster",0,"Scare Legacki")
 local two=typed("monster",0,"Scare Sprinkle")
 local three=typed("monster",0,"Scare Quixxil")
 local kit=typed("item",1,"Umi's Mechanical Yeti")
 progress[QID]={three,kit,one,two}
 held={row(QID,false)};observe("QUEST_ACCEPTED",QID)
 check(20,"other")
 set(kit,0);observe("QUEST_LOG_UPDATE",QID);check(25,"other")
 set(kit,1);set(one,1);observe("QUEST_LOG_UPDATE",QID);check(15,"other")
 GetLocale=function()return "deDE" end
 one.objectiveID,one.npcID,one.text=382711,10978,"Legacki erschreckt: 1/1"
 two.objectiveID,two.npcID,two.text=382712,7583,"Sprinkle erschreckt: 0/1"
 three.objectiveID,three.npcID,three.text=382713,10977,"Quixxil erschreckt: 0/1"
 kit.objectiveID,kit.itemID,kit.text=382714,12928,"Umis mechanischer Yeti: 1/1"
 observe("QUEST_LOG_UPDATE",QID);check(15,"other")
 two.npcID=10977;observe("QUEST_LOG_UPDATE",QID)
 assert(has(areaRow(ZONE).item.rows,QID).kindOfWork~="other")
 two.npcID=7583;set(two,1);set(three,1);held={row(QID,true)};observe("QUEST_LOG_UPDATE",QID)
 local ready=assert(areaRow(ZONE)).item
 assert(ready.counts.turn_in==1 and has(ready.rows,QID).work==2 and ready.mix.other==0)
 held={};finished[QID]=true;observe("QUEST_TURNED_IN",QID)
 local gone=areaRow(ZONE)
 assert((not gone or not has(gone.item.rows,QID)) and C_Map.GetUserWaypoint()==localPin and writes==0)
 print("PASS supplied Mechanical Yeti interactions are not kill or collection work or party-scaled")
end

-- Only verified healing credits should lose combat party-speed weighting.
do
 local cases={
  {5625,1426,6,"Alliance",3,5,382849,12427,nil,1,"Heal and fortify Mountaineer Dolf"},
  {5650,1420,6,"Horde",5,5,383114,12428,nil,1,"Heal and fortify Deathguard Kel"},
  {90902,1420,4,"Horde",5,2,461780,259377,nil,5,"Injured Deathguard healed"},
  {86813,1447,53,"Alliance",3,3,457454,235909,236987,1,"Panacea administered"}
 }
 for _,c in ipairs(cases) do
  local q,m,l,fac,raceID,classID,credit,actor,alias,need,label=unpack(c,1,11)
  local zone="zone:"..m
  AT.ToggleLevelGuide();AT.char={}
  area,level,side,race,class,guid,cap=m,l,fac,raceID,classID,"Player-593-"..q,25
  held,finished,offers,blocked,gray={row(q,false)},{},{},{},{}
  rewards={[q]=620}
  GetLocale=function()return "enUS" end
  C_QuestLog.GetQuestUiMapID=function(id)if id==q then return m end end
  C_QuestLog.GetAllCompletedQuestIDs=function()return finished[q] and {q} or {} end
  AT.GetLevelGuideQuestLog=function()
   if #held==0 then return {} end
   return {[q]={title=data[q][9],level=data[q][2],destination=m,complete=held[1].isComplete==1}}
  end
  local fact=assert(AT.NQTDB.ExactInteractionObjectives[q][1])
  assert(fact[1]==credit and fact[2]==actor and fact[3]==label and fact[4]==alias)
  local o={type="monster",numRequired=need,numFulfilled=0,finished=false,text=label..": 0/"..need}
  progress[q]={o}
  local localPin={uiMapID=m,position={GetXY=function()return .53,.28 end}}
  C_Map.GetUserWaypoint=function()return localPin end
  AT.ToggleLevelGuide()
  w=assert(env.NQTLevelGuide);f=w.batchView;picker=f.areaPicker
  click(f.bestAreas)
  local function ranked(kind,work)
   local a=assert(areaRow(zone)).item
   local r=assert(has(a.rows,q))
   assert(r.kindOfWork==kind and (not work or r.work==work) and r.xp==620,
    q.." "..tostring(r.kindOfWork).." "..tostring(r.work))
   return r
  end
  local expected=5+5*math.min(need,3)
  for i=1,3 do click(w.partyChoice);click(w.group[i]);ranked("other",expected) end
  if need==5 then
   o.numFulfilled=4;o.text=label..": 4/5"
   observe("QUEST_LOG_UPDATE",q);ranked("other",10)
  end
  GetLocale=function()return "deDE" end
  o.objectiveID,o.npcID,o.text=credit,alias or actor,"Geheilt: "..o.numFulfilled.."/"..need
  observe("QUEST_LOG_UPDATE",q);ranked("other")
  o.npcID=actor+100000;observe("QUEST_LOG_UPDATE",q);ranked("kill")
  o.npcID=alias or actor;o.numRequired=need+1;observe("QUEST_LOG_UPDATE",q);ranked("kill")
  o.numRequired=nil;o.text="Geheilt: 0/"..(need+1);observe("QUEST_LOG_UPDATE",q);ranked("kill")
  o.numRequired,o.numFulfilled,o.finished,o.text=need,need,true,"Geheilt: "..need.."/"..need
  held={row(q,true)};observe("QUEST_LOG_UPDATE",q)
  local ready=assert(areaRow(zone)).item
  assert(ready.counts.turn_in==1 and has(ready.rows,q).work==2 and ready.mix.other==0)
  held={};finished[q]=true;observe("QUEST_TURNED_IN",q)
  local gone=areaRow(zone)
  assert((not gone or not has(gone.item.rows,q)) and C_Map.GetUserWaypoint()==localPin and writes==0)
 end
 print("PASS exact native healing quest work is not counted as combat for either faction")
end

-- Forever's native XP API is addressed by quest ID, not quest selection.
do
 local HELD,PICK,REMOTE,WRONG=8366,8365,2872,96775
 AT.ToggleLevelGuide();AT.char={};AT.GetLevelGuideQuestLog=nil
 area,level,side,race,class,guid,cap=1446,50,"Alliance",3,3,"Player-123-5941",25
 held,finished,blocked,gray={row(HELD,false)},{},{},{}
 offers={[1446]={live(PICK,1446)},[1434]={live(REMOTE,1434)},[1412]={live(WRONG,1412)}}
 C_QuestLog.GetQuestUiMapID=function(id)
  if id==HELD or id==PICK then return 1446 elseif id==REMOTE then return 1434 elseif id==WRONG then return 1412 end
 end
 C_QuestLog.GetAllCompletedQuestIDs=function()return finished[HELD] and {HELD} or {} end
 local modeled={[HELD]=3700,[PICK]=2900,[REMOTE]=1100,[WRONG]=98765}
 local reads={}
 GetQuestLogRewardXP=function(id)reads[id]=(reads[id] or 0)+1;return modeled[id] end
 C_QuestLog.GetQuestRewardXP=nil
 local calls=0
 local function mutation() calls=calls+1 end
 C_QuestLog.SetSelectedQuest=mutation
 C_QuestLog.RequestLoadQuestByID=mutation
 SelectQuestLogEntry=mutation
 local localPin={uiMapID=1446,position={GetXY=function()return .53,.28 end}}
 C_Map.GetUserWaypoint=function()return localPin end
 AT.ToggleLevelGuide()
 w=assert(env.NQTLevelGuide);f=w.batchView;picker=f.areaPicker
 click(f.bestAreas)
 local function ranked(q,region)
  return assert(has(assert(areaRow(region)).item.rows,q))
 end
 local function xp(q,region,value,action)
  local r=ranked(q,region)
  assert(r.xp==value and r.xpConfidence=="verified" and r.action==action,
    q.." expected "..value.." verified, got "..tostring(r.xp).." "..tostring(r.xpConfidence))
 end
 xp(HELD,TAN,3700,"objective")
 xp(PICK,TAN,2900,"pick_up")
 xp(REMOTE,"zone:1434",1100,"pick_up")
 assert(assert(areaRow(TAN)).item.verified==6600 and not reads[WRONG])
 local old=reads[PICK]
 AT.ScoreLevelGuideQuest(PICK,data[PICK],level,1,{held=false,status="Recorded start",level=data[PICK][2]})
 assert(reads[PICK]==old)
 local function reload()observe("QUEST_DATA_LOAD_RESULT",PICK) end
 modeled[PICK]=0;C_QuestLog.GetQuestRewardXP=function(id)if id==PICK then return 3101 end end
 reload();xp(PICK,TAN,3101,"pick_up")
 modeled[PICK]=2801;reload();xp(PICK,TAN,2801,"pick_up")
 C_QuestLog.GetQuestRewardXP=nil
 local secret={}
 local oldSecret=issecretvalue
 issecretvalue=function(x)return x==secret or oldSecret and oldSecret(x) end
 for _,invalid in ipairs({secret,0,3000.5}) do
  modeled[PICK]=invalid;reload();assert(ranked(PICK,TAN).xpConfidence~="verified")
 end
 issecretvalue=oldSecret
 local real=GetQuestLogRewardXP
 GetQuestLogRewardXP=function(id)if id==PICK then error("unavailable") end;return real(id) end
 C_QuestLog.GetQuestRewardXP=function(id)if id==PICK then return 3201 end end
 reload();xp(PICK,TAN,3201,"pick_up")
 GetQuestLogRewardXP=real
 modeled[HELD]=3550;level=51;held={row(HELD,true)}
 observe("PLAYER_LEVEL_UP",51);xp(HELD,TAN,3550,"turn_in")
 old=reads[HELD];f:Update();assert(reads[HELD]==old)
 held={};finished[HELD]=true;observe("QUEST_TURNED_IN",HELD)
 assert(not has(assert(areaRow(TAN)).item.rows,HELD) and not reads[WRONG])
 assert(calls==0 and writes==0 and C_Map.GetUserWaypoint()==localPin)
 print("PASS Best Areas uses exact native XP by quest ID without selection or load side effects")
end

-- An escort that the game already marked failed is not actionable XP.
do
 local SHAY,STAVE,MAP,ZONE=2845,2879,1444,"zone:1444"
 AT.ToggleLevelGuide();AT.char={};AT.GetLevelGuideQuestLog=nil
 area,level,side,race,class,guid,cap=MAP,49,"Alliance",3,3,"Player-123-5961",25
 held,finished,offers,blocked,gray={row(SHAY,false),row(STAVE,false)},{},{},{},{}
 GetQuestLogRewardXP=function(id)if id==SHAY then return 6100 elseif id==STAVE then return 500 end end
 C_QuestLog.GetQuestRewardXP=nil
 C_QuestLog.GetQuestUiMapID=function(id)if id==SHAY or id==STAVE then return MAP end end
 C_QuestLog.GetAllCompletedQuestIDs=function()return {} end
 local mapInfo=C_Map.GetMapInfo
 C_Map.GetMapInfo=function(id)if id==MAP then return {name="Feralas",mapType=3} end;return mapInfo(id) end
 AT.GetQuestHUDManualFocus=function()return 0 end
 progress[SHAY]={{type="item",itemID=9189,numRequired=1,numFulfilled=1,finished=true,text="Shay's Bell: 1/1"},
  {type="monster",numRequired=1,numFulfilled=0,finished=false,text="Escort Shay Leafrunner: 0/1"}}
 progress[STAVE]={{type="item",itemID=9306,numRequired=1,numFulfilled=0,finished=false,text="Stave of Equinex: 0/1"}}
 local failed,staleReady=false,false
 C_QuestLog.IsFailed=function(id)if id==SHAY then return failed end end
 C_QuestLog.ReadyForTurnIn=function(id)return id==SHAY and staleReady end
 local localPin={uiMapID=MAP,position={GetXY=function()return .53,.28 end}}
 C_Map.GetUserWaypoint=function()return localPin end
 AT.ToggleLevelGuide()
 w=assert(env.NQTLevelGuide);f=w.batchView;picker=f.areaPicker
 assert(f.nextQuest==SHAY and f.nextStatus=="objectives")
 click(f.start)
 local saved=assert(AT.char.levelGuideBatchPilotRecords[guid])
 assert(#saved.ids==2 and saved.ids[1]==SHAY)
 local oldRecord=assert(has(place(ZONE).quests,SHAY))
 local oldMap=assert(f.mapNext.scripts.OnClick)
 local oldNativePin=C_Map.GetUserWaypoint
 C_Map.GetUserWaypoint=function()return nil end
 local action=AT.TrackLevelGuideJourneyStep
 local oldFocus=AT.FocusQuestFromWorldMap
 AT.FocusQuestFromWorldMap=function(...)writes=writes+1;return oldFocus and oldFocus(...)end
 failed=true
 assert(action(oldRecord,"objectives",false)==false and writes==0)
 AT.FocusQuestFromWorldMap=oldFocus
 C_Map.GetUserWaypoint=oldNativePin
 staleReady=true;openToMap=nil
 oldMap(f.mapNext,"LeftButton")
 assert(not openToMap)
 observe("QUEST_LOG_UPDATE",SHAY)
 assert(f.nextQuest==STAVE and f.nextStatus=="objectives")
 local savedRow
 for _,r in ipairs(f.rows) do if r.info and r.info.id==SHAY then savedRow=r end end
 assert(savedRow and savedRow.info.status=="failed" and not savedRow.info.actionable)
 assert(not savedRow.track:IsShown() and not savedRow.map:IsShown() and AT.char.levelGuideBatchPilotRecords[guid]==saved)
 click(f.bestAreas)
 local ranked=assert(areaRow(ZONE)).item
 assert(ranked.verified==500 and not has(ranked.rows,SHAY))
 local failedQuest=assert(has(place(ZONE).quests,SHAY))
 assert(failedQuest.journeyFailed and AT.GetLevelGuideActionText(failedQuest):find("Quest failed",1,true))
 w.ShowJourneyAreaInBrowser(place(ZONE))
 if w.inQuestLog:GetChecked() then w.inQuestLog:SetChecked(false);click(w.inQuestLog) end
 for _,r in ipairs(w.quests) do
  if r.record and r.record.id==SHAY and r:IsShown() then click(r);break end
 end
 assert(w.heroAction:GetText():find("Quest failed",1,true) and not w.mapButton:IsShown())
 assert(w.rewardQuestCount==1 and w.heroFact:GetText():find("1 confirmed",1,true),
  "Browse counted the unavailable escort as a confirmed quest")
 click(w.batchTab);navigate("Journey")
 -- Ranking is an explicit refresh boundary. The game can already
 -- report an exact recovered escort before dispatching QUEST_LOG_UPDATE.
 failed,staleReady=false,false
 click(f.bestAreas)
 local recovered=assert(areaRow(ZONE)).item
 assert(has(recovered.rows,SHAY) and has(recovered.rows,STAVE) and recovered.verified==6600,
  "Best Areas kept a recovered eligible escort hidden before the queued quest event")
 navigate("Journey")
 observe("QUEST_LOG_UPDATE",SHAY)
 assert(f.nextQuest==SHAY and f.nextStatus=="objectives")
 failed=nil;observe("QUEST_LOG_UPDATE",SHAY)
 assert(f.nextQuest==SHAY)
 failed=true;observe("QUEST_LOG_UPDATE",SHAY)
 held={row(STAVE,false)};observe("QUEST_REMOVED",SHAY)
 failed=false;observe("QUEST_ACCEPTED",SHAY)
 assert(f.nextQuest~=SHAY)
 held={row(SHAY,false),row(STAVE,false)};observe("QUEST_LOG_UPDATE",SHAY)
 assert(f.nextQuest==SHAY and f.nextStatus=="objectives" and writes==0 and C_Map.GetUserWaypoint()==localPin)
 w.ShowJourneyAreaInBrowser(place(ZONE))
 assert(w.rewardQuestCount==2 and w.heroFact:GetText():find("2 confirmed",1,true),
  "a recovered escort should be counted exactly once in Browse")
 print("PASS failed native escort excluded from Journey and verified XP, visible in Browse, stale controls blocked and reaccept recovers")
 local REMOTE,EPL=6024,1423
 local beforeInfo=C_Map.GetMapInfo
 C_Map.GetMapInfo=function(m)if m==EPL then return {name="Eastern Plaguelands",mapType=3} end;return beforeInfo(m) end
 C_QuestLog.GetQuestUiMapID=function(id)if id==SHAY then return MAP elseif id==REMOTE then return EPL end end
 C_QuestLog.GetNextWaypointForMap=function(id,m)if id==REMOTE and m==EPL then return .65,.34 end end
 progress[REMOTE]={{type="item",itemID=15767,numRequired=1,numFulfilled=0,finished=false,text="Hameya's Key: 0/1"}}
 held={row(SHAY,false),row(REMOTE,false)};level=54
 observe("QUEST_TURNED_IN",STAVE)
 click(w.batchTab)
 assert(f.nextQuest==SHAY and not f.previewNextArea:IsShown(),"local escort takes precedence while it is still live")
 failed=true;observe("QUEST_LOG_UPDATE",SHAY)
 assert(not f.nextQuest and f.previewNextArea:IsShown() and f.nextAreaCandidate.map==EPL,
  "failed saved escort stranded already-held and exactly charted Hameya's Plea")
 local failureText=false
 for _,font in ipairs(f.fonts) do
  local label=font:GetText()
  if label:find("A saved quest failed.",1,true) and label:find("Next area: Eastern Plaguelands",1,true) then
   failureText=true
  end
 end
 assert(failureText,"failed step was incorrectly reported as a finished Journey")
 local displayedFailure
 for _,r in ipairs(f.rows) do if r:IsShown() and r.info and r.info.id==SHAY then displayedFailure=r end end
 assert(displayedFailure and displayedFailure.info.status=="failed" and not displayedFailure.info.actionable,
  "a failed step must stay visible in the saved Journey")
 assert(AT.char.levelGuideBatchPilotRecords[guid]==saved and writes==0 and C_Map.GetUserWaypoint()==localPin)
 openToMap=nil;click(f.previewNextArea)
 assert(f.areaPicker:IsShown() and not f.areaPicker.planHere:IsShown() and not openToMap)
 local h=assert(areaRow(REMOTE));assert(h.map:IsShown() and h.chart==EPL)
 click(h.map);assert(openToMap==EPL and writes==0 and AT.char.levelGuideBatchPilotRecords[guid]==saved)
 navigate("Journey")
 failed=false;observe("QUEST_LOG_UPDATE",SHAY)
 assert(f.nextQuest==SHAY and not f.previewNextArea:IsShown() and AT.char.levelGuideBatchPilotRecords[guid]==saved)
 C_QuestLog.GetNextWaypointForMap=nil
 print("PASS failed Feralas escort still allows an explicit verified Eastern Plaguelands held objective preview")
 local NORTH,SOUTH=2867,2871
 openToMap=nil
 local locale,position=GetLocale,C_Map.GetPlayerMapPosition
 GetLocale=function()return "enUS" end
 held={row(SHAY,false),row(NORTH,false),row(SOUTH,false)}
 offers[MAP]={}
 C_Map.GetPlayerMapPosition=function()return nil end -- no honest distance tie-break
 for _,id in ipairs({NORTH,SOUTH}) do
  local proof=assert(AT.ForeverSupplementalTurnInReferences[id][1])
  assert(proof[1]==MAP and proof[6]==1)
  offers[MAP][#offers[MAP]+1]={questID=id,mapID=MAP,x=proof[2],y=proof[3],isQuestStart=false,inProgress=false}
 end
 C_QuestLog.GetQuestUiMapID=function(id)if id==SHAY or id==NORTH or id==SOUTH then return MAP end end
 C_QuestLog.ReadyForTurnIn=function(id)
  for _,live in ipairs(held) do if live.questID==id and id~=SHAY and live.isComplete==1 then return true end end
  return nil
 end
 failed=true;observe("QUEST_LOG_UPDATE",SHAY)
 assert(not f.heldHandoff and not f.readyChoices and not openToMap,"unknown readiness cannot create a hand-in choice")
 held[2].isComplete=1;observe("QUEST_LOG_UPDATE",NORTH)
 assert(f.heldHandoff and f.heldHandoff.quest.id==NORTH and not f.readyChoices and not openToMap,
  "the single verified local hand-in still needs only a passive preview")
 held[3].isComplete=1;observe("QUEST_LOG_UPDATE",SOUTH)
 assert(not f.heldHandoff and f.readyChoices and #f.readyChoices==2,
  "failed saved escort hid the two independently verified local Feralas hand-ins")

 assert(AT.char.levelGuideBatchPilotRecords[guid]==saved and not f.previewNextArea:IsShown() and not openToMap)
 area=EPL;observe("ZONE_CHANGED_NEW_AREA")
 assert(not f.readyChoices and not f.heldHandoff and not openToMap,"unrelated chart does not use the local-only failed-plan recovery")
 area=MAP;observe("ZONE_CHANGED_NEW_AREA")
 assert(f.readyChoices and #f.readyChoices==2 and not openToMap)
 local failedRow,choose
 for _,r in ipairs(f.rows) do
  if r:IsShown() and r.info and r.info.id==SHAY then failedRow=r end
  if r:IsShown() and r.info and r.info.id==NORTH then choose=r end
 end
 assert(failedRow and failedRow.info.status=="failed" and not failedRow.info.actionable and choose and choose.map:IsShown(),
  "verified options must not erase the failed saved step")
 openToMap=nil;click(choose.map)
 assert(openToMap==MAP and C_Map.GetUserWaypoint()==localPin and writes==0 and AT.char.levelGuideBatchPilotRecords[guid]==saved)
 failed=false;observe("QUEST_LOG_UPDATE",SHAY)
 assert(f.nextQuest==SHAY and not f.readyChoices and AT.char.levelGuideBatchPilotRecords[guid]==saved,
  "recovered active escort keeps normal next-step priority")
 GetLocale,C_Map.GetPlayerMapPosition=locale,position
 print("PASS failed saved Shay escort no longer hides two verified ready Feralas hand-ins or removes the failed row")

end

do
 AT.ToggleLevelGuide();AT.char={}
 local SILK_A,SILK_B,MAP,ZONE=7803,7808,1455,"zone:1455"
 area,level,side,race,guid,cap=MAP,38,"Alliance",3,"Player-123-5923",25
 held,finished,blocked,gray={row(SILK_A,true),row(SILK_B,true)},{},{},{}
 rewards={[SILK_A]=900,[SILK_B]=875}
 C_QuestLog.GetQuestRewardXP=function(q)return rewards[q] end
 C_QuestLog.GetQuestUiMapID=function(q)if q==SILK_A or q==SILK_B then return MAP end end
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=SILK_A and q~=SILK_B end
 C_QuestLog.IsQuestTrivial=function()return false end
 local spendable=120
 C_Item={GetItemCount=function(item,inBank,includeUses,reagentBank,accountBank)
  if item~=4306 then return 0 end
  assert(inBank==false and includeUses==false and reagentBank~=true and accountBank~=true)
  if spendable==nil then error("bag count not readable") end
  return spendable
 end}
 offers={[MAP]={}}
 for _,q in ipairs({SILK_A,SILK_B}) do
  local ref=assert(AT.ForeverSupplementalTurnInReferences[q][1])
  assert(ref[1]==MAP and ref[5]==(q==SILK_A and 14723 or 14724))
  offers[MAP][#offers[MAP]+1]={questID=q,mapID=MAP,x=ref[2],y=ref[3],isQuestStart=false,inProgress=false}
  progress[q]={{type="item",itemID=4306,numRequired=60,numFulfilled=60,finished=true}}
 end
 local kept={uiMapID=MAP,position={GetXY=function()return .3,.36 end}}
 C_Map.GetUserWaypoint=function()return kept end
 AT.ToggleLevelGuide()
 w=assert(env.NQTLevelGuide);f=w.batchView;picker=f.areaPicker
 click(f.bestAreas)
 local function current(n,xp)
  local a=assert(areaRow(ZONE)).item
  assert(a.counts.turn_in==n and a.verified==xp,
    ("two real Ironforge silk donations have the wrong shared-stock budget: expected %s/%s, got %s/%s, tier %s"):format(n,xp,a.counts.turn_in,a.verified,tostring(w.result.silkTier)))
 end
 current(2,1775)
 local each=assert(place(ZONE))
 local a,b=has(each.quests,SILK_A),has(each.quests,SILK_B)
 assert(a and b and a.status=="Turn in" and b.status=="Turn in")
 assert(has(assert(areaRow(ZONE)).item.rows,SILK_A) and has(assert(areaRow(ZONE)).item.rows,SILK_B))
 spendable=60;observe("BAG_UPDATE_DELAYED")
 current(1,900)
 local dialogOpen,actor,dialogID=true,"Bubulo Acerbus",SILK_B
 local priorExists,priorIsPlayer,priorName=UnitExists,UnitIsPlayer,UnitName
 QuestFrameProgressPanel={IsVisible=function()return dialogOpen end}
 QuestFrameCompleteButton={IsVisible=function()return true end}
 IsQuestCompletable=function()return true end
 UnitExists=function(unit)if unit=="questnpc" then return true end;if priorExists then return priorExists(unit) end end
 UnitIsPlayer=function(unit)if unit=="questnpc" then return false end;if priorIsPlayer then return priorIsPlayer(unit) end end
 UnitName=function(unit)if unit=="questnpc" then return actor end;if priorName then return priorName(unit) end end
 GetQuestID=function()return dialogID end
 observe("QUEST_PROGRESS",SILK_B)
 assert(has(place(ZONE).quests,SILK_B).journeyDialogActor=="Bubulo Acerbus","real native donation dialog was not captured")
 current(1,875)
 assert(has(assert(areaRow(ZONE)).item.rows,SILK_B) and not has(assert(areaRow(ZONE)).item.rows,SILK_A))
 spendable=120;observe("BAG_UPDATE_DELAYED");current(2,1775)
 spendable=60;actor="Mistina Steelshield";observe("QUEST_PROGRESS",SILK_B);current(1,900)
 actor="Bubulo Acerbus";dialogID=SILK_A;observe("QUEST_PROGRESS",SILK_A);current(1,900)
 dialogID=SILK_B;observe("QUEST_PROGRESS",SILK_B);current(1,875)
 dialogOpen=false;observe("QUEST_FINISHED");current(1,900)
 dialogOpen=true;observe("QUEST_PROGRESS",SILK_B);current(1,875)
 spendable=nil;observe("BAG_UPDATE_DELAYED")
 current(1,900)
 spendable=0;observe("BAG_UPDATE_DELAYED")
 local blockedArea=areaRow(ZONE)
 assert(not blockedArea or blockedArea.item.counts.turn_in==0 and blockedArea.item.verified==0)
 assert(C_Map.GetUserWaypoint()==kept and writes==0)
 print("PASS independent exact Ironforge Silk donors and spendable stock verified in current areas")
end

-- Tabetha's Task is actually offered by both Deino (Orgrimmar) and
-- Anastasia Hartwell (Undercity). A live local offer should beat remote
-- travel for the same eligible quest, whichever city is the player chart.
do
 if w:IsShown() then AT.ToggleLevelGuide() end;AT.char={}
 local Q,ORG,UC=2861,1454,1458
 local oldInfo=C_Map.GetMapInfo
 C_Map.GetMapInfo=function(i)
  if i==ORG then return {name="Orgrimmar",mapType=3} end
  if i==UC then return {name="Undercity",mapType=3} end
  return oldInfo(i)
 end
 C_GossipInfo.GetAvailableQuests=function()return {}end
 area,level,side,race,class,guid=UC,46,"Horde",2,8,"Player-123-9992"
 offers,held,finished,rewards,blocked,gray={[ORG]={live(Q,ORG)},[UC]={live(Q,UC)}},{},{},{[Q]=4000},{},{}
 cap=25
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=Q end
 AT.ToggleLevelGuide()
 if not f.dungeon:GetChecked() then click(f.dungeon) end
 click(f.bestAreas)
 local z
 for _,r in ipairs(picker.rows) do
  if r:IsShown() and r.item and r.item.kind=="dungeon" and has(r.item.rows,Q) then z=r;break end
 end
 assert(z,"verified Tabetha's Task live offers did not produce a dungeon row")
 local q=assert(has(z.item.rows,Q))
 assert(q.offerPlaceName=="Undercity","live local Tabetha pickup replaced by "..tostring(q.offerPlaceName))
 click(z.preview)
 local exact=assert(areaRow(Q))
 assert(exact.map:IsShown() and exact.chart==UC)
 local original=C_Map.GetUserWaypoint()
 local before=writes
 openToMap=nil;click(exact.map)
 assert(openToMap==UC and C_Map.GetUserWaypoint()==original and writes==before)
 offers[UC]=nil;observe("QUEST_POI_UPDATE",Q)
 local remaining=assert(areaRow(Q))
 assert(remaining.item.offerPlaceName=="Orgrimmar" and remaining.chart==ORG and writes==before)
 print("PASS exact Tabetha's Task prefers the current native offer; withdrawing it reveals the verified alternate without navigation writes")
end

