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
UnitRace=function()local labels={[3]={"Dwarf","Dwarf"},[4]={"Night Elf","NightElf"},[6]={"Tauren","Tauren"}};local v=labels[race] or labels[3];return v[1],v[2],race end
UnitClass=function()if class==11 then return "Druid","DRUID",11 end return "Hunter","HUNTER",class end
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

local locale="enUS"
GetLocale=function()return locale end
local qid,chart
local base=C_Map.GetMapInfo
local maps={[1449]="Un\'Goro Crater",[1444]="Feralas",[1439]="Darkshore",[1457]="Darnassus",[1456]="Thunder Bluff",[1437]="Wetlands",[1435]="Swamp of Sorrows",[1448]="Felwood",[1424]="Hillsbrad Foothills",[1411]="Durotar",[1413]="The Barrens",[2548]="Riverglades"}
C_Map.GetMapInfo=function(i)if maps[i] then return {name=maps[i],mapType=3} end;if i==1420 or i==1436 then return {name=i==1420 and "Tirisfal Glades" or "Westfall",mapType=3} end return base(i)end
C_QuestLog.GetQuestUiMapID=function(id)if id==qid then return chart end end
C_QuestLog.GetNextWaypointForMap=function()return nil end
local pinned={uiMapID=1436,position={GetXY=function()return .53,.61 end}}
C_Map.GetUserWaypoint=function()return pinned end
C_Map.HasUserWaypoint=function()return true end
local function active()
 for _,r in ipairs(f.rows)do if r:IsShown() and r.info and r.info.id==qid then return r end end
end

local cases={
 {207,1434,38,"Alliance",4,"one at the Vile Reef","two in the Ruins of Zul'Kunda","not valid sibling text"},
 {338,1434,40,"Horde",6,"all four completed chapters","Barnil Stonepot","not valid sibling text"},
 {339,1434,40,"Horde",6,"1, 4, 6, and 8","Chapter I","14 and 16"},
 {340,1434,40,"Horde",6,"10, 11, 14, and 16","Chapter II","18, 20"},
 {341,1434,40,"Horde",6,"18, 20, 21, and 24","Chapter III","25, 26"},
 {342,1434,40,"Horde",6,"25, 26, and 27","Chapter IV","1, 4"},
 {586,1434,46,"Horde",6,"8 Skullsplitter Hunters","broken armor to the Bubbling Cauldron","not valid sibling text"},
 {97386,1434,44,"Horde",6,"three each","Commander Aggro'gosh","Knaz"},
 {97405,1434,44,"Horde",6,"three each","Knaz Blunderflame","Aggro'gosh"},
 {202,1434,40,"Alliance",4,"Stockpile","4 Kurzen Subchiefs","6 Kurzen Headshrinkers"},
 {585,1434,40,"Horde",6,"Balia'mah, Ziata'jai, and Zul'Mamwe","Bubbling Cauldron","not valid sibling text"},
 {604,1434,43,"Horde",6,"10 Bloodsail Swashbucklers","Bloodsail Charts and Orders","Captain Stillwater"},
 {608,1434,45,"Horde",6,"Captain Stillwater","Fleet Master Firallon","Bloodsail Charts"},
 {609,1434,44,"Horde",6,"Ruins of Aboraz and Jubuwal","foot, spyglass, and ring","not valid sibling text"},
 {569,1434,37,"Horde",6,"10 Ogre Brutes","5 Ogre Witch Doctors","Lashtail Raptors"},
 {570,1434,38,"Horde",6,"8 Shadowmaw Claws","Pristine Tigress Fang","Holy Spring Water"},
 {573,1434,44,"Horde",6,"Holy Spring Water","10 Naga Explorers","Pristine Tigress Fang"},
 {574,1434,38,"Alliance",4,"10 Kurzen Commandoes","6 Kurzen Headshrinkers","Kurzen Subchiefs"},
 {584,1434,41,"Horde",6,"Nezzliok the Dire","deep in Zul'Kunda","not valid sibling text"},
 {611,1434,40,"Horde",6,"Catelyn's Blade on the Altar","Defeat Gazban","not valid sibling text"},
 {97047,1434,38,"Alliance",4,"cage key and a disguise","Return to the cage","not valid sibling text"},
 {185,1434,31,"Horde",6,"10 Young Stranglethorn Tigers","Ajeck Rouack","Elder"},
 {186,1434,33,"Horde",6,"10 mature Stranglethorn Tigers","Ajeck Rouack","Elder"},
 {187,1434,35,"Horde",6,"10 Elder Stranglethorn Tigers","Ajeck Rouack","mature"},
 {190,1434,31,"Horde",6,"10 Young Panthers","Sir S. J. Erlgadin","Shadowmaw"},
 {191,1434,33,"Horde",6,"10 Panthers","Sir S. J. Erlgadin","Shadowmaw"},
 {192,1434,38,"Horde",6,"10 Shadowmaw Panthers","Sir S. J. Erlgadin","Young Panthers"},
 {194,1434,34,"Horde",6,"10 Stranglethorn Raptors","Hemet Nesingwary","Jungle Stalkers"},
 {195,1434,36,"Horde",6,"10 Lashtail Raptors","second Raptor Mastery","Jungle Stalkers"},
 {196,1434,41,"Horde",6,"10 Jungle Stalkers","third Raptor Mastery","Lashtail Raptors"},
 {210,1434,37,"Horde",6,"broken cook pot","Krazek in Booty Bay","not valid sibling text"},
 {328,1434,37,"Alliance",4,"Small Brass Key","strongbox inside the Stockpile","not valid sibling text"},
 {329,1434,37,"Alliance",4,"Muddy Note","Lieutenant Doren","not valid sibling text"},
 {568,1434,36,"Horde",6,"15 Lashtail Raptors","Commander Aggro'gosh","Ogre Brutes"},
 {571,1434,41,"Horde",6,"Aged Gorilla Sinew","Far Seer Mok'thardin","Jungle Stalker Feathers"},
 {572,1434,41,"Horde",6,"10 Jungle Stalker Feathers","Mok'thardin","Holy Spring Water"},
 {577,1434,36,"Horde",6,"5 Snapjaw Crocolisk Skins","Drizzlik","not valid sibling text"},
 {581,1434,34,"Horde",6,"9 Bloodscalp Tusks","Nimboya","not valid sibling text"},
 {589,1434,45,"Horde",6,"Crystalvein Mine","3 Pulsing Blue Shards","not valid sibling text"},
 {601,1434,37,"Horde",6,"6 Water Elemental Bracers","Baron Revilgaz","not valid sibling text"},
 {606,1434,41,"Horde",6,"5 Mistvale Giblets","Shaky Phillipe","not valid sibling text"},
 {607,1434,41,"Horde",6,"Shaky's Payment","Sea Wolf MacKinley","not valid sibling text"},
 {610,1434,39,"Horde",6,"Pretty Boy Duncan","Catelyn's dagger","Gazban"},
 {627,1434,37,"Horde",6,"4 Lesser Bloodstone Ore","Drywhisker Gorge","not valid sibling text"},
}
for _,s in ipairs(cases) do
 qid,chart,level,side,race=s[1],s[2],s[3],s[4],s[5]
 class=qid>=6123 and qid<=6130 and 11 or 3
 guid="Player-123-"..qid
 area=chart;held={row(qid)};progress={}
 if not w then AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView else observe("PLAYER_ENTERING_WORLD") end
 local function browseRow()
  for _,r in ipairs(w.quests) do if r:IsShown() and r.record and r.record.id==qid then return r end end
 end
 local function detail()
  if s[9] then local row=browseRow();return row and row.detail:GetText() or "" end
  return f.detailBody:GetText()
 end
 if s[9] then
  click(w.tabs.dungeons);w.search:SetText(s[10])
  for _,r in ipairs(w.areas)do if r:IsShown() and r.place and r.place.id==s[9] then click(r);break end end
  w.inQuestLog:SetChecked(false);click(w.inQuestLog)
  assert(browseRow(),"missing actual dungeon row "..qid)
 else
  local row=assert(active(),"missing held field quest "..qid)
  click(row.inspect)
 end
 local before=detail()
 assert(before:find(s[6],1,true) and before:find(s[7],1,true) and not before:find(s[8],1,true),"incorrect cold quest guidance for "..qid..": "..before)
 assert(not AT.GetLevelGuideRoutePoint())
 progress[qid]={{type="item",finished=false,numFulfilled=1,numRequired=3,text="Native progress: 1/3"}}
 observe("QUEST_LOG_UPDATE",qid)
 assert(detail():find("Native progress: 1/3",1,true) and not detail():find(s[6],1,true))
 held[1].isComplete=1;observe("QUEST_LOG_UPDATE",qid)
 assert(not detail():find(s[6],1,true),"turn-in kept cold objective directions")
 held={};finished[qid]=true;observe("QUEST_TURNED_IN",qid)
 assert(not (s[9] and browseRow() or not s[9] and active()) and not AT.char.levelGuideBatchPilotRecords and writes==0 and C_Map.GetUserWaypoint()==pinned)
end
print("PASS 44 native Stranglethorn quests, live progress override, ready/completed withdrawal, untouched pin")
