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
local maps={[1428]="Burning Steppes",[1443]="Desolace",[1423]="Eastern Plaguelands",[1422]="Western Plaguelands",[1425]="The Hinterlands",[1449]="Un\'Goro Crater",[1444]="Feralas",[1439]="Darkshore",[1457]="Darnassus",[1456]="Thunder Bluff",[1437]="Wetlands",[1435]="Swamp of Sorrows",[1448]="Felwood",[1424]="Hillsbrad Foothills",[1411]="Durotar",[1413]="The Barrens",[2548]="Riverglades"}
C_Map.GetMapInfo=function(i)if maps[i] then return {name=maps[i],mapType=3} end;if i==1420 or i==1436 then return {name=i==1420 and "Tirisfal Glades" or "Westfall",mapType=3} end return base(i)end
C_QuestLog.GetQuestUiMapID=function(id)if id==qid then return chart end end
C_QuestLog.GetNextWaypointForMap=function()return nil end
local pinned={uiMapID=1436,position={GetXY=function()return .53,.61 end}}
C_Map.GetUserWaypoint=function()return pinned end
C_Map.HasUserWaypoint=function()return true end
local function active()
 for _,r in ipairs(f.rows)do if r:IsShown() and r.info and r.info.id==qid then return r end end
end

local testsClass={}
local cases={
 {3801,1428,59,"Alliance",4,"Franclorn Forgewright","city major","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {3802,1428,59,"Alliance",4,"Fineous Darkvire","Shrine of Thaurissan","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {3907,1428,59,"Horde",6,"Lord Incendius","Thunderheart","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {3981,1428,59,"Horde",6,"Commander Gor'shak","prison","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {3982,1428,59,"Horde",6,"Gor'shak","defend","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4001,1428,59,"Horde",6,"Kharan Mighthammer","Thrall","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4003,1428,59,"Horde",6,"Dagran Thaurissan","Moira Bronzebeard","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4004,1428,59,"Horde",6,"Thrall","rescue","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4024,1428,59,"Alliance",4,"Bael'Gar","Cyrus Therepentous","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4063,1428,59,"Alliance",4,"Golem Lord Argelmach","10 Intact Elemental Cores","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4123,1428,59,"Alliance",4,"Heart of the Mountain","Maxwort Uberglint","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4126,1428,59,"Alliance",4,"Lost Thunderbrew Recipe","Ragnar Thunderbrew","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4132,1428,59,"Horde",6,"General Angerforge","Warlord Goretooth","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4134,1428,59,"Horde",6,"Lost Thunderbrew Recipe","Vivian Lagrave","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4136,1428,59,"Alliance",4,"Ribbly's Head","Yuka Screwspigot","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4201,1428,59,"Alliance",4,"10 Giant Silver Veins","Nagmara's Filled Vial","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4241,1428,59,"Alliance",4,"Marshal Windsor","prison","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4242,1428,59,"Alliance",4,"Marshal Maxwell","bad news","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4263,1428,59,"Alliance",4,"Lord Incendius","Blackrock Depths","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4282,1428,59,"Alliance",4,"Golem Lord Argelmach","General Angerforge","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4286,1428,59,"Alliance",4,"20 Dark Iron Fanny Packs","Oralius","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4322,1428,59,"Alliance",4,"Marshal Windsor","Marshal Maxwell","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4341,1428,59,"Alliance",4,"Kharan Mighthammer","imprisoned","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4361,1428,59,"Alliance",4,"King Magni Bronzebeard","Ironforge","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4362,1428,59,"Alliance",4,"Princess Moira","Dagran Thaurissan","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4363,1428,59,"Alliance",4,"Ironforge","King Magni Bronzebeard","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {7201,1428,59,"Horde",6,"10 Essence of the Elements","golems","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {7604,1428,59,"Alliance",4,"Thorium Brotherhood Contract","Lokhtos Darkbargainer","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {9015,1428,59,"Alliance",4,"Banner of Provocation","Theldren","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {97197,1428,59,"Horde",6,"Fragment of the Firelands","Alaana Stormwalker","irrelevant sibling","dungeon:blackrock depths","Blackrock Depths"},
 {4701,1428,59,"Alliance",4,"Halycon","Helendis","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {4724,1428,59,"Horde",6,"Halycon","Bloodaxe","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {4729,1428,59,"Alliance",4,"Bloodaxe Worg Pup","Caged Worg Pup","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {4734,1428,59,"Alliance",4,"Eggscilloscope Prototype","Rookery","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {4735,1428,59,"Alliance",4,"8 Collected Dragon Eggs","Collectronic Module","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {4742,1428,59,"Alliance",4,"Voone","Vaelan","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {4764,1428,59,"Alliance",4,"Doomrigger's Clasp","Mayara Brightwing","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {4768,1428,59,"Horde",6,"Darkstone Tablet","Vivian Lagrave","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {4788,1428,59,"Alliance",4,"Fifth and Sixth Mosh'aru Tablets","Prospector Ironboot","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {4862,1428,59,"Alliance",4,"15 Spire Spider Eggs","Kibler","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {4866,1428,59,"Alliance",4,"Mother Smolderweb","poison still active","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {4867,1428,59,"Alliance",4,"Warosh's Scroll","Warosh's Mojo","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {4981,1428,59,"Horde",6,"Bijou","Blackrock Spire","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {4982,1428,59,"Horde",6,"Bijou's Belongings","bottom floor","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {4983,1428,59,"Horde",6,"Reconnaissance Report","Grandmaster Lexlort","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {5001,1428,59,"Alliance",4,"Bijou's Belongings","Blackrock Spire","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {5002,1428,59,"Alliance",4,"Bijou's Information","Marshal Maxwell","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {5081,1428,59,"Alliance",4,"War Master Voone","Overlord Wyrmthalak","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {5089,1428,59,"Alliance",4,"General Drakkisath's Command","Marshal Maxwell","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {5102,1428,59,"Alliance",4,"General Drakkisath","Marshal Maxwell","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {5127,1428,59,"Alliance",4,"Goraluk Anvilcrack","Blood Stained Pike","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {5160,1428,59,"Alliance",4,"Awbee's scale","Haleh","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {6502,1428,59,"Alliance",4,"Blood of the Black Dragon Champion","General Drakkisath","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {6569,1428,59,"Horde",6,"20 Black Dragonspawn Eyes","Myranda the Hag","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {6602,1428,59,"Horde",6,"General Drakkisath","Rexxar","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {8966,1428,59,"Alliance",4,"Mor Grayhoof","left amulet piece","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {8989,1428,59,"Alliance",4,"Mor Grayhoof","recombined amulet","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {8995,1428,59,"Alliance",4,"The Beast's chamber","amulet on his body","irrelevant sibling","dungeon:blackrock spire","Blackrock Spire"},
 {7028,1443,53,"Alliance",4,"25 Theradric Crystal Carvings","Willow","irrelevant sibling","dungeon:maraudon","Maraudon"},
 {7029,1443,53,"Horde",6,"heal 8 plants","Vark Battlescar","irrelevant sibling","dungeon:maraudon","Maraudon"},
 {7041,1443,53,"Alliance",4,"heal 8 plants","Talendria","irrelevant sibling","dungeon:maraudon","Maraudon"},
 {7044,1443,53,"Alliance",4,"Celebrian Rod","Celebrian Diamond","irrelevant sibling","dungeon:maraudon","Maraudon"},
 {7064,1443,53,"Horde",6,"Princess Theradras","Shadowprey Village","irrelevant sibling","dungeon:maraudon","Maraudon"},
 {7065,1443,53,"Alliance",4,"Princess Theradras","Nijel's Point","irrelevant sibling","dungeon:maraudon","Maraudon"},
 {7066,1443,53,"Alliance",4,"Seed of Life","Remulos","irrelevant sibling","dungeon:maraudon","Maraudon"},
 {7067,1443,53,"Alliance",4,"Amulet of Union","Centaur Pariah","irrelevant sibling","dungeon:maraudon","Maraudon"},
 {7068,1443,53,"Horde",6,"10 Shadowshard Fragments","Uthel'nay","irrelevant sibling","dungeon:maraudon","Maraudon"},
 {7070,1443,53,"Alliance",4,"10 Shadowshard Fragments","Archmage Tervosh","irrelevant sibling","dungeon:maraudon","Maraudon"},
 {93404,1443,53,"Alliance",4,"Vial of Earth Song Water","Woodwyrd","irrelevant sibling","dungeon:maraudon","Maraudon"},
 {96776,1443,53,"Horde",6,"Earth Song Falls","white-crystal chamber","irrelevant sibling","dungeon:maraudon","Maraudon"},
}
for _,s in ipairs(cases) do
 qid,chart,level,side,race=s[1],s[2],s[3],s[4],s[5]
 class=testsClass[qid] or 3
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
print("PASS 70 native Blackrock Depths, Blackrock Spire and Maraudon walkthroughs in actual Dungeons UI")
