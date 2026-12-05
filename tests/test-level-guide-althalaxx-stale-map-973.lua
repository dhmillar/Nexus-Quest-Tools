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

local locale="enUS"
GetLocale=function()return locale end
local qid,chart
local base=C_Map.GetMapInfo
local maps={[1435]="Swamp of Sorrows",[1448]="Felwood",[1424]="Hillsbrad Foothills",[1411]="Durotar",[1413]="The Barrens",[2548]="Riverglades"}
C_Map.GetMapInfo=function(i)if maps[i] then return {name=maps[i],mapType=3} end;if i==1420 or i==1436 then return {name=i==1420 and "Tirisfal Glades" or "Westfall",mapType=3} end return base(i)end
C_QuestLog.GetQuestUiMapID=function(id)if id==qid then return chart end end
C_QuestLog.GetNextWaypointForMap=function()return nil end
local pinned={uiMapID=1436,position={GetXY=function()return .53,.61 end}}
C_Map.GetUserWaypoint=function()return pinned end
C_Map.HasUserWaypoint=function()return true end
local function active()
 for _,r in ipairs(f.rows)do if r:IsShown() and r.info and r.info.id==qid then return r end end
end



maps[1425]="The Hinterlands";maps[1449]="Un'Goro Crater";maps[1413]="The Barrens"
IsInInstance=function()return false end
IsIndoors=function()return false end
C_QuestLog.IsQuestFlaggedCompleted=function(id)return id~=qid end
local point=true
local canceled=false
local clue
C_QuestLog.GetNextWaypointForMap=function(id,map)
 if point and id==qid and map==area then return .44,.52 end
end
AT.IsCompletedNativeQuestObjectivePoint=function(id,map,x,y)
 return canceled and id==qid and map==area and x==.44 and y==.52
end
local function found()
 if f.nextRecord and f.nextRecord.id==qid then return f.nextRecord end
 local r=active()
 if r and r.info and r.info.record then return r.info.record end
end

maps[1439],maps[1440]="Darkshore","Ashenvale"
local marker,stale=true,false
C_QuestLog.GetNextWaypointForMap=function(i,m) if marker and i==qid and m==1440 then return .46,.38 end end
AT.IsCompletedNativeQuestObjectivePoint=function(i,m) return stale and i==qid and m==1440 end
local cases={{970,5366,381151,21,"Glowing Soul Gem"},{973,5533,381095,24,"Ilkrud Magthrull's Tome"}}
for _,r in ipairs(cases) do
 qid,chart,area,level=r[1],1439,1440,r[4]
 side,race,guid="Alliance",4,"Player-123-"..qid
 local o={type="item",itemID=r[2],objectiveID=r[3],numRequired=1,numFulfilled=0,finished=false,text=r[5]..": 0/1"}
 progress[qid]={o};held={row(qid)};rewards[qid]=2300
 if not w then AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView else observe("PLAYER_ENTERING_WORLD") end
 local result=found()
 assert(result and result.journeyLocalObjectiveMap==1440 and result.journeyNativeMap==1439,
    "missing local Ashenvale objective for stage "..qid)
 assert(f.nextQuest==qid and f.nextStatus=="objectives" and result.exactXP==2300)
 openToMap=nil;click(f.mapNext)
 assert(openToMap==1440 and C_Map.GetUserWaypoint()==pinned and writes==0)
 -- The ranked panel can retain the exact chart it showed a moment ago.
 openToMap=nil
 assert(AT.ViewLevelGuideJourneyStep(result,"objectives",1440)==true and openToMap==1440)
 marker=false;openToMap=nil
 assert(AT.ViewLevelGuideJourneyStep(result,"objectives",1440)==false and not openToMap,
   "stale ranked objective opened its prior Ashenvale chart")
 marker=true
 assert(AT.ViewLevelGuideJourneyStep(result,"objectives",1439)==false and not openToMap)

 picker=f.areaPicker;click(f.bestAreas)
 local here=areaRow("zone:1440")
 assert(here and here.item.counts.objective==1 and here.item.deferredOutdoorXP==1 and here.item.verified==0 and here.item.estimated==0,
    "local work should rank once without inventing live payout geography")
 assert(not areaRow("zone:1439"))
 navigate("Level Guide")
 local function notLocal()
  observe("QUEST_LOG_UPDATE",qid)
  assert(not found() or not found().journeyLocalObjectiveMap,"invalid scope retained Ashenvale marker")
 end
 marker=false;notLocal();marker=true
 o.objectiveID=nil;notLocal();o.objectiveID=r[3]
 o.itemID=5;notLocal();o.itemID=r[2]
 o.numRequired=2;notLocal();o.numRequired=1
 stale=true;notLocal();stale=false
 IsInInstance=function()return true end;notLocal();IsInInstance=function()return false end
 IsIndoors=function()return true end;notLocal();IsIndoors=function()return false end
 o.finished=true;o.numFulfilled=1;notLocal()
 held={};observe("QUEST_TURNED_IN",qid);notLocal()
 assert(writes==0 and C_Map.GetUserWaypoint()==pinned)
end
print("PASS ranked and Journey Ashenvale map actions recheck live objective, reject stale or mismatched charts, preserve pins")
