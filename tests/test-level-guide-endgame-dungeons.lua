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
local maps={[1423]="Eastern Plaguelands",[1422]="Western Plaguelands",[1425]="The Hinterlands",[1449]="Un\'Goro Crater",[1444]="Feralas",[1439]="Darkshore",[1457]="Darnassus",[1456]="Thunder Bluff",[1437]="Wetlands",[1435]="Swamp of Sorrows",[1448]="Felwood",[1424]="Hillsbrad Foothills",[1411]="Durotar",[1413]="The Barrens",[2548]="Riverglades"}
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
 {5212,1423,58,"Alliance",4,"20 Plagued Flesh Samples","Betina Bigglezink","irrelevant sibling","dungeon:stratholme","Stratholme"},
 {5213,1423,58,"Alliance",4,"Stratholme ziggurats","Scourge Data","irrelevant sibling","dungeon:stratholme","Stratholme"},
 {5214,1423,58,"Alliance",4,"Ezra Grimm's smoke shop","Smokey LaRue","irrelevant sibling","dungeon:stratholme","Stratholme"},
 {5243,1423,58,"Alliance",4,"5 Stratholme Holy Water","supply crates","irrelevant sibling","dungeon:stratholme","Stratholme"},
 {5251,1423,58,"Alliance",4,"Archivist Galford","burn the Scarlet Archive","irrelevant sibling","dungeon:stratholme","Stratholme"},
 {5262,1423,58,"Alliance",4,"Head of Balnazzar","Duke Nicholas Zverenhoff","irrelevant sibling","dungeon:stratholme","Stratholme"},
 {5263,1423,58,"Alliance",4,"Baron Rivendare","return his head","irrelevant sibling","dungeon:stratholme","Stratholme"},
 {5282,1423,58,"Alliance",4,"use it again","15 Restless Souls","irrelevant sibling","dungeon:stratholme","Stratholme"},
 {5463,1423,58,"Alliance",4,"Menethil's Gift","Keepsake of Remembrance","irrelevant sibling","dungeon:stratholme","Stratholme"},
 {5848,1423,58,"Alliance",4,"painting of the twin moons","Tirion Fordring","irrelevant sibling","dungeon:stratholme","Stratholme"},
 {6163,1423,58,"Horde",6,"Ramstein the Gorger","Nathanos","irrelevant sibling","dungeon:stratholme","Stratholme"},
 {8945,1423,59,"Alliance",4,"Ysida Harmon","Baron Rivendare","irrelevant sibling","dungeon:stratholme","Stratholme"},
 {5247,1444,57,"Alliance",4,"5 Crystal Restore","Vial of Dire Water","irrelevant sibling","dungeon:dire maul","Dire Maul"},
 {1318,1444,58,"Alliance",4,"Gauntlet of Gordok Might","Prince Tortheldrin","irrelevant sibling","dungeon:dire maul","Dire Maul"},
 {5518,1444,58,"Alliance",4,"8 Rugged Leather","Knot Thimblejack","irrelevant sibling","dungeon:dire maul","Dire Maul"},
 {7441,1444,58,"Alliance",4,"Pusillin","Lariss Pavilion","irrelevant sibling","dungeon:dire maul","Dire Maul"},
 {7462,1444,58,"Alliance",4,"Athenaeum","Treasure of the Shen'dralar","irrelevant sibling","dungeon:dire maul","Dire Maul"},
 {7481,1444,58,"Horde",6,"Telmius Dreamseeker","Sage Korolusk","irrelevant sibling","dungeon:dire maul","Dire Maul"},
 {7482,1444,58,"Alliance",4,"Telmius Dreamseeker","Scholar Runethorn","irrelevant sibling","dungeon:dire maul","Dire Maul"},
 {7483,1444,58,"Alliance",4,"2 Blood of Heroes","Lorekeeper Lydros","irrelevant sibling","dungeon:dire maul","Dire Maul"},
 {7484,1444,58,"Alliance",4,"4 Large Brilliant Shards","2 Skin of Shadow","irrelevant sibling","dungeon:dire maul","Dire Maul"},
 {7485,1444,58,"Alliance",4,"1 Frayed Abomination Stitching","Lorekeeper Lydros","irrelevant sibling","dungeon:dire maul","Dire Maul"},
 {7488,1444,57,"Alliance",4,"Latronicus Moonspear","Feathermoon Stronghold","irrelevant sibling","dungeon:dire maul","Dire Maul"},
 {7489,1444,57,"Horde",6,"Talo Thornhoof","Camp Mojache","irrelevant sibling","dungeon:dire maul","Dire Maul"},
 {4771,1422,58,"Alliance",4,"Viewing Room","Vectus","irrelevant sibling","dungeon:scholomance","Scholomance"},
 {5341,1422,58,"Horde",6,"Caer Darrow, Brill","Alexi Barov","irrelevant sibling","dungeon:scholomance","Scholomance"},
 {5343,1422,58,"Alliance",4,"Caer Darrow, Brill","Weldon Barov","irrelevant sibling","dungeon:scholomance","Scholomance"},
 {5382,1422,58,"Alliance",4,"Doctor Theolen Krastinov","Remains of Eva and Lucien Sarkhoff","irrelevant sibling","dungeon:scholomance","Scholomance"},
 {5384,1422,58,"Alliance",4,"Blood of Innocents","Scholomance porch","irrelevant sibling","dungeon:scholomance","Scholomance"},
 {5466,1422,58,"Alliance",4,"Soulbound Keepsake","Magistrate Marduke","irrelevant sibling","dungeon:scholomance","Scholomance"},
 {5515,1422,58,"Alliance",4,"Jandice Barov","Eva Sarkhoff","irrelevant sibling","dungeon:scholomance","Scholomance"},
 {5529,1422,58,"Alliance",4,"20 Plagued Hatchlings","Light's Hope Chapel","irrelevant sibling","dungeon:scholomance","Scholomance"},
 {5582,1422,58,"Alliance",4,"Healthy Dragon Scale","Light's Hope Chapel","irrelevant sibling","dungeon:scholomance","Scholomance"},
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
print("PASS native Stratholme, Dire Maul, and Scholomance quests, live progress override, ready/completed withdrawal, untouched pin")
